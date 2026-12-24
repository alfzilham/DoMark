# CHECKPOINT.md - serah terima antar sesi

Dibuat 12 Oktober 2026, 15:25 WIB, oleh sesi GERBANG.

Tujuan: sesi chat baru bisa lanjut tanpa membaca ulang 5.400 baris plan,
dan tanpa menebak status mana yang sudah tidak benar lagi.

## Status XLSX tersembunyi dan pemetaan sel, 8 November 2026

Implementasi Issue #154 sedang dikerjakan pada worktree khusus
`feat/xlsx-hidden-sheet-confirmation`, berbasis merge PR #153. Status ini
adalah catatan sesi dan belum berarti perubahan sudah digabung ke `main`.

Yang diverifikasi ulang di sesi ini:

- Tes Python `pytests/xlsx_mapping_fidelity_test.py`: 6 tes lulus.
- Tes Flutter `test/convert_flow_test.dart`: 25 tes lulus, termasuk visible-only dan persetujuan ekspor tersembunyi.
- Tes Flutter `test/convert_pages_test.dart` dan `test/features/convert/conversion_controller_test.dart`: 34 tes lulus.
- Tes widget `test/xlsx_hidden_sheet_dialog_test.dart`: 2 tes lulus untuk dialog, daftar sheet, dan kedua pilihan.
- Kompilasi sintaks modul `api.py`, `pipeline.py`, dan `xlsx_conv.py` lulus.
- Analisis Dart MCP untuk berkas Dart yang diubah dan localization generated: tidak ada error.
- `flutter gen-l10n` berhasil.
- `flutter build apk --debug --flavor development` menghasilkan `app-development-debug.apk`. Build generik tanpa flavor tidak menemukan satu output default karena project punya beberapa flavor; flavor khusus berhasil.
- Pembaruan graphify selesai.
- `git diff --check` lulus pada pemeriksaan terakhir sebelum tes widget baru.
- Hot reload dan pengujian runtime perangkat belum dilakukan: tidak ada app debug pada Dart Tooling Daemon, dan ADB gagal memulai daemon.

Jangan menyatakan task selesai sebelum tes Flutter, validasi build relevan,
review PR, dan status remote diverifikasi ulang.

---

## 0. BACA INI DULU

Berkas ini adalah **catatan serah terima, bukan dokumen sumber kebenaran**.
Yang berwenang tetap: `docs/SPEC.md`, `docs/ARCHITECTURE.md`,
`docs/DESIGN.md`, `docs/IMPLEMENTATION_PLAN.md`, `AGENTS.md`.

`docs/IMPLEMENTATION_PLAN.md` pernah menulis status yang sudah tidak benar,
dan sudah dua kali diperbaiki lewat commit koreksi (`d2fa404`,
`02d649a`). Jadi aturan tetap berlaku:

> Setiap klaim "sudah" atau "belum" WAJIB dicek ke kodenya atau ke
> perangkatnya. Plan memberi arah. Kode memberi kenyataan.

PERINGATAN PENTING, ditambahkan 12 Oktober 2026.

Isi berkas ini campur dua jenis klaim, dan pemisahan itu baru eksplisit
setelah audit menemukan satu yang salah.

```
TERVERIFIKASI   diuji ulang di sesi 12 Okt. Perintah penghasilnya
                tercatat di bagian 0a.
BUKAN FAKTA     diterima dari laporan sesi sebelumnya, tidak bisa
                diuji ulang karena berkas atau perangkatnya sudah
                tidak ada. Jangan perlakukan sebagai fakta.
```

Bagian 0a mencatat mana yang mana. Tidak ada angka tanpa perintah
perintah yang menghasilkannya.

---

## 0a. DAFTAR KLAIM DAN STATUS BUKTINYA

Bagian ini ditambahkan 12 Oktober 2026 karena berkas ini sebelumnya
mengklaim seluruh isinya "sudah diverifikasi ulang". Klaim itu sendiri
tidak benar, jadi setiap klaim di bawah diberi status dan perintahnya.

### TERVERIFIKASI di sesi 12 Okt 2026

```
_get  pdf_conv.py:22-27     _LEVEL_RATIOS, empat ambang       DIBACA
_get  pdf_conv.py:81-87     _level_for, dua bug float        DIBACA
_get  pipeline.py:49        CHECKPOINT_CAPABLE tanpa docx    DIBACA
grep  last_error            5 assignment, 0 dibaca            DIBACA
_get  15 file sabotage      6 menulis repo, 5 pakai guard     DIBACA satu per satu
_hash docx_killtest.md      9.483.334 byte, 7f64b35c...      DIHASH 2 berkas
_hash docx_killtest.docx    1.091.300 byte, 4e1557f9...      DIHASH
_get  24.001 kemunculan ** pada docx_killtest.md              DIHITUNG
_cat  10 hash commit yang dikutip di berkas ini                git cat-file -t
_ls   23 file test_*.py di tools/tests                        DIHITUNG
_adb  perangkat tidak tersambung, 0 device                     DICEK
```

### BUKAN FAKTA - tidak bisa diuji ulang, jangan andalkan

```
sha256 base.apk 5222160a...    berkas .apk tidak ada di repo
lastUpdateTime APK 13:47:54    butuh perangkat
14 folder checkpoint, work_ms  butuh perangkat
jmuv56t8m-1 dibuat 51 menit lalu  butuh perangkat
_bytecode _tag_nyala, IS_OP=0    butuh berkas .apk
245,5 detik konversi           butuh log perangkat
"41/41" suite hijau            tidak ada runner di tools/, angka ini
                               tidak bisa ditelusuri ke mana pun
"e367b2e cap // 8 terbukti aman" commit ada, isinya belum dibaca
```

### Yang ternyata salah, dan dikoreksi 12 Okt 2026

```
KLAIM LAMA  "last_error ditulis di 5 tempat, dibaca 0 tempat"
KENYATAAN   7 kemunculan di checkpoint.py: 5 assignment
            (476, 506, 568, 583, 607) plus 2 komentar
            (450, 600). Dibaca di mana pun: 0.

Angka 5 dan 0 tidak berubah. Yang salah adalah kalimatnya, karena
"5 tempat" menyiratkan lima penyebutan. Bagian 5.5 sudah ditulis ulang.
```

### Pelajaran yang harus dibawa ke sesi berikutnya

Berkas ini mewarisi banyak angka dari laporan sesi sebelumnya, lalu
melapisi semuanya dengan satu kalimat pembuka yang menyatakan semuanya
sudah diverifikasi. Kalimat pembuka itu sendiri adalah klaim tanpa
bukti, dan itu pola yang sama seperti kesalahan asli proyek ini: satu
kalimat yang terlihat seperti bukti menutupi kondisi sebenarnya.

Kalau sebuah dokumen tidak bisa memisahkan mana yang diukur dan mana
yang diceritakan, perlakukan seluruhnya sebagai diceritakan sampai
### Yang ternyata salah, dan dikoreksi 12 Okt 2026

---

## 1. TIGA SESI DAN BATASNYA

| Sesi | Tugas | Batas |
| --- | --- | --- |
| GERBANG | audit, verifikasi temuan, menyusun instruksi | tidak menulis kode produksi |
| KILANG | eksekusi, menulis kode, mengukur, melapor | menolak klaim tanpa bukti |
| KIRIM | branch, push, PR, issue | tidak menulis kode produksi |

Kemampuan sesi berbeda-bedanya. Sesi ini punya shell penuh dan bisa
menjalankan `git`, `adb`, dan `python`. Sesi sebelumnya kehilangan shell di
tengah jalan. Jadi periksa ulang kemampuan sesi yang sedang membaca
berkas ini sebelum menulis instruksi yang menyebut angka atau konstanta
kode.

Aturan working tree: **dua sesi tidak boleh menyentuh working tree
bersamaan.** Suite tes berisi sabotage test yang merusak berkas repo
sungguhan lalu memulihkannya di `finally`. Sesi lain yang menjalankan
`git status` di tengah jendela itu akan melaporkan damage yang sudah
dipulihkan, dan itu lebih berbahaya daripada laporan kosong.

Suite juga **tidak dijalankan dari sesi audit**, karena `AGENTS.md`
sendiri mencatat bahwa `_repo_guard` belum dipakai oleh tes perusak.
Sesi audit memverifikasi dengan membaca isi berkas, bukan dengan
menjalankan suite.

---

## 2. PROYEK DAN AMBISI

DoMark Mobile. Aplikasi Android: ubah `.docx` / `.pptx` / `.xlsx` / `.pdf`
ke Markdown. Nol AI, nol server. Dokumen tidak pernah meninggalkan
perangkat.

Target: mahasiswa yang meng-upload dokumen ke AI dan kehabisan token.
Motto: "Save your AI tokens by converting document files to Markdown with
0 AI".

Ambi yang mengatur semua keputusan:

> Dokumen yang keluar dari DoMark harus benar dan bisa langsung dipakai di
> ChatGPT/Claude.

Aturan turunan yang disepakati dengan user:

> Setiap item kerja harus bisa dijawab: "ini membuat dokumen saya lebih
> berguna di AI atau tidak?" Kalau tidak, DIPOTUNG.

Asal aturan ini: 4 hari terbuang mengerjakan gerbang, instrumen, dan
`.gitignore` sementara mapping format tidak pernah diuji sama sekali.
DOCX ternyata salah bold dan italic sejak awal.

---

## 3. STATE REPO (diverifikasi 12 Okt 2026)

```
HEAD              : 2905e1b
origin/main       : 2905e1b  (setelah push 12 Okt, sudah sinkron)
selisih           : 0
gerbang teks      : hijau
gerbang encoding  : hijau
suite             : TIDAK ADA runner di tools/. Ada 23 file
                    test_*.py. Angka "41/41" yang tadinya tertulis
                    di sini tidak bisa ditelusuri ke mana pun.
PR                : 0
issue terbuka     : 4 (issue #1 sudah diperbaiki tapi belum ditutup)
```

Commit terakhir, dari yang terbaru:

```
a062c83  test(pdf): ukur mapping PDF terhadap definisi independen,
                    ambang diuji dari dua sisi
113575f  docs(plan): catat B2 - DOCX terbukti byte-identical di device
02d649a  docs(plan): hapus teks yang dikoreksi, tandai model dua titik
                    rebuted
d2fa404  docs(plan): koreksi overreach sendiri, checkpoint jalan di device
45272ba  docs(plan): checkpoint tidak pernah tertulis - SALAH, sudah dicabut
70711f2  docs(plan): kill yang meleset
8e21bf7  docs(plan): decode job id sebagai jam
57ffb85  docs+feat(watcher): empat koreksi, decode job id sebagai jam
```

---

## 4. STATE PERANGKAT

```
perangkat         : Galaxy A07 5G, Android 16, R9RYC0839YH
STATUS 12 Okt     : TERPUTUS. Dicek ulang, 0 device. Sambungkan dulu.
APK terpasang      : lastUpdateTime 2026-10-11 13:47:54  BUTUH PERANGKAT
sha256 base.apk   : 5222160a6b76d03e8e817fc03de613b8b7e11aeaa4cb50fd564dd6ebe298968d
                    BELUM DIVERIFIKASI. Berkas .apk tidak ada di
                    repo. Klaim lama "build ini membawa perbaikan
                    DOCX" berasal dari laporan sesi sebelumnya.
```

Kuota convert **sudah diimplementasikan**, bukan rencana: 2 file per hari
untuk gratis, batas 10 MB per file, reset 00:00 UTC = 07:00 WIB. Jadi
per 12 Okt sore kuota sudah pulih penuh.

`adb shell run-as com.domark.domark` adalah cara membaca storage privat
aplikasi. `files/checkpoints/`, `files/imported/`, dan `files/converted/`
semuanya di sana.

---

## 5. YANG SUDAH TERBUKTI BENAR

### 5.1 DOCX - proven benar di perangkat, byte per byte

Rantai bukti terpanjang di proyek ini. Yang diuji ulang di sesi 12 Okt
hanyalah dua baris hash berkas; sisanya butuh perangkat atau berkas .apk
yang sudah tidak ada, jadi ditandai.

```
VERIFIKASI 12 Okt
  docx_killtest.md      9.483.334 byte, 7f64b35c...   DIHASH
  berkas device         9.483.334 byte, 7f64b35c...   DIHASH, SAMA
  docx_killtest.docx    1.091.300 byte, 4e1557f9...   DIHASH
  kemunculan ** di .md  24.001, jadi 12.000 pasangan    DIHITUNG

DARI LAPORAN SEBELUMNYA, tidak bisa diuji ulang
  a373dcc      fix(docx): baca w:val, bukan hanya keberadaan tag
               <w:b w:val="0"/> berarti TIDAK bold
               240 marker palsu, 12.000 dan 12.000 di docx_killtest
  11 Okt       APK dibangun ulang dan dipasang
               bytecode di dalam APK dicek:
                 _tag_nyala ada, _flags memanggilnya,
                 jumlah IS_OP di _flags = 0,
                 W_MATI = ('0','false','off')
  B2, 11 Okt   konversi di Galaxy A07, 245,5 detik
               sha256 perangkat = sha256 host
               marker: 12.000 ** / 12.000 * / 0 ***
```

Dua implementasi yang agree karena alasan berbeda adalah bukti. Dua yang
agree karena kode sama bukan bukti, hanya konsistensi internal.

Yang bisa diuji ulang hari ini: berkas device dan berkas host punya hash
yang sama. Yang tidak bisa diuji ulang: apakah .apk yang terpasang waktu
itu benar-benar berisi perbaikan DOCX. Itu perlu perangkat.

### 5.2 PDF mapping - terukur, bukan diasumsikan

Commit `a062c83`, `tools/tests/test_pdf_mapping.py`, 30 pemeriksaan.
Tiga acuan independen dari `pdf_conv`:

- outline: telusuran sendiri, bukan `_outline_map`
- gambar: `/XObject` di resources, bukan `page.images`
- ambang: **ditulis ulang di berkas tes**, bukan diimpor dari modul yang
  diuji. Mengimpornya berarti menguji konsistensi internal.

Ambang heading diuji dari dua sisi. Tiga sabotage test merah dengan
assertion bernama.

Kesimpulan: mapping PDF **benar**. Tidak ada bug mapping yang ditemukan.

Bug floating point di `_level_for` BELUM diperbaiki, lihat bagian 7.

### 5.3 Checkpoint di perangkat - BERJALAN, bukan tidak pernah

Klaim lama "checkpoint tidak pernah tertulis di perangkat" **SALAH**.
Sudah dibantah dan dicabut dari plan oleh `d2fa404` dan `02d649a`.

Bukti: 14 folder di `files/checkpoints/`, semuanya punya `manifest.json`
dan `seg-000001.jsonl`. `committed` 4 sampai 100. `work_ms` 439,5 sampai
2.142,7 ms.

BARIS DI BAWAH INI BUTUH PERANGKAT, tidak bisa diuji ulang di sesi
12 Okt karena perangkatnya tidak tersambung. Perlakukan sebagai
catatan, bukan angka yang sudah diperiksa ulang.

```
jmutn3m38-1  pptx 150  committed=16  work_ms=724,6
jmutni9r9-1  pptx 150  committed=36  work_ms=738,4
jmutqnl7v-2  pptx 150  committed=36  work_ms=439,5   <- kontrol
jmutplwh4-1  pptx 150  committed=8   work_ms=2142,7
jmuv56t8m-1  pptx 150  committed=54  work_ms=1103,6
```

`jmuv56t8m-1` dibuat 51 menit setelah APK sekarang terpasang, jadi APK
aktif menulis checkpoint dengan benar.

Tiga angka yang pernah dilabeli "TANPA ARTEFAK" - 724,6 / 738,4 /
2.142,7 ms - **ditemukan persis** di field `work_ms` folder tersebut.
Label itu sudah dicabut.

Kontrol di atas juga membatalkan model lama: biaya startup di perangkat
bergerak 439 sampai 2.143 ms dan **tidak stabil**. Model "biaya reopen
mendominasi, tambah commit tidak berguna" tidak lagi didukung.
Keputusan cap `// 8` untuk PPTX tetap, tapi alasannya ditulis ulang: biaya
startup mahal dan tidak stabil, bukan konstan yang bisa ditekan.

### 5.4 PPTX mapping dan resume

- mapping bold, italic, underline, tabel, aset, heading: terverifikasi
- resume byte-identik di host: 8 titik resume x 4 fixture
- cap `// 8` terbukti aman: commit e367b2e
- byte-identity PDF D1 == D2 == D3 di perangkat, 3x berturut

### 5.5 Yang TETAP hidup: last_error adalah kuburan

```
checkpoint.py:476,506,568,583,607    assignment ke self.last_error
checkpoint.py:450,600                   komentar yang menyebut last_error
seluruh android/**/*.py, **/*.kt, lib/**/*.dart   dibaca: 0
```

Tujuh kemunculan, lima di antaranya assignment, dua komentar. Angka 5 dan
0 tidak berubah dari versi lama; yang dikoreksi adalah kalimatnya, karena
"ditulis di 5 tempat" menyiratkan lima penyebutan. Dikoreksi 12 Okt 2026.

Bugnya nyata dan severity Major. Tidak merusak output user, tapi
checkpoint yang gagal menulis tidak terlihat dari mana pun: tidak di
Python, tidak di Dart, tidak di UI. Severity-nya justru ada di situ.
Inilah sebabnya pada 10 Okt banyak waktu dihabiskan untuk mengukur hal
yang salah, karena tidak ada yang melaporkan kegagalan.

---

## 6. KESALAHAN YANG SUDAH DIBAYAR MAHAL

Semua ini sudah tercatat di plan. Baca, jangan ulangi.

1. **Definisi pengukuran harus berbeda dari definisi konverter.** Kalau
   sama, yang diuji adalah konsistensi internal, bukan kebenaran.
   Pengukuran PPTX yang menghitung `u="none"` sebagai underline adalah
   contoh nyata: alat yang ditulis untuk menangkap kesalahan itu sendiri
   keliru.

2. **Setiap daftar "nilai berarti mati" harus diuji terhadap satu contoh
   dengan nilai mati eksplisit.**

3. **Warm-up sebelum mengukur.** Tanpa warm-up, biaya impor_python-docx
   ikut terukur sebagai kerja. Angka pertama 679 ms sebenarnya jadi
   152 sampai 172 ms setelah warm-up.

4. **Satu titik data menghasilkan model. Dua titik menghasilkan model
   yang lebih berbahaya.** Model 713,6 ms diturunkan dari dua run deck
   yang sama. Kontrol dengan variabel sama (`committed=36`,
   `work_ms` 439,5 vs 738,4) langsung membunuhnya.

5. **Baca struktur sampai habis, atau periksa bentuknya dulu.** Isi
   manifest dipotong di 1.200 byte pertama, disimpulkan tidak ada field
   waktu, lalu sebuah label "TANPA ARTEFAK" lahir dari observasi yang
   tidak lengkap. Label seperti itu murah dan terlihat seperti bukti,
   jadi ia bertahan lebih lama daripada dokumen yang menjelaskannya.

6. **Periksa setiap klaim "tidak pernah terjadi" langsung ke perangkat
   dulu.** Pertanyaan "kenapa nol commit di perangkat" dijawab dengan
   penalaran panjang, sementara artefaknya sudah duduk di perangkat sejak
   3 Oktober menunggu dibaca.

7. **Verifikasi dari isi, bukan dari tanda tangan.** Timestamp APK bukan
   bukti APK benar. Yang membuktikan adalah bytecode di dalam APK.

8. **Compile tanpa error bukan bukti file benar.** KILANG menghapus
   sendiri draf `test_pdf_mapping.py` yang compile tapi setengah
   tertulis, tepat sebelum masuk repo.

---

## 7. PEKERJAAN YANG MASIH TERTUNGGAL

Urutan sudah disepakati. Kerjakan berurutan.

### PEKERJAAN 78 - fix `_level_for`, dua bug float (host, 0 kuota)

Ini yang paling siap dan paling murah. Tidak butuh perangkat.

```python
pdf_conv.py:22-27   _LEVEL_RATIOS = ((1.9,1), (1.55,2), (1.32,3), (1.18,4))
pdf_conv.py:82      if not size or size < body * 1.12: return None
pdf_conv.py:85      if size >= body * ratio: return lvl
```

BUG A, level meleset di titik ambang:

```
body 10.0, ukuran font LITERAL 13.2  ->  level 4, harusnya level 3
sebab: 10.0 * 1.32 = 13.200000000000001
       jadi 13.2 >= 13.200000000000001 adalah FALSE
```

BUG B, ambang minimum membuang heading sepenuhnya:

```
body 10.0, ukuran font LITERAL 11.2  ->  None, harusnya bukan None
sebab: 10.0 * 1.12 = 11.200000000000001
       jadi 11.2 < 11.200000000000001 adalah TRUE
```

BUG B lebih buruk dari yang dilaporkan: heading itu turun jadi teks
biasa, bukan sekadar satu level meleset.

JEBAKAN YANG SUDAH MENYALA: ukuran font harus **desimal literal**
(13.2, 11.2), JANGAN dibangkitkan dari ambangnya sendiri (10.0 * 1.32).
Kalau diturunkan dari ambang, float-nya identik, tesnya hijau, dan
bug-nya tidak pernah tersentuh. Sesi audit sendiri kena jebakan ini di
probe pertamanya.

Syarat:
- toleransi relatif kecil pada perbandingan
- JANGAN pakai `round()` pada ambang. Itu membulatkan keputusan dan
  hanya menyamarkan bug float, bukan mengatasinya.
- tes titik LITERAL pada setiap ambang: 19.0, 15.5, 13.2, 11.8, dan 11.2
- tes harus bisa MERAH: kembalikan ke kondisi tanpa toleransi, tes
  gagal dengan assertion bernama, tanpa traceback
- ulang seluruh suite. Byte-identity PDF D1 == D2 == D3 adalah pagar.
  Kalau berubah, STOP.
- hanya sentuh `_level_for`, jangan struktur lain di berkas itu

### PEKERJAAN 77 - DOCX: ketahanan dan UX (butuh perangkat, 1 kuota)

Terukur: 36.000 run, 12.000 paragraf, 1,04 MB docx, **245,5 detik** di
Galaxy A07. Tiga hal yang belum ada:

1. **DOCX belum punya checkpoint.** `pipeline.py:49` masih
   `frozenset({"pdf", "pptx"})`. Konversi 4 menit yang terputus di menit
   ke-3 hilang seluruhnya, dan kuota tetap terpakai.
2. **Tidak ada indikator progres.** User hanya melihat spinner 4 menit.
   Tidak tahu sudah berapa persen, tidak tahu apakah macet.
3. **Belum diketahui berapa lama host.** Skrip sudah disiapkan di
   `%TEMP%\opencode\time_docx_host.py`, eksekusi sebelumnya terputus.
   Warm-up dulu.

Urutan: (a) ukur host dengan warm-up, (b) profile bagian yang lambat,
(c) docx masuk `CHECKPOINT_CAPABLE`, (d) indikator progres.

Untuk (c) capability dulu, baru masukkan. Kalau dibalik, ada checkpoint
yang ditulis lalu tidak dibaca.

Pertanyaan produk yang belum terjawab: **apakah 4 menit ini bisa
diterima user?** Itu keputusan user, bukan keputusan teknis.

### PEKERJAAN 79 - catat dua pelajaran di plan (docs only, 15 menit)

1. **Sesi audit diberi angka ambang PDF yang dikarang.** Bukan dari
   kode, bukan dari plan, bukan dari SPEC. KILANG menolak dan menulis
   tes dari kode. Kalau tidak diterima, tesnya akan hijau sambil
   menguji modul yang salah.
   **ATURAN BARU: sesi audit tidak boleh menyatakan konstanta, nomor
   baris, atau nama simbol dari kode yang belum dibaca di sesi itu.
   Belum dibaca berarti tulis "belum dicek".**

2. **Gejala yang hilang saat jalur diubah hampir selalu soal
   pemanggil.** `images_detected = 0` pada PDF hampir dilaporkan
   sebagai bug produk, padahal penyebabnya `convert(extract_images=True)`
   dipanggil tanpa `image_sink`. Sebelum melaporkan bug produk, buktikan
   dulu di jalur produksi penuh.

---

## 8. PRIORITAS DI LUAR DAFTAR INI

```
Prioritas sedang  Fase 4 Batch 5: error handling dan notifikasi
                  Fase 5: fondasi Preview dan Editor sudah disiapkan;
                         akses premium menunggu Google Play Billing.
                         Gabung File dan multi-file masih terbuka
                  Fase 6 (0 dari 8): polish, QA, 10 dokumen nyata,
                                      aksesibilitas

Prioritas rendah  STOP, sudah cukup: gerbang tambahan, kontrol negatif
                  baru, repo hygiene, PR, label, issue
```

