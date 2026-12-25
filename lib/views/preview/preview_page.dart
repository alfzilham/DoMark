import 'package:flutter/material.dart';
import 'package:domark/l10n/current_l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:domark/views/widgets/markdown_break.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;

import 'package:domark/services/platform/converter_channel.dart';
import 'package:domark/services/platform/output_store_channel.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/page_header.dart';
import 'package:domark/views/editor/markdown_editor_page.dart';

enum _PreviewMode { rendered, raw }

class PreviewPage extends ConsumerStatefulWidget {
  const PreviewPage({super.key, required this.outputPath});

  final String outputPath;

  @override
  ConsumerState<PreviewPage> createState() => _PreviewPageState();
}

class _PreviewPageState extends ConsumerState<PreviewPage> {
  Future<MarkdownLoad>? _markdown;
  final Map<String, Future<ResultAssetLoad>> _assetLoads = {};
  _PreviewMode _mode = _PreviewMode.rendered;

  Future<MarkdownLoad> _load() =>
      ConverterChannel.readResultMarkdown(widget.outputPath);

  void _retry() {
    final markdown = _load();
    setState(() {
      _markdown = markdown;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final markdownFuture = _markdown ??= _load();
    return FutureBuilder<MarkdownLoad>(
      future: markdownFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _loadingPage(context);
        }
        final load = snapshot.data;
        if (load is! MarkdownLoaded) {
          var message = l10n.previewUnavailable;
          var canRetry = true;
          if (load is MarkdownUnavailable) {
            message = load.message;
            canRetry = load.canRetry;
          } else if (load is MarkdownChannelBroken) {
            message = load.message;
            canRetry = load.canRetry;
          }
          return _unavailablePage(context, message, canRetry);
        }
        if (load.isEmpty) {
          return _unavailablePage(context, l10n.previewEmpty, false);
        }
        return _previewScaffold(context, load);
      },
    );
  }

  Widget _previewScaffold(BuildContext context, MarkdownLoaded load) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final name = p.basenameWithoutExtension(widget.outputPath);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: l10n.previewTitle,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: DmFlexScroll(
                minHeight: 260,
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 700),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                DmText(
                                  '$name.md',
                                  size: 13,
                                  weight: FontWeight.w700,
                                  color: colors.textSecondary,
                                  maxLines: 1,
                                ),
                                const SizedBox(height: 12),
                                _ModeSwitch(
                                  mode: _mode,
                                  onChanged: (mode) =>
                                      setState(() => _mode = mode),
                                ),
                                const SizedBox(height: 12),
                                Flexible(
                                  fit: _isShort(load)
                                      ? FlexFit.loose
                                      : FlexFit.tight,
                                  child: DmCard(
                                    padding: EdgeInsets.zero,
                                    child: _mode == _PreviewMode.raw
                                        ? _RawMarkdown(markdown: load.markdown)
                                        : _RenderedMarkdown(
                                            load: load,
                                            outputPath: widget.outputPath,
                                            assetLoads: _assetLoads,
                                            shrinkWrap: _isShort(load),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            DmBottomActions(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message: l10n.previewCopyTooltip,
                        child: AppButton(
                          label: l10n.actionCopy,
                          icon: LucideIcons.copy,
                          size: AppButtonSize.large,
                          onPressed: () => _copy(context, load.markdown),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    DmIconButton(
                      icon: LucideIcons.share2,
                      tooltip: l10n.previewShareTooltip,
                      size: 56,
                      onPressed: () => _share(context),
                    ),
                    const SizedBox(width: 10),
                    DmIconButton(
                      icon: LucideIcons.pencil,
                      tooltip: l10n.previewEditTooltip,
                      size: 56,
                      onPressed: () => _edit(context),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _loadingPage(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          AppPageHeader(
            title: AppLocalizations.of(context).previewLoading,
            onBack: () => Navigator.of(context).maybePop(),
          ),
          const Expanded(child: Center(child: CircularProgressIndicator())),
        ],
      ),
    ),
  );

  Widget _unavailablePage(BuildContext context, String message, bool canRetry) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: l10n.previewTitle,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: DmCenter(
                children: [
                  const DmTile(LucideIcons.fileClock, size: 96),
                  DmText(
                    l10n.previewUnavailableTitle,
                    size: 23,
                    weight: FontWeight.w700,
                    align: TextAlign.center,
                  ),
                  DmText(
                    message,
                    color: colors.textSecondary,
                    align: TextAlign.center,
                  ),
                  if (canRetry)
                    AppButton(
                      label: l10n.retryLoad,
                      icon: LucideIcons.rotateCw,
                      expand: false,
                      onPressed: _retry,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copy(BuildContext context, String markdown) async {
    await Clipboard.setData(ClipboardData(text: markdown));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).detailCopied)),
    );
  }

  Future<void> _share(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await OutputStoreChannel.shareFile(widget.outputPath);
    final message = result.message;
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _edit(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MarkdownEditorPage(outputPath: widget.outputPath),
      ),
    );
    if (!mounted) return;
    setState(() {
      _markdown = _load();
      _assetLoads.clear();
    });
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});

