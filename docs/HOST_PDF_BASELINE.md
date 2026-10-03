# Baseline Resume PDF - Bukti Host dan Angka Perbandingan

Berkas ini mencatat apa yang **sudah terbukti** dan apa yang **belum**.
Two hal dicatat terpisah dengan sengaja: yang satu adalah bukti
kebenaran, yang lain adalah angka dasar untuk pembanding device. Keduanya
saja yang diukur di host.

Semua angka di sini diukur pada **host** (Windows, Python 3.11, pypdf
6.19.0). Tidak ada satu pun angka device di berkas ini, dan tidak ada
konversi yang dijalankan di perangkat - kuota device ditahan.

---

## 1. Bukti kebenaran resume (host)

**Yang dibuktikan:** `api.convert_document` dan `api.resume_parse` -
dua entry point yang dipanggil Kotlin lewat Across channel - menghasilkan
dokumen **byte-identik** apakah konversi berjalan sekali dari nol atau
dihentikan di tengah lalu dilanjutkan.

**Test:** `tools/tests/test_resume_host_proof.py`, 103 pemeriksaan, 0 gagal.

### Cara kill disimulasikan

Tiga hal yang membuat simulasi ini tidak sekadar meniru:

1. **`BaseException`, bukan `Exception`.** `pipeline.convert` (baris 210)
   dan `CheckpointWriter.commit` (baris 398) sama-sama punya
   `except Exception` yang luas. Simulasi dengan `Exception` akan ditelan
   dan menghasilkan "konversi gagal dengan rapi" - persis bukan yang
   terjadi saat `am force-stop` membunuh proses.
2. **Dilempar dari dalam `commit`, sesudah commit asli selesai.** Jadi
   proses mati tepat setelah aset ter-fsync, segmen ter-fsync, dan
   manifest ter-ganti atomik. Checkpoint yang tertinggal pasti SAH.
   MenusInject di tengah pembacaan halaman bisa mendarat sebelum
   checkpoint pertama ada, jadi tidak menguji apa pun.
3. **Titik potong direkam, bukan ditebak.** Interval checkpoint adaptif
   bisa melewatinya, jadi halaman yang "tengah" secara aritmetika belum
   tentu punya checkpoint. Test merekam `element_index` setiap commit
   sungguhan, lalu memilih titik potong dari daftar itu.

Tercatat titik commit nyata (elemen, 1-based):

| fixture | titik commit |
| --- | --- |
| `resume_proof_text.pdf` (60 hal) | 4, 6, 8, 14, 21, 28, 35, 42, 49, 56 |
| `resume_proof_tables.pdf` (48 hal) | 1, 2, 4, 6, 12, 18, 24, 30, 36, 42, 48 |
| `resume_proof_images.pdf` (48 hal) | 1, 2, 4, 6, 8, 12, 18, 24, 30, 42 |

Pola 4, 6, 8, 14, 21, 28, ... adalah bukti bahwa interval adaptif benar
berjalan: mulai rapat (1), naik dua kali, lalu terkunci di kelipatan 6
karena plafon `total / 8` mengecekannya.

### Fixture

Tiga PDF 40+ halaman, dibuat oleh `tools/fixtures/gen_resume_proof.py`
(committed, supaya bisa diregenerasi - bukan diunduh). Bentuknya
dipilih karena gagal dengan cara berbeda:

| fixture | halaman | aset | yang diuji |
| --- | --- | --- | --- |
| `resume_proof_text.pdf` | 60 | 0 | akumulator blok saja, tanpa state collector sama sekali |
| `resume_proof_images.pdf` | 48 | 55 | `ImageCollector`: `_per_location`, `_used`, `_next_global`, plus byte aset |
| `resume_proof_tables.pdf` | 48 | 0 | banyak span pendek per halaman yang digabung jadi satu blok; batas blok per halaman |

Ketiganya punya outline bertingkat 1-2-3 DAN halaman tanpa outline
dengan font besar, jadi jalur heading dari outline dan dari heuristik
sama-sama hadir dalam satu dokumen.

### Hasil SHA-256

`pipeline._zip_entry` memakai timestamp tetap (1980-01-01), jadi file
output byte-reproducible dan **file hasil penuh** bisa dibandingkan,
bukan cuma markdown.

| fixture | jenis | SHA-256 file hasil | SHA-256 markdown |
| --- | --- | --- | --- |
| `resume_proof_text.pdf` | md, 38.448 byte | `228b6679b324f9ad267248c58cb6542424c41f4e9d4476725e424af7a9f8fcd8` | sama dengan file hasil |
| `resume_proof_images.pdf` | zip, 2.263.979 byte | `5e84f6f87ff8fe92db6e19fc570a85174838415225c6f7ac15015dcf660f13f2` | `ee625ef387668713c75fed6871f54702035a9d933fb4151fe4f3a24b81069a28` |
| `resume_proof_tables.pdf` | md, 33.352 byte | `5ef71996213e91e3547f806f0b852f8f75d1955e735795b306862d711b41ec80` | sama dengan file hasil |

Nilai di atas adalah nilai A (konversi penuh). Pada SEMUA titik potong -
pertama, tengah, dan terakhir, masing-masing dengan rantai dua kill -
nilai B identik pada:

- SHA-256 file hasil
- SHA-256 markdown
- jumlah aset (55 pada fixture gambar) dan **urutannya**
- SHA-256 tiap aset, dibaca dari dalam zip
- `images_detected`, `images_extracted`, `images_complete`
- `page_count`, `outline_pages_used`

Dua pembanding tambahan yang mungkin tidak jelas perlunya:

- **A == A2**: konversi penuh tanpa writer checkpoint vs dengan writer
  checkpoint. Machinery checkpoint terbukti tidak mengubah output satu
  byte pun, jadi perbandingan A vs B tidak dipengaruhi oleh adanya
  checkpoint yang menulis.
- **A vs B pada `resume_proof_images.pdf` juga memverifikasi
  `_per_location`**. Halaman 40 punya tiga gambar dan halaman 5 punya
  dua; kalau `snapshot()`/`restore()` tidak memulihkan counter per-lokasi,
  aset setelah titik potong akan salah nama dan placeholder di markdown
  tidak lagi cocok dengan file di dalam zip.


### SHA-256 ini milik generator, bukan milik binary yang dikommit

Byte PDF-nya sendiri TIDAK reproducible. `doc.save()` PyMuPDF 1.28.2
menghasilkan byte berbeda setiap kali dipanggil - bahkan dokumen yang
sama di memori, dua kali `save`, sudah menghasilkan SHA-256 berbeda.
Sudah diverifikasi tiga kali regenerate: tiga SHA-256 berbeda untuk
tiap fixture, sementara page content stream-nya hash-nya identik dan
`metadata` tidak memuat `creationDate`. Variasinya ada di trailer PDF.

Yang reproducible adalah bagian yang penting: **file hasil konversi
menghasilkan SHA-256 yang sama di ketiga regenerasi**:

| fixture | SHA-256 file hasil (3x regenerate, sama) |
| --- | --- |
| `resume_proof_text.pdf` | `228b6679b324f9ad267248c58cb6542424c41f4e9d4476725e424af7a9f8fcd8` |
| `resume_proof_images.pdf` | `5e84f6f87ff8fe92db6e19fc570a85174838415225c6f7ac15015dcf660f13f2` |
| `resume_proof_tables.pdf` | `5ef71996213e91e3547f806f0b852f8f75d1955e735795b306862d711b41ec80` |

Konsekuensi praktisnya: hash di tabel adalah sifat **generator**. Kalau
fixture di-regenerate, angka yang dibandingkan ke device tetap sama.
Membandingkan byte fixture antar-regenerasi tidak membuktikan apa pun
dan akan selalu terlihat "berubah".

---

## 2. Baseline waktu parse per halaman (host)

