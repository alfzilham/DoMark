# -*- coding: utf-8 -*-
"""Bukti kebenaran resume di HOST, lewat entry point produksi.

APA YANG DIUKI BERBEDA DARI TEST YANG SUDAH ADA
-----------------------------------------------
`test_resume_pdf.py` (LEVEL B) dan `test_resume_chain.py` menguji
`pipeline.convert` / `pdf_conv.convert` LANGSUNG dengan loop buatan
sendiri. Itu sah, tapi tidak menjawab pertanyaan yang paling penting:
apakah `api.convert_document` dan `api.resume_parse` - dua fungsi yang
dipanggil Kotlin lewat Across channel - benar-benar menghasilkan dokumen
yang sama setelah proses mati di tengah?

Test ini memanggil KEDUA entry point itu, dengan dokumen nyata 40+
halaman, lalu membandingkan SHA-256.

BAGAIMAIN PROSES MATI DISIMULASIKAN
------------------------------------
1. `ProsesMati` adalah `BaseException`, BUKAN `Exception`. Ini wajib:
   `pipeline.convert` dan `CheckpointWriter.commit` sama-sama punya
   `except Exception` yang luas. Kalau simulasinya `Exception`, ia
   ditelan dan konversi "gagal dengan rapi" - persis bukan yang terjadi
   ketika `am force-stop` membunuh proses.

2. Exception dilempar dari DALAM `CheckpointWriter.commit`, SESUDAH
   commit aslinya selesai. Jadi proses mati tepat setelah checkpoint
   yang sah landed - kondisi paling mirip dengan kill sungguhan, dan
   lebih ketat daripada menyuntik di tengah pembacaan halaman (yang
   bisa mendarat sebelum checkpoint pertama ada).

3. Titik potong TIDAK ditebak dari nomor halaman. Interval checkpoint
   adaptif bisa melewatinya, jadi halaman yang "tengah" secara
   aritmetika belum tentu punya checkpoint. Test ini merekam titik
   commit NYATA lebih dulu, lalu memilih titik potong dari daftar itu.

4. Setiap kasus diuji DUA KALI: sekali dengan satu kill, sekali dengan
   rantai dua kill. Rantai yang menguji `adopt` segmen - kalau segmen
   lama ikut terambil ulang, isinya diputar dua kali dan markdown
   keluar dobel.

TIGA KONDISI YANG HARUS DIPISAHKAN
-----------------------------------
Versi lama menggabungkan dua kondisi berbeda ke dalam satu pemeriksaan
"benar-benar mati", sehingga suite merah **6 dari 10 run** - dan merah
karena alasan yang salah.

Dua kondisi itu:

  (a) TITIK TIDAK TERCAPAI. Titik potong diambil dari run A2, lalu
      diterapkan ke run B yang terpisah. Kalau B melakukan lebih sedikit
      commit daripada yang A2 catat, titik terakhir tidak pernah tercapai
      dan proses mati yang disimulasikan tidak pernah terjadi. Ini fakta
      tentang SAMPLING, bukan tentang resume - di titik itu tidak ada
      yang diuji, jadi tidak ada yang bisa rusak. Dicatat dan dicetak,
      bukan diperlakukan sebagai kegagalan dan bukan dilewati diam-diam.

  (b) TITIK TERCAPAI. Proses benar-benar mati di titik itu. Di situlah
      klaim byte-identik diuji, dan jalur ini wajib diuji.

  (c) TIDAK ADA YANG TERCAPAI. Kalau tidak satu pun titik tercapai per
      fixture, resume tidak pernah diuji untuk fixture itu dan suite
      HARUS gagal - hijau karena tidak menguji apa pun lebih berbahaya
      daripada merah karena alasan yang salah.

Terukur: jumlah checkpoint untuk satu fixture yang sama bergerak antara
17 dan 26 pada input byte-identik. Itu `_retune()` yang bekerja benar -
interval memang disesuaikan dengan waktu tulis yang terukur - sehingga
banyaknya commit adalah fungsi timing mesin, bukan properti dokumen.
Konsekuensinya, titik potong TIDAK dipindahkan ke run itu sendiri:
memilih titik dari apa yang kebetulan terjadi akan membuat test hanya
menguji titik yang sudah terjadi, dan keberhasilannya bergantung pada
kebetulan.

APA YANG DIBANDINGKAN
---------------------
Bukan cuma markdown. `pipeline._zip_entry` memakai timestamp tetap
(1980-01-01), jadi file output-nya byte-reproducible dan SHA-256 file
penuh bisa dibandingkan langsung. Selain itu:
  * SHA-256 markdown
  * daftar nama aset DAN urutannya
  * SHA-256 tiap aset, dibaca dari dalam zip
  * images_detected / images_extracted / images_complete
  * page_count / outline_pages_used

Kalau ada yang beda, `bandingkan()` melaporkannya per kategori -
heading, aset gambar, atau badan teks - supaya bug-nya bisa langsung
ditunjuk, bukan hanya "hash tidak sama".
"""

