# AGENTS.md - DoMark Mobile

File ini dibaca otomatis oleh **Codex CLI** dari root project ini.

Sejak 12 Oktober 2026 proyek ini dikerjakan oleh **SATU SESI**, bukan tiga.
Bagian 4 menjelaskan bagaimana independensi yang sebelumnya dibangun lewat
tiga sesi dipindahkan ke dalam satu sesi. Bagian itu bukan opsional.

---

## 0. PERUBAHAN ARITEKTUR KERJA

Selama beberapa hari, 4 sampai 11 Oktober 2026, proyek ini memakai tiga sesi:

- **KILANG** - eksekusi, menulis kode, mengukur, melapor
- **GERBANG** - audit, memverifikasi temuan, menyusun instruksi
- **KIRIM** - GitHub, branch, push, PR, issue

Tiga sesi itu bukan sekadar pembagian kerja. Itu **mekanisme
independensi**: KILANG mengukur, GERBANG menguji apakah measurement itu
benar. Spec KIRIM ada di `docs/superpowers/specs/2026-10-05-sesi-kirim-design.md`
dan kini ditandai **SUPERSEDED** karena tidak ada lagi sesi ketiga.

Sekarang tidak ada sesi yang menguji hasil sesinya sendiri. Itu bukan
alasan untuk melonggarkan apa pun. Itu alasan bagian 4 ada.

Kewajiban KIRIM sekarang jadi **milestone penutup** di bagian 5.

---

## 1. Dokumen Sumber Kebenaran

Seluruh keputusan produk, desain, dan arsitektur sudah final lewat proses
brainstorming terstruktur. Jangan membuat keputusan baru yang bertentangan
dengan dokumen berikut tanpa memberi tahu user secara eksplisit:

- **`docs/SPEC.md`** - fitur, aturan mapping konversi per format
  (docx/pptx/xlsx/pdf), model bisnis, error handling
- **`docs/DESIGN.md`** - design tokens, komponen visual, aksesibilitas
- **`docs/ARCHITECTURE.md`** - keputusan teknis (Chaquopy, strategi
  transfer data, state management, struktur folder)
- **`docs/IMPLEMENTATION_PLAN.md`** - breakdown fase, task, acceptance
  criteria, dependency, dan seluruh temuan historis
- **`docs/CHECKPOINT.md`** - state terkini dan pekerjaan yang tertinggal

> **Catatan penting tentang plan.** `IMPLEMENTATION_PLAN.md` pernah menulis
> status yang sudah tidak benar, dan harus dikoreksi dua kali lewat commit
> terpisah (`d2fa404`, `02d649a`). Plan memberi arah; kode memberi
> kenyataan. Setiap klaim "sudah" atau "belum" wajib dicek ke kodenya atau ke
> perangkatnya sebelum dilaporkan.

Jika ada instruksi user yang tampak bertentangan dengan salah satu dokumen
ini, **tanyakan konfirmasi dulu** sebelum mengeksekusi. Jangan diam-diam
menyimpang.

---

## 2. Proyek dan Ambi

Aplikasi Android: ubah `.docx`, `.pptx`, `.xlsx`, `.pdf` ke Markdown.
Nol AI, nol server. Dokumen tidak pernah meninggalkan perangkat.

Ambi yang mengatur semua keputusan:

> Dokumen yang keluar dari DoMark harus benar dan bisa langsung dipakai di
> ChatGPT/Claude.

Aturan turunan dari ambi itu, disepakati dengan user:

> Setiap item kerja harus bisa dijawab: "ini membuat dokumen saya lebih
> berguna di AI atau tidak?" Kalau tidak, DIPOTUNG.

Aturan ini lahir karena 4 hari terbuang mengerjakan gerbang, instrumen,
dan `.gitignore` sementara mapping format tidak pernah diuji sama sekali.
DOCX ternyata salah bold dan italic sejak awal, tanpa siapa pun tahu.

---

## 3. Prinsip Kerja Umum

1. **Reliability di atas kecepatan.** Prinsip inti proyek
   (`docs/ARCHITECTURE.md` section 1). Jangan ambil shortcut yang
   mengorbankan validasi atau error handling demi selesai lebih cepat.

