import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/models/database/app_database.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/page_header.dart';
import 'package:domark/controllers/history/history_merge_controller.dart';

class HistoryMergePage extends ConsumerStatefulWidget {
  const HistoryMergePage({super.key, required this.entries});

  final List<ConversionHistoryEntry> entries;

  @override
  ConsumerState<HistoryMergePage> createState() => _HistoryMergePageState();
}

class _HistoryMergePageState extends ConsumerState<HistoryMergePage> {
  late final List<ConversionHistoryEntry> _entries = [...widget.entries];
  final _titleController = TextEditingController(text: 'Gabungan dokumen');
  bool _includeToc = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: l10n.mergePageTitle,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: ListView(
                children: [
                  DmColumn(
                    gap: 11,
                    children: [
                      DmText(
                        l10n.mergeOutputTitle,
                        size: 13,
                        weight: FontWeight.w700,
                      ),
                      TextField(
                        controller: _titleController,
                        enabled: !_saving,
                        maxLength: 120,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: l10n.mergeTitleHint,
                          counterText: '',
                        ),
                      ),
                      DmSectionHead(l10n.mergeOrderTitle),
                      DmText(
                        l10n.mergeReorderHint,
                        size: 13,
                        color: colors.textSecondary,
                      ),
                      ReorderableListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        itemCount: _entries.length,
                        onReorderItem: _reorder,
                        itemBuilder: (context, index) {
                          final entry = _entries[index];
                          return Padding(
                            key: ValueKey(entry.id),
                            padding: const EdgeInsets.only(bottom: 10),
                            child: DmRow(
                              lead: DmFormatTile(entry.sourceFormat),
                              title: entry.sourceFileName,
                              subtitle: l10n.mergeOrderNumber(index + 1),
                              trailing: ReorderableDragStartListener(
                                index: index,
                                child: Tooltip(
                                  message: l10n.mergeDragTooltip(
                                    entry.sourceFileName,
                                  ),
                                  child: SizedBox(
                                    width: AppSpacing.minTapTarget,
                                    height: AppSpacing.minTapTarget,
                                    child: Icon(
                                      LucideIcons.gripVertical,
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      DmCard(
                        radius: AppRadii.listRow,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: DmText(
                            l10n.mergeIncludeToc,
                            weight: FontWeight.w700,
                          ),
                          subtitle: DmText(
                            l10n.mergeTocDescription,
                            size: 12.5,
                            color: colors.textSecondary,
                          ),
                          value: _includeToc,
                          onChanged: _saving
                              ? null
                              : (value) => setState(() => _includeToc = value),
                        ),
                      ),
                      if (_error != null)
                        DmNote(
                          icon: LucideIcons.triangleAlert,
                          text: _error!,
                          tone: DmTone.error,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            DmBottomActions(
              children: [
                AppButton(
                  label: l10n.historyMergeCount(_entries.length),
                  icon: LucideIcons.combine,
                  size: AppButtonSize.large,
                  isLoading: _saving,
                  onPressed: _saving ? null : _merge,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      final entry = _entries.removeAt(oldIndex);
      _entries.insert(newIndex, entry);
    });
  }

  Future<void> _merge() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Judul hasil perlu diisi.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final outcome = await ref
        .read(historyMergeControllerProvider)
        .merge(entries: _entries, title: title, includeToc: _includeToc);
    if (!mounted) return;
    setState(() => _saving = false);
    switch (outcome) {
      case HistoryMergeCreated():
        Navigator.of(context).pop(true);
      case HistoryMergeUnavailable(:final message):
        setState(() => _error = message);
      case HistoryMergeReadFailed(:final message):
        setState(() => _error = message);
      case HistoryMergeChannelBroken():
        setState(
          () => _error = 'Hasil belum bisa diproses. Silakan coba lagi.',
        );
      case HistoryMergeValidationFailed(:final validation):
        setState(
          () => _error = validation.issues
              .map((issue) => issue.message)
              .join('\n'),
        );
      case HistoryMergeHistoryFailed():
        setState(
          () => _error =
              'Hasil gabungan dibuat, tetapi gagal dicatat ke Riwayat.',
        );
    }
  }
}
