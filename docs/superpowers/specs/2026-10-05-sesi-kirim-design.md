# Spec: Sesi KIRIM

**Status:** SUPERSEDED per 12 Oktober 2026
**Tanggal:** 2026-10-05
**Untuk:** sesi ketiga, KIRIM
**Digantikan oleh:** satu sesi di `AGENTS.md` bagian 0 dan bagian 5

Proyek tidak lagi memakai tiga sesi. Tidak ada lagi sesi terpisah yang
menangani branch, push, PR, dan issue; kewajiban itu pindah ke milestone
penutup di `AGENTS.md` bagian 5.

Spec ini **tidak dihapus** karena `docs/IMPLEMENTATION_PLAN.md` masih
merujukinya di beberapa tempat. Jangan dipakai sebagai panduan kerja
aktif. Baca `AGENTS.md` untuk aturan yang berlaku sekarang.

Batas wewenang lengkap ada di bagian 2.

---

## 1. TUJUAN

Sesi ketiga bernama **KIRIM**.

Selama ini satu sesi melakukan dua hal sekaligus: mengerjakan, lalu
mengirim. Akibatnya tidak ada gerbang review di mana pun. Laporan dan
push datang dalam satu langkah, jadi tidak pernah ada tempat di mana
seseorang bisa berhenti dan berkata "ini belum siap masuk GitHub"
tanpa membatalkan pekerjaan yang sudah selesai.

KIRIM memisahkan keduanya. Sesi yang mengerjakan tidak pernah menyentuh
riwayat yang sudah dibagikan. Sesi yang mengirim tidak pernah menulis
kode produksi. Di antaranya ada satu baris yang perlu diperiksa sebelum
ada yang dikirim:

```
PR: ya
```

atau

```
PR: tidak - bagian dari tema <nama tema>
```

Harapan yang diuji: ada tempat di mana klaim yang belum terukur
terlihat sebelum masuk GitHub, bukan sesudah.

---

## 2. BATAS

| | boleh | tidak boleh |
| --- | --- | --- |
| **KILANG** | `git status`, `git diff`, `git add`, `git commit` (lokal) | `branch`, `push`, `merge`, `tag`, `reset`, `rebase`, `checkout`, `stash` |
| **KIRIM** | semua git + `gh` CLI | menulis kode produksi |
| **GERBANG** | membaca, menyusun instruksi | - |

### 2.1 Commit lokal adalah batas serah-terima

Alasannya ditulis, bukan hanya aturannya, karena aturan tanpa alasan
akan dilanggar pada saat yang paling repot.

Tanpa batas serah-terima yang jelas, `main` lokal menjadi tempat dua
hal bercampur: pekerjaan yang selesai dan pekerjaan yang belum selesai.
Setelah itu tidak ada yang bisa membedakan keduanya. `git log` tidak
membedakan karena keduanya commit. `git status` tidak membantu karena
keduanya bersih. Yang tersisa hanya menebak, dan menebak apakah sebuah
perubahan sudah selesai adalah tebakan yang paling mahal di repo ini.

Batas "sampai commit lokal" menyelesaikan itu. Setelah `git commit`,
pekerjaannya selesai: seluruh isinya sudah tercatat, sudah diuji, dan
memang disengaja. Tidak ada yang bisa tersesut di tengah jalan. Yang
belum selesai masih terlihat sebagai apa adanya.

### 2.2 KILANG tetap boleh `git diff`

Kalau KILANG tidak boleh membaca `git diff`, dia tidak bisa
memverifikasi pekerjaannya sendiri.

Ini bukan kemampuan yang tidak penting; ini kemampuan dasar. Tanpa
`git diff`, KILANG hanya bisa melaporkan "saya sudah mengubah X" tanpa
bisa menunjukkan apa persis yang berubah. Laporan tanpa bukti diff
adalah klaim. `git diff` adalah alat yang memberitahu ada perubahan
tak sengaja: variabel yang tidak dideklarasikan, baris yang hilang,
import yang tertinggal. Melarangnya membuat KILANG buta pada bagian
pekerjaannya yang paling rawan salah.

Jadi `git diff` dan `git status` tetap boleh. Yang dilarang adalah
segera yang mengubah sejarah atau mempublikasikannya.

### 2.3 KIRIM tidak boleh menulis kode produksi

Kalau KIRIM boleh memperbaiki kodenya sendiri saat membuka PR, batas
review jadi tidak berarti. KIRIM akan mengirim perubahan yang tidak
pernah ada di commit mana pun, jadi tidak ada yang bisa mereviewnya
sebagai perubahan.