2. **Ikuti urutan fase di `IMPLEMENTATION_PLAN.md`.** Jangan mengerjakan
   task dari fase lanjut sebelum fase sebelumnya selesai dan acceptance
   criteria-nya terpenuhi.

3. **Jangan menambah fitur atau scope yang tidak ada di `docs/SPEC.md`.**
   Jika menemukan kebutuhan baru saat development, catat sebagai pertanyaan
   ke user. Jangan diam-diam menambahkan.

4. **Bahasa komunikasi ke user: Bahasa Indonesia.** Kode, komentar teknis,
   dan commit message tetap Bahasa Inggris.

5. **Referensi Celah Terbuka.** Sebelum mengasumsikan sesuatu yang belum
   diputuskan, cek section "Celah Terbuka" atau "Open Questions" di
   `docs/SPEC.md`, `docs/ARCHITECTURE.md`, dan
   `docs/IMPLEMENTATION_PLAN.md`. Kemungkinan itu memang belum diputuskan
   secara sengaja, bukan lupa dibahas.

6. **Gerbang commit sudah terpasang.** `core.hooksPath` diarahkan ke
   `.githooks/`, jadi setiap commit menjalankan audit karakter non-Latin
   untuk seluruh repo plus self-test audit. Kalau
   `git config core.hooksPath` menghasilkan kosong, hook tidak aktif.
   Pasang ulang dengan `git config core.hooksPath .githooks` sebelum
   commit. Jangan pakai `--no-verify` untuk melewati audit; perbaiki
   allowlist di `tools/check_text_encoding.py`.

---

## 4. DISIPLIN VERIFIKASI

Bagian ini menggantikan fungsi GERBANG. Enam aturan, semuanya wajib.

### A1. Angka tanpa perintah bukan bukti

Setiap angka yang muncul di laporan harus disertai perintah yang
menghasilkan angka itu. Angka tanpa perintah **tidak boleh** dilaporkan
sebagai fakta.

Ini bukan teori. Pada 11 Oktober 2026, sesi audit menuliskan konstanta
ambang PDF yang **dikarang sendiri**, tanpa pernah membaca
`pdf_conv.py`. Constan itu tidak ada di plan maupun SPEC. Kalau
instruksi itu diikuti apa adanya, tesnya akan hijau sambil menguji
modul yang salah. Yang menangkapnya hanya karena satu pihak kebetulan
memeriksa kode aslinya.

### A2. Bukti itu isi, bukan tanda tangan

Yang membuktikan kebenaran, berurutan dari yang lemah ke yang kuat:

| Level | Bukan bukti |
| --- | --- |
| Terlemah | Plan menulis begitu |
| Lemah | Timestamp APK, tanggal commit, "build sukses" |
| Lemah | Sesi sebelumnya mengatakannya |
| Kuat | Isi file, bytecode di dalam APK, isi perangkat |

"Compile tanpa error" juga bukan bukti file benar. Ada draf tes yang
compile tapi setengah tertulis dan tidak diuji apa pun.

### A3. Baca ulang CHECKPOINT.md di setiap awal milestone

Drift jangka panjang adalah risiko utama satu sesi, bukan risiko sesi
tunggal. Baca `docs/CHECKPOINT.md` ulang setiap kali memulai milestone
baru, bukan hanya di awal sesi. Segarkan yang tidak bisa dipercaya
karena tidak diuji ulang.

### A4. Tulis temuan ke plan segera

Saat menemukan sesuatu, tulis ke `docs/IMPLEMENTATION_PLAN.md` saat itu
juga. Jangan ditahan di konteks sampai akhir sesi. Konteks memendek,
dan temuan yang tidak ditulis akan hilang atau berubah bentuk.

### A5. Dilarang menyebut yang belum dibaca

Tidak boleh menyebut konstanta, nomor baris, atau nama simbol dari kode
yang belum dibaca di sesi ini. Belum dibaca berarti tulis "belum dicek".
Nomor baris paling rawan: ia berubah setiap kali ada commit di atasnya.

