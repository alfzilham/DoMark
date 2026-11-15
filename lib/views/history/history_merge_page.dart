import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/models/database/app_database.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/app_card.dart';
import 'package:domark/controllers/subscription/premium_access_provider.dart';
import 'package:domark/views/subscription/subscription_page.dart';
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
    if (!ref.watch(premiumAccessProvider)) {
      return const SubscriptionPage();
    }

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(l10n.mergePageTitle),
        backgroundColor: colors.background,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  Text(l10n.mergeOrderTitle, style: AppTypography.h2),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.mergeReorderHint,
                    style: AppTypography.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _entries.length,
                    onReorderItem: _reorder,
                    itemBuilder: (context, index) {
                      final entry = _entries[index];
                      return Padding(
                        key: ValueKey(entry.id),
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: AppCard(
                          child: Row(
                            children: [
                              ReorderableDragStartListener(
                                index: index,
                                child: SizedBox(
                                  width: AppSpacing.minTapTarget,
                                  height: AppSpacing.minTapTarget,
                                  child: Icon(
                                    LucideIcons.gripVertical,
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  entry.sourceFileName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.body.copyWith(
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(l10n.mergeOutputTitle, style: AppTypography.h2),
                  const SizedBox(height: AppSpacing.xs),
                  TextField(
                    controller: _titleController,
                    enabled: !_saving,
                    maxLength: 120,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: l10n.mergeTitleHint,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.mergeIncludeToc),
                    subtitle: Text(l10n.mergeTocDescription),
                    value: _includeToc,
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _includeToc = value),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _error!,
                      style: AppTypography.body.copyWith(color: colors.error),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: l10n.mergeAction,
                    icon: LucideIcons.merge,
                    variant: AppButtonVariant.premium,
                    isLoading: _saving,
                    onPressed: _saving ? null : _merge,
                  ),
                ],
              ),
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
      case HistoryMergeAccessLocked():
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const SubscriptionPage()),
        );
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
