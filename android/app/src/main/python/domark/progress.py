"""
Kontrak progress reporting (Batch 1).

DIPERTAHANKAN DUA BATASAN DARI SPIKE:

  L1  Balas ke Kotlin harus `json.dumps`, BUKAN `repr`.
      Jalur ini tidak pernah memakai `toString()` pada PyObject, jadi
      masalah FormatException dari spike tidak mungkin terjadi di sini.

  L2  `PyObject` TIDAK BOLEH disentuh di main thread.
      Semua fungsi di modul ini dipanggil dari thread Python
      (Dispatchers.IO). Satu-satunya yang menyeberang ke main thread
      adalah `ProgressBridge.emit`, yang isinya sudah primitif
      (int/str) sebelum dipanggil.

DESAIN KONTRNYA:

  * Dart yang MEMILIKI `jobId`. Dart yang menomori pekerjaan, Dart yang
    menutupnya. Python dan Kotlin tidak pernah membuat id - jadi tidak
    mungkin ada progress dari pekerjaan lama yang bocor ke pekerjaan baru.

  * Python hanya mengirim PRIMITIF: str, int, long. Tidak pernah dict
    atau objek. Kotlin yang menyusun payload dan mengirimkannya. Dengan
    begitu tidak ada serialisasi lintas bahasa sama sekali di jalur
    progress, dan L1 mustahil dilanggar.

  * Progress bersifat MONOTON: `permille` tidak pernah turun, dan
    selalu berakhir tepat di 1000. Kalau sebuah stage gagal, Flutter
    menampilkan state error, bukan progress yang menggantung di 97%.
"""

from __future__ import annotations

# Tabel bobot stage. Angka INI adalah estimasi biaya, bukan hasil
# pengukuran - dan sengaja diletakkan di modul ini, dekat dengan kode
# yang tahu tahapannya. Kalau satu tahap ternyata jauh lebih mahal
# (misal hanya sekarang kita tahu bahwa membangun markdown PDF jauh
# lebih berat daripada men-_parse_ PDF), ubah di sini, bukan di Dart.
#
# Bobot tidak harus berjumlah 100; yang dipakai hanya rasio antar stage.
STAGE_WEIGHTS = {
    # Umumnya berlaku untuk semua format
    "buka": 4,
    "parse": 46,
    "gambar": 12,
    "rakit": 28,
    "tulis": 10,
    "selesai": 0,
}

# Granularitas per format. Ini yang menentukan jarak antar checkpoint,
# jadi memberi batas atas untuk checkpoint resume (lihat Batch 2).
GRANULARITY = {
    "docx": "paragraf",
    "pptx": "slide",
    "xlsx": "sheet",
    "csv": "sheet",
    "pdf": "halaman",
}

# Rangkaian stage yang AKAN dilalui setiap pekerjaan, diketahui dari awal.
#
# Ini harus tetap, bukan dihitung dari stage yang kebetulan sudah terlihat.
# Kalau penyebutnya ikut bertambah setiap kali stage baru muncul, maka
# stage PERTAMA akan selalu terlihat seolah-olah ia stage terakhir - dan
# progress bar melompat ke 100% di detik pertama. Rentang progress hanya
# bisa dihitung kalau denominator-nya sudah pasti sejak awal.
DEFAULT_SEQUENCE = ("buka", "parse", "gambar", "rakit", "tulis")

_FULL = 1000


# Pembatalan bersifat kooperatif: thread lain menandai id pekerjaan, dan
# pekerjaan berhenti di laporan progres berikutnya.
_CANCELLED = set()


class ConversionCancelled(BaseException):
    """User membatalkan. BaseException supaya `except Exception` tidak menelannya."""


def request_cancel(job_id):
    _CANCELLED.add(str(job_id))


def clear_cancel(job_id):
    _CANCELLED.discard(str(job_id))


class ProgressError(Exception):
    """Progress gagal - konverter harus berhenti dan meneruskan error apa adanya."""


def _bridge():
    """
    Ambil bridge Kotlin. Di desktop (test) tidak ada, jadi None - dan
    semua fungsi di modul ini harus tetap bisa jalan tanpa bridge.
    """
    try:
        from com.domark.domark import ProgressBridge
        return ProgressBridge
    except Exception:  # noqa: BLE001 - desktop / test host
        return None