Isi PR harus persis yang sudah di-commit. Kalau ada yang salah, KILANG
yang memperbaikinya, dengan test, dengan commit baru. KIRIM menolak,
bukan ikut memperbaiki.

---

## 3. ALUR

```
KILANG: satu tugas -> test hijau -> commit LOKAL -> laporan
        dengan satu baris:  PR: ya   |   PR: tidak - bagian dari tema X
                             |
                             v
        (hanya kalau "PR: ya")
KIRIM:  branch di state sekarang -> reset main ke origin/main
        -> push -> buka PR
                             |
                             v
        USER: review dan merge sendiri di GitHub
                             |
                             v
KIRIM:  sync main setelah merge -> tutup issue yang relevan
```

### 3.1 Aturan yang tidak bisa dilanggar

**Kalau commit dari tema berbeda tercampur, KIRIM melaporkan lalu BERHENTI.**

KIRIM tidak memisahkannya sendiri. Pemisahan berarti cherry-pick atau
rebase, dan keduanya menghapus konteks commit: message, urutan, dan
alasan perubahan itu dibuat bersama. Commit yang dipisah terlihat
benar secara formal dan salah secara makna. Setiap commit perlu dibaca
bersama commit sebelumnya supaya bisa dimengerti; kalau dipisah,
commit itu berdiri sendiri tanpa penjelasan yang membuatnya.

Melaporkan lalu berhenti lebih lambat dan lebih buruk. Commit yang
bercampur bisa dirapikan manual dalam satu menit. Commit yang sudah
di-pick dengan message yang kehilangan konteks tidak bisa dipulihkan.

### 3.2 Gerbang teks korup: KIRIM tidak boleh membuka PR tanpa dia

Sebelum membuka PR, KIRIM menjalankan gerbang ini pada **setiap berkas
yang disentuh commit itu**:

```
python tools/check_text_gate.py <berkas>
```

Kalau keluarannya bukan 0, **KIRIM tidak membuka PR** dan melaporkannya
sebagai temuan, bukan membuka PR dengan catatan.

Alasannya bukan formalitas. Spec ini sendiri - dokumen yang sedang Anda
baca - sempat membawa 4 baris CJK dan 2 kata korup. Semuanya saya
temukan karena saya membacanya. Pemeriksaan yang bergantung pada
ketelitian pembaca akan lolos pada PR pertama yang tidak dibaca, dan
itulah syarat yang harus dipenuhi sebelum KIRIM boleh ada.

Gerbang ini menangkap kata Latin yang korup, yang buta bagi audit
karakter non-Latin yang sudah ada.

**Batas gerbang ini dinyatakan terbuka, dan batasnya ikut ke dalam
laporan PR:** daftar kelas 1 berisi 7 kesaksian, bukan kamus. Gerbang
menangkap **yang pernah terjadi**, bukan yang mungkin terjadi. Dan kata
korup yang menempel ke kata lain di sebelah kirinya akan lolos. Kalau
PR ini dibaca orang, batas itu yang perlu diketahui lebih dahulu.

Dua pendekatan lain sudah diuji dan dibuang karena gagal terukur.
Kata yang muncul sekali memberi 2.114 kandidat (diukur 6 Okt 2026);
jarak edit ke kata yang sering dipakai memberi 715 dari 2.083 kata dengan
false positive 34,3%.
Sisanya kata sah: `compiler` ke `compile`, `dibanggil` ke `dipanggil`,
`vector` ke `vektor`. Gerbang dengan ratusan false positive akan diisi
allowlist sampai allowlist jadi lebih besar dari daftar temuannya, dan
setelah itu ia berhenti memeriksa apa pun sambil tetap terlihat hijau -
lebih berbahaya dari tidak ada gerbang, karena memberi rasa aman yang
tidak ia miliki.

### 3.3 Bentuk laporan KILANG

Format yang berlaku tidak berubah, lengkap di `AGENTS.md`:
`STATUS` / `HASIL` / `KEPUTUSAN TEKNIS BARU` / `BLOCKER` / `NEXT`.

Yang baru adalah satu baris tambahan di `NEXT`. Baris itu satu-satunya
sinyal bagi KIRIM. Tanpa itu, KIRIM tidak diberi tahu harus bekerja
atau tidak.

---

## 4. BACKFILL ISSUES

Issue dibuat dari temuan yang **sudah tertulis** di dokumen repo, bukan
dari ingatan atau tebakan.

