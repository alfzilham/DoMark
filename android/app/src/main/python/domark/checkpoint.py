"""
Checkpoint untuk resume: penyimpanan append-only delta (Fase 4, item 1-5
dari 8 item produksi resume).

TIGA ATURAN DARI SPIKE, WAJIB DIPATUHI DI SINI
----------------------------------------------
1. Yang disimpan adalah **akumulator mentah** (`blocks`) SEBELUM
   normalisasi akhir. `normalize_ws` itu operasi seluruh string, jadi
   melanjutkan dari markdown yang sudah ternormalisasi tidak akan
   byte-identik. Normalisasi terjadi sekali di akhir loop, di luar
   checkpoint.

2. **Byte aset gambar ikut checkpoint**, bukan metadata saja. Loop tidak
   pernah revisiting halaman yang sudah selesai, jadi payload aset tidak
   bisa diturunkan ulang. Versi pertama spike yang hanya menyimpan
   metadata menghasilkan zip tanpa aset - gagal SENYAP, dan itu persis
   bentuk kegagalan yang paling berbahaya karena tidak kelihatan.

3. Penulisan **append-only delta**. Tulis-ulang penuh adalah O(n) per
   tulis dan ada O(n/interval) tulis, jadi totalnya O(n^2): pada dokumen
   20.000 blok checkpoint tumbuh dari 40 KB jadi 67 MB, dan dengan ~1.400
   tulis rata-rata 33 MB hasilnya sekitar 47 GB penulisan disk untuk satu
   konversi. Append-only mengukur 99,6x lebih sedikit I/O.

STRUKTUR DI DISK
----------------
    <HOME>/checkpoints/<id>/
        manifest.json        kecil, diganti atomik
        seg-000001.jsonl     delta, hanya bertambah
        seg-000002.jsonl
        assets/<nama>        byte gambar, ditulis sekali

`manifest.json` memegang counter, keadaan `ImageCollector`, dan daftar
segmen lengkap dengan PANJANG BYTE YANG SUDAH TERKOMIT. Yang disimpan
adalah panjang, bukan offset file - jadi kalau proses mati di tengah
menulis satu baris, byte setelah panjang itu diabaikan dan resume
kembali ke titik ter-commit terakhir. Damaged tail tidak pernah dibaca.

BENTUK SEGMENT: satu baris JSON per tick checkpoint, berisi HANYA yang
baru. Kalau satu baris berisi seluruh akumulator, ini balik ke O(n^2).

URUTAN YANG WAJIB DIPERHATIKAN saat commit
-------------------------------------------
    1. tulis byte aset gambar, lalu fsync
    2. append baris delta ke segmen, flush + fsync
    3. ganti manifest.json secara atomik (tulis sementara + os.replace)

Manifest adalah satu-satunya penentu apa yang sah. Kalau proses mati
di antara (2) dan (3), baris yang sudah ditulis diabaikan - resume
kembali ke tick sebelumnya. Itu benar: kehilangan satu tick jauh lebih
baik daripada membaca state setengah jadi.
"""

from __future__ import annotations

import json
import os
import shutil
import tempfile
import time

# Batas satu segmen. Dipindah ke segmen baru supaya satu file tidak
# tumbuh tanpa batas dan supaya `manifest.json` tidak memuat daftar
# terlalu panjang.
SEGMENT_MAX_BYTES = 1 << 20  # 1 MiB

VERSION = 1

# Error penolakan resume. Sengaja kelas sendiri supaya pemanggil bisa
# membedakan "checkpoint tidak bisa dipakai" dari "konversi gagal".
class CheckpointRejected(Exception):
    """Checkpoint tidak cocok dengan dokumen sekarang, atau rusak."""