Reguler yang tersisa banyak, tapi hanya empat yang melayani ambisi.
Sisanya Fase 5 dan 6, dan itu memang pekerjaan nyata, bukan
mondar-mandir.

---

## 9. YANG PERLU DIPERHATIKAN SEBELUM MENULIS INSTRUKSI

Dua orang sudah mengulang kesalahan yang sama dalam sesi ini. Keduanya
bukan transformasi kode yang rusak, tapi cara mengukurnya:

- Sesi KILANG membangun argumentasi lengkap bahwa checkpoint tidak
  pernah tertulis, di atas satu observasi yang tidak pernah diuji ke
  perangkat.
- Sesi audit memberi angka ambang yang dikarang, dan hampir dipakai
  untuk menulis tes.

Keduanya tertangkap, tapi hanya karena satu pihak memeriksa. Karena itu:

> Setiap angka yang muncul di instruksi harus berasal dari perintah yang
> benar-benar dijalankan di sesi ini, atau ditandai eksplisit sebagai
> belum dicek.

Nomor baris, konstanta, dan nama simbol paling rawan. Plan pernah
salah soal ini dua kali.

---

## 10. RINGKASAN SATU HALAMAN

```
DONE    PDF mapping terukur dan benar
DONE    DOCX benar di perangkat, byte-identik dengan host
DONE    Checkpoint terbukti bekerja di perangkat (klaim lama dicabut)
DONE    PPTX mapping dan resume terverifikasi
DONE    Audit 15 file sabotage            (12 Okt, bagian 12)
DONE    10 hash commit diverifikasi ada   (git cat-file -t)
DONE    docx_killtest.md 9.483.334 byte   (dihash dua berkas)
OPEN    _level_for dua bug float           (78, host, 0 kuota)
OPEN    DOCX checkpoint dan progres         (77, device, 1 kuota)
OPEN    last_error tidak pernah dibaca      (kuburan, Major)
OPEN    test_text_encoding_audit tanpa guard (bagian 12)
OPEN    4 issue terbuka, #1 sudah beres     (user tutup manual)

NEXT    78 -> 77 -> 79
```

Baca bagian 0a lebih dulu. Sebagian isi berkas ini bukan fakta yang
sudah diukur, dan bagian itu yang menyebut mana.

---

## 11. CARA KERJA CODEX SATU SESI

Ditambahkan 12 Oktober 2026, saat proyek pindah dari tiga sesi ke satu
sesi. Aturan lengkap ada di `AGENTS.md`. Bagian ini hanya peta jalan.

### Kenapa bagian ini ada

Sesi audit pernah menuliskan konstanta ambang PDF yang dikarang sendiri,
dan hampir dipakai untuk menulis tes yang akan hijau sambil menguji modul
yang salah. Yang menangkapnya hanya karena sesi lain kebetulan skeptis.

Sekarang tidak ada sesi lain. Jadi pemeriksaan tidak dihapus. Cuma
pindah tempat: dari antar sesi ke dalam satu sesi.

### Urutan kerja

```
0. Orientasi. Baca AGENTS.md, lalu bagian 0a berkas ini.
   Cek git log, git status, adb devices, kuota.
   Kalau fakta di berkas ini tidak cocok dengan kenyataan,
   perbarui berkas ini dulu sebelum lanjut.

1. PEKERJAAN 78. Dua bug float di _level_for.
   Host saja, nol kuota. Paling murah, kerjakan pertama.
   Kode sudah dibaca di sesi 12 Okt, angka ambangnya berubah jadi
   satu commit sebelum mulai.
   Gerbang: tes harus bisa merah, suite hijau,
   PDF D1==D2==D3 tak berubah

2. PEKERJAAN 77. DOCX checkpoint dan indikator progres.
   Butuh perangkat, 1 kuota.
   WAJIB pra-penerbangan di host lebih dulu: ukur waktu dengan warm-up,
   buktikan kill-plus-resume byte-identik di host.
   Jangan menyentuh perangkat sebelum host hijau.
   CAPATAN: 245 detik itu dari laporan lama, belum diukur ulang.

3. PEKERJAAN 79. Lessons already dicatat di plan bagian 4b.
   Tinggal periksa, tidak perlu ditulis ulang.

4. Penutup. Gate teks, gate encoding, commit, push kalau diminta user.
```

Setiap milestone punya syarat berhenti. Gate merah berarti berhenti dan
tulis BLOCKER. Jangan lanjut ke milestone berikutnya dengan gate merah.

Langkah 3 sudah dikerjakan di sesi 12 Okt, jadi urutannya jadi
78, lalu 77, lalu penutup.

### Aturan yang paling sering dilanggar

```
- Angka tanpa perintah penghasilnya tidak boleh dilaporkan sebagai fakta
- "Sudah" dan "belum" dicek ke kodenya, bukan ke plan
- Konstanta, nomor baris, nama simbol dari kode yang belum dibaca
  berarti tulis "belum dicek"
- Suite sabotage hanya di awal sesi atau milestone penutup, dan hanya
  dengan git status bersih sebelum dan sesudah
- Nama variabel bukan bukti. Baca docstring-nya.
```

Yang terakhir lahir dari audit 12 Okt: saya kira
`cek_pola_sabotage.py` menulis `spike/kill_watch.py` karena punya
variabel `TARGET`. Docstring baris 82-nya bilang berkas itu ditulis ke
temp, bukan ke repo. Saya sudah tercatat salah di sini supaya pola
yang sama tidak terulang.

### Hafalan tambahan dari sesi audit

Berkas ini pernah menuliskan tiga lokasi sisa sabotage yang ternyata
salah semua: `.sabotase_cadangan/` sudah tidak dibuat suite mana pun,
`branding_icon_sabotage.py:145` cuma baris `print`, dan `pdf_conv`
sudah tidak memakai backup `.sabotase.*` melainkan `_repo_guard`.
Ketiganya sudah dikoreksi di `AGENTS.md` bagian 9.

Lalu audit lanjutan menemukan satu lagi: kalimat pembuka berkas ini
sendiri mengklaim semua isinya sudah diverifikasi, padahal sepuluh
dari lima belas pertanyaan tidak bisa diuji ulang. Bagian 0a sekarang
yang memisahkan klaim itu, satu per satu.

Pelajarannya bukan "hati-hati". Pelajarannya: teks dokumentasi bisa
warisi klaim yang sudah basi, dan gate yang memeriksa karakter tidak
pernah memeriksa apakah prosa-nya masih benar. Dan kalimat pembuka
yang terlihat seperti bukti bisa menutupi kondisi yang justru tidak
terbuka.

---

## 12. AUDIT SUITE SABOTAGE - 12 Oktober 2026

Kerjakan setelah push pertama, agar repo remote dan lokal sinkron.

Empat belas file sabotage dibaca satu per satu. Hasilnya:

**Yang menulis berkas di dalam repo: enam dari lima belas.**

| file | yang ditulis | `_repo_guard` |
| --- | --- | --- |
| `branding_icon_sabotage.py` | 4 icon di `android/app/src/main/res/` | ya |
| `branding_identity_sabotage.py` | `AndroidManifest.xml`, `settings_page.dart` | ya |
| `hook_blocks_corruption_sabotage.py` | `.githooks/pre-commit` | ya |
| `test_pdf_conv_level_a_sabotage.py` | `domark/pdf_conv.py` | ya |
| `test_retune_guard_sabotage.py` | kode python produksi | ya |
| `test_text_encoding_audit_sabotage.py` | `tools/check_text_encoding.py` | **tidak** |

Sembilan lainnya tidak menulis apa pun ke repo. `cek_pola_sabotage.py`
awalnya saya kira menulis `spike/kill_watch.py` karena punya variabel
`TARGET`, tapi docstring baris 82-nya bilang "Berkas ditulis ke temp,
bukan ke repo". Saya salah. Nama variabel bukan bukti.

### Dua temuan

**1. Pelanggaran konvensi `_repo_guard`.**

`test_text_encoding_audit_sabotage.py` menulis `tools/check_text_encoding.py`
lalu memulihkannya dengan `try/finally` biasa plus `shutil.copyfile`
dari `tempfile`, bukan `berkas_terkunci`. Persis pola yang konvensi di
`docs/IMPLEMENTATION_PLAN.md` bagian 3 larang.

Status: **ditemukan, belum diperbaiki.** Severity Major, karena targetnya
alat gerbang yang melindungi seluruh repo. Perbaikannya kecil: ganti
`try/finally` dengan `G.berkas_terkunci(TOOL, ...)`.

**2. Path absolut hardcoded.**

`check_text_gate_sabotage.py:29` punya
`REPO = r"D:\2026\Workspace\..."`. Satu-satunya file sabotage yang
begitu. Sudah diperbaiki, sekarang diturunkan dari `__file__`.

### Dua koreksi dokumentasi

Komentar `.gitignore` baris 83 sampai 85 mengutip nomor baris yang
semuanya basi, dan tiga klaim dari situ sempat merambat ke `AGENTS.md`.
Komentar itu sudah diperbaiki dan sekarang menyatakan status ketiga
pola secara eksplisit.

`AGENTS.md` bagian 9 diganti dengan tabel di atas.

### Yang masih terbuka

Empat file sabotage di tabel memakai `_repo_guard`, tapi **belum diaudit
apakah tulisan dan pemulihannya benar-benar berada di dalam daerah yang
diawasi**. `_repo_guard` bisa di-import tanpa dipakai. Audit ini
membuktikan file itu meng-import, bukan bahwa pemakaiannya benar.

Kalau ini mau dilanjutkan, declare di plan lalu kerjakan sebagai
yang memisahkan klaim itu, satu per satu.

---

## 13. STATUS IMPLEMENTASI TERBARU - 25 OKTOBER 2026

Catatan ini memisahkan pemeriksaan sesi ini dari isi historis di atas.

### Diverifikasi dari kode pada sesi ini

- `premiumAccessProvider` masih menghasilkan `false`; akses Preview,
  Editor, dan Gabung File tetap terkunci sampai entitlement nyata tersedia.
- Halaman Subscription sudah ada. Google Play Billing belum diintegrasikan
  karena pendaftaran Play Console ditunda oleh pemilik produk.
- Gabung File sudah diimplementasikan di branch `feat/history-merge`, dari
  `origin/main` setelah PR #6. Issue pelacakan adalah #7.
- Implementasi menambah pemilihan dan pengurutan
  hasil Riwayat, judul gabungan, daftar isi opsional, penanganan aset ZIP,
  validasi Dart sebelum penyimpanan Riwayat, serta pembersihan hasil bila
  validasi atau pencatatan gagal.
- Build `flutter build apk --debug --no-pub` berhasil. Analisis statis
  `flutter analyze --no-pub` tidak melaporkan error di file Gabung File;
  exit code tetap 1 karena tujuh lint/peringatan baseline di file lain.
- Pemeriksaan perangkat untuk alur Premium belum dilakukan.
- `graphify update .` selesai dan memperbarui graph lokal di
  `graphify-out/`. Direktori itu diabaikan Git.

### Status pekerjaan yang masih terbuka

- Validasi perangkat Android untuk Gabung File, termasuk hasil tanpa aset
  dan dengan aset gambar.
- Integrasi Billing dan pembukaan entitlement tetap ditunda sampai akun
  Play Console, biaya pendaftaran, serta ID subscription/base plan tersedia.
- Multi-file convert, audit badge Premium, dan pekerjaan Fase 6 tetap
  belum dikerjakan.

Status ini ditulis dari pembacaan kode dan keluaran perintah sesi ini.
Ia bukan bukti bahwa alur gabung sudah berjalan di perangkat.

---

## 14. AUDIT BADGE PREMIUM - 26 OKTOBER 2026

### Diverifikasi pada sesi ini

- PR #10 sudah merged ke `main`; pemeriksaan GitHub sebelumnya
  mengonfirmasi merge commit `b421bb47f15b2f9e0935e7fbe4a6fb070f30bca0`.
- Permukaan Premium yang diaudit meliputi bar Gabung File di Riwayat,
  layar Preview dan Editor terkunci, halaman tab Editor, halaman
  Subscription, serta modal penawaran saat onboarding.
- Komponen `AppPremiumBadge` memakai token adaptif `colors.premium`, teks
  "Pro", dan label Semantics "Fitur Pro". Akses Premium dan Billing tidak
  diubah.
- Latar badge memakai `colors.surface` solid karena uji hitung mandiri
  terhadap fill amber 14% menunjukkan kontras teks mode terang hanya 4.06:1.
  Dengan latar permukaan, kontras teks badge adalah 7.71:1 dalam dark mode
  dan 4.87:1 dalam light mode, memenuhi WCAG AA untuk teks normal.
- `flutter pub get` selesai dan tidak mengubah `pubspec.yaml` atau
  `pubspec.lock` menurut `git status` dan `git diff` setelah perintah.
- `flutter analyze --no-pub` tidak menemukan error, tetapi exit code 1
  karena dua info lint yang sudah ada dan lima warning di tes branding.
- `flutter build apk --debug --no-pub` berhasil menghasilkan APK debug.
  Build menampilkan peringatan bahwa SDK hanya memahami XML sampai versi 3
  sedangkan berkas SDK yang ditemukan memakai versi 4.
- Tes tidak dijalankan pada sesi ini. Pemeriksaan visual di perangkat juga
  belum dilakukan.

### Status

- Audit badge Premium selesai pada branch `feat/premium-badge-audit`,
  Issue #11. PR dan review konsolidasi masih mengikuti alur delivery.
- Integrasi Billing dan pembukaan entitlement tetap ditunda sampai biaya
  Play Console dan konfigurasi subscription tersedia.

---

## 15. VALIDASI PERANGKAT GABUNG FILE - 26 OKTOBER 2026

### Diverifikasi pada sesi ini

- Dua fixture DOCX sintetis dikonversi di perangkat SM-A075F melalui paket
  debug terisolasi `com.domark.domark.validation`.
- Log Dart menunjukkan path output `.md` tidak kosong pada balasan konversi
  maupun saat `_saveHistory` menyimpan entri.
- Log saat membuka halaman gabung menunjukkan dua entri Riwayat membawa path
  yang sama dengan output konversinya.
- Merge awal gagal dengan `INVALID_SELECTION` dari Python. Kotlin meneruskan
  `List<String>` Java, sementara API Python memeriksa `isinstance(value, list)`.
- Kotlin kini membentuk Python `list` dengan builtins Chaquopy sebelum
  memanggil API merge.
- Setelah perubahan, Riwayat menampilkan entri baru "Gabungan dokumen" dengan
  316 karakter. File output tersebut ada di folder `files/converted/` pada
  sandbox aplikasi uji.
- APK debug dibangun berhasil. Tes otomatis tidak dijalankan pada sesi ini.
- Paket validasi diisolasi dari aplikasi utama; perubahan entitlement debug
  dan suffix package hanya untuk pengujian dan harus dipulihkan sebelum commit.

### Status

- Validasi perangkat untuk merge dua dokumen tanpa aset berhasil pada jalur
  Kotlin, Chaquopy, Python, dan penyimpanan Riwayat.
- Validasi merge dengan aset gambar belum dilakukan.
- Perangkat memuat dokumen pribadi di daftar Recent. Dokumen tersebut tidak
  dikonversi; satu salinan impor sementara terhapus saat paket validasi
  dihapus.

---

## 16. VALIDASI PERANGKAT MERGE DENGAN ASET GAMBAR - 26 OKTOBER 2026

### Diverifikasi pada sesi ini

- Dua fixture DOCX sintetis dibuat dengan satu gambar PNG berbeda pada tiap
  dokumen. Ukuran DOCX A 37.144 byte dan DOCX B 37.143 byte.
- Flutter package config disiapkan dengan `flutter pub get --offline`.
  `pubspec.yaml` dan `pubspec.lock` tidak berubah menurut `git status` dan
  `git diff` setelah perintah.
- `flutter build apk --debug --no-pub --verbose` berhasil dalam 1 menit 41
  detik. APK sementara berukuran 231.450.416 byte dengan SHA-256
  `173F10C70052EE38AEB259FAC506BFA76105C8D9F8DD7B2E5B44344E47D194EA`.
- APK validasi menggunakan package ID terpisah
  `com.domark.domark.validation` pada SM-A075F. Akses Premium debug dan suffix
  package hanya diubah sementara di worktree untuk tes; kedua perubahan
  dipulihkan dan tidak masuk ke commit.
- Kedua fixture dikonversi lewat UI aplikasi. Masing-masing menghasilkan ZIP
  Markdown dengan satu gambar dan 81 karakter.
- Dua hasil dipilih dari Riwayat dan digabung dengan daftar isi otomatis
  aktif. Riwayat membuat entri `Gabungan dokumen` dengan 393 karakter, dua
  gambar, dan ukuran sumber 73 KB.
- Arsip hasil berisi satu Markdown di
  `Gabungan dokumen/Gabungan dokumen.md` dan dua aset dengan nama unik:
  `01-01-doc-image-1.png` dan `02-01-doc-image-1.png`. Keduanya berukuran
  260 byte dengan SHA-256 berbeda, yaitu
  `251c7ce9ad9d5d553799b823e6171cf77ca04f3f48fed24fa0e9d8ca1943bf33` dan
  `7e532549c99553644b19672465e5627f979b0de1e817408f043647a8eb9b6695`.
- Markdown berisi teks dari kedua fixture dan referensi Obsidian
  `![[01-01-doc-image-1.png]]` serta `![[02-01-doc-image-1.png]]`.
- Paket validasi dihapus setelah pengujian dan paket utama
  `com.domark.domark` tetap terpasang. Folder fixture khusus pada perangkat
  juga dihapus.
- Saat izin notifikasi mengganggu pemilih file, dua salinan sementara dari
  satu item Recent yang tidak terkait sempat masuk ke sandbox paket validasi.
  Tombol konversi tidak ditekan untuk item tersebut. Penghapusan paket
  validasi menghapus salinan sementara itu; dokumen sumber tidak diubah.

### Status

- Validasi perangkat untuk merge dua DOCX dengan gambar berhasil pada satu
  SM-A075F. Kedua aset bertahan dalam arsip, mendapat nama berbeda, dan
  referensinya cocok dengan nama aset di Markdown.
- Pemeriksaan otomatis tidak dijalankan. Preview visual Markdown dan gambar
  di dalam aplikasi tidak diuji.
- Issue #15 dibuat untuk mencatat hasil validasi. Tidak ada perubahan kode
  aplikasi yang diperlukan dari pengujian ini.

---

## 17. AKSES PREMIUM SEMENTARA UNTUK PENGUJIAN - 26 OKTOBER 2026

### Keputusan pemilik produk

- Akses Premium dibuka sementara untuk pengujian dan optimalisasi fitur
  selama Google Play Billing belum terintegrasi.
- Grant sementara ini berlaku melalui `premiumAccessProvider` dan tidak
  mengubah spesifikasi paket Gratis/Premium di `SPEC.md`.
- Saat integrasi Billing siap, grant sementara wajib diganti dengan
  entitlement yang diverifikasi Google Play.

### Dampak implementasi

- Gate Premium yang membaca provider terbuka, termasuk Preview, Editor,
  Gabung File, dan multi-file convert.
- Pemeriksaan kuota konversi satu file menerima status Premium dari provider,
  sehingga mengikuti batas 50 MB dan tanpa kuota harian selama grant aktif.
- `QuotaGuard.recordSuccess` tetap mencatat konversi berhasil. Jika grant
  ditutup lagi sebelum Billing menjadi entitlement, hitungan penggunaan yang
  terkumpul dapat memengaruhi kuota Gratis sampai reset UTC berikutnya.
- Provider dan pemeriksaan kuota satu file sudah diubah pada PR #17.
- `flutter pub get --offline` berhasil tanpa mengubah `pubspec.yaml` atau
  `pubspec.lock`. `flutter build apk --debug --no-pub` berhasil.
- `flutter analyze --no-pub` melaporkan tujuh temuan pada berkas lain yang
  tidak diubah oleh PR ini; analyzer tidak melaporkan temuan pada dua berkas
  Dart yang diubah.
- APK validasi memakai ID paket terpisah
  `com.domark.domark.validation`, lalu dihapus setelah percobaan awal.
  Interaksi onboarding pada percobaan awal kembali ke launcher, sehingga
  gate Premium belum terverifikasi saat itu. Validasi lanjutan di Issue #21
  tercatat pada bagian 18. Aplikasi utama tidak ditimpa.

---

## 18. VALIDASI AKSES PREMIUM SEMENTARA DI PERANGKAT - 26 OKTOBER 2026

### Lingkup dan setup

- Issue #21 memvalidasi Preview, Editor, konversi multi-file, dan konversi
  satu file dengan grant Premium sementara pada SM-A075F.
- `flutter pub get --offline` berhasil. `pubspec.yaml` dan `pubspec.lock`
  tidak berubah.
- `flutter build apk --debug --no-pub` berhasil dalam 115,5 detik.
- APK memakai package ID terpisah `com.domark.domark.validation`, diverifikasi
  dari metadata APK, dan data onboarding memakai nama sintetis `Validasi`.
- Fixture `sample.docx`, `no_heading_styles.docx`, dan `sample.pdf` berasal
  dari kumpulan fixture proyek yang dideskripsikan sebagai file sintetis di
  `tools/fixtures/README.md`.
- Fixture DOCX tambahan berukuran 11.571.478 byte dibuat dari `sample.docx`
  dengan satu entri padding sintetis 11 MiB. Arsip lolos `ZipFile.testzip()`
  dan tetap berisi `word/document.xml`.

### Hasil yang diamati

- Konfirmasi konversi single-file DOCX 11 MiB menampilkan tombol `Convert`
  aktif dan teks `2 dari 2 kuota tersisa`. Konversi berhasil dalam 423 ms
  dan hasil memuat 367 karakter.
- `Buka Preview Premium` membuka Preview Markdown. Heading, tabel, dan isi
  fixture tampil.
- Detail hasil Riwayat membuka Editor melalui `Edit Markdown Premium`.
  Isi Markdown tampil dan status awal menunjukkan `Tersimpan`. Teks tidak
  diedit, sehingga penyimpanan perubahan/autosave belum diverifikasi.
- Konversi multi-file menerima `sample.docx` dan `no_heading_styles.docx`.
  Layar konfirmasi menunjukkan dua file siap; hasil batch menyatakan 2 dari 2
  berhasil.
- Setelah itu, konversi single-file `sample.pdf` tetap aktif dan berhasil
  dalam 421 ms. Hasil berisi 28 karakter. Preview menampilkan `Chapter One`
  dan `Chapter Two`.

### Temuan dan batas verifikasi

- Layar konfirmasi tetap menampilkan hitungan kuota harian generik ketika
  grant Premium aktif. `QuotaCheck` Premium memakai `dailyLimit` konteks
  `kFreeDailyLimit`, sedangkan `_QuotaCard` selalu menampilkan
  `remaining`/`dailyLimit`. Ini membingungkan karena Premium tidak punya batas
  harian. Perubahan kode tidak termasuk Issue #21; perlu lingkup dan Issue
  terpisah sebelum diperbaiki.
- Alur single-file 11 MiB, batch dua file, dan single-file PDF berhasil tanpa
  penolakan kuota. Batas Premium 50 MB belum diuji.
- Preview dan Editor terakses dengan grant sementara. Pembelian dan
  entitlement Google Play tidak diuji karena Billing belum tersedia.
- Tes otomatis tidak dijalankan. Tidak ada perubahan kode aplikasi dalam
  Issue #21.

### Pembersihan

- Paket `com.domark.domark.validation` dihapus; paket utama
  `com.domark.domark` tetap terpasang.
- Folder fixture baru `/sdcard/Download/DoMark-PR21-20261026` dihapus setelah
  isinya diverifikasi hanya berisi fixture sintetis yang dibuat untuk sesi
  ini.
- `applicationIdSuffix = ".validation"` dipulihkan dari
  `android/app/build.gradle.kts`. Tidak ada perubahan dependency atau
  konfigurasi validasi tersisa.

---

## 19. TINDAK LANJUT STATUS PREMIUM - PR #24

### Perubahan setelah validasi perangkat

- Temuan label kuota pada bagian 18 ditangani sebagai lingkup terpisah melalui
  Issue #23 dan PR #24. PR #24 sudah merged ke `main`.
- `ConfirmConvertPage` sekarang menampilkan `Kuota harian tidak dibatasi untuk
  Premium` ketika status Premium diizinkan. Tampilan Gratis dan penegakan kuota
  tidak diubah.
- Widget test pada `test/convert_pages_test.dart` memastikan hitungan Gratis
  tidak tampil untuk Premium dan tombol Convert tetap aktif. Test halaman
  konfirmasi dan hasil berjumlah 10, semuanya lulus.
- Perubahan label tidak diuji ulang pada perangkat. Hasil perangkat di bagian
  18 tetap menjadi bukti alur Premium; bagian ini mencatat validasi kode PR #24.

