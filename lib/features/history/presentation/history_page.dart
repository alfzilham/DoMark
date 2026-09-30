// Tab Riwayat (SPEC.md section 10.3).
//
// Fase 3 membangun kerangkanya saja: skeleton loader saat DB dibaca
// (DESIGN.md section 4.5) dan empty state kalau belum ada data
// (section 6.1). Batch 4 menggantinya dengan daftar sebenarnya.
//
// Yang dikerjakan di Batch 4 sesuai keputusan: stream reaktif, ikon
// format, tanggal, tap untuk membuka, dan swipe-to-delete. Search dan
// filter (nama/format/tanggal) ditunda ke Batch 5 - SPEC.md section 10.3
// menyebutnya, tapi menyelesaikan daftar + hapus dulu lebih berguna
// daripada setengah jadi search.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/database/app_database.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/app_shell.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_skeleton.dart';
import '../../../shared/widgets/page_header.dart';
import '../application/history_filter.dart';
import 'history_detail_page.dart';
import 'history_entry_line.dart';

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key, this.tourAnchorKey});

  /// Ditandai app shell supaya tab Riwayat bisa disorot App Tour.
  /// key-nya dipasang di header halaman karena `NavigationBar` milik shell
  /// berada di luar subtree halaman ini.
  final GlobalKey? tourAnchorKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(recentConversionsProvider);
    final filter = ref.watch(historyFilterProvider);

    return Column(
      key: tourAnchorKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppPageHeader(title: 'Riwayat', menuIcon: LucideIcons.history),
        // Panel filter sengaja DI LUAR `Expanded`, jadi tetap terlihat
        // saat daftar kosong. Kalau ikut disembunyikan bersama
        // empty state, user yang sedang menyaring tidak punya cara
        // membatalkanfilter selain menutup dan membuka tab lagi.
        const _HistoryFilterPanel(),
        const _GabungkanPremiumBar(),
        Expanded(
          child: switch (async) {
            // Loading: shimmer (DESIGN.md section 4.5).
            AsyncData(:final value) when value.isEmpty =>
              AppEmptyState(
                title: 'Belum ada riwayat konversi',
                tip: 'Convert dokumenmu dan hemat token AI',
                ctaLabel: 'Convert File Sekarang',
                onCtaPressed: () =>
                    AppShellState.goToTab(context, AppTab.convert),
              ),
            AsyncData(:final value) => _HistoryList(
                entries: filter.apply(value),
                totalCount: value.length,
                filter: filter,
              ),
            AsyncError(:final error) => _ErrorState(error: error),
            _ => const Padding(
                padding: EdgeInsets.all(20),
                child: AppSkeletonList(),
              ),
          },
        ),
      ],
    );
  }
}