# Batas minimum kerja sebelum checkpoint pertama ditulis, dalam
# MILIDETIK di dalam page loop (bukan total conversion, supaya biaya
# tetap import tidak ikut terhitung).
#
# Angka 50 bukan tebakan. Dasarnya dua pengukuran:
#
#   * Memilih ulang file di device ini butuh 1557 ms (742 ms membuka
#     picker SAF, lalu 815 ms dari file ditekan sampai halaman
#     Konfirmasi tampil). Angka itu TIDAK bergantung pada ukuran
#     dokumen, jadi inilah yang sebenarnya dihemat oleh resume - bukan
#     mengulang parse. Untuk PDF, parse cuma ~2-36 ms per halaman di host.
#
#   * Biaya tulis checkpoint di PERANGKAT terukur 7,605 ms per commit
#     (30,42 ms untuk 4 commit pada dokumen 48 halaman).
#
# KOREKSI 2026-10-02 pada versi lama blok ini: angka "0,5-0,8 ms warm dan
# ~2,75 ms untuk tulis pertama" berasal dari `spike/thresholds.py`, dan
# angka itu TIDAK sebanding dengan biaya tulis produksi - fungsi spike
# tidak melakukan flush, fsync, maupun os.replace, sedangkan
# `_commit_inner` melakukan ketiganya. Selisihnya terukur 3x sampai 15x.
# Jangan memakai angka spike sebagai pembanding.
#
# Konsekuensi disengaja: karena yang dihemat adalah interaksi picker,
# ambangnya harus RENDAH. Ambang tinggi akan membuang 1557 ms itu tepat
# untuk dokumen sedang yang paling terluka oleh pilih-ulang.
#
# CATATAN hasil kill-test device (selesai): ambang ini BELUM direvisi
# setelah invariant absolut dipasang. Yang diketahui sekarang: deck
# kecil yang di host tidak pernah menyentuh ambang ini bisa, di
# perangkat, melewatinya - karena ambangnya diukur dalam ms perangkat.
# Angka perangkat untuk PPTX belum pernah diukur sama sekali.
DEFAULT_MIN_WORK_MS = 50.0

# ---------------------------------------------------------------------------
# ANGGARAN OVERHEAD CHECKPOINT - ABSOLUT, BUKAN PERSENTASE
# ---------------------------------------------------------------------------
#
# Keputusan 2026-10-02, menggantikan aturan "overhead I/O <= 2%".
#
# Alasan penggantiannya, karena persentase mengukur satuan yang salah.
# Menulis 10 ms memberi 50% overhead pada dokumen yang cepat dan 2% pada
# dokumen yang lambat: biaya absolutnya identik, artinya sama sekali
# berbeda. Persentase tidak bisa membedakan "mahal tapi tidak terasa"
# dari "murah tapi terasa". PDF cocok hanya secara kebetulan, karena
# tulisannya murah. PPTX tidak - writer-nya sendiri 17-22% dan aset
# gambar menambah 3,4 ms per gambar.
#
# `DEFAULT_MAX_WRITE_MS` adalah NILAI KERJA, bukan angka final. Host
# adalah BATAS BAWAH untuk perangkat: `min_work_ms` mengukur waktu, jadi
# mesin yang lebih lambat menghasilkan commit pertama yang lebih awal dan
# jumlah commit yang lebih banyak. Terukur pada fixture yang sama:
# 10, 3, 3, 3, 4 commit dalam lima run pada satu mesin.
#
# N = 200, PROVISIONAL - belum final. Alasannya pengukuran perangkat,
# bukan tebakan. Pada deck 150 slide dengan cap `// 8`:
#
#     write_ms 93,85   di 6 commit   (terukur di perangkat)
#
# Pada host cap yang sama memberi 78,83 ms, yaitu 79% dari N = 100 -
# aman. Di perangkat N = 100 sudah terlampaui sebesar 74% pada satu
# titik berisiko, jadi N = 100 tidak realistis untuk PPTX di sini.
# 200 = 2x write_ms terukur, jadi marginnya realistis tanpa terlalu
# longgar.
#
# BATAS YANG MENGAPA BELUM FINAL: nurunanya dari SATU titik berisiko
# di perangkat (interval 18, projected 174,3 ms). Satu titik bukan
# distribusi. N dikunci setelah sampel projected di interval 16-18
# cukup, dan sampel itu harus diambil pada N = 200 - mencampur sampel
# N = 100 dengan N = 200 menghasilkan angka yang tidak mewakili apa pun.
DEFAULT_MAX_WRITE_MS = 200.0

# Pita kendali terhadap plafon. `_retune` bekerja pada PROYEKSI total
# menulis, bukan pada rasio ke kecepatan dokumen - itulah inti perbaikan.
# Mulai memperbesar interval saat proyeksi menyentuh 80% plafon, dan
# mulai memperkecilnya lagi saat proyeksi turun di bawah 40%.
_WRITE_HIGH_WATER = 0.80
_WRITE_LOW_WATER = 0.40