from __future__ import annotations

import contextlib
import hashlib
import io
import json
import os
import shutil
import sys
import tempfile
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main", "python"))

from domark import api  # noqa: E402
from domark import checkpoint as ckpt  # noqa: E402

FIXTURES = os.path.join(REPO, "spike_fixtures")

# Nama fixture -> (halaman yang diharapkan, aset yang diharapkan).
#
# Angka di sini BUKAN targets longgar: kalau generiknya berubah, nomor
# ini harus ikut berubah, dan itu tanda fixture sudah tidak lagi
# menguji yang diperkirakan.
KASUS = (
    ("resume_proof_text.pdf", 60, 0),
    ("resume_proof_images.pdf", 48, 55),
    ("resume_proof_tables.pdf", 48, 0),
)

FAILS = []
N = [0]

# Catatan sampling, sengaja dipisahkan dari kegagalan.
# Lihat `klasifikasi_kill`.
SAMPLING = []
TERCAPAI = {}

REACHED = "TERCAPAI"
NOT_REACHED = "TIDAK_TERCAPAI"


def cek(nama, ok, detail=""):
    N[0] += 1
    if ok:
        print("  ok   %s" % nama)
    else:
        print("  GAGAL %s%s" % (nama, (" - " + detail) if detail else ""))
        FAILS.append(nama)


def klasifikasi_kill(ke, mati, commit_a2, commit_b):
    """
    Pisahkan dua kondisi yang sebelumnya tercampur jadi satu.

    (a) TITIK TIDAK TERCAPAI. Run B tidak melakukan commit sebanyak yang
        run A2 catat, jadi proses mati yang disimulasikan tidak pernah
        terjadi. Ini fakta tentang SAMPLING - berapa titik potong yang
        kebetulan ada di run itu - dan BUKAN fakta tentang resume.

    (b) TITIK TERCAPAI. Proses benar-benar mati di titik itu, dan di
        situlah klaim byte-identik diuji.

    Versi lama menggabungkan keduanya jadi satu `cek`, sehingga (a)
    dilaporkan sebagai kegagalan resume padahal resume tidak pernah
    diuji di titik itu. Terukur: 6 dari 10 run suite merah karena
    jadwal commit, bukan karena ada bug - dan suite merah yang salah
    adalah yang paling mahal, karena ia menutupi hasil baru.

    Yang TIDAK diubah: titik potong tetap diambil dari run A2. Mengambil
    titik dari run itu sendiri terdengar lebih benar, tapi itu hanya menguji
    yang kebetulan terjadi, jadi keberhasilannya jadi bergantung pada
    kebetulan dan run yang commit-nya sedikit akan menguji lebih sedikit.
    Ketidakstabilan itu harus DIEKSPOSER sebagai informasi sampling, bukan
    dihilangkan dengan memindahkan sumber titik.

    Fungsi ini murni supaya bisa diuji kontrol negatif tanpa menjalankan
    satu pun konversi.
    """
    if mati:
        return REACHED, "proses mati di commit ke-%d" % ke
    return NOT_REACHED, (
        "run ini melakukan %d commit, A2 mencatat %d, jadi titik ke-%d "
        "tidak pernah tercapai. Ini fakta tentang sampling, bukan tentang "
        "resume - belum ada yang diuji di titik ini."
        % (commit_b, commit_a2, ke))


# --------------------------------------------------------------- utilitas
def sha(data):
    if isinstance(data, str):
        data = data.encode("utf-8")
    return hashlib.sha256(data).hexdigest()