### 4.1 Syarat wajib

Tiap issue wajib memuat tiga hal:

1. **Temuan** - apa yang diketahui
2. **Angkanya** - angka yang mendasarinya, dan tempat angka itu diukur
3. **Rujukan `file:section`** - titik persis di dokumen yang mendukungnya

Kalau referensi tidak ditemukan, **issue tidak dibuat**. Bukan dibuat
dengan isi karangan, bukan dengan "kirain begitu", bukan dengan
rujukan yang dibuat-buat agar kelihatan punya dasar.

Alasannya: issue dengan rujukan palsu lebih buruk daripada tidak ada
issue. Issue palsu membuat orang percaya sudah ada bukti, lalu tidak
ada yang mencari buktinya lagi, dan bukti itu memang tidak pernah ada.
Issue yang benar-benar hilang masih mungkin ditulis ulang.

### 4.2 Verifikasi dulu, tulis kemudian

Sebelum issue ditulis, rujukan diverifikasi ke dokumen. Kalau ternyata
sudah tertutup, misalnya sudah masuk di plan sebagai keputusan final,
issue tidak dibuat.

Issue untuk sesuatu yang sudah selesai bukan pengingat; itu membingungkan
pembaca dan membuang waktu.

### 4.3 Kandidat - belum diverifikasi

Daftar di bawah ini **bukan** issue yang dijanjikan. Semuanya harus
lewat langkah 4.1 dan 4.2 lebih dulu, dan bisa gugur seluruhnya.

| kandidat | yang harus diverifikasi |
| --- | --- |
| N provisional | apakah plan sudah menandai N sebagai final |
| pita mati 40-80 | apakah pita mati masih jadi keputusan terbuka |
| `// 16` menunggu N | apakah masih relevan |
| dua temuan DOCX | apakah keduanya tertulis di dokumen |
| granularity PPTX | apakah sudah diputuskan |
| reopen PPTX | apakah sudah diputuskan |
| 2.114 kandidat (diukur 6 Okt 2026) | apakah inventarisinya sudah ada di repo |

Angka kandidat itu **bergerak mengikuti isi repo**, jadi tidak boleh
dikutip tanpa tanggal. `scan_text_corruption.py` menyebut sebuah kata
sebagai kandidat kalau muncul paling banyak sekali di seluruh berkas
tracked, dan sumber berkasnya `git ls-files` - sehingga menambah berkas
tracked menaikkan angkanya, dan mengurangi juga bisa menurunkan. Kalau
bertemu angka berbeda di dokumen lain, ukur ulang dengan
`python tools/scan_text_corruption.py` dan pakai hasilnya.

### 4.3a Keadaan repo GitHub saat ini

Diverifikasi dengan `gh` yang sudah terautentikasi ke
`alfzilham/DoMark-Mobile`:

```
gh pr list     -> 0 PR
gh issue list  -> 0 issue
branch         -> main
remote         -> https://github.com/alfzilham/DoMark-Mobile
```

Kedua kuadran kosong itu **diverifikasi ada**, bukan gagal dibuat.
Yang berbeda adalah sekarang kita tahu isinya kosong karena memang belum
ada, bukan karena perintahnya gagal dan hasilnya tidak terlihat.

Konsekuensi untuk bagian 4: daftar kandidat di 4.3 adalah seluruh isi
kuadran issue yang akan diisi. Kalau suatu saat `gh issue list`
menampilkan isi, daftar itu sudah usang dan harus dibaca ulang.

### 4.4 Issue N-provisional dibuat setelah pengukuran selesai

Ini dicatat eksplisit karena mudah terbalik.

Issue "N untuk PPTX masih provisional" **tidak boleh dibuat sekarang**
saat pengukurannya sedang berjalan. Kalau dibuat sekarang, isinya akan
basi: begitu pengukuran selesai, angkanya berubah, dan issue yang sudah
ada di GitHub menjadi salah. Lebih buruk, ia terlihat seperti catatan
final padahal sudah usang.

Urutan yang benar:

```
selesaikan pengukuran -> tulis temuannya di plan -> baru buat issue
```

Isi issue harus menunjuk ke angka yang sudah final di plan, bukan ke
angka yang sedang diukur.

---

## 5. LAMPIRAN - empat keputusan yang sudah disetujui

### 5.1 Branch

```
<scope>/<deskripsi>
```

`scope` sama persis dengan scope commit. Daftar yang berlaku:

```
checkpoint  pptx  docx  pdf  pipeline  tools  docs  spike
```

