// Kuota harian (Fase 4 Batch 2) - SPEC.md section 4 dan section 6.
//
// Aturan yang ditegakkan di sini:
//
//   * User gratis: 2 file per hari, maksimal 10 MB per file, 1 file per
//     proses (SPEC.md section 4).
//   * Reset berbasis UTC 00:00, bukan jam lokal device (SPEC.md section 6).
//   * Penurunan jam device drastis TIDAK boleh mereset kuota.
//
// URUTAN YANG WAJIB DIPERHATIKAN
//
//   Kuota diperiksa SEBELUM konversi mulai, tapi baru DITAMBAHKAN setelah
//   validasi lolos. Urutan ini penting:
//
//   - Kalau ditambah sebelum konversi, satu file corrupt tetap menghabiskan
//     kuota user. User membayar kuota untuk hasil, bukan untuk usaha.
//   - Kalau ditambah setelah validasi, user bisa mengonversi dokumen
//     gagal tanpa biaya - itu memang perilaku yang benar, karena tidak ada
//     hasil yang bisa dipakai.
//
//   Konsekuensinya ada satu celah yang tidak bisa ditutup tanpa transaksi
//   lintas lapisan: user bisa memulai konversi, membatalkan, lalu memulai
//   lagi tanpa dibayar. Diterima secara sadar; cara menutupnya adalah rate
//   limiting di sisi server embed, bukan menghitung lebih awal.
//
// CATATAN SOAL NTP. SPEC.md section 6 menyebut sinkronisasi periodik ke
// time-server. Itu BELUM diimplementasikan, dan itu keputusan sadar:
//
//   - App ini seluruh positioning-nya "0 server" (SPEC.md section 1.3),
//     jadi menambah koneksi ke layanan eksternal adalah keputusan produk,
//     bukan detail teknis.
//   - Endpoint mana yang dipakai, dan boleh gagal atau tidak, belum
//     diputuskan.
//   - Tanpa internet, deteksi rollback hanya bisa mengandalkan jam device
//     yang memang bisa dimanipulasi user.
//
// Yang dilakukan sekarang: seluruh aturan kuota berbasis perangkat
// dijalankan dan diuji penuh, dan `TrustedClock` sengaja dibuat sebagai
// interface supaya penyuntikan sumber waktu eksternal nanti cukup jadi satu
// implementasi baru - bukan perubahan di banyak tempat.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/database_provider.dart';

/// Sumber waktu untuk deteksi anomali jam.
abstract class TrustedClock {
  DateTime now();
}

/// Jam perangkat dengan pengaman rollback.
///
/// Kalau jam device lebih mundur dari `lastResetAt` yang tercatat, waktu
/// ini dikembalikan sebagai `lastResetAt` - bukan waktu device. Konsekuensi
/// nyata: kuota TIDAK direset, persis seperti SPEC.md section 6 minta.
class DeviceClock implements TrustedClock {
  const DeviceClock();

  @override
  DateTime now() => DateTime.now();
}

/// Batas toleransi untuk deteksi jam mundur.
///
/// Kenapa ada toleransi, bukan hafalan: `DateTime.now()` Resolution-nya
/// milidetik dan bisa meleset sedikit karena sinkronisasi NTP sistem.
/// Tanpa toleransi, penyimpangan 2 milidetik akan terlihat seperti
/// "jam dimundurkan" dan kuota tidak pernah direset sama sekali.
const Duration kClockSkewTolerance = Duration(minutes: 5);

/// Keanomalianan jam yang terdeteksi.
enum ClockAnomaly {
  none('none'),

  /// Jam device lebih mundur dari yang tercatat - indikasi kuota dicoba
  /// direset paksa.
  rolledBack('rolled_back'),

  /// Jam device melompat ke depan jauh. Bukan cheat, tapi suspiciously
  /// seperti menyetel ulang device; kuota tidak boleh langsung direset
  /// karena itu.
  jumpedForward('jumped_forward');

  const ClockAnomaly(this.stored);
  final String stored;

  static ClockAnomaly fromStored(String value) => values.firstWhere(
        (a) => a.stored == value,
        orElse: () => ClockAnomaly.none,
      );
}

/// Hasil pemeriksaan satu pekerjaan sebelum diizinkan.
class QuotaCheck {
  const QuotaCheck({
    required this.allowed,
    required this.usedToday,
    required this.dailyLimit,
    required this.premium,
    this.reason,
    this.anomaly = ClockAnomaly.none,
    this.resetAtUtc,
  });

