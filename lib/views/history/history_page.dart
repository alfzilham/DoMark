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

import 'package:domark/l10n/current_l10n.dart';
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
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/app_line_art.dart';
import 'package:domark/views/history/delete_dialog.dart';
import 'package:domark/views/preview/preview_page.dart';
import 'package:domark/views/widgets/app_empty_state.dart';
import 'package:domark/views/widgets/app_skeleton.dart';
import 'package:domark/views/widgets/page_header.dart';
import 'package:domark/controllers/history/history_filter.dart';
import 'package:domark/views/history/history_detail_page.dart';
import 'package:domark/views/history/history_entry_line.dart';
import 'package:domark/views/history/history_merge_page.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});
  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  final Map<int, ConversionHistoryEntry> _selected = {};
  bool _selectionMode = false;

  /// Entry yang dipratinjau di panel kanan (tablet).
  int? _previewId;

  @override
  void initState() {
    super.initState();
    historySelecting.addListener(_onSelectingChanged);
  }

  @override
  void dispose() {
    historySelecting.removeListener(_onSelectingChanged);
    super.dispose();
  }

  /// Back sistem mematikan mode pilih lewat shell.
  void _onSelectingChanged() {
    if (historySelecting.value || !_selectionMode || !mounted) return;
    setState(() {
      _selectionMode = false;
      _selected.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(recentConversionsProvider);
    final filter = ref.watch(historyFilterProvider);
    final l10n = AppLocalizations.of(context);
    final all = async.asData?.value ?? const <ConversionHistoryEntry>[];
    final shown = filter.apply(all);
    final tablet = isTabletWidth(context);
    ConversionHistoryEntry? preview;
    if (tablet && !_selectionMode && shown.isNotEmpty) {
      preview = shown.firstWhere(
        (e) => e.id == _previewId,
        orElse: () => shown.first,
      );
    }

    final list = CustomScrollView(
      slivers: [
        // Filter ikut dapat digulir pada layar pendek atau saat skala teks
        // sistem diperbesar.
        const SliverToBoxAdapter(child: _HistoryFilterPanel()),
        switch (async) {
          AsyncData(:final value) when value.isEmpty => SliverFillRemaining(
            hasScrollBody: true,
            child: _empty(context),
          ),
          AsyncData() when shown.isEmpty => SliverFillRemaining(
            hasScrollBody: true,
            child: _NoFilterMatch(filter: filter),
          ),
          AsyncData() => SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            sliver: SliverList.separated(
              itemCount: shown.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final entry = shown[i];
                return _HistoryRow(
                  key: ValueKey('row-${entry.id}'),
                  entry: entry,
                  selectionMode: _selectionMode,
                  selected: _selected.containsKey(entry.id),
                  onToggleSelection: () => _toggleSelection(entry),
                  onOpen: tablet
                      ? () => setState(() => _previewId = entry.id)
                      : () => _openDetail(entry),
                );
              },
            ),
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
    );

    final emptyHistory = async.asData != null && all.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_selectionMode)
          AppPageHeader(
            title: l10n.historySelectedCount(_selected.length),
            onClose: _cancelSelection,
          )
        else
          AppPageHeader(
            title: l10n.navHistory,
            actions: [
              if (all.isNotEmpty)
                DmIconButton(
                  icon: LucideIcons.combine,
                  tooltip: l10n.historyChooseFiles,
                  onPressed: _startSelection,
                ),
            ],
          ),
        Expanded(
          child: emptyHistory
              ? _empty(context)
              : preview == null
              ? list
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 370, child: list),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 20, bottom: 20),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ResultPreviewPane(
                            outputPath: preview.outputPath,
                            onDetail: () => _openDetail(preview!),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
        if (_selectionMode)
          DmBottomActions(
            children: [
              AppButton(
                label: l10n.historyMergeCount(_selected.length),
                icon: LucideIcons.combine,
                size: AppButtonSize.large,
                onPressed: _selected.length >= 2 ? _openMergePage : null,
              ),
            ],
          ),
      ],
    );
  }

  Widget _empty(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppEmptyState(
      title: l10n.emptyHistoryTitle,
      tip: l10n.emptyHistoryTip,
      ctaLabel: l10n.actionPickFile,
      ctaIcon: LucideIcons.fileUp,
      onCtaPressed: () => AppShellState.goToTab(context, AppTab.convert),
      illustration: Container(
        width: 140,
        height: 140,
        decoration: BoxDecoration(
          color: context.colors.goldSoft,
          shape: BoxShape.circle,
        ),
        child: const AppLineArtLogo(size: 80),
      ),
    );
  }

  void _openDetail(ConversionHistoryEntry entry) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => HistoryDetailPage(entry: entry)),
    );
  }

  void _startSelection() {
    historySelecting.value = true;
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
    historySelecting.value = false;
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

/// Search, periode, dan format (SPEC.md section 10.3).
class _HistoryFilterPanel extends ConsumerStatefulWidget {
  const _HistoryFilterPanel();

  @override
  ConsumerState<_HistoryFilterPanel> createState() =>
      _HistoryFilterPanelState();
}

class _HistoryFilterPanelState extends ConsumerState<_HistoryFilterPanel> {
  late final TextEditingController _query = TextEditingController(
    text: ref.read(historyFilterProvider).query,
  );

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final filter = ref.watch(historyFilterProvider);
    final notifier = ref.read(historyFilterProvider.notifier);
    final l10n = AppLocalizations.of(context);
    if (_query.text != filter.query) {
      _query.value = TextEditingValue(
        text: filter.query,
        selection: TextSelection.collapsed(offset: filter.query.length),
      );
    }
    OutlineInputBorder border(Color color, [double width = 1.5]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.pill),
          borderSide: BorderSide(color: color, width: width),
        );

    Widget strip(List<Widget> chips) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          for (final (i, chip) in chips.indexed) ...[
            if (i > 0) const SizedBox(width: 6),
            chip,
          ],
        ],
      ),
    );

    // Board "history_nomatch": saat tidak ada yang cocok, "Bersihkan filter"
    // sudah ada, jadi tombol hapus di kotak cari tidak ditampilkan.
    final all = ref.watch(recentConversionsProvider).asData?.value;
    final nothingMatches =
        all != null && all.isNotEmpty && filter.apply(all).isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: TextField(
            controller: _query,
            onChanged: notifier.setQuery,
            textInputAction: TextInputAction.search,
            style: AppTypography.body.copyWith(color: colors.textPrimary),
            cursorColor: colors.primary,
            decoration: InputDecoration(
              hintText: l10n.historySearchHint,
              prefixIcon: Icon(
                LucideIcons.search,
                size: 19,
                color: colors.textSecondary,
              ),
              suffixIcon: filter.query.isEmpty || nothingMatches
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
              filled: true,
              fillColor: colors.surface,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: border(colors.edge),
              enabledBorder: border(colors.edge),
              focusedBorder: border(colors.primary, 2),
            ),
          ),
        ),
        strip([
          for (final p in HistoryPeriod.values)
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
        ]),
        const SizedBox(height: 4),
        strip([
          _FilterChip(
            key: const ValueKey('chip-format-all'),
            label: l10n.historyFormatAll,
            selected: filter.format == null,
            onTap: () => notifier.setFormat(null),
          ),
          for (final f in HistoryFormat.values)
            _FilterChip(
              key: ValueKey('chip-format-${f.storageValue}'),
              label: f == HistoryFormat.merge
                  ? l10n.historyFormatCombined
                  : f.label,
              selected: filter.format == f,
              onTap: () => notifier.setFormat(filter.format == f ? null : f),
            ),
        ]),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// Chip pil: tinggi tampak 40, area sentuh 48.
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
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: DmChip(label: label, selected: selected, onTap: onTap, padding: 11),
  );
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

    return DmCenter(
      children: [
        const DmTile(LucideIcons.searchX, size: 92),
        DmText(
          l10n.historyNoFilterMatch,
          size: 22,
          weight: FontWeight.w700,
          align: TextAlign.center,
        ),
        DmText(
          filter.activeCount == 1
              ? l10n.historyNoFilterMatchSingular
              : l10n.historyNoFilterMatchPlural,
          align: TextAlign.center,
          color: colors.textSecondary,
        ),
        AppButton(
          label: l10n.historyClearFilter,
          icon: LucideIcons.x,
          variant: AppButtonVariant.secondary,
          expand: false,
          onPressed: notifier.clear,
        ),
      ],
    );
  }
}