# Nama format -> satuan elemen besarnya. Sama dengan progress.GRANULARITY,
# tapi dicetak di sini supaya checkpoint.py tidak menarik dependensi ke
# progress.py (yang butuh bridge Kotlin).
_ELEMENT_UNIT = {
    "docx": "paragraf",
    "pptx": "slide",
    "xlsx": "sheet",
    "pdf": "halaman",
}

# Pembagi interval cap per format.
#
# KEDUA FORMAT SEMENTARA DI 8, dan itu keputusan sementara - bukan
# penolakan `// 16` untuk PPTX.
#
# `pdf` 8. Terbukti di perangkat pada tiga occasion, tidak ada alasan
# menyentuhnya.
#
# `pptx` pernah diuji di 16 (commit fe56ca7) lalu dikembalikan ke 8.
# Alasannya urutan pengukuran, bukan rasa:
#
#   - `// 16` BELUM PERNAH diukur di perangkat.
#   - `// 8` sudah: projected 174,3 ms di interval 18, margin 118% di
#     atas ambang 80. Aman dari pita mati di sana.
#   - `// 16` menambah commit sekitar 50%, jadi projected naik lagi,
#     sementara `// 8` sudah 174% dari N = 100.
#
# Jangan pakai yang belum diukur sebelum yang sudah diukur selesai diuji.
# `// 16` menunggu N final. Yang perlu diubah lebih dulu adalah N, bukan
# cap.
#
# Yang perlu dibedakan: `// 16` ini BUKAN penolakan. Ia masih kandidat,
# dan data yang akan dibutuhkannya sudah tercatat di plan.
#
# Format yang tidak ada di sini memakai default. Mengubah angka di
# tabel ini adalah keputusan produk, bukan tweak.
_INTERVAL_DIVISOR = {
    "pdf": 8,
    "pptx": 8,
}
_INTERVAL_DIVISOR_DEFAULT = 8


def granularity_for(fmt):
    """Satuan elemen besar untuk format ini."""
    return _ELEMENT_UNIT.get((fmt or "").lower(), "elemen")


def _home():
    return os.environ.get("HOME") or os.getcwd()


def checkpoint_root():
    return os.path.join(_home(), "checkpoints")


def checkpoint_dir(checkpoint_id):
    return os.path.join(checkpoint_root(), checkpoint_id)


def _fsync_dir(path):
    """Pastikan rename di direktori benar-benar sudah masuk disk."""
    try:
        fd = os.open(path, os.O_RDONLY)
    except OSError:
        return
    try:
        os.fsync(fd)
    except OSError:
        pass
    finally:
        os.close(fd)


def _write_json_atomic(path, obj):
    """Tulis JSON lewat file sementara lalu rename."""
    directory = os.path.dirname(path)
    fd, tmp = tempfile.mkstemp(dir=directory, prefix=".manifest-",
                               suffix=".tmp")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as fh:
            json.dump(obj, fh, ensure_ascii=False, default=str)
            fh.flush()
            os.fsync(fh.fileno())
        os.replace(tmp, path)
    except BaseException:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise
    _fsync_dir(directory)


def read_manifest(checkpoint_id):
    """Baca manifest, atau None kalau belum ada / rusak parah."""
    path = os.path.join(checkpoint_dir(checkpoint_id), "manifest.json")
    try:
        with open(path, "r", encoding="utf-8") as fh:
            return json.load(fh)
    except (OSError, ValueError):
        return None


def list_checkpoints():
    """
    Semua checkpoint yang punya manifest, terbaru lebih dulu.

    Filter dilakukan di PEMBACA manifest, bukan di nama folder: folder
    bisa ada tanpa manifest yang sah kalau proses mati persis saat
    menulis manifest, dan folder seperti itu tidak boleh muncul
    sebagai "bisa dilanjutkan".
    """
    root = checkpoint_root()
    out = []
    try:
        names = os.listdir(root)
    except OSError:
        return out
    for name in names:
        man = read_manifest(name)
        if not man or man.get("version") != VERSION:
            continue
        out.append(man)
    out.sort(key=lambda m: m.get("updated_ms") or 0, reverse=True)
    return out