**Kenapa ini dicatat:** `checkpoint.DEFAULT_MIN_WORK_MS = 50.0` sudah
punya dasar yang tercatat (memilih ulang file di device butuh
1.557 ms, independen dari ukuran dokumen). Yang BELUM pernah diuji:
berapa lama pypdf benar-benar mengerjakan satu halaman, sehingga apakah
50 ms itu "cuma satu halaman" atau "sepuluh halaman".

**Cara ukur:** `spike/measure_host_pdf_baseline.py`. Memanggil
`api.convert_document` dengan `job_id` sungguhan, lalu mengintercept
`ProgressReporter.element()` yang dipanggil sekali per halaman di dalam
loop `pdf_conv`. Writer checkpoint DIMATIKAN supaya angka ini murni biaya
parse. Tiga run per fixture; yang dilaporkan adalah run yang totalnya
paling dekat dengan median.

| fixture | total (ms) | median (ms/hal) | p90 | max | dgn gambar (ms/hal) |
| --- | --- | --- | --- | --- | --- |
| `resume_proof_text.pdf` | 543-649 | 8,7-9,8 | 10,8-13,2 | 13,8-31,9 | - |
| `resume_proof_tables.pdf` | 1.844-1.853 | 35,5-35,9 | 36,7-50,8 | 57,3-62,6 | - |
| `resume_proof_images.pdf` | 913-1.067 | 11,1-12,0 | 15,3-17,8 | 21,6-76,1 | 10,0-12,0 |
| `sizing_x12.pdf` (96 hal, sudah ada di repo) | 232-274 | 1,94-2,13 | 2,6-3,7 | 4,3-7,8 | 2,0-2,3 |

Rentang di atas adalah sebaran antar-run pada sesi yang sama, bukan
ketidakpastian statistik. `p90` dan `max` untuk fixture gambar melonjak
karena aset sesekali mendarat di halaman yang sama dengan aset besar -
itulah yang membuat `interval` adaptif perlu ada.

### Turunan: halaman yang sudah selesai saat ambang 50 ms terlampaui

| fixture | halaman pada 50 ms |
| --- | --- |
| `resume_proof_text.pdf` | ~5,6 |
| `resume_proof_tables.pdf` | ~1,4 |
| `resume_proof_images.pdf` | ~4,4 |
| `sizing_x12.pdf` | ~24,8 |

**Bacaan yang jujur dari angka ini:** 50 ms berarti **satu sampai enam
halaman**, tergantung dokumen. Untuk dokumen tabel itu hanya satu
halaman setengah - jadi pada dokumen seperti itu, checkpoint pertama
hampir tidak berarti, dan ambang itu memang terlalu rendah untuk
dokumen tabel. Ini BASELINE, bukan keputusan: angka device belum pernah
diukur, dan keputusan revisi ambang harus menunggu kill-test.

---

## 3. Yang MASIH belum terbukti

Tidak ada satu pun baris di berkas ini yang boleh dibaca sebagai
"fitur resume sudah selesai".

1. **Kill-test di device belum dijalankan.** Semua di atas host. Yang
   belum terbukti: bahwa proses benar-benar bisa dibunuh di tengah
   parse PDF dan checkpoint-nya terbaca kembali setelah proses baru
   start. Butuh kuota device.
2. **Rasio device/host belum terukur.** `DEFAULT_MIN_WORK_MS` masih
   bergantung pada proyeksi host. Angka 2-36 ms/halaman di atas adalah
   base pembanding yang eksplisit, bukan prediksi device - ponsel tidak
   memakai CPU yang sama, dan angka device harus diambil dari
   `spike/measure_host_pdf_baseline.py` yang dijalankan ulang di
   perangkat (atau dari `work_ms` pada manifest checkpoint) saat
   kill-test berjalan.
3. **Kuota belum diperiksa di device.** Urutan "checkpoint dibuang
   sebelum `recordSuccess()`" sudah diuji di host lewat pembacaan
   sumber, tapi belum pernah diamati pada device yang sungguhan.
4. **Format lain belum disentuh.** Hanya `pdf`. `pptx` dan `docx`
   belum punya bukti setara; `xlsx` dikeluarkan dari scope.

---

## 4. Dua temuan dari pembuktian ini

Keduanya ditemukan karena pembuktian host, bukan kebetulan. Keduanya
belum diperbaiki - itu keputusan produk, bukan bagian dari bukti resume
- dan dicatat di sini supaya tidak hilang.

### 4.1 Cabang collision `ImageCollector` tidak terjangkau

`ImageCollector.__call__` (images.py baris 114) punya:

```python
if name in self._used:
    digest = hashlib.sha1(blob).hexdigest()[:4]
    name = "%s-%s.%s" % (base, digest, ext)
```

Cabang itu tidak pernah dieksekusi. `next_index(location)` selalu
menaikkan counter, jadi `page-N-image-M` tidak pernah sama untuk lokasi
yang sama maupun berbeda, dan loop konverter tidak pernah mengulang
halaman. Bukti terukur: 55 aset pada `resume_proof_images.pdf`, **nol**
nama ber-suffix hash.

Implikasinya: dengan konverter sekarang, dua gambar identik di halaman
yang sama menghasilkan `page-10-image-1` dan `page-10-image-2` - dua
file berbeda dengan byte identik. Tidak salah, hanya tidak terkompresi.

Klaim di `spike/make_pdf_fixture.py` bahwa halaman 6 "memaksa suffix
hash4" **tidak benar**: halaman 2 dan 6 punya lokasi berbeda, jadi
namanya `page-2-image-1` dan `page-6-image-1`. Cabang ini hanya hidup
kalau counter per-lokasi diulang - belum pernah ada yang melakukannya.

### 4.2 `CheckpointWriter.discard()` tidak menutup segmen lebih dulu - SUDAH DIPERBAIKI

`discard()` memanggil `drop_checkpoint()` langsung, tanpa `self.close()`
lebih dulu - padahal `close()` ada persis untuk itu dan dipanggil di
jalur error (`pipeline.py` baris 212).

Akibatnya handle file segmen masih terbuka saat `shutil.rmtree` berjalan.
Di Windows itu membuat penghapusan gagal **diam-diam** karena
`ignore_errors=True`, dan satu `seg-*.jsonl` tertinggal. Di Android/Linux
`unlink` file yang sedang dibuka berhasil, jadi ini hanya manifestasi
host.

**Yang tidak rusak:** kontrak UI tetap terpenuhi. `manifest.json`
berhasil dihapus, `list_checkpoints()` tidak mendaftarkan id itu, dan
`load_state()` menolaknya - jadi kartu "Lanjutkan" tidak akan muncul.
Yang bocor cuma satu file per konversi.

**Perbaikan:** `discard()` memanggil `self.close()` lebih dulu.
`drop_checkpoint()` sekarang mengembalikan daftar file yang tersisa, dan
`discard()` mencatatnya di `last_error` kalau tidak kosong - supaya
kegagalan tidak hilang tanpa jejak seperti sebelumnya. `discard()` tetap
tidak melempar, karena pemanggilnya ada di jalur sukses
(`api._discard_checkpoint`) dan melempar akan membuat dokumen yang sudah
tertulis dianggap gagal.

#### Angka: berapa file yang tersisa setelah konversi sukses

Diukur dengan menyuntik `discard()` versi lama ke kelas yang sudah
dimuat, lalu dibandingkan dengan versi sekarang. Tiga skenario x tiga
fixture = 9 pengukuran.