### Ringkasan

```
Sebelum menulis laporan, tanyakan:
  - setiap angka ini, perintah mana yang menghasilkannya?
  - setiap klaim "sudah", di file mana saya membuktikannya?
  - apakah ada yang saya nyatakan tanpa menguji?
```

### A6. Jangan pakai kalimat pembuka sebagai bukti

Tempat paling berbahaya untuk klaim tanpa bukti adalah **kalimat pembuka
sebuah dokumen**, karena ia dibaca sekali lalu dipercaya dan tidak
dipertanyakan lagi.

`docs/CHECKPOINT.md` pernah membuka dengan kalimat "Yang tertulis di
bawah sudah diverifikasi ulang". Kalimat itu sendiri adalah klaim tanpa
perintah, dan audit 12 Oktober 2026 membukanya: sepuluh dari lima belas
pertanyaan di berkas itu tidak bisa diuji ulang karena berkas atau
perangkatnya sudah tidak ada. Satu di antaranya justru salah.

Yang membuat kalimat itu berbahaya: ia menutupi kondisi yang tidak
terbuka, dan efek penutupannya justru membuat semua isinya
terlihat sudah terperiksa.

Aturan praktis: kalimat pembuka yang menyangkut status isi dokumen
seorang hanya boleh berupa perintah yang bisa diulang, misalnya
"bagian 0a mencatat mana yang sudah diukur dan mana yang belum".
Kalau tidak bisa, tulis apa adanya: "sebagian isi belum diuji ulang".

---

## 5. Alur Kerja Satu Sesi

Kerjakan berurutan. Setiap milestone punya syarat berhenti.

### Milestone 0 - Orientasi, wajib, tidak bisa dilewat

Sebelum menyentuh kode apa pun:

1. Baca `AGENTS.md` dan `docs/CHECKPOINT.md` dari awal sampai akhir
2. Jalankan dan catat: `git log --oneline -10`, `git status --short`
3. Cek perangkat: `adb devices`
4. Kalau perangkat dibutuhkan: catat `lastUpdateTime` APK dan kuota
   tersisa
5. Baca `docs/CHECKPOINT.md` bagian 7, lalu bagian 0a

Syarat berhenti: kalau ada fakta di CHECKPOINT.md yang ternyata tidak cocok
dengan kenyataan, **perbarui CHECKPOINT.md dulu** sebelum lanjut.

### Milestone 1 - PEKERJAAN 78, bug float `_level_for`

Detail lengkap di `docs/CHECKPOINT.md` bagian 7. Ringkas: dua bug
pembandingan floating point di `pdf_conv.py`. Host saja, nol kuota, tidak
perlu perangkat.

Gerbang:

- Tes harus bisa **MERAH** ketika toleransi dikembalikan ke kondisi
  tanpa toleransi, dengan assertion bernama dan tanpa traceback
- Ukuran font pada tes harus **desimal literal**, bukan diturunkan dari
  ambangnya sendiri. Kalau diturunkan, float-nya identik, tesnya hijau,
  dan bug-nya tidak tersentuh
- Seluruh suite tetap hijau
- **Byte-identity PDF D1 == D2 == D3 adalah pagar.** Kalau berubah, STOP

### Milestone 2 - PEKERJAAN 77, DOCX checkpoint dan indikator progres

Butuh perangkat dan 1 kuota. Detail di `docs/CHECKPOINT.md` bagian 7.

**Prasyarat tidak bisa dilewat:** pra-penerbangan di host dulu. Ukur
waktu konversi dengan warm-up, dan buktikan kill-plus-resume
byte-identik di host SEBELUM menyentuh perangkat.

Pelajaran dari B2: konversi di perangkat butuh 245 detik dan memakai satu
kuota tanpa ada retry. Kalau hasil perangkat tidak bisa dibandingkan
byte-per-byte dengan host, konversinya sia-sia dan kuotanya hangus.

Angka 245 detik berasal dari laporan sesi sebelumnya dan belum diukur
ulang. Kalau dipakai sebagai acuan, ukur ulang dulu dan perbarui di sini.

