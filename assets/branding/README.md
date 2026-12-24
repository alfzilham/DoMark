# Aset branding DoMark

Folder `light-theme/` dan `dark-theme/` menyimpan pasangan artwork resmi agar
logo mengikuti tema perangkat. Aset dibundel lokal; tidak ada pengunduhan saat
aplikasi berjalan.

## Isi tiap folder tema

| Nama | Ukuran kanvas | Pemakaian |
|---|---:|---|
| `mark.png` | 422 x 512, transparan | Sumber logo: aplikasi, ikon Android, lockup |
| `lockup.png` | Mengikuti teks, transparan | Identitas horizontal (README root) |

Logo berupa dua dokumen dengan simbol konversi. Tema terang memakai dokumen
emas dan hijau tua; tema gelap memakai dokumen emas dan krem.

## Ikon Android dan lockup

Dibuat dari `mark.png` dengan:

```bash
python tools/make_branding.py
```

- Adaptive: mark setinggi 56 dp pada kanvas 108 dp. Latar terang `#F3EBE0`,
  latar malam `#112E23`.
- Legacy: mark di atas tile bersudut bulat dengan warna latar yang sama.
- Monochrome dan notifikasi: siluet putih dari alpha mark.

Jalankan `flutter test test/views/branding_icon_test.dart` dan
`python tools/tests/check_icon_xml.py` setelah membuat ulang aset.