| skenario | fixture | file tersisa, versi lama | file tersisa, versi sekarang |
| --- | --- | --- | --- |
| konversi penuh | `resume_proof_text.pdf` | 1 | 0 |
| konversi penuh | `resume_proof_images.pdf` | 1 | 0 |
| konversi penuh | `resume_proof_tables.pdf` | 1 | 0 |
| kill lalu resume | `resume_proof_text.pdf` | 1 | 0 |
| kill lalu resume | `resume_proof_images.pdf` | 1 | 0 |
| kill lalu resume | `resume_proof_tables.pdf` | 1 | 0 |
| rantai dua kill | `resume_proof_text.pdf` | 1 | 0 |
| rantai dua kill | `resume_proof_images.pdf` | 1 | 0 |
| rantai dua kill | `resume_proof_tables.pdf` | 1 | 0 |

Jadi kebocorannya tepat **satu file per konversi sukses**, dan
perbaikannya menghasilkan 0 di semua skenario termasuk rantai.

Kesalahan pengukuran yang sempat terjadi dan tidak boleh diulang:
versi pertama mengukur dengan menulis ulang `checkpoint.py` di disk. Itu
tidak berpengaruh apa pun - modul sudah ter-import sebelum file ditulis
ulang, jadi yang diukur tetap fungsi yang sudah dimuat, `close()`-nya
termasuk. Semua kolom keluar 0 dan itu terbaca sebagai "sudah bersih"
padahal yang diukur bukan kodenya. Sabotase harus disuntik ke kelas yang
sudah dimuat.

**Test yang menjaga perbaikan ini:** `tools/tests/test_checkpoint_store.py`,
9 pemeriksaan baru (total 28). Sensitifitasnya dibuktikan dengan kontrol
negatif: mencabut `self.close()` membuat 3 pemeriksaan gagal dengan sisa
`['seg-000001.jsonl']`, dan membuat `drop_checkpoint()` tidak melaporkan
sisa membuat 2 pemeriksaan gagal karena `last_error` tidak terisi.
2/2 tertangkap.

---

## 5. Protokol kill-test device (g) - GERBANGNYA DI DALAM DEVICE

**Keputusan metodologi user. Ditulis di sini sebelum kill-test
dijalankan, bukan dicatat mengingat sesudah hasilnya keluar - kalau
dicatat belakangan, hasilnya bisa terlihat lolos dengan alasan yang
salah.**

### 5.1 Hash host BUKAN gerbang lulus

Rencana semula berbunyi "bandingkan SHA-256 device dengan angka host di
berkas ini". Itu **salah** kalau dipakai sebagai gerbang.

Device menjalankan pypdf/PyMuPDF versi Chaquopy, bukan pypdf 6.19.0
host. Kalau hash berbeda, tidak ada yang bisa memastikan apakah itu bug
resume atau cuma perbedaan versi library - dan jawaban yang seperti itu
tidak bisa dipakai untuk memutuskan apa pun.

### 5.2 Gerbang yang benar: D1 == D2, di device yang sama

    D1 = full convert di device  -> SHA-256
    D2 = kill, lalu resume       -> SHA-256
    LULUS kalau D1 == D2

Kedua angka dihitung di perangkat yang sama, jadi perbedaan versi
library saling meniadakan. Yang diukur adalah resume, bukan konverter.

### 5.3 Peran angka host

Angka di berkas ini dipakai sebagai **pembanding informasi tambahan**,
bukan sebagai gerbang:

- Kalau D1 == D2: resume terbukti benar. Kalau D1 ternyata berbeda dari
  hash host, itu perbedaan versi library yang wajar - **dicatat sebagai
  selisih, jangan diperbaiki**.
- Kalau D1 != D2: ada bug resume, apa pun hasil pengukuran device.
  kondisi yang membuat kill-test gagal.
- Selisih D1 terhadap host, bersama `work_ms` dari manifest checkpoint,
  dipakai menghitung rasio device/host untuk menilai ulang
  `DEFAULT_MIN_WORK_MS`. Itu keputusan terpisah, dan terbukti
  ambangnya perlu direvisi TIDAK berarti resume gagal.

### 5.4 Urutan kill-test

1. Convert PDF besar di device sampai selesai penuh. Catat SHA-256 file
   hasil sebagai D1, plus `work_ms` dari manifest checkpoint.
2. Convert ulang dokumen yang sama, lalu `am force-stop` di tengah
   parse.
3. Buka aplikasi. Kartu "Lanjutkan" harus muncul - sekaligus menguji
   syarat gabungan di SPEC.md section 10.1a (Drift punya baris DAN
   Python punya payload untuk jobId yang sama).
4. Tekan "Lanjutkan". Catat SHA-256 file hasil sebagai D2, plus
   `resumed_from` dari balasan.
5. Bandingkan D1 vs D2. Perlu juga: jumlah aset, urutan aset, dan
   `images_extracted`.

### 5.5 Yang TIDAK boleh dilakukan

- Tidak menjalankan konversi lain di device sebelum kill-test selesai.
  Kuota 2 file/hari dan kill-test memakai keduanya.
- Tidak membandingkan hash device ke host lalu menyimpulkan ada bug.
- Tidak merevisi `DEFAULT_MIN_WORK_MS` sebelum D1 == D2 sudah terukur.

## 7. Pengukuran device (kill-test) - HASIL AKHIR YANG SUDAH DIBAYAR

Semua di sini dari `apk` `da0911c` di device `R9RYC0839YH`.
Checkpoint dari percobaan ini disalin ke `spike_fixtures/` sebagai bukti
sebelum foldernya dibersihkan.

### 7.1 Kill berhasil, 0 kuota

| | |
| --- | --- |
| `am force-stop` dikirim | 140 ms setelah `manifest.json` terdeteksi |
| `jobId` | `jmup7s4rc-1` |
| proses setelah kill | mati (PID kosong) |
| file hasil baru | tidak ada - konversi benar terhenti |
| kuota | `usage_count` tetap 1 - **kill attempt = 0 kuota** |

### 7.2 Angka mentah dari manifest

| field | nilai |
| --- | --- |
| `element_total` | 48 |
| `committed` (= `element_index`) | 6 |
| `work_ms` | 664.9 |
| `interval` | 6 |
| `write_ms` | 30.42 |
| `images_detected` / `outline_used` | 0 / 1 |
| `segments` | `seg-000001.jsonl`, 4166 byte, `upto: 6` |
| `collector` | kosong - benar, fixture tabel tanpa gambar |
| isi `assets/` | kosong - benar |

### 7.3 Rasio device/host

    device_ms_per_page = work_ms / element_index = 664.9 / 6 = 110.8167 ms/halaman
    rasio              = 110.8167 / 35.7         = 3.1041

**Perangkat 3.10x lebih lambat dari host** untuk fixture tabel.

Proyeksi total: 48 x 110,82 = 5.319 ms = **5,32 detik**, konsisten dengan
batas atas < 5 detik yang terukur dari selisih `last_reset_at` ->
`created_at` pada D1.

### 7.4 Titik commit NYATA, dibaca dari segmen

Manifest hanya menyimpan commit terakhir. Segmen menyimpan semuanya:

    titik commit device = [1, 2, 4, 6]
    interval tercatat  = 6   (plafon total/8 = 48/8 = 6)

Dua hal yang terverifikasi dari sini:

1. **Controller adaptif bekerja di device.** Pola `1, 2, 4, 6` sama
   dengan pola host `1, 2, 4, 6, 12, 18, ...`, dan interval **berhenti
   tepat di plafon**. Tanpa plafon ia akan meratchet ke pangkat besar -
   persis kegagalan yang dicegah di ARCHITECTURE.md section 8.
2. **Checkpoint PERTAMA ditulis di ~111 ms** (element 1 x 110,8 ms),
   bukan di 660 ms. Angka 664,9 ms adalah posisi saat detektor saya
   pertama **melihat** manifest, di element 6.

Koreksi ini penting untuk interpretasi: poll 100 ms ditambah
round-trip adb ~100-200 ms per panggilan sudah cukup untuk **melewati
commit pertama**. Jadi "manifest terlihat di 665 ms" bukan berarti
"checkpoint pertama muncul di 665 ms".

