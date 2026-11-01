# Review Konsolidasi: Signing Production Lokal

| Metadata | Nilai |
| --- | --- |
| Issue | #134 |
| PR | https://github.com/alfzilham/DoMark-Mobile/pull/135 |
| Repositori | `alfzilham/DoMark-Mobile` |
| Branch | `chore/production-signing` |
| Status | Siap ditinjau |
| Basis review | `origin/main` pada `d717ddb` |

## Ringkasan

Konfigurasi Gradle membaca kredensial signing dari file lokal, memilih signing
khusus untuk flavor production, dan menghentikan packaging APK/AAB production
jika konfigurasi tidak tersedia. Flavor development dan validation tetap
menggunakan debug key. Template yang dilacak hanya berisi placeholder.

**Risiko keseluruhan:** Sedang
**Rekomendasi:** Layak ditinjau dengan batas validasi signing nyata yang dicatat
di bawah.

## Berkas yang ditinjau

| Berkas | Perubahan | Risiko |
| --- | --- | --- |
| `android/app/build.gradle.kts` | Memuat properti lokal, membuat signing config production, memberi signing debug hanya ke flavor non-production, dan menambahkan guard untuk APK/AAB production | Sedang |
| `android/key.properties.example` | Template konfigurasi lokal tanpa rahasia | Rendah |
| `TODO.md` | Memperbarui status tugas signing dan basis status | Rendah |
| `docs/PROJECT_STATUS.md` | Mencatat konfigurasi tersedia tetapi keystore belum ada | Rendah |
| `docs/CHECKPOINT.md` | Mencatat bukti validasi dan batasnya | Rendah |
| `docs/review/CODE_REVIEW.md` | Laporan review konsolidasi PR ini | Rendah |

## Temuan

Tidak ditemukan temuan terbuka pada diff yang ditinjau.

### Pemeriksaan keamanan yang dilakukan

- Properti password tidak dicetak ke log atau laporan.
- File konfigurasi standar berada di `android/key.properties`, yang diabaikan
  Git. Path alternatif dapat diberikan lewat `DOMARK_SIGNING_PROPERTIES`.
- Guard mewajibkan path keystore absolut, file yang ada, dan lokasi di luar
  root repository sebelum production packaging.
- Tidak tersedia keystore pada sesi ini. Karena itu isi, alias, password,
  fingerprint sertifikat, dan kecocokan identitas signing tidak dapat diuji.
- Tidak ada APK/AAB production yang dibuat atau didistribusikan.

## Validasi

- `flutter pub get --offline`: berhasil. `pubspec.lock` tetap, sedangkan satu
  file localization hasil generate berubah dan dipulihkan persis ke `HEAD`.
- `:app:tasks --all --offline`: berhasil mengevaluasi task Gradle.
- `:app:signingReport --offline --console=plain`: berhasil; `productionRelease`
  menunjukkan `Config: null` saat keystore belum tersedia. Development dan
  validation menunjukkan debug config.
- `:app:verifyProductionSigning --offline --console=plain --quiet`: gagal sesuai
  ekspektasi karena konfigurasi lokal belum ada.
- `:app:packageProductionRelease --dry-run --offline --console=plain`: berhasil
  sebagai dry-run dan menunjukkan guard sebagai dependency. Tidak ada packaging
  APK yang dijalankan.
- `git diff --check`: bersih sebelum commit.
- Hook encoding repository lulus saat commit perubahan konfigurasi, template,
  status, checkpoint, dan laporan ini.
- Checks PR yang ditinjau: `Vercel` berstatus pass karena deployment dilewati
  oleh ignored build step; `Vercel Preview Comments` berstatus pass. Tidak ada
  check yang membangun atau menguji APK Android.

## Dampak dan batas verifikasi

Konfigurasi berlaku untuk varian Gradle production. Build bertanda tangan,
validasi keystore dengan tool Android, pemeriksaan sertifikat, startup di
perangkat, instalasi baru, serta update masih menunggu keystore produksi milik
pemilik proyek. Uji ini tidak membuktikan APK siap didistribusikan.

Perintah `flutter pub get --offline` mengubah tanda apostrof pada
`lib/l10n/generated/app_localizations.dart`. Perubahan itu dipulihkan persis ke
blob `HEAD` dan tidak termasuk PR. Gradle hanya membuat cache/report yang
diabaikan Git. `android/local.properties` lokal pada worktree menunjuk SDK dan
tidak berisi rahasia.

## Checklist sebelum merge

- [ ] Tinjau perubahan Gradle dan pastikan kredensial tetap lokal.
- [ ] Periksa checks GitHub setelah laporan review didorong.
- [ ] Jangan menganggap signing, APK production, atau validasi perangkat telah
  lulus sampai keystore asli tersedia dan pemeriksaan tersebut dijalankan.

PR ini tidak digabungkan. Penggabungan dilakukan oleh pemilik proyek.
