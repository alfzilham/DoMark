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

import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/models/database/app_database.dart';
import 'package:domark/views/navigation/app_routes.dart';
import 'package:domark/views/navigation/app_shell.dart';
import 'package:domark/controllers/history/history_providers.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/app_card.dart';
import 'package:domark/views/widgets/app_empty_state.dart';
import 'package:domark/views/widgets/app_premium_badge.dart';
import 'package:domark/views/widgets/app_skeleton.dart';
import 'package:domark/views/widgets/page_header.dart';
import 'package:domark/controllers/history/history_filter.dart';
import 'package:domark/controllers/subscription/premium_access_provider.dart';
import 'package:domark/views/subscription/subscription_page.dart';
import 'package:domark/views/history/history_detail_page.dart';
import 'package:domark/views/history/history_entry_line.dart';
import 'package:domark/views/history/history_merge_page.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key, this.tourAnchorKey});

  /// Ditandai app shell supaya tab Riwayat bisa disorot App Tour.
  /// key-nya dipasang di header halaman karena `NavigationBar` milik shell
  /// berada di luar subtree halaman ini.
  final GlobalKey? tourAnchorKey;

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  final Map<int, ConversionHistoryEntry> _selected = {};
  bool _selectionMode = false;

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final async = ref.watch(recentConversionsProvider);
    final filter = ref.watch(historyFilterProvider);
    final hasPremiumAccess = ref.watch(premiumAccessProvider);
    final l10n = AppLocalizations.of(context);

    return Column(
      key: widget.tourAnchorKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(title: l10n.navHistory, menuIcon: LucideIcons.history),
        Expanded(
          child: CustomScrollView(
            slivers: [
              // Filter dan tindakan gabung ikut dapat digulir pada layar
              // pendek atau saat skala teks sistem diperbesar.
              const SliverToBoxAdapter(child: _HistoryFilterPanel()),
              SliverToBoxAdapter(
                child: _GabungkanPremiumBar(
                  selectionMode: _selectionMode,
                  selectedCount: _selected.length,
                  onPressed: () => _onMergePressed(hasPremiumAccess),
                  onCancel: _selectionMode ? _cancelSelection : null,
                  onMerge: _selected.length >= 2 ? _openMergePage : null,
                ),
              ),
              switch (async) {
                AsyncData(:final value) when value.isEmpty =>
                  SliverFillRemaining(
                    hasScrollBody: true,
                    child: AppEmptyState(
                      title: l10n.emptyHistoryTitle,
                      tip: l10n.emptyHistoryTip,
                      ctaLabel: l10n.actionConvertFileNow,
                      onCtaPressed: () =>
                          AppShellState.goToTab(context, AppTab.convert),
                    ),
                  ),
                AsyncData(:final value) => _HistoryListSliver(
                  entries: filter.apply(value),
                  totalCount: value.length,
                  filter: filter,
                  selectionMode: _selectionMode,
                  selectedIds: _selected.keys.toSet(),
                  onToggleSelection: _toggleSelection,
                ),
                AsyncError(:final error) => SliverFillRemaining(
                  hasScrollBody: true,
                  child: _ErrorState(error: error),
                ),
                _ => const SliverFillRemaining(
                  hasScrollBody: true,
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: AppSkeletonList(),
                  ),
                ),
              },
            ],
          ),
        ),
      ],
    );
  }

  void _onMergePressed(bool hasPremiumAccess) {
    if (!hasPremiumAccess) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const SubscriptionPage()));
      return;
    }
    setState(() {
      _selectionMode = true;
      _selected.clear();
    });
  }

  void _toggleSelection(ConversionHistoryEntry entry) {
    setState(() {
      if (_selected.containsKey(entry.id)) {
        _selected.remove(entry.id);
      } else {
        _selected[entry.id] = entry;
      }
    });
  }

  void _cancelSelection() {
    setState(() {
      _selectionMode = false;
      _selected.clear();
    });
  }

  Future<void> _openMergePage() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => HistoryMergePage(entries: _selected.values.toList()),
      ),
    );
    if (created == true && mounted) _cancelSelection();
  }
}

/// Kontrol pemilihan dan tindakan Gabung File (SPEC.md section 10.3).
class _GabungkanPremiumBar extends StatelessWidget {
  const _GabungkanPremiumBar({
    required this.selectionMode,
    required this.selectedCount,
    required this.onPressed,
    required this.onCancel,
    required this.onMerge,
  });

