import type { Locale } from '../i18n';

/**
 * One entry per release published on GitHub, newest first. The page adds releases that
 * arrive later through the webhook, so this only has to be right for what is published.
 */
export interface Entry {
  version: string;
  date: string; // YYYY-MM-DD
  notes: Record<Locale, string[]>;
}

export const changelog: Entry[] = [
  { version: 'v0.1.0', date: '2026-12-24', notes: {
    id: ['Penomoran versi dimulai ulang dari 0.1.0. Bisa menimpa 1.1.2 tanpa menghapus aplikasi.', 'Alamat unduh tetap: domark.xyz/apk.', 'Perbaikan konversi: page break dan section break DOCX, sel gabungan DOCX, dan baris baru di sel XLSX.', 'Persamaan, komentar, catatan kaki, catatan pembicara, chart, tautan, dan isian formulir kini ikut dikonversi.'],
    en: ['Version numbering restarts at 0.1.0. It installs over 1.1.2 without removing the app.', 'Stable download address: domark.xyz/apk.', 'Conversion fixes: DOCX page and section breaks, DOCX merged cells and line breaks in XLSX cells.', 'Equations, comments, footnotes, speaker notes, charts, links and form fields are now converted.'] } },
];
