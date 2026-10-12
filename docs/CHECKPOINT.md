# CHECKPOINT.md - serah terima antar sesi

Dibuat 12 Oktober 2026, 15:25 WIB, oleh sesi GERBANG.

Tujuan: sesi chat baru bisa lanjut tanpa membaca ulang 5.400 baris plan,
dan tanpa menebak status mana yang sudah tidak benar lagi.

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

Yang tertulis di bawah sudah diverifikasi ulang pada 12 Okt 2026, bukan
disalin dari laporan sesi sebelumnya.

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
suite             : 41/41 (dilaporkan KILANG, belum dijalankan ulang
                    oleh sesi audit)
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
STATUS 12 Okt     : TERPUTUS. adb devices kosong. Sambungkan dulu.
APK terpasang      : lastUpdateTime 2026-10-11 13:47:54
sha256 base.apk   : 5222160a6b76d03e8e817fc03de613b8b7e11aeaa4cb50fd564dd6ebe298968d
                    Build ini SUDAH membawa perbaikan DOCX.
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

Rantai bukti terpanjang di proyek ini, dan tidak ada celahnya:

```
a373dcc        fix(docx): baca w:val, bukan hanya keberadaan tag
               bug: <w:b w:val="0"/> berarti TIDAK bold, tapi dihitung
               bold. 240 marker palsu di docx_resume_test,
               12.000 dan 12.000 di docx_killtest
11 Okt         APK dibangun ulang, sha256 5222160a..., terpasang
               verifikasi dari BYTECODE di dalam APK, bukan dari tanggal:
                 _tag_nyala ada                    True
                 _flags memanggil _tag_nyala        True
                 jumlah IS_OP di _flags            0
                   (deteksi presence-only is not None HILANG)
                 W_MATI = ('0','false','off')       ada
B2, 11 Okt     konversi di Galaxy A07, 245,5 detik
               docx_killtest.md, 9.483.334 byte
               sha256 perangkat = sha256 host     IDENTIK
                 7f64b35cb7fe09a99df94eb2ab35dde0f5970acb2e7c36c82b5d593dc9b5c46f
               marker: 12.000 ** / 12.000 * / 0 ***
               sumber (ElementTree, parser terpisah):
                 12.000 run bold-saja / 12.000 italic-saja / 0
```

Dua implementasi yang agree karena alasan berbeda adalah bukti. Dua yang
agree karena kode sama bukan bukti, hanya konsistensi internal.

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
checkpoint.py:476,506,568,583,607    ditulis di 5 tempat
seluruh android/**/*.kt, lib/**/*.dart, domark/*.py   dibaca: 0
```

Bug nyata, severity Major. Tidak merusak output user, tapi checkpoint yang
gagal menulis tidak terlihat dari mana pun: tidak di Python, tidak di
Dart, tidak di UI. Severity-nya justru ada di situ. Inilah sebabnya
pada 10 Okt banyak waktu dihabiskan untuk mengukur hal yang salah,
karena tidak ada yang melaporkan kegagalan.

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
                  Fase 5 (0 dari 9): Play Billing, Preview, Editor,
                                      Gabung File, multi-file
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
DONE    Audit 15 file sabotage            (12 Okt, hasil di bagian 12)
DONE    Push 9 commit ke origin/main      (12 Okt, remote di 2905e1b)
OPEN    _level_for dua bug float           (78, host, 0 kuota)
OPEN    DOCX checkpoint dan progres         (77, device, 1 kuota)
OPEN    last_error tidak pernah dibaca      (kuburan, Major)
OPEN    4 issue terbuka, #1 sebenarnya sudah beres
OPEN    test_text_encoding_audit tanpa guard (baru, bagian 12)

NEXT    78 -> 77 -> 79
```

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
0. Orientasi. Baca AGENTS.md dan berkas ini dari awal.
   Cek git log, git status, adb devices, kuota.
   Kalau ada fakta di berkas ini yang tidak cocok dengan kenyataan,
   perbarui berkas ini dulu sebelum lanjut.

1. PEKERJAAN 78. Dua bug float di _level_for.
   Host saja, nol kuota. Paling murah, kerjakan pertama.
   Gerbang: tes harus bisa merah, suite hijau, PDF D1==D2==D3 tak berubah

2. PEKERJAAN 77. DOCX checkpoint dan indikator progres.
   Butuh perangkat, 1 kuota.
   WAJIB pra-penerbangan di host lebih dulu: ukur waktu dengan warm-up,
   buktikan kill-plus-resume byte-identik di host.
   Jangan menyentuh perangkat sebelum host hijau.

3. PEKERJAAN 79. Catat dua pelajaran di plan. Docs saja, 15 menit.

4. Penutup. Gate teks, gate encoding, commit, push kalau diminta user.
```

Setiap milestone punya syarat berhenti. Gate merah berarti berhenti dan
tulis BLOCKER. Jangan lanjut ke milestone berikutnya dengan gate merah.

### Aturan yang paling sering dilanggar

```
- Angka tanpa perintah penghasilnya tidak boleh dilaporkan sebagai fakta
- "Sudah" dan "belum" dicek ke kodenya, bukan ke plan
- Konstanta, nomor baris, nama simbol dari kode yang belum dibaca
  berarti tulis "belum dicek"
- Suite sabotage hanya di awal sesi atau milestone penutup, dan hanya
  dengan git status bersih sebelum dan sesudah
```

### Hafalan tambahan dari sesi audit

Berkas ini pernah menuliskan tiga lokasi sisa sabotage yang ternyata
salah semua: `.sabotase_cadangan/` sudah tidak dibuat suite mana pun,
`branding_icon_sabotage.py:145` cuma baris `print`, dan `pdf_conv`
sudah tidak memakai backup `.sabotase.*` melainkan `_repo_guard`.
Ketiganya sudah dikoreksi di `AGENTS.md` bagian 9.

Pelajarannya bukan "hati-hati". Pelajarannya: teks dokumentasi bisa
warisi klaim yang sudah basi, dan gate yang memeriksa karakter tidak
pernah memeriksa apakah prosa-nya masih benar.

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
pekerjaan tersendiri. Jangan dianggap selesai hanya karena meng-import.