  final bool selectionMode;
  final int selectedCount;
  final VoidCallback onPressed;
  final VoidCallback? onCancel;
  final VoidCallback? onMerge;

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
            Icon(LucideIcons.merge, size: 18, color: colors.premium),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          selectionMode
                              ? AppLocalizations.of(context).historyMergeChoose
                              : AppLocalizations.of(context).historyMergeTitle,
                          style: AppTypography.body.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      const AppPremiumBadge(),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    selectionMode
                        ? AppLocalizations.of(context)
                              .historyMergeSelected(selectedCount)
                        : AppLocalizations.of(context).historyMergeDescription,
                    style: AppTypography.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            if (selectionMode) ...[
              IconButton(
                tooltip: AppLocalizations.of(context).historyChooseCancel,
                onPressed: onCancel,
                icon: const Icon(Icons.close),
              ),
              IconButton(
                tooltip: AppLocalizations.of(context).historyChooseContinue,
                onPressed: onMerge,
                icon: const Icon(Icons.arrow_forward),
              ),
            ] else
              IconButton(
                tooltip: AppLocalizations.of(context).historyChooseFiles,
                onPressed: onPressed,
                icon: const Icon(Icons.library_add_check),
              ),
          ],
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
    final l10n = AppLocalizations.of(context);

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
            controller: TextEditingController(
              text: filter.query,
            )..selection = TextSelection.collapsed(offset: filter.query.length),
            onChanged: notifier.setQuery,
            textInputAction: TextInputAction.search,
            style: AppTypography.body.copyWith(color: colors.textPrimary),
            cursorColor: colors.primary,
            decoration: InputDecoration(
              hintText: l10n.historySearchHint,
              hintStyle: AppTypography.body.copyWith(
                color: colors.textSecondary,
              ),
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
                      tooltip: l10n.historyClearSearch,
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
                  label: f == HistoryFormat.merge
                      ? l10n.historyFormatCombined
                      : f.label,
                  selected: filter.format == f,
                  onTap: () =>
                      notifier.setFormat(filter.format == f ? null : f),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              for (final p in HistoryPeriod.values) ...[
                _FilterChip(
                  key: ValueKey('chip-period-${p.name}'),
                  label: switch (p) {
                    HistoryPeriod.all => l10n.historyPeriodAll,
                    HistoryPeriod.today => l10n.historyPeriodToday,
                    HistoryPeriod.week => l10n.historyPeriodWeek,
                    HistoryPeriod.month => l10n.historyPeriodMonth,
                  },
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

class _HistoryListSliver extends ConsumerWidget {
  const _HistoryListSliver({
    required this.entries,
    required this.totalCount,
    required this.filter,
    required this.selectionMode,
    required this.selectedIds,
    required this.onToggleSelection,
  });

  /// Hasil setelah filter diterapkan.
  final List<ConversionHistoryEntry> entries;

  /// Jumlah SEBELUM filter. Dipakai untuk membedakan "tidak ada riwayat
  /// sama sekali" dari "riwayat ada tapi tidak cocok dengan filter".
  final int totalCount;
  final HistoryFilter filter;
  final bool selectionMode;
  final Set<int> selectedIds;
  final ValueChanged<ConversionHistoryEntry> onToggleSelection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Dua kondisi kosong itu BERBEDA dan tidak boleh dirender sama.
    // "Belum ada riwayat" saat daftar sebenarnya berisi 7 entri tapi
    // tersaring 0 akan membuat user menyimpulkan datanya hilang - persis
    // risiko yang yang dicatat di catatan Batch 4 soal search/filter.
    if (entries.isEmpty && totalCount > 0) {
      return SliverFillRemaining(
        hasScrollBody: true,
        child: _NoFilterMatch(filter: filter),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, i) {
          if (i.isOdd) return const SizedBox(height: AppSpacing.sm);
          final entry = entries[i ~/ 2];
          return _HistoryRow(
            entry: entry,
            selectionMode: selectionMode,
            selected: selectedIds.contains(entry.id),
            onToggleSelection: () => onToggleSelection(entry),
          );
        }, childCount: entries.isEmpty ? 0 : entries.length * 2 - 1),
      ),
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
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(historyFilterProvider.notifier);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.searchX, size: 44, color: colors.textSecondary),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.historyNoFilterMatch,
              style: AppTypography.h2.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              filter.activeCount == 1
                  ? l10n.historyNoFilterMatchSingular
                  : l10n.historyNoFilterMatchPlural,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: l10n.historyClearFilter,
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
  const _HistoryRow({
    required this.entry,
    required this.selectionMode,
    required this.selected,
    required this.onToggleSelection,
  });

  final ConversionHistoryEntry entry;
  final bool selectionMode;
  final bool selected;
  final VoidCallback onToggleSelection;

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
          : widget.selectionMode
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
                : widget.selectionMode
                ? widget.onToggleSelection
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
              child: Row(
                children: [
                  if (widget.selectionMode)
                    Checkbox(
                      value: widget.selected,
                      onChanged: _busy
                          ? null
                          : (_) => widget.onToggleSelection(),
                    ),
                  Expanded(child: HistoryEntryLine(entry: e)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Konfirmasi dulu. Menghapus entry tidak bisa dibatalkan - file
  /// hasilnya ikut terhapus, dan tidak ada tempat memulihkannya.
  Future<bool> _confirm(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.historyDeleteTitle),
        content: Text(l10n.historyDeleteMessage(widget.entry.sourceFileName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.actionDelete),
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
