import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;

import 'package:domark/services/platform/converter_channel.dart';
import 'package:domark/services/platform/output_store_channel.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/controllers/subscription/premium_access_provider.dart';
import 'package:domark/views/subscription/subscription_page.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/app_card.dart';
import 'package:domark/views/widgets/app_premium_badge.dart';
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
    final hasPremiumAccess = ref.watch(premiumAccessProvider);
    final l10n = AppLocalizations.of(context);
    if (!hasPremiumAccess) return _lockedPage(context);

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
    return Scaffold(
      appBar: AppBar(
        title: Text(p.basenameWithoutExtension(widget.outputPath)),
        backgroundColor: colors.background,
        actions: [
          IconButton(
            tooltip: l10n.previewCopyTooltip,
            icon: const Icon(LucideIcons.copy),
            onPressed: () => _copy(context, load.markdown),
          ),
          IconButton(
            tooltip: l10n.previewShareTooltip,
            icon: const Icon(LucideIcons.share2),
            onPressed: () => _share(context),
          ),
          IconButton(
            tooltip: l10n.previewEditTooltip,
            icon: const Icon(LucideIcons.pencilLine),
            onPressed: () => _edit(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: SegmentedButton<_PreviewMode>(
                segments: [
                  ButtonSegment(
                    value: _PreviewMode.rendered,
                    label: Text(l10n.previewRenderedMode),
                    icon: const Icon(LucideIcons.eye),
                  ),
                  ButtonSegment(
                    value: _PreviewMode.raw,
                    label: Text(l10n.previewRawMode),
                    icon: const Icon(LucideIcons.code),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (selection) {
                  setState(() => _mode = selection.first);
                },
              ),
            ),
            Expanded(
              child: _mode == _PreviewMode.raw
                  ? _RawMarkdown(markdown: load.markdown)
                  : _RenderedMarkdown(
                      load: load,
                      outputPath: widget.outputPath,
                      assetLoads: _assetLoads,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _lockedPage(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.previewTitle)),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AppCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    LucideIcons.lockKeyhole,
                    color: colors.premium,
                    size: 32,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const AppPremiumBadge(),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.previewLocked,
                    textAlign: TextAlign.center,
                    style: AppTypography.h2.copyWith(color: colors.textPrimary),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.previewBillingPending,
                    textAlign: TextAlign.center,
                    style: AppTypography.body.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: l10n.viewPremium,
                    icon: LucideIcons.crown,
                    expand: true,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SubscriptionPage(),
                      ),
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

  Widget _loadingPage(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(AppLocalizations.of(context).previewLoading)),
    body: const Center(child: CircularProgressIndicator()),
  );

  Widget _unavailablePage(BuildContext context, String message, bool canRetry) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.previewTitle)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: AppCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(LucideIcons.triangleAlert, color: colors.error),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  message,
                  style: AppTypography.body.copyWith(color: colors.textPrimary),
                ),
                if (canRetry) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: l10n.retryLoad,
                    icon: LucideIcons.rotateCw,
                    variant: AppButtonVariant.secondary,
                    expand: true,
                    onPressed: _retry,
                  ),
                ],
              ],
            ),
          ),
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

class _RawMarkdown extends StatelessWidget {
  const _RawMarkdown({required this.markdown});

  final String markdown;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(AppSpacing.md),
    child: SelectableText(
      markdown,
      style: AppTypography.rawMarkdown.copyWith(
        color: context.colors.textPrimary,
      ),
    ),
  );
}

class _RenderedMarkdown extends StatelessWidget {
  const _RenderedMarkdown({
    required this.load,
    required this.outputPath,
    required this.assetLoads,
  });

  final MarkdownLoaded load;
  final String outputPath;
  final Map<String, Future<ResultAssetLoad>> assetLoads;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final base = MarkdownStyleSheet.fromTheme(Theme.of(context));
    return Markdown(
      data: _markdownForPreview(load),
      selectable: true,
      padding: const EdgeInsets.all(AppSpacing.md),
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
        tableBorder: TableBorder.all(color: colors.border),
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
    label: alt?.isNotEmpty == true ? alt : 'Gambar tidak tersedia',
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
        alt?.isNotEmpty == true ? alt! : 'Gambar tidak tersedia',
        style: AppTypography.caption.copyWith(
          color: context.colors.textSecondary,
        ),
      ),
    ),
  );
}
