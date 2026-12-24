# Audit kesetiaan konverter (#144)

Fixture sintetis, dijalankan di komputer lewat `pytests/fidelity_audit_test.py`
(mesin Python yang sama dengan aplikasi). Belum diulang per kasus di perangkat.
Perilaku mapping hanya diubah untuk kelompok A.

## Ringkasan

| Format | Lulus | Gagal |
| --- | --- | --- |
| DOCX | 22 | 5 |
| PPTX | 6 | 6 |
| XLSX | 13 | 3 |
| PDF | 11 | 5 |
| Lintas | 4 | 0 |
| Total | 56 | 19 |

## A. Melanggar SPEC atau merusak keluaran

Sudah diperbaiki sebelum v0.1.0: page break di paragraf tersendiri, section break,
sel gabungan DOCX yang tertulis dua kali, dan baris baru di sel XLSX yang memecah tabel.

## B. Isi hilang tanpa pemberitahuan

| Kasus | Temuan |
| --- | --- |
| DOCX.equation | Persamaan hilang tanpa catatan. |
| DOCX.tracked_insert | Teks sisipan (track changes belum diterima) hilang. |
| DOCX.content_control | Isi content control tingkat blok hilang. |
| DOCX.field | Hasil field sederhana (fldSimple) hilang; field kompleks lulus. |
| DOCX.comment | Komentar hilang tanpa catatan. |
| PPTX.group | Teks di dalam grup hilang. |
| PPTX.chart | Chart hilang tanpa catatan. |
| PPTX.notes | Catatan pembicara hilang. |
| PPTX.hyperlink | Alamat tautan hilang, teksnya tetap. |
| PDF.link | Alamat tautan hilang, teksnya tetap. |
| PDF.annotation | Isi komentar PDF hilang. |

## C. Isi ikut padahal tidak diharapkan

| Kasus | Temuan |
| --- | --- |
| PPTX.hidden_slide | Slide tersembunyi ikut diekspor tanpa tanda (XLSX meminta persetujuan). |
| PDF.unused_image | Gambar di resources yang tidak pernah digambar ikut diekstrak. |

## D. Keterbatasan: isi ada, bentuk tidak dipertahankan (SPEC tidak menjanjikan)

| Kasus | Temuan |
| --- | --- |
| PPTX.bullets | Teks ada, struktur daftar tidak. |
| XLSX.date | Nilai benar, ditulis 2026-03-09T00:00:00. |
| XLSX.percent | Ditulis 0.25, bukan 25%. |
| XLSX.currency | Format Rp tidak ikut. |
| PDF.columns_interleaved | Urutan ikut content stream; kolom bisa berselang. |
| PDF.table_structure | Teks ada, bukan tabel. |

## Lulus

| Kasus | Yang diperiksa |
| --- | --- |
| DOCX.order | Urutan paragraf |
| DOCX.heading_style | Heading dari style resmi |
| DOCX.heading_size | Heading dari ukuran font tanpa style |
| DOCX.bold_italic | Tebal dan miring |
| DOCX.underline | Garis bawah: teks tetap ada |
| DOCX.hyperlink | Tautan eksternal |
| DOCX.internal_link | Tautan TOC ke bookmark |
| DOCX.nested_list | Daftar bertingkat |
| DOCX.table | Tabel |
| DOCX.merged_cells | Sel gabungan tidak menggandakan isi |
| DOCX.image_paragraph | Gambar di paragraf |
| DOCX.image_cell | Gambar di sel tabel |
| DOCX.page_break | Page break eksplisit |
| DOCX.page_break_alone | Page break di paragraf tersendiri (Ctrl+Enter) |
| DOCX.page_break_at_end | Page break di akhir dokumen tidak menyisakan pembatas |
| DOCX.merged_vertical | Sel gabungan vertikal tidak menggandakan isi |
| DOCX.section_break | Section break |
| DOCX.header_footer | Header dan footer |
| DOCX.textbox | Teks di text box |
| DOCX.tracked_delete | Tracked change: hapusan tidak ikut |
| DOCX.complex_field | Hasil field kompleks (fldChar) |
| DOCX.escaping | Karakter Markdown di teks |
| PPTX.order_titles | Urutan slide dan judul |
| PPTX.empty_slide | Slide kosong tetap bernomor |
| PPTX.formatting | Tebal dan miring |
| PPTX.table | Tabel |
| PPTX.autoshape | Teks di shape |
| PPTX.image | Gambar |
| XLSX.sheets | Urutan dan nama sheet |
| XLSX.gaps | Baris dan kolom kosong di tengah |
| XLSX.merged | Sel gabungan: nilai kiri atas |
| XLSX.escaping | Pipa dan baris baru di sel |
| XLSX.hyperlink | Tautan sel |
| XLSX.image | Gambar |
| XLSX.row_limit | Batas 5.000 baris diberi peringatan |
| XLSX.col_limit | Batas 60 kolom diberi peringatan |
| XLSX.xls | XLS lama ditolak |
| XLSX.hidden_sheet | Sheet tersembunyi tidak ikut tanpa persetujuan |
| XLSX.formula | Rumus ditampilkan, cache kosong dinyatakan |
| XLSX.comment | Komentar sel |
| XLSX.chart | Chart diringkas dengan datanya |
| PDF.pages | Urutan halaman dan pembatas |
| PDF.blank_page | Halaman kosong tetap terhitung |
| PDF.columns_stream | Dua kolom, urutan stream per kolom |
| PDF.size_heading | Heading dari ukuran font |
| PDF.outline | Heading dari outline |
| PDF.rotated | Halaman diputar |
| PDF.table_text | Tabel: teks dan urutan dipertahankan |
| PDF.image | Gambar raster |
| PDF.scan | PDF tanpa teks tidak dilaporkan berhasil kosong |
| PDF.encrypted | PDF berpassword ditolak |
| PDF.corrupt | PDF rusak ditolak |
| Lintas.corrupt_office | DOCX/PPTX/XLSX rusak ditolak |
| Lintas.zip_links | Isi ZIP cocok dengan tautan |
| Lintas.deterministic | Output sama untuk input sama |
| Lintas.name_collision | Nama file sama tidak menimpa hasil |

## Belum diuji

| Format | Isi |
| --- | --- |
| DOCX | Footnote/endnote |
| DOCX | SmartArt |
| DOCX | Ukuran/alignment (tidak diekspor menurut SPEC) |
| PDF | Form field terisi |
| PDF | Grafis vektor |
| PDF | Font tertanam/CID non-Latin |
| PPTX | Transisi dan animasi |
| PPTX | SmartArt |
| PPTX | Sel tabel gabungan |
| XLSX | Shape/text box |
| DOCX | Chart |
| DOCX | Page break di sel tabel, tabel bersarang |
| XLSX | File terenkripsi asli |
| Lintas | Perangkat fisik per kasus |
| Semua | Fixture error lain di luar yang tercantum |