def drop_checkpoint(checkpoint_id):
    """
    Hapus checkpoint dan semua isinya. Tidak error kalau tidak ada.

    MENGEMBALIKAN DAFTAR FILE YANG TERSISA, supaya pemanggil bisa
    melaporkan kegagalan yang selama ini hilang. `shutil.rmtree` dengan
    `ignore_errors=True` menelan semuanya tanpa jejak - termasuk "file
    sedang dibuka" di Windows, yang gejalanya satu `seg-*.jsonl` tertinggal
    per konversi yang sukses. Daftar kosong berarti benar-benar bersih;
    itu satu-satunya cara agar tahu penghapusan berhasil.
    """
    path = checkpoint_dir(checkpoint_id)
    shutil.rmtree(path, ignore_errors=True)
    if not os.path.exists(path):
        return []
    sisa = []
    for root, _dirs, files in os.walk(path):
        for name in files:
            sisa.append(os.path.relpath(os.path.join(root, name), path))
    return sorted(sisa)


def _source_signature(path):
    try:
        st = os.stat(path)
    except OSError:
        return None
    return {
        "size": int(st.st_size),
        # Detik, bukan nanodetik: yang kita bandingkan cuma "dokumennya
        # masih yang sama", dan presisi milidetik tidak menambah
        # keamanan - malah menambah peluang false reject.
        "mtime": int(st.st_mtime),
    }


def _merge_payload(acc, incoming):
    """
    Gabungkan satu payload delta ke akumulator state per format.

    Dua aturan konvensi, dan hanya dua:
      - nilai LIST di-append, jadi state per format bisa tumbuh seiring
        elemen yang diproses
      - nilai selain list di-timpa, jadi counter atau posisi terakhir
        menang

    Perubahan TIPE pada kunci yang sama DITOLAK. Itu bentuk kerusakan
    yang paling berbahaya di sini: kalau dibiarkan, resume akan
    merakit output dari state separuh lama dan separuh baru, tidak ada
    error, tidak ada traceback, dan hasilnya hanya diam-diam salah.
    """
    if incoming is None:
        return
    if not isinstance(incoming, dict):
        raise CheckpointRejected("payload checkpoint bukan objek")
    for key, val in incoming.items():
        if key not in acc:
            acc[key] = list(val) if isinstance(val, list) else val
            continue
        lama_list = isinstance(acc[key], list)
        baru_list = isinstance(val, list)
        if lama_list != baru_list:
            raise CheckpointRejected(
                "payload checkpoint berubah tipe pada kunci %r" % (key,))
        if baru_list:
            acc[key].extend(val)
        else:
            acc[key] = val