  final _PreviewMode mode;
  final ValueChanged<_PreviewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);

    Widget segment(_PreviewMode value, IconData icon, String label) {
      final on = mode == value;
      final fg = on ? colors.onPrimary : colors.textPrimary;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: Material(
            color: on ? colors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              onTap: () => onChanged(value),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!isLargeText(context)) ...[
                      Icon(icon, size: 18, color: fg),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: DmText(
                        label,
                        weight: FontWeight.w700,
                        color: fg,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      label: l10n.previewMode,
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: colors.backgroundAlternate,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Row(
          children: [
            segment(
              _PreviewMode.rendered,
              LucideIcons.eye,
              l10n.previewRenderedMode,
            ),
            const SizedBox(width: 4),
            segment(_PreviewMode.raw, LucideIcons.code, l10n.previewRawMode),
          ],
        ),
      ),
    );
  }
}

class _RawMarkdown extends StatelessWidget {
  const _RawMarkdown({required this.markdown});

  final String markdown;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: DmRawMarkdown(markdown, selectable: true),
  );
}

/// Pratinjau rapi satu hasil di samping daftar Riwayat (tablet).
class ResultPreviewPane extends StatefulWidget {
  const ResultPreviewPane({
    super.key,
    required this.outputPath,
    required this.onDetail,
  });

  final String outputPath;
  final VoidCallback onDetail;

  @override
  State<ResultPreviewPane> createState() => _ResultPreviewPaneState();
}