@contextlib.contextmanager
def home_terisolasi():
    """
    HOME sendiri per kasus.

    Checkpoint dan file hasil ditulis relatif terhadap `HOME`
    (`checkpoint._home()` dan `api._home()` keduanya membacanya). Tanpa
    ini, kasus-kasus saling menimpa dan bukti jadi tidak trustworthy.
    """
    lama = os.environ.get("HOME")
    tmp = tempfile.mkdtemp(prefix="domark_proof_")
    os.environ["HOME"] = tmp
    try:
        yield tmp
    finally:
        if lama is None:
            os.environ.pop("HOME", None)
        else:
            os.environ["HOME"] = lama
        shutil.rmtree(tmp, ignore_errors=True)


class ProsesMati(BaseException):
    """Simulasi `am force-stop`. BaseException, bukan Exception."""


@contextlib.contextmanager
def mati_setelah_commit(n_ke):
    """
    Matikan proses tepat setelah commit ke-n yang benar-benar terjadi.

    Menghitung commit yang benar-benar terjadi, bukan halaman ke-n:
    interval checkpoint adaptif bisa melewatinya.
    """
    asli = ckpt.CheckpointWriter.commit
    hitung = [0]
    elem = [None]

    def commit(self, element_index, delta, collector_state):
        asli(self, element_index, delta, collector_state)
        hitung[0] += 1
        if hitung[0] == n_ke:
            elem[0] = int(element_index)
            # Titik injeksi: `commit` asli sudah selesai, jadi aset
            # ter-fsync, segmen ter-fsync, dan manifest sudah diganti
            # secara atomik. Checkpoint-nya SAH.
            raise ProsesMati("mati setelah commit ke-%d (elemen %d)"
                             % (n_ke, element_index))

    ckpt.CheckpointWriter.commit = commit
    try:
        yield hitung, elem
    finally:
        ckpt.CheckpointWriter.commit = asli


@contextlib.contextmanager
def rekam_commit():
    """Rekam element_index setiap commit, tanpa interupsi."""
    asli = ckpt.CheckpointWriter.commit
    titik = []

    def commit(self, element_index, delta, collector_state):
        asli(self, element_index, delta, collector_state)
        titik.append(int(element_index))

    ckpt.CheckpointWriter.commit = commit
    try:
        yield titik
    finally:
        ckpt.CheckpointWriter.commit = asli


def convert_penuh(path, job_id="job", with_checkpoint=True):
    env = api.convert_document(
        path,
        write_output=True,
        job_id=job_id,
        display_name=os.path.basename(path),
        checkpoint_id=job_id if with_checkpoint else None,
    )
    return json.loads(env)


def lanjutkan(path, ckpt_id, job_id="job2"):
    env = api.resume_parse(
        path,
        ckpt_id,
        job_id=job_id,
        display_name=os.path.basename(path),
    )
    return json.loads(env)


# --------------------------------------------------------------- bukti
def bukti(env):
    """
    Ringkasan yang bisa dibandingkan antar konversi.

    Byte output DIBACA DARI FILE DI DISK, bukan dari `output.bytes` di
    amplop. Alasannya: `api._dump` memakai `json.dumps(default=str)`, jadi
    field `bytes` melewati JSON sebagai repr `b'...'`, bukan byte asli.
    Membandingkannya berarti membandingkan repr, yang selalu sama selama
    namanya sama - jadi tidak ada artinya. `output.path` ada di
    amplop dan absolut, jadi file dibaca.
    """
    data = env.get("data") or {}
    out = data.get("output") or {}
    path = out.get("path") or ""
    raw = b""
    if path and os.path.isfile(path):
        with open(path, "rb") as fh:
            raw = fh.read()
    ukuran = int(out.get("size") or 0)
    if path and ukuran and len(raw) != ukuran:
        raise AssertionError(
            "ukuran file hasil tidak cocok dengan amplop: disk=%d amplop=%d "
            "(%s)" % (len(raw), ukuran, path))

    aset = list(out.get("assets") or [])
    isi_aset = {}
    if out.get("kind") == "zip" and raw:
        with zipfile.ZipFile(io.BytesIO(raw)) as zf:
            for name in sorted(zf.namelist()):
                if "/assets/" in name:
                    isi_aset[name.rsplit("/", 1)[-1]] = sha(zf.read(name))

    return {
        "sha_output": sha(raw),
        "sha_markdown": sha(data.get("markdown") or ""),
        "jumlah_aset": len(aset),
        "aset": aset,
        "sha_aset": isi_aset,
        "images_detected": data.get("images_detected"),
        "images_extracted": data.get("images_extracted"),
        "images_complete": data.get("images_complete"),
        "page_count": data.get("page_count"),
        "outline_pages_used": data.get("outline_pages_used"),
    }