### Status Fase 5 yang masih terbuka

- Google Play Billing dan entitlement pembelian masih tertunda sampai Play
  Console tersedia; grant Premium saat ini hanya untuk pengujian.
- Batas maksimum Premium 50 MB belum diuji.
- Penyuntingan teks, autosave, dan toolbar Editor belum diuji pada perangkat.
- Acceptance criteria drag-reorder dan judul custom pada Gabung File belum
  diverifikasi.
- Analisis Dart terarah untuk halaman konfirmasi dan widget test tidak
  menemukan masalah. Analisis penuh melaporkan tujuh temuan pada berkas lain
  yang tidak berubah di PR #24.

---

## 20. VALIDASI EDIT DAN AUTOSAVE EDITOR PREMIUM - 26 OKTOBER 2026

### Lingkup dan setup

- Issue #27 memvalidasi edit dan autosave Markdown pada SM-A075F dengan grant
  Premium sementara.
- APK debug dipasang sebagai `com.domark.domark.validation`. Package utama
  `com.domark.domark` tetap terpasang dan tidak dipakai untuk pengujian.
- `flutter pub get --offline` berhasil tanpa mengubah `pubspec.yaml` atau
  `pubspec.lock`. Build awal gagal karena package belum tersedia di cache lokal;
  build ulang setelah resolusi offline berhasil dengan
  `flutter build apk --debug --no-pub`.
- `android/app/build.gradle.kts` diberi `applicationIdSuffix = ".validation"`
  hanya untuk build uji, lalu dipulihkan sebelum penutupan sesi.
- Onboarding memakai profil sintetis `ValidasiEditor` dan peran Mahasiswa.
  Fixture `spike_fixtures/sample.docx` berukuran 37.012 byte dipakai untuk
  membuat hasil Markdown pada database paket validasi.

### Hasil yang diamati

- DOCX berhasil dikonversi dan menghasilkan `sample.md` dengan 367 karakter.
- Editor dibuka dari detail hasil Riwayat. Status awal menunjukkan
  `Tersimpan` dan seluruh Markdown sintetis termuat.
- Penanda sintetis `PR27AUTOSAVEOK` dimasukkan ke dokumen. Setelah jeda
  autosave, status kembali menunjukkan `Tersimpan`; pencarian pada
  `files/converted/sample.md` melalui `run-as` menemukan penanda tersebut.
- Setelah keluar dari Editor dan membukanya kembali, penanda tetap ada.
- Setelah paket dihentikan paksa dan diluncurkan ulang, Riwayat menampilkan
  382 karakter dan Editor kembali memuat penanda. Ini memverifikasi persistensi
  pada satu perangkat setelah autosave normal dan restart aplikasi.

### Batas validasi

- Hanya satu edit sintetis yang diuji. Edit beruntun saat penyimpanan berjalan,
  penghentian proses sebelum autosave selesai, toolbar formatting, dan perangkat
  Android lain belum diuji.
- Grant Premium masih sementara. Billing dan entitlement pembelian tidak diuji.
- Tidak ada perubahan kode aplikasi, quota-tracking, atau data aplikasi utama.

### Pembersihan

- Paket `com.domark.domark.validation` dihapus setelah pemeriksaan selesai;
  `com.domark.domark` tetap terpasang.
- Fixture dan folder `/sdcard/Download/DoMark-PR27-20261026` dihapus.
- File screenshot dan hierarki UI sementara dihapus dari perangkat dan folder
  temp lokal. Konfigurasi suffix Gradle dipulihkan.
- Pemeriksaan akhir menunjukkan `pubspec.yaml`, `pubspec.lock`, dan
  `android/app/build.gradle.kts` tidak memiliki perubahan.

---

## 21. VALIDASI SYNTAX HIGHLIGHTING DAN TOOLBAR EDITOR - 26 OKTOBER 2026

### Lingkup dan setup

- Issue #29 memvalidasi Editor Markdown Premium pada SM-A075F menggunakan grant
  Premium sementara. Billing dan entitlement pembelian tidak diuji.
- APK debug dibangun dan dipasang sebagai `com.domark.domark.validation`;
  package utama `com.domark.domark` tetap terpasang.
- `flutter pub get --offline` berhasil tanpa perubahan `pubspec.yaml` atau
  `pubspec.lock`. `flutter build apk --debug --no-pub` berhasil dalam 125,4
  detik. Metadata APK dan `aapt dump badging` menunjukkan ID validasi.
- `applicationIdSuffix = ".validation"` hanya ditambahkan sementara ke blok
  debug `android/app/build.gradle.kts`, lalu perubahan dipulihkan.
- Onboarding memakai profil sintetis `ValidasiEditor` dengan peran Mahasiswa.
  `spike_fixtures/sample.docx` berukuran 37.012 byte dikonversi melalui alur
  aplikasi normal menjadi `sample.md` dengan 367 karakter.

### Hasil yang diamati

- Screenshot Editor menunjukkan heading Markdown berwarna berbeda dari teks
  normal dan penanda bold/italic mendapat gaya berbeda. Floating pill terlihat.
- Hierarki UI menunjukkan kelima tombol: Bold, Italic, Heading, Tabel, dan
  Tautan.
- Bold tanpa seleksi menyisipkan `**tebal**`. Tombol Heading menyisipkan awalan
  `## ` pada baris aktif, Tabel menyisipkan tabel dua kolom, dan Tautan
  menyisipkan `[teks tautan](url)`.
- Saat Bold diikuti Italic, lalu Heading, Tabel, dan Tautan tanpa memindahkan
  kursor, placeholder yang terpilih berubah dan kursor tertinggal sebelum
  delimiter penutup. Hasil simpan memuat delimiter `**` yang tidak seimbang;
  tabel dan tautan berikutnya tersisip sebelum delimiter tersebut. Ini temuan
  interaksi toolbar yang perlu perbaikan dalam lingkup terpisah. Kode tidak
  diubah pada Issue #29.
- Status Editor menunjukkan `Tersimpan`. Setelah keluar dan membuka Editor
  kembali, marker `PR29Toolbar` dan urutan Markdown yang sama tetap ada.

### Batas validasi

- Uji dilakukan pada satu perangkat, satu fixture, dan grant Premium sementara.
- Screenshot mengonfirmasi warna heading dan teks bold/italic; kontras warna
  formal dan perilaku syntax highlight untuk seluruh kombinasi token belum
  diukur.
- Tombol diuji berurutan dalam satu sesi. Seleksi teks yang berbeda, seluruh
  kombinasi toolbar, Preview terhadap hasil yang tidak seimbang, force-stop
  sebelum autosave, perangkat lain, serta Billing belum diuji.
- Tidak ada perubahan kode aplikasi, entitlement, quota-tracking, atau data
  aplikasi utama.

### Pembersihan

- `com.domark.domark.validation` dihapus; `com.domark.domark` tetap terpasang.
- Fixture dan folder `/sdcard/Download/DoMark-PR29-20261026` dihapus.
- Screenshot dan hierarki UI sementara dihapus dari perangkat serta folder temp
  lokal. Konfigurasi suffix Gradle dipulihkan.
- Pemeriksaan akhir tidak menemukan perubahan pada `pubspec.yaml`,
  `pubspec.lock`, atau `android/app/build.gradle.kts`.

---

## 22. PERBAIKAN DELIMITER TOOLBAR EDITOR - 28 OKTOBER 2026

### Diverifikasi pada worktree point 1

- Issue #29 sudah ditutup setelah validasi perangkat. Issue #33 dibuat terpisah
  untuk memperbaiki bug yang ditemukan saat urutan tombol toolbar.
- `_wrapSelection` kini memindahkan kursor melewati delimiter asterisk penutup
  yang berpasangan di sekitar teks terpilih. Ini mencegah Heading, Tabel, dan
  Tautan berikutnya tersisip sebelum delimiter lama.
- Tes widget baru menjalankan Bold, Italic, Heading, Tabel, dan Tautan secara
  berurutan, memeriksa hasil autosave, lalu memastikan teks tetap sama saat
  Editor dibuka kembali.

### Validasi

- `dart pub get --offline` berhasil dan tidak mengubah `pubspec.yaml` atau
  `pubspec.lock`.
- Tes `test/editor_toolbar_regression_test.dart` lulus setelah perubahan.
- Analisis terarah pada `markdown_editor_page.dart` dan tes regresi tidak
  menemukan masalah.
- `dart format` dan `git diff --check` selesai tanpa perubahan format lanjutan
  atau whitespace error.
- `graphify update .` berhasil. Satu manifest sementara menghasilkan nol node
  pada graph; graphify mencatat bahwa file itu akan dicoba ulang pada update
  berikutnya.

### Batas dan status

- Urutan yang semula gagal kini lulus dalam widget test dan hasil autosave
  diperiksa setelah membuka ulang widget. Validasi perangkat setelah perbaikan
  belum dilakukan.
- Perubahan hanya pada posisi kursor toolbar. Pipeline konversi, kuota,
  entitlement, grant Premium sementara, dan Billing tidak diubah.
- Perubahan berada di branch `fix/editor-toolbar-delimiters` untuk Issue #33.
  PR #34 sudah merged pada 28 Oktober 2026 dengan merge commit
  `db456102dde104b3b1aded254b7c8e20fa5d9ee1`. GitHub tidak melaporkan checks
  yang dikonfigurasi; ini bukan hasil lulus.

---

## 23. TINDAK LANJUT VALIDASI PERANGKAT TOOLBAR EDITOR - 28 OKTOBER 2026

### Diverifikasi pada sesi ini

- Issue #35 dibuat untuk validasi perangkat setelah PR #34 dan pembaruan
  catatan terkait.
- Draft PR #36 dibuat dari branch `test/editor-toolbar-device-validation`
  untuk koreksi changelog dan pencatatan batas validasi. Issue #35 tetap
  terbuka dan PR tidak menutup Issue tersebut.
- `gh pr view 34` mengonfirmasi PR #34 berstatus merged dengan merge commit
  `db456102dde104b3b1aded254b7c8e20fa5d9ee1`.
- `gh pr checks 34` melaporkan tidak ada checks pada branch tersebut. Ini bukan
  hasil lulus.
- Widget test `test/editor_toolbar_regression_test.dart` belum menghasilkan
  hasil: `flutter test --no-pub` tidak mengeluarkan output dan dihentikan.
  Persiapan paket offline juga tidak selesai, sehingga test tidak dapat
  diverifikasi pada sesi ini.
- Validasi fisik belum dilakukan. `adb devices -l` gagal karena ADB tidak dapat
  membuat direktori konfigurasi `.android` di lingkungan ini; Desktop Commander
  juga melaporkan perangkat Lenovo offline.

### Batas dan status

- Belum ada hasil baru yang membuktikan toolbar pasca-PR #34 pada perangkat
  Android. Issue #35 tetap terbuka sampai validasi perangkat dilakukan.
- Tidak ada perubahan pada kode aplikasi, database, data hasil konversi,
  checkpoint, kuota, entitlement, izin, atau konfigurasi dependency.

---

## 24. VALIDASI MAPPING DOKUMEN NYATA - 28 OKTOBER 2026

### Setup dan cakupan

- Validasi dilakukan pada Samsung Galaxy A07 (`SM-A075F`, Android 16) lewat
  ADB lokal. ADB dalam sandbox tidak dapat membuat direktori konfigurasi
  `.android`; menjalankan ADB dengan izin akses lokal menyelesaikan kendala.
  Desktop Commander tidak digunakan.
- APK validasi memakai application ID `com.domark.domark.validation`, terpisah
  dari `com.domark.domark`. APK dibangun dari source Issue #37 dengan suffix
  sementara yang dipulihkan setelah build.
- Sepuluh berkas publik dipilih lewat SAF dari folder perangkat
  `Download/DoMark-Issue37-20261028`. Semua konversi dijalankan satu per satu
  dari UI aplikasi. Paket validasi dan folder berkas uji dihapus setelah uji;
  package utama `com.domark.domark` tetap terpasang.
- Hasil di bawah adalah status dan jumlah karakter yang tampil pada halaman
  hasil. Isi Markdown tidak diperiksa secara semantik, jadi status berhasil
  belum membuktikan seluruh mapping sesuai sumber.

### Hasil yang diamati

| # | Berkas | Status pada aplikasi | Hasil yang tampil |
|---|---|---|---|
| 1 | `01_research_form.docx` | Berhasil | 2.257 karakter |
| 2 | `02_final_report_instructions.docx` | Berhasil | 2.898 karakter |
| 3 | `03_pi_project_report.docx` | Berhasil | 8.828 karakter |
| 4 | `04_nsf_stem_report.pdf` | Gagal pada validasi | "Dokumen hasil tidak valid, konversi dibatalkan." |
| 5 | `05_nsf_table_001.pdf` | Berhasil, hasil sangat pendek | 13 karakter |
| 6 | `06_nsf_table_005.pdf` | Berhasil, hasil sangat pendek | 13 karakter |
| 7 | `07_ccat_outreach_log.xlsx` | Berhasil | 44.547 karakter |
| 8 | `08_nsf_table_001.xlsx` | Berhasil | 2.009 karakter |
| 9 | `09_usda_presentation_3.pptx` | Berhasil | 5.337 karakter, 8 gambar |
| 10 | `10_usda_presentation_5.pptx` | Berhasil | 2.873 karakter, 34 gambar |

Pemeriksaan sumber lokal terpisah menggunakan `pypdf.PdfReader` menemukan
144.305 karakter teks dalam 77 halaman PDF #4, 2.262 karakter dalam PDF #5,
dan 1.990 karakter dalam PDF #6. Angka ini berasal dari ekstraksi pada host,
bukan dari aplikasi. Bukti ini menunjukkan dua PDF tabel memiliki teks yang
seharusnya dapat dipakai untuk membandingkan keluaran; penyebab hasil aplikasi
13 karakter belum ditentukan.

### Temuan dan batas

- Acceptance criterion Fase 6 untuk sepuluh dokumen belum terpenuhi. PDF #4
  ditolak oleh validator; halaman UI hanya menampilkan pesan umum. Detail
  `validation.issues` tidak terlihat pada halaman yang diuji dan tidak ada
  penyebab spesifik yang berhasil dikonfirmasi.
- PDF #5 dan #6 dinyatakan berhasil oleh aplikasi, tetapi panjang hasil yang
  terlihat jauh lebih pendek daripada teks sumber. Ini indikasi kuat bahwa
  keluaran perlu diperiksa, bukan bukti final tentang penyebab atau aturan
  mapping yang gagal.
- DOCX mencakup formulir dan instruksi. Tes ini hanya memeriksa hasil status
  dan jumlah karakter, bukan struktur heading Markdown satu per satu.
- Source PDF diperiksa secara lokal dengan `pypdf`; itu bukan pemanggilan
  entry point produksi aplikasi dan bukan pembuktian hasil Android.
- Tidak ada kode, data konversi, checkpoint, atau quota-tracking yang diubah.
  Tidak ada perbaikan aplikasi dilakukan sebagai bagian validasi ini.

## 25. PERBAIKAN MAPPING PDF DAN VALIDASI ULANG 10 DOKUMEN - 28 OKTOBER 2026

### Bukti yang diverifikasi pada sesi ini

- Issue #37 dibuat untuk menindaklanjuti tiga anomali PDF pada uji 10 dokumen.
  Branch kerja dibuat dari `origin/main` setelah PR #38 terverifikasi merge.
- Penyebab PDF dengan outline ditemukan pada `pdf_conv.convert`: cabang yang
  menambahkan heading bookmark tidak memasukkan teks badan halaman. PDF tabel
  tanpa outline juga kehilangan isi karena hasil span tidak dipertahankan.
- Validator Dart menganggap footnote literal seperti `* p < 0.05` sebagai
  emphasis tunggal yang tidak tertutup, walau tanda tersebut tidak dapat
  membuka emphasis Markdown karena diikuti spasi.
- Perbaikan mengeluarkan teks halaman baik saat bookmark tersedia maupun
  tidak, menghindari pengulangan judul bookmark yang ditemukan pada span, dan
  menghitung delimiter italic sesuai batas whitespace serta escape.
- Tes entry point produksi Python `api.convert_document(write_output=False)`
  untuk PDF dengan outline lulus. Pemeriksaan resume produksi yang memanggil
  `api.convert_document` dan `api.resume_parse` juga lulus 97 pemeriksaan.
- `flutter test --no-pub test/validation_test.dart` lulus 22 tes. APK debug
  arm64 berhasil dibangun dan diuji pada Samsung SM_A075F, Android 16, melalui
  UI aplikasi dan pemilih dokumen Android.
- Kesepuluh dokumen uji berhasil dan lolos validasi pada perangkat:

| # | Format | Keluaran yang tampil |
|---|---|---|
| 1 | DOCX | 2.257 karakter |
| 2 | DOCX | 2.898 karakter |
| 3 | DOCX | 8.828 karakter |
| 4 | PDF laporan | 143.519 karakter, 5 gambar |
| 5 | PDF tabel | 2.194 karakter |
| 6 | PDF tabel | 1.955 karakter |
| 7 | XLSX | 44.547 karakter |
| 8 | XLSX | 2.009 karakter |
| 9 | PPTX | 5.337 karakter, 8 gambar |
| 10 | PPTX | 2.873 karakter, 34 gambar |

- Isi keluaran PDF dibaca kembali dari file internal paket validasi di
  perangkat. PDF laporan memiliki 79 heading dan 143.519 karakter; pemeriksaan
  penanda isi `NATIONAL SCIENCE BOARD`, `Table of Contents`, `Executive
  Summary`, dan `* p < 0.05` semuanya ditemukan. Kedua keluaran tabel juga
  berisi judul dan data tabel, bukan hanya heading.
- Validasi tambahan semua dokumen di host berhasil untuk DOCX, PDF, dan PPTX.
  Host tidak memiliki modul `openpyxl`, sehingga pemeriksaan host untuk XLSX
  tidak dapat dijalankan. Kedua XLSX tetap berhasil diuji pada perangkat.

### Batas dan tindak lanjut

- Hasil ini membuktikan pemetaan untuk sepuluh dokumen uji, bukan untuk semua
  variasi PDF. Teks PDF hasil scan tanpa lapisan teks tetap di luar cakupan
  karena proyek tidak menggunakan OCR.
- `flutter analyze` untuk berkas validator dan tes dicoba beberapa kali,
  termasuk dengan `--no-pub` dan `--verbose`; perintah tidak mengeluarkan hasil
  dan proses dihentikan. Analisis statis belum terverifikasi.
- Paket validasi `com.domark.domark.validation`, folder uji khusus Issue #37,
  serta dua file diagnostik sementara sudah dibersihkan. Verifikasi ADB
  menunjukkan `com.domark.domark` masih terpasang dan folder uji sudah tidak
  ada.
- Setelah review diff dan pemeriksaan encoding, commit satu berkas per commit,
  push branch, buat PR draft untuk Issue #37, lalu tambahkan laporan review
  konsolidasi setelah PR tersedia. Jangan merge.

## 26. AUDIT AKSESIBILITAS TAP TARGET DAN KONTRAS - 28 OKTOBER 2026

### Bukti yang diverifikasi pada sesi ini

- Issue #40 dibuat untuk audit aksesibilitas Fase 6. Implementasi berlangsung
  pada worktree `fix/accessibility-tap-target-audit` yang bercabang dari
  `origin/main`.
- Pemeriksaan tap target memakai `androidTapTargetGuideline` dari Flutter
  terhadap pohon semantik yang benar-benar dirender. Layar yang diperiksa:
  tab utama dan drawer, riwayat kosong, Editor, Settings, Subscription Detail,
  onboarding, tour, Premium Sheet, halaman Subscription, konfirmasi dan hasil
  konversi, detail riwayat, Editor Markdown, serta Gabung File.
- Pemeriksaan rasio warna memakai nilai token aktif dari `AppColors.dark` dan
  `AppColors.light`. Pasangan `primary`, `error`, dan `premium` diperiksa pada
  `surface`, `background`, dan `backgroundAlternate` dengan ambang teks normal
  4.5:1; pasangan teks utama/sekunder dan tombol primary juga diperiksa.
- `flutter test --no-pub test/accessibility_tap_target_test.dart
  test/convert_pages_test.dart test/design_contrast_test.dart` lulus 57 tes.
  Tidak ditemukan pasangan atau tap target yang gagal pada cakupan tersebut.
- `git diff --check` bersih. `graphify update .` selesai; Graphify melaporkan
  satu berkas manifest diagnostik menghasilkan nol node dan tidak masuk graph.

### Batas dan tindak lanjut

- Pemeriksaan pada perangkat belum berjalan. `adb devices -l` gagal sebelum
  enumerasi perangkat di sandbox karena ADB mencoba membuat direktori
  `\\.android` dan mendapat `Permission denied`. Setelah ADB dijalankan dengan
  izin perangkat, Samsung SM_A075F terdeteksi dan APK validasi arm64 dengan
  package `com.domark.domark.validation` berhasil dibangun serta dipasang.
- APK validasi tidak mencapai UI aplikasi. Layar menampilkan pesan
  "Penyimpanan terenkripsi gagal dibuka" dan rincian "Failed to load dynamic
  library at path: libdartjni.so"; pesan menyatakan library ditemukan tetapi
  tidak dapat dimuat. Akar penyebab belum diketahui. Package utama
  `com.domark.domark` tetap terpasang terpisah. Package validasi sengaja
  dibiarkan terpasang agar kegagalan dapat dilihat langsung di perangkat.
- `flutter analyze --no-pub` tidak menghasilkan keluaran lanjutan setelah
  status awal dan dihentikan. Analisis statis belum terverifikasi.
- Checklist Fase 6 di `docs/IMPLEMENTATION_PLAN.md` belum diselaraskan di sini.
  Berkas tersebut memuat karakter em dash pada teks lama, sedangkan aturan
  proyek melarang em dash pada setiap berkas yang diubah. Status bukti terbaru
  untuk sepuluh dokumen uji sudah dicatat pada bagian 25 di atas; checklist
  plan perlu pembaruan terpisah dengan format yang memenuhi aturan encoding.
- Setelah token GitHub di-refresh, branch didorong dan PR draft #41 dibuat
  untuk Issue #40. `gh pr checks 41` melaporkan tidak ada checks yang
  dikonfigurasi; ketiadaan checks bukan hasil lulus. Laporan review konsolidasi
  tersedia di `docs/review/CODE_REVIEW.md`. PR tetap Draft karena analisis
  statis belum terverifikasi dan aplikasi validasi belum melewati startup
  pada perangkat.

## 27. NAMA GENERIK UNTUK CONTOH ONBOARDING - 28 OKTOBER 2026

### Perubahan

- Placeholder field nama onboarding memakai contoh netral `Nama Pengguna`.
- Nilai nama sintetis pada tes domain, widget onboarding, dan profil memakai
  `Nama Contoh` atau `Pengguna Contoh`.
- Tidak ada perubahan pada skema, penyimpanan profil, data pengguna, atau
  perilaku validasi.
- Catatan kepemilikan proyek dan hasil uji historis tidak diubah. Itu bukan
  placeholder aktif atau data fixture untuk tes baru.

### Validasi dan batas

- `git diff --check` bersih.
- `flutter test --no-pub test/onboarding_domain_test.dart
  test/onboarding_widget_test.dart test/user_profile_test.dart` belum berjalan:
  Flutter 3.47.5 crash di `testCompilerBuildNativeAssets` dengan
  `StateError: Bad state: No element`, sebelum tes dikompilasi. Log crash
  sementara sudah dihapus.
- `dart analyze` untuk berkas yang berubah dicoba tetapi tidak menghasilkan
  keluaran setelah pesan awal; proses dihentikan. Analisis statis belum
  terverifikasi.
- `docs/IMPLEMENTATION_PLAN.md` berisi contoh greeting dari catatan uji
  perangkat historis. Berkas itu tidak diubah karena bukan placeholder aktif
  dan mengandung em dash lama yang tidak boleh tersisa dalam berkas yang
  diubah. Catatan kepemilikan pada dokumen lain juga dipertahankan.

## 28. PEMULIHAN STARTUP APK VALIDASI `libdartjni.so` - 28 OKTOBER 2026

### Temuan yang diverifikasi

- Paket utama `com.domark.domark` dibuka pada Samsung SM-A075F dan mencapai
  Home. Paket validasi `com.domark.domark.validation` menampilkan error yang
  sama seperti laporan sebelumnya saat diuji secara terpisah.
- APK validasi lama tidak memuat `lib/arm64-v8a/libdartjni.so` dan tidak
  memuat kelas `io.flutter.plugins.GeneratedPluginRegistrant` pada DEX.
  Logcat proses validasi mencatat `ClassNotFoundException` untuk kelas
  registrant tersebut. APK utama memuat keduanya.