class _ResultPreviewPaneState extends State<ResultPreviewPane> {
  final Map<String, Future<ResultAssetLoad>> _assetLoads = {};
  late Future<MarkdownLoad> _markdown;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ResultPreviewPane old) {
    super.didUpdateWidget(old);
    if (old.outputPath != widget.outputPath) {
      _assetLoads.clear();
      _load();
    }
  }

  void _load() => _markdown = widget.outputPath.isEmpty
      ? Future.value(const MarkdownUnavailable(MarkdownReasons.noPath))
      : ConverterChannel.readResultMarkdown(widget.outputPath);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DmCard(
      padding: const EdgeInsets.all(4),
      child: FutureBuilder<MarkdownLoad>(
        future: _markdown,
        builder: (context, snapshot) {
          final load = snapshot.data;
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final short =
              load is MarkdownLoaded && !load.isEmpty && _isShort(load);
          return Column(
            mainAxisSize: short ? MainAxisSize.min : MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                fit: short ? FlexFit.loose : FlexFit.tight,
                child: load is MarkdownLoaded && !load.isEmpty
                    ? _RenderedMarkdown(
                        load: load,
                        outputPath: widget.outputPath,
                        assetLoads: _assetLoads,
                        shrinkWrap: short,
                      )
                    : Center(
                        child: DmText(
                          l10n.previewUnavailable,
                          color: context.colors.textSecondary,
                          align: TextAlign.center,
                        ),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (load is MarkdownLoaded && !load.isEmpty) ...[
                      AppButton(
                        label: l10n.actionCopy,
                        icon: LucideIcons.copy,
                        expand: false,
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          await Clipboard.setData(
                            ClipboardData(text: load.markdown),
                          );
                          messenger.showSnackBar(
                            SnackBar(content: Text(l10n.detailCopied)),
                          );
                        },
                      ),
                      AppButton(
                        label: l10n.actionEdit,
                        icon: LucideIcons.pencil,
                        variant: AppButtonVariant.secondary,
                        expand: false,
                        onPressed: () async {
                          await Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => MarkdownEditorPage(
                                outputPath: widget.outputPath,
                              ),
                            ),
                          );
                          if (mounted) setState(_load);
                        },
                      ),
                    ],
                    AppButton(
                      label: l10n.detailTitle,
                      variant: AppButtonVariant.text,
                      expand: false,
                      onPressed: widget.onDetail,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Dokumen pendek membuat kartunya setinggi isi (board "preview"). Dokumen
/// panjang mengisi layar supaya tetap dimuat bertahap.
bool _isShort(MarkdownLoaded load) =>
    load.markdown.length < 3000 && load.assets.isEmpty;

class _RenderedMarkdown extends StatelessWidget {
  const _RenderedMarkdown({
    required this.load,
    required this.outputPath,
    required this.assetLoads,
    this.shrinkWrap = false,
  });

  final bool shrinkWrap;

  final MarkdownLoaded load;
  final String outputPath;
  final Map<String, Future<ResultAssetLoad>> assetLoads;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final base = MarkdownStyleSheet.fromTheme(Theme.of(context));
    return Markdown(
      data: _markdownForPreview(load),
      inlineSyntaxes: [BreakTagSyntax()],
      selectable: true,
      shrinkWrap: shrinkWrap,
      padding: const EdgeInsets.all(20),
      styleSheet: base.copyWith(
        p: AppTypography.body.copyWith(color: colors.textPrimary),
        h1: AppTypography.h1.copyWith(color: colors.textPrimary),
        h2: AppTypography.h2.copyWith(color: colors.textPrimary),
        code: AppTypography.rawMarkdown.copyWith(color: colors.textPrimary),
        codeblockDecoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadii.control),
          border: Border.all(color: colors.border),
        ),
        blockquoteDecoration: BoxDecoration(
          border: Border(left: BorderSide(color: colors.primary, width: 3)),
        ),
        tableBorder: TableBorder.all(
          color: colors.border,
          borderRadius: BorderRadius.circular(16),
        ),
        tableHeadAlign: TextAlign.left,
        tableCellsPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
      ),
      imageBuilder: (uri, title, alt) {
        if (uri.scheme.isNotEmpty || uri.hasAuthority) {
          return _ImageUnavailable(alt: alt);
        }
        final filename = p.basename(uri.path);
        if (filename.isEmpty || !load.assets.contains(filename)) {
          return _ImageUnavailable(alt: alt);
        }
        final future = assetLoads.putIfAbsent(
          filename,
          () => ConverterChannel.readResultAsset(outputPath, filename),
        );
        return _ResultImage(future: future, alt: alt);
      },
    );
  }
}

String _markdownForPreview(MarkdownLoaded load) {
  final assetNames = load.assets.toSet();
  return load.markdown.replaceAllMapped(RegExp(r'!\[\[([^\]\r\n]+)\]\]'), (
    match,
  ) {
    final target = match.group(1)!.trim();
    final filename = p.basename(target);
    if (target != filename || !assetNames.contains(filename)) {
      return match.group(0)!;
    }
    return '![$filename]($filename)';
  });
}

class _ResultImage extends StatelessWidget {
  const _ResultImage({required this.future, required this.alt});

  final Future<ResultAssetLoad> future;
  final String? alt;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
    child: FutureBuilder<ResultAssetLoad>(
      future: future,
      builder: (context, snapshot) {
        final asset = snapshot.data;
        final bytes = asset is ResultAssetLoaded ? asset.bytes : null;
        if (bytes == null) return _ImageUnavailable(alt: alt);
        return ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 360),
          child: Image.memory(
            bytes,
            semanticLabel: alt,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) =>
                _ImageUnavailable(alt: alt),
          ),
        );
      },
    ),
  );
}

class _ImageUnavailable extends StatelessWidget {
  const _ImageUnavailable({this.alt});

  final String? alt;

  @override
  Widget build(BuildContext context) => Semantics(
    label: alt?.isNotEmpty == true ? alt : currentL10n.imageUnavailable,
    child: Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 48),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: context.colors.border),
      ),
      child: Text(
        alt?.isNotEmpty == true ? alt! : currentL10n.imageUnavailable,
        style: AppTypography.caption.copyWith(
          color: context.colors.textSecondary,
        ),
      ),
    ),
  );
}
