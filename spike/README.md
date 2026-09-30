# Spike - Resume (checkpoint + continue)

Kode dan hasil ukur untuk keputusan "resume" di Fase 4. **Bukan kode produksi.**
Tidak ada berkas di folder ini yang diimpor oleh `lib/` maupun
`android/app/src/main/python/domark/`. Spike hanya mengukur, lalu hasilnya
ditulis ke `docs/ARCHITECTURE.md` section 8 dan
`docs/IMPLEMENTATION_PLAN.md`.

## Isi

| Berkas | Gunanya |
| --- | --- |
| `spike_common.py` | Kerangka bersama: potong di titik tertentu, jalankan sisanya, bandingkan byte |
| `run_spike.py` | Driver generik semua format (menggantikan `run_spike_pdf.py` yang sudah dihapus) |
| `spike_pdf.py`, `spike_pptx.py`, `spike_xlsx.py`, `spike_docx.py` | Loop konversi yang diinstrumentasi per format |
| `cost_model.py`, `strategy_cost.py`, `thresholds.py` | Model biaya I/O dan ambang kelayakan |
| `make_fixtures.py`, `make_pdf_fixture.py` | Pembuat fixture (lihat catatan regenerabilitas di bawah) |
| `out/*.json` | Hasil pengukuran yang sudah di-commit supaya angkanya bisa diaudit |

## Aturan yang WAJIB dipatuhi saat mengedit spike

**`spike_docx.py`, `spike_pptx.py`, dan `spike_pdf.py` adalah SALINAN dari
loop produksi.** Jangan diedit tangan. Salin ulang dari
`android/app/src/main/python/domark/<format>_conv.py` setiap kali produksi
berubah.

Alasannya ada di incident: pernah salinan sudah basi, lalu LEVEL A justru
menangkap satu divergensi nyata antara spike dan produksi. Kalau salinan
dijaga tetap sama, LEVEL A kehilangan fungsinya sebagai penjaga. Jadi salinan
yang sudah usang lebih berbahaya daripada tidak ada salinan sama sekali.

## Fixture - mana yang bisa diregenerasi

Repo ini meng-commit fixture karena skrip pembuatnya ada. Supaya tidak
berbohong, berikut pemetaannya:

**Bisa diregenerasi** (`python spike/make_fixtures.py <arg>`):

| Argumen | Menghasilkan |
| --- | --- |
| `xlsx` | `xlsx_resume_test.xlsx`, `xlsx_mid_resume_test.xlsx`, `xlsx_big_resume_test.xlsx` |
| `pptx` | `pptx_resume_test.pptx` |
| `pptx_heavy` | `pptx_heavy_resume_test.pptx` |
| `docx` | `docx_resume_test.docx` |

**Tidak bisa diregenerasi dari skrip di repo ini:**

| Fixture | Kenapa |
| --- | --- |
| `pdf_resume_test.pdf` | Dibuat manual dari `make_pdf_fixture.py` yang menulis ke `spike_fixtures/`, bukan ke `spike/fixtures/` |
| `docx_killtest.docx` | Varian `make_docx` dengan jumlah paragraf yang disesuaikan untuk uji kill di device; nilai spesifiknya tidak ada di skrip |
| `pptx_big_resume_test.pptx` | Varian `make_pptx_heavy` dengan parameter berbeda |
| `_ctrl.png`, `_ctrl_picpara.docx`, `_ctrl_textpara.docx` | Fixture kontrol untuk `tools/tests/test_docx_images.py` (bug 30) |

Kalau fixture di kelompok kedua hilang dari repo, spike tidak bisa dijalankan
lengkap tanpa membuatnya ulang manual. Itu kekurangan yang diketahui,
bukan hal yang tersembunyi.