### 7.5 Overhead I/O terukur

    write_ms / work_ms = 30.42 / 664.9 = 4,58%

Di atas anggaran 2% yang berlaku waktu itu - anggaran itu sudah
dibatalkan 2026-10-02. Yang membuat `interval` naik adalah
rasionya sendiri; sistem merespons
dengan benar (naik dari 1 ke 2 ke 4, lalu berhenti di plafon 6).

### 7.6 BUG yang ditemukan percobaan ini

**STATUS: SUDAH DIPERBAIKI.** `_onProgress` sekarang memanggil
`observe()`, dan test yang mengunci kedua perbaikan ada di
`test/checkpoint_test.dart` dan `test/features/convert/conversion_controller_test.dart`.
Bagian di bawah ini adalah catatan historis, bukan kondisi
sekarang - bacalah sebagai "sebelum diperbaiki".

`conversion_checkpoints` = **0 baris**, padahal sisi Python sah.
Jadi **syarat pertama** gerbang kartu gagal.

Akar masalah: `ConversionController._onProgress` memanggil
`checkpointRecorder?.note(event)`, dan `note()` **tidak pernah memulai
debounce** - hanya `observe()` yang melakukannya. `store.save()` hanya
dipanggil dari `flush()`, yang dipanggil `observe()`, `finish()`, atau
`fail()`. `observe()` **tidak dipanggil di mana pun** di `lib/`.

Konsekuensi: baris Drift hanya ditulis di jalur sukses/gagal normal.
`am force-stop` membuat keduanya tidak jalan. Jadi kartu "Lanjutkan"
tidak akan pernah muncul setelah kill.

**Kenapa test host tidak menangkap:** proof host memanggil entry point
Python langsung; bug ini di lapisan Dart. Dan `checkpoint_test.dart`
memanggil `note()` lalu segera `fail()`, sehingga baris muncul karena
`flush()` di dalam `fail()` - bukan karena `note()`. Test terlihat
membuktikan "note() merekam progres", padahal tidak.

---

### 7.7 ~~Overhead I/O di device - TEMUAN TERBUKA~~ - SUDAH DIGANTIKAN 2026-10-02

> **ANGGARAN PERSENTASE 2% DIBATALKAN.** Bagian ini diarsipkan apa
> adanya sebagai catatan pengukuran. Angka 4,58% dan 1,57% **tetap
> berlaku sebagai fakta**, tapi tidak ada satu pun yang lagi menjadi
> syarat: `%` mengukur kecepatan dokumen, bukan biaya checkpoint.
> Penggantinya adalah plafon **absolut dalam ms**, dengan lengan lantai
> supaya tidak bisa dipenuhi dengan mematikan fitur.
> Lihat `docs/IMPLEMENTATION_PLAN.md` bagian "ANGGARAN OVERHEAD: DARI
> PERSENTASE KE ABSOLUT" dan `ARCHITECTURE.md` section 8 butir 4a.
>
> **ANGKA ABSOLUT YANG TERUKUR DI PERANGKAT: 30,42 ms untuk 4 commit
> = 7,605 ms per commit.** Angka inilah yang menggantikan Consideration
> persentase di sini.
>
> **TAPI ANGKA ITU DIUKUR DENGAN ATURAN LAMA.** Setelah `_retune()` diubah
> dari persentase ke absolut (2026-10-02), biaya tulis diukur ulang dengan
> `spike/measure_write_budget.py` dan hasilnya **berbeda**: ketiga fixture
> PDF sekarang berada di 51,8 sampai 58,2 ms (median), dengan commit
> 22 sampai 24 kali. Nomor 30,42 ms hanya berlaku untuk aturan lama dan
> hanya untuk perangkat; jangan dipakai sebagai pembanding dengan angka
> baru. Yang membandingkan keduanya secara sah adalah kolom absolut,
> bukan kolom persen.

Keputusan yang disetujui (ARCHITECTURE.md section 8 butir 4): interval
checkpoint PDF adaptif dengan **target overhead I/O <= 2%**.

Kata "target" itu ambigu, dan ambiguitasnya justru inti temuan ini:

| bacaan | angka | hasil |
| --- | --- | --- |
| **A** - rata-rata dokumen utuh | 1,57% | terpenuhi |
| **B** - tidak pernah > 2% di titik mana pun | 4,58% | **terlanggar di awal** |

Kedua bacaan sah. **Belum diputuskan** mana yang dimaksud keputusan
#2, dan itu keputusan user.

#### Dua angka, dengan label yang benar

| | nilai | status |
| --- | --- | --- |
| rasio kumulatif 6 halaman pertama | **4,58%** | **TERUKUR** di device |
| rasio dokumen utuh | **1,57%** | **PROYEKSI**, bukan pengukuran |

Proyeksi 1,57% dihitung dari 4 sampel memakai pola interval host
(`1, 2, 4, 6` lalu kelipatan 6) dan biaya tulis per commit 7,605 ms:

    7,605 ms x 11 commit = 83,7 ms tulis
    48 halaman x 110,8167 ms = 5.319 ms kerja
    83,7 / 5.319 = 1,57%

#### Mengapa dua angka itu berbeda

Rasio kumulatif **menurun** seiring bertambahnya pembagi: biaya tulis
relatif tetap (7,605 ms per commit) sementara akumulasi kerja bertambah.
Jadi puncaknya ada di **awal** dokumen, bukan di akhir. 4,58% adalah
nilai di titik itu - bukan nilai dokumen.

#### Mengapa proyeksi ini konservatif

Manifest menunjukkan hanya ada **satu** segmen, `seg-000001.jsonl`, untuk
6 elemen ter-commit; isinya 4 baris commit (`1, 2, 4, 6`). Jadi biaya
per commit yang dipakai sudah **termasuk biaya pembuatan folder** pada
tulis pertama. Mengalikan biaya itu sebelas kali cenderung
**meng-overestimate** overhead dokumen utuh, bukan meremehkannya.

Alasan itulah yang membuat 1,57% punya nilai sebagai indikasi arah.
Tanpa catatan itu, angka itu hanya optimasi tanpa dasar - karena 4
sampel dengan satu punctum adalah dasar yang tipis.

#### KASUS YANG BELUM TERUKUR: dokumen ber-gambar

Pengukuran device satu-satunya adalah fixture **tabel**, yang punya
**nol aset gambar**. Itu kasus paling **murah** yang bisa ada untuk I/O
checkpoint: tidak ada satu pun byte aset yang ditulis, `assets/` kosong
di folder checkpoint.

Anggaran 2% yang berlaku waktu itu disetujui untuk dokumen
**secara umum**, dan sudah digantikan plafon absolut. Fixture
`resume_proof_images.pdf` punya **55 aset / 4,36 MB** dan **TIDAK PERNAH
DIUKUR di device**. Biaya tulisnya sama sekali berbeda, karena setiap
commit yang membawa aset baru harus menulis dan fsync byte gambarnya
dahulu. Itu justru kasus **terburuk** untuk I/O checkpoint, dan paling
menentukan apakah anggaran biaya realistis - dalam ms, bukan
persen.

Jadi "tidak ada deviasi" dari satu pengukuran pada kasus terbaik adalah
prematur. Anggaran harus menahan kasus terburuk.

#### Status

**BELUM DIPUTUSKAN.** Butuh dua hal:

1. Interpretasi user: bacaan A atau bacaan B?
2. Pengukuran device pada fixture ber-gambar.

Tidak ada kode yang diubah untuk ini. Item ini sengaja dibiarkan
terbuka, dan ditandai sebagai temuan terbuka di
`IMPLEMENTATION_PLAN.md`.

### 7.8 Atribusi penyebab kartu "Lanjutkan" - BELUM TERISOLASI