def load_state(checkpoint_id, source_path):
    """
    Muat state yang cukup untuk melanjutkan loop.

    Melempar [CheckpointRejected] kalau checkpoint tidak cocok dengan
    dokumen sekarang. Alasannya penting: file di storage internal bisa saja
    sudah diganti user, dan melanjutkan parser dengan state dari dokumen
    lain menghasilkan markdown yang campuran dua dokumen tanpa error
    sama sekali.
    """
    man = read_manifest(checkpoint_id)
    if not man:
        raise CheckpointRejected("checkpoint tidak ditemukan")
    if man.get("version") != VERSION:
        raise CheckpointRejected("versi checkpoint tidak cocok")

    sig = _source_signature(source_path)
    if sig is None:
        raise CheckpointRejected("dokumen sumber tidak ada")
    if man.get("source_size") != sig["size"] or \
            man.get("source_mtime") != sig["mtime"]:
        raise CheckpointRejected("dokumen sumber sudah berubah")

    root = checkpoint_dir(checkpoint_id)
    blocks = []
    pages_info = []
    images = []
    # State per format tinggal di dalam `payload`. Kunci lama di atas
    # (blocks, page_info, images) TIDAK disentuh: itu jalur baca yang
    # sudah dipakai PDF dan sudah hijau tiga kali.
    payload = {}

    for seg in man.get("segments") or []:
        path = os.path.join(root, seg["name"])
        # Hanya boleh baca sampai panjang yang tercatat di manifest.
        # Byte setelah itu berasal dari penulisan yang tidak selesai.
        try:
            with open(path, "rb") as fh:
                data = fh.read(int(seg.get("bytes") or 0))
        except OSError as exc:
            raise CheckpointRejected("segmen checkpoint hilang: %s" % exc)
        for line in data.split(b"\n"):
            if not line.strip():
                continue
            try:
                delta = json.loads(line.decode("utf-8"))
            except ValueError:
                # Baris rusak di tengah rentang yang SUDAH terkomit
                # berarti checkpoint memang korup - bukan torn write.
                raise CheckpointRejected("segmen checkpoint korup")
            blocks.extend(delta.get("blocks") or [])
            info = delta.get("page_info")
            if info is not None:
                pages_info.append(info)
            images.extend(delta.get("images") or [])
            _merge_payload(payload, delta.get("payload"))

    assets = os.path.join(root, "assets")
    blobs = {}
    for item in (man.get("collector") or {}).get("items") or []:
        name = item.get("name")
        if not name:
            continue
        try:
            with open(os.path.join(assets, name), "rb") as fh:
                blobs[name] = fh.read()
        except OSError:
            # Aset hilang = payload tidak bisa direproduksi. Fail keras:
            # melanjutkan tanpa byte gambar akan menghasilkan zip yang
            # kehilangan aset, dan itu gagal SENYAP.
            raise CheckpointRejected("aset checkpoint hilang: %s" % name)

    return {
        "blocks": blocks,
        "pages_info": pages_info,
        "images": images,
        "images_detected": int(man.get("images_detected") or 0),
        "outline_used": int(man.get("outline_used") or 0),
        "committed": int(man.get("committed") or 0),
        "collector": man.get("collector") or {},
        "blobs": blobs,
        "payload": payload,
    }