Scope yang sama untuk branch dan commit bukan hal yang sepele. Kalau
branch bernama `fix/apa-adanya` sementara commit-nya `checkpoint(...)`,
sudah ada satu tempat di mana keterangan tentang apa yang sebenarnya
berubah tidak cocok lagi. Scope yang sama membuat keduanya bisa dibaca
bersama tanpa perlu menerjemahkan.

### 5.2 Template PR

Lima bagian, urutan tetap:

```markdown
## Temuan
## Yang berubah
## Bukti
## BELUM terbukti
## Tidak disentuh
```

**Dua bagian terakhir adalah inti.**

- **BELUM terbukti** - apa yang diklaim tapi belum diukur, dan apa yang
  akan mengukurnya. Ini mencegah klaim yang belum terukur hilang begitu
  masuk GitHub: yang tidak disebut di sini akan hilang, karena yang
  tersisa nanti hanya bagian yang terlihat rapi.
- **Tidak disentuh** - apa yang sengaja tidak diubah, walau terlihat
  perlu. Tanpa bagian ini pembaca tidak bisa membedakan "sengaja
  tidak disentuh" dari "terlupa", dan tidak ada yang bisa memeriksa
  scope tanpa membaca `git diff` penuh.

Dua bagian ini sering dihapus karena isinya tidak terlihat menarik bagi
yang sudah tahu jawabannya. Justru keduanya yang membuat PR bisa
ditinjau tanpa menjalankan ulang semua pengukuran.

### 5.3 Label

```
area:<scope>          selalu, scope sama seperti commit dan branch
perlu:device          kalau verifikasinya butuh perangkat fisik
perlu:user            kalau butuh keputusan atau tindakan user
```

**Tidak ada label prioritas.**

Alasannya: tidak ada yang menriage. Label prioritas pada repo dengan
satu orang adalah field yang tidak pernah dibaca dan tidak pernah diisi.
Yang benar-benar dipakai orang, bukan yang field-nya lengkap.

### 5.4 Proteksi `main`: TIDAK TERSEDIA DI SINI

Ini keadaan nyata, bukan permintaan:

```
$ gh api repos/alfzilham/DoMark-Mobile/branches/main/protection
gh: Upgrade to GitHub Pro or make this repository public to enable this
feature. (HTTP 403)
```

Repo privat, akun free. GitHub mengunci branch protection untuk
kombinasi itu: fiturnya di balik paywall, bukan token yang kurang dan
bukan izin yang kurang. Tidak bisa diselesaikan dari sisi klien.

Jadi **`require pull request` tidak diaktifkan**, dan spec ini tidak
berlainan sendiri soal itu. Yang menggantikannya:

**Gerbang PR adalah KONVENSI TERTULIS, bukan constraint teknis.**
Tidak ada yang membuat GitHub menolak push ke `main`. Yang menahan
KILANG adalah aturan di `AGENTS.md`: `push` termasuk tindakan KIRIM,
dan KIRIM tidak berjalan di tengah sesi eksekusi.

Aturan yang bisa dilanggar tanpa sistem yang menolak adalah aturan, dan
harus diperlakukan seperti itu. Ekspektasi yang salah tentang kekuatan
sebuah aturan lebih berbahaya daripada tidak punya aturan, karena orang
berhenti memeriksanya karena merasa sudah dijaga.

**Usulan pre-commit hook - MENUNGGU PERSETUJUAN USER.**
Belum diimplementasikan. Kalau nanti disetujui, hook-nya memanggil gate
teks korup dan menolak commit yang tidak bersih. Yang perlu diputuskan
lebih dulu:

  - apakah pre-commit cukup, atau perlu pre-push untuk gerbang PR
  - toleransi `--no-verify`, karena kalau ada, hook bisa dilewati
  - apa yang dilakukan kalau gate keluar 2 (cakupan tidak jelas):
    blok, atau lewati dengan catatan

---

## 6. YANG BELUM SELESAI

- [ ] Template PR belum dibuat sebagai file `.github/`. Spec ini
      menetapkan isinya; pembuatan file belum dilakukan.
- [ ] Label `area:*`, `perlu:device`, `perlu:user` belum dibuat di repo.
- [ ] Proteksi `main` belum diverifikasi di setelan repo. Spec ini
      menetapkan apa yang harusnya; keadaan sebenarnya belum dibaca.
- [ ] Backfill issue belum diverifikasi, lihat 4.3. Tidak ada issue
      yang dibuat berdasarkan spec ini saja.