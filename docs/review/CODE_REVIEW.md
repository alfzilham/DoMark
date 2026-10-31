PR: #113
Repo: alfzilham/DoMark-Mobile
Status: [ ] dicopas

PR #113

```md
# Review Konsolidasi PR #113

**Issue:** #112
**PR:** https://github.com/alfzilham/DoMark-Mobile/pull/113
**Branch:** `feat/domark-brand-refresh`
**Cakupan:** Aset branding, ikon launcher Android, dokumentasi branding, dan README root. Setiap commit hanya memuat satu berkas.

## Ringkasan Eksekutif

| Tingkat | Temuan kode terbuka |
| --- | ---: |
| Kritis | 0 |
| Tinggi | 0 |
| Sedang | 0 |
| Rendah | 0 |

**Risiko keseluruhan:** Rendah. Aset baru dibundel lokal dan mengganti ikon launcher serta gambar branding yang dirujuk aplikasi.

**Rekomendasi:** Siap untuk review manusia. GitHub tidak melaporkan checks untuk branch ini; ketiadaan checks bukan hasil lulus.

## Perubahan yang ditinjau

- Menambahkan variasi app icon, logo mark transparan, dan lockup dalam PNG, WebP, SVG berisi raster, serta ICO.
- Mempertahankan nama aset kompatibilitas yang dipakai kode, mengarsipkan aset lama, dan memperbarui README branding serta README root.
- Meregenerasi ikon launcher legacy dan adaptive dari logo mark transparan pada seluruh densitas.
- Menyamakan warna latar adaptive dengan warna krem logo baru (`#F8F0E2`).
- Menghapus resource monochrome dan deklarasinya di konfigurasi API 33 agar launcher One UI tidak menint ikon baru menjadi hitam.

## Temuan dan tindak lanjut

- Tidak ditemukan regresi kode pada perubahan yang ditinjau.
- `logo.svg` dan varian di direktori `svg/` merupakan raster tertanam, bukan path vektor. Batasan ini dicatat pada README branding.
- Uji perangkat menampilkan satu ikon paket baru dalam warna DoMark dan satu ikon hitam dari paket validasi lama `com.domark.domark.validation.keystore`. Paket lama bukan flavor Gradle saat ini dan tidak dihapus agar data lokalnya tetap aman. Paket validasi terbaru yang diuji adalah `com.domark.domark.validation.keystore.lifecycle`.
- Tidak ada perubahan database, Billing, alur konversi, data lokal, atau izin jaringan.

## Validasi

- APK debug flavor `development` dan `validation` berhasil dibangun untuk `android-arm64`; flavor `validation` dibangun ulang setelah pembaruan warna.
- `aapt2 dump resources` pada APK terbaru menunjukkan `color/ic_launcher_background` bernilai `#fff8f0e2`.
- APK validation di-update in-place pada perangkat SM-A075F tanpa uninstall. App drawer One UI menunjukkan ikon paket terbaru berwarna; ikon hitam yang tersisa berasal dari paket validasi lama yang berbeda.
- Hash PNG logo dalam APK cocok dengan sumber; ekspor PNG dan WebP memiliki piksel hasil decode yang sama.
- Audit encoding dan self-test hook commit: 139 pemeriksaan, 0 gagal. `git diff --check` bersih.
- `gh pr checks 113`: tidak ada checks yang dilaporkan.
- Tes aplikasi dan `flutter analyze` tidak dijalankan karena perubahan ini hanya mencakup aset, XML ikon, dan dokumentasi.

## Dampak data dan batas verifikasi

APK validasi diperbarui tanpa menghapus data. Satu paket validasi lama tetap terpasang dan mempertahankan ikon hitam; paket tersebut tidak termasuk konfigurasi flavor saat ini. APK yang diuji adalah debug validation, bukan APK bertanda tangan produksi.

## Rekomendasi

PR dapat ditinjau dan digabung oleh pemilik proyek. Tidak ada checks CI yang dapat ditafsirkan sebagai lulus.
```
