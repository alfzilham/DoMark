// Identitas build yang ditampilkan di layar Tentang.
//
// Flutter tidak menyediakan cara membaca `pubspec.yaml` saat runtime, dan
// menambah package hanya untuk nomor versi tidak sepadan. Nilainya
// disalin dari `pubspec.yaml`; `test/app_info_test.dart` membaca
// `pubspec.yaml` dan GAGAL kalau keduanya berbeda, jadi salinan ini tidak
// bisa basi diam-diam.

/// Versi lengkap dengan nomor build, sama persis dengan `version:` di
/// `pubspec.yaml` (misalnya `1.0.8+3`).
const String kAppVersion = '1.0.8+3';

/// URL publik kode sumber.
const String kAppRepositoryUrl = 'https://github.com/alfzilham/DoMark';
