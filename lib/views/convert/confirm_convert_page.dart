// Halaman konfirmasi sebelum konversi dijalankan (SPEC.md section 10.1).
//
// Menampilkan tiga hal yang wajib ada sebelum user menekan "Convert",
// sesuai SPEC.md section 10.1:
//
//   1. Validasi otomatis: ukuran file, format didukung, sisa kuota
//   2. Preview singkat (thumbnail halaman pertama - hanya untuk PDF)
//   3. Tombol "Convert" yang disabled + pesan error kalau validasi gagal
//
// Tombol yang terlihat grey BESERTA alasannya dianggap lebih baik daripada
// tombol aktif yang ditolak saat ditekan. Itu keputusan yang sama dengan
// CTA Home di Fase 3.

import 'package:domark/views/widgets/skeleton.dart';

import 'dart:typed_data';

import 'package:domark/models/plan_limits.dart';
import 'package:domark/views/account/status_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/views/widgets/paper_placeholder.dart';
import 'package:domark/views/widgets/formats.dart';
import 'package:domark/services/platform/document_importer_channel.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/navigation/app_shell.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/dm_donut.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/error_state.dart';
import 'package:domark/views/widgets/page_header.dart';
import 'package:domark/views/widgets/quota_message.dart';
import 'package:domark/views/widgets/quota_segments.dart';
import 'package:domark/views/widgets/wikilink_card.dart';
import 'package:domark/services/platform/conversion_progress.dart';
import 'package:domark/controllers/convert/convert_flow_controller.dart';
import 'package:domark/controllers/convert/conversion_controller.dart';
import 'package:domark/controllers/convert/quota_today_provider.dart';
import 'package:domark/views/convert/convert_result_page.dart';

class ConfirmConvertPage extends ConsumerWidget {
  const ConfirmConvertPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    _listenForResult(context, ref);
    final l10n = AppLocalizations.of(context);

    final flow = ref.watch(convertFlowProvider);
    final doc = flow.document;

    if (flow.stage == FlowStage.converting) return _ProgressView(flow: flow);

    if (doc == null) {
      // Alur kembali ke idle (misal setelah `reset`). Tampilkan
      // fallback yang jujur, bukan layar kosong.
      return Scaffold(body: Center(child: Text(l10n.confirmNoFile)));
    }

    void back() {
      ref.read(convertFlowProvider.notifier).reset();
      Navigator.of(context).maybePop();
    }

    final quota = flow.quota;
    if (!flow.isBatch && quota != null && quota.reason == 'login_required') {
      return QuotaExhaustedPage(body: l10n.quotaMsgLogin);
    }
    if (!flow.isBatch && quota != null && quota.reason == 'daily_limit') {
      return DmErrorView(
        icon: LucideIcons.timer,
        title: l10n.errQuotaTitle,
        body: l10n.errQuotaBody(
          quota.dailyLimit,
          quotaResetClock(quota.resetAtUtc),
        ),
        onClose: back,
        actions: [
          AppButton(
            label: l10n.openHistory,
            icon: LucideIcons.history,
            size: AppButtonSize.large,
            onPressed: () {
              back();
              shellRequests.value = ShellRequest.openHistory;
            },
          ),
        ],
      );
    }