def bandingkan(a, b):
    """
    Bedakan A dan B per kategori, supaya bug-nya bisa langsung ditunjuk.

    Mengembalikan list pesan. Kosong = identik.
    """
    pesan = []

    if a["sha_markdown"] != b["sha_markdown"]:
        la = (a.get("_md") or "").split("\n")
        lb = (b.get("_md") or "").split("\n")
        ha = [l for l in la if l.startswith("#")]
        hb = [l for l in lb if l.startswith("#")]
        if ha != hb:
            pesan.append("HEADING beda: %d vs %d baris heading; contoh "
                         "A=%r B=%r"
                         % (len(ha), len(hb),
                            (ha[:1] or [""])[0], (hb[:1] or [""])[0]))
        for i in range(max(len(la), len(lb))):
            xa = la[i] if i < len(la) else "<tidak ada>"
            xb = lb[i] if i < len(lb) else "<tidak ada>"
            if xa != xb:
                pesan.append(
                    "BADAN baris %d beda:\n      A: %s\n      B: %s"
                    % (i + 1, xa[:160], xb[:160]))
                break

    if a["jumlah_aset"] != b["jumlah_aset"]:
        pesan.append("JUMLAH ASET beda: %d vs %d"
                     % (a["jumlah_aset"], b["jumlah_aset"]))
    if a["aset"] != b["aset"]:
        only_a = [x for x in a["aset"] if x not in b["aset"]]
        only_b = [x for x in b["aset"] if x not in a["aset"]]
        pesan.append(
            "URUTAN/NAMA ASET beda: %d vs %d entri; hanya di A=%r hanya di "
            "B=%r" % (len(a["aset"]), len(b["aset"]), only_a[:5], only_b[:5]))
        for i in range(min(len(a["aset"]), len(b["aset"]))):
            if a["aset"][i] != b["aset"][i]:
                pesan.append("  aset pertama beda di indeks %d: A=%r B=%r"
                             % (i, a["aset"][i], b["aset"][i]))
                break
    if a["sha_aset"] != b["sha_aset"]:
        beda = [k for k in set(a["sha_aset"]) | set(b["sha_aset"])
                if a["sha_aset"].get(k) != b["sha_aset"].get(k)]
        pesan.append("ISI ASET beda pada %d file: %r" % (len(beda), beda[:5]))

    for kunci in ("images_detected", "images_extracted", "images_complete",
                  "page_count", "outline_pages_used"):
        if a[kunci] != b[kunci]:
            pesan.append("%s beda: %r vs %r" % (kunci, a[kunci], b[kunci]))

    if a["sha_output"] != b["sha_output"] and not pesan:
        pesan.append("sha_output beda padahal semua komponen lain sama - "
                     "periksa kemampukan reproduksinya")
    return pesan


def dengan_md(env):
    """Sisipkan markdown mentah ke ringkasan supaya diff bisa menunjuk baris."""
    b = bukti(env)
    b["_md"] = ((env.get("data") or {}).get("markdown") or "")
    return b


