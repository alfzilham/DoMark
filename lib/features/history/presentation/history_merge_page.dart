import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../subscription/application/premium_access_provider.dart';
import '../../subscription/presentation/subscription_page.dart';
import '../application/history_merge_controller.dart';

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
    if (!ref.watch(premiumAccessProvider)) {
      return const SubscriptionPage();
    }

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Gabung file'),
        backgroundColor: colors.background,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  Text('Urutan dokumen', style: AppTypography.h2),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Tekan dan tahan ikon untuk mengubah urutan.',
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
                  Text('Judul hasil', style: AppTypography.h2),
                  const SizedBox(height: AppSpacing.xs),
                  TextField(
                    controller: _titleController,
                    enabled: !_saving,
                    maxLength: 120,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Catatan kuliah',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Sertakan daftar isi otomatis'),
                    subtitle: const Text('Daftar isi ditambahkan di awal.'),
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
                    label: 'Gabungkan',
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