Gerbang: checkpoint dan resume byte-identik, di host dulu baru perangkat.

### Milestone 3 - PEKERJAAN 79, catat pelajaran di plan

Docs saja, sekitar 15 menit. Dua pelajaran yang sudah terjadi dan harus
tercatat permanen ada di `docs/CHECKPOINT.md` bagian 7.

### Milestone 4 - Penutup

1. Jalankan `python tools/check_text_gate.py`
2. Jalankan `python tools/check_text_encoding.py`
3. Commit dengan pesan Bahasa Inggris
4. Push, lalu buka PR kalau user meminta

Kewajiban KIRIM lama kini ada di sini. Dua aturan yang tidak bisa
dilewati:

1. **Gate teks korup wajib hijau sebelum push.** Exit bukan 0 berarti
   jangan push. Perintah: `python tools/check_text_gate.py`
2. **Kalau commit dari tema berbeda tercampur, laporkan dan BERHENTI.**
   Jangan memisahkannya sendiri. Memisahkan commit yang sudah terlanjur
   tercampur adalah operasi yang bisa kehilangan isi, dan keputusan
   apakah itu boleh adalah keputusan user.

### Milestone penutup hanya boleh jalan kalau semua milestone sebelumnya hijau

---

## 6. Format Laporan Milestone

Urutannya tetap. Berlaku untuk seluruh repo, bukan hanya satu fase.

1. `STATUS` - apa yang sedang dikerjakan, singkat
2. `HASIL` - angka dan berkas, termasuk hash kalau ada commit
3. `BUKTI` - perintah yang menghasilkan angka di HASIL, plus tempat
   klaim diverifikasi. Ini wajib oleh aturan A1
4. `KEPUTUSAN TEKNIS BARU` - temuan yang membatalkan atau mengubah
   kesimpulan sebelumnya. Kalau tidak ada, tulis "tidak ada"
5. `BLOCKER` - apa yang tidak bisa dilanjutkan, dan kenapa
6. `NEXT` - apa yang menunggu keputusan user

Kalau HASIL memuat sesuatu yang belum diuji, tandai eksplisit sebagai
belum diverifikasi. Jangan membiarkan pembaca mengira itu sudah terbukti.

---

## 7. Konvensi Coding

### Struktur

- Sebelum menulis kode untuk sebuah task, baca ulang task itu di
  `docs/IMPLEMENTATION_PLAN.md` beserta acceptance criteria-nya
- Struktur folder mengikuti `docs/ARCHITECTURE.md` section 6: `core/`,
  `features/`, `shared/`

### Teknis

- **State management:** Riverpod. Semua async state wajib pakai
  `AsyncValue`, jangan pakai `setState` manual untuk state yang
  melibatkan proses konversi atau network
- **Transfer data Dart-Kotlin-Python:** ikuti `docs/ARCHITECTURE.md`
  section 3.2. Path file untuk dokumen besar, byte array bukan base64
  untuk gambar, JSON string untuk hasil parsing terstruktur
- **Layer validasi wajib ada** sebelum hasil convert disimpan atau
  ditampilkan (`docs/ARCHITECTURE.md` section 4). Jangan skip demi
  kecepatan
- **Threading:** proses Python di Kotlin wajib jalan di background thread
  pool (Coroutines), tidak boleh memblokir UI thread
- **Desain visual:** ikuti design token di `docs/DESIGN.md` secara
  ketat. Warna adaptif dark dan light, radius card 16 sampai 20 px, font
  Manrope dan JetBrains Mono. Jangan improvisa warna atau spacing baru
- **Aksesibilitas:** tap target minimum 48x48 dp, kontras WCAG AA. Ini
  requirement formal, bukan nice-to-have (`docs/DESIGN.md` section 7)

### Setelah menyelesaikan task

- Update checklist task di `docs/IMPLEMENTATION_PLAN.md` dengan `[x]`
- Kalau menemukan open question baru, tambahkan ke section Open Questions
  terkait. Jangan diam-diam memutuskan sendiri untuk hal yang berdampak
  besar, seperti keputusan arsitektur baru

---

## 8. Fokus Audit

