// Halaman hasil konversi (SPEC.md section 10.2).
//
// Halaman ini tidak merender markdown: yang ditampilkan adalah status,
// statistik, dan aksi. Preview penuh ada di PreviewPage dan terbuka
// untuk semua pengguna (D-11).
//
// Yang ditampilkan:
//   - Berhasil / gagal
//   - Nama file hasil dan ukurannya
//   - Jumlah karakter dan aset gambar
//   - Warning validasi kalau ada (mis. gambar tidak semuanya terekstraksi)
//   - Aksi: Copy, Share, Preview, Convert lagi

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:path/path.dart' as p;

import 'package:domark/views/widgets/formats.dart';
import 'package:domark/services/platform/output_store_channel.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/navigation/app_shell.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/error_state.dart';
import 'package:domark/views/widgets/page_header.dart';
import 'package:domark/views/widgets/quota_message.dart';
import 'package:domark/controllers/convert/convert_flow_controller.dart';
import 'package:domark/controllers/convert/conversion_controller.dart';
import 'package:domark/views/convert/confirm_convert_page.dart';
import 'package:domark/views/preview/preview_page.dart';

class ConvertResultPage extends ConsumerWidget {
  const ConvertResultPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flow = ref.watch(convertFlowProvider);
    final conversion = flow.conversion;
    final state = conversion?.asData?.value;
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);

    if (flow.isBatch &&
        (flow.stage == FlowStage.done || flow.stage == FlowStage.failed)) {
      return _BatchResultPage(results: flow.batchResults);
    }

    if (conversion == null) {
      // Alur belum jalan. Fallback jujur, bukan layar kosong.
      return Scaffold(
        body: Center(
          child: DmText(l10n.noConversionResult, color: colors.textSecondary),
        ),
      );
    }

    void close() {
      final navigator = Navigator.of(context);
      ref.read(convertFlowProvider.notifier).reset();
      navigator.popUntil((route) => route.isFirst);
    }

    // `hasError`: konversi sudah dicoba dan GAGAL. Kondisi ini wajib punya
    // layar yang menjelaskan.
    if (conversion.hasError) {
      final message = flow.message ?? conversion.userMessage;
      final kind = classifyConversionError(
        message: message,
        validation: conversion.validation,
        fileName: flow.document?.displayName,
      );
      final (icon, title, body) = describeConversionError(l10n, kind);
      final generic = kind == ConversionErrorKind.generic;
      final canRetry = generic && flow.document != null;

      Future<void> retry() async {
        final navigator = Navigator.of(context);
        await ref.read(convertFlowProvider.notifier).revalidate();
        await navigator.pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const ConfirmConvertPage()),
        );
      }

      void pickOther() {
        close();
        shellRequests.value = ShellRequest.pickFile;
      }

      return DmErrorView(
        icon: icon,
        title: title,
        body: body,
        // Pesan spesifik dari mesin konversi tetap ditampilkan.
        note: generic && message?.replaceAll('.', '') != l10n.conversionFailed
            ? message
            : null,
        onClose: close,
        actions: [
          if (canRetry)
            AppButton(
              label: l10n.actionRetry,
              icon: LucideIcons.rotateCw,
              size: AppButtonSize.large,
              onPressed: retry,
            ),
          AppButton(
            label: l10n.actionPickOther,
            icon: canRetry ? null : LucideIcons.fileUp,
            variant: canRetry
                ? AppButtonVariant.text
                : AppButtonVariant.primary,
            size: canRetry ? AppButtonSize.regular : AppButtonSize.large,
            onPressed: pickOther,
          ),
        ],
      );
    }

    final path = state?.outputPath;
    final hasFile = path != null && path.isNotEmpty;
    final tablet = isTabletWidth(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(title: l10n.resultTitle, onClose: close),
            Expanded(
              child: ListView(
                children: [
                  DmColumn(
                    children: [
                      if (state != null) ..._summary(context, state),
                      if (flow.message != null)
                        DmNote(
                          icon: LucideIcons.triangleAlert,
                          text: flow.message!,
                          tone: DmTone.gold,
                        ),
                      if (state?.markdown case final markdown?)
                        DmCard(
                          radius: 22,
                          padding: const EdgeInsets.all(16),
                          child: DmRawMarkdown(
                            markdown,
                            size: 13,
                            maxLines: tablet ? 18 : 6,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (hasFile)
              DmBottomActions(
                children: [
                  AppButton(
                    label: l10n.actionViewPreview,
                    icon: LucideIcons.eye,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PreviewPage(outputPath: path),
                      ),
                    ),
                  ),
                  DmButtonPair(
                    first: AppButton(
                      label: l10n.actionCopy,
                      icon: LucideIcons.copy,
                      variant: AppButtonVariant.secondary,
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: state!.markdown ?? ''),
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.markdownCopied)),
                        );
                      },
                    ),
                    second: AppButton(
                      label: l10n.actionShare,
                      icon: LucideIcons.share2,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => _share(context, path),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _summary(BuildContext context, ConversionState state) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final path = state.outputPath;
    // `p.basename`, bukan `Platform.pathSeparator`: paket `path` sudah
    // dependency.
    final name = path == null || path.isEmpty ? '-' : p.basename(path);

    return [
      DmHero(
        radius: 26,
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colors.gold,
                  shape: BoxShape.circle,
                ),
                child: Icon(LucideIcons.check, size: 28, color: colors.onGold),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DmText(
                    l10n.resultDone,
                    size: 22,
                    weight: FontWeight.w700,
                    color: colors.onHero,
                  ),
                  DmText(
                    name.endsWith('.zip')
                        ? l10n.resultZip(name)
                        : l10n.resultMd(name),
                    size: 13,
                    color: colors.onHeroMuted,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      DmStats([
        (
          state.elapsedMs == null ? '-' : _duration(context, state.elapsedMs!),
          l10n.statDuration,
        ),
        (countLabel(context, state.markdown?.length ?? 0), l10n.characters),
        ('${state.imageCount}', l10n.images),
      ]),
      // Warning validasi: hasil tetap dipakai, tapi ada yang tidak lengkap.
      // Ini harus terlihat, bukan disembunyikan.
      if (state.hasWarning)
        DmNote(
          icon: LucideIcons.triangleAlert,
          text: state.validation!.issues.map((i) => i.message).join(' '),
          tone: DmTone.gold,
        ),
    ];
  }

  Future<void> _share(BuildContext context, String path) async {
    // `ScaffoldMessengerState` diambil sebelum await. Memakai `context`
    // sesudah async gap bisa melontar ke widget yang sudah dilepas.
    final messenger = ScaffoldMessenger.of(context);

    // Tidak melempar: kegagalan berbagi tidak boleh menggagalkan alur
    // yang sebenarnya sudah berhasil. Cukup untuk tampil snackbar.
    final result = await OutputStoreChannel.shareFile(path);
    final message = result.message;
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }
}

class _BatchResultPage extends ConsumerWidget {
  const _BatchResultPage({required this.results});

  final List<BatchDocumentResult> results;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final succeeded = results.where((item) => item.success).length;

    void close() {
      final navigator = Navigator.of(context);
      ref.read(convertFlowProvider.notifier).reset();
      navigator.popUntil((route) => route.isFirst);
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(title: l10n.conversionBatchResults, onClose: close),
            Expanded(
              child: ListView(
                children: [
                  DmColumn(
                    gap: 11,
                    children: [
                      DmHero(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DmText(
                              l10n.batchSummaryShort(
                                succeeded,
                                results.length - succeeded,
                              ),
                              size: 26,
                              weight: FontWeight.w700,
                              color: colors.onHero,
                            ),
                            const SizedBox(height: 4),
                            DmText(
                              l10n.batchFailNote,
                              size: 13.5,
                              color: colors.onHeroMuted,
                            ),
                          ],
                        ),
                      ),
                      for (final item in results) _row(context, item),
                    ],
                  ),
                ],
              ),
            ),
            DmBottomActions(
              children: [
                AppButton(
                  label: l10n.openHistory,
                  icon: LucideIcons.history,
                  size: AppButtonSize.large,
                  onPressed: () {
                    close();
                    shellRequests.value = ShellRequest.openHistory;
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, BatchDocumentResult item) {
    final l10n = AppLocalizations.of(context);
    final rejection = item.rejection;
    final message =
        item.message ??
        (rejection == null ? null : quotaMessage(l10n, rejection));

    return DmRow(
      lead: DmFormatTile(item.document.format),
      title: item.document.displayName,
      subtitle:
          message ?? (item.success ? l10n.statusOk : l10n.conversionFailed),
      subtitleColor: item.success ? null : context.colors.error,
      trailing: item.success
          ? DmPill(l10n.statusOk, icon: LucideIcons.check)
          : DmPill(l10n.statusFail, tone: DmTone.error, icon: LucideIcons.x),
    );
  }
}

String _duration(BuildContext context, int ms) {
  final value = (ms / 1000).toStringAsFixed(1);
  final comma = Localizations.localeOf(context).languageCode == 'id';
  return AppLocalizations.of(context)
      .durationSeconds(comma ? value.replaceAll('.', ',') : value);
}
