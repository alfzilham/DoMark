# Handoff untuk Mobile Developer Agent

**Tanggal:** 2026-12-24
**Sumber desain:** https://claude.ai/artifact/3cQg5YwggvMa1nSH33Rtoh (disetujui 2026-12-21, pribadi; minta akses ke pemilik).
Board aplikasi bernama `project/app-{p|t}-{layar}-{light|dark}.dc.html`. `p` = ponsel 390 x 844, `t` = tablet 834 x 1194.

## 1. Pekerjaan yang memblokir rilis

1. **Cadangan Android** (#192). Keputusan pemilik: dokumen yang diimpor dan hasil konversi tidak ikut cadangan Android dan tidak pindah ke ponsel baru. `backup_rules.xml` dan `data_extraction_rules.xml` saat ini hanya mengecualikan database, kunci, dan chaquopy. Kebijakan Privasi di situs sudah ditulis untuk perilaku baru dan **tidak boleh dipublikasikan sebelum perubahan ini merged**.
2. **Batas 5 file per hari dan 15 MB** (#193). Situs dan desain sudah memakai nilai ini; kode masih 2 file, 10 MB, dan gerbang Premium 50 MiB.

## 2. Token warna

| Token | Terang | Gelap | Kegunaan |
|---|---|---|---|
| bg | #F3EBE0 | #112E23 | latar layar |
| sf | #FCFAF3 | #19392E | kartu, nav |
| sf2 | #EDE3D1 | #224739 | isian pasif, jalur progres |
| line | #E2D6C0 | #2E5546 | garis |
| edge | #8C8069 | #6F9A87 | batas kontrol dan input |
| t | #12291F | #F3EBE0 | teks utama |
| t2 | #4F6156 | #B5C6BA | teks sekunder |
| p | #16473A | #E8B44F | tombol utama, FAB, pilihan aktif |
| op | #FBF7EC | #14332A | teks di atas p |
| link | #16473A | #EFC56E | tautan |
| gold | #E8B44F | #E8B44F | aksen, segmen kuota |
| ongold | #14332A | #14332A | teks di atas gold |
| terra | #9C4526 | #EC9A76 | aksen PPTX, placeholder |
| terrasoft | #F6E0D4 | #4A3226 | latar ikon PPTX |
| soft | #E2EBDD | #27503F | latar ikon netral |
| goldsoft | #FAEDCC | #40422A | kartu tips, latar ikon XLSX |
| hero1 ke hero2 | #1B5142 ke #12352A | #245C49 ke #1A4536 | gradien kartu utama (150 derajat) |
| onhero / onhero2 | #F8F2E7 / #C6D6CA | #F8F2E7 / #C6D6CA | teks di atas hero |
| err / errsoft | #A33A22 / #F8E0D8 | #FFA58C / #472C24 | error |
| scrim | rgba(9,28,21,.56) | rgba(3,14,10,.68) | belakang dialog |

`test/views/design_contrast_test.dart` harus diperbarui ke token ini.

## 3. Tipografi

- Space Grotesk 400, 500, 700 untuk UI. Instrument Serif italic untuk tagline dan judul kartu tips. JetBrains Mono 13 sampai 14 untuk Markdown.
- Font harus dibundel (aplikasi tanpa izin internet). Lisensi OFL dicantumkan.
- Ukuran: judul tab 27/700; judul halaman dengan tombol kembali 21/700; judul onboarding 32/700; isi 15/500; label 13/700; caption 12 sampai 12.5/500.

## 4. Jarak dan bentuk

- Padding layar 20 (onboarding 24 sampai 28). Jarak antar blok 10 sampai 14.
- Radius: hero 30 (26 bila ringkas), kartu 24, baris daftar 22, tile ikon 34% dari sisi, tombol dan chip pil, sheet 32 di sudut atas, dialog 30.
- Tinggi: tombol 52 (aksi bawah 56), input 54, baris daftar minimal 72, app bar 68, FAB 64 dengan tepi 5 warna bg.
- Target sentuh minimal 48 x 48 dp. Chip di desain tingginya 40; perbesar area sentuhnya.
- Ikon Lucide, garis 2 (nav aktif 2.3, tidak aktif 1.8).
- Logo: `web/public/brand/mark-light.png` dan `mark-dark.png` (dipangkas dari berkas logo pemilik). Kartu hijau selalu memakai mark gelap.

## 5. Komponen

| Komponen | Isi |
|---|---|
| Kartu hero | gradien hijau, dua cincin emas samar di kanan atas |
| Segmen kuota | 5 batang; terisi = gold, kosong = putih 20% |
| Donut progres | cincin conic gold di atas sf2, persen di tengah, "halaman n / total" |
| Tile format | DOCX = p/op, PPTX = terrasoft/terra, XLSX = goldsoft/t, PDF = soft/t |
| Baris daftar | tile 46, nama 1 baris dengan elipsis, keterangan, aksi di kanan |
| Pil status | Siap/Berhasil = soft dengan centang; Terlalu besar/Gagal = errsoft dengan ikon |
| Bottom nav (ponsel) | 4 tab: Beranda, Riwayat, Editor, Pengaturan; FAB konversi di tengah; tab aktif berlatar goldsoft |
| Rail (tablet) | lebar 104 di kiri: mark, FAB, 4 tab; radius kanan 32 |
| Sheet / dialog | ponsel: sheet bawah; tablet: dialog tengah maksimal 460 |
| Kartu tips | goldsoft, ikon bulat gold, judul serif italic |

## 6. Layar dan status

Onboarding: splash, tur, nama, peran, batas pemakaian.
Konversi: beranda, lanjutkan konversi, menu samping, konfirmasi satu file, banyak file, ditolak di atas 15 MB, dialog sheet tersembunyi, progres, hasil, hasil banyak file, gagal.
Hasil: pratinjau rapi, mentah, tidak tersedia, editor kosong, editor.
Riwayat: daftar, kosong, filter tanpa hasil, mode pilih, dialog hapus, detail, gabungkan.
Lainnya: pengaturan, tentang, bantuan, privasi, ketentuan.
Error: kuota habis, terkunci, rusak, PDF pindaian, XLS.

## 7. Perilaku tablet

- Rail menggantikan bottom nav.
- Beranda dua kolom: kiri kuota, tombol banyak file, tips; kanan kartu lanjutkan dan riwayat terbaru; di bawahnya format.
- Riwayat: daftar 370 di kiri, pratinjau di kanan (juga saat dialog hapus).
- Pengaturan dua kolom; Bantuan, Privasi, dan Tentang ada di sana. Di ponsel ketiganya lewat menu samping.
- Konten form dan hasil dibatasi 440 sampai 700 dan diletakkan di tengah.

## 8. Selisih desain dengan kode saat ini

Diperiksa di kode pada 2026-12-24. Situs hanya menulis perilaku yang sudah ada.

| Di desain | Di kode sekarang | Tindakan |
|---|---|---|
| Toggle "Wikilink untuk gambar" (konfirmasi, pengaturan) | tidak ada (ada di SPEC) | buat, lalu tambahkan lagi ke dokumentasi dan demo web |
| "Hapus semua riwayat" | tidak ada (ada di SPEC) | sama |
| Ikon tempat sampah di baris riwayat | hapus lewat geser | tambahkan ikon atau pertahankan geser |
| Chip format tanpa "Gabungan" | filter "Gabungan" ada | tambahkan chip Gabungan |
| Pengaturan tanpa "Ulangi onboarding" | ada | pertahankan |
| Bantuan, Privasi, Tentang | item menu "segera hadir" | buat layarnya; teks legal mengikuti `web/src/content/legal/` |
| Layar onboarding "Batas pemakaian" | tidak ada | tambahan desain |

Halaman langganan dan sheet Premium tidak didesain (D-11): hapus.
Melanjutkan konversi hanya PDF dan PPTX (`CHECKPOINT_CAPABLE`), sedangkan `docs/SPEC.md` juga menyebut DOCX. Mohon diputuskan.

## 9. Pemeriksaan penerima

`flutter analyze`, `flutter test`, tes Python, tangkapan layar ponsel dan tablet di kedua tema, TalkBack, skala teks 1.3 dan 1.5, dan uji cadangan di perangkat nyata.