**Status: TEMUAN TERBUKA. Jangan ditutup tanpa eksperimen.**

#### Gejalanya

Setelah kill-test iterasi 2, drift row dan payload Python keduanya ADA
dan sah, tapi kartu "Lanjutkan" tidak muncul di Home. Logcat kosong.

#### Tiga perubahan yang diterapkan BERSAMAAN

1. `checkpointStoreProvider` dari `Provider` + `databaseProvider.requireValue`
   menjadi `FutureProvider` + `databaseProvider.future`. Tidak bisa melempar.
2. `resume_section.dart` cabang `error:` sekarang melaporkan lewat
   `FlutterError.reportError` sebelum merender `SizedBox.shrink()`.
3. `resumeSupport()` dan `listCheckpoints()` dapat `.timeout(10 detik)`.

#### Hasilnya

Kartu muncul: `resume_proof_tables.pdf - 12 dari 48 halaman, 25% selesai`.
Angkanya cocok dengan manifest Python (`committed=12`, `element_total=48`),
dan kuota tetap `usage_count=1` - nol konversi baru, jadi itu render dari
checkpoint lama, bukan kebetulan.

#### Yang TERBUKTI

Penyebabnya berada di **rantai provider**, bukan di data. Data sudah
terbukti lengkap dan benar sebelum maupun sesudah.

#### Yang BELUM terbukti - dan ini intinya

**Perubahan mana yang memperbaiki tidak diketahui.** Ketiga perubahan
masuk bersama dalam satu build; tidak ada build yang mengisolasi salah
satunya.

Hipotesis `requireValue` **tidak pernah dibuktikan**. Logcat kosong pada
sa itu TIDAK membuktikan apa pun, karena `error: (_, _) => SizedBox.shrink()`
menelan error provider tanpa jejak. Ketiadaan jejak itu adalah gejala,
bukan bukti - inilah yang membuat diagnosis berhenti.

Setelah perbaikan, tidak ada tanda tangan dari ketiga kandidat yang
muncul: tidak ada `Bad state`, tidak ada laporan "masih loading N detik",
tidak ada `ProviderException`.

Jadi `test/checkpoint_coldstart_test.dart` membuktikan **jalur asli tidak
melempar lagi**. Ia tidak membuktikan perubahan mana yang memperbaikinya.

#### PERINGATAN untuk sesi berikutnya

Selisih diff akan terlihat seperti "requireValue adalah penyebabnya".
Itu **belum terbukti dan tidak boleh ditulis sebagai fakta**. Atribusi
butuh eksperimen terpisah - satu perubahan dimatikan per build, kartu
diperiksa - dan itu belum dilakukan. Kalau tidak ditulis di sini, sesi
berikutnya akan membacanya dari diff dan menganggapnya fakta.

#### Efek samping yang ditemukan sambil memperbaiki

Semuanya nyata dan semuanya sudah diperbaiki, tapi dicatat karena
menyentuh perilaku di luar diagnosis:

- `.timeout()` pada panggilan native membuat **timer menggantung** di
  widget test yang mer pumped Home tanpa mock channel, dan `flutter test`
  gagal dengan "A Timer is still pending". Dua berkas test sekarang
  memasang handler `com.domark/converter` yang mengembalikan `{}`.
- `resumableJobsProvider` mengurutkan ulang: mendukung format dicek
  **dulu**, sebelum database dibuka. Versi lama membuka database
  terenkripsi padahal sudah tahu jawabannya `[]`.
- `ResumeSection` jadi `StatefulWidget`. Versi pertama meletakkan
  `Timer` di dalam `build()`, yang menggagalkan tujuh widget test.
  Versi sekarang memeriksa ambang di setiap build, tanpa `Timer`.
- `checkpointStoreProvider` berubah dari `Provider<CheckpointStore>`
  menjadi `FutureProvider<CheckpointStore>`. Tiga override lama di
  `conversion_controller_test.dart` dan `resume_ui_test.dart` disesuaikan
  ke `overrideWith((ref) async => ...)`.

#### Drift row sekarang hanya penanda KEHADIRAN

Posisinya **tertinggal** dan tidak boleh dipakai sebagai sumber
tampilan. Pada iterasi 2 drift row punya `permille=40` dan
`element_index=0`, sementara manifest Python sudah di `committed=12`.

Penyebabnya konsekuensi dari perbaikan `observe()`: event pertama
langsung di-flush, event berikutnya hanya masuk setelah debounce 800 ms
yang tidak sempat fire sebelum proses dibunuh. Kartu membaca dari
manifest Python, dan angka yang tampil benar karena itu.

**Kalau suatu saat tampilan mulai membaca dari drift row, angkanya akan
salah turun** - dan itu akan terlihat seperti bug parse, padahal
menyebabnya pencatatan yang tertinggal.

---

### 7.9 `.timeout(10s)` pada panggilan native - TEMUAN TERBUKA

**Status: BELUM DIPERBAIKI. Arah sudah diketahui, keputusan belum.**

#### Yang diperbaiki, dan efek sampingnya

`.timeout()` diperbaiki pada `resumeSupport()` dan `listCheckpoints()`.
Sebelum itu, panggilan yang tidak pernah selesai membuat provider
menggantung selamanya, dan itu merender nol piksel TANPA error dan TANPA
logcat - bentuknya sama persis dengan "memang tidak ada yang bisa
dilanjutkan".

Trade-off-nya sah: gagal yang terlihat lebih baik daripada menggantung
selamanya.

#### Konsekuensi yang belum ditangani

Begitu timeout memicu **sekali**, `resumableJobsProvider` masuk state
`error`. Selama provider itu **tidak di-invalidate**, kartu "Lanjutkan"
tidak akan muncul lagi **sampai aplikasi ditutup**.

Yang menyakitkan: inisialisasi Chaquopy yang lambat tapi tidak
menggantung. Kalau di perangkat lambat init Python memakan 12 detik,
kartu hilang **sepanjang sesi** - padahal sebelumnya ia akan muncul,
hanya terlambat. Timeout mengubah "terlambat" menjadi "tidak sama
sekali".

#### Arah perbaikan (belum dikerjakan)

Dua opsi, keduanya perlu keputusan:

1. **Retry terbatas** - kalau gagal karena timeout, coba lagi sekali
   setelah jeda. Menyelesaikan kasus "init lambat tapi tidak menggantung"
   tanpa mengubah trade-off "gagal terlihat lebih baik daripada
   menggantung selamanya".
2. **Invalidate otomatis setelah timeout** - lebih sederhana: jadwalkan
   `ref.invalidate(resumableJobsProvider)` setelah N detik sejak timeout.
   Menghemat sumber daya, tapi tidak menolong init yang lambat -
   invalidate sebelum Python siap hanya mengulang kegagalan yang sama.

Retry lebih promising untuk kasus yang diamati, invalidate lebih murah
dan lebih mudah diprediksi. Keduanya belum diuji, dan tidak ada yang
butuh perangkat untuk dievaluasi.

#### Yang BUKAN bagian temuan ini

Test `test/checkpoint_coldstart_test.dart` mengunci bahwa timeout benar
berfungsi (`resumeSupport()` dan `listCheckpoints()` melempar
`TimeoutException`, bukan menggantung). Yang belum ada adalah pengujian
untuk apa yang terjadi SETELAH timeout - itu yang perlu ditambahkan
bersama perbaikannya.

---

## 8. Status verifikasi - baca ini sebelum menyimpulkan apa yang terbukti

### 8.1 SUDAH TERUKUR DI PERANGKAT, dengan angka

| yang diukur | angka |
| --- | --- |
| **Gerbang `D1 == D2 == D3`** | Ketiga resume byte-identik, SHA-256 sama persis, 33.352 byte. D1 = full convert di device, D2 = resume pertama (2026-10-01), D3 = resume kedua (2026-10-02, `resume_proof_tables (3).md`). |
| **`discard()` di jalur resume** | folder `checkpoints/jmupa4jk4-1` hilang setelah resume sukses |
| **Prune checkpoint yatim** | **32 baris -> 0 baris**, dilaporkan `32 drifted` dari 32 baris |
| **Migrasi skema 3 -> 4** | 32 baris lama terbaca setelah installing, tidak ada crash |
| **Kuota** | `usage_count` 1 -> 2, tepat satu tagihan untuk resume yang berhasil |
| **Kill attempt = 0 kuota** | Terbukti 4 kali: `usage_count` tidak bergerak pada setiap `am force-stop`. |
| **Umpan balik Home** | Menekan "Lanjutkan" untuk pertama kalinya menghasilkan sesuatu yang terlihat: halaman "Selesai", **2,0 detik, 33.352 karakter**. Listener Home dan tombol nonaktif selama resume keduanya bekerja. |
| **`source_size` di history** | `conversion_history` id=7 = **646461**. Baris id=6 = 0 sebelum perbaikan. |

Yang terukur prune bisa dibandingkan aritmetikanya:
`32 + M == 32 - 0`, jadi `M = 0` untuk cap. Itu karena prune berjalan lebih
dulu dan mengosongkan tabel.

### 8.2 MASIH HOST-ONLY - jangan dibaca sebagai terbukti di perangkat

| perbaikan | status jujur |
| --- | --- |
| **Cap per identitas dokumen, jalur "menjatuhkan duplikat"** | Jalur "tidak ada yang tersisa" sudah terbukti benar di perangkat. Jalur **"mengelompokkan dan menjatuhkan duplikat" belum pernah jalan di perangkat** - prune selalu mengosongkan tabel lebih dulu, jadi tidak pernah ada dua baris untuk dibandingkan. Terverifikasi di host: 4 test plus 2 kontrol negatif. |
| **Jaring `sourceSize == 0`** | Terpasang dan terverifikasi di host (3 test, kontrol negatif 1/1 tertangkap). **Belum pernah di perangkat**, dan memang tidak bisa: device sudah menjalankan APK yang menulis `source_size` dengan benar, jadi tidak ada lagi baris bernilai 0 yang bisa dijatuhkan. Butuh upgrade pengguna nyata untuk witnessing-nya. |
| **Overhead checkpoint di device** | Angka 4,58% kumulatif terukur **tetap berlaku sebagai fakta**, tapi **tidak lagi menjadi syariat**. Anggaran persentasenya dibatalkan 2026-10-02 dan digantikan plafon absolut dalam ms - lihat `docs/IMPLEMENTATION_PLAN.md` bagian "ANGGARAN OVERHEAD: DARI PERSENTASE KE ABSOLUT". Biaya mutlak yang terukur: **30,42 ms untuk 4 commit, yaitu 7,605 ms per commit**. |

### 8.3 CATATAN METODOLOGI: verifikasi APK terpasang dari `lastUpdateTime`

**Selalu cocokkan `lastUpdateTime` di device dengan jam commit `HEAD`.**
Sekali ini commit sudah ada tapi build dan install tidak, jadi pengukuran
database sebenarnya mengukur kode yang sudah ditinggalkan.

**ANGKA YANG BENAR UNTUK SESI BERIKUTNYA, per 2026-10-02:**

    commit HEAD saat build    : 2026-10-02 18:40:12   (e666891)
    APK lokal dibangun       : 2026-10-02 21:46:55
    device lastUpdateTime    : 2026-10-02 21:48:29   <-- ini yang benar

Kalau `lastUpdateTime` menunjukkan **19:56:45**, itu **APK lama** dari
sesi sebelumnya dan APK `e666891` belum terpasang - persis kondisi yang
sudah pernah menipu sekali (lihat di bawah). Angka 19:56:45 sudah
kedaluwarsa.

Pasang ulang dengan `adb install -r -t`, lalu cocokkan ulang. Perhatikan juga
bahwa nama paketnya `com.domark.domark`, **bukan** `com.domark.mobile` -
salah nama membuat `dumpsys` mengembalikan kosong, dan itu terbaca seperti
"tidak terpasang" padahal sudah terpasang.

Angka yang membongkar kejadian lama:

    commit 16f460c dibuat : 2026-10-01 19:42:36
    APK lokal dibangun    : 2026-10-01 16:26:25     (3 jam 16 menit lebih tua)
    device lastUpdateTime : 2026-10-01 16:27:17     (APK itu terpasang)

Akibatnya: prune dan cap **tidak pernah menyentuh perangkat**. Snapshot
sebelum-sesudah sama-sama 32 baris, dan nol baris `[checkpoint]` di
logcat.

**Tiga nol itu yang membuat ketahuan, bukan screenshot.** Screenshot Home
tanpa kartu terlihat benar, tapi itu akan tetap terlihat dengan kode lama
karena syarat kedua gerbang sudah menolak semua baris - payload Python-nya
sudah tidak ada. Screenshot tidak bisa membedakan "perbaikan bekerja"
dari "kondisi yang memang sudah terpenuhi sebelumnya".

Setelah installing ulang:

    APK dibangun          : 2026-10-01 19:55:34
    device lastUpdateTime : 2026-10-01 19:56:45
    commit HEAD           : 16f460cdb22d21afb0f833c287314036fca2a52b

Pelajaran: **verifikasi build, jangan berasumsi.** `HEAD` sudah commit
tidak berarti device menjalankan `HEAD`.

### 8.4 Celah observabilitas yang ditemukan, dan sudah diperbaiki

`capCheckpointsByDocument()` punya `if (capped > 0)` sebagai gerbang
pencetakan, sementara prune tidak. Di perangkat, prune menghapus 32 baris
lebih dulu, jadi cap tidak menemukan apa-apa, hasilnya nol, dan barisnya
**tidak tercetak**.

Akibatnya cap yang diam tidak bisa dibedakan dari cap yang tidak pernah
jalan - dan prune yang sudah bicara 32 membuat cap yang diam terlihat
"wajar".

Ini bentuk yang sama seperti yang menahan investigasi sepanjang hari:
`SizedBox.shrink()` tidak bisa dibedakan dari hang, dan hang tidak bisa
dibedakan dari daftar kosong. Angka nol yang tidak terlihat sama sekali
dengan tidak ada.

Kedua pelapor sekarang **tanpa syarat**, jadi keduanya bisa dibandingkan,
dan `test/checkpoint_reporting_test.dart` menangkap keluarannya.
Kontrol negatifnya mengembalikan `if (capped > 0)` dan ketiga test
jatuh - bukan gagal compile.

---

### 8.5 TEMUAN (sudah ditutup): `source_size` tidak pernah masuk ke tabel checkpoint - proteksi identitas dokumen tidak pernah aktif

Status: **DITUTUP.** Akar masalah diperbaiki di `84d73a8`, dan jaring yang
menutup keadaan sisanya sudah diputuskan user serta dipasang. Rincian
keputusannya di 8.6.

#### Akar masalahnya BUKAN pembaca, BUKAN path, dan BUKAN baris lama

Ditemukan di perangkat pada 2026-10-02:

    file sumber : /data/user/0/com.domark.domark/files/imported/
                  1790930658235_resume_proof_tables.pdf   (646.461 byte, ADA)
    kolom       : source_size = 0

Rantainya ternyata **utuh** sampai satu baris terakhir:

    conversion_controller.dart  _sourceSizeBytes(path)          ✅ terbaca
    checkpoint_service.dart:544 start(sourceSize:)               ✅
    checkpoint_service.dart:550 _sourceSize = sourceSize        ✅
    checkpoint_service.dart:662 sourceSize: _sourceSize         ✅
    checkpoint_service.dart:175 ConversionCheckpointsCompanion  ❌ TIDAK ADA