class _HistoryRow extends ConsumerStatefulWidget {
  const _HistoryRow({
    super.key,
    required this.entry,
    required this.selectionMode,
    required this.selected,
    required this.onToggleSelection,
    required this.onOpen,
  });

  final ConversionHistoryEntry entry;
  final bool selectionMode;
  final bool selected;
  final VoidCallback onToggleSelection;
  final VoidCallback onOpen;

  @override
  ConsumerState<_HistoryRow> createState() => _HistoryRowState();
}

class _HistoryRowState extends ConsumerState<_HistoryRow> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final selecting = widget.selectionMode;

    return Dismissible(
      // `key` wajib unik per entry.
      key: ValueKey('hist-${e.id}'),
      direction: _busy || selecting
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: const SizedBox.shrink(),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: colors.error,
          borderRadius: BorderRadius.circular(AppRadii.listRow),
        ),
        // `background`, BUKAN `textPrimary`: kontras di atas error hanya
        // lolos dengan warna latar, di kedua mode (DESIGN.md section 7).
        child: Icon(LucideIcons.trash2, color: colors.background),
      ),
      confirmDismiss: (_) async {
        if (_busy) return false;
        return confirmDeleteHistory(context, e.sourceFileName);
      },
      onDismissed: (_) => _delete(),
      child: Opacity(
        opacity: _busy ? 0.5 : 1,
        child: HistoryEntryLine(
          entry: e,
          selected: selecting && widget.selected,
          onTap: _busy
              ? null
              : selecting
              ? widget.onToggleSelection
              : widget.onOpen,
          trailing: selecting
              ? Semantics(
                  label: l10n.historySelectOne(e.sourceFileName),
                  child: Checkbox(
                    value: widget.selected,
                    shape: const CircleBorder(),
                    onChanged: _busy ? null : (_) => widget.onToggleSelection(),
                  ),
                )
              : DmIconButton(
                  icon: LucideIcons.trash2,
                  tooltip: l10n.historyDeleteOne(e.sourceFileName),
                  filled: false,
                  color: colors.textSecondary,
                  onPressed: _busy
                      ? null
                      : () async {
                          final ok = await confirmDeleteHistory(
                            context,
                            e.sourceFileName,
                          );
                          if (ok && mounted) await _delete();
                        },
                ),
        ),
      ),
    );
  }

  Future<void> _delete() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(historyActionsProvider).delete(widget.entry);
      // Baris hilang dari stream, jadi tidak ada state yang perlu disetel.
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
              currentL10n.historyLoadFailed,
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