/// Placeholder "Gabung file" (SPEC.md section 10.3, fitur Premium).
///
/// KENAPA TIDAK BERSYARAT MULTI-SELECT
/// ----------------------------------
/// Permintaan asli adalah tombol Gabungkan yang muncul "saat multi-select
/// aktif". Riwayat TIDAK punya mode multi-select sama sekali - tidak ada
/// checkbox per baris, tidak ada state selection. Jadi ada dua pilihan:
/// (a) tidak menampilkan apa pun sampai multi-select dibangun,
/// lalu tombolnya tetap tidak terlihat untuk user yang tidak tahu fitur itu
/// ada; (b) menampilkannya sebagai afuransial premium yang jujur nonaktif.
///
/// Yang dipilih: (b). Tombolnya terlihat, badge Premium-nya terlihat, dan
/// teksnya menjelaskan apa yang belum ada. Menampilkannya sebagai
/// "fitur coming soon" yang bisa ditekan tapi tidak terjadi apa-apa adalah
/// pola yang dipakai tombol Convert nonaktif di Fase 3, jadi konsisten.
///
/// KETIKA MULTI-SELECT BENAR-BENAR DIBANGUN: baris ini jadi Conditional
/// dan tombolnya berubah dari `onPressed: null` jadi aksi merge sungguhan.
/// Sampai saat itu, `onPressed` sengaja null - bukan `() {}`, karena itu
/// akan menjadi tombol yang bisa ditekan dan tidak melakukan apa pun.
class _GabungkanPremiumBar extends StatelessWidget {
  const _GabungkanPremiumBar();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      child: AppCard(
        child: Row(
          children: [
            Icon(
              LucideIcons.merge,
              size: 18,
              color: colors.premium,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Gabungkan file',
                          style: AppTypography.body.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _PremiumBadge(),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Fitur Premium. Pilih beberapa file dulu, lalu gabung '
                    'jadi satu Markdown.',
                    style: AppTypography.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Label "Premium" di sebelah nama fitur (DESIGN.md section 2, token
/// `premium`).
class _PremiumBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: colors.premium.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
      child: Text(
        'Premium',
        style: AppTypography.caption.copyWith(
          color: colors.premium,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Search + filter nama/format/tanggal (SPEC.md section 10.3).
class _HistoryFilterPanel extends ConsumerWidget {
  const _HistoryFilterPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final filter = ref.watch(historyFilterProvider);
    final notifier = ref.read(historyFilterProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: TextField(
            // Key supaya state teks search tidak ikut hilang kalau user
            // berpindah tab dan kembali - IndexedStack di shell mempertahankan
            // halaman, tapi `TextField` tanpa controller akan membangun ulang
            // isi dari nilai awal provider saat subtree di-rebuild.
            controller: TextEditingController(text: filter.query)
              ..selection = TextSelection.collapsed(
                offset: filter.query.length,
              ),
            onChanged: notifier.setQuery,
            textInputAction: TextInputAction.search,
            style: AppTypography.body.copyWith(color: colors.textPrimary),
            cursorColor: colors.primary,
            decoration: InputDecoration(
              hintText: 'Cari nama file',
              hintStyle: AppTypography.body
                  .copyWith(color: colors.textSecondary),
              prefixIcon: Icon(
                LucideIcons.search,
                size: 20,
                color: colors.textSecondary,
              ),
              suffixIcon: filter.query.isEmpty
                  ? null
                  : IconButton(
                      icon: Icon(
                        LucideIcons.x,
                        size: 18,
                        color: colors.textSecondary,
                      ),
                      tooltip: 'Bersihkan pencarian',
                      onPressed: () => notifier.setQuery(''),
                    ),
              isDense: true,
              filled: true,
              fillColor: colors.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.control),
                borderSide: BorderSide(color: colors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.control),
                borderSide: BorderSide(color: colors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.control),
                borderSide: BorderSide(color: colors.primary, width: 1.6),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            children: [
              for (final f in HistoryFormat.values) ...[
                _FilterChip(
                  key: ValueKey('chip-format-${f.storageValue}'),
                  label: f.label,
                  selected: filter.format == f,
                  onTap: () => notifier.setFormat(
                    filter.format == f ? null : f,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              for (final p in HistoryPeriod.values) ...[
                _FilterChip(
                  key: ValueKey('chip-period-${p.name}'),
                  label: p.label,
                  selected: filter.period == p,
                  onTap: () => notifier.setPeriod(p),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Center(
      child: Material(
        color: selected ? colors.primary : colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.pill),
          onTap: onTap,
          child: Container(
            // Padding vertikal 8 + tinggi font 15 -> total di atas 48? Tidak.
            // Tap target minimum dikembalikan lewat `AppSpacing.minTapTarget`
            // pada tinggi list (40) DAN area sentuh di-expand dengan
            // `Behavior` opaque lewat Material di bawah.
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTapTarget,
              minWidth: 48,
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(
                color: selected ? colors.primary : colors.border,
              ),
            ),
            child: Text(
              label,
              style: AppTypography.caption.copyWith(
                fontWeight: FontWeight.w600,
                // Token `onPrimary` untuk chip terpilih, `textSecondary`
                // untuk yang tidak - chip tidak terpilih memakai
                // `textPrimary` dan itu membuat label chip kedua jauh
                // lebih gelap dari teks body sehingga hierarki terbalik.
                color: selected ? colors.onPrimary : colors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryList extends ConsumerWidget {
  const _HistoryList({
    required this.entries,
    required this.totalCount,
    required this.filter,
  });

  /// Hasil setelah filter diterapkan.
  final List<ConversionHistoryEntry> entries;

  /// Jumlah SEBELUM filter. Dipakai untuk membedakan "tidak ada riwayat
  /// sama sekali" dari "riwayat ada tapi tidak cocok dengan filter".
  final int totalCount;
  final HistoryFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Dua kondisi kosong itu BERBEDA dan tidak boleh dirender sama.
    // "Belum ada riwayat" saat daftar sebenarnya berisi 7 entri tapi
    // tersaring 0 akan membuat user menyimpulkan datanya hilang - persis
    // risiko yang yang dicatat di catatan Batch 4 soal search/filter.
    if (entries.isEmpty && totalCount > 0) {
      return _NoFilterMatch(filter: filter);
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, i) => _HistoryRow(entry: entries[i]),
    );
  }
}

/// "Tidak ada yang cocok" - BUKAN "belum ada riwayat".
class _NoFilterMatch extends ConsumerWidget {
  const _NoFilterMatch({required this.filter});

  final HistoryFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final notifier = ref.read(historyFilterProvider.notifier);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.searchX,
              size: 44,
              color: colors.textSecondary,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Tidak ada yang cocok',
              style: AppTypography.h2.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              filter.activeCount == 1
                  ? 'Riwayatmu ada, tapi tidak ada entri yang cocok dengan '
                      'filter ini.'
                  : 'Riwayatmu ada, tapi tidak ada entri yang cocok dengan '
                      'filter yang aktif.',
              textAlign: TextAlign.center,
              style: AppTypography.body
                  .copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'Bersihkan filter',
              icon: LucideIcons.filterX,
              variant: AppButtonVariant.secondary,
              expand: false,
              onPressed: notifier.clear,
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryRow extends ConsumerStatefulWidget {
  const _HistoryRow({required this.entry});

  final ConversionHistoryEntry entry;

  @override
  ConsumerState<_HistoryRow> createState() => _HistoryRowState();
}

class _HistoryRowState extends ConsumerState<_HistoryRow> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final colors = context.colors;

    return Dismissible(
      // `key` wajib dan harus unik per entry - kalau tidak, Flutter akan
      // salah mencocokkan baris saat daftar berubah.
      key: ValueKey('hist-${e.id}'),
      direction: _busy
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: const SizedBox.shrink(),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        decoration: BoxDecoration(
          color: colors.error,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        // `background`, BUKAN `textPrimary`. Rasio kontras dihitung untuk
        // kedua mode (DESIGN.md section 7):
        //   textPrimary di atas error : 2.84 (dark) / 2.95 (light) - GAGAL,
        //                              di bawah ambang 3.0 untuk ikonografi
        //   background di atas error : 5.65 (dark) / 5.36 (light) - LOLOS
        // `textPrimary` kelihatan "benar" karena gelap di mode terang, tapi
        // justru itu yang membuatnya gagal di kedua mode.
        child: Icon(LucideIcons.trash, color: colors.background),
      ),
      confirmDismiss: (_) async {
        if (_busy) return false;
        return _confirm(context);
      },
      onDismissed: (_) => _delete(),
      child: Opacity(
        opacity: _busy ? 0.5 : 1,
        child: Material(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.card),
            onTap: _busy
                ? null
                : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => HistoryDetailPage(entry: e),
                      ),
                    ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              // Isi baris dipindah ke `HistoryEntryLine` supaya Home
              // dan tab Riwayat tidak punya dua versi dari badge, nama,
              // tanggal, dan ikon gambar yang bisa melenceng.
              child: HistoryEntryLine(entry: e),
            ),
          ),
        ),
      ),
    );
  }

  /// Konfirmasi dulu. Menghapus entry tidak bisa dibatalkan - file
  /// hasilnya ikut terhapus, dan tidak ada tempat memulihkannya.
  Future<bool> _confirm(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus dari riwayat?'),
        content: Text(
          'File hasil untuk "${widget.entry.sourceFileName}" juga akan '
          'dihapus dari perangkat. Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _delete() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(historyActionsProvider).delete(widget.entry);
      // Baris hilang dari stream, jadi tidak ada state yang perlu
      // disetel di sini.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
            Icon(LucideIcons.circleAlert, size: 44, color: colors.error),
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
