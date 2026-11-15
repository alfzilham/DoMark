// Auto-pulih saat aplikasi kembali dari background.
//
// GEJALA
// ------
// Timeout pada cold start Chaquopy (bukan pada dokumen yang rusak) membuat
// `resumableJobsProvider` MACET di `AsyncLoading`, bukan `AsyncError`.
// Riverpod 3.4.3 tidak pernah memindahkan `TimeoutException` ke
// `AsyncError`, jadi widget tidak punya error untuk dilaporkan: ia
// merender nol piksel, dan satu-satunya petunjuk yang sampai ke logcat
// adalah laporan "macet" dari `resumeStuckAfter`. Home terlihat seperti
// "memang tidak ada yang bisa dilanjutkan" - padahal checkpoint-nya
// ada. Provider tidak pernah dievaluasi ulang, jadi keadaan itu bertahan
// sampai aplikasi ditutup.
//
// Kenapa retry saja tidak menutupinya: retry berhasil kalau Chaquopy selesai
// init dalam jendela-wendela yang tersedia. Kalau timeout terjadi karena
// cold start yang benar-benar lambat, seluruh jendela bisa habis. Ketika
// user menutup lalu membuka ulang aplikasi, Chaquopy sudah hangat, jadi
// panggilan berikutnya selesai dalam milidetik. Jadi keadaan yang paling
// mungkin memperbaiki diri sendiri adalah "user kembali", dan itu justru
// tidak kita dengarkan.
//
// YANG DIBAWA: HANYA INVALIDASI
// -----------------------------
// Tidak ada cache baru, tidak ada state baru. `AsyncValue` yang sudah punya
// nilai tidak dirusak oleh invalidate, dia hanya dievaluasi ulang.
//
// Kenapa hanya `resumed`: `paused` dan `inactive` juga terjadi saat
// notifikasi masuk atau saat panel sistem menutup, jadi invalidate di sana
// membuang panggilan native untuk hal yang bukan masalah.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/services/checkpoint_service.dart';

/// Observer yang memanggil satu callback saat aplikasi kembali.
///
/// Dipisah dari widget karena dua alasan, keduanya supaya bisa diuji:
///
///   1. `WidgetsBinding.instance.addObserver(this)` di dalam mixin gagal
///      compile. `this` di mixin bertipe `ConsumerState<T>`, bukan
///      `WidgetsBindingObserver`. Menambahkannya sebagai mixin terpisah di
///      pemanggil membuat compile, tapi tidak menghasilkan objek yang
///      bisa diuji tanpa memompa widget.
///   2. Logika lifecycle-nya sendiri ("hanya `resumed` yang dihitung")
///      layak punya test sendiri, tanpa pump widget.
class ForegroundRefreshObserver extends WidgetsBindingObserver {
  ForegroundRefreshObserver(this.onResumed);

  final void Function() onResumed;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    onResumed();
  }
}

/// Invalidasi semua provider yang bisa memegang keadaan gagal dari
/// cold start.
///
/// CAKUPANNYA PENTING, dan ini bukan detail kecil.
///
/// `resumableJobsProvider` tidak menyentuh native call secara langsung. Ia
/// `ref.watch` pada dua provider lain, dan `FutureProvider` yang sudah
/// salah TETAP MENYIMPAN state-nya. Kalau hanya `resumableJobsProvider` yang
/// di-invalidate, provider itu dievaluasi ulang, membaca
/// `resumeSupportProvider.future` - dan mendapat kembali keadaan macet
/// yang SAMA dari cache. Kotak kosongnya berubah, isinya tidak.
///
/// Jadi provider yang menyentuh native call HARUS ikut di-invalidate:
/// [resumeSupportProvider] dan [checkpointListingProvider].
///
/// [checkpointStoreProvider] sengaja TIDAK ikut. Ia memegang koneksi
/// database terenkripsi; membukanya ulang tidak memperbaiki apa pun dan
/// hanya menambah pekerjaan saat masuk ke Home.
///
/// Ketiganya ada dalam satu fungsi, dan bukan di widget, supaya tidak ada
/// tempat lain yang meng-invalidate sebagian dari daftar ini.
void invalidateResumeOnForeground(WidgetRef ref) {
  ref.invalidate(resumeSupportProvider);
  ref.invalidate(checkpointListingProvider);
  ref.invalidate(resumableJobsProvider);
  reportResumeForegroundRefresh();
}

/// Dilaporkan lewat `debugPrint` supaya invalidate yang terjadi bisa
/// dibedakan dari invalidate lain di logcat.
///
/// Tanpa ini, "kartu muncul sendiri setelah user kembali ke app" terlihat
/// seperti kebetulan - dan itu persis bentuk bukti yang tidak bisa
/// Nama ketiga provider ikut dicetak, bukan jumlahnya, supaya
/// daftarnya berubah, perubahannya terlihat di logcat dan bukan hanya di
/// diff.
void reportResumeForegroundRefresh() {
  debugPrint(
    '[resume] aplikasi kembali dari background - resumeSupport, '
    'checkpointListing, dan resumableJobs di-invalidate ulang, jadi '
    'ketiganya dievaluasi dari awal dengan Chaquopy yang sudah hangat',
  );
}

/// Mendaftarkan [ResumeForegroundRefresh] pada widget yang memuat daftar
/// resume.
///
/// Dipakai sebagai mixin supaya method-nya tidak ditulis ulang di setiap
/// widget. Batas generic-nya `ConsumerStatefulWidget`, bukan
/// `StatefulWidget`, karena mixin ini memanggil `ref.invalidate`.
///
/// Observer-nya disimpan sebagai instance terpisah, bukan `this`. Itu yang
/// membuat mixin ini bisa diuji dan tidak bergantung pada casting yang
/// tidak akan compile.
mixin ResumeForegroundRefresh<T extends ConsumerStatefulWidget>
    on ConsumerState<T> {
  ForegroundRefreshObserver? _foregroundObserver;

  @override
  void initState() {
    super.initState();
    _foregroundObserver = ForegroundRefreshObserver(
      () => invalidateResumeOnForeground(ref),
    );
    WidgetsBinding.instance.addObserver(_foregroundObserver!);
  }

  @override
  void dispose() {
    final observer = _foregroundObserver;
    if (observer != null) {
      WidgetsBinding.instance.removeObserver(observer);
      _foregroundObserver = null;
    }
    super.dispose();
  }
}