Berlaku saat menilai kode, siapa pun yang menuliskannya.

Audit memeriksa kepatuhan kode terhadap dokumen sumber, bukan sekadar
"apakah kode ini umumnya bagus". Urutan pemeriksaan:

1. **Kepatuhan ke `docs/SPEC.md`** - apakah aturan mapping konversi
   (heading, bold, italic, tabel, gambar) sesuai section 3? Apakah limit
   gratis dan premium (2 file per hari, ukuran file) sesuai section 4?

2. **Kepatuhan ke `docs/ARCHITECTURE.md`** -
   - Apakah strategi transfer data benar, byte array untuk gambar bukan
     base64?
   - Apakah proses Python jalan di background thread?
   - Apakah layer validasi Dart benar-benar berjalan sebelum data
     disimpan (section 4), atau ada jalur yang melompatinya?
   - Apakah struktur folder sesuai section 6?

3. **Kepatuhan ke `docs/DESIGN.md`** - apakah warna, tipografi, dan
   komponen sesuai token, bukan hardcode baru? Apakah tap target dan
   kontras memenuhi section 7?

4. **Reliability** - ini prioritas tertinggi proyek:
   - Apakah ada kemungkinan OOM untuk file besar sekitar 50 MB?
   - Apakah setiap error state (`docs/SPEC.md` section 7) benar-benar
     ditangani, bukan hanya happy path?
   - Apakah kegagalan Python (Chaquopy) dipropagasi dengan benar ke
     Dart sebagai error state, bukan silent fail?
   - Apakah resume atau checkpoint proses yang gagal benar-benar tidak
     mengorupkan data?
   - **Apakah ada variabel yang ditulis tapi tidak pernah dibaca?**
     Bug `last_error` di `checkpoint.py` adalah contoh nyata: ditulis
     di lima tempat, dibaca nol tempat, sehingga kegagalan checkpoint
     tidak terlihat dari mana pun

### Format temuan audit

- **Lokasi:** file dan baris
- **Kategori:** Kepatuhan Spec / Kepatuhan Architecture / Kepatuhan
  Design / Reliability / Lainnya
- **Severity:** Blocker, Major, atau Minor
- **Rujukan dokumen:** section spesifik yang dilanggar
- **Rekomendasi perbaikan**

### Yang tidak perlu diaudit

- Preferensi gaya kode subjektif yang tidak melanggar konvensi di atas
- Fitur yang sengaja belum diimplementasikan sesuai fase yang sedang
  berjalan di `docs/IMPLEMENTATION_PLAN.md`. Jangan tandai "belum ada
  fitur X" sebagai bug kalau fitur itu memang scope fase berikutnya

---

## 9. Suite Sabotage

Suite di `tools/tests/` berisi sabotage test yang **merusak berkas repo
sungguhan** lalu memulihkannya. Yang berbahaya bukan file-nya, tapi
**`finally` tidak berjalan kalau proses dibunuh**, dan `checkpoint.py`
pernah tertinggal persis seperti itu.

Karena sekarang hanya ada satu sesi, tidak ada lagi sesi lain yang bisa
tersesat oleh damage yang sudah dipulihkan. Yang tersisa adalah risiko
meninggalkan repo dalam keadaan rusak.

**Hasil audit 12 Oktober 2026, dibaca dari kode, bukan dari catatan:**

Ada 15 file sabotage. Enam di antaranya menulis berkas di dalam repo:

| File | Yang ditulis | Guard |
| --- | --- | --- |
| `branding_icon_sabotage.py` | 4 berkas ikon di `android/app/src/main/res/` | ya |
| `branding_identity_sabotage.py` | `AndroidManifest.xml`, `settings_page.dart` | ya |
| `hook_blocks_corruption_sabotage.py` | `.githooks/pre-commit` | ya |
| `test_pdf_conv_level_a_sabotage.py` | `domark/pdf_conv.py` | ya |
| `test_retune_guard_sabotage.py` | kode python produksi | ya |
| `test_text_encoding_audit_sabotage.py` | `tools/check_text_encoding.py` | **tidak** |

