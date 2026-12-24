// Identitas build yang ditampilkan di layar Tentang.
//
// Flutter tidak menyediakan cara membaca `pubspec.yaml` saat runtime, dan
// menambah package hanya untuk nomor versi tidak sepadan. Nilainya
// disalin dari `pubspec.yaml`; `test/app_info_test.dart` membaca
// `pubspec.yaml` dan GAGAL kalau keduanya berbeda, jadi salinan ini tidak
// bisa basi diam-diam.

/// Versi lengkap dengan nomor build, sama persis dengan `version:` di
/// `pubspec.yaml` (misalnya `1.1.2+4`).
const String kAppVersion = '1.1.2+4';

/// URL publik kode sumber.
const String kAppRepositoryUrl = 'https://github.com/alfzilham/DoMark';

/// Kontak pemilik, sama dengan web/src/config/site.ts.
const String kContactEmail = 'alfizilham@gmail.com';
const String kContactWhatsApp = '+62 878-2206-5257';

/// Tautan yang dibuka dari Tentang dan Bantuan.
const String kAppLicenseUrl = '$kAppRepositoryUrl/blob/main/LICENSE';
const String kContactEmailUrl = 'mailto:$kContactEmail';
const String kContactWhatsAppUrl = 'https://wa.me/6287822065257';
