// Retry BERBATAS untuk panggilan native yang timeout.
//
// GEJALA YANG DIPERBAIKI
// ----------------------
// Satu timeout -> `resumableJobsProvider` berhenti tanpa pernah selesai ->
// kartu Lanjutkan tidak muncul lagi sampai aplikasi ditutup. Dan
// Chaquopy cold start yang lambat tapi tidak menggantung (12 detik di
// perangkat lambat) berarti tidak ada kartu sama sekali: panggilan itu
// menjawab pada menit ke-2, sedangkan timeout-nya di detik ke-10, jadi
// effort Chaquopy dibuang bersama jawabannya.
//
// Catatan akurasi: gejala aslinya dilaporkan sebagai "provider masuk
// AsyncError". Itu TIDAK BENAR dan sudah diukur. Riverpod 3.4.3
// memperlakukan `TimeoutException` secara khusus - provider tidak pernah
// bergerak ke `AsyncError`, dia MACET di `AsyncLoading` dengan error
// menempel. Bedanya penting: kalau benar `AsyncError`, widget bisa
// melaporkannya, dan invalidate tidak akan perlu. Karena macet di
// `AsyncLoading`, tidak ada error yang terlihat, dan satu-satunya petunjuk
// yang pernah sampai ke logcat adalah laporan "macet" dari
// `resumeStuckAfter`. Lapis kedua pemulihan ada di
// `resume_foreground_refresh.dart`.
//
// Jadi timeout TIDAK boleh diperlakukan sebagai jawaban final. Yang harus
// dibedakan:
//
//   - TimeoutException  : panggilan mungkin masih berjalan, Chaquopy
//                         mungkin belum siap. Inilah yang harus dicoba lagi.
//   - Kegagalan lain    : Python menolak, plugin hilang, JSON rusak.
//                         Fail-fast, tidak ada yang berubah dengan menunggu.
//
// KENAPA BATASNYA WAJIB ADA
// ------------------------
// Tanpa batas, Chaquopy yang benar-benar mati akan membakar CPU dan kuota
// waktu tanpa pernah selesai. Itu bukan self-healing, itu menunda hang jadi
// membakar sumber daya. Karena itu `maxAttempts` punya nilai tetap dan
// setelah habis, hasilnya error yang TERLIHAT - bukan loop tanpa akhir.
//
// Catatan penting soal pembatalan: `Future.timeout` tidak membatalkan
// future di bawahnya, dia hanya berhenti menunggu. Jadi panggilan native
// yang sudah dikirim tetap jalan sampai selesai di sisi Kotlin. Itu aman di
// sini karena kedua pemanggilnya (`resumeSupport`, `listCheckpoints`) adalah
// pembacaan murni tanpa efek samping - tidak ada yang ditulis, tidak ada
// yang dibayar. Kalau suatu saat pemanggilnya berubah sifat, ini yang harus
// ditinjau ulang lebih dulu.

import 'dart:async';

import 'package:flutter/foundation.dart';

/// Berapa kali satu panggilan dicoba sebelum menyerah.
///
/// Dipakai `resumeSupport()` dan `listCheckpoints()`. Tiga karena dua
/// alasan yang bisa diuji: satu untuk kasus Chaquopy sudah hangat, satu
/// untuk kasus warm-up yang butuh waktu, dan satu cadangan untuk perangkat
/// yang lambat sekali. Angkanya diikat test.
const int kNativeCallMaxAttempts = 3;

/// Jeda sebelum mencoba lagi.
///
/// Sengaja pendek dan tetap. Ini bukan pemanggilan jaringan yang perlu
/// backoff eksponensial - yang perlu adalah waktu bagi loop platform
/// menyelesaikan init Python yang SEDANG BERJALAN di latar. Setiap percobaan
/// sendiri sudah mendapat jendela 10 detik penuh, jadi jeda hanya perlu
/// cukup untuk membiarkan init maju sedikit.
const Duration kNativeCallBackoff = Duration(milliseconds: 400);

/// Fungsi menunggu. Parameter agar bisa diganti jam palsu di test.
typedef SleepFn = Future<void> Function(Duration);

/// Menunggu sungguhan. Dipakai sebagai nilai default parameter.
Future<void> defaultNativeSleep(Duration d) => Future<void>.delayed(d);

/// Jalankan [call] dengan retry terbatas khusus untuk [TimeoutException].
///
/// Mengembalikan hasil [call] kalau salah satu percobaan berhasil.
/// Melempar error apa adanya kalau error-nya BUKAN timeout - menunggu tidak
/// akan memperbaiki `PlatformException`.
///
/// Setelah [maxAttempts] percobaan timeout, melempar [TimeoutException]
/// baru yang pesannya menyebut jumlah percobaan dan total waktu virtual
/// yang dihabiskan. Jenis exception-nya sengaja tetap `TimeoutException`:
///
///   - Pemanggil di atas (`resumeSupport`, `listCheckpoints`) sudah
///     membedakan timeout dari kegagalan lain dengan membuatnya
///     meneruskan. Kalau jenisnya berubah, percabangan itu jadi salah.
///   - Test yang sudah ada mengikat jenis ini. Mengubahnya berarti mengganti
///     kontrak tanpa alasan.
///
/// Kegagalan total dilaporkan lewat [onLog] dengan awalan yang spesifik,
/// supaya bisa dicari di logcat tanpa menebak.
Future<T> withTimeoutRetry<T>({
  required Future<T> Function() call,
  required Duration timeout,
  int maxAttempts = kNativeCallMaxAttempts,
  Duration backoff = kNativeCallBackoff,
  SleepFn sleep = defaultNativeSleep,
  void Function(String message)? onLog,
}) async {
  assert(maxAttempts > 0, 'maxAttempts harus positif, kalau tidak tidak ada '
      'percobaan sama sekali dan ini bukan retry');

  var waited = Duration.zero;
  for (var attempt = 1; attempt <= maxAttempts; attempt++) {
    try {
      return await call().timeout(timeout);
    } on TimeoutException {
      final isLast = attempt == maxAttempts;
      if (isLast) {
        onLog?.call(
          '[native] retry habis: $maxAttempts percobaan, total '
          '${waited.inMilliseconds} ms virtual, panggilan terakhir timeout '
          'setelah ${timeout.inMilliseconds} ms - ini error final, bukan '
          'lagi cold start',
        );
        throw TimeoutException(
          'native call timeout setelah $maxAttempts percobaan '
          '(${waited.inMilliseconds} ms backoff + ${timeout.inMilliseconds} '
          'ms per percobaan)',
          timeout,
        );
      }
      onLog?.call(
        '[native] timeout percobaan $attempt/$maxAttempts setelah '
        '${timeout.inMilliseconds} ms, jeda ${backoff.inMilliseconds} ms '
        'lalu coba lagi',
      );
      await sleep(backoff);
      waited += backoff;
    }
  }
  // Tidak terjangkau: percobaan terakhir selalu melempar atau mengembalikan.
  // Ditulis eksplisit supaya analyzer tidak memperlakukan `call` sebagai
  // mungkin selesai tanpa nilai, dan supaya perubahan di atas tidak bisa
  // membuat fungsi ini diam-diam mengembalikan null.
  throw StateError(
    'withTimeoutRetry selesai tanpa melempar dan tanpa nilai - bukan mungkin, '
    'dan berarti logikanya berubah',
  );
}

/// Laporan default. `debugPrint` supaya masuk logcat, yang selama ini
/// tidak pernah terjadi untuk kegagalan yang paling sulit didiagnosis.
void logNativeCallFailure(String message) => debugPrint(message);