`DriftCheckpointStore.save()` membangun companion dengan 14 field, dan
**tidak memuat `sourceSize`**. Kolomnya jatuh ke default Drift, yaitu 0.

#### Ruang lingkup yang sebenarnya

Bukan hanya baris pra-migrasi. Bukan hanya jalur resume. **Setiap baris
checkpoint yang pernah ditulis aplikasi ini** punya `source_size = 0`,
di semua jalur, sejak kolomnya diperkenalkan.

#### Dampaknya pada cap

Cap mengunci identitas dokumen sebagai `(sourceName, sourceSize)`. Dengan
seluruh baris bernilai 0, semua dokumen itu terkunci menjadi
`(nama, 0)`.

Artinya: dua dokumen berbeda dengan nama sama **selalu** terelompok
bersama, dan yang kalah kehilangan progresnya **secara senyap**. Proteksi
identitas dokumen yang disetujui **tidak pernah aktif** - bukan karena
logikanya salah, karena datanya tidak pernah masuk.

#### Yang TIDAK terpengaruh

`source_size_bytes` di `conversion_history` lewat jalur berbeda
(`addConversion`), dan jalur itu tidak putus. Terbukti: id=7 mencatat
646461 sementara `source_size` di checkpoint untuk pekerjaan yang **sama**
mencatat 0. Dua tautan berbeda, status berbeda.

#### Kenapa test tidak menangkapnya - untuk ketiga kalinya

Test memverifikasi nilai ada **di satu lapis sebelum tempat bocornya**.
`ResumePlan` punya `sourceSize`; `CheckpointRecorder` punya `_sourceSize`;
`start()` meneruskannya. Semua benar. Yang tidak pernah diperiksa adalah
apa yang benar-benar ditulis ke SQLite.

Test baru `test/checkpoint_source_size_test.dart` memanggil `save()` lalu
**membaca balik baris** lewat `checkpointFor(jobId)`. Pada kode sebelum
perbaikan ia gagal dengan `Expected: <646461> / Actual: <0>` - persis
gejala perangkat.

#### Pembacaan yang sama, lagi

Skrip yang menambal `save()` mencetak "save() meneruskan
sourceSize" padahal itu cabang fallback - pencetakannya memang meminta
konfirmasi bahwa polanya
tidak cocok. Print itu dibaca secara optimistis sebagai
keberhasilan tanpa memeriksa efeknya. Pola yang sama seperti membaca
"requireValue adalah penyebabnya" dari diff: **proses yang menghasilkan
pesan, bukan hasilnya, yang dijadikan bukti.**

---

## 8.6 KEPUTUSAN USER (2026-10-02) - sudah diputuskan, jangan dibuka lagi

Pertanyaan aslinya dua, dan yang kedua menentukan yang pertama. Jawabannya
berurutan, bukan terpisah.

### Pertanyaan penentu: apakah baris `sourceSize = 0` yang MASIH punya payload bisa bertahan sampai cap berjalan?

**YA. Dan itu bukan hipotesis - urutan dua fungsi itu yang membuktikannya.**

    app start
      -> pruneOrphanCheckpoints(live)   menghapus yang jobId-nya TIDAK ada
                                        di listing payload Python
      -> capCheckpointsByDocument()     berjalan pada baris yang TERSISA,
                                        yaitu baris yang punya payload

Baris 0 yang punya payload **lolos prune** - justru karena punya payload -
lalu **sampai ke cap**, tempat di mana ia akan terkelompok jadi `(nama, 0)`.

Siapa yang punya keadaan itu? Setiap pengguna yang meng-upgrade dengan
konversi yang terputus sebelum hari ini: barisnya legacy (`source_size` 0,
kolomnya baru ada setelah migrasi) dan payload Python-nya masih utuh, jadi
konversinya masih bisa dilanjutkan. Kalau aturan "berhenti saat 0" ikut
dihapus, cap akan mengelompokkan baris-baris legacy bernama sama menjadi satu
dan menghapus titik kembali yang sah - persis penghapusan senyap yang dua
sesi sebelumnya untuk menutup.

Jadi argumen "aturan itu tidak akan pernah aktif, jadi buang saja" runtuh.
Aturan itu tidak hanya mungkin aktif, ia **aktif pada keadaan yang nyata
untuk setiap pengguna yang meng-upgrade**.

### Keputusan 1: jaring TETAP ADA

Aturan "cap berhenti kalau ada baris `sourceSize` yang tidak diketahui" tetap
dipertahankan. Bentuknya: kalau satu pun baris dalam kelompok itu punya
`source_size <= 0`, kelompok itu **dilewati seluruhnya** - tidak satu pun
dijatuhkan, dan dilaporkan lewat `debugPrint` supaya keputusan "tidak
menjatuhkan apa pun" bisa dibaca, bukan hanya disimpulkan dari angka nol.

**Asimetri yang membuat keputusan ini tidak bisa dibantah.** Salah menghapus
berarti progres hilang, tidak dapat dipulihkan, dan tanpa jejak. Berhenti
berarti satu baris SQLite ekstra yang akan ter-prune begitu payload-nya
hilang. Biayanya tidak sebanding.

Cara ini juga menutup keadaan kedua yang menghasilkan angka 0: file sumber
sudah hilang atau tidak bisa dibaca, sehingga `_sourceSizeBytes()`
mengembalikan 0. Dua keadaan yang berbeda itu tidak bisa dibedakan dari
kolomnya - dan tidak perlu dibedakan, karena jaring memperlakukan keduanya
sebagai **"jangan yakinkan"**.

### Keputusan 2: baris lama DIBIARKAN, tidak dimigrasikan

Tidak ada migrasi data. Alasannya bercabang dua, dan keduanya sudah lining up dengan
perilaku yang sudah ada:

- Baris 0 yang **tidak punya payload** sudah dibersihkan prune. Di perangkat
  pada 2026-10-02 prune menghapus 32 dari 32 baris dan menyisakan 0, jadi
  tidak ada sisa dari kelompok ini.
- Baris 0 yang **punya payload** justru harus dibiarkan, dan sekarang sudah
  aman: jaring melindunginya dari cap. Memigrasikannya berarti menebak
  ukuran file untuk dokumen yang mungkin sudah hilang - dan tebakan yang
  salah lebih buruk daripada 0 yang jujur, karena 0 minimal jujur dengan
  sekarang dijaga jaring.

### Test yang mengunci keputusan ini

`test/checkpoint_cap_guard_test.dart`, 3 test:

1. Dua baris legacy, `sourceName` sama, `sourceSize = 0`, **dua-duanya punya
   payload** (path berbeda karena prefix timestamp, seperti impor ulang
   sungguhan). Dibuktikan lebih dulu lewat `pruneOrphanCheckpoints()` yang
   mengembalikan 0 dan tidak menyentuh keduanya, supaya keadaan "punya
   payload sah" benar-benar terbentuk dan bukan asumsi. Setelah itu cap
   dijalankan: wajib mengembalikan 0 dan kedua jobId wajib utuh.
2. Baris legacy 0 tidak menjatuhkan apa pun, bahkan ketika baris lain
   dengan nama sama punya ukuran - yang berukuran di-cap seperti biasa
   (1 dibuang, 1 dipertahankan), yang legacy tetap ada.
3. Kelompok dengan ukuran diketahui tetap di-cap seperti biasa, supaya
   jaring tidak menutup cap yang tidak ada hikmahnya.

Kontrol negatif: aturannya dihapus dari `capCheckpointsByDocument()` -> test
**gagal** (`kode balik = 1`, ditagih oleh asersi, bukan oleh compile error).

### Yang TIDAK berubah dari keputusan ini