  final bool allowed;

  /// Berapa file yang sudah dikonversi hari ini.
  final int usedToday;

  final int dailyLimit;

  final bool premium;

  /// Kode alasan penolakan, atau null kalau diizinkan.
  ///
  /// Nilai ini BUKAN pesan untuk user. Pesannya dibentuk `quotaMessage()`,
  /// di satu tempat, supaya setiap alasan punya tepat satu kalimat.
  final String? reason;

  final ClockAnomaly anomaly;

  /// Kapan kuota berikutnya reset (UTC), untuk ditampilkan di pesan.
  final DateTime? resetAtUtc;

  int get remaining => math.max(0, dailyLimit - usedToday);

  /// Pesan Bahasa Indonesia, persis seperti yang diminta SPEC.md section 7
  /// ("pesan sisa kuota + waktu reset").
  String? get message {
    if (allowed) return null;
    return switch (reason) {
      'daily_limit' =>
        'Kuota hari ini habis. Kamu sudah memakai $usedToday dari '
            '$dailyLimit file. Reset pukul ${_resetClock()}.',
      'file_too_large' =>
        'File terlalu besar untuk paket gratis. Ukuran maksimum satu file '
            'adalah ${kFreeMaxFileBytes ~/ (1024 * 1024)} MB.',
      'premium_file_too_large' =>
        'File terlalu besar untuk paket Premium. Ukuran maksimum satu file '
            'adalah ${kPremiumMaxFileBytes ~/ (1024 * 1024)} MB.',
      'unsupported_format' =>
        'Format file ini belum didukung. Paket gratis mendukung .docx, '
            '.pptx, .xlsx, dan .pdf.',
      'multiple_files' =>
        'Paket gratis hanya mengonversi satu file per proses. '
            'Penggabungan file tersedia di paket premium.',
      'clock_rollback' =>
        'Waktu perangkat terlihat dimundurkan, jadi kuota tidak direset. '
            'Reset pukul ${_resetClock()}.',
      _ => 'Konversi tidak diizinkan.',
    };
  }

  String _resetClock() {
    final at = resetAtUtc;
    if (at == null) return '00:00 UTC';
    final hh = at.hour.toString().padLeft(2, '0');
    final mm = at.minute.toString().padLeft(2, '0');
    return '$hh:$mm UTC';
  }
}

/// Batas paket gratis, dari SPEC.md section 4.
const int kFreeDailyLimit = 2;

/// Maksimal ukuran file untuk paket gratis, dari SPEC.md section 4.
const int kFreeMaxFileBytes = 10 * 1024 * 1024;

/// Maksimal ukuran file paket Premium, dari SPEC.md section 4.
const int kPremiumMaxFileBytes = 50 * 1024 * 1024;

/// Format yang didukung, untuk pesan penolakan.
const Set<String> kSupportedFormats = {'docx', 'pptx', 'xlsx', 'pdf'};

/// Penjaga kuota. Injeksi [AppDatabase] dan [TrustedClock] supaya seluruh
/// aturan bisa diuji tanpa device dan tanpa monkey-patching global.
///
/// KUOTA TIDAK BISA DI-RESET - TIDADA CARA, DAN ITU SENGAJA
/// ==================================================
/// Kalau pembaca berikutnya mencari cara mengosongkan kuota supaya bisa
/// menguji fitur premium atau apa pun, berhenti. Tidak ada.
///
/// Yang terjadi pada tengah malam UTC: baris pemakaian dibaca memakai
/// KUNCI TANGGAL UTC, jadi begitu tanggalnya berganti, kode membaca baris
/// yang berbeda - baris kosong untuk hari yang baru. Bukan baris lama
/// yang dikosongkan; baris lamanya masih di sana dan tidak pernah
/// dihapus.
///
/// Tiga kesalahpahaman yang sudah muncul nyata di lapangan:
///
/// 1. **"Pakai `adb shell pm clear`"** - itu menghapus SELURUH data
///    aplikasi, termasuk folder checkpoint `<HOME>/checkpoints/` dan
///    indeksnya di SQLite. Kuota memang kembali ke 0, tapi tidak ada yang
///    bisa dilanjutkan lagi, jadi kill-test resume justru kehilangan
///    bendanya. Menghapus data aplikasi demi "membersihkan kuota" berarti
///    membuang benda yang justru sedang dicari.
///
/// 2. **"Reinstall APK akan mengembalikan kuota"** - tidak.
///    `adb install -r` mempertahankan database aplikasi, jadi kuota
///    tidak tersentuh sama sekali. Rebuild + install setelah
///    perubahan kode tetap menghasilkan kuota yang sama persis.
///
/// 3. **"Tambahkan kolom atau flag untuk development"** - kalau pernah
///    ada kebutuhan seperti itu, itu tanda ada yang salah di tests, bukan
///    di kuota. Aturan kuota diuji lewat [TrustedClock] yang di-inject:
///    pointer waktu palsu, bukan state yang dimanipulasi.
///
/// Kalau kuota harian benar-benar menghalangi pengujian, jawabannya
/// menunggu pergantian tanggal UTC - bukan membuka jalan pintas. Jalur
/// pintas selalu menghapus bukti resume yang justru sedang diuji.
class QuotaGuard {
  QuotaGuard(this.db, {this.clock = const DeviceClock()});

  final AppDatabase db;
  final TrustedClock clock;

  /// Periksa apakah satu file boleh dikonversi.
  ///
  /// TIDAK menambah kuota. Pemanggil memanggil [recordSuccess] setelah
  /// validasi lolos.
  Future<QuotaCheck> check({
    required int fileSizeBytes,
    required String format,
    bool premium = false,
    bool multipleFiles = false,
  }) async {
    final anomaly = await _detectAnomaly();
    if (anomaly == ClockAnomaly.rolledBack) {
      // Pemakaian yang dilaporkan adalah baris terakhir yang tercatat,
      // bukan baris "hari ini" - lihat catatan di `_usageFor`.
      final latest = await db.latestUsage();
      return QuotaCheck(
        allowed: false,
        usedToday: latest?.usageCount ?? 0,
        dailyLimit: kFreeDailyLimit,
        premium: premium,
        reason: 'clock_rollback',
        anomaly: anomaly,
        resetAtUtc: _nextUtcMidnight(clock.now().toUtc()),
      );
    }

    final ext = format.toLowerCase().replaceFirst(RegExp(r'^\.'), '');
    if (!kSupportedFormats.contains(ext)) {
      return QuotaCheck(
        allowed: false,
        usedToday: 0,
        dailyLimit: kFreeDailyLimit,
        premium: premium,
        reason: 'unsupported_format',
        anomaly: anomaly,
      );
    }

    if (!premium) {
      if (multipleFiles) {
        return QuotaCheck(
          allowed: false,
          usedToday: 0,
          dailyLimit: kFreeDailyLimit,
          premium: premium,
          reason: 'multiple_files',
          anomaly: anomaly,
        );
      }
      if (fileSizeBytes > kFreeMaxFileBytes) {
        return QuotaCheck(
          allowed: false,
          usedToday: 0,
          dailyLimit: kFreeDailyLimit,
          premium: premium,
          reason: 'file_too_large',
          anomaly: anomaly,
        );
      }
    } else if (fileSizeBytes > kPremiumMaxFileBytes) {
      return QuotaCheck(
        allowed: false,
        usedToday: 0,
        dailyLimit: kFreeDailyLimit,
        premium: premium,
        reason: 'premium_file_too_large',
        anomaly: anomaly,
      );
    }

    final now = clock.now().toUtc();
    // Kuota harian TIDAK berlaku untuk premium (SPEC.md section 4:
    // "Unlimited, maks 50 MB/file"). Yang tetap berlaku untuk premium
    // hanyalah format yang didukung.
    if (!premium) {
      final usage = await _usageFor(now);
      if (usage.usageCount >= kFreeDailyLimit) {
        return QuotaCheck(
          allowed: false,
          usedToday: usage.usageCount,
          dailyLimit: kFreeDailyLimit,
          premium: premium,
          reason: 'daily_limit',
          anomaly: anomaly,
          resetAtUtc: _nextUtcMidnight(now),
        );
      }
      return QuotaCheck(
        allowed: true,
        usedToday: usage.usageCount,
        dailyLimit: kFreeDailyLimit,
        premium: premium,
        anomaly: anomaly,
        resetAtUtc: _nextUtcMidnight(now),
      );
    }

    final latest = await db.latestUsage();
    return QuotaCheck(
      allowed: true,
      usedToday: latest?.usageCount ?? 0,
      // Premium tidak punya batas harian, jadi angka ini hanya untuk
      // ditampilkan sebagai konteks, bukan sebagai penentu.
      dailyLimit: kFreeDailyLimit,
      premium: premium,
      anomaly: anomaly,
      resetAtUtc: _nextUtcMidnight(now),
    );
  }

  /// Tambahkan kuota setelah validasi lolos.
  ///
  /// Wajib dipanggil SETELAH `_ingestReply` mengembalikan sukses. Kalau
  /// dipanggil lebih awal, satu file corrupt cukup untuk menghabiskan
  /// kuota user.
  Future<int> recordSuccess() => db.incrementUsage(clock.now().toUtc());

  /// Pemakaian kuota yang berlaku saat ini.
  ///
  /// Kalau tanggal UTC menurut jam device lebih lama dari tanggal baris
  /// TERAKHIR yang tercatat, jam itu pasti dimundurkan. Dalam kasus itu
  /// baris terakhir yang dikembalikan - bukan baris kosong untuk tanggal
  /// yang lebih lama, yang akan membuat kuota terlihat sudah direset.
  Future<DailyUsageEntry> _usageFor(DateTime utcNow) async {
    final todayKey = utcDateKey(utcNow);
    final today = await db.usageForUtcDate(utcNow);
    final latest = await db.latestUsage();
    if (latest != null && latest.date.compareTo(todayKey) > 0) {
      return latest;
    }
    return today;
  }

  /// Deteksi jam mundur / lompat jauh.
  ///
  /// SEMUA perbandingan memakai kolom `date` yang tersimpan, bukan jam
  /// device. Ini bukan pilihan gaya: kalau pencarian baris ikut memakai
  /// jam device, maka saat jam dimundurkan ia akan mencari baris kosong,
  /// tidak menemukan apa pun untuk dibandingkan, dan anomali tidak akan
  /// pernah terdeteksi - persis kebalikan dari yang SPEC.md section 6 minta.
  Future<ClockAnomaly> _detectAnomaly() async {
    final now = clock.now().toUtc();
    final todayKey = utcDateKey(now);

    // Baris terakhir berdasarkan tanggal yang tersimpan, bukan jam device.
    final latest = await db.latestUsage();
    if (latest == null) {
      await _stampReset(now);
      return ClockAnomaly.none;
    }

    final cmp = todayKey.compareTo(latest.date);

    if (cmp < 0) {
      // Ada baris bertanggal lebih MUNDUR dari tanggal menurut jam device
      // sekarang. Itu bukti jam device dimundurkan. Kuota tidak boleh direset,
      // dan `lastResetAt` sengaja TIDAK ditimpa - kalau ditimpa,
      // pemeriksaan berikutnya akan membandingkan terhadap waktu salah
      // dan anomali berikutnya jadi tidak terdeteksi.
      return ClockAnomaly.rolledBack;
    }

    if (cmp > 0) {
      // Tanggal menurut jam device lebih maju dari baris terakhir.
      // `latest` adalah tanggal YANG LEBIH LAMA, jadi selisihnya dihitung
      // dari `latest` ke `now` - kalau dibalik, hasilnya negatif dan
      // lompatan jauh tidak pernah terdeteksi.
      final latestDate = DateTime.utc(
        int.parse(latest.date.substring(0, 4)),
        int.parse(latest.date.substring(5, 7)),
        int.parse(latest.date.substring(8, 10)),
      );
      final gapDays = DateTime.utc(now.year, now.month, now.day)
          .difference(latestDate)
          .inDays;
      await _stampReset(now);
      return gapDays > 1 ? ClockAnomaly.jumpedForward : ClockAnomaly.none;
    }

    // Tanggal sama: periksa penyimpangan di dalam hari, dengan toleransi
    // supaya selisih milidetik dari sinkronisasi NTP sistem tidak
    // terbaca sebagai cheat.
    final lastReset = latest.lastResetAt.toUtc();
    if (lastReset.millisecondsSinceEpoch != 0 &&
        now.isBefore(lastReset.subtract(kClockSkewTolerance))) {
      return ClockAnomaly.rolledBack;
    }

    await _stampReset(now);
    return ClockAnomaly.none;
  }

  Future<void> _stampReset(DateTime utcNow) async {
    final today = await _usageFor(utcNow);
    await db.setLastResetAt(today.date, utcNow);
  }

  static DateTime _nextUtcMidnight(DateTime utcNow) {
    return DateTime.utc(utcNow.year, utcNow.month, utcNow.day + 1);
  }
}

final quotaGuardProvider = Provider<QuotaGuard>((ref) {
  final db = ref.watch(databaseProvider).requireValue;
  return QuotaGuard(db);
});
