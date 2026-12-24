import type { Locale } from '../i18n';

/** Short notes taken from CHANGELOG.md. Add a release here when CHANGELOG.md gets one. */
export interface Entry {
  version: string | null; // null = unreleased
  date: string | null; // YYYY-MM-DD
  notes: Record<Locale, string[]>;
}

export const changelog: Entry[] = [
  { version: 'v0.1.0', date: '2026-12-24', notes: {
    id: ['Penomoran versi dimulai ulang dari 0.1.0. Bisa menimpa 1.1.2 tanpa menghapus aplikasi.', 'Alamat unduh tetap: domark.xyz/apk.', 'Perbaikan konversi: page break dan section break DOCX, sel gabungan DOCX, dan baris baru di sel XLSX.', 'Persamaan, komentar, catatan kaki, catatan pembicara, chart, tautan, dan isian formulir kini ikut dikonversi.'],
    en: ['Version numbering restarts at 0.1.0. It installs over 1.1.2 without removing the app.', 'Stable download address: domark.xyz/apk.', 'Conversion fixes: DOCX page and section breaks, DOCX merged cells and line breaks in XLSX cells.', 'Equations, comments, footnotes, speaker notes, charts, links and form fields are now converted.'] } },
  { version: 'v1.1.2', date: '2026-12-24', notes: {
    id: ['Konversi CSV.', 'Toggle wikilink, batalkan konversi, hapus satu file dari daftar, hapus semua riwayat, dan ubah profil.', 'Privasi dan Ketentuan dalam bentuk final.'],
    en: ['CSV conversion.', 'Wikilink toggle, cancel a conversion, remove a file from the list, delete all history and edit profile.', 'Final Privacy Policy and Terms.'] } },
  { version: 'v1.1.1', date: '2026-12-24', notes: {
    id: ['Tampilan aplikasi dibangun ulang mengikuti desain baru.', 'Output Markdown tidak lagi memuat komentar DoMark.'],
    en: ['The app screens were rebuilt to the new design.', 'Markdown output no longer contains DoMark comments.'] } },
  { version: 'v1.1.0', date: '2026-12-24', notes: {
    id: ['Aplikasi menerapkan batas 5 file per hari dan 15 MB per file.', 'Dokumen dan hasil dikecualikan dari cadangan Android.'],
    en: ['The app applies the limit of 5 files per day and 15 MB per file.', 'Documents and results are excluded from Android backup.'] } },
  { version: 'v1.0.9', date: '2026-12-24', notes: {
    id: ['DoMark menjadi proyek sumber terbuka dengan lisensi Apache-2.0.', 'Situs web dibangun ulang dengan desain baru.', 'APK bertanda tangan akan dibagikan lewat GitHub Releases.', 'Semua fitur terbuka untuk semua orang, dengan batas 5 file per hari dan 15 MB per file. Kode aplikasi belum menerapkan batas baru ini.'],
    en: ['DoMark is now an open source project under the Apache-2.0 license.', 'The website was rebuilt with a new design.', 'A signed APK will be shared through GitHub Releases.', 'All features are open to everyone, with a limit of 5 files per day and 15 MB per file. The app code does not apply the new limit yet.'] } },
  { version: 'v1.0.8', date: '2026-11-15', notes: {
    id: ['Kode disusun ulang menjadi model, layanan, kontroler, dan tampilan tanpa mengubah perilaku aplikasi.'],
    en: ['The code was reorganized into models, services, controllers and views without changing how the app behaves.'] } },
  { version: 'v1.0.7', date: '2026-11-14', notes: {
    id: ['Konversi XLSX meminta konfirmasi sebelum mengekspor sheet tersembunyi.', 'Langkah awal penyusunan ulang kode aplikasi.'],
    en: ['XLSX conversion asks for confirmation before exporting hidden sheets.', 'First steps of the app code reorganization.'] } },
  { version: 'v1.0.6', date: '2026-10-31', notes: {
    id: ['Lembar detail bisa digulir pada ukuran teks besar.', 'Penanganan PDF terkunci dan rusak diperluas.'],
    en: ['The detail sheet can be scrolled at large text sizes.', 'Handling of locked and damaged PDFs was extended.'] } },
  { version: 'v1.0.5', date: '2026-10-30', notes: {
    id: ['Kunci basis data riwayat dilindungi Android Keystore.', 'Semantik aksesibilitas tab navigasi diperbaiki.'],
    en: ['The history database key is protected by Android Keystore.', 'Accessibility semantics of the navigation tabs were fixed.'] } },
  { version: 'v1.0.4', date: '2026-10-29', notes: {
    id: ['Gabung File diuji di perangkat: urutan dokumen, judul, daftar isi, dan gambar.', 'Audit aksesibilitas awal dan perbaikan peringatan analisis statis.'],
    en: ['Merge files was tested on a device: document order, title, table of contents and images.', 'A first accessibility audit and fixes for static analysis warnings.'] } },
  { version: 'v1.0.3', date: '2026-10-29', notes: {
    id: ['Logo, ikon, dan warna tema diperbarui.', 'Gambar hasil konversi tampil benar di pratinjau.'],
    en: ['Logo, icons and theme colors were updated.', 'Converted images now show correctly in the preview.'] } },
  { version: 'v1.0.2', date: '2026-10-28', notes: {
    id: ['Posisi kursor di editor diperbaiki.', 'Isi halaman PDF berbookmark diekstrak lebih tepat.'],
    en: ['The cursor position in the editor was fixed.', 'Content of bookmarked PDF pages is extracted more accurately.'] } },
  { version: 'v1.0.1', date: '2026-10-26', notes: {
    id: ['Perubahan di editor tersimpan setelah berpindah halaman dan memulai ulang aplikasi.'],
    en: ['Editor changes persist after navigating away and restarting the app.'] } },
  { version: 'v1.0.0', date: '2026-10-26', notes: {
    id: ['Pratinjau Markdown dan editor dengan simpan otomatis.', 'Menggabungkan hasil dari Riwayat.', 'Konversi beberapa dokumen berurutan.'],
    en: ['Markdown preview and an editor with autosave.', 'Merging results from History.', 'Converting several documents in sequence.'] } },
];