- Dependency `jni` memanggil `System.loadLibrary("dartjni")` dari plugin
  Android-nya. Pada worktree baru, metadata paket Flutter belum tersedia.
  `flutter pub get --offline` berhasil membuat metadata dan registrant yang
  mendaftarkan `JniPlugin` serta `JniFlutterPlugin`; `pubspec.lock` tidak
  berubah.
- APK debug baru dibangun terpisah dengan ID `com.domark.domark.validation`.
  Isinya memuat `lib/arm64-v8a/libdartjni.so` dan kelas registrant. Setelah
  diperbarui dengan `adb install -r`, paket validasi melewati startup,
  membuka database untuk memuat status onboarding, lalu mencapai langkah
  pertama onboarding. Logcat mencatat pemuatan `libdartjni.so` berstatus
  `ok`. Paket utama tidak ditimpa.
- Akar masalah yang dibuktikan adalah artefak validasi lama dibangun tanpa
  hasil registrasi plugin Flutter yang sesuai: plugin JNI dan native library
  `libdartjni.so` tidak masuk ke APK. Memperbarui metadata Flutter sebelum
  build menghasilkan APK validasi yang dapat dimulai.

### Validasi dan batas

- `flutter pub get --offline`: berhasil; `pubspec.lock` tidak berubah.
- `flutter build apk --debug --no-pub --target-platform android-arm64`:
  berhasil, 152 detik. APK memakai ID validasi terpisah dan mencakup native
  library serta registrant.
- `flutter test --no-pub test/user_profile_test.dart test/widget_test.dart`:
  21 tes lulus.
- `flutter analyze --no-pub`: tidak bersih; 7 diagnostic. Satu info tentang
  kurung kurawal di `preview_page.dart`, satu unused import di tes aksesibilitas,
  empat unused local `px` di tes ikon, dan satu non-null assertion tidak perlu
  di tes identitas. Tidak ada diagnostic pada perubahan Issue #44.
- Perangkat: Samsung SM-A075F, Android 16, API 36. Tidak ada konversi dokumen
  atau penggunaan kuota selama verifikasi ini.
- `android/app/build.gradle.kts` hanya diubah sementara untuk suffix paket
  validasi lalu dipulihkan. APK dan screenshot diagnostik lokal dibersihkan.
  Data paket utama tidak dihapus atau diperbarui.

## 29. WIDGET TEST PREVIEW DAN PERBAIKAN RETRY - 28 OKTOBER 2026

### Temuan dan perubahan

- Preview Markdown dan Editor sudah ada sejak pekerjaan terdahulu pada
  Issue #5 / PR #6. Pekerjaan ini menambahkan cakupan widget test yang
  sebelumnya belum tersedia untuk halaman Preview.
- Test mencakup render Markdown dan pergantian ke Raw Markdown, indikator
  loading, hasil kosong, kegagalan baca lalu coba ulang, salin ke clipboard,
  serta feedback saat share tidak memiliki aplikasi penerima.
- Test retry menemukan callback `setState` mengembalikan objek `Future`.
  Callback diperbaiki agar operasi baca dimulai di luar `setState`, sedangkan
  closure `setState` hanya memperbarui state secara sinkron.
- Kebijakan akses Premium sementara tetap terbuka. Tidak ada integrasi
  Billing, perubahan penyimpanan produksi, kuota, checkpoint runtime, atau
  database.

### Validasi dan batas

- `flutter pub get --offline`: berhasil menyiapkan metadata paket untuk
  worktree; `pubspec.lock` tidak berubah.
- `flutter test --no-pub test/preview_page_test.dart`: 6 widget test lulus.
- `flutter analyze --no-pub lib/features/preview/presentation/preview_page.dart
  test/preview_page_test.dart`: tidak menemukan masalah.
- `dart format` pada kedua berkas: tidak ada perubahan format tersisa.
- Flutter test pertama kali crash sebelum kompilasi karena `.dart_tool` belum
  ada di worktree. Setelah metadata paket dibuat, test berjalan. Retry awalnya
  gagal dan mengungkap bug callback; seluruh test lulus sesudah perbaikan.
- Validasi share memakai MethodChannel mock. Belum dilakukan validasi manual
  halaman Preview atau Android share sheet pada perangkat.
- Issue #46 terhubung ke PR draft #47. `gh pr checks 47` tidak melaporkan
  checks yang dikonfigurasi; ketiadaan checks bukan hasil lulus.

## 30. PREVIEW GAMBAR DAN VALIDASI PERANGKAT - 29 OKTOBER 2026

### Terverifikasi pada sesi ini

- `docs/SPEC.md` menetapkan dua format gambar: Markdown standar dan
  Obsidian-style `![[nama-file.png]]`. Renderer Preview sebelumnya hanya
  menangani sintaks Markdown standar.
- Sebelum perubahan, APK debug validasi menampilkan
  `![[doc-image-1.png]]` sebagai teks di Preview untuk hasil DOCX sintetis
  yang memiliki satu gambar. Teks dan tabel pada dokumen itu tampil benar.
- Renderer kini mengubah wikilink Obsidian menjadi sintaks gambar Markdown
  hanya untuk tampilan Preview, dan hanya jika nama file cocok persis dengan
  daftar aset hasil. Mode Markdown mentah tetap menampilkan sumber aslinya.
- Pada perangkat Samsung SM-A075F dengan Android 16, API 36, APK dipasang
  dengan ID terpisah `com.domark.domark.previewvalidation`. Hasil sintetis
  menampilkan gambar, teks, dan tabel pada Preview. Preview dibuka dari
  halaman hasil Convert dan dari detail Riwayat.
- Mode Markdown mentah mempertahankan `![[doc-image-1.png]]`. Editor dibuka
  dan ditutup kembali tanpa mengubah hasil. Tombol salin menampilkan
  konfirmasi. Android share sheet menampilkan `DoMark_Preview_Sample.zip`;
  sheet ditutup tanpa memilih aplikasi penerima.
- APK utama `com.domark.domark` tidak dipasang ulang atau dibuka untuk tes.
  Fixture yang dipakai dibuat khusus untuk tes dan tidak berisi data pribadi.

### Validasi

- `flutter test --no-pub test/preview_page_test.dart`: 7 tes lulus, termasuk
  tes gambar Obsidian dan kontrak mode mentah.
- `flutter analyze --no-pub lib/features/preview/presentation/preview_page.dart
  test/preview_page_test.dart`: tidak menemukan masalah.
- `flutter build apk --debug --no-pub --target-platform android-arm64`:
  berhasil. `aapt dump badging` memastikan ID APK
  `com.domark.domark.previewvalidation`.
- `git diff --check`: bersih. Perubahan `applicationIdSuffix` hanya sementara
  untuk build perangkat dan sudah dipulihkan.
- Share sheet diuji sampai terlihat, tetapi tidak mengirim file ke aplikasi
  tujuan. Pengujian perangkat terbatas pada satu fixture DOCX sintetis.

## 31. EDITOR MARKDOWN: VALIDASI TOOLBAR DAN ISI KOSONG - 29 OKTOBER 2026

### Temuan dan perubahan

- Issue #58 memvalidasi toolbar Editor setelah perbaikan delimiter pada Issue
  terdahulu. APK uji dipasang dengan ID terpisah
  `com.domark.domark.editorvalidation` pada Samsung SM-A075F, Android 16, API
  36. Fixture `DoMark_Editor_Issue58.docx` dibuat khusus untuk pengujian dan
  dipilih dari Downloads; tidak ada dokumen pribadi yang dibuka.
- Pada APK sebelum perubahan, urutan toolbar menghasilkan:
  `## ***tebal***`, tabel dua kolom, dan `[teks tautan](url)`. Hasil tersimpan
  dan tetap muncul setelah aplikasi ditutup dan dibuka kembali.
- Saat seluruh isi dokumen dihapus dan autosave selesai, layar Editor berubah
  menjadi layar pesan simpan dan menyembunyikan TextField serta toolbar.
  Pembacaan ulang dokumen kosong berhasil, tetapi tampilan tersebut membuat
  pengguna harus keluar dan membuka Editor lagi untuk melanjutkan penyuntingan.
- `MarkdownEditorPage` kini hanya menampilkan layar pesan khusus ketika proses
  pemuatan gagal. Dokumen kosong yang berhasil dimuat atau disimpan tetap
  menggunakan editor penuh. Test regresi memastikan toolbar masih ada setelah
  konten dikosongkan dan tersimpan.
- Pada APK sesudah perubahan, dokumen sintetis yang sudah berisi hasil toolbar
  tetap tampil setelah aplikasi dibuka ulang. Menghapus semua teks lalu
  menunggu autosave juga mempertahankan TextField dan toolbar.

### Validasi

- `flutter test --no-pub test/editor_toolbar_regression_test.dart`: 2 tes
  lulus, termasuk urutan toolbar dan dokumen kosong yang tersimpan.
- `flutter analyze --no-pub
  lib/features/editor/presentation/markdown_editor_page.dart
  test/editor_toolbar_regression_test.dart`: tidak menemukan masalah.
- `flutter build apk --debug --no-pub --target-platform android-arm64`:
  berhasil. `aapt dump badging` memastikan ID terisolasi
  `com.domark.domark.editorvalidation`.
- APK diperbarui pada perangkat dengan `adb install -r`; data fixture pada
  paket uji dipertahankan selama pembaruan. Package aplikasi utama tidak
  dipasang ulang atau dibuka untuk pengujian ini.
- `git diff --check`: bersih. Penambahan `applicationIdSuffix` pada
  `android/app/build.gradle.kts` hanya untuk build validasi dan sudah
  dipulihkan.
- Batas validasi: satu model perangkat dan satu DOCX sintetis. Editor dibuka
  dari detail Riwayat; jalur Editor dari Preview tidak diuji ulang pada sesi
  ini. Hash APK validasi: `BB530544EFA428013FCF54E81CB01719F5889BD40EE4DAC3BAF4CAB70A8F3815`.

## 32. GABUNG FILE: ACCEPTANCE DAN VALIDASI PERANGKAT - 29 OKTOBER 2026

### Diverifikasi pada sesi ini

- Issue #62 dibuat untuk menutup acceptance Gabung File yang tertinggal.
  Worktree dibuat dari `origin/main` pada commit
  `60d1e0a7755891d43500f0160afcf7a3ae05f440`.
- Implementasi halaman dan controller yang sudah ada meneruskan urutan,
  judul, dan opsi daftar isi ke alur merge. Tidak ditemukan kegagalan kode
  aplikasi saat acceptance diuji; perubahan aplikasi tidak diperlukan.
- Ditambahkan `test/history_merge_page_test.dart` untuk membuktikan drag-reorder
  mengubah urutan yang diteruskan, judul custom dipangkas whitespace-nya,
  toggle daftar isi nonaktif diteruskan, serta nilai judul dan TOC bawaan
  diteruskan dengan benar.
- Empat DOCX sintetis dibuat khusus untuk sesi ini: dua tanpa gambar dan dua
  dengan gambar. APK validasi terpisah ber-ID
  `com.domark.domark.validation` dipasang pada Samsung SM-A075F, Android 16,
  API 36. Aplikasi utama `com.domark.domark` tidak dipasang ulang atau dibuka.
- Kedua dokumen tanpa gambar berhasil dikonversi menjadi Markdown dan merge
  dengan urutan `Tanpa Aset Alfa` lalu `Tanpa Aset Beta`, judul custom
  `Rangkuman Alpha Beta`, dan TOC nonaktif. Isi file hasil diverifikasi
  langsung dari sandbox: judul sesuai, penanda isi Alfa mendahului Beta, dan
  tidak ada bagian daftar isi. Entri berjudul custom muncul di Riwayat.
- Kedua dokumen bergambar berhasil dikonversi menjadi ZIP dan merge setelah
  urutannya diubah menjadi `Aset Alfa` lalu `Aset Beta`, dengan judul custom
  `Rangkuman Gambar` dan TOC aktif. Arsip hasil berukuran 844 byte dengan
  SHA-256 `921710fff3188babeb267deac6e662dae0d7f93aed72075d8ca33b93b5e994c9`.
  Arsip berisi satu Markdown, dua PNG 92 byte bernama
  `01-01-doc-image-1.png` dan `02-01-doc-image-1.png`, serta referensi yang
  cocok. TOC memuat Alfa sebagai Dokumen 1 dan Beta sebagai Dokumen 2.
- APK validasi ARM64 berhasil dibuat. Application ID diverifikasi sebagai
  `com.domark.domark.validation`; ukuran 149.353.454 byte dan SHA-256
  `49134D30A37B41647C7304DC263D3E3CA7E22A84734E395E39F0A8299376261B`.
- Paket validasi dihapus setelah pengujian. Folder fixture di Downloads dan
  screenshot sementara di perangkat diverifikasi sudah terhapus. Paket utama
  masih terpasang. Fixture dan arsip yang disalin untuk pemeriksaan lokal juga
  dihapus dari TEMP.

### Validasi

- `flutter pub get --offline`: berhasil menyiapkan paket di worktree; tidak
  ada perubahan pada `pubspec.yaml` atau `pubspec.lock`.
- `flutter test --no-pub test/history_merge_page_test.dart`: 2 tes lulus.
- `flutter analyze --no-pub lib/features/history/presentation/history_merge_page.dart
  lib/features/history/application/history_merge_controller.dart
  test/history_merge_page_test.dart`: tidak menemukan masalah.
- `flutter build apk --debug --no-pub --target-platform android-arm64`:
  berhasil. Android SDK mengeluarkan peringatan bahwa pemrosesnya mengenali
  XML SDK sampai versi 3 sedangkan ditemukan berkas versi 4; build tetap
  selesai.
- `aapt dump badging`, `adb install`, `adb` pada perangkat, pembacaan output
  internal, pemeriksaan isi ZIP, dan SHA-256 digunakan untuk memverifikasi
  hasil di atas.
- `git diff --check`: bersih. Suffix application ID `.validation` di
  `android/app/build.gradle.kts` hanya dipakai sementara untuk build dan sudah
  dipulihkan. Tidak ada perubahan dependency.

### Batas validasi

- Pengujian perangkat terbatas pada satu Samsung SM-A075F dan fixture DOCX
  sintetis. Dokumen pribadi tidak dipilih.
- Widget test memverifikasi data yang dikirim UI ke controller; lintasan Kotlin,
  Chaquopy, Python, penyimpanan file, validasi Dart, dan Riwayat dibuktikan
  terpisah melalui uji perangkat.

## 33. VALIDASI BATAS UKURAN PREMIUM 50 MIB - 29 OKTOBER 2026

### Status bukti

Bagian ini mencatat validasi yang dilakukan pada sesi ini setelah PR #63
digabung. Basis worktree adalah `origin/main` pada merge PR #63.

### Temuan dan hasil

- `premiumAccessProvider` diperiksa langsung dan masih mengembalikan `true`.
  Tidak ada perubahan pada provider atau kode produksi.
- `QuotaGuard` menetapkan batas Premium sebesar `50 * 1024 * 1024` byte.
  Tes sebelumnya hanya membuktikan ukuran 45 MiB boleh dan tidak menguji
  batas tepat atau byte pertama di atas batas.
- Tes diperbarui untuk membuktikan 50 MiB tepat diterima dan 50 MiB + 1 byte
  ditolak dengan alasan `premium_file_too_large` serta pesan batas Premium.
- Tes alur picker dan gerbang validasi membuktikan provider Premium default
  tetap terbuka, file tepat 50 MiB bisa mencapai konfirmasi, dan file 50 MiB
  + 1 byte ditolak tanpa menambah kuota. Tiga skenario lama yang khusus
  menguji paket gratis kini menyuntikkan akses Free secara eksplisit.
- Validasi perangkat menggunakan APK debug terisolasi
  `com.domark.domark.validation` pada Samsung SM-A075F, Android 16, API 36.
  Fixture sintetis tepat 52.428.800 byte masuk ke halaman Konfirmasi dengan
  tombol Convert aktif. Fixture 52.428.801 byte menampilkan penolakan batas
  Premium dan tombol Convert nonaktif.
- File fixture berisi byte nol dan sengaja tidak dikonversi. Uji perangkat ini
  hanya membuktikan impor serta gerbang ukuran, bukan konversi DOCX 50 MiB,
  performa, atau konsumsi memori pada ukuran tersebut.
- Setelah pengujian, APK validasi dan file sementara di perangkat serta TEMP
  dihapus. Paket utama `com.domark.domark` tetap terpasang. Tidak ada dokumen
  pribadi yang dipilih, dan data aplikasi utama tidak dihapus atau direset.

### Validasi

- `flutter pub get --offline`: dependency tersedia; `pubspec.yaml` dan
  `pubspec.lock` tidak berubah.
- `flutter test --no-pub test/quota_guard_test.dart test/convert_flow_test.dart`:
  51 tes lulus.
- `flutter analyze --no-pub test/quota_guard_test.dart test/convert_flow_test.dart`:
  tidak menemukan isu.
- `dart format test/quota_guard_test.dart test/convert_flow_test.dart`:
  tidak ada perubahan pada pemeriksaan akhir.
- `flutter build apk --debug --no-pub --target-platform android-arm64`:
  berhasil menghasilkan APK validasi 149.353.858 byte. Suffix application ID
  `.validation` hanya sementara dan sudah dipulihkan di
  `android/app/build.gradle.kts`.
- `adb install`, pembacaan layar Konfirmasi pada perangkat, `adb uninstall`,
  dan pemeriksaan paket memastikan uji memakai aplikasi terisolasi.
- Pemeriksaan akhir `git diff --check` dan audit encoding dilakukan sebelum
  commit.

## 34. AUDIT AKSESIBILITAS AWAL FASE 6 - 29 OKTOBER 2026

### Diverifikasi pada sesi ini

- Issue #66 dibuat untuk audit aksesibilitas dan startup Fase 6. Worktree
  `test/phase6-accessibility-audit` dibuat dari `origin/main` setelah PR #65.
- APK debug dengan application ID terisolasi
  `com.domark.domark.validation` berhasil dibuka pada Samsung SM-A075F,
  Android 16, API 36. Aplikasi mencapai layar onboarding lalu Home; kegagalan
  pemuatan `libdartjni.so` yang pernah dilaporkan tidak terulang pada APK debug
  ini. Ini bukan bukti bahwa APK release juga bebas dari masalah tersebut.
- Pengamatan visual sebelumnya pada sesi ini mencakup Home, Riwayat, dan
  Editor. Screenshot Settings yang diperiksa menunjukkan profil, pilihan tema,
  tombol pengulangan onboarding, kartu izin notifikasi, bagian informasi, dan
  navigasi bawah. Konten lebih lanjut berada pada daftar gulir vertikal.
- Aplikasi validasi menggunakan profil sintetis `Sampel`. Paket aplikasi
  utama `com.domark.domark` tidak dipasang ulang dan data utamanya tidak
  direset atau dibuka untuk pengujian ini.
- `test/accessibility_tap_target_test.dart` dan
  `test/design_contrast_test.dart` sebelumnya lulus, total 44 tes. Cakupannya
  termasuk guideline tap target di tab, drawer, onboarding, tour, layar
  Premium, hasil, editor, dan gabung, serta pasangan kontras token dan tombol
  yang dirender.

### Validasi yang belum selesai

- TalkBack tidak dijalankan. Saat diperiksa sebelumnya, layanan aksesibilitas
  tidak aktif; sesi ini tidak mengubah pengaturan sistem perangkat.
- Skala teks sistem lebih besar dari nilai awal belum diperiksa pada perangkat.
- Percobaan mengulang tes Flutter pada worktree ini tidak mengeluarkan output
  dan menggantung. Satu sesi perintah yang diketahui dihentikan; hasil baru
  untuk pengulangan suite ini tidak tersedia. Hasil 44 tes di atas berasal dari
  eksekusi suite sebelumnya dalam sesi kerja yang sama.
- ADB kemudian gagal sebelum mengembalikan daftar perangkat karena tidak dapat
  membuat direktori `.android` pada lingkungan shell. Karena itu paket debug
  validasi dan screenshot sementara di perangkat belum dapat dibersihkan atau
  diverifikasi terhapus pada penutupan audit.
- Belum ada perubahan kode aplikasi. Tidak ada klaim bahwa aplikasi sudah
  sepenuhnya memenuhi aksesibilitas atau siap dirilis. Analisis statis penuh,
  regresi lintas alur, migrasi kunci database, dan verifikasi artefak produksi
  tetap menjadi pekerjaan Fase 6 terpisah.

### Validasi repo

- `git diff --check` dijalankan sebelum pencatatan akhir.
- Tidak ada dependency yang ditambahkan atau diperbarui.

## 35. ANALISIS STATIS PENUH FASE 6 - 29 OKTOBER 2026

### Diverifikasi pada sesi ini

- Issue #68 dibuat untuk analisis statis penuh Fase 6. Worktree
  `test/phase6-static-analysis` dibuat dari `origin/main` setelah merge PR #67,
  commit `a4de3c66d47c876873adece6f66c76a6c7b6e6b4`.
- `flutter pub get --offline` berhasil. Pemeriksaan sesudahnya menunjukkan
  `pubspec.yaml` dan `pubspec.lock` tidak berubah.
- Analisis pertama tanpa package config lokal menghasilkan tiga error URI
  `flutter_markdown_plus` yang belum ter-resolve serta enam warning. Setelah
  dependency tersedia, pengulangan analisis mengisolasi enam warning nyata:
  satu import tak terpakai, empat variabel `px` tak terpakai, dan satu null
  assertion redundant.
- Import yang tak terpakai di tes aksesibilitas dihapus. Empat destructuring
  yang tidak memakai nilai ukuran menggunakan wildcard, tanpa mengubah loop
  yang memakai ukuran. Null assertion pada `RegExpMatch` dihapus karena cabang
  `fail` sudah mengakhiri eksekusi bila hasil null.
- `flutter analyze --no-pub` penuh kemudian melaporkan `No issues found`.
- Tes `accessibility_tap_target_test.dart`, `branding_icon_test.dart`, dan
  `branding_identity_test.dart` lulus, total 20 tes.

### Validasi

- `flutter pub get --offline`: berhasil; tidak ada perubahan tracked pada
  manifest atau lockfile.
- `flutter analyze --no-pub`: 6 warning sebelum perbaikan; 0 isu sesudahnya.
- `flutter test --no-pub test/accessibility_tap_target_test.dart
  test/branding_icon_test.dart test/branding_identity_test.dart`: 20 tes lulus.
- `git diff --check`: bersih.
- Tidak ada perubahan dependency, produksi, database, checkpoint runtime,
  quota, data pengguna, atau versi aplikasi.

### Batas

- Hanya tiga suite tes yang terkait perubahan dijalankan; suite penuh proyek
  dan regresi end-to-end belum dijalankan.
- Validasi ini tidak mencakup perangkat dan tidak menutup task Fase 6 lain:
  TalkBack/pembesaran teks, regresi alur, migrasi kunci SQLCipher, serta
  verifikasi artefak produksi tetap terbuka.

## 36. REGRESI END-TO-END FASE 6 - 29 OKTOBER 2026

### Diverifikasi pada sesi ini

- Issue #70 dibuat untuk regresi end-to-end Fase 6. Worktree
  `test/phase6-e2e-regression` dibuat dari `origin/main` pada commit
  `da2c94821739906df5edbf23f07f214e7a579266`, setelah PR #69.
- Tes awal menemukan asumsi lama tentang format Riwayat, label premium, dan
  warna tema. Tes diperbarui agar cocok dengan UI DoMark sekarang: format
  `Gabungan`, badge `Pro`, aksi pemilihan Gabung File, dan token biru.
- Akses Premium diperiksa pada kode dan perangkat. Provider sementara aktif;
  Preview berhasil dirender dan Editor terbuka dari Preview. Catatan paywall
  pada hasil konversi dan detail Riwayat sebelumnya tampil tanpa memeriksa
  akses. Keduanya sekarang hanya muncul ketika akses Premium tidak aktif.
- Pada Samsung SM-A075F dengan Android 16/API 36, APK debug ber-ID terisolasi
  `com.domark.domark.validation.e2e` dijalankan dengan profil sintetis
  `Sampel`. Tidak ada dokumen pribadi yang dipilih.
- Fixture `sample.docx`, `sample.pptx`, `sample.xlsx`, dan `sample.pdf`
  berhasil dikonversi. Hasil masing-masing melaporkan 367, 168, 211, dan 112
  karakter. Hasil PPTX berupa `sample.zip` dengan satu gambar.
- Dua hasil sintetis dipilih dari Riwayat, digabung dengan TOC aktif, dan
  menghasilkan entry `Gabungan dokumen` sepanjang 486 karakter. Detail
  Riwayat menampilkan tombol Preview dan Edit. Preview merender judul, daftar
  isi, teks, dan tabel; Editor membuka Markdown gabungan. Tidak ada perubahan
  konten Editor yang disimpan.