Sembilan lainnya tidak menulis apa pun ke dalam repo. `cek_pola_sabotage.py`
awalnya saya kira menulis `spike/kill_watch.py`, tapi docstring baris 82
nya bilang "Berkas ditulis ke temp, bukan ke repo". Saya salah, dan ini
alasan kenapa audit harus baca kode, bukan berhenti di nama variabel.

**Satu kondisi yang belum ideal.** `test_text_encoding_audit_sabotage.py`
menulis `tools/check_text_encoding.py` tanpa `_repo_guard`. Pemulihannya
memakai `shutil.copyfile` dari cadangan di `tempfile`, di dalam `finally`,
lalu memverifikasi byte pulih. Itu pola lama, bukan pola `_repo_guard`.
Belum diperbaiki, dan sebaiknya jadi pekerjaan tersendiri.

**Bug yang sudah diperbaiki.** `check_text_gate_sabotage.py:29` punya
`REPO = r"D:\2026\..."`, path absolut yang ditulis tangan. Satu-satunya
file sabotage yang begitu. Sekarang diturunkan dari `__file__`.

**Aturan menjalankan suite:**

1. `git status --short` harus kosong **sebelum** menjalankan
2. `git status --short` harus kosong **sesudah** selesai
3. Kalau ada damage yang ditemukan setelah suite, **laporkan sebagai
   kemungkinan sabotage yang gagal dipulihkan**. Jangan diperbaiki
   diam-diam, dan jangan dianggap selesai
4. Kalau suite mati di tengah jalan, periksa sebelum melapor selesai:
   - `tools/tests/_guard_probe*.tmp` - sengaja dibuat oleh
     `test_repo_pulih_sabotage.py` sebagai fixture. Ini bukan kebocoran.
     Kalau jumlahnya bertambah setelah suite selesai, itu baru kebocoran
   - enam berkas pada tabel di atas, plus `.githooks/pre-commit`
   - isi folder `tempfile` berawalan `icon_backup_` milik proses yang
     tidak selesai. Di luar repo, jadi tidak merusak apa pun

**Tiga pola di `.gitignore` sudah tidak mencerminkan kenyataan.** Dua di
antaranya, `.sabotase_cadangan/` dan `*.sabotase.*`, tidak lagi dibuat
kode mana pun; keduanya dipertahankan sebagai pagar. Yang ketiga,
`_guard_probe*.tmp`, masih aktif dan memang disengaja. Komentar di
`.gitignore` sudah diperbaiki pada 12 Oktober 2026, termasuk peringatan
bahwa nomor baris di komentar lama semuanya basi.

Jangan pakai tiga pola itu sebagai bukti sedang ada kebocoran. Dan jangan
tambah nomor baris baru di komentar mana pun tanpa membacanya dulu.

Karena risiko sisa masih ada, **jangan menjalankan suite dari tengah
pekerjaan**. Jalankan hanya di awal sesi atau di milestone penutup, saat
memang sedang memeriksa state repo.

---

## 10. Git dan GitHub

- **Jangan pernah pakai `--no-verify`** untuk melewati hook
- **Jangan push tanpa Izin user.** Checkout yang bersih dan terverifikasi
  bukan Izin push
- Kalau ada commit lama yang isinya salah, perbaiki lewat commit koreksi
  baru dengan menjelaskan kesalahannya. Jangan memakai `git rebase` atau
  `git commit --amend` pada commit yang sudah tercatat
- Issue yang sudah diperbaiki tapi belum ditutup: tutup di milestone
  penutup, dan sebutkan nomor issue-nya di laporan

---

## 11. Catatan Lokasi Project

Project ini berada di `.MobileAppProjects/DoMark/`. Folder `.codex/` dan
`.opencode/` menyimpan konfigurasi masing-masing tool. File `AGENTS.md`
ini ada di root project supaya terbaca otomatis oleh keduanya.

---

## 12. Ringkasan Satu Baris untuk Sesi Baru

```
Baca CHECKPOINT.md bagian 0a lebih dulu, kerjakan 78 lalu 77, tutup
dengan gate lalu push. Angka tanpa perintah bukan bukti.
```