class ProgressReporter:
    """
    Pengirim progress untuk satu pekerjaan konversi.

    Pakai sebagai context manager supaya `done()` selalu terpanggil:

        with ProgressReporter(job_id, "pdf") as prog:
            ...
            prog.stage("parse", done=i, total=n)

    Aman kalau bridge tidak ada (desktop test): semua metode jadi no-op
    tapi perhitungan stage internal tetap jalan, jadi logika progress
    bisa diuji tanpa device.
    """

    def __init__(self, job_id, fmt, enabled=True, sequence=DEFAULT_SEQUENCE):
        self.job_id = str(job_id)
        self.fmt = (fmt or "").lower()
        self.enabled = bool(enabled) and self.job_id != ""
        self._bridge = _bridge()
        # Rencana stage tetap, dipakai sebagai penyebut dari awal.
        self._sequence = tuple(sequence)
        self._total_weight = sum(
            STAGE_WEIGHTS.get(s, 1) for s in self._sequence
        ) or 1
        self._index_of = {s: i for i, s in enumerate(self._sequence)}
        self._current = None
        self._last_permille = 0
        self._counts = {}          # stage -> (done, total) terakhir
        self._on_stage_done = None  # satu kali per stage
        self._on_element = None     # satu kali per elemen besar

    # ------------------------------------------------------------------ API

    def check(self):
        """Hentikan pekerjaan yang sudah dibatalkan."""
        if self.job_id in _CANCELLED:
            raise ConversionCancelled(self.job_id)

    def stage(self, name, done=None, total=None, force=False):
        """
        Laporkan posisi saat ini.

        `done`/`total` progress DALAM stage ini. Kalau `total` tidak
        diketahui, caller's `done` dianggap sudah final untuk stage itu.
        """
        self.check()
        if not self.enabled:
            return
        if name not in self._index_of:
            # Stage di luar rencana. Tetap boleh dilaporkan, tapi di luar
            # rentang perhitungan supaya tidak mengacaukan progress.
            self._raw_emit(name, self._last_permille, done or 0, total or 0)
            return

        # Mundur ke stage sebelumnya dilarang: kalau tidak, progress bar akan
        # lompat bolak-balik saat stage diulang.
        if self._current is None or self._index_of[name] >= self._index_of[self._current]:
            self._current = name

        if done is not None:
            # `total` yang sudah diketahui dari panggilan sebelumnya (misal
            # `stage("parse", done=0, total=len(paragraphs))`) TIDAK BOLEH
            # ditimpa jadi None oleh `element()` yang hanya mengirim `done`.
            # Kalau hilang, `permille()` menganggap stage sudah 100% dan
            # progress bar melompat ke 50% setelah paragraf pertama.
            _, known_total = self._counts.get(name, (None, None))
            self._counts[name] = (done, total if total is not None else known_total)

        self._emit(name, force=force)

    def stage_complete(self, name, total=None):
        """Tandai satu stage beres. Dipanggil konverter sebelum pindah stage."""
        self.check()
        if not self.enabled:
            return
        done, known_total = self._counts.get(name, (None, None))
        # Argumen `total` yang dipanggil caller yang berlaku; nilai di
        # dalam dict hanya cadangan kalau stage ini memang tidak pernah
        # dilaporkan selama konversi berjalan (misal stage gambar pada
        # dokumen tanpa gambar sama sekali).
        tot = total if total is not None else known_total
        # Kalau `done` tidak pernah dilaporkan, stage dianggap 100% saat
        # `tot` diketahui. Tanpa ini frac = 0 dan progress tidak akan
        # pernah sampai 1000.
        if done is None and tot is not None:
            done = tot
        self._counts[name] = (done, tot)
        if self._on_stage_done is not None:
            try:
                self._on_stage_done(name, done, tot)
            except Exception:  # noqa: BLE001 - kegagalan checkpoint tidak boleh mematikan konversi
                pass
        self._emit(name, force=True)

    def on_stage_done(self, cb):
        """
        Hook yang dipanggil saat satu STAGE beres.

        JANGAN dipakai untuk checkpoint resume. Hook ini hanya dipanggil satu
        kali per stage, jadi titik potongnya cuma lima per pekerjaan -
        user yang kehilangan progres di menit ke-9 harus mengulang
        semuanya. Untuk checkpoint pakai [on_element].
        """
        self._on_stage_done = cb

    def on_element(self, cb):
        """
        Hook per-ELEMEN besar (halaman / slide / paragraf).

        Ini yang jadi titik potong checkpoint. Dipanggil dari
        [element], jadi hanya untuk elemen yang memang diproses, dan
        mengikuti `every` yang sama dengan pengiriman progress - tidak
        ada panggilan JNI tambahan.
        """
        self._on_element = cb

    def element(self, stage, index, every=1):
        """
        Dipanggil di dalam loop konverter untuk satu elemen yang selesai.

        `total` TIDAK perlu dikirim di sini. Cukup dilaporkan sekali di
        awal stage; `stage()` menyimpannya dan memakainya untuk semua
        panggilan berikutnya.

        `every` = hanya proses setiap N iterasi. Ini yang menjaga overhead
        tetap kecil: pada file 50 MB dengan 20.000 paragraf, mengemit
        setiap paragraf berarti 20.000 panggilan JNI, yang biayanya lebih
        besar daripada biaya parsing-nya sendiri.
        """
        self.check()
        if not self.enabled:
            return
        if index % every:
            return
        self.stage(stage, done=index)
        if self._on_element is not None:
            try:
                self._on_element(stage, index)
            except Exception:  # noqa: BLE001 - kegagalan checkpoint tidak boleh mematikan konversi
                pass

    def done(self):
        """Paksa progress ke 1000%. Selalu dipanggil, walau ada error."""
        if not self.enabled:
            return
        self._last_permille = _FULL
        self._raw_emit("selesai", _FULL, 1, 1)

    def close(self):
        if self._last_permille < _FULL:
            self.done()

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc, tb):
        # WAJIB: kalau ada exception, progress tidak boleh mengklaim sukses.
        if exc_type is None:
            self.done()
        return False

    # -------------------------------------------------------------- internal

    def permille(self, name):
        """
        Hitung permille keseluruhan dari stage yang sudah selesai.

        Penyebutnya TETAP (`_total_weight`, dihitung dari rencana penuh),
        bukan dari stage yang kebetulan sudah terlihat - kalau tidak, stage
        pertama akan selalu tampil sebagai 100%.

        Monoton dijamin: nilai tidak pernah lebih kecil dari yang pernah
        dikirim, sehingga progress bar tidak pernah mundur.
        """
        done_weight = 0.0
        for s in self._sequence:
            if s == name:
                break
            done_weight += STAGE_WEIGHTS.get(s, 1)

        span = STAGE_WEIGHTS.get(name, 1)
        done, total = self._counts.get(name, (None, None))
        if done is None:
            frac = 0.0
        elif total:
            frac = max(0.0, min(1.0, float(done) / float(total)))
        else:
            frac = 1.0

        value = int(round(((done_weight + span * frac) / self._total_weight) * _FULL))
        value = max(0, min(_FULL, value))
        value = max(value, self._last_permille)
        return value

    def _emit(self, name, force=False):
        done, total = self._counts.get(name, (None, None))
        p = self.permille(name)
        # Skip kalau tidak ada progress baru DAN bukan pemanggilan paksa.
        if not force and p == self._last_permille and not done:
            return
        self._last_permille = p
        self._raw_emit(name, p, done or 0, total or 0)

    def _raw_emit(self, stage, permille, done, total):
        if not self.enabled or self._bridge is None:
            return
        try:
            # Semua argumen di sini primitif. Tidak ada PyObject, tidak ada
            # dict, tidak ada repr. L1 mustahil terjadi di jalur ini.
            self._bridge.emit(
                self.job_id,
                str(stage),
                int(permille),
                int(done),
                int(total),
            )
        except Exception:  # noqa: BLE001
            # Progress TIDAK BOLEH menjatuhkan konversi. Kalau emit gagal,
            # user tetap harus dapat hasil konversinya; yang hilang cuma
            # animasi progress-nya.
            self.enabled = False


def format_of(path_or_fmt):
    """Ambil ekstensi file sebagai format lowercase."""
    name = str(path_or_fmt or "")
    if "." in name:
        return name.rsplit(".", 1)[-1].lower()
    return name.lower()


def granularity_for(fmt):
    """Satuan-elemen besar untuk format ini (lihat GRANULARITY)."""
    return GRANULARITY.get((fmt or "").lower(), "elemen")