- Hierarki UI perangkat menampilkan label aksesibel untuk kontrol yang diuji.
  Ini bukan pengganti pemeriksaan TalkBack atau skala teks sistem.
- Package E2E dan folder fixture khusus sesi ini sudah dihapus. Pemeriksaan
  `adb shell pm path` menunjukkan paket utama `com.domark.domark` dan paket
  validasi lama tetap terpasang; folder `DoMark-E2E-20261029` sudah tidak ada.

### Validasi

- Tes terarah untuk halaman konversi, Riwayat, akses Home, filter, premium,
  dan token tema: 83 tes lulus.
- `flutter test --no-pub --reporter compact`: seluruh 488 tes lulus.
- `flutter analyze --no-pub`: `No issues found`.
- APK debug ARM64 dibangun ulang dengan suffix sementara, dan `aapt dump
  badging` mengonfirmasi package ID `com.domark.domark.validation.e2e`.
  `android/app/build.gradle.kts` dipulihkan; tidak ada diff tersisa pada file
  tersebut.
- `graphify update .`: graph AST diperbarui menjadi 3.898 node, 5.612 edge,
  dan 261 komunitas. Satu manifest sementara menghasilkan nol node; graphify
  melaporkannya akan dicoba ulang pada pembaruan berikutnya.
- `git diff --check`: bersih setelah perubahan kode dan tes.

### Batas dan pekerjaan yang masih terbuka

- Seluruh error state belum dipicu secara manual pada perangkat. Beberapa
  kontrak error diuji oleh suite otomatis, tetapi cakupan itu bukan matriks
  penuh untuk kondisi perangkat seperti ruang penyimpanan penuh, aplikasi
  penerima Share tidak tersedia, atau proses dihentikan paksa.
- TalkBack dan skala teks sistem belum diuji.
- Migrasi kunci SQLCipher ke Android Keystore dan build/verifikasi artefak
  produksi belum dikerjakan.
- Tidak ada perubahan database, checkpoint, kuota, dependency, versi aplikasi,
  atau entitlement pembelian.

## 37. STATUS PASCA-RELEASE v1.0.4 DAN BACKLOG FASE 6 - 29 OKTOBER 2026

### Diverifikasi pada sesi ini

- PR #73 berstatus merged. Merge commit `3e69cd88b6cdd28d828ead311e58e5bd63f2ae4e`
  ada di `origin/main` setelah fetch.
- GitHub Release `v1.0.4` terbit pada 29 Oktober 2026 tanpa APK. Annotated tag
  `v1.0.4` menunjuk ke merge commit PR #73. Tidak ada perubahan versi aplikasi.
