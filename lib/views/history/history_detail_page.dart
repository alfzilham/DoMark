// Halaman detail satu entry Riwayat (SPEC.md section 10.3 + 10.2).
//
// Berbeda dari `ConvertResultPage` yang hidup dari state converter di
// memori: halaman ini dibangun ulang dari baris database, jadi harus
// membaca file hasilnya sendiri lewat `readResultMarkdown`.
//
// SEMUA PENGGUNA
//   Copy  -> butuh teks markdown, dibaca dari file hasil
//   Share -> perlu path file, tidak perlu teks
//   Preview dan Editor terbuka untuk semua pengguna (D-11).
//
// Kalau file hasilnya sudah hilang (user membersihnya lewat file manager,
// atau tersimpan di device lain), halaman ini harus tetap berguna untuk
// Share dan hapus - jadi kegagalannya tidak diblokir total, hanya tombol
// Copy yang nonaktif.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/views/widgets/paper_placeholder.dart';
import 'package:domark/views/widgets/formats.dart';
import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/platform/converter_channel.dart';
import 'package:domark/services/platform/output_store_channel.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/controllers/history/history_providers.dart';
import 'package:domark/views/history/delete_dialog.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/page_header.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/preview/preview_page.dart';
import 'package:domark/views/history/history_format.dart';

class HistoryDetailPage extends ConsumerStatefulWidget {
  const HistoryDetailPage({super.key, required this.entry});

  final ConversionHistoryEntry entry;

  @override
  ConsumerState<HistoryDetailPage> createState() => _HistoryDetailPageState();
}

class _HistoryDetailPageState extends ConsumerState<HistoryDetailPage> {
  Future<MarkdownLoad>? _markdown;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final path = widget.entry.outputPath;
    // Path kosong Dicek di sini, sebelum channel dipanggil, jadi native
    // tidak pernah ikut bicara. `NO_PATH` karena itu bukan kode native.
    _markdown = path.isEmpty
        ? Future.value(const MarkdownUnavailable(MarkdownReasons.noPath))
        : ConverterChannel.readResultMarkdown(path);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final e = widget.entry;
    final path = e.outputPath;

    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<MarkdownLoad>(
          future: _markdown,
          builder: (context, snap) {
            final load = snap.connectionState == ConnectionState.waiting
                ? null
                : snap.data;
            final deleteButton = AppButton(
              label: l10n.actionDelete,
              icon: LucideIcons.trash2,
              variant: AppButtonVariant.danger,
              onPressed: _delete,
            );
            return Column(
              children: [
                AppPageHeader(
                  title: l10n.detailTitle,
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      DmColumn(
                        children: [
                          _SourceCard(entry: e),
                          DmStats([
                            (
                              countLabel(context, e.characterCount),
                              l10n.characters,
                            ),
                            ('${e.assetCount}', l10n.images),
                            (
                              sizeLabel(context, e.sourceSizeBytes),
                              l10n.statSize,
                            ),
                          ]),
                          _content(context, load),
                        ],
                      ),
                    ],
                  ),
                ),
                DmBottomActions(
                  children: [
                    if (path.isNotEmpty)
                      AppButton(
                        label: l10n.actionOpenPreview,
                        icon: LucideIcons.eye,
                        size: AppButtonSize.large,
                        onPressed: () => _openPreview(path),
                      ),
                    if (path.isEmpty)
                      deleteButton
                    else
                      DmButtonPair(
                        first: AppButton(
                          label: l10n.actionShare,
                          icon: LucideIcons.share2,
                          variant: AppButtonVariant.secondary,
                          onPressed: () => _share(path),
                        ),
                        second: deleteButton,
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _content(BuildContext context, MarkdownLoad? load) {
    final l10n = AppLocalizations.of(context);
    if (widget.entry.outputPath.isEmpty) {
      return DmNote(
        icon: LucideIcons.triangleAlert,
        text:
            'Entry ini tetap ada, tapi lokasi file hasilnya tidak diketahui. '
            'Coba convert ulang dokumennya.',
        tone: DmTone.error,
      );
    }
    if (load == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    // Pesan berasal dari kode alasan native atau pelaporan channel yang
    // rusak. "Coba lagi" hanya muncul kalau mencoba ulang masuk akal.
    final failure = switch (load) {
      MarkdownUnavailable(:final message, :final canRetry) => (
        message,
        canRetry,
      ),
      MarkdownChannelBroken(:final message, :final canRetry) => (
        message,
        canRetry,
      ),
      MarkdownLoaded(isEmpty: true) => (
        'File hasilnya terbaca tapi isinya kosong, jadi tidak ada teks yang '
            'bisa disalin.',
        false,
      ),
      _ => null,
    };
    if (failure != null) {
      return Column(
        children: [
          DmNote(
            icon: LucideIcons.triangleAlert,
            text: failure.$1,
            tone: DmTone.error,
          ),
          if (failure.$2) ...[
            const SizedBox(height: 10),
            AppButton(
              label: l10n.retryLoad,
              icon: LucideIcons.rotateCw,
              variant: AppButtonVariant.secondary,
              onPressed: () => setState(_load),
            ),
          ],
        ],
      );
    }
    return DmCard(
      radius: AppRadii.listRow,
      padding: const EdgeInsets.all(16),
      child: DmRawMarkdown(
        (load as MarkdownLoaded).markdown,
        size: 13,
        maxLines: isTabletWidth(context) ? 20 : 8,
      ),
    );
  }

  Future<void> _delete() async {
    final navigator = Navigator.of(context);
    final actions = ref.read(historyActionsProvider);
    final ok = await confirmDeleteHistory(context, widget.entry.sourceFileName);
    if (!ok) return;
    await actions.delete(widget.entry);
    navigator.pop();
  }

  Future<void> _share(String path) async {
    // Pesan spesifik dari native, bukan teks generik: berbagi gagal
    // karena tidak ada app yang bisa menerima .zip dan karena file
    // hilang punya tindakan yang berbeda.
    final messenger = ScaffoldMessenger.of(context);
    final result = await OutputStoreChannel.shareFile(path);
    final message = result.message;
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _openPreview(String path) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PreviewPage(outputPath: path)),
    );
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({required this.entry});

  final ConversionHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return DmHero(
      radius: 26,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          ExcludeSemantics(
            child: PaperPlaceholder(format: entry.sourceFormat, width: 84),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DmText(
                  entry.sourceFileName,
                  size: 17,
                  weight: FontWeight.w700,
                  color: colors.onHero,
                ),
                const SizedBox(height: 4),
                DmText(
                  formatHistoryDate(entry.createdAt),
                  size: 13,
                  color: colors.onHeroMuted,
                ),
                const SizedBox(height: 10),
                DmPill(entry.sourceFormat.toUpperCase(), tone: DmTone.gold),
                if (entry.outputPath.isEmpty) ...[
                  const SizedBox(height: 6),
                  DmText(
                    AppLocalizations.of(context).detailFileMissing,
                    size: 12.5,
                    color: colors.onHeroMuted,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
