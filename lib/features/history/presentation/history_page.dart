// Tab Riwayat (SPEC.md section 10.3).
//
// Isi lengkap (daftar konversi dari database, buka .md/.zip, gabung file
// premium) dikerjakan di Fase 4. Fase 3 butuh dua hal dari halaman ini:
//   1. Skeleton loader (DESIGN.md section 4.5 menyebut Tab Riwayat sebagai
//      salah satu tempat skeleton dipakai)
//   2. Empty state (DESIGN.md section 6.1: ilustrasi line-art + teks utama
//      + CTA "Convert File Sekarang" + tip singkat)
//
// Keduanya ditampilkan berurutan supaya benar-benar terbukti di device:
// skeleton saat membaca DB, lalu empty state setelah data masuk.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/app_shell.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_skeleton.dart';
import '../../../shared/widgets/page_header.dart';

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key, this.tourAnchorKey});

  /// Ditandai app shell supaya tab Riwayat bisa disorot App Tour.
  /// key-nya dipasang di header halaman karena `NavigationBar` milik shell
  /// berada di luar subtree halaman ini.
  final GlobalKey? tourAnchorKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final async = ref.watch(recentConversionsProvider);

    return Column(
      key: tourAnchorKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(title: 'Riwayat', icon: Icons.history_outlined),
        Expanded(
          child: switch (async) {
            // Loading: shimmer (DESIGN.md section 4.5).
            AsyncData(:final value) when value.isEmpty =>
              AppEmptyState(
                title: 'Belum ada riwayat konversi',
                tip: 'Convert dokumen mu dan hemat token AI',
                ctaLabel: 'Convert File Sekarang',
                onCtaPressed: () => AppShellState.goToTab(context, AppTab.convert),
              ),
            AsyncData(:final value) => _HistoryList(entries: value),
            AsyncError(:final error) => _ErrorState(error: error),
            _ => const Padding(
              padding: EdgeInsets.all(20),
              child: AppSkeletonList(),
            ),
          },
        ),
        if (async.hasValue && async.requireValue.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              'Fase 4 akan menampilkan daftar lengkap di sini.',
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(color: colors.textSecondary),
            ),
          ),
      ],
    );
  }
}

class _HistoryList extends StatelessWidget {
  const _HistoryList({required this.entries});

  final List<ConversionHistoryEntry> entries;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, i) {
        final e = entries[i];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              e.sourceFileName,
              style: AppTypography.body.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${e.sourceFormat.toUpperCase()} - ${e.characterCount} karakter',
              style: AppTypography.caption.copyWith(color: colors.textSecondary),
            ),
          ],
        );
      },
    );
  }
}

/// DESIGN.md section 6.2 - error state merah standar + ikon warning.
class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 44, color: colors.error),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Gagal memuat riwayat',
              style: AppTypography.h2.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

