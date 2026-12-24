// Kartu "Lanjutkan" di Home (SPEC.md section 10.1, butir tambahan).
//
// MENGAPA DI HOME, BUKAN DI RIYATAH
// -------------------------------
// Riwayat adalah daftar konversi yang SUDAH SELESAI: "nama file, tanggal
// convert, icon format asal" (SPEC.md section 10.3). Pekerjaan yang bisa
// di-resume belum jadi hasil, jadi tidak punya tanggal selesai dan tidak
// punya baris di sana. Memaksanya masuk berarti menulis baris Riwayat
// palsu untuk pekerjaan yang belum selesai, atau menambah daftar kedua
// dengan bentuk berbeda ke halaman yang spesifikasinya soal item selesai.
//
// Dan kasus UTAMANYA bukan "konversi gagal". Bukti di device: proses
// TIDAK selamat dari `am force-stop` (Chaquopy in-process), jadi tidak
// ada momen gagal, tidak ada catch block, tidak ada notifikasi. Checkpoint
// baru bisa ditemukan saat aplikasi dibuka lagi. Satu kartu di Home
// menutup kedua kasus: proses dibunuh DAN konversi gagal.
//
// KETIKA KARTU INI MUNCUL
// -----------------------
// HANYA kalau `resumableJobsProvider` mengembalikan isi tidak kosong, dan
// provider itu applying dua syarat sekaligus (lihat
// checkpoint_service.dart):
//   1. tabel checkpoint di Drift punya baris, DAN
//   2. Python punya payload untuk jobId yang sama.
// Dua-duanya wajib. Syarat pertama tanpa yang kedua akan menampilkan
// tombol yang gagal saat ditekan.
//
// APK dan DART bisa berbeda versi setelah update, jadi format yang tidak
// ada di daftar akan disembunyikan, bukan ditampilkan lalu gagal.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/services/platform/converter_channel.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/services/checkpoint_service.dart';
import 'package:domark/controllers/convert/convert_flow_controller.dart';
import 'package:domark/views/convert/resume_foreground_refresh.dart';

/// Kartu "Lanjutkan" untuk Home, atau SizedBox kosong kalau tidak ada
/// yang bisa dilanjutkan.
///
/// Mengembalikan `SizedBox.shrink()` - bukan `null` - supaya pemanggil
/// tidak perlu membungkus apa pun dan urutan widget tidak bergeser.

bool _stuckReported = false;
DateTime? _loadingSince;

/// Berapa lama `resumableJobsProvider` boleh tetap `loading` sebelum
/// dilaporkan SEKALI.
///
/// Diperiksa di setiap build, BUKAN lewat `Timer`. Alasannya teknis dan
/// bukan selera: `flutter test` menganggap setiap `Timer` yang masih
/// hidup saat test selesai sebagai kegagalan ("A Timer is still pending
/// even after the widget tree was disposed"), dan widget test tidak selalu
/// meng-unmount widget-nya - jadi `dispose()` tidak bisa diandalkan untuk
/// membatalkan timer._ITu membuat tiga test widget yang tidak melakukan
/// apa-apa yang salah ikut gagal.
///
/// Batas kesadarannya harus jujur: ini hanya melapor kalau ada build
/// SETELAH ambang terlewati. Kalau provider benar-benar beku tanpa frame
/// lagi, ini tidak akan melapor - dan itu memang tidak bisa dihindari
/// tanpa timer. Kasus yang paling mungkin (panggilan native menggantung)
/// sudah ditutup terpisah oleh `kNativeCallTimeout` di
/// [ConverterChannel], yang mengubahnya jadi error dan dilaporkan oleh
/// cabang `error:` di bawah.
const Duration resumeStuckAfter = Duration(seconds: 8);

/// Dilaporkan begitu provider terlihat `loading` selama [resumeStuckAfter].
void reportResumeStuckLoading() {
  if (_stuckReported) return;
  final since = _loadingSince;
  if (since == null) return;
  final elapsed = DateTime.now().difference(since);
  if (elapsed < resumeStuckAfter) return;
  _stuckReported = true;
  FlutterError.reportError(
    FlutterErrorDetails(
      exception: StateError(
        'resumableJobsProvider sudah loading selama '
        '${elapsed.inSeconds} detik tanpa selesai. Kartunya tidak akan '
        'pernah dirender, dan tidak ada error yang menjelaskan kenapa.',
      ),
      library: 'domark/resume_ui',
      context: ErrorDescription('resume provider menggantung'),
    ),
  );
}

/// Awali pengukuran ulang dari frame `loading` yang sekarang.
void beginResumeStuckWatch() {
  _loadingSince ??= DateTime.now();
  _stuckReported = false;
}

/// Batalkan pengukuran. Dipanggil begitu provider selesai dan saat widget
/// dilepas, supaya pengukuran tidak|Publication ulang ke pemakaian berikutnya.
void resetResumeStuckWatch() {
  _loadingSince = null;
  _stuckReported = false;
}

class ResumeSection extends ConsumerStatefulWidget {
  const ResumeSection({super.key});

  @override
  ConsumerState<ResumeSection> createState() => _ResumeSectionState();
}

class _ResumeSectionState extends ConsumerState<ResumeSection>
    with ResumeForegroundRefresh {
  @override
  void dispose() {
    resetResumeStuckWatch();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final jobs = ref.watch(resumableJobsProvider);

    return jobs.maybeWhen(
      // Loading: tidak tampilkan apa-apa. Menampilkan skelet di Home
      // setiap kali aplikasi dibuka hanya menambah kedipan; yang penting
      // adalah kartu muncul kalau memang ada yang bisa dilanjutkan.
      //
      // TAPI kalau menggantung selamanya, itu keadaan yang tidak terlihat
      // dan tidak bisa dibedakan dari "memang tidak ada yang bisa
      // dilanjutkan" - keduanya merender nol piksel tanpa error.
      // App dibuka dingin tepat setelah `am force-stop`, jadi Chaquopy
      // harus init Python dari nol dan panggilan native bisa masuk
      // persis saat Home di-build. Kalau panggilan itu tidak pernah
      // selesai, tanpa laporan tidak ada yang bisa membuktikannya.
      loading: () {
        beginResumeStuckWatch();
        reportResumeStuckLoading();
        return const SizedBox.shrink();
      },
      // Error: TETAP shrink supaya Home tidak crash dan tidak ada yang
      // berubah untuk user. Tapi error-nya DILAPORKAN dulu.
      //
      // Versi lama merender `SizedBox.shrink()` tanpa jejak, dan itulah
      // yang membuat diagnosis dua hari lalu berhenti: provider yang
      // melempar dan daftar kosong menghasilkan layar yang identik, dan
      // logcat kosong. Menelan error menutup bukti, bukan hanya tampilan.
      error: (error, stack) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'domark/resume_ui',
            context: ErrorDescription(
              'resumableJobsProvider gagal - kartu Lanjutkan dirender '
              'sebagai nol piksel, jadi penyebabnya hanya terlihat di sini',
            ),
          ),
        );
        resetResumeStuckWatch();
        return const SizedBox.shrink();
      },
      // `orElse` wajib ada walau semua cabang sudah ditangani: kalau
      // AsyncValue punya nilai baru di masa depan, `maybeWhen` akan
      // melempar, bukan melDiamkan diri.
      orElse: () => const SizedBox.shrink(),
      data: (list) {
        resetResumeStuckWatch();
        if (list.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _ResumeCard(jobs: list),
        );
      },
    );
  }
}

class _ResumeCard extends ConsumerWidget {
  const _ResumeCard({required this.jobs});

  final List<ResumableJob> jobs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    // Satu kartu untuk satu pekerjaan. Kalau ternyata butuh beberapa,
    // daftar penuh adalah pekerjaan terpisah, dan tampilan untuk beberapa
    // kartu sekaligus bisa dikerjakan terpisah.
    final job = jobs.first;
    final busy = ref.watch(homeResumeInFlightProvider);

    return DmCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DmFormatTile(job.sourceName.split('.').last, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DmText(l10n.resumeTitle, weight: FontWeight.w700),
                    DmText(
                      l10n.resumeJobSummary(job.sourceName, job.elementSummary),
                      size: 12.5,
                      color: colors.textSecondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: (job.displayPercent / 100).clamp(0.0, 1.0),
              minHeight: 10,
              color: colors.gold,
              backgroundColor: colors.backgroundAlternate,
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: l10n.actionContinue,
                  // NON-AKTIF selama resume berjalan. Tombol yang bisa
                  // ditekan tanpa efek apa pun adalah penyebab user menekan
                  // 31 kali: tidak ada umpan balik sama sekali.
                  onPressed: busy ? null : () => _resume(context, ref, job),
                ),
              ),
              const SizedBox(width: 8),
              AppButton(
                label: busy ? l10n.actionCancelConversion : l10n.resumeAbandon,
                variant: AppButtonVariant.text,
                expand: false,
                onPressed: busy
                    ? () => ref.read(convertFlowProvider.notifier).cancel()
                    : () => _abandon(context, ref, job),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _resume(
    BuildContext context,
    WidgetRef ref,
    ResumableJob job,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    try {
      // Dipanggil lewat provider alur, bukan langsung ke native, supaya
      // progress, validasi, kuota, dan Riwayat tetap lewat satu jalur.
      await ref.read(resumeLauncherProvider)(job);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.resumeFailed(e.toString()))),
      );
    }
  }

  Future<void> _abandon(
    BuildContext context,
    WidgetRef ref,
    ResumableJob job,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    try {
      // Logikanya ada di `abandonJobProvider`, bukan di sini. Widget
      // tidak boleh tahu bahwa ada dua sisi yang harus dibuang - kalau
      // suatu saat ditambah sisi ketiga, yang terlupa harus widget
      // yang memanggil provider, bukan isi provider-nya.
      await ref.read(abandonJobProvider)(job);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.resumeAbandonFailed(e.toString()))),
      );
    }
  }
}

/// Aksi "Lanjutkan": meneruskan ke alur konversi yang sudah ada.
///
/// Dipisah ke provider supaya widget tidak perlu tahu detail alurnya,
/// dan supaya tes bisa menggantinya tanpa menyentuh channel native.
final resumeLauncherProvider = Provider<Future<void> Function(ResumableJob)>(
  (ref) => (job) async {
    // Nyalakan penanda SEBELUM menjalankan alur. Listener navigasi di
    // Home membaca penanda ini, dan `resumeJob()` baru mengubah stage ke
    // `done`/`failed` SESUDAH konversi selesai - jadi penanda harus hidup
    // selama itu.
    ref.read(homeResumeInFlightProvider.notifier).markBusy(true);
    try {
      final flow = ref.read(convertFlowProvider.notifier);
      await flow.resumeJob(
        path: job.sourcePath,
        checkpointId: job.id,
        displayName: job.sourceName,
        sourceSize: job.sourceSize,
      );
    } finally {
      ref.read(homeResumeInFlightProvider.notifier).markBusy(false);
    }
  },
);

/// Benar saat ada resume yang **dijalankan dari Home**.
///
/// Kenapa perlu flag dan tidak cukup melihat `stage` saja: `Home` dan
/// `ConfirmConvertPage` sama-sama tetap hidup di nav stack saat user
/// mengonversi lewat picker. Tanpa flag, satu konversi yang selesai akan
/// menavigate DUA kali: sekali dari halaman konfirmasi, sekali lagi dari
/// Home yang ada di bawahnya - dan user melihat halaman hasil dua kali
/// berturut-turut.
class _HomeResumeInFlight extends Notifier<bool> {
  @override
  bool build() => false;

  /// Setter eksplisit. `state` sendiri `protected`, jadi menulisnya dari
  /// luar kelas tidak bisa - supaya perubahan status ini terlihat sebagai
  /// keputusan, bukan penulisan diam-diam.
  void markBusy(bool value) => state = value;
}

final homeResumeInFlightProvider = NotifierProvider<_HomeResumeInFlight, bool>(
  _HomeResumeInFlight.new,
);