- Enam PR (#63, #65, #67, #69, #71, dan #73) terverifikasi merged setelah
  release `v1.0.3`; semuanya tercatat pada catatan release `v1.0.4`.
- Daftar GitHub checks tidak melaporkan checks untuk enam PR tersebut.
- Status kode Premium masih sementara terbuka: `premiumAccessProvider`
  mengembalikan `true`. Integrasi Billing tetap ditunda.
- Jalur migrasi kunci SQLCipher ke Android Keystore masih TODO dan belum
  dikerjakan. Uji TalkBack, pembesaran teks sistem, matriks error state manual,
  serta verifikasi artefak produksi juga masih terbuka menurut bukti sesi
  perangkat dan catatan PR #67/#71.

### Validasi dan batas sesi ini

- Metadata release, target tag, status merged PR, dan ringkasan validasi PR
  diperiksa melalui GitHub dan Git pada 29 Oktober 2026.
- Tidak ada tes aplikasi atau validasi perangkat yang dijalankan pada sesi
  dokumentasi ini.
- Temuan aksesibilitas dan batas pengujian perangkat tetap mengacu pada bukti
  sesi sebelumnya di bagian 34 dan 36; tidak diklaim sebagai pengujian ulang.

## 38. AUDIT TALKBACK DAN SKALA TEKS - 29 OKTOBER 2026

### Diverifikasi pada sesi ini

- Issue #76 dan worktree `test/phase6-accessibility-manual` dibuat dari
  `origin/main` pada commit `3e69cd8`. APK validasi memakai ID paket
  terisolasi `com.domark.domark.validation.accessibility`; aplikasi utama
  tidak ditimpa.
- Pengguna mengonfirmasi pengumuman TalkBack terdengar. Service TalkBack
  berjalan dan touch exploration aktif selama pemeriksaan.
- Pengaturan skala font Android diubah sementara dari 1,0 menjadi 1,3. Home,
  Riwayat, Settings, konfirmasi dan hasil konversi, Preview, Editor, serta
  layar pemilihan Gabung File dari Riwayat dapat dibuka. Konten
  panjang Preview dan Editor berada di area yang dapat digulir.
- Pemeriksaan pohon UI menemukan label ganda pada tab navigasi dan badge
  Premium. Semantik tab kini mengekspos satu label beserta aksi tap; badge
  Premium mengekspos satu label. Pohon UI perangkat sesudah perubahan
  menampilkan `Home`, `Riwayat`, `Editor`, `Settings`, dan `Fitur Pro` masing-
  masing tanpa label ganda.
- Fixture DOCX sintetis berhasil dikonversi di perangkat. Layar hasil
  mengekspos status keberhasilan, metadata ringkas, dan aksi simpan/bagikan.
  Preview mengekspos tombol Preview, Markdown, salin, bagikan, dan Edit
  Markdown. Editor mengekspos bidang Markdown serta tombol Bold, Italic,
  Heading, Tabel, dan Tautan. Layar Gabung File mengekspos instruksi pemilihan,
  jumlah item terpilih, tombol batal, dan tombol Lanjutkan. Hanya satu fixture
  tersedia sehingga penggabungan dua item tidak diulang.
- Skala font dikembalikan ke 1,0, TalkBack dan accessibility service
  dikembalikan ke keadaan awal nonaktif, dan fixture disingkirkan dari
  perangkat. Aplikasi utama tidak disentuh.

### Validasi

- `flutter test --no-pub test/accessibility_tap_target_test.dart
  test/premium_ui_test.dart`: 16 tes lulus setelah perbaikan semantik.
- APK debug terisolasi berhasil dibangun dan dipasang pada perangkat;
  konversi DOCX, Preview, dan Editor diperiksa pada skala font 1,3.
- `git diff --check`: bersih setelah seluruh perubahan disiapkan.

### Batas

- Pengumuman TalkBack didengar dan dikonfirmasi pengguna, tetapi pelafalan
  setiap kontrol tidak direkam satu per satu. Audit visual pada skala besar
  mencakup layar yang dicantumkan di atas, bukan setiap dialog atau semua
  ukuran layar Android. Layar Gabung File diperiksa pada pohon UI; alur merge
  dua item tidak diulang.
- Uji perangkat ini hanya memakai fixture DOCX sintetis dan package debug
  terisolasi.

## 39. UJI ERROR KONVERSI PADA PERANGKAT - 29 OKTOBER 2026

### Diverifikasi pada sesi ini

- Issue #78 dan worktree `test/phase6-error-state` dibuat dari
  `origin/main` pada commit `3e69cd88b6cdd28d828ead311e58e5bd63f2ae4e`.
- Package validasi terisolasi yang sudah terpasang digunakan. Package utama
  `com.domark.domark` tidak diubah.
- File sintetis berukuran 64 byte bernama
  `DoMark-Error-Malformed.docx` dipilih dari folder Download khusus uji.
  File bukan arsip ZIP/DOCX yang valid. Pemilih file menampilkan dokumen
  pribadi di daftar Recent, tetapi tidak ada yang dibuka atau dipilih.
- Konversi menampilkan halaman `Konversi gagal` dengan pesan
  `File tidak dapat dibaca - mungkin rusak atau bukan format yang valid.`
  Tombol `Convert lagi` tersedia. Logcat pada jendela pemeriksaan tidak
  menunjukkan `FATAL EXCEPTION` atau crash aplikasi.
- File sintetis dihapus dari perangkat dan direktori temporary komputer
  setelah pengujian.

### Matriks bukti

| Kondisi | Bukti | Hasil |
| --- | --- | --- |
| DOCX rusak/tidak valid | Uji UI pada Samsung SM-A075F, Android 16/API 36, package validasi terisolasi | Pesan spesifik tampil, tombol ulang tersedia, tidak crash |
| Kontrak kode error Python/Dart, Preview, dan share | `flutter test --no-pub test/features/convert/error_contract_test.dart test/preview_page_test.dart test/share_contract_test.dart` | 25 tes lulus |
| Preview gagal memuat output | `test/preview_page_test.dart` dalam perintah di atas | Termasuk dalam 25 tes lulus |
| Tidak ada penerima share | `test/share_contract_test.dart` dalam perintah di atas | Termasuk dalam 25 tes lulus |
| Penyimpanan penuh atau database rusak | Tidak disimulasikan | Berisiko merusak data/perangkat; bukti runtime belum tersedia |

### Validasi otomatis tambahan

- `flutter test --no-pub test/features/convert/conversion_controller_test.dart
  test/convert_flow_test.dart test/history_merge_page_test.dart`: 45 tes lulus.
- Tes terkait alur kuota, status Convert, kontrol Merge, dan percakapan error
  dijalankan pada fake/mocked platform yang disediakan suite, bukan perangkat.

### Batas

Matriks belum mencakup setiap error state pada perangkat. Kondisi penyimpanan
penuh, database rusak, dan penghentian proses paksa tidak dipicu pada perangkat.
Pengujian berikutnya dibatasi pada cabang aman dan bukti tes otomatis.

## 40. VALIDASI ARTEFAK ANDROID DEVELOPMENT DAN PRODUCTION - 29 OKTOBER 2026

### TERVERIFIKASI DI SESI INI

Konfigurasi ABI diverifikasi terhadap `docs/ARCHITECTURE.md` bagian 7:
flavor development memuat `armeabi-v7a`, `arm64-v8a`, dan `x86_64`, sedangkan
flavor production hanya memuat `arm64-v8a` dan `x86_64`.

Perintah build yang berhasil:

```text
flutter clean
flutter build apk --release --flavor production --target-platform android-arm64,android-x64
flutter build apk --release --flavor development --target-platform android-arm,android-arm64,android-x64
```

Hasil pemeriksaan artifact pada sesi ini:

| Artifact lokal | Ukuran | SHA-256 | ABI di dalam APK |
| --- | ---: | --- | --- |
| `app-production-release.apk` | 96.100.806 byte | `6425D9D5769128043F2209B25F2F444C3D8615679B852AA50AADF9382F65B796` | `arm64-v8a`, `x86_64` |
| `app-development-release.apk` | 128.056.644 byte | `7F4C288455E8355FB9043E9E6A38C13E923C29856125BA438D68F4C7531D5568` | `armeabi-v7a`, `arm64-v8a`, `x86_64` |

`aapt dump badging` melaporkan package `com.domark.domark`, `versionCode`
`1`, dan `versionName` `1.0.0`. `apksigner verify --verbose --print-certs`
memverifikasi tanda tangan APK production dengan skema v2. Sertifikatnya
adalah sertifikat debug Android (`C=US, O=Android, CN=Android Debug`), bukan
sertifikat rilis milik pemilik proyek. Artifact hanya menjadi bukti build
lokal; APK tidak dicommit, tidak diunggah, dan tidak dipasang di atas aplikasi
utama. Pengujian install/update produksi dan verifikasi launcher di perangkat
belum dilakukan karena signing key rilis belum tersedia dan ID package sama
dengan aplikasi utama.

`graphify update .` selesai: graph berisi 3.905 node, 5.619 edge, dan 271
community. Satu file manifest temporer terbaca kosong dan tidak masuk graph.

### BATAS VALIDASI

- Build release berhasil, tetapi sertifikat debug tidak dapat dipakai untuk
  distribusi atau update aplikasi produksi.
- Ukuran adalah ukuran APK lokal per flavor, bukan ukuran unduhan Play Store
  atau ukuran instalasi perangkat.
- Nomor versi belum dinaikkan dan tidak boleh dianggap siap rilis.

## 39. MIGRASI KUNCI DATABASE KE ANDROID KEYSTORE - 30 OKTOBER 2026

### Perubahan pada worktree Issue #82

- Implementasi sedang menambahkan envelope AES-GCM untuk kunci SQLCipher,
  migrasi dari `.domark_db_key`, pemeriksaan baca database sebelum penghapusan
  file lama, serta kegagalan tertutup bila database ada tanpa kunci yang dapat
  dipulihkan.
- Aturan backup Android mengecualikan database, file pendamping SQLite, dan
  kunci/envelope untuk cloud backup serta device transfer.
- Tes unit sintetis ditambahkan untuk migrasi, fail-closed, dan pemulihan kunci
  dari envelope.
- Dokumen spesifikasi, arsitektur, status proyek, dan changelog diperbarui.

### Belum diverifikasi pada saat catatan ini ditulis

- Tes Flutter, analisis, build Android, pemeriksaan XML manifest, dan validasi
  perangkat belum dijalankan. Keamanan operasi kriptografi native dan
  kecocokan aturan backup belum boleh dinyatakan lulus.
- Database pengguna, checkpoint, dan kuota pada instalasi utama tidak dibuka
  atau diubah selama pekerjaan ini.

## 41. VALIDASI MIGRASI KUNCI SQLCIPHER DAN BUILD RELEASE - 30 OKTOBER 2026

### Konteks dan isolasi

- Issue #84 (`test: validasi migrasi SQLCipher Android Keystore`) terbuka.
  Worktree `.worktrees/phase6-keystore-validation` dan branch
  `test/phase6-keystore-validation` dibuat dari `origin/main` setelah PR #83,
  commit dasar `470b3d9`.
- Perangkat yang dipakai adalah Samsung SM-A075F, Android API 36. Integrasi
  memakai package `com.domark.domark.validation.keystore`; package utama
  `com.domark.domark` tidak dipasang ulang atau diubah.
- Fixture database berisi profil sintetis `Fixture User`. Tidak ada database,
  kuota, atau dokumen pribadi pengguna yang digunakan.

### Perubahan pada worktree

- Provider database menonaktifkan retry otomatis Riverpod. Sebelum perubahan,
  Riverpod mempertahankan provider pada `AsyncLoading` dengan status retry,
  sehingga UI memperlihatkan spinner tanpa batas saat envelope dan kunci lama
  tidak ada. Tombol `Coba lagi` tetap menginvalidasi database dan gate agar
  retry dilakukan atas tindakan pengguna.
- Provider onboarding gate juga menonaktifkan retry otomatis. Kegagalan
  membaca profil setelah database berhasil dibuka ditampilkan sebagai error,
  bukan spinner tanpa batas; regression test mencakup kedua jalur kegagalan.
- Gate startup mengamati state `databaseProvider` secara langsung dan
  menampilkan error pemulihan database.
- Tes widget memastikan error bootstrap dan tombol `Coba lagi` terlihat.
- Integration test memanggil `openEncryptedDatabase()` pada perangkat dan
  menguji key envelope baru, migrasi kunci plaintext tanpa mengganti kunci,
  retry ketika envelope dan kunci lama tersedia, pemulihan envelope rusak,
  serta kondisi kunci hilang yang menjaga byte database. Tes juga memompa app
  normal pada state kehilangan kunci untuk memastikan pesan error tampil tanpa
  spinner.
- Flavor Android `validation` memakai application ID terisolasi dan ABI
  ARM64. `integration_test` ditambahkan sebagai dependency tes. Build release
  membutuhkan kelas plugin tes hanya pada compile classpath; dependency
  `productionCompileOnly` memastikan plugin tes dan Guava tidak masuk ke APK.
- Tes unit `encryption_key_test.dart` menggunakan string hex literal yang
  valid, bukan operator perkalian string yang bukan sintaks Dart.

### Validasi pada sesi ini

| Pemeriksaan | Perintah/hasil |
| --- | --- |
| Tes penuh | `flutter test`: 496 tes lulus |
| Analisis | `flutter analyze`: `No issues found` (42,4 detik) |
| Migrasi dan UI pada perangkat | `flutter drive --no-pub --driver=test_driver/integration_test.dart --target=integration_test/database_key_migration_test.dart --flavor validation -d R9RYC0839YH`: semua tes lulus |
| APK release | `flutter build apk --release --flavor production --target-platform android-arm64,android-x64 --no-pub`: berhasil |
| Identitas APK | Package `com.domark.domark`, versionName `1.0.0`, versionCode `1` |
| Ukuran APK | 96.036.370 byte |
| ABI APK | `arm64-v8a` dan `x86_64`, termasuk Flutter engine dan Chaquopy |
| SHA-256 APK | `87C24623991EBEB9846FC00D497BA5934896642B6B14B22ED98A9790A7AAB3D8` |
| Sertifikat | `Android Debug`, SHA-256 `4bde23823c543285254dc7b7cb9ff9e205dc3fa77568b66e35afbb5beba8fbb2` |
| Plugin tes pada APK | `apkanalyzer dex packages --defined-only` tidak menemukan `integration_test` atau `com.google.common` |
| Graph kode | `graphify update .`: 3.987 node, 5.728 edge, 275 komunitas; satu manifest temporer menghasilkan nol node dan ditandai akan dicoba ulang |
| Diff | `git diff --check`: bersih |

Build release awal gagal karena generated plugin registrant menyebut kelas
`integration_test` yang tidak ada pada classpath release. Penambahan
`productionCompileOnly` untuk proyek plugin tes dan Guava memperbaiki build
tanpa mengemas plugin tes ke APK. APK hasilnya tetap bertanda tangan debug,
sehingga hanya menjadi bukti build lokal, bukan artefak distribusi.

### Status dan batas

- GitHub mengonfirmasi PR #75, #77, #79, #81, dan #83 merged sejak release
  `v1.0.4`; ambang cadence lima PR tercapai. Issue #84 masih open dan PR #85
  tersedia sebagai draft. Tidak ada release yang diterbitkan pada sesi ini.
- Migrasi diuji dengan database dan profil sintetis, bukan salinan data
  pengguna nyata. Tidak dilakukan install/update APK production di atas app
  utama. Signing key rilis belum tersedia.
- Audit seluruh dialog/error state dan audit aksesibilitas untuk semua layar
  serta ukuran perangkat masih menjadi pekerjaan Fase 6. Google Play Billing
  tetap ditunda.

## 42. PR #85 MERGED DAN PERSIAPAN RELEASE v1.0.5 - 30 OKTOBER 2026

### Terverifikasi pada sesi ini

- GitHub menyatakan PR #85 merged pada 30 Oktober 2026 dengan merge commit
  `9963fd84c4e7f5603320602fc54bdccd5a6401c0`. Fetch memperbarui
  `origin/main` dan pemeriksaan ancestry memastikan merge commit tersebut ada
  di `origin/main`. Issue #84 ditutup oleh PR.
- Sejak GitHub Release `v1.0.4`, PR merged yang tercatat adalah #75, #77, #79,
  #81, #83, dan #85. Ambang release lima PR terpenuhi.
- Bagian `Belum dirilis` pada `CHANGELOG.md` berisi ringkasan perubahan dan
  validasi enam PR tersebut.
  Issue #86 menyiapkan pemindahan ringkasan ke release `v1.0.5` serta
  penyelarasan README dan status proyek. Tag dan GitHub Release belum dibuat.
- Tidak ada perubahan kode aplikasi atau versi aplikasi pada persiapan
  changelog. APK migrasi tetap ditandatangani debug dan tidak disertakan.

### Pembersihan worktree

- Worktree PR #85 bersih dan PR telah diverifikasi merged sebelum
  `git worktree remove` dijalankan. Perintah gagal menghapus folder karena
  `Filename too long`; Git menghapus registrasi worktree. `git clean -fdx`
  kemudian menghapus isi sisa folder, tetapi Windows menolak menghapus direktori
  kosong `.worktrees/phase6-keystore-validation` dengan `Permission denied`.
  Direktori kosong itu tidak terdaftar sebagai worktree; penghapusan manual
  tidak dilakukan karena aturan repo melarang cara tersebut.
- Folder lokal `web/` dipertahankan. Branch root `main` lokal tertinggal dari
  `origin/main`; tidak ada reset atau penggabungan lokal yang dilakukan.

## 43. STATUS FASE 6 SETELAH TAG v1.0.5 - 31 OKTOBER 2026

### Terverifikasi di checkout pada sesi ini

- Worktree dokumentasi dibuat dari `origin/main` pada commit
  `8d0850980074e7143335a40782a6328367128fe7`, yang juga ditunjuk tag lokal
  annotated `v1.0.5`.
- `CHANGELOG.md` memuat bagian release `v1.0.5`; PR #87 tercatat sebagai merge
  terakhir pada riwayat lokal checkout.
- GitHub mengonfirmasi release `v1.0.5` terbit pada 30 Oktober 2026 pukul
  12:06:41 UTC tanpa asset APK. Tag mengarah ke commit yang sama dengan basis
  worktree ini.
- Daftar PR merged GitHub tidak menunjukkan PR yang merged setelah waktu
  publikasi tersebut; hitungan cadence release baru masih nol.
- Issue #88 dibuat untuk sinkronisasi README, status proyek, dan checkpoint.
  Perubahan ini dokumentasi saja; tidak mengubah kode aplikasi, data, atau
  versi aplikasi.
- PR #89 untuk Issue #88 terbuka sebagai draft dan dinyatakan mergeable.
  `gh pr checks 89` melaporkan tidak ada checks; ketiadaan checks bukan hasil
  lulus.

### Sisa Fase 6 yang masih terbuka

- Lengkapi audit TalkBack dan skala teks untuk dialog, alur, dan ukuran layar
  yang belum dicakup; catat temuan dan perbaikan yang terverifikasi.
- Perluas matriks error state perangkat di luar DOCX rusak dan pemulihan kunci,
  dengan fixture aman dan tanpa merusak data aplikasi utama.
- Selesaikan pemeriksaan lifecycle Keystore yang belum dicakup pada data
  sintetis dan perangkat, tanpa memakai atau memodifikasi data pribadi.
- Validasi instalasi dan pembaruan APK production memerlukan signing key milik
  pemilik proyek dan persetujuan eksplisit atas perubahan versi bila diperlukan.
  Build debug bukan bukti distribusi.
- Google Play Billing tetap ditunda sesuai keputusan pemilik proyek dan tidak
  termasuk penyelesaian Fase 6 saat ini.

## 44. AUDIT SKALA TEKS DIALOG DAN SHEET - 31 OKTOBER 2026

### Terverifikasi pada sesi ini

- PR #89 telah diverifikasi merged; Issue #88 ditutup. `origin/main` diperbarui
  ke merge commit `01d87f34070dd5be50bf60c6a13ebc9fdeeebc7e` sebelum worktree
  baru dibuat.
- Issue #90 dan worktree `test/phase6-accessibility-dialog-audit` dibuat dari
  `origin/main`. Tidak ada perubahan pada database, data pengguna, kuota,
  Billing, atau branding.
- Cakupan UI yang ditelusuri di kode mencakup dialog konfirmasi hapus riwayat,
  sheet detail subscription, dan sheet Premium.
- Tes pada viewport ringkas dengan skala teks 1,3 mereproduksi overflow 183 px
  pada sheet detail subscription. Sheet diperbaiki agar memakai scroll
  terkontrol. Dialog hapus dan sheet Premium tidak menunjukkan overflow.
- Tes modal memeriksa semantik dan panduan target sentuh Android; tombol
  `Batal`, `Hapus`, `Tutup`, serta `Nanti saja` tetap tersedia.
- APK `validation` dengan application ID terisolasi
  `com.domark.domark.validation.keystore` dibangun dan dipasang pada Samsung
  SM-A075F, Android 16/API 36. Pada font scale 1,3, hierarki UI menunjukkan
  tombol sheet Premium dan `Tutup` pada sheet subscription di dalam layar.
  Font scale dikembalikan ke 1,0, app validation dihapus, dan dump UI sementara
  di perangkat dibersihkan.
- Tes penuh: 499 tes lulus. `flutter analyze --no-pub`: `No issues found`.
  Build `validation` ARM64 berhasil. `git diff --check` bersih.

### Batas dan tindak lanjut

- Suara TalkBack untuk setiap aksi modal tidak direkam atau dikonfirmasi satu
  per satu. Audit ini memeriksa label/semantik melalui tes dan hierarki UI,
  bukan kualitas pelafalan.
- Pengujian perangkat dilakukan pada satu ukuran fisik. Cakupan viewport
  320x568 dan 360x640 diuji melalui widget test; variasi ukuran perangkat lain
  masih terbuka.
- APK lokal hanya untuk validasi dan bertanda tangan debug. Tidak ada APK yang
  diterbitkan.

## 45. MATRIKS ERROR STATE FASE 6 DI PERANGKAT - 31 OKTOBER 2026

### Terverifikasi pada sesi ini

- PR #91 diverifikasi merged di GitHub sebelum Issue #92 dan worktree
  `test/phase6-error-device-matrix` dibuat dari `origin/main`.
- Tes integrasi memakai package validation terisolasi
  `com.domark.domark.validation.keystore` dan fixture sintetis di direktori
  internal app support. Jalur yang diuji adalah ConversionController,
  MethodChannel Kotlin, Chaquopy, lalu `api.convert_document`.
- Format `.txt` ditolak dengan pesan format tidak didukung. DOCX berisi byte
  non-arsip mendapat pesan file rusak. PDF kosong mendapat pesan dokumen
  kosong (`EMPTY_DOCUMENT`), bukan pesan file rusak. Masing-masing diulang
  sekali melalui controller untuk memeriksa bahwa error retry tetap terkelola.
- Percobaan pertama pada PDF kosong menunjukkan perbedaan ekspektasi tes:
  implementasi memberi pesan dokumen kosong. Ekspektasi diperbaiki menurut
  hasil runtime perangkat; tidak ada perubahan pada kode produksi.
- `flutter drive --no-pub --driver=test_driver/integration_test.dart
  --target=integration_test/phase6_error_state_test.dart --flavor validation
  -d R9RYC0839YH`: semua tes integrasi lulus pada Samsung SM-A075F,
  Android 16/API 36. APK validation ARM64 berhasil dibuat.
- `flutter test --no-pub`: 499 tes lulus. `flutter analyze --no-pub`:
  `No issues found`. `git diff --check` bersih.
- Recorder checkpoint dinonaktifkan pada test controller, sehingga tes tidak
  membuka database, menulis kuota/riwayat, atau menyentuh data package utama.
  `writeOutput: false` mencegah file hasil dibuat. Fixture dihapus dalam blok
  `finally` setelah tes.

### Batas verifikasi

- Kasus password-protected tidak diuji karena fixture deterministik belum
  dibuat. Kasus ukuran terlalu besar diuji terpisah pada gerbang import, bukan
  melalui parse dokumen penuh. Simulasi penyimpanan penuh dan database rusak
  tetap dihindari karena dampaknya pada data/perangkat.
- Tes mengulang controller untuk memverifikasi state error retry; aksi tombol
  pada layar hasil tidak diklik secara manual dalam sesi ini. Verifikasi UX
  tombol dan tampilan perangkat DOCX rusak sudah tercatat sebelumnya.
- Tes ini menggunakan package validasi dan tidak mewakili signing atau data
  aplikasi distribusi.

## 46. AUDIT ALUR AKSESIBILITAS DAN TEKS BESAR - 31 OKTOBER 2026

### Terverifikasi pada sesi ini

- Issue #94 dibuat untuk menuntaskan cakupan aksesibilitas Fase 6. Worktree
  `test/phase6-accessibility-completion` dibuat dari `origin/main` setelah PR
  #93 (`c29480c`).
- Tes widget baru `test/accessibility_flow_scaling_test.dart` menguji empat
  viewport/skala: 320x568 dan 360x640 pada skala teks 1,3 dan 1,5. Cakupan
  meliputi pemilihan role onboarding dan tombol Mulai, tombol Convert, tampilan
  error dan aksi Convert lagi, isi Preview, aksi Edit Markdown, serta toolbar
  Bold, Italic, Heading, Tabel, dan Tautan pada Editor. Semua 3 tes grup lulus.
- Verifikasi gabungan dijalankan dengan
  `flutter test --no-pub test/accessibility_flow_scaling_test.dart
  test/accessibility_tap_target_test.dart
  test/accessibility_modal_scaling_test.dart test/history_page_test.dart`;
  21 tes lulus, meliputi alur dan skala teks, target sentuh, dialog hapus,
  sheet modal, dan layar riwayat. Dari jumlah itu, tiga grup berasal dari tes
  baru dan 18 tes dari suite yang sudah ada.
- `flutter analyze --no-pub` awal menemukan tiga warning/info pada tes baru;
  import dan helper yang tidak dipakai dihapus serta cascade tunggal
  dirapikan. Setelah perbaikan, `flutter analyze --no-pub` menyatakan
  `No issues found`.
- Pemeriksaan ADB awal menunjukkan `accessibility_enabled=0`, layanan TalkBack
  tidak aktif, dan font scale sistem 1,0. Dengan izin pengguna, TalkBack
  sementara diaktifkan; `dumpsys accessibility` mengonfirmasi service
  `com.samsung.android.marvin.talkback.TalkBackService` terikat dengan
  `FEEDBACK_SPOKEN`. Setelah pemeriksaan, nilai awal dipulihkan: service tidak
  terdaftar dan `accessibility_enabled=0`.
- Build APK validasi ARM64 dicoba dengan
  `flutter build apk --no-pub --flavor validation --target-platform
  android-arm64`, tetapi gagal pada `compileValidationReleaseJavaWithJavac`:
  `GeneratedPluginRegistrant.java` mereferensikan
  `dev.flutter.plugins.integration_test.IntegrationTestPlugin` sementara class
  tidak tersedia pada classpath variant reguler. Tidak ada perubahan tracked
  pada dependency atau file registrant. Karena APK validasi tidak tersedia,
  fokus TalkBack dan pengumuman suara pada kontrol DoMark tidak bisa diuji
  langsung pada layar perangkat sesi ini.

### Batas verifikasi

- Pengumuman suara TalkBack untuk kontrol modal belum diverifikasi ulang pada
  sesi ini karena build APK validasi gagal sebelum instalasi aplikasi.
- Cakupan ini menguji semantik aksi dan layout melalui Flutter widget test;
  tidak mengukur kualitas pelafalan TalkBack atau seluruh bahasa/variasi
  perangkat Android.
- Root lokal memiliki perubahan branding dan folder `web/` yang tidak terkait;
  tidak diubah oleh pekerjaan ini.


## 47. PERLUASAN MATRIKS ERROR STATE FASE 6 - 31 OKTOBER 2026

### Terverifikasi pada sesi ini

- `origin/main` diverifikasi pada `22b783a` (merge PR #95). Issue #96 dan
  worktree `test/phase6-error-matrix-completion` dibuat dari basis tersebut.
- Matriks integrasi memanggil `ConversionController`, MethodChannel Kotlin,
  Chaquopy, dan `api.convert_document` melalui package validation
  `com.domark.domark.validation.keystore` pada Samsung SM-A075F (Android 16,
  API 36). Sembilan skenario masing-masing dicoba dua kali untuk memeriksa
  state kegagalan dan retry.
- Kasus mencakup format `.txt` tak didukung, `.xls` lama, file sumber hilang,
  DOCX/PPTX/XLSX/PDF rusak, PDF kosong, dan PDF terenkripsi. Pesan pengguna
  diperiksa untuk tiap kasus. Fixture seluruhnya sintetis; konversi memakai
  `writeOutput: false`. Recorder tes tidak membuka database. ID checkpoint
  Python dari tiap percobaan dihapus melalui kanal sebelum fixture sumber
  dibersihkan.
- Tes perangkat gagal dengan asumsi status PDF terenkripsi sebelum perbaikan:
  pypdf melempar `FileNotDecryptedError`, tetapi pipeline memetakannya sebagai
  kegagalan umum. `pipeline.py` kini memetakannya menjadi `ENCRYPTED_PDF` dan
  `PdfStreamError` menjadi `CORRUPT_DOCUMENT`. Dua tes Python memanggil
  `api.convert_document` dan memastikan kode, pesan, serta tidak adanya output.
- `flutter drive --no-pub --driver=test_driver/integration_test.dart
  --target=integration_test/phase6_error_state_test.dart --flavor validation
  -d R9RYC0839YH`: semua tes perangkat lulus. APK debug validation ARM64
  berhasil dibuat dan diinstal. Runner mencoba menghapus package default
  `com.domark.domark` dan menerima `DELETE_FAILED_INTERNAL_ERROR`; pemeriksaan
  package menunjukkan APK terpasang adalah package validation terisolasi,
  bukan package `com.domark.domark`. Penghapusan package validation belum
  terverifikasi.
- Tes Flutter terarah: 51 lulus. `flutter analyze --no-pub`: `No issues found`.
  Build APK validation release ARM64 berhasil dibuat sebelum tes perangkat.
  Tes Python `pytests/pipeline_error_mapping_test.py`: 2 lulus.
- Gradle validation diberi dependency runtime `integration_test` dan Guava;
  dependency ini terbatas pada flavor validation. Compile-only dependency
  production tetap dipertahankan agar plugin tes tidak dikemas ke produksi.
- Kegagalan konversi dalam flow test juga memeriksa bahwa kuota tetap nol dan
  riwayat tetap kosong. Premium, database pengguna, dan data aplikasi utama
  tidak diubah.

### Batas verifikasi

- Full Flutter suite dan seluruh suite Python belum dijalankan setelah
  perubahan. APK release produksi tidak dibangun pada task ini.
- Penghapusan aplikasi validation dari perangkat belum terverifikasi karena
  runner memakai package default yang berbeda. Pemanggilan adb uninstall
  manual ditolak oleh pemeriksaan otomatis karena perintah menyertakan
  penimpaan variabel umum `HOME`; tidak ada upaya alternatif untuk melewati
  penolakan tersebut. Pemeriksaan package tidak menemukan package utama pada
  user perangkat yang dapat diakses.
- Penyimpanan penuh, database rusak, dan dokumen berukuran sangat besar tidak
  disimulasikan demi menghindari risiko pada data/perangkat. `writeOutput: false`
  dan pembersihan checkpoint menghindari hasil konversi/checkpoint yang
  tertinggal dari setiap kasus tes.


## 48. LIFECYCLE ANDROID KEYSTORE - 31 OKTOBER 2026

### Terverifikasi pada sesi ini

- `origin/main` diverifikasi pada `8b315e5` (setelah PR #97). Issue #98 dan
  worktree `test/phase6-keystore-lifecycle` dibuat dari basis tersebut.
- APK tes memakai application ID terisolasi
  `com.domark.domark.validation.keystore.lifecycle`. Package validasi lama
  `com.domark.domark.validation.keystore` tidak diubah; package utama
  `com.domark.domark` tidak ditemukan pada user perangkat yang dapat diakses.
- Integration test membuat database dan profil sintetis, memeriksa envelope
  kunci v1 serta hasil unwrap 32 byte, lalu memverifikasi data profil bertahan
  setelah proses aplikasi dihentikan paksa dan dibuka ulang pada Samsung
  SM-A075F, Android 16/API 36.
- Skenario fail-closed merusak ciphertext envelope sintetis, memastikan
  pembukaan database menghasilkan `EncryptionKeyRecoveryException`, byte
  database tidak berubah dan tidak ada kunci plaintext legacy. Envelope
  dipulihkan setelah assertion dan database kembali dapat dibuka.
- Skenario data baru dijalankan setelah `adb shell pm clear` hanya pada package
  validasi lifecycle. Tes memastikan database, envelope, dan kunci legacy tidak
  ada sebelum bootstrap; database baru kosong dan envelope baru berhasil
  dibuat. Setelah selesai, `pm clear` kembali berhasil pada package yang sama.
- Tes kebijakan backup memeriksa manifest serta empat berkas database/jurnal
  dan tiga berkas kunci untuk aturan cloud backup dan device transfer pada
  format legacy dan Android 12+. Tidak ada perubahan aturan backup aplikasi.
- `flutter analyze --no-pub`: `No issues found`. Tes Flutter terarah
  `test/core/database/encryption_key_test.dart` dan
  `test/app_bootstrap_test.dart`: 6 lulus. Tes Python kebijakan backup:
  3 lulus. APK validation release ARM64 berhasil dibangun dan package serta
  referensi aturan backup diperiksa dari manifest APK.
- Tes perangkat menjalankan mode `seed`, `verify-reopen`,
  `verify-fail-closed`, dan `verify-fresh`; semuanya lulus. Pada percobaan
  fail-closed awal fixture database tidak tersedia saat test mulai. Tes dibuat
  mandiri dengan menyiapkan fixture sintetis bila kosong, lalu skenario
  dijalankan ulang dan lulus.
- `flutter pub get --offline` tidak mengubah berkas tracked. Akses Premium,
  database aplikasi utama, kuota, dan riwayat pengguna tidak disentuh.

### Batas verifikasi

- Lock/unlock layar, backup cloud nyata, transfer perangkat nyata, dan
  pemulihan backup tidak diuji. Tes kebijakan hanya memeriksa XML/manifest;
  hasilnya tidak membuktikan perilaku transport backup oleh vendor.
- APK validation release bukan artefak bertanda tangan rilis. Install/update
  dengan kunci signing produksi belum diuji. Full Flutter suite dan seluruh
  suite Python tidak dijalankan.
- Ambang release tercapai setelah lima PR merged sejak `v1.0.5`: #89, #91,
  #93, #95, dan #97. Release berikutnya belum diterbitkan; changelog dan
  validasi perlu diperiksa sebelum menyiapkannya.


## 49. PERSIAPAN CATATAN RELEASE v1.0.6 - 31 OKTOBER 2026

### Terverifikasi pada sesi ini

- Status root diperiksa sebelum perubahan. Perubahan lokal branding dan folder
  `web/` tetap dipertahankan. `origin/main` berada pada `8ee635c` setelah PR
  #99; Issue #100 dan worktree `docs/release-v1.0.6` dibuat dari basis itu.
- Release GitHub terbaru adalah `v1.0.5`, diterbitkan pada
  `2026-10-30T12:06:41Z`, tanpa asset APK. Tidak ada Issue atau PR terbuka saat
  Issue #100 dibuat.
- Enam PR merged sesudah release tersebut: #89 (dokumentasi status), #91
  (aksesibilitas sheet/dialog), #93 (matriks error perangkat), #95 (tes
  aksesibilitas alur dan skala teks), #97 (pemetaan error PDF dan matriks), dan
  #99 (lifecycle Keystore). Enam PR ini menjadi cakupan catatan v1.0.6.
- `gh pr checks` tidak melaporkan checks untuk #89, #91, #93, #95, #97, dan
  #99. Ketiadaan checks bukan hasil lulus.
- Validasi PR #91: 499 tes Flutter, analyzer bersih, build validation ARM64,
  dan pemeriksaan sheet pada SM-A075F Android 16/font scale 1,3; TalkBack per
  aksi modal belum diverifikasi.
- Validasi PR #93: 499 tes, analyzer, serta matriks error perangkat pada
  SM-A075F Android 16/API 36 dilaporkan lulus.
- Validasi PR #95: 21 tes terarah dan analyzer lulus; build validation gagal
  sebelum instalasi karena class `IntegrationTestPlugin` tidak tersedia pada
  variant aplikasi reguler. Suara TalkBack tidak terverifikasi.
- Validasi PR #97: 51 tes Flutter terarah, dua tes API Python, analyzer, dan
  build validation ARM64 lulus. Suite Flutter penuh tidak menghasilkan progres
  dan dihentikan.
- Validasi PR #99: enam tes Flutter terarah, tiga tes kebijakan backup,
  analyzer, build validation ARM64, dan empat mode lifecycle pada SM-A075F
  Android 16/API 36 lulus. Backup/restore nyata, lock/unlock, dan signing
  produksi belum diuji.
- Changelog mencatat keenam PR dan keterbatasan di atas. Tidak ada APK yang
  disiapkan dan versi aplikasi tidak dinaikkan.

### Status publikasi dan batas

- Annotated tag serta GitHub Release `v1.0.6` belum dibuat. Publikasi menunggu
  PR changelog ini di-merge, lalu verifikasi ulang `origin/main`, changelog,
  dan tag/release terakhir.
- Release direncanakan menerbitkan sumber dan catatan saja, tanpa APK, mengikuti
  `v1.0.5`. Google Play Billing tetap ditunda; akses Premium tetap terbuka
  sementara untuk pengujian.


## 50. PUBLIKASI RELEASE v1.0.6 - 31 OKTOBER 2026

### Terverifikasi pada sesi ini

- PR #101 terverifikasi merged pada 31 Oktober 2026 pukul 14:07:58 UTC dengan
  merge commit `2f54698d87219bbf4e2bc84657988abbc44e1f44`. `origin/main` di-fetch
  ke commit tersebut.
- Annotated tag `v1.0.6` dibuat dan didorong ke origin. Perintah
  `git cat-file -t v1.0.6` mengembalikan `tag`; objek tag menunjuk ke commit
  merge PR #101.
- GitHub Release `v1.0.6` terverifikasi terbit pada `2026-10-31T14:09:51Z`.
  Release tidak memiliki asset; tidak ada APK yang diunggah dan versi aplikasi
  tidak diubah.
- Catatan rilis mencakup enam PR sesudah `v1.0.5`: #89, #91, #93, #95, #97,
  dan #99. PR #101 dicatat sebagai persiapan dokumentasi release. Batas tes,
  analyzer, build, perangkat, dan checks yang tidak tersedia disebutkan di
  catatan.
- Issue #100 tertutup setelah PR #101 merged. Worktree
  `docs/release-v1.0.6` tidak lagi terdaftar setelah pembersihan.
- Perubahan lokal root pada aset branding dan folder `web/` tetap ada; tidak
  diubah oleh pembuatan tag maupun publikasi.

### Status setelah publikasi

- Cadence release dimulai kembali dari nol setelah `v1.0.6`.
- README dan `docs/PROJECT_STATUS.md` diselaraskan di Issue #102. Pengumuman
  TalkBack per aksi modal, backup/restore nyata, signing produksi, dan
  install/update tetap menjadi pekerjaan Fase 6 yang belum selesai.
- Google Play Billing tetap ditunda. Akses Premium tetap terbuka sementara
  untuk pengujian.


## 51. VALIDASI STATIS APK PRODUCTION - 31 OKTOBER 2026

### Terverifikasi pada sesi ini

- `origin/main` pada `2fb6600` setelah PR #103. Issue #104 dan worktree
  `test/phase6-production-apk-validation` dibuat dari basis tersebut.
- `flutter test --no-pub`: 502 tes lulus. `flutter analyze --no-pub`:
  `No issues found`. `python tools/tests/test_keystore_backup_policy.py`:
  tiga tes lulus.
- Perintah build:
  `flutter build apk --release --flavor production
  --target-platform android-arm64,android-x64 --no-pub` berhasil dalam 138,7
  detik. APK lokal berada di
  `build/app/outputs/flutter-apk/app-production-release.apk`, berukuran
  96.036.794 byte (91,6 MB), SHA-256
  `B54043DCB0093449AD50EF372401C84D663546E40C336BDBAD1D58AC7BD4BD88`.
- `apkanalyzer` dan `aapt dump badging` melaporkan package
  `com.domark.domark`, versionCode `1`, versionName `1.0.0`, minSdk `24`, dan
  targetSdk `36`. Native ABI yang ditemukan di ZIP APK adalah `arm64-v8a` dan
  `x86_64`. Library `libdartjni.so`, `libflutter.so`, `libpython3.11.so`, dan
  `libsqlcipher.so` tersedia pada kedua ABI.
- Manifest APK tidak meminta `INTERNET`; permission yang terdaftar adalah
  `POST_NOTIFICATIONS` dan permission receiver internal. Manifest merujuk ke
  `fullBackupContent` serta `dataExtractionRules`; tes kebijakan backup pada
  source/XML lulus, tetapi backup vendor nyata tidak diuji.
- `apkanalyzer manifest debuggable` menyatakan `false`. `zipalign -c -v 4`
  berhasil. `apksigner verify --verbose --print-certs` lulus dengan skema v2.
  Signer adalah `Android Debug`, SHA-256 sertifikat
  `4bde23823c543285254dc7b7cb9ff9e205dc3fa77568b66e35afbb5beba8fbb2`.
  Karena itu APK bukan artefak distribusi dan tidak membuktikan signing release.
- Pemindaian kelas terdefinisi dengan `apkanalyzer dex packages --defined-only`
  tidak menemukan definisi kelas `IntegrationTestPlugin` atau Guava. String
  referensi `IntegrationTestPlugin` tetap ada di DEX, konsisten dengan
  GeneratedPluginRegistrant yang perlu compile; tidak ada kelas plugin tes
  yang didefinisikan dalam output production.
- Path lokal standar `android/key.properties`, `android/app/upload-keystore.jks`,
  dan `android/app/release-key.jks` tidak ditemukan. Gradle production masih
  memakai debug signing. Tidak ada key baru dibuat atau secret yang dibaca.
- ADB elevated menemukan Samsung SM-A075F (serial `R9RYC0839YH`), Android API
  36, dengan user aktif `0`. Package `com.domark.domark` tidak terdaftar untuk
  user 0; dua package validation terpisah terdaftar. Pemeriksaan package
  melaporkan user 11 dan 150 tidak dapat diakses oleh shell. APK tidak dipasang
  karena keadaan package pada user tersebut tidak bisa dipastikan.
- Build hanya menghasilkan artefak ignored di worktree; tidak ada APK yang
  distage atau unggah. Akses Premium, database pengguna, kuota, dan entitlement
  tidak disentuh.

### Belum terverifikasi

- Signing menggunakan keystore release milik pemilik proyek, APK production
  yang dapat didistribusikan, dan update install di atas versi bertanda tangan
  sama belum diuji karena key tidak tersedia di lokasi standar.
- Smoke test startup pada perangkat belum dijalankan: perintah ADB tanpa izin
  elevated gagal membuat `\.android`; setelah akses ADB tersedia, status
  package production tidak dapat diperiksa untuk user 11 dan 150. Tidak ada
  install, uninstall, penghapusan data, atau overwrite dilakukan.
- APK tidak dilampirkan ke GitHub Release `v1.0.6`. Ukuran 96.036.794 byte
  adalah APK lokal universal arm64+x86_64, bukan ukuran unduhan Play Store.


## 52. REKONSILIASI STATUS FASE 6 - 31 OKTOBER 2026

### Terverifikasi pada sesi ini

- PR #105 terverifikasi merged pada 31 Oktober 2026 pukul 14:28:12 UTC dengan
  merge commit `3e90d68b6b69290afefa01f991f4bbae962b73e3`. `origin/main`
  diperbarui ke commit tersebut.
- Issue #104 berstatus closed. Daftar Issue dan PR terbuka kosong sebelum
  Issue dokumentasi ini dibuat.
- Issue #106 dibuat untuk menyelaraskan README, status proyek, dan checkpoint
  setelah PR #105. Worktree `docs/phase6-final-status` dibuat dari
  `origin/main` pada merge commit PR #105.
- PR #105 menambahkan bukti bahwa APK production dua ABI berhasil dibangun dan
  divalidasi statis. APK bertanda Android Debug; startup perangkat, signing
  produksi, backup/restore nyata, TalkBack per aksi modal, dan install/update
  belum terverifikasi. Karena itu status fase tidak dinyatakan selesai.
- `gh release view v1.0.6` melaporkan publikasi pada 31 Oktober 2026 pukul
  14:09:51 UTC tanpa asset APK. `gh pr list --state merged` menunjukkan PR #103
  dan #105 merged setelah release, sehingga cadence pada basis ini 2/5. Issue
  #106 belum menjadi PR merged dan tidak dihitung. Google Play Billing tetap
  ditunda dan dikecualikan dari kriteria penutupan Fase 6.
- Perubahan lokal root pada aset branding dan folder `web/` tetap dipertahankan
  dan tidak dimasukkan dalam worktree ini.

### Status sesudah rekonsiliasi

- README dan `docs/PROJECT_STATUS.md` menyatakan Fase 6 belum selesai dan
  mencantumkan acceptance yang masih terbuka beserta batas validasi APK.
- Penyimpanan penuh dan database rusak tetap dicatat sebagai skenario yang
  belum diuji karena risiko terhadap data; keduanya tidak ditandai lulus.
- Perubahan pada checkpoint ini mencatat rekonsiliasi dokumentasi saja. Tidak
  ada perubahan kode, data pengguna, konfigurasi signing, versi, atau release.


## 53. BRANDING LIGHT/DARK DAN IKON ANDROID - 1 NOVEMBER 2026

### Terverifikasi pada sesi ini

- Di worktree PR #116, aset pasangan `light-theme/` dan `dark-theme/`
  digunakan oleh Splash dan Onboarding melalui `AppLineArtLogo`. Tes widget
  memeriksa bahwa masing-masing brightness memilih aset yang sesuai.
- Resource launcher Android memiliki varian siang dan malam untuk ikon legacy,
  adaptive foreground, warna latar, serta layer monochrome API 33+. Ikon
  notifikasi kecil tetap berupa satu siluet putih alpha yang sama di semua
  mode, sesuai kontrak ikon status bar.
- Foreground adaptive dibuat dari batas alpha logo mark `>=128` dan sisi
  terpanjang 56 dp pada kanvas 108 dp. Ikon legacy memakai app-icon baru
  tanpa mengubah rasio aspek. Layer monochrome berasal dari alpha, bukan
  filter warna.
- Token primary diperbarui ke sampel logo light `#1C64F0` dan sampel terang
  dari artwork dark `#74ACFB`. Kontras dihitung dan diuji lewat
  `test/design_contrast_test.dart`.
- `python tools/tests/check_icon_xml.py`: 48 pemeriksaan lulus.
  `flutter test --no-pub test/branding_icon_test.dart
  test/design_contrast_test.dart`: 58 tes lulus. `flutter analyze --no-pub`:
  `No issues found`.
- Setelah `flutter clean` dan `flutter pub get --offline`, `pubspec.lock`
  tetap tanpa perubahan. Build bersih APK debug flavor `validation` untuk
  `android-arm64` berhasil di
  `build/app/outputs/flutter-apk/app-validation-debug.apk`.
- APK validation ARM64 berukuran 138.390.878 byte dengan SHA-256
  `25B7434B0E7779FB29A5E8D957A6F478ED8DD696920C5429F6FB561DAB6E0530`.
- Build final dipasang ulang ke package validation; `adb install -r`
  melaporkan `Success`, PID proses muncul, dan mode gelap perangkat tetap aktif.
- APK dipasang ulang dengan `adb install -r` pada package validation yang
  telah ada, tanpa menghapus data package. Aplikasi terbuka saat perangkat
  diuji pada mode terang dan gelap; perangkat dikembalikan ke mode gelap.
  Package produksi tidak disentuh.
- `graphify update .` memperbarui graph. Parser melewatkan satu manifest
  sementara yang tidak menghasilkan node; kode Dart tetap diekstrak dan graph
  berhasil dibangun.

### Belum terverifikasi

- Pemeriksaan perangkat memastikan aplikasi terbuka di kedua mode, tetapi
  launcher pihak ketiga, variasi bentuk ikon, notifikasi hasil konversi nyata,
  serta seluruh pilihan palette One UI belum diuji secara visual. Perlu
  validasi pengguna pada ikon launcher light/dark dan themed icon aktif/nonaktif.
- PR #116 tetap Draft sampai pemeriksaan visual perangkat tersebut ditinjau.
  Tidak ada perubahan database, kuota, izin jaringan, versi aplikasi, atau
  release.

## 54. AUDIT TALKBACK DIALOG DAN SHEET - 1 NOVEMBER 2026

### TERVERIFIKASI PADA SESI INI

- Issue #118 dan worktree `test/phase6-talkback-modal-audit` dibuat dari
  `origin/main` setelah PR #117. Perubahan root dan folder `web/` tidak disentuh.
- TalkBack diuji pada Samsung SM-A075F, Android 16/API 36, dengan package
  validation `com.domark.domark.validation.keystore.lifecycle`. Pengguna
  mendengarkan dan mengonfirmasi pengumuman secara langsung.
- Dialog hapus Riwayat: judul `Hapus dari riwayat?`, nama file pada pesan
  peringatan, dan konsekuensi penghapusan yang tidak dapat dibatalkan terdengar
  jelas. `Batal` dan `Hapus` diumumkan dengan label serta jenis aksi tombol
  yang sesuai. `Hapus` tidak diaktifkan di perangkat. Setelah `Batal`, dialog
  menutup dan TalkBack mengumumkan fokus kembali ke entri Riwayat.
- Premium Sheet: judul, ringkasan, fitur, harga, `Berlangganan`, serta
  `Nanti saja` terdengar jelas dan urut; nama dan jenis aksi kedua tombol
  sesuai. Sheet ditutup melalui `Nanti saja`.
- Subscription Detail: pengguna mengonfirmasi pengumuman dan aksi `Tutup`
  sesuai; sheet menutup dan fokus kembali dengan benar.
- TalkBack tetap pada elemen aktif setelah pengumuman selesai sampai pengguna
  memberi gestur navigasi. Ini dikonfirmasi pengguna sebagai perilaku yang
  sesuai.
- Onboarding diulang hanya dengan profil sintetis yang sama seperti sebelum
  uji (`Pengguna uji`, `Mahasiswa`, tanpa bidang). Setelah ditutup, Settings
  menampilkan kembali nilai yang sama. Berkas hasil konversi sintetis yang
  sudah ada tetap terlihat melalui `run-as ... ls files/converted`.
- Setelah uji, pembacaan ADB menunjukkan `accessibility_enabled=0`, layanan
  aksesibilitas `null`, dan skala font `1.0`, sama dengan kondisi awal sesi.
- Tes baru `test/accessibility_modal_semantics_test.dart`: 3 tes lulus.
  Tes Riwayat yang sudah ada untuk pembatalan dan konfirmasi penghapusan,
  masing-masing dijalankan sendiri dengan `--plain-name`, keduanya lulus.
  `flutter analyze --no-pub test/accessibility_modal_semantics_test.dart`
  melaporkan `No issues found`; `dart format` tidak mengubah file. Validasi
  memakai package/DB in-memory untuk aksi tes dan tidak menghapus data pada
  perangkat.

### BATAS

- Hasil aksi `Hapus` diverifikasi pada tes in-memory dengan mock; tombol
  destruktif itu sengaja tidak diaktifkan pada perangkat.
- Audit ini menutup verifikasi suara TalkBack untuk tiga modal yang disebutkan,
  bukan seluruh alur aplikasi, semua ukuran layar, atau semua bahasa dan mesin
  suara Android. Variasi ukuran layar/skala teks yang belum tercakup tetap
  terbuka pada TODO.
- Tidak ada perubahan pada logika aplikasi produksi, database, kuota,
  keystore, package produksi, atau Billing. TalkBack dan screenshot sementara
  dipulihkan/dihapus setelah pengujian.

### Matriks ukuran layar dan skala teks - 1 November 2026

- Issue #126 memperluas tes widget untuk viewport 320x568, 360x640, 412x915,
  dan 640x360, dengan skala teks hingga 2,0. Alur utama diuji pada 14
  kombinasi; tab shell diuji pada 7 kombinasi; dialog hapus dan modal pada
  viewport ringkas serta landscape.
- Uji awal menemukan `RenderFlex` overflow pada tab Riwayat saat viewport
  320x568 dan skala 2,0. Panel pencarian dan tindakan Gabung File sebelumnya
  mengambil tinggi tetap di atas daftar. Keduanya sekarang berada dalam
  `CustomScrollView`; daftar riwayat tetap lazy melalui `SliverList`.
- Validasi ulang: `flutter test
  test/accessibility_screen_matrix_test.dart
  test/accessibility_flow_scaling_test.dart
  test/accessibility_modal_scaling_test.dart test/history_page_test.dart
  --reporter expanded` lulus. `flutter analyze` dijalankan dan menemukan satu
  unused import pada test baru; import dihapus dan `flutter analyze` ulang
  menyatakan `No issues found`.
- `flutter build apk --debug --flavor validation` berhasil menghasilkan
  `build/app/outputs/flutter-apk/app-validation-debug.apk`.
- ADB mengonfirmasi perangkat Galaxy A07 (`R9RYC0839YH`) tersambung, skala
  teks awal 1,0, resolusi fisik 720x1600, dan density 300. Paket
  `com.domark.domark.validation.keystore.lifecycle` sudah terpasang; APK baru
  tidak dipasang karena status data paket itu belum diketahui. Karena itu,
  pengukuran perilaku UI pada perangkat dengan skala/ukuran lain belum dilakukan.
- Cakupan ini menggunakan viewport sintetis dalam Flutter widget tests. Tidak
  ada klaim pengukuran pada perangkat fisik untuk setiap kombinasi ukuran dan
  skala. Tes data Riwayat menggunakan database in-memory dan data sintetis;
  aksi hapus dibatalkan.

## 55. LIFECYCLE KEYSTORE LOCK/UNLOCK DAN BACKUP/RESTORE - 1 NOVEMBER 2026

### Terverifikasi pada sesi ini

- `origin/main` di-fetch pada `335e5fd`. Issue #131 dan branch
  `test/phase6-keystore-backup-restore` dibuat dari commit tersebut. Root
  `main` tidak diubah; worktree web milik agen lain tidak disentuh.
- Perangkat `R9RYC0839YH` terdeteksi sebagai Samsung SM-A075F, Android 16,
  API 36. Package produksi `com.domark.domark` tidak menjadi sasaran.
- Package baru `com.domark.domark.validation.keystore.backuprestore` dibuat
  melalui flavor `validationBackupRestore`; package lifecycle lama yang sudah
  terpasang tidak digunakan. Mode `seed` memastikan file database, envelope,
  dan kunci legacy belum ada sebelum fixture sintetis `Lifecycle Fixture`
  dibuat.
- Pengguna mengunci lalu membuka layar secara manual. Mode `verify-reopen`
  berhasil membuka database dan membaca kembali profil sintetis setelah
  siklus tersebut. Tes membuka envelope melalui `AndroidKeyStoreVault`.
- `python tools/tests/test_keystore_backup_policy.py` awalnya melaporkan tiga
  tes lulus untuk aturan database/kunci. Backup nyata pertama via LocalTransport
  ditolak dengan `Size quota exceeded`.
- Pengukuran metadata package validasi menunjukkan `app_flutter` berukuran
  69.991 KiB, `files/chaquopy` 11.207 KiB, dan total direktori data 81.263 KiB.
  Isi `app_flutter/flutter_assets` dan `files/chaquopy` adalah aset Flutter dan
  runtime Python yang dibundel di APK.
- Aturan backup lama, cloud backup, dan device transfer sekarang mengecualikan
  `root/app_flutter/flutter_assets` serta `file/chaquopy`, selain database
  SQLite, jurnal, envelope, dan kunci legacy yang sudah dikecualikan.
- Pada putaran pertama dengan pengecualian seluruh `root/app_flutter`, tes
  kebijakan backup kembali lulus, mode `verify-reopen` lulus, dan
  `bmgr backupnow --monitor` pada `com.android.localtransport/.LocalTransport`
  melaporkan hasil package `Success`. `bmgr list sets` menunjukkan restore set
  `1 : Local disk image`.
- Hash fixture sebelum uninstall sintetis:
  - `app_flutter/domark.sqlite`:
    `9afc800823747c3e963b81aa383a6cb6ab010b043b8078bb33d7455ca084bf74`
  - `files/.domark_db_key_v1.json`:
    `449cf654c3cb32593b83659c34c1b9f8f982ab9ce2b78642bea192d7cd85bf2c`
- Package uji di-uninstall lalu APK validasi dipasang ulang. Perintah
  `bmgr restore 1 com.domark.domark.validation.keystore.backuprestore
  --monitor` selesai dengan `restoreFinished: 0`. Mode `verify-fresh` lulus:
  database dan envelope lama tidak ada saat mulai, profil kosong, lalu
  database baru dibuat dan envelope baru berhasil di-unwrap menjadi 32 byte.
- Hash data baru setelah bootstrap:
  - `app_flutter/domark.sqlite`:
    `b720de082258c49fb785b9b80650b1439da515b0b75ce247ed06ef28bcf4bf0b`
  - `files/.domark_db_key_v1.json`:
    `372c448157095a202f0f897b6571e8eb014cad0a7d3639e841bb00fa898121ab`
- Review menemukan bahwa mengecualikan hanya `root/app_flutter/flutter_assets`
  masih membiarkan database di `root/app_flutter/domark.sqlite` ikut dipulihkan;
  mode `verify-fresh` gagal tepat pada pemeriksaan file database. Aturan
  backup lama, cloud backup, dan device transfer kemudian ditambah pengecualian
  root spesifik untuk database SQLite dan jurnalnya, tanpa mengecualikan seluruh
  direktori dokumen Flutter.
- Verifikasi final dengan aturan root spesifik: tes kebijakan backup lulus
  (3 tes), flavor `validationBackupRestore` ARM64 berhasil dibangun dan mode
  `seed` lulus, snapshot LocalTransport package validasi berstatus `Success`,
  restore selesai dengan `restoreFinished: 0`, lalu mode `verify-fresh` lulus
  setelah restore. Bootstrap menghasilkan database kosong dan envelope baru
  yang berhasil di-unwrap menjadi kunci 32 byte.
- Setelah verifikasi final, backup set LocalTransport untuk package uji
  dihapus, lalu hanya package validasi tersebut di-uninstall. Transport
  dipulihkan ke
  `com.google.android.gms/.backup.BackupTransportService`; parameter
  `backup_local_transport_parameters` kembali `null`, dan Backup Manager tetap
  enabled. `pm path com.domark.domark` tidak menemukan APK package produksi.
- Flavor validation ARM64 berhasil dibangun dan tes integrasinya lulus.
  Analyzer Dart terarah pada `encryption_key.dart` dan test lifecycle selesai
  dengan exit code 0. `flutter analyze --no-pub` penuh tidak selesai setelah
  beberapa menit tanpa keluaran, sehingga dihentikan.
- Percobaan `flutter drive` pertama melaporkan uninstall gagal untuk
  `com.domark.domark` dengan `DELETE_FAILED_INTERNAL_ERROR`; query `pm path`
  tidak menemukan APK package produksi. Perintah itu tidak berhasil menghapus
  package produksi. Percobaan berikutnya memakai `--keep-app-running`.
- `flutter pub get --offline` tidak mengubah `pubspec.lock`. Flutter mengubah
  apostrof pada `lib/l10n/generated/app_localizations.dart`; file generated itu
  dipulihkan persis ke blob `HEAD` setelah setiap build dan tidak masuk diff.

### Batas verifikasi

- Backup dan restore nyata diuji melalui Android Backup Manager dengan
  LocalTransport pada perangkat fisik. GMS cloud backup dan transfer D2D tidak
  dijalankan, dan tidak ada data yang dikirim ke cloud.
- Tes tidak membuka, membaca, menghapus, atau mengganti database package
  produksi atau package lifecycle lama.
- APK yang dipakai adalah debug flavor khusus pengujian, bukan APK bertanda
  tangan produksi. Signing produksi, smoke test production, install/update,
  serta keputusan distribusi artefak tetap terbuka.

## 56. PERSIAPAN KONFIGURASI SIGNING PRODUCTION - 1 NOVEMBER 2026

### Terverifikasi pada sesi ini

- Root `main` bersih tetapi tertinggal 105 commit dari `origin/main`. Ref
  `origin/main` diperbarui pada `d717ddb`, merge PR #133. Worktree task dibuat
  dari commit itu pada branch `chore/production-signing`; Issue #134 dibuat.
- Tidak ada Issue atau PR terbuka saat task dimulai. Worktree web yang terdaftar
  prunable tidak disentuh.
- Lokasi signing standar yang diperiksa, `android/key.properties`,
  `android/app/key.properties`, `android/app/release-key.jks`, dan
  `android/app/upload-keystore.jks`, tidak ditemukan. Pemilik proyek
  mengonfirmasi keystore belum tersedia.
- Tidak ada keystore dibuat, isi file rahasia dibaca, atau kredensial diminta
  melalui chat.
- Konfigurasi Gradle dan template lokal pada branch ini menerima file
  properties dari `DOMARK_SIGNING_PROPERTIES` atau `android/key.properties`.
  Template hanya berisi nilai placeholder. Build production release memiliki
  pemeriksaan konfigurasi; flavor development dan validation tetap memakai
  debug signing.
- `git check-ignore -v --no-index` mengonfirmasi `android/key.properties`,
  `*.jks`, dan `*.keystore` diabaikan Git. Template `key.properties.example`
  tidak diabaikan dan hanya berisi placeholder.
- Evaluasi awal Gradle berhenti karena metadata project `integration_test`
  belum ada pada worktree baru. `flutter pub get --offline` menyiapkan metadata;
  `pubspec.lock` tidak berubah. Flutter mengubah apostrof pada
  `lib/l10n/generated/app_localizations.dart`; file itu dipulihkan persis ke
  blob `HEAD` dan tidak masuk diff.
- `:app:tasks --all --offline` dan `:app:signingReport --offline --console=plain`
  lulus. Laporan menunjukkan `productionRelease` tanpa signing config saat
  keystore belum ada, sedangkan development dan validation tetap memakai
  debug config.
- `:app:verifyProductionSigning` gagal sesuai harapan dengan pesan bahwa file
  konfigurasi lokal belum ditemukan; pemeriksaan ini tidak menampilkan nilai
  kredensial. `:app:packageProductionRelease --dry-run --offline --console=plain`
  lulus dan memperlihatkan `verifyProductionSigning` sebagai dependency
  package task. Dry-run tidak menjalankan packaging dan tidak menghasilkan
  APK.
- Gradle membuat cache/report lokal yang diabaikan. Status Git diperiksa
  setelahnya; tidak ada file tracked tambahan dari Gradle.
- Status TODO tetap belum selesai. Build dengan sertifikat produksi menunggu
  keystore dan kredensial lokal pemilik proyek.
- `android/local.properties` yang diabaikan Git dibuat pada worktree ini hanya
  untuk menunjuk Flutter SDK dan Android SDK lokal. Tidak ada rahasia di file
  tersebut.

### Belum diverifikasi

- APK production bertanda tangan, fingerprint sertifikat, smoke test startup,
  serta install/update belum diuji.
- File secret lokal tidak dibuat di worktree. Untuk build bertanda tangan
  setelah keystore tersedia, pemilik perlu menyediakan file konfigurasi lokal
  dengan path keystore absolut di luar repository.

## 57. VALIDASI APK PRODUCTION DAN PERBAIKAN STARTUP - 1 NOVEMBER 2026

### Terverifikasi pada sesi ini

- Issue #136 dibuat untuk validasi APK production. Worktree
  `.worktrees/phase6-production-apk-validation` memakai branch
  `test/phase6-production-apk-device-qa`, dibuat dari `origin/main` pada
  `91976c48c46299d6370dc6dddd1747741ac3d4f5` setelah PR #135. Root `main`,
  `.env` lokal, dan worktree agent web tidak diubah.
- File signing lokal berada di luar repository dan hanya diberikan ke Gradle
  melalui `DOMARK_SIGNING_PROPERTIES`. Nilai rahasia tidak dibaca atau dicatat.
  Fingerprint SHA-256 sertifikat yang dilaporkan `apksigner` adalah
  `00bb759e5c46854f5e551d3fda13dd3a4858a59512b982c96fdc53888a29d30f`.
- Fresh install APK versionCode 1 sebelum perbaikan berhasil dipasang pada
  Samsung SM-A075F, Android 16/API 36. Startup mencatat
  `ClassNotFoundException` untuk
  `dev.flutter.plugins.integration_test.IntegrationTestPlugin`. Pemeriksaan
  source Gradle Flutter menunjukkan dependency dev-only tidak masuk runtime
  release, sementara registrant hasil generate tetap merujuk kelas itu.
- `android/app/build.gradle.kts` tidak lagi menambahkan proyek
  `integration_test` dan Guava ke compile-only production. Sebagai gantinya,
  source set `production` menyediakan implementasi `FlutterPlugin` kosong yang
  memenuhi referensi registrant tanpa mengemas pustaka Android test. Mapping
  R8 menghubungkan nama source ke `l9`; DEX registrant membuat kelas tersebut,
  dan DEX shim hanya mengimplementasikan dua callback kosong.
- APK production versionCode 2, versionName `1.0.0`, berhasil dibangun dengan
  signing pemilik untuk `arm64-v8a` dan `x86_64`. Hash SHA-256 APK:
  `cef8638abe274a6f88312e6275c75834d97ac2cb9271b0bf17d8422ccf8e4dcb`.
  `zipalign -c -v 4` dan `apksigner verify --verbose` lulus; signature v2
  aktif. `aapt dump badging` mengonfirmasi package `com.domark.domark`,
  versionCode 2, versionName `1.0.0`.
- `apkanalyzer dex packages --defined-only` tidak menemukan kelas
  `androidx.test` atau `integration_test` dalam APK production. `apkanalyzer`
  bersama mapping R8 mengonfirmasi class shim berada di DEX dengan nama
  obfuscation dan direferensikan registrant.
- APK perbaikan versionCode 1 dipasang sebagai update di atas APK awal dengan
  signing certificate yang sama; proses DoMark hidup dan log startup tidak
  menunjukkan `ClassNotFoundException`, `NoClassDefFoundError`, atau
  `FATAL EXCEPTION`. Pengguna menjalankan konversi sintetis dan melaporkan
  konversi berhasil sebelum update ke versionCode 2.
- APK versionCode 2 dipasang sebagai update, bukan uninstall/fresh install.
  `dumpsys package` mengonfirmasi versionCode 2. Proses berjalan dengan PID
  `3939`; log sesudah peluncuran tidak menunjukkan error registrasi plugin
  atau crash. Pengguna diminta memastikan hasil sintetis tetap muncul di
  Riwayat; konfirmasi tersebut masih menunggu.
- `dart analyze --fatal-infos --format=machine .` berakhir dengan exit code 0.
  Perintah build memperbarui apostrof pada
  `lib/l10n/generated/app_localizations.dart`; perubahan generated di luar
  lingkup dipulihkan dan tidak masuk diff. `git diff --check` bersih.

### Batas verifikasi

- Startup bersih dan update APK perbaikan sudah diverifikasi pada package
  produksi. Instalasi baru APK perbaikan belum diulang: aplikasi sekarang
  berisi hasil sintetis, dan uninstall atau pembersihan data akan
  menghilangkannya. Uji retensi isi Riwayat setelah update menunggu konfirmasi
  pengguna pada perangkat.
- Belum ada keputusan apakah APK production yang tervalidasi akan disertakan
  dalam release. APK hasil build berada di direktori build lokal yang
  diabaikan Git dan tidak diunggah sebagai artefak publik.

## 58. KEBIJAKAN ARTEFAK RELEASE DAN VALIDASI APK YANG TERTUNDA - 4 NOVEMBER 2026

### Terverifikasi pada sesi ini

- PR #139 terverifikasi merged pada commit `d7859df892a3d8df46d36b6037f8b6531c647dc1`.
  Issue #140 dibuat untuk mencatat kebijakan artefak dan status validasi APK.
- Worktree task ini dibuat dari `origin/main` pada commit tersebut. Root `main`
  berada 123 commit di belakang `origin/main`, dengan perubahan lokal pada
  `AGENTS.md`, penghapusan tracked files di `web/`, dan `.env` tak terlacak.
  Semua perubahan root dipertahankan. Worktree web berstatus prunable tidak
  disentuh.
- `adb devices -l` dijalankan dengan hak terminal yang diperlukan dan hanya
  menampilkan header daftar perangkat tanpa perangkat terhubung. Tidak ada
  pemeriksaan package, install, uninstall, penghapusan data, atau interaksi
  dengan aplikasi yang dilakukan pada sesi ini.
- `gh release view v1.0.6` menunjukkan release terbit pada
  `2026-10-31T14:09:51Z` tanpa asset APK. PR #101 memiliki merge commit yang
  sama dengan tag `v1.0.6`, sedangkan daftar PR merged sesudah release
  mencakup #103, #105, #107, #109, #111, #113, #116, #117, #119, #122, #125,
  #129, #130, #133, #135, #137, dan #139, sejumlah 17 PR. Ambang cadence lima
  PR telah terlampaui; release tidak diterbitkan dalam task ini.
- Pemilik proyek menyetujui kebijakan sementara bahwa GitHub Release hanya
  berisi catatan dan sumber, tanpa melampirkan APK production, sampai validasi
  retensi data pasca-update dan clean install APK perbaikan selesai.

### Bukti terdahulu yang diwarisi, tidak diuji ulang pada sesi ini

- Rincian PR #137 pada checkpoint 57 mencatat APK production versionCode 2
  bertanda tangan pemilik dibangun untuk `arm64-v8a` dan `x86_64`, lalu diuji
  startup dan dipasang sebagai update dari versionCode 1. Log startup tidak
  menunjukkan error registrasi plugin atau crash.
- Konfirmasi bahwa Riwayat sintetis bertahan setelah update masih tercatat
  menunggu. Clean install APK perbaikan belum dilakukan untuk melindungi data
  yang ada. Hash APK dan fingerprint sertifikat pada checkpoint 57 adalah
  bukti terdahulu dan tidak diperiksa ulang pada sesi ini.

### Status sesudah sesi ini

- Point 5 belum tuntas: retensi data setelah update memerlukan pemeriksaan
  perangkat, dan clean install perlu diuji pada package/perangkat terisolasi
  agar data aplikasi utama tidak terhapus. Karena tidak ada perangkat ADB yang
  terhubung, keduanya tetap pending dan tidak ditandai lulus.
- Point 6 dicatat sebagai keputusan sementara: release berikutnya hanya
  menyertakan catatan dan sumber. APK tidak dilampirkan sebelum point 5 selesai.
- Changelog, tag, versi aplikasi, dan GitHub Release tidak diubah atau dibuat.
  Persiapan release berikutnya tetap harus meninjau changelog dan validasi
  sesuai aturan release proyek.

## 59. PENUNDAAN UJI PENYIMPANAN PENUH DAN DATABASE RUSAK - 4 NOVEMBER 2026

### Temuan yang diperiksa untuk Issue #142

- Issue #142 dibuat untuk menilai pengujian kegagalan penyimpanan penuh dan
  database rusak dengan fixture sintetis di lingkungan terisolasi.
- `adb devices -l` tidak menemukan perangkat terhubung pada pemeriksaan awal
  task ini. Tidak ada install, uninstall, penghapusan data, atau operasi pada
  database aplikasi pengguna.
- `lib/core/database/app_database.dart` membuka SQLCipher dari lokasi tetap
  `domark.sqlite` di direktori dokumen aplikasi melalui
  `openEncryptedDatabase()`. Entry point ini tidak menerima path database
  alternatif untuk fixture rusak.
- Tes `integration_test/database_key_migration_test.dart` menggunakan
  direktori aplikasi package validasi dan secara eksplisit mensyaratkan file
  database serta key envelope belum ada. Tes tersebut menguji migrasi kunci
  dan kegagalan pemulihan kunci, bukan pembukaan database SQLCipher yang
  rusak. Menjalankannya tidak akan menjadi bukti untuk skenario database
  rusak.
- Tes `test/app_bootstrap_test.dart` menyuntikkan `StateError` buatan untuk
  memeriksa UI bootstrap error. Ini hanya memverifikasi tampilan error, bukan
  mendeteksi kerusakan file database.
- Tidak ditemukan seam tulis keluaran yang mengizinkan kegagalan `ENOSPC`
  disuntikkan ke jalur produksi. Mengisi volume atau memakai storage perangkat
  utama untuk memaksa kegagalan tidak aman dan tidak dilakukan.

### Keputusan dan batas

- Pengujian penyimpanan penuh dan database rusak **ditunda**, bukan lulus.
  Tidak ada tes atau simulasi yang dijalankan untuk dua skenario tersebut.
- Lanjutkan hanya saat tersedia package/perangkat validasi terisolasi dan
  cara aman untuk menyediakan fixture database rusak serta kegagalan tulis
  tanpa menghabiskan storage bersama atau menyentuh data aplikasi utama.
- Status pada `docs/PROJECT_STATUS.md` diperbarui agar penundaan, alasan, dan
  syarat pembukaan kembali tercatat. Google Play Billing, signing, APK, versi,
  dan release tidak berubah.

## 60. PEMETAAN CHART XLSX - 4 NOVEMBER 2026

### Bukti yang diverifikasi pada sesi ini

- Task ini memakai Issue #144 yang masih terbuka sebagai issue induk. Worktree
  `feat/xlsx-chart-fidelity` dibuat dari `origin/main` commit `f557e0d`, setelah
  PR #150 terverifikasi merged.
- Converter membaca chart dari worksheet dan menempatkan ringkasan serta tabel
  setelah tabel sel sheet terkait. Urutan chart mengikuti posisi anchor dari
  atas ke bawah lalu kiri ke kanan.
- Nilai cache chart dipakai jika tersedia. Jika cache kosong, referensi internal
  ke sel workbook dibaca dari nilai tersimpan. Rumus tidak dihitung ulang.
  Cache/referensi yang tidak dapat dibaca ditandai secara eksplisit.
- Fixture XLSX sintetis dijalankan lewat `api.convert_document` untuk chart
  multi-seri, cache chart yang berbeda dari nilai sumber, fallback ke sel,
  urutan chart, dan chart tanpa data.
- Batas cakupan yang belum diuji: runtime Android/Chaquopy, chart dengan
  referensi eksternal atau named range, kategori multi-level, format kategori
  tanggal dari cache chart, dan workbook besar. Pembacaan workbook kedua untuk
  cache/chart belum diuji performanya.
- Perubahan lokal root (AGENTS.md, penghapusan lokal di `web/`, dan `.env` tak
  terlacak) serta worktree web terpisah tidak disentuh.

### Status pengiriman

- Implementasi dan validasi sedang berlangsung pada branch
  `feat/xlsx-chart-fidelity`. PR belum dibuat saat catatan ini ditulis.
- Tidak ada perubahan database, kuota, checkpoint/resume, billing, versi, atau
  release.

## 61. AUDIT STRUKTUR SHEET XLSX - 4 NOVEMBER 2026

### Bukti yang diverifikasi pada sesi ini

- Task memakai Issue #152, terkait audit induk #144. Worktree
  `test/xlsx-sheet-structure-audit` dibuat dari `origin/main` commit `ed30cf6`.
- Urutan ekspor mengikuti `workbook.sheetnames`. Fixture sintetis menunjukkan
  sheet `hidden` dan `veryHidden` tetap diekspor dalam urutan workbook.
- Baris dan kolom kosong di dalam area dimensi yang digunakan tetap menjadi sel
  kosong pada tabel Markdown. Sel gabungan hanya menampilkan nilai dari sel
  kiri-atas; Markdown tidak menjelaskan rentang gabungannya.
- Hyperlink dan komentar sel tidak muncul pada output Markdown fixture.
- Batas baris 5.000 telah diperiksa dengan fixture 5.001 baris. Baris terakhir
  tidak diekspor dan Markdown memuat catatan bahwa hanya 5.000 baris pertama
  ditampilkan.
- Kolom dibatasi pada 60 nilai per baris. Fixture dengan nilai pada kolom ke-61
  tidak menampilkan nilai tersebut dan tidak menghasilkan catatan pemotongan.
- Fixture `.xls` melalui `api.convert_document` ditolak dengan kode
  `UNSUPPORTED_LEGACY_XLS` dan pesan spesifik. Tes permanen untuk kontrak ini
  ditambahkan dan lulus.
- Tidak ada perubahan mapping tersembunyi, sel gabungan, hyperlink, komentar,
  maupun kebijakan pemotongan kolom. Perilaku itu belum ditentukan oleh SPEC.

### Keputusan yang masih diperlukan

- Apakah sheet `hidden` dan `veryHidden` harus tetap diekspor, atau dikecualikan
  dari Markdown?
- Apakah hyperlink sel perlu menjadi tautan Markdown, atau cukup nilai teks
  tampilannya? Komentar sel akan diabaikan atau diekspor sebagai anotasi?
- Untuk sel gabungan, apakah nilai kiri-atas saja sudah cukup, atau perlu
  penanda rentang gabungan?
- Untuk kolom di atas 60, apakah hasil harus menyertakan peringatan pemotongan?
  Batas baris 5.000 saat ini sudah memberi catatan pemotongan.

### Status pengiriman

- Audit observasional dan tes kontrak `.xls` selesai. Enam tes XLSX/pipeline,
  `compileall`, dan `git diff --check` lulus pada sesi ini.
- Perubahan parser dan SPEC menunggu keputusan untuk perilaku yang belum
  memiliki kontrak. PR untuk catatan audit belum dibuat saat catatan ini ditulis.
- Root yang memiliki perubahan lokal serta worktree agent `web/` tidak disentuh.

---

## 62. REFACTOR ARSITEKTUR MVC (ADR-002) - 15 NOVEMBER 2026

Dicatat ulang pada 9 Desember 2026 dari CHANGELOG.md dan PROJECT_STATUS.md;
tidak ada pengujian baru pada bagian ini.

- `lib/` berubah dari feature-first menjadi `models/`, `services/`,
  `controllers/`, `views/`. Perilaku aplikasi tidak diubah.
- Tahap pemindahan: PR #159, #161, #163, #165, #167, #169, #171. Susun ulang
  `test/` dan ADR-002: PR #173. Tes arah dependensi
  (`test/architecture_test.dart`): PR #174. Catatan status: PR #175.
- Arah dependensi: views -> controllers -> services -> models. Sembilan view
  masih mengimpor `services` langsung; daftar baseline hanya boleh menyusut
  (ROADMAP M5).
- Bukti pada PR #174 menurut CHANGELOG: `flutter analyze` bersih, 525 tes
  Flutter lulus, build APK debug berhasil. Pada 9 Desember 2026 hasil segarnya
  berbeda untuk analyze dan build; lihat bagian 64.

## 63. RILIS v1.0.8 - 15 NOVEMBER 2026

- Terbit di GitHub (Latest, 2026-11-15), tag `v1.0.8` pada `12f901e`, versi
  `pubspec.yaml` 1.0.8+3, disiapkan lewat PR #176.
- Lampiran APK: 0 (diperiksa 9 Desember 2026). Keputusan 15 November 2026:
  hanya catatan dan sumber karena keystore produksi tidak tersedia pada saat
  itu. Rilis pertama yang menyertakan APK bertanda tangan adalah rilis pertama
  yang boleh diumumkan (ROADMAP fase 7).
- Belum diuji: Google Play Billing (kini dibatalkan, D-11), cloud backup GMS,
  penyimpanan penuh dan database rusak, clean install APK production.
- Sejak v1.0.8 baru PR #182 dan #186 (dokumen) yang merged ke `main`.

## 64. UJI PERANGKAT DAN BASELINE SEGAR - 9 DESEMBER 2026

Uji perangkat yang sudah tercatat (bukan pengujian baru):

- Empat format konversi, bagikan hasil, dan onboarding dikonfirmasi lulus oleh
  pemilik di perangkat setelah Tahap B, dan setelah Tahap D sampai F (CHANGELOG
  v1.0.8). Perangkat uji sebelumnya: Samsung SM-A075F, Android 16/API 36
  (bagian 54).
- Validasi APK production: update versionCode 2 pada package yang sama
  startup bersih; retensi Riwayat sintetis dan clean install belum
  dikonfirmasi (TODO.md).

Baseline segar pada sesi ini (Flutter 3.50.1, Windows, tanpa perangkat):

- `flutter test`: 525 lulus. `pytests`: 26 lulus.
- `flutter analyze`: 79 info `deprecated_member_use`, 0 error.
- `flutter build apk --debug` (juga `--flavor development`): GAGAL karena AGP
  9.1.0 lebih rendah dari minimum Flutter 3.50.1 (AGP 9.1.1).
- Tidak ada perangkat terhubung, sehingga tidak ada uji perangkat baru.

Rincian dan perintah ada di `docs/PROJECT_STATUS.md` (Issue #187).

## 65. AGP 9.1.1 DAN BASELINE ULANG - 24 DESEMBER 2026

- `android/settings.gradle.kts`: AGP `9.1.0` -> `9.1.1` (minimum Flutter
  3.50.1). `flutter build apk --debug` berhasil membangun
  `app-debug.apk` pada Flutter 3.50.1/Windows.
- Baseline sesi: `flutter analyze` 79 info `deprecated_member_use`, 0 error;
  `flutter test --no-pub` 525 lulus; `pytests` 26 lulus.
- `pubspec.lock` disinkronkan oleh `flutter pub get` pada SDK ini
  (`test_api` 0.7.14, `vector_math` 2.4.4).
- Perangkat fisik tidak tersedia; tidak ada uji perangkat baru.

## 66. CADANGAN ANDROID: ISI DOKUMEN DIKECUALIKAN - 24 DESEMBER 2026

Issue #192, keputusan pemilik D-16.

- Lokasi isi dokumen di runtime (dibaca dari kode): `imported/` (salinan
  impor; `DocumentImporter.kt:231`), `converted/` (hasil Markdown dan
  gambar; `domark/api.py`), dan `checkpoints/` (`domark/checkpoint.py:206`),
  semuanya di `filesDir` (domain `file`).
- `backup_rules.xml` dan `data_extraction_rules.xml` (cloud-backup dan
  device-transfer) kini mengecualikan ketiga folder itu selain database,
  jurnal/WAL, kunci/envelope, dan runtime yang sudah ada.
- `python -m unittest tools.tests.test_keystore_backup_policy -v`:
  3 tes lulus (manifest, aturan legacy, aturan Android 12+ untuk cloud dan
  transfer).
- Uji transport backup nyata di perangkat TIDAK dilakukan (tidak ada ADB).
  Tes kebijakan hanya membaca XML dan manifest; perilaku vendor backup tetap
  belum terbukti.
- Perbandingan dengan `web/src/content/legal/id/privacy.md` dan
  `en/privacy.md`: tidak ada selisih. Keduanya menyatakan dokumen impor dan
  hasil konversi tidak ikut cadangan, riwayat dan kunci juga tidak, dan
  pengaturan tampilan bisa ikut. Teks aplikasi "Dokumen Anda tidak pernah
  meninggalkan perangkat ini" kini sejalan dengan aturan backup.

## 67. BATAS 5 FILE/HARI DAN 15 MB TANPA TIER - 24 DESEMBER 2026

Issue #193, keputusan D-11 dan D-13.

- `quota_guard.dart`: satu set batas untuk semua pengguna,
  `kDailyFileLimit = 5` dan `kMaxFileBytes = 15 MB`. Parameter `premium`,
  `multipleFiles`, `kPremiumMaxFileBytes`, dan alasan penolakan Premium
  dihapus. Nama lama `kFreeDailyLimit`/`kFreeMaxFileBytes` diganti karena
  tidak ada lagi paket gratis.
- Multi-file: tidak ada gerbang tier. Setiap file diperiksa ulang sebelum
  dikonversi dan `recordSuccess()` dipanggil per file yang berhasil.
- Paywall dihapus dari Home, halaman hasil, Riwayat, detail Riwayat, Gabung
  File, Preview, Editor, drawer, dan onboarding (step Premium). Berkas
  `premium_access_provider.dart`, `premium_sheet.dart`,
  `subscription_page.dart`, dan `app_premium_badge.dart` dihapus.
- ARB ID/EN: label Preview dan Editor tidak lagi menyebut Premium; tambah
  teks batas pemakaian di Pengaturan; kunci khusus langganan dihapus.
- Tes: `quota_guard_test.dart` menguji tepat 15 MB/15 MB + 1 byte dan 5 file
  (file keenam ditolak); `convert_flow_test.dart` menambah tes batch dua file
  yang menaikkan kuota dua kali. Total `flutter test --no-pub`: 489 lulus.
  `flutter analyze --no-pub`: 0 error, 0 warning, sisanya info
  `deprecated_member_use` (79).
- Tidak diuji di perangkat (tidak ada ADB). Batas file 15 MB dan sisa kuota
  hanya diuji lewat widget/unit test.

## 68. MANIFEST RILIS TANPA IZIN INTERNET - 24 DESEMBER 2026

- Merged manifest production release dibuat tanpa membangun APK:
  `.\gradlew :app:processProductionReleaseMainManifest` (JAVA_HOME dari
  Android Studio jbr) -> BUILD SUCCESSFUL.
- Berkas hasil: `build/app/intermediates/merged_manifest/productionRelease/processProductionReleaseMainManifest/AndroidManifest.xml`.
- `uses-permission` yang ditemukan hanya `POST_NOTIFICATIONS` dan
  `com.domark.domark.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` (izin internal
  receiver AndroidX). Pencarian `INTERNET`: 0 kemunculan.
- Manifest debug memang memuat INTERNET (kebutuhan hot reload Flutter); yang
  diverifikasi di sini adalah varian release.
- APK production belum dibangun (M8 menunggu persetujuan pemilik).

## 69. LAYAR TENTANG - 24 DESEMBER 2026

- `lib/views/settings/about_page.dart` baru: versi, URL GitHub (teks dapat
  dipilih, tanpa membuka tautan karena tidak ada izin INTERNET), lisensi,
  dan petunjuk update manual. Dibuka dari drawer dan tab Pengaturan.
- `lib/app_info.dart` menyimpan versi; `test/app_info_test.dart` membaca
  `pubspec.yaml` dan gagal kalau keduanya berbeda.
- `test/views/about_page_test.dart` lulus. Tidak ada izin baru di manifest.

## 70. DATABASE LOKAL M3: MIGRASI, PENYIMPANAN PENUH, RUSAK, RESTORE - 24 DESEMBER 2026

- `test/models/database/migration_test.dart` (baru, 6 tes, data sintetis di
  direktori sementara): migrasi v1/v3/v4 -> v5, database rusak, penyimpanan
  penuh, dan restore dari salinan file.
- Temuan nyata: migrasi dari v1/v2 GAGAL dengan "duplicate column name:
  source_size", karena `createTable(conversionCheckpoints)` di jalur
  `from < 3` sudah memakai skema terbaru, lalu `addColumn` di jalur
  `from < 4` menambah kolom yang sama. Diperbaiki di
  `lib/models/database/app_database.dart`: `addColumn` hanya dari v3.
- Penyimpanan penuh disimulasikan dengan `PRAGMA max_page_count`, bukan
  mengisi disk. Insert gagal dengan `SQLITE_FULL`, lalu data lama tetap
  terbaca setelah batas dikembalikan.
- Database rusak: membuka file berisi byte acak melempar `SqliteException`
  dan file TIDAK dihapus atau ditimpa (fail-closed).
- Restore: salinan file database yang ditutup rapi bisa dibuka kembali
  dengan data utuh.
- Batas: database uji tidak terenkripsi (SQLCipher tidak diaktifkan di
  `NativeDatabase`), transport backup Android dan enkripsi produksi tidak
  diuji, dan tidak ada perangkat fisik. Tes ini bukan pengganti uji
  backup/restore GMS atau D2D.

## 71. M5: BASELINE VIEW YANG MENGIMPOR SERVICES BERKURANG - 24 DESEMBER 2026

- `lib/controllers/app/notification_controller.dart` baru: membungkus
  `NotificationChannel` (status izin, permintaan izin, buka setelan) dan
  mengembalikan tipe miliknya sendiri.
- `settings_page.dart` dan `convert_page.dart` memakai controller itu, bukan
  channel native langsung.
- `test/architecture_test.dart`: baseline 9 -> 8 view (`settings_page.dart`
  keluar). Tujuh view lain masih mengimpor services dan tercatat sebagai
  pekerjaan lanjutan.

## 72. TOKEN DESAIN BARU (HIJAU KREM EMAS) - 24 DESEMBER 2026

Handoff `docs/agents/handoff-mobile.md`, keputusan D-17.

- `app_colors.dart` memakai seluruh token handoff bagian 2 untuk terang dan
  gelap: bg, sf, sf2, line, edge, t, t2, p, op, link, gold, ongold, terra,
  terrasoft, soft, goldsoft, gradien hero, onhero, err, errsoft, scrim.
  Token `premium` dihapus.
- `app_typography.dart`: skala handoff bagian 3 (judul tab 27/700, halaman
  dengan tombol kembali 21/700, onboarding 32/700, isi 15/500, label 13/700,
  caption 12,5/500) dan radius handoff bagian 4 (kartu 24, sheet 32, dialog
  30, hero 30, baris 22, pil).
- `AppPageHeader` memakai 21/700 saat ada tombol kembali, 27/700 di tab.
  Tombol `AppButton` berbentuk pil, tinggi 52.
- Logo dalam aplikasi memakai `web/public/brand/mark-light.png` dan
  `mark-dark.png` yang disalin ke `assets/branding/*/mark.png`.
- Segmen kuota baru (`QuotaSegments`, 5 batang) dipakai di kartu kuota
  halaman konfirmasi. Tile format memakai warna p/op, terrasoft/terra,
  goldsoft/t, soft/t.
- Rail tablet (lebar >= 834) menggantikan bottom nav; tab aktif berlatar
  goldsoft di bottom nav dan rail.
- Tes: `design_contrast_test` menguji pasangan token baru (semua >= 4.5
  untuk teks; gold bukan warna teks di latar terang), `quota_segments_test`,
  dan `app_shell_rail_test` (ponsel vs tablet). `flutter test --no-pub`:
  515 lulus. `flutter build apk --debug` berhasil.
- BELUM: font Space Grotesk dan Instrument Serif tidak ada di repo dan
  tidak bisa diunduh dari lingkungan ini; Manrope dipakai sebagai
  pengganti. Layar-layar lain di handoff (hero, donut, sheet/dialog
  responsif, onboarding batas pemakaian, Bantuan, Privasi) belum dibuat
  karena board desainnya adalah artefak pribadi yang tidak bisa diakses
  dari sesi ini.

## 73. UJI PERANGKAT FISIK: LIMIT, BACKUP, SKALA TEKS - 24 DESEMBER 2026

Perangkat SM-A075F (Android 16/API 36, arm64), ADB
`D:\.Android\Sdk\platform-tools\adb.exe`. `com.domark.domark` (data pemilik)
TIDAK pernah dicopot, di-clear, atau ditimpa; hanya flavor validasi
`com.domark.domark.validation.keystore.lifecycle` dan
`com.domark.domark.validation.keystore.backuprestore` yang dipasang,
digunakan, lalu di-uninstall. Semua berkas uji sintetis dibuat di
`/sdcard/Download/DoMark-QA-20261224/` dan dihapus setelah uji.

### Batas 5 file/hari dan 15 MB (flavor validation)

Berkas: enam salinan `spike_fixtures/sample.docx` (37.012 byte),
`qa-exact15.docx` (tepat 15.728.640 byte), dan `qa-oversize.docx`
(15.728.641 byte = 15 MB + 1 byte). Semua lolos `zipfile.testzip()`.

| Aksi | Hasil yang teramati |
| --- | --- |
| Pilih `qa-oversize.docx` | Konfirmasi: "Conversion unavailable / File terlalu besar. Ukuran maksimum satu file adalah 15 MB." Tombol Convert nonaktif |
| Pilih `qa-exact15.docx` | "5 of 5 quota remaining", lima segmen emas, tombol Convert aktif |
| Konversi `qa-1.docx` .. `qa-5.docx` | Lima konversi berhasil; segmen kuota turun 5 -> 4 -> 3 -> 2 -> 1 -> 0; `files/converted/` berisi tepat lima `.md` (487 byte tiap) |
| Pilih `qa-6.docx` setelah lima konversi | "Conversion unavailable / Kuota hari ini habis. Kamu sudah memakai 5 dari 5 file. Reset pukul 00:00 UTC." Tombol Convert nonaktif |

Temuan l10n: pesan kuota di `QuotaGuard.message` masih hardcode Bahasa
Indonesia walaupun bahasa perangkat Inggris. Bukan penghalang fungsi;
perlu diputuskan apakah dipindah ke ARB ID/EN.

### Pengecualian cadangan Android (flavor validationBackupRestore)

- Pengaturan awal: transport aktif
  `com.google.android.gms/.backup.BackupTransportService`, `bmgr enabled`.
  Transport diganti sementara ke
  `com.android.localtransport/.LocalTransport`, lalu dikembalikan.
- Berkas sintetis dibuat dengan `run-as` di paket validasi saja:
  `files/imported/sintetis.docx`, `files/converted/sintetis.md`,
  `files/checkpoints/job-sintetis/manifest.json`, dan
  `shared_prefs/sintetis_settings.xml` (pengaturan non-dokumen, 84 byte).
- `bmgr backupnow --monitor com.domark.domark.validation.keystore.backuprestore`:
  `Success` (9772 byte).
- Berkas sintetis dihapus, lalu
  `bmgr restore 1 com.domark.domark.validation.keystore.backuprestore --monitor-verbose`:
  `RESTORE_COMPLETE`.
- Setelah restore: `shared_prefs/sintetis_settings.xml` (84 byte) dan
  `files/profileInstalled` KEMBALI; `files/imported/`, `files/converted/`,
  `files/checkpoints/job-sintetis/`, dan `.domark_db_key_v1.json` TIDAK
  ada. Ini membuktikan isi dokumen dan kunci tidak ikut cadangan/local
  restore, sementara pengaturan non-dokumen tetap ikut.

### Pemulihan perangkat

`font_scale` dikembalikan ke `1.0`, `display_density_forced` tetap `null`,
`wm density` tetap `300`, `bmgr enabled`, transport aktif kembali ke GMS,
`enabled_accessibility_services` tetap `null`, folder QA dan berkas
sementara dihapus, kedua paket validasi di-uninstall, dan
`pm list packages | grep domark` hanya menampilkan `com.domark.domark`.

Belum diuji: TalkBack (butuh tangan pemilik), uji cadangan/transfer GMS
dan D2D sungguhan, serta APK production (M8 tetap ditunda).

## 74. IKON PELUNCUR DARI MARK BARU - 24 DESEMBER 2026

- Ikon peluncur di APK masih logo "M" biru walaupun logo di dalam aplikasi
  sudah diganti (section 72). Semua ikon Android (terang, malam, adaptive,
  monochrome, notifikasi) kini dibuat dari `assets/branding/*/mark.png` oleh
  `python tools/make_branding.py`.
- Latar ikon: `#F3EBE0` (terang) dan `#112E23` (malam).
- `logo-mark.webp`, `logo-lockup.webp`, `app-icon.webp`, `icon.ico`,
  `logo.svg`, `png/`, dan `svg/` dihapus. Lockup README dibuat ulang sebagai
  `lockup.png`.