# ------------------------------------------------------------------ kasus
def kasus_satu_fixture(nama, expect_pages, expect_assets):
    path = os.path.join(FIXTURES, nama)
    if not os.path.isfile(path):
        cek("%s ada" % nama, False, "fixture tidak ditemukan: %s" % path)
        return
    print("\n== %s ==" % nama)

    # ---- A: konversi penuh, TANPA writer checkpoint -------------------
    # Membuktikan menulis checkpoint tidak mengubah output sama sekali.
    with home_terisolasi():
        env_a = convert_penuh(path, job_id="A", with_checkpoint=False)
        cek("%s A sukses" % nama, env_a.get("ok") is True,
            json.dumps(env_a)[:200])
        if env_a.get("ok") is not True:
            return
        a = dengan_md(env_a)

    cek("%s A: %d halaman" % (nama, expect_pages),
        a["page_count"] == expect_pages,
        "dapat %r" % (a["page_count"],))
    cek("%s A: %d aset" % (nama, expect_assets),
        a["jumlah_aset"] == expect_assets,
        "dapat %d" % a["jumlah_aset"])
    if expect_assets > 0:
        # Invarian yang benar-benar harus berlaku.
        cek("%s A: semua nama aset unik" % nama,
            len(set(a["aset"])) == len(a["aset"]),
            "ada nama berulang: %r" % (sorted(
                {x for x in a["aset"] if a["aset"].count(x) > 1})[:5],))
        # Counter per-lokasi harus mencapai 3 di halaman tiga-gambar.
        # Ini yang menguji `ImageCollector.next_index` dipulihkan dengan
        # benar setelah resume - kalau `_per_location` tidak ikut
        # dipulihkan, halaman 41-43 akan salah nama.
        for pno, expect in ((5, 2), (40, 3), (48, 1)):
            prefiks = "page-%d-image-" % pno
            dapat = [x for x in a["aset"] if x.startswith(prefiks)]
            cek("%s A: halaman %d punya %d aset" % (nama, pno, expect),
                len(dapat) == expect,
                "dapat %d: %r" % (len(dapat), dapat))
        # CATATAN TEMUAN: cabang `if name in self._used` di
        # ImageCollector tidak pernah dieksekusi. `next_index` selalu
        # menaikkan counter, jadi `page-N-image-M` tidak pernah sama,
        # dan loop konverter tidak pernah mengulang halaman. Klaim di
        # `spike/make_pdf_fixture.py` bahwa halaman 6 "memaksa suffix
        # hash4" tidak benar - halaman 2 dan 6 punya LOKASI berbeda,
        # jadi namanya `page-2-image-1` dan `page-6-image-1`. Rantainya
        # hanya hidup kalau counter per-lokasi diulang, yang tidak pernah
        # terjadi. Tidak diubah di sini karena itu keputusan produk,
        # bukan bagian dari bukti resume.
        suffix = [x for x in a["aset"]
                  if len(os.path.splitext(x)[0].rsplit("-", 1)[-1]) == 4]
        print("       (catatan) nama ber-suffix hash: %d - cabang "
              "collision tidak terjangkau, lihat catatan di atas" % len(suffix))

    # ---- A2: konversi penuh DENGAN writer checkpoint ------------------
    # Output harus identik dengan A. Kalau tidak, machinery checkpoint
    # sendiri sudah mengubah dokumen - dan semua perbandingan di bawah
    # jadi tidak bermakna.
    with home_terisolasi():
        with rekam_commit() as titik:
            env_a2 = convert_penuh(path, job_id="A2", with_checkpoint=True)
        cek("%s A2 sukses" % nama, env_a2.get("ok") is True)
        a2 = dengan_md(env_a2)
    pesan = bandingkan(a, a2)
    cek("%s A == A2 (writer checkpoint tidak mengubah output)" % nama,
        not pesan, " | ".join(pesan)[:400])
    cek("%s ada titik commit untuk dipilih" % nama,
        len(titik) >= 2,
        "hanya %d commit; tidak ada titik potong yang masuk akal" % len(titik))
    print("       titik commit nyata: %r" % (titik[:12],))

    # ---- B: konversi penuh, dibunuh di tengah -------------------------
    n_commit = len(titik)
    titik_uji = sorted({1, max(1, n_commit // 2), max(1, n_commit - 1)})
    for ke in titik_uji:
        with home_terisolasi():
            with mati_setelah_commit(ke) as (_h, elem):
                mati = False
                try:
                    convert_penuh(path, job_id="B", with_checkpoint=True)
                except ProsesMati:
                    mati = True
            status, catatan = klasifikasi_kill(ke, mati, n_commit, _h[0])
            if status == NOT_REACHED:
                # (a) DI CATAT. Bukan kelulusan diam-diam dan bukan
                # kegagalan: di titik ini resume memang tidak pernah
                # diuji, jadi tidak ada yang bisa rusak. Dicetak supaya
                # jejaknya terlihat - kalau hanya `continue`, suite akan
                # terlihat hijau tanpa tanda bahwa ada titik yang
                # dilewati.
                SAMPLING.append((nama, ke, catatan))
                print("       info  %s B(kill #%d) TIDAK TERCAPAI: %s"
                      % (nama, ke, catatan))
                continue
            # (b) Titik tercapai. Inilah satu-satunya tempat klaim
            # byte-identik diuji, dan jalur ini tidak boleh dilewati
            # tanpa diperiksa.
            TERCAPAI[nama] = TERCAPAI.get(nama, 0) + 1
            print("       info  %s B(kill #%d) TERCAPAI, proses mati setelah "
                  "%d commit" % (nama, ke, _h[0]))

            man = ckpt.read_manifest("B")
            cek("%s B(kill #%d) manifest sah di elemen %r"
                % (nama, ke, elem[0]),
                man is not None and man.get("committed") == elem[0],
                "manifest=%r" % ((man or {}).get("committed"),))

            # Checkpoint harus TERDAFTAR sebagai yang bisa dilanjutkan -
            # itu yang membuat kartu Home muncul.
            ids = [m.get("id") for m in ckpt.list_checkpoints()]
            cek("%s B(kill #%d) terdaftar di list_checkpoints" % (nama, ke),
                "B" in ids, "ids=%r" % (ids,))

            # ---- rantai: matikan LAGI di tengah resume ----------------
            # Dipatok di commit ke-1, bukan ke-3. Kalau titik potong
            # pertama sudah commit TERAKHIR, tidak ada commit lagi yang
            # tersisa dan rantai memang tidak mungkin - itu keadaan
            # sah, bukan kegagalan. Versi lama dipatok di commit ke-3
            # dan akibatnya resume kedua justru SELESAI, memakai
            # checkpoint, lalu panggilan ketiga gagal dengan
            # RESUME_REJECTED - yang terbaca seperti bug produksi.
            with mati_setelah_commit(1) as (_h2, elem2):
                mati2 = False
                env_r2 = None
                try:
                    env_r2 = lanjutkan(path, "B", job_id="B2")
                except ProsesMati:
                    mati2 = True

            if mati2:
                cek("%s rantai(kill #%d): manifest maju ke %r"
                    % (nama, ke, elem2[0]),
                    (ckpt.read_manifest("B") or {}).get("committed")
                    == elem2[0] and elem2[0] is not None,
                    "manifest=%r target=%r"
                    % ((ckpt.read_manifest("B") or {}).get("committed"),
                       elem2[0]))
                env_b = lanjutkan(path, "B", job_id="B3")
                print("       rantai: kill #%d -> kill lagi di elemen %r"
                      % (ke, elem2[0]))
            else:
                # Tidak ada checkpoint lagi yang bisa ditulis, jadi
                # resume kedua justru menyelesaikan pekerjaan. Itu hasil
                # yang sah untuk B - resume dari checkpoint yang kill #%d
                # tinggalkan.
                env_b = env_r2
                print("       rantai: tidak ada sisa pekerjaan setelah "
                      "elemen %r, resume kedua sendiri" % elem[0])

            ada_cp = os.path.isdir(ckpt.checkpoint_dir("B"))
            ada_manifest = os.path.isfile(os.path.join(
                ckpt.checkpoint_dir("B"), "manifest.json"))
            ditolak = False
            try:
                ckpt.load_state("B", path)
            except ckpt.CheckpointRejected:
                ditolak = True
            b = dengan_md(env_b) if (env_b or {}).get("ok") else None

        cek("%s B(kill #%d) sukses" % (nama, ke),
            (env_b or {}).get("ok") is True,
            json.dumps(env_b)[:200] if env_b else "tidak ada balasan")
        if not (env_b or {}).get("ok"):
            continue

        pesan = bandingkan(a, b) if b is not None else ["tidak ada balasan"]
        dari = (env_b.get("data") or {}).get("resumed_from")
        cek("%s A == B(kill #%d, lanjut dari elemen %r)" % (nama, ke, dari),
            not pesan, " | ".join(pesan)[:900])
        if not pesan:
            print("       A sha=%s  md=%s  aset=%d" % (
                a["sha_output"][:16], a["sha_markdown"][:16],
                a["jumlah_aset"]))
            print("       B sha=%s  md=%s  aset=%d" % (
                b["sha_output"][:16], b["sha_markdown"][:16],
                b["jumlah_aset"]))

        # Kontrak yang DIPAKAI UI, bukan "folder tidak ada".
        #
        # `CheckpointWriter.discard()` tidak memanggil `close()` dulu, jadi
        # handle segmen masih terbuka ketika `drop_checkpoint` berjalan.
        # Di Windows `rmtree` gagal diam-diam (ignore_errors=True) dan
        # satu `seg-*.jsonl` tertinggal; di Android/Linux unlink file
        # yang sedang dibuka berhasil. Yang dijamin, dan yang menentukan
        # kartu "Lanjutkan" muncul atau tidak, adalah tiga hal di bawah.
        cek("%s B(kill #%d) manifest checkpoint hilang" % (nama, ke),
            not ada_manifest, "manifest.json masih ada setelah sukses")
        cek("%s B(kill #%d) tidak terdaftar untuk UI" % (nama, ke),
            "B" not in [m.get("id") for m in ckpt.list_checkpoints()],
            "masih terdaftar, jadi kartu Lanjutkan akan muncul")
        cek("%s B(kill #%d) load_state menolak" % (nama, ke),
            ditolak, "load_state berhasil, checkpoint masih bisa dipakai")
        if ada_cp:
            sisa = []
            for root, _dirs, files in os.walk(ckpt.checkpoint_dir("B")):
                sisa += [os.path.relpath(os.path.join(root, f),
                                         ckpt.checkpoint_dir("B"))
                         for f in files]
            print("       (catatan) file checkpoint sisa setelah "
                  "berhasil: %r - bocor file di host, bukan cacat "
                  "kontrak UI" % (sisa,))

    # (c) Kekosongan. Kalau TIDAK SATU pun titik potong tercapai per
    # fixture, resume tidak pernah diuji sama sekali untuk fixture itu -
    # dan itu HARUS gagal. Suite yang hijau karena tidak ada yang
    # diuji lebih berbahaya daripada suite yang merah karena alasan
    # yang salah: yang kedua setidaknya terlihat.
    cek("%s: minimal satu titik potong benar-benar tercapai" % nama,
        TERCAPAI.get(nama, 0) >= 1,
        "%d titik potong semuanya tidak tercapai; resume tidak pernah "
        "diuji untuk fixture ini" % len(titik_uji))


def main():
    print("BUKTI KEBENARAN RESUME DI HOST (entry point produksi)")
    for nama, pages, aset in KASUS:
        kasus_satu_fixture(nama, pages, aset)

    if SAMPLING:
        print("\n" + "=" * 72)
        print("CATATAN SAMPLING - BUKAN KEGAGALAN")
        print("=" * 72)
        print("Titik potong yang TIDAK tercapai dalam run ini. Run melakukan")
        print("lebih sedikit commit daripada yang run A2 catat, jadi proses")
        print("mati yang disimulasikan tidak terjadi di titik itu. Resume")
        print("TIDAK diuji di titik tersebut - dan tidak ada yang rusak.")
        print("Jumlah checkpoint adalah fungsi timing mesin, bukan properti")
        print("dokumen: terukur 17-26 commit untuk satu fixture yang sama.")
        for nama, ke, catatan in SAMPLING:
            print("  - %s B(kill #%d): %s" % (nama, ke, catatan))
        print("=" * 72)

    print("")
    for nama, _pages, _aset in KASUS:
        if nama in TERCAPAI or any(s[0] == nama for s in SAMPLING):
            print("  titik potong tercapai: %-26s %d dari %d"
                  % (nama, TERCAPAI.get(nama, 0),
                     TERCAPAI.get(nama, 0)
                     + sum(1 for s in SAMPLING if s[0] == nama)))

    print("\nTOTAL: %d pemeriksaan, %d gagal, %d titik tidak tercapai"
          % (N[0], len(FAILS), len(SAMPLING)))
    for f in FAILS:
        print("  - %s" % f)
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