Tidak ada kolom nullable, tidak ada migrasi skema, tidak ada penulisan ulang
lapis validasi. Keputusan itu menjawab "bagaimana cap berperilaku", bukan
"bagaimana 0 direpresentasikan" - dan yang kedua tetap tidak berubah karena
tidak ada yang rusak di sana.

---

## 6. APK yang terpasang di device (acuan kill-test)

Kill-test **harus** dijalankan terhadap APK yang tercatat di sini.
Kalau APK-nya berganti tanpa dicatat, hasil kill-test tidak bisa
dikaitkan ke kode tertentu - dan itu persis yang tidak boleh terjadi
saat satu-satunya gate kelulusannya adalah perbandingan D1 == D2.

| | |
| --- | --- |
| Commit | `da0911c` (`fix(checkpoint): close the segment before dropping`) |
| APK | `build/app/outputs/flutter-apk/app-debug.apk`, 265,6 MB, debug |
| Build | `flutter build apk --debug`, 47,8 s |
| Install | `adb install -r -t`, hasil `Success` |
| Device | `R9RYC0839YH` - SM-A075F |
| PID saat pemeriksaan | 3399 |
| Kuota saat build+install | 0/2, tidak disentuh |

### Kenapa rebuild diperlukan setelah commit sebelumnya

`da0911c` hanya mengubah kode Python
(`domark/checkpoint.py`, `pipeline.py`, `progress.py`) plus komentar di
`spike/` dan berkas test. `MainActivity.kt` tidak berubah. Dart tidak
perlu di-build ulang, tapi Chaquopy membundel Python ke dalam APK, jadi
`checkpoint.py` yang baru hanya ada di device setelah build ulang.

### Hasil pemeriksaan (tanpa menjalankan konversi)

| yang dicek | hasil |
| --- | --- |
| `am start` | `Starting: Intent { cmp=com.domark.domark/.MainActivity }` |
| PID | 3399, stabil setelah 10 detik dan setelah screenshot |
| `FATAL EXCEPTION` / `AndroidRuntime` | tidak ada |
| `MissingPluginException` | tidak ada |
| `RenderFlex` / `overflowed` | tidak ada |
| `E/flutter` / `Unhandled exception` | tidak ada |
| Exception di proses app (Python/Chaquopy) | tidak ada |
| Baris E/W milik app | hanya `E m.domark.domark [perfctl]`, logging performa Samsung, bukan dari kode aplikasi |

### Kartu "Lanjutkan" TIDAK muncul - dan itu BENAR

Home tampil normal, dan area kartu kosong. Itu hasil yang **diharapkan**,
bukan cacat: syarat tampil di SPEC.md section 10.1a adalah Drift punya
baris checkpoint DAN Python punya payload untuk `jobId` yang sama.
Belum ada konversi yang dijalankan di device, jadi belum ada checkpoint,
jadi syarat pertama tidak terpenuhi. `resumableJobsProvider` mengembalikan
daftar kosong dan `ResumeSection` mengembalikan `SizedBox.shrink()`.

Kartu yang muncul tanpa payload Python justru yang harus dianggap bug -
tombol yang gagal saat ditekan lebih merusak kepercayaan daripada tidak
menampilkan apa pun. Kalau kartu ini muncul tanpa ada kill-test, itu
tanda ada checkpoint yatim, dan penyebabnya harus dicari - bukan
dianggap keberhasilan.

### 6.1 Fixture untuk kill-test: sudah ada di device

| | |
| --- | --- |
| Nama file | `resume_proof_tables.pdf` |
| Lokasi di device | `/sdcard/Download/resume_proof_tables.pdf` |
| Ukuran | 646.461 byte (0,62 MB) |
| SHA-256 di device | `f67694157a3da554c859c1bb760735d055f479f91792c14b38662e1c62104d2d` |
| SHA-256 di repo | sama persis - salinan utuh, bukan hasil unduhan ulang |
| MediaStore | terdaftar, `mime_type=application/pdf`, `is_pending=0` |
| Terlihat di picker SAF | **ya** - tampil di "Recent files" sebagai `resume_proof_tables.pdf`, 646 kB, PDF document, dengan ikon PDF |

Perintah yang dipakai:

    adb push spike_fixtures/resume_proof_tables.pdf \
        /sdcard/Download/resume_proof_tables.pdf
    adb shell sha256sum /sdcard/Download/resume_proof_tables.pdf
    adb shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE \
        -d file:///sdcard/Download/resume_proof_tables.pdf
    adb shell content query --uri content://media/external/file \
        --projection _display_name:mime_type:is_pending

Cara memastikan tanpa memakai kuota: tombol "Convert File" ditekan,
picker SAF dibuka sampai file terlihat, lalu `KEYCODE_BACK`. **Tidak ada
file yang dipilih** - memilih file hanya memuat halaman Konfirmasi, tidak
menjalankan konversi. `am start` setelahnya mengembalikan
`topResumedActivity` ke `MainActivity`, PID 3399 tetap hidup, dan
`databases/` masih kosong (tidak ada file `.db` sama sekali) sehingga
belum ada satu pun tagihan kuota.

Media scan perlu dilakukan eksplisit: `adb push` menulis file ke
external storage tanpa mendaftarkannya ke MediaStore, dan picker SAF
membaca daftar dari sana. Tanpa broadcast itu file ada di disk tapi tidak
muncul di picker.

### 6.2 Kenapa fixture TABEL, bukan yang terbesar

Ukuran file bukan waktu konversi. Urutan ukuran dan urutan waktu berkebalikannya:

| fixture | ukuran file | ms/halaman (host) | total loop parse (host) |
| --- | --- | --- | --- |
| `resume_proof_images.pdf` | **4,36 MB (terbesar)** | 11,1-12,0 | ~0,55 dtk |
| `resume_proof_text.pdf` | 0,11 MB (terkecil) | 8,7-9,8 | ~0,54 dtk |
| `resume_proof_tables.pdf` | 0,62 MB | **35,5-35,9 (lambat)** | **~1,7 dtk** |

Alasannya sederhana: kill-test butuh **jendela waktu yang cukup panjang
untuk `am force-stop` sempat jalan di tengah parse**. Dua fixture yang
cepat bisa selesai sebelum perintah kill dikirim - lalu tidak ada
checkpoint yang tertinggal, tidak ada yang bisa dilanjutkan, dan
kill-test tanpa checkpoint hanya menguji aplikasi yang tidak melakukan
apa-apa. Itu lulus secara semu.

`resume_proof_tables.pdf` punya jendela itu, dan punya alasan kedua yang
tidak dimiliki dua lainnya: satu halaman berisi 72 sel tabel, jadi
`ImageCollector` kosong dan yang diuji murni akumulator blok - bukan
state collector.Resume yang benar untuk dokumen tabel berarti blok per
halaman dipertahankan persis.

**Catatan untuk besok:** dari angka host, dokumen tabel adalah kasus
**terburuk** untuk ambang `DEFAULT_MIN_WORK_MS = 50.0` - hanya ~1,4
halaman, memakai hanya satu dari lima titik checkpoint. Itu justru alasan
bagus untuk mengujinya di sini: kalau kill-test memverifikasi resume
pada dokumen dengan jendela tersempit, hasil itu berlaku untuk semua
dokumen yang lebih besar jendelanya.

### Perintah yang dipakai

    flutter build apk --debug
    adb install -r -t build/app/outputs/flutter-apk/app-debug.apk
    adb logcat -c
    adb shell am force-stop com.domark.domark
    adb shell am start -n com.domark.domark/.MainActivity
    adb shell pidof com.domark.domark
    adb logcat -d
    adb shell screencap -p /sdcard/h.png
    adb pull /sdcard/h.png <lokal>
    adb shell rm /sdcard/h.png

Tidak ada konversi yang dijalankan. `am start` hanya membuka Home.