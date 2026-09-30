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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/platform_channel/converter_channel.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../application/checkpoint_service.dart';
import '../application/convert_flow_controller.dart';

/// Kartu "Lanjutkan" untuk Home, atau SizedBox kosong kalau tidak ada
/// yang bisa dilanjutkan.
///
/// Mengembalikan `SizedBox.shrink()` - bukan `null` - supaya pemanggil
/// tidak perlu membungkus apa pun dan urutan widget tidak bergeser.
class ResumeSection extends ConsumerWidget {
  const ResumeSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobs = ref.watch(resumableJobsProvider);

    return jobs.maybeWhen(
      // Loading: tidak tampilkan apa-apa. Menampilkan skelet di Home
      // setiap kali aplikasi dibuka hanya menambah kedipan; yang penting
      // adalah kartu muncul kalau memang ada yang bisa dilanjutkan.
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      // `orElse` wajib ada walau semua cabang sudah ditangani: kalau
      // AsyncValue punya nilai baru di masa depan, `maybeWhen` akan
      // melempar, bukan men Diamonds diam-diam.
      orElse: () => const SizedBox.shrink(),
      data: (list) {
        if (list.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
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
    // Satu kartu untuk satu pekerjaan. Kalau ternyata butuh beberapa,
    // daftar penuh adalah pekerjaan terpisah, dan tampilan untuk beberapa
    // kartu sekaligus bisa dikerjakan terpisah.
    final job = jobs.first;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.rotateCcw, color: colors.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Konversi belum selesai',
                  style: AppTypography.body.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${job.sourceName} - ${job.elementSummary}, '
            '${job.displayPercent}% selesai',
            style: AppTypography.caption.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'Lanjutkan',
            icon: LucideIcons.play,
            onPressed: () => _resume(context, ref, job),
          ),
          const SizedBox(height: AppSpacing.xs),
          AppButton(
            label: 'Abaikan',
            variant: AppButtonVariant.secondary,
            onPressed: () => _abandon(context, ref, job),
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
    try {
      // Dipanggil lewat provider alur, bukan langsung ke native, supaya
      // progress, validasi, kuota, dan Riwayat tetap lewat satu jalur.
      await ref.read(resumeLauncherProvider)(job);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal melanjutkan: $e')),
      );
    }
  }

  Future<void> _abandon(
    BuildContext context,
    WidgetRef ref,
    ResumableJob job,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      // Logikanya ada di `abandonJobProvider`, bukan di sini. Widget
      // tidak boleh tahu bahwa ada dua sisi yang harus dibuang - kalau
      // suatu saat ditambah sisi ketiga, yang terlupa harus widget
      // yang memanggil provider, bukan isi provider-nya.
      await ref.read(abandonJobProvider)(job);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal membuang pekerjaan: $e')),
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
    final flow = ref.read(convertFlowProvider.notifier);
    await flow.resumeJob(
      path: job.sourcePath,
      checkpointId: job.id,
      displayName: job.sourceName,
    );
  },
);
