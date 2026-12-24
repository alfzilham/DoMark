# Kesetiaan konverter

Diaudit dengan fixture sintetis lewat `pytests/fidelity_audit_test.py` (mesin Python yang
sama dengan aplikasi). Diperbarui untuk #249 dan #250.

| Format | Lulus | Keterbatasan |
| --- | --- | --- |
| DOCX | 33 | 0 |
| PPTX | 15 | 0 |
| XLSX | 18 | 0 |
| PDF | 17 | 2 |
| Lintas | 4 | 0 |
| Total | 87 | 2 |

## Keterbatasan yang diketahui

- PDF: urutan teks mengikuti isi file. Halaman dua kolom bisa terbaca berselang-seling.
- PDF: tabel menjadi teks biasa, bukan tabel Markdown.
- PDF: tautan dicantumkan di akhir halaman, tidak menempel pada kata yang ditautkan.
- PDF hasil pindaian tidak didukung (tanpa OCR). Grafis vektor tidak diekspor.
- DOCX: ukuran huruf dan perataan tidak diekspor. Persamaan ditulis sebagai teks satu baris; struktur rumit (matriks) bisa kehilangan tata letaknya.
- DOCX: penulis dan waktu komentar tidak diekspor.
- PPTX: slide tersembunyi ikut diekspor dan diberi tanda, tanpa meminta konfirmasi (berbeda dengan XLSX).
- PPTX: transisi, animasi, dan tautan pada bentuk (bukan teks) tidak diekspor.
- XLSX: hanya format persen, mata uang, dan tanggal yang ditiru; format angka lain ditulis sebagai nilai mentah. Rumus tidak dihitung ulang.

## Belum diuji

- PPTX: transisi dan animasi
- Semua: pemeriksaan per kasus di perangkat fisik
- Semua: file buatan Microsoft Office asli untuk SmartArt, komentar, persamaan, dan file berpassword (yang diuji fixture sintetis)

## Kasus yang lulus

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
| DOCX.equation | Persamaan (OMML) |
| DOCX.tracked_insert | Tracked change: sisipan |
| DOCX.tracked_delete | Tracked change: hapusan tidak ikut |
| DOCX.content_control | Content control (sdt) |
| DOCX.field | Hasil field sederhana |
| DOCX.complex_field | Hasil field kompleks (fldChar) |
| DOCX.comment | Komentar dokumen: isi tidak hilang |
| DOCX.escaping | Karakter Markdown di teks |
| PPTX.order_titles | Urutan slide dan judul |
| PPTX.empty_slide | Slide kosong tetap bernomor |
| PPTX.hidden_slide | Slide tersembunyi ditandai atau dilewati |
| PPTX.formatting | Tebal dan miring |
| PPTX.bullets | Daftar bertingkat |
| PPTX.table | Tabel |
| PPTX.group | Teks di dalam grup |
| PPTX.autoshape | Teks di shape |
| PPTX.chart | Data chart |
| PPTX.image | Gambar |
| PPTX.notes | Catatan pembicara |
| PPTX.hyperlink | Tautan pada teks |
| XLSX.sheets | Urutan dan nama sheet |
| XLSX.gaps | Baris dan kolom kosong di tengah |
| XLSX.merged | Sel gabungan: nilai kiri atas |
| XLSX.date | Tanggal terbaca sebagai tanggal |
| XLSX.percent | Format persen dipertahankan |
| XLSX.currency | Format mata uang dipertahankan |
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
| PDF.link | Anotasi tautan |
| PDF.annotation | Isi anotasi/komentar |
| PDF.image | Gambar raster |
| PDF.unused_image | Gambar di resources yang tidak digambar tidak ikut diekstrak |
| PDF.scan | PDF tanpa teks tidak dilaporkan berhasil kosong |
| PDF.encrypted | PDF berpassword ditolak |
| PDF.corrupt | PDF rusak ditolak |
| DOCX.math_structure | Pecahan dan pangkat tetap terbaca |
| DOCX.footnote | Catatan kaki |
| DOCX.cell_break_nested | Page break di sel dan tabel bersarang |
| DOCX.page_break_before | Setelan page break before |
| DOCX.smartart_notice | Objek tanpa data diberi tahu |
| PPTX.soft_break | Baris baru di dalam paragraf |
| PPTX.merged_cells | Sel gabungan |
| PPTX.notes_english | Label catatan mengikuti bahasa |
| XLSX.textbox | Teks di kotak teks / shape |
| XLSX.encrypted | File Office berpassword dikenali |
| PDF.form_field | Isian formulir |
| PDF.vector | Grafis vektor tidak mengganggu teks |
| DOCX.smartart | Teks SmartArt |
| PDF.non_latin | Teks non-Latin lewat ToUnicode |
| Lintas.corrupt_office | DOCX/PPTX/XLSX rusak ditolak |
| Lintas.zip_links | Isi ZIP cocok dengan tautan |
| Lintas.deterministic | Output sama untuk input sama |
| Lintas.name_collision | Nama file sama tidak menimpa hasil |