    final rejected = !flow.isBatch && quota != null && quota.allowed == false;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(title: l10n.confirmTitle, onBack: back),
            Expanded(
              child: ListView(
                children: [
                  DmColumn(
                    maxWidth: 560,
                    children: [
                      if (flow.isBatch)
                        ..._batch(context, ref, flow)
                      else
                        ..._single(context, flow, doc),
                      if (flow.message != null)
                        DmNote(
                          icon: LucideIcons.triangleAlert,
                          text: flow.message!,
                          tone: DmTone.error,
                        ),
                      if (flow.xlsxInspectionFailed)
                        DmNote(
                          icon: LucideIcons.triangleAlert,
                          text: l10n.xlsxInspectionFailed,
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
                  label: flow.isBatch
                      ? l10n.actionConvertCount(
                          flow.batchResults
                              .where((item) => !item.isRejected)
                              .length,
                        )
                      : l10n.actionConvert,
                  icon: LucideIcons.wandSparkles,
                  size: AppButtonSize.large,
                  isLoading: flow.isBusy,
                  // Disabled + alasan di atas, bukan toast saat ditekan.
                  onPressed: flow.canConvert
                      ? () => ref.read(convertFlowProvider.notifier).convert()
                      : null,
                ),
                if (rejected)
                  AppButton(
                    label: l10n.actionPickOther,
                    variant: AppButtonVariant.secondary,
                    onPressed: () {
                      back();
                      shellRequests.value = ShellRequest.pickFile;
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _single(
    BuildContext context,
    ConvertFlowState flow,
    ImportedDocument doc,
  ) {
    final l10n = AppLocalizations.of(context);
    final quota = flow.quota;
    final tooLarge = quota?.reason == 'file_too_large';
    final format = doc.format.toUpperCase();

    return [
      DmHero(
        padding: const EdgeInsets.all(22),
        child: Center(
          // Thumbnail hanya untuk PDF. Format lain memakai tile format:
          // tidak ada renderer untuk halaman pertama mereka.
          child: doc.canRenderThumbnail
              ? _PdfThumbnail(path: doc.path)
              : ExcludeSemantics(
                  child: PaperPlaceholder(
                    format: doc.format,
                    width: isTabletWidth(context) ? 210 : 140,
                  ),
                ),
        ),
      ),
      DmRow(
        lead: DmFormatTile(doc.format),
        title: doc.displayName,
        subtitle: '$format, ${sizeLabel(context, doc.copiedBytes)}',
        trailing: quota == null
            ? null
            : quota.allowed
            ? DmPill(l10n.confirmReady, icon: LucideIcons.check)
            : DmPill(
                tooLarge ? l10n.confirmTooLarge : l10n.confirmRejected,
                tone: DmTone.error,
              ),
      ),
      if (quota == null)
        DmNote(icon: LucideIcons.gauge, text: l10n.quotaChecking)
      else if (quota.allowed)
        DmNote(
          icon: LucideIcons.gauge,
          text: quota.dailyLimit >= kUnlimitedFiles
              ? l10n.planUnlimited
              : PlanLimits.current.totalFiles != null
              ? l10n.confirmGuestNote(quota.remaining, quota.dailyLimit)
              : l10n.confirmQuotaNote(quota.remaining, quota.dailyLimit),
        )
      else
        DmNote(
          icon: LucideIcons.circleAlert,
          text: tooLarge
              ? l10n.confirmTooLargeNote(PlanLimits.current.maxFileMb)
              : quotaMessage(l10n, quota)!,
          tone: DmTone.error,
        ),
      const WikilinkCard(),
    ];
  }

  List<Widget> _batch(
    BuildContext context,
    WidgetRef ref,
    ConvertFlowState flow,
  ) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final today = ref.watch(quotaTodayProvider).asData?.value;
    final remaining = today?.remaining ?? PlanLimits.current.dailyFiles;
    final ready = flow.batchResults.where((item) => !item.isRejected).length;
    final used = ready < remaining ? ready : remaining;

    return [
      DmHero(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DmText(
              l10n.batchSelected(flow.documents.length),
              size: 26,
              weight: FontWeight.w700,
              color: colors.onHero,
            ),
            const SizedBox(height: 4),
            DmText(l10n.batchSequential, size: 13.5, color: colors.onHeroMuted),
            const SizedBox(height: 14),
            QuotaSegments(
              total: today?.dailyLimit ?? PlanLimits.current.dailyFiles,
              remaining: used,
              semanticsLabel: l10n.quotaBatchSegments(
                used,
                today?.dailyLimit ?? PlanLimits.current.dailyFiles,
              ),
            ),
            const SizedBox(height: 10),
            DmText(
              (today?.dailyLimit ?? PlanLimits.current.dailyFiles) >=
                      kUnlimitedFiles
                  ? l10n.planUnlimited
                  : l10n.batchUsesQuota(used, remaining),
              size: 12.5,
              color: colors.onHeroMuted,
            ),
          ],
        ),
      ),
      for (var i = 0; i < flow.documents.length; i++)
        _batchRow(context, ref, flow, i),
    ];
  }

  Widget _batchRow(
    BuildContext context,
    WidgetRef ref,
    ConvertFlowState flow,
    int index,
  ) {
    final l10n = AppLocalizations.of(context);
    final doc = flow.documents[index];
    final item = index < flow.batchResults.length
        ? flow.batchResults[index]
        : null;
    final rejection = item?.rejection;
    final problem =
        item?.message ??
        (rejection == null ? null : quotaMessage(l10n, rejection));

    return DmRow(
      lead: DmFormatTile(doc.format),
      title: doc.displayName,
      subtitle: problem ?? sizeLabel(context, doc.copiedBytes),
      subtitleColor: problem == null ? null : context.colors.error,
      trailing: DmIconButton(
        icon: LucideIcons.x,
        filled: false,
        tooltip: l10n.historyDeleteOne(doc.displayName),
        onPressed: () =>
            ref.read(convertFlowProvider.notifier).removeFromBatch(index),
      ),
    );
  }
}

/// Progres konversi: donut, nama file, dan posisi halaman.
class _ProgressView extends ConsumerWidget {
  const _ProgressView({required this.flow});

  final ConvertFlowState flow;

  /// "halaman 40 / 100" saat isi dibaca; selain itu nama tahapnya.
  String _detail(AppLocalizations l10n, ConversionProgress? progress) {
    if (progress == null) return l10n.progressPreparing;
    if (progress.stage == 'parse' && progress.total > 1) {
      final count = '${progress.done} / ${progress.total}';
      switch (flow.document?.format) {
        case 'pdf':
          return l10n.progressPages(count);
        case 'pptx':
          return l10n.progressSlides(count);
        case 'docx':
          return l10n.progressParagraphs(count);
        case 'xlsx':
          return l10n.progressSheets(count);
      }
    }
    return progress.detailLabel;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final state = flow.conversion?.asData?.value;

    void cancel() => ref.read(convertFlowProvider.notifier).cancel();
    final cancelling = flow.cancelRequested;

    // Tombol kembali sistem diabaikan: keluar hanya lewat Batalkan, supaya
    // konversi tidak berjalan tanpa layar yang bisa menghentikannya.
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              AppPageHeader(
                title: l10n.progressTitle,
                onClose: cancelling ? () {} : cancel,
              ),
              Expanded(
                child: Consumer(
                  builder: (context, ref, _) {
                    // Progres hidup dibaca langsung dari controller konversi;
                    // state alur hanya berisi hasil akhir.
                    final live =
                        ref.watch(conversionControllerProvider).asData?.value ??
                        state;
                    return DmCenter(
                      children: [
                        DmDonut(
                          value: live?.fraction ?? 0,
                          detail: _detail(l10n, live?.progress),
                          size: isTabletWidth(context) ? 260 : 220,
                        ),
                        DmText(
                          flow.document?.displayName ?? '',
                          size: 19,
                          weight: FontWeight.w700,
                          align: TextAlign.center,
                        ),
                        if (flow.isBatch)
                          DmText(
                            l10n.progressBatch(
                              (flow.batchIndex ?? 0) + 1,
                              flow.documents.length,
                            ),
                            size: 13.5,
                            color: colors.textSecondary,
                          ),
                        DmText(
                          l10n.progressNotify,
                          size: 13.5,
                          color: colors.textSecondary,
                          align: TextAlign.center,
                        ),
                      ],
                    );
                  },
                ),
              ),
              DmBottomActions(
                children: [
                  AppButton(
                    label: cancelling
                        ? l10n.cancellingConversion
                        : l10n.actionCancelConversion,
                    variant: AppButtonVariant.secondary,
                    size: AppButtonSize.large,
                    onPressed: cancelling ? null : cancel,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PdfThumbnail extends ConsumerWidget {
  const _PdfThumbnail({required this.path});

  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final thumb = ref.watch(documentThumbnailProvider(path));
    final height = isTabletWidth(context) ? 280.0 : 186.0;

    return SizedBox(
      height: height,
      child: thumb.when(
        loading: () => DmSkeleton(height: height, radius: 16),
        // Thumbnail gagal BUKAN kondisi fatal. Konversi PDF tetap berjalan;
        // yang hilang cuma konfirmasi visual.
        error: (_, _) => Center(
          child: DmText(
            l10n.previewUnavailableTitle,
            size: 12.5,
            color: context.colors.onHeroMuted,
          ),
        ),
        data: (t) => ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(Uint8List.fromList(t.bytes), fit: BoxFit.contain),
        ),
      ),
    );
  }
}

/// Navigasi ke halaman hasil begitu alur selesai.
///
/// Dipakai `ref.listen` di dalam `build`, bukan `initState`: `initState`
/// tidak punya akses ke `ref`, dan `didChangeDependencies` berjalan lagi
/// setiap dependensi berubah sehingga bisa mem-push berulang. Riverpod
/// menjamin `ref.listen` di `build` hanya dipanggil saat nilai benar-benar
/// berubah - itulah yang mencegah halaman hasil ter-push dua kali.
void _listenForResult(BuildContext context, WidgetRef ref) {
  ref.listen<ConvertFlowState>(convertFlowProvider, (prev, next) {
    if (prev?.stage == next.stage) return;
    // Dibatalkan: alur kembali ke awal, jadi halaman ini ditutup.
    if (prev?.stage == FlowStage.converting &&
        next.stage == FlowStage.picking) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }
    // Gagal tetap dipush ke halaman hasil: user menekan "Convert",
    // menunggu, lalu berhak tahu apa yang terjadi.
    if (next.stage != FlowStage.done && next.stage != FlowStage.failed) {
      return;
    }

    // Kegagalan tidak diblokir. Kalau konversi gagal, user tetap perlu
    // melihat halaman hasil supaya bisa baca alasannya dan mencoba lagi.
    // Halaman hasil menandainya sendiri dari `ConversionState`.
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const ConvertResultPage()),
    );
  });
}
