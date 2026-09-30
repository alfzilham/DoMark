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
#     mengulang parse yang cuma ~0,9 ms per halaman.
#   * Satu tulis checkpoint 0,5-0,8 ms warm dan ~2,75 ms untuk tulis
#     pertama ke direktori baru. Pada 50 ms, overhead terburuk 5,5%
#     sekali, lalu mendekati nol.
#
# Konsekuensi disengaja: karena yang dihemat adalah interaksi picker,
# ambangnya harus RENDAH. Ambang tinggi akan membuang 1557 ms itu tepat
# untuk dokumen sedang yang paling terluka oleh pilih-ulang.
#
# CATATAN untuk SETELAH kill-test device (item 7): angka ini divalidasi
# ulang dengan rasio pypdf device/host yang terukur. Kalau meleset jauh,
# satu baris ini yang direvisi.
DEFAULT_MIN_WORK_MS = 50.0

# Nama format -> satuan elemen besarnya. Sama dengan progress.GRANULARITY,
# tapi dicetak di sini supaya checkpoint.py tidak menarik dependensi ke
# progress.py (yang butuh bridge Kotlin).
_ELEMENT_UNIT = {
    "docx": "paragraf",
    "pptx": "slide",
    "xlsx": "sheet",
    "pdf": "halaman",
}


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
                 element_unit, min_work_ms=50.0):
        self.checkpoint_id = checkpoint_id
        self.fmt = fmt
        self.source_path = source_path
        self.source_name = source_name
        self.element_unit = element_unit
        self.min_work_ms = float(min_work_ms)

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

    def due(self, element_index):
        """
        Apakah element ini sudah waktunya di-checkpoint.

        Dua syarat, dan keduanya penting:

        1. `element_index % interval == 0` - jarak adaptif.
        2. Kerja yang sudah lewat >= `min_work_ms`. Tanpa ini, dokumen
           kecil menyimpan checkpoint yang isinya tidak berarti dan
           kartu "Lanjutkan" muncul untuk pekerjaan yang tidak pernah
           terasa.
        """
        if self._loop_started is None:
            return False
        if element_index % self.interval:
            return False
        elapsed_ms = (time.perf_counter() - self._loop_started) * 1000.0
        return elapsed_ms >= self.min_work_ms

    def commit(self, element_index, delta, collector_state):
        """Tulis satu tick checkpoint. Tidak pernah melempar."""
        if self._loop_started is None:
            return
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
        line = json.dumps({
            "p": int(element_index),
            "blocks": delta.get("blocks") or [],
            "page_info": delta.get("page_info"),
            "images": delta.get("images") or [],
        }, ensure_ascii=False, default=str) + "\n"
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

    def _retune(self):
        """
        Sesuaikan jarak checkpoint supaya overhead I/O tetap di bawah
        anggaran 2% (ARCHITECTURE.md section 8), TANPA mengorbankan
        nilai resume itu sendiri.

        Angka 2% itu hasil pengukuran spike, dan "tiap 2 halaman" yang
        tertulis di plan ternyata bukan jawaban yang benar untuk PDF:
        fixture text-berat memilih 10, fixture gambar-berat memilih 2.

        ADA PERTAHANKAN YANG WAJIB ADA. Tanpa plafon, controller ini
        terkunci di pangkat dua yang besar dan tidak pernah kembali.
        Penyebabnya bisa diukur: rasio
        `write_ms / work_ms` dihitung kumulatif, dan di awal loop
        penyebutnya sangat kecil sementara tulis PERTAMA mahal
        (membuat folder, fsync). Jadi rasio awal selalu jauh di atas 2%,
        interval naik, dan tidak pernah ada kesempatan turun lagi karena
        syarat turun memakai 0,5% - sepuluh kali lebih ketat.

        Terukur: dokumen 96 halaman di host menghasilkan titik checkpoint
        [1, 2, 4, 8, 16, 32, 64] lalu berhenti. Proses yang mati di
        halaman 90 harus mengulang dari 64 - kehilangan 27% pekerjaan.

        Plafonnya bukan angka percobaan, tapi sifat dari resume itu
        sendiri: jarak `interval` berarti proses yang mati secara acak
        rata-rata kehilangan SETENGAH interval. Agar yang hilang
        rata-rata di bawah sekitar 6%, interval tidak boleh lebih dari
        `total / 8`.
        """
        cap = self._interval_cap()
        if self.interval > cap:
            self.interval = cap
        elapsed = self.work_ms()
        if elapsed <= 0 or self._write_ms <= 0:
            return
        overhead = self._write_ms / elapsed
        if overhead > 0.02:
            self.interval = min(self.interval * 2, cap)
        elif overhead < 0.005:
            self.interval = max(1, self.interval // 2)

    def _interval_cap(self):
        """Plafon jarak checkpoint, dari jumlah elemen dokumen."""
        total = int(getattr(self, "total_elements", 0) or 0)
        if total <= 8:
            return max(1, total or 1)
        return max(1, total // 8)