class CheckpointWriter:
    """
    Penulis checkpoint yang dipakai loop konverter.

    Dipakai lewat context manager:

        with CheckpointWriter(id, "pdf", path) as ck:
            ck.begin(total_elements=400)
            ...
            ck.commit(element_index=10, delta={...})

    `commit` TIDAK pernah melempar ke pemanggil. Kegagalan menulis
    checkpoint tidak boleh menghentikan konversi - user tetap harus
    mendapat hasil, yang hilang cuma kemampuan melanjutkan nanti.
    Kegagalan dicatat di `last_error` supaya bisa dilaporkan.
    """

    def __init__(self, checkpoint_id, fmt, source_path, source_name,
                 element_unit, min_work_ms=50.0,
                 max_write_ms=DEFAULT_MAX_WRITE_MS):
        self.checkpoint_id = checkpoint_id
        self.fmt = fmt
        self.source_path = source_path
        self.source_name = source_name
        self.element_unit = element_unit
        self.min_work_ms = float(min_work_ms)
        # Plafon absolut (L1). Per dokumen, bukan per elemen.
        self.max_write_ms = float(max_write_ms)
        self.root = checkpoint_dir(checkpoint_id)
        self.assets_dir = os.path.join(self.root, "assets")
        self._segment = None      # dict: {"name", "fh", "bytes", "upto"}
        # Daftar segmen milik writer ini, di memori. Sengaja TIDAK dibaca
        # ulang dari manifest: kalau segment yang sedang dibuka ikut
        # terambil dari disk, segmen itu masuk daftar dua kali dan
        # isinya diputar ulang setiap resume.
        self._segments = []
        self._loop_started = None
        self._write_ms = 0.0
        self.interval = 1
        self.committed = 0
        self.last_error = None
        self.writes = 0
        # L2: berapa kali plafon absolut menahan sebuah commit yang
        # seharusnya sudah waktunya. Dan elemen commit pertama, dipakai L3
        # untuk membuktikan plafon tidak mengunda checkpoint pertama.
        self.budget_blocked = 0
        self.first_commit_element = None

    # ------------------------------------------------------------------ api

    def begin(self, total_elements=0, adopt=None):
        """
        Siapkan folder checkpoint. Aman dipanggil ulang.

        `total_elements` boleh 0 di awal: pipeline tidak tahu jumlah
        halaman sebelum dokumennya dibuka. Konverter memanggil
        [set_total] begitu jumlah totalnya diketahui, dan plafon
        interval bergantung pada angka itu.

        `adopt` = daftar segmen dari manifest milik checkpoint yang sama.
        Dipakai saat ME LANJUTKAN pekerjaan yang sama: segmen lama
        disegel dan ticks baru masuk ke segmen baru. Membuka ulang segmen
        terakhir berisiko menimpa isinya kalau ada yang menulis di antara
        pembacaan manifest dan pembukaan file.
        """
        self._loop_started = time.perf_counter()
        self.total_elements = int(total_elements or 0)
        try:
            os.makedirs(self.assets_dir, exist_ok=True)
        except OSError as exc:
            self.last_error = "membuat folder checkpoint: %s" % exc
        if adopt:
            self._segments = [dict(s) for s in adopt]

    def set_total(self, total_elements):
        """
        Beritahu jumlah elemen besar dokumen, begitu diketahui.

        Dipanggil dari dalam konverter. Pipeline tidak bisa
        mengisinya: jumlah halaman baru diketahui setelah dokumen
        dibuka, dan itu terjadi DI DALAM converter.
        """
        self.total_elements = int(total_elements or 0)

    def budget_left_ms(self):
        """Sisa anggaran tulis absolut, dalam ms. Boleh negatif."""
        return self.max_write_ms - self._write_ms

    def due(self, element_index):
        """
        Apakah element ini sudah waktunya di-checkpoint.

        Tiga syarat:

        1. `element_index % interval == 0` - jarak adaptif.
        2. Kerja yang sudah lewat >= `min_work_ms`. Tanpa ini, dokumen
           kecil menyimpan checkpoint yang isinya tidak berarti dan
           kartu "Lanjutkan" muncul untuk pekerjaan yang tidak pernah
           terasa.
        3. SISA ANGGARAN ABSOLUT masih positif.

        Syarat 3 punya kecuali yang wajib, dan kecuali itu adalah lengan
        **L2**: plafon absolut TIDAK BOLEH menahan commit yang PERTAMA.
        Tanpa kecuali ini, L1 terpenuhi secara hampa oleh fitur yang
        tidak pernah menulis apa pun - dokumen besar akan terlihat
        "berhemat" padahal tidak punya satu pun titik resume. Itu
        kegagalan, bukan keberhasilan.
        """
        if self._loop_started is None:
            return False
        if self.budget_left_ms() <= 0 and self.writes > 0:
            self.budget_blocked += 1
            return False
        if element_index % self.interval:
            return False
        elapsed_ms = (time.perf_counter() - self._loop_started) * 1000.0
        return elapsed_ms >= self.min_work_ms

    def commit(self, element_index, delta, collector_state):
        """Tulis satu tick checkpoint. Tidak pernah melempar."""
        if self._loop_started is None:
            return
        if self.first_commit_element is None:
            self.first_commit_element = int(element_index)
        started = time.perf_counter()
        try:
            self._commit_inner(element_index, delta, collector_state)
            self.writes += 1
        except Exception as exc:  # noqa: BLE001
            # Sengaja ditelan. Checkpoint adalah fitur tambahan; kalau
            # gagalnya mematikan konversi, user kehilangan hasil yang
            # sudah hampir selesai demi sesuatu yang tidak dia minta.
            self.last_error = "%s: %s" % (type(exc).__name__, exc)
        finally:
            self._write_ms += (time.perf_counter() - started) * 1000.0
            self._retune()

    def work_ms(self):
        if self._loop_started is None:
            return 0.0
        return (time.perf_counter() - self._loop_started) * 1000.0

    def close(self):
        """Tutup segmen terbuka. Tidak menghapus checkpoint."""
        try:
            self._close_segment()
        except OSError as exc:
            self.last_error = "menutup segmen: %s" % exc

    def discard(self):
        """
        Buang checkpoint. Dipakai kalau konversi selesai.

        Segmen yang masih terbuka ditutup LEBIH DAHUL. Tanpa itu,
        `shutil.rmtree` gagal diam-diam di Windows - file yang sedang
        dibuka tidak bisa dihapus, dan `ignore_errors=True` menelan
        kegagalannya tanpa jejak. Akibatnya satu `seg-*.jsonl` bocor per
        konversi yang sukses, setiap kali.

        TIDAK PERNAH MELEMPAR. Pemanggilnya ada di jalur sukses
        (`api._discard_checkpoint`, dipanggil setelah file hasil benar-benar
        tertulis), jadi melempar dari sini akan membuat dokumen yang sudah
        jadi ikut dianggap gagal.

        Kegagalan tetap dicatat di `last_error`. "Tidak melempar" dan
        "tidak tercatat" itu dua hal berbeda: yang pertama menjaga user
        dapat dokumennya, yang kedua menjaga kita tahu ada yang salah.
        """
        self.close()
        sisa = drop_checkpoint(self.checkpoint_id)
        if sisa:
            self.last_error = ("checkpoint belum bersih, %d file tersisa: %s"
                              % (len(sisa), ", ".join(sisa[:5])))

    # -------------------------------------------------------------- internal

    def _commit_inner(self, element_index, delta, collector_state):
        # (1) byte aset dulu. Manifest tidak boleh pernah menunjuk aset
        #     yang belum ada di disk.
        self._write_assets(delta.get("new_items") or [],
                           delta.get("new_blobs") or {})

        # (2) append baris delta.
        seg = self._ensure_segment()
        row = {
            "p": int(element_index),
            "blocks": delta.get("blocks") or [],
            "page_info": delta.get("page_info"),
            "images": delta.get("images") or [],
        }
        # Payload per format hanya ikut kalau konverter memang
        # mengirimnya. Baris delta PDF TIDAK berubah satu byte pun, jadi
        # jalur yang sudah hijau tiga kali tidak tersentuh - bukan
        # "kemungkinan besar tidak tersentuh".
        payload = delta.get("payload")
        if payload:
            row["payload"] = payload
        line = json.dumps(row, ensure_ascii=False, default=str) + "\n"
        seg["fh"].write(line.encode("utf-8"))
        seg["fh"].flush()
        os.fsync(seg["fh"].fileno())
        seg["bytes"] += len(line.encode("utf-8"))
        seg["upto"] = int(element_index)

        # (3) manifest atomik. Ini yang menentukan apa yang sah.
        self.committed = int(element_index)
        sig = _source_signature(self.source_path) or {"size": 0, "mtime": 0}
        man = {
            "version": VERSION,
            "id": self.checkpoint_id,
            "format": self.fmt,
            "element_unit": self.element_unit,
            "source_path": self.source_path,
            "source_name": self.source_name,
            "source_size": sig["size"],
            "source_mtime": sig["mtime"],
            "element_total": getattr(self, "total_elements", 0),
            "committed": self.committed,
            "segments": self._segment_index(),
            "collector": collector_state,
            # Counter KUMULATIF, bukan delta. Yang ditulis di baris
            # segmen adalah delta; yang ditulis di sini adalah posisi
            # saat checkpoint ini diambil. Membaca balik memakai yang
            # kumulatif, jadi menulis delta di sini membuat
            # `images_detected` selalu kembali ke nilai tick terakhir.
            "images_detected": delta.get("images_detected_total"),
            "outline_used": delta.get("outline_used_total"),
            "interval": self.interval,
            "work_ms": round(self.work_ms(), 1),
            "write_ms": round(self._write_ms, 2),
            "updated_ms": int(time.time() * 1000),
        }
        _write_json_atomic(os.path.join(self.root, "manifest.json"), man)

    def _write_assets(self, new_items, new_blobs):
        for item in new_items or []:
            name = item.get("name")
            blob = (new_blobs or {}).get(name)
            if not name or blob is None:
                continue
            path = os.path.join(self.assets_dir, name)
            tmp = path + ".part"
            with open(tmp, "wb") as fh:
                fh.write(blob)
                fh.flush()
                os.fsync(fh.fileno())
            os.replace(tmp, path)
        if new_items or new_blobs:
            _fsync_dir(self.assets_dir)

    def _ensure_segment(self):
        if self._segment is not None and \
                self._segment["bytes"] < SEGMENT_MAX_BYTES:
            return self._segment
        self._close_segment()
        n = len(self._segments) + 1
        name = "seg-%06d.jsonl" % n
        path = os.path.join(self.root, name)
        fh = open(path, "ab")
        self._segment = {"name": name, "fh": fh, "bytes": 0, "upto": 0}
        return self._segment

    def _close_segment(self):
        if self._segment is not None:
            try:
                self._segment["fh"].close()
            except OSError:
                pass
            self._segment = None

    def _segment_index(self):
        """Daftar segmen untuk manifest: yang sudah seals PLUS yang aktif."""
        idx = [dict(s) for s in self._segments
               if s["name"] != (self._segment or {}).get("name")]
        if self._segment is not None:
            idx.append({
                "name": self._segment["name"],
                "bytes": self._segment["bytes"],
                "upto": self._segment["upto"],
            })
        return idx

    def _projected_write_ms(self):
        """
        Perkiraan total biaya tulis kalau interval sekarang diteruskan
        sampai dokumen selesai.

        INILAH yang membuat invariant ini absolut dan bukan persentase:
        perkiraannya bersatuan ms, dan tidak menyebut kecepatan dokumen
        sama sekali. Versi lama membandingkan `write_ms / work_ms`, jadi
        dokumen yang lambat selalu terlihat "murah" padahal bayarannya
        persis sama.

        Kalau `total_elements` belum diisi, perkiraan jatuh ke biaya
        sekarang - pemanggil yang belum tahu totalnya tidak akan membuat
        controller percaya terlalu murah.
        """
        total = int(getattr(self, "total_elements", 0) or 0)
        if total <= 0 or self.writes <= 0:
            return self._write_ms
        avg = self._write_ms / float(self.writes)
        remaining = max(0, total - self.committed)
        expected_more = remaining // max(1, self.interval)
        return self._write_ms + avg * expected_more

    def _retune(self):
        """
        Sesuaikan jarak checkpoint terhadap ANGGARAN ABSOLUT (L1).

        Tiga lengan, semuanya ditegakkan di sini, bukan hanya di dokumen:

        **L1 - plafon absolut.** Total tulis per dokumen tidak boleh
        melewati `max_write_ms`. Yang dikendalikan adalah PROYEKSI total
        (`_projected_write_ms`), bukan rasio ke `work_ms`. Persentase
        mengukur kecepatan dokumen, bukan biaya checkpoint.

        **L2 - lantai.** Commit PERTAMA tidak boleh ditahan plafon; ia
        dijamin di [due]. Tanpa itu, L1 terpenuhi oleh fitur yang mati.

        **L3 - tidak boleh dicapai dengan mengunda commit pertama.**
        Menambah interval SETELAH commit pertama terjadi tidak bisa
        mengundanya, karena `interval` hanya dibaca di `due()`, dan
        `_retune()` baru jalan sesudah sebuah commit selesai. Jadi
        memperbesar interval demi menghemat biaya BUKAN pelanggaran L3.
        Yang akan melanggar L3 adalah menaikkan interval sebelum commit
        pertama - dan itu tidak mungkin terjadi di sini. Itulah yang
        diuji oleh test L3.

        Plafon `total / 8` tetap berlaku dan tidak diubah: dia yang
        menjaga kegunaan resume. Tanpa plafon, controller terkunci di
        pangkat dua besar dan proses yang mati di halaman 90 harus
        mengulang 27% pekerjaannya.
        """
        cap = self._interval_cap()
        if self.interval > cap:
            self.interval = cap
        if self.writes <= 0:
            # Belum ada data biaya. `_retune` dipanggil dari `finally`
            # `commit`, jadi `writes` sudah bertambah; cabang ini hanya
            # untuk pemanggil lain.
            return
        projected = self._projected_write_ms()
        if projected > self.max_write_ms * _WRITE_HIGH_WATER:
            self.interval = min(self.interval * 2, cap)
        elif projected < self.max_write_ms * _WRITE_LOW_WATER:
            self.interval = max(1, self.interval // 2)

    def _interval_cap(self):
        """
        Plafon jarak checkpoint, dari jumlah elemen dokumen.

        Pembaginya per format - lihat [_INTERVAL_DIVISOR] untuk angka dan
        alasannya. PDF dan PPTX punya profil biaya yang berbeda: pada
        PPTX biaya membuka file mendominasi, sehingga cap yang lebih
        kecil jauh lebih murah daripada yang kelihatan.
        """
        total = int(getattr(self, "total_elements", 0) or 0)
        if total <= 8:
            return max(1, total or 1)
        pembagi = _INTERVAL_DIVISOR.get(
            (self.fmt or "").lower(), _INTERVAL_DIVISOR_DEFAULT)
        return max(1, total // pembagi)
