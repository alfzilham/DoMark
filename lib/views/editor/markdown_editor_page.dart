import 'package:domark/views/widgets/skeleton.dart';

import 'dart:async';

import 'package:domark/l10n/current_l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;

import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/page_header.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/services/platform/converter_channel.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/l10n/generated/app_localizations.dart';

class MarkdownEditorPage extends ConsumerStatefulWidget {
  const MarkdownEditorPage({super.key, required this.outputPath});

  final String outputPath;

  @override
  ConsumerState<MarkdownEditorPage> createState() => _MarkdownEditorPageState();
}

class _MarkdownEditorPageState extends ConsumerState<MarkdownEditorPage> {
  final _controller = _MarkdownEditingController();
  Timer? _saveTimer;
  bool _loading = true;
  bool _saving = false;
  bool _dirty = false;
  bool _saveAgain = false;
  bool _allowPopAfterSave = false;
  bool _loadFailed = false;
  String? _observedText;
  String? _saveMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final result = await ConverterChannel.readResultMarkdown(widget.outputPath);
    if (!mounted) return;
    if (result is MarkdownLoaded) {
      _controller.text = result.markdown;
      _observedText = result.markdown;
      _controller.addListener(_onTextChanged);
      setState(() => _loading = false);
      return;
    }
    final message = result is MarkdownUnavailable
        ? result.message
        : result is MarkdownChannelBroken
        ? result.message
        : currentL10n.editorLoadFailed;
    setState(() {
      _loading = false;
      _loadFailed = true;
      _saveMessage = message;
    });
  }

  void _onTextChanged() {
    if (_loading || _controller.text == _observedText) return;
    _observedText = _controller.text;
    setState(() {
      _dirty = true;
      _allowPopAfterSave = false;
      _saveMessage = currentL10n.editorUnsaved;
    });
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 800), () {
      _saveNow(showFeedback: false);
    });
  }

  Future<bool> _saveNow({bool showFeedback = true}) async {
    if (!_dirty) return true;
    if (_saving) {
      _saveAgain = true;
      return false;
    }
    _saveTimer?.cancel();
    final value = _controller.text;
    setState(() {
      _saving = true;
      _saveMessage = currentL10n.editorSavingMsg;
    });
    final result = await ConverterChannel.saveResultMarkdown(
      widget.outputPath,
      value,
    );
    var historySynced = true;
    if (result is SaveMarkdownSaved && mounted) {
      try {
        final database = await ref.read(databaseProvider.future);
        await database.updateEditedCharacterCount(
          widget.outputPath,
          value.length,
        );
      } catch (_) {
        historySynced = false;
      }
    }
    if (!mounted) return result is SaveMarkdownSaved;
    final saved = result is SaveMarkdownSaved;
    setState(() {
      _saving = false;
      if (saved && _controller.text == value) {
        _dirty = false;
        _observedText = value;
        _saveMessage = historySynced
            ? currentL10n.editorSavedMsg
            : currentL10n.editorSavedNoSummary;
      } else if (!saved) {
        _saveMessage = result is SaveMarkdownUnavailable
            ? result.message
            : result is SaveMarkdownChannelBroken
            ? result.message
            : currentL10n.editorSaveFailed;
      }
      if (_controller.text != value) _saveAgain = true;
    });
    if (!saved && showFeedback) {
      final message = result is SaveMarkdownUnavailable
          ? result.message
          : result is SaveMarkdownChannelBroken
          ? result.message
          : currentL10n.editorSaveFailedSentence;
      _showMessage(message);
    }
    if (_saveAgain) {
      _saveAgain = false;
      if (saved) {
        return _saveNow(showFeedback: showFeedback);
      } else {
        _saveTimer = Timer(const Duration(seconds: 2), () {
          _saveNow(showFeedback: false);
        });
      }
    }
    return saved && !_dirty;
  }

  Future<void> _handleBack(bool didPop) async {
    if (didPop || !_dirty || _saving) return;
    final saved = await _saveNow();
    if (saved && mounted) {
      setState(() => _allowPopAfterSave = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _wrapSelection(String before, String after, String placeholder) {
    final selection = _controller.selection;
    final text = _controller.text;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final selected = text.substring(start, end);
    final content = selected.isEmpty ? placeholder : selected;
    final replacement = '$before$content$after';
    final enclosingAsterisks = selected.isEmpty
        ? 0
        : _matchingAsteriskDelimiterLength(text, start, end);
    _controller.value = TextEditingValue(
      text: text.replaceRange(start, end, replacement),
      selection: selected.isEmpty
          ? TextSelection(
              baseOffset: start + before.length,
              extentOffset: start + before.length + content.length,
            )
          : TextSelection.collapsed(
              offset: start + replacement.length + enclosingAsterisks,
            ),
    );
  }

  int _matchingAsteriskDelimiterLength(String text, int start, int end) {
    var openingLength = 0;
    for (var index = start - 1; index >= 0 && text[index] == '*'; index--) {
      openingLength++;
    }

    var closingLength = 0;
    for (var index = end; index < text.length && text[index] == '*'; index++) {
      closingLength++;
    }

    // Saat teks terpilih berada di dalam format yang sudah ada, letakkan
    // kursor setelah delimiter penutup pasangannya. Kalau kursor berhenti
    // sebelumnya, aksi toolbar berikutnya menyisipkan konten ke dalam
    // delimiter lama dan dapat merusak struktur Markdown.
    return openingLength == closingLength ? closingLength : 0;
  }

  void _insertLink() {
    final selection = _controller.selection;
    final text = _controller.text;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final selected = text.substring(start, end);
    if (selected.isEmpty) {
      final label = currentL10n.editorLinkText;
      final replacement = '[$label](url)';
      _controller.value = TextEditingValue(
        text: text.replaceRange(start, end, replacement),
        selection: TextSelection(
          baseOffset: start + 1,
          extentOffset: start + 1 + label.length,
        ),
      );
      return;
    }

    const suffix = '](url)';
    final replacement = '[$selected$suffix';
    final urlStart = start + selected.length + 3;
    _controller.value = TextEditingValue(
      text: text.replaceRange(start, end, replacement),
      selection: TextSelection(
        baseOffset: urlStart,
        extentOffset: urlStart + 3,
      ),
    );
  }

  void _insertHeading() {
    final text = _controller.text;
    final selection = _controller.selection;
    final cursor = selection.isValid ? selection.start : text.length;
    final lineStart = text.lastIndexOf('\n', cursor - 1) + 1;
    _controller.value = TextEditingValue(
      text: text.replaceRange(lineStart, lineStart, '## '),
      selection: TextSelection.collapsed(offset: cursor + 3),
    );
  }

  void _insertTable() => _insertAtSelection(currentL10n.editorTableTemplate);

  void _insertAtSelection(String value) {
    final selection = _controller.selection;
    final text = _controller.text;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final updated = text.replaceRange(start, end, value);
    _controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + value.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    void back() => Navigator.of(context).maybePop();

    if (_loading || _loadFailed) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              AppPageHeader(title: l10n.editorMarkdown, onBack: back),
              Expanded(
                child: _loading
                    ? const DmSkeletonText()
                    : DmCenter(
                        children: [
                          DmText(
                            _saveMessage!,
                            color: colors.textSecondary,
                            align: TextAlign.center,
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      );
    }

    final name = p.basenameWithoutExtension(widget.outputPath);
    return PopScope<Object?>(
      canPop: _allowPopAfterSave || (!_dirty && !_saving),
      onPopInvokedWithResult: (didPop, _) => _handleBack(didPop),
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              AppPageHeader(
                title: l10n.navEditor,
                onBack: back,
                actions: [
                  _SaveStatus(
                    message: _saveMessage,
                    saving: _saving,
                    saved:
                        _saveMessage == null ||
                        _saveMessage == currentL10n.editorSavedMsg,
                  ),
                  if (_dirty && !_saving)
                    DmIconButton(
                      icon: LucideIcons.save,
                      tooltip: l10n.editorSaveNow,
                      onPressed: _saveNow,
                    ),
                ],
              ),
              Expanded(
                child: DmFlexScroll(
                  minHeight: 140,
                  child: Column(
                    children: [
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 700),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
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
                                  const SizedBox(height: 10),
                                  Expanded(
                                    child: DmCard(
                                      padding: EdgeInsets.zero,
                                      child: TextField(
                                        controller: _controller,
                                        keyboardType: TextInputType.multiline,
                                        textInputAction:
                                            TextInputAction.newline,
                                        textAlignVertical:
                                            TextAlignVertical.top,
                                        expands: true,
                                        maxLines: null,
                                        minLines: null,
                                        autocorrect: false,
                                        enableSuggestions: false,
                                        cursorColor: colors.primary,
                                        style: AppTypography.rawMarkdown
                                            .copyWith(
                                              color: colors.textPrimary,
                                              height: 1.7,
                                            ),
                                        decoration: InputDecoration(
                                          hintText: l10n.editorWriteMarkdown,
                                          hintStyle: AppTypography.body
                                              .copyWith(
                                                color: colors.textSecondary,
                                              ),
                                          contentPadding: const EdgeInsets.all(
                                            20,
                                          ),
                                          filled: false,
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                        ),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                child: _FormattingPill(
                  onBold: () =>
                      _wrapSelection('**', '**', l10n.editorBoldPlaceholder),
                  onItalic: () =>
                      _wrapSelection('*', '*', l10n.editorItalicPlaceholder),
                  onHeading: _insertHeading,
                  onTable: _insertTable,
                  onLink: _insertLink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SaveStatus extends StatelessWidget {
  const _SaveStatus({
    required this.message,
    required this.saving,
    required this.saved,
  });

  final String? message;
  final bool saving;
  final bool saved;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = saving
        ? l10n.editorSaving
        : saved
        ? l10n.editorSaved
        : message!;
    return Semantics(
      liveRegion: true,
      label: label,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 170),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: DmPill(
            label,
            tone: saving || saved ? DmTone.soft : DmTone.error,
            icon: saving
                ? LucideIcons.loader
                : saved
                ? LucideIcons.check
                : LucideIcons.circleAlert,
          ),
        ),
      ),
    );
  }
}

class _FormattingPill extends StatelessWidget {
  const _FormattingPill({
    required this.onBold,
    required this.onItalic,
    required this.onHeading,
    required this.onTable,
    required this.onLink,
  });

  final VoidCallback onBold;
  final VoidCallback onItalic;
  final VoidCallback onHeading;
  final VoidCallback onTable;
  final VoidCallback onLink;

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [context.colors.heroStart, context.colors.heroEnd],
        ),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        boxShadow: dmShadow(context),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ToolButton(
              label: AppLocalizations.of(context).editorBold,
              icon: LucideIcons.bold,
              onTap: onBold,
            ),
            _ToolButton(
              label: AppLocalizations.of(context).editorItalic,
              icon: LucideIcons.italic,
              onTap: onItalic,
            ),
            _ToolButton(
              label: AppLocalizations.of(context).editorHeading,
              icon: LucideIcons.heading,
              onTap: onHeading,
            ),
            _ToolButton(
              label: AppLocalizations.of(context).editorTable,
              icon: LucideIcons.table,
              onTap: onTable,
            ),
            _ToolButton(
              label: AppLocalizations.of(context).editorLink,
              icon: LucideIcons.link,
              onTap: onLink,
            ),
          ],
        ),
      ),
    ),
  );
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onTap,
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    color: context.colors.onHero,
    icon: Icon(icon, size: 21),
  );
}

class _MarkdownEditingController extends TextEditingController {
  static final _tokens = RegExp(
    r'(^#{1,6}\s.*$)|(\*\*[^*\n]+\*\*)|(?<!\*)\*[^*\n]+\*(?!\*)|`[^`\n]+`|!?\[[^\]\n]+\]\([^\)\n]+\)',
    multiLine: true,
  );

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final composing = value.composing;
    if (withComposing && composing.isValid && !composing.isCollapsed) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final match in _tokens.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      final token = match[0]!;
      final tokenColor = token.startsWith('#')
          ? context.colors.terra
          : token.startsWith('`')
          ? scheme.tertiary
          : scheme.secondary;
      spans.add(
        TextSpan(
          text: token,
          style: TextStyle(color: tokenColor, fontWeight: FontWeight.w600),
        ),
      );
      cursor = match.end;
    }
    if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));
    return TextSpan(style: style, children: spans);
  }
}
