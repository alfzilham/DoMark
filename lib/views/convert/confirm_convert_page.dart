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

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/services/platform/document_importer_channel.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/app_card.dart';
import 'package:domark/views/widgets/app_liquid_fill_progress.dart';
import 'package:domark/views/widgets/page_header.dart';
import 'package:domark/controllers/convert/convert_flow_controller.dart';
import 'package:domark/controllers/convert/conversion_controller.dart';
import 'package:domark/services/quota_guard.dart';
import 'package:domark/views/subscription/subscription_page.dart';
import 'package:domark/views/convert/convert_result_page.dart';

class ConfirmConvertPage extends ConsumerWidget {
  const ConfirmConvertPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    _listenForResult(context, ref);
    final l10n = AppLocalizations.of(context);

    final flow = ref.watch(convertFlowProvider);
    final doc = flow.document;

    if (doc == null) {
      // Alur kembali ke idle (misal setelah `reset`). Tampilkan
      // fallback yang jujur, bukan layar kosong.
      return Scaffold(body: Center(child: Text(l10n.confirmNoFile)));
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // `AppPageHeader` dengan `onBack`, bukan header sendiri: versi
            // back-nya sudah ada di komponen shared, dan aturan tap target
            // 48x48dp (DESIGN.md section 7) tidak boleh ditulis ulang di
            // tiap file. Aksi kembalinya tetap lokal: halaman ini me-reset
            // alur sebelum pop, supaya tidak ada state setengah jadi.
            AppPageHeader(
              title: l10n.confirmTitle,
              onBack: () {
                ref.read(convertFlowProvider.notifier).reset();
                Navigator.of(context).maybePop();
              },
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  if (flow.isBatch)
                    _BatchFileCard(flow: flow)
                  else
                    _FileCard(doc: doc),
                  const SizedBox(height: AppSpacing.md),
                  if (flow.isBatch)
                    _BatchCheckCard(flow: flow)
                  else
                    _QuotaCard(quota: flow.quota),
                  if (flow.message != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    _MessageCard(message: flow.message!),
                  ],
                  if (flow.xlsxInspectionFailed) ...[
                    const SizedBox(height: AppSpacing.md),
                    _MessageCard(message: l10n.xlsxInspectionFailed),
                  ],
                  if (flow.isBusy) ...[
                    const SizedBox(height: AppSpacing.md),
                    _ProgressCard(conversion: flow.conversion),
                  ],
                ],
              ),
            ),
            _ActionBar(flow: flow),
          ],
        ),
      ),
    );
  }
}

class _FileCard extends ConsumerWidget {
  const _FileCard({required this.doc});

  final ImportedDocument doc;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.backgroundAlternate,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.border),
                ),
                child: Text(
                  doc.format.toUpperCase().isEmpty
                      ? '?'
                      : doc.format.toUpperCase(),
                  style: AppTypography.rawMarkdown.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: colors.primary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_sizeLabel(doc.copiedBytes)} - disalin dalam '
                      '${doc.copyMillis} ms',
                      style: AppTypography.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Thumbnail hanya untuk PDF. Format lain memakai ikon format -
          // keputusan Fase 4: tidak menambah renderer third-party hanya
          // untuk thumbnail format non-PDF.
          if (doc.canRenderThumbnail) ...[
            const SizedBox(height: AppSpacing.md),
            _PdfThumbnail(path: doc.path),
          ],
        ],
      ),
    );
  }
}

class _BatchFileCard extends StatelessWidget {
  const _BatchFileCard({required this.flow});

  final ConvertFlowState flow;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${flow.documents.length} file dipilih',
            style: AppTypography.body.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var index = 0; index < flow.documents.length; index++) ...[
            if (index > 0) Divider(color: colors.border),
            Row(
              children: [
                Expanded(
                  child: Text(
                    flow.documents[index].displayName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  _sizeLabel(flow.documents[index].copiedBytes),
                  style: AppTypography.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
            if (flow.batchResults[index].message case final message?)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  message,
                  style: AppTypography.caption.copyWith(color: colors.error),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _BatchCheckCard extends StatelessWidget {
  const _BatchCheckCard({required this.flow});

  final ConvertFlowState flow;

  @override
  Widget build(BuildContext context) {
    final ready = flow.batchResults
        .where((item) => item.message == null)
        .length;
    return AppCard(
      child: Text(
        '$ready dari ${flow.documents.length} file siap diproses. '
        'File akan dikonversi satu per satu; file yang gagal tidak '
        'menghentikan file berikutnya.',
        style: AppTypography.caption.copyWith(
          color: context.colors.textSecondary,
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
    final colors = context.colors;
    final thumb = ref.watch(documentThumbnailProvider(path));

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.control),
      child: Container(
        // Rasio A4, supaya placeholder tidak melompat saat thumbnail
        // selesai dimuat.
        constraints: const BoxConstraints(maxHeight: 220),
        width: double.infinity,
        color: colors.backgroundAlternate,
        child: thumb.when(
          loading: () => const SizedBox(
            height: 160,
            child: Center(child: CircularProgressIndicator()),
          ),
          // Thumbnail gagal BUKAN kondisi fatal. Konversi PDF tetap
          // berjalan; yang hilang cuma konfirmasi visual.
          error: (_, _) => SizedBox(
            height: 72,
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.fileText, color: colors.textSecondary),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Pratinjau tidak tersedia',
                    style: AppTypography.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          data: (t) =>
              Image.memory(Uint8List.fromList(t.bytes), fit: BoxFit.contain),
        ),
      ),
    );
  }
}

class _QuotaCard extends StatelessWidget {
  const _QuotaCard({required this.quota});

  final QuotaCheck? quota;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    if (quota == null) {
      return AppCard(
        child: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: AppSpacing.sm),
            Text(l10n.quotaChecking),
          ],
        ),
      );
    }

    final q = quota!;
    final ok = q.allowed;
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ok ? LucideIcons.circleCheck : LucideIcons.circleAlert,
            color: ok ? colors.primary : colors.error,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ok
                      ? q.premium
                            ? l10n.quotaPremiumUnlimited
                            : l10n.quotaRemaining(q.remaining, q.dailyLimit)
                      : l10n.quotaUnavailable,
                  style: AppTypography.body.copyWith(
                    color: ok ? colors.textPrimary : colors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (!ok && q.message != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    q.message!,
                    style: AppTypography.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
                // CTA upgrade. SPEC.md section 4 dan section 7 keduanya
                // menyebutnya untuk kondisi kuota habis, dan tanpa ini
                // user hanya melihat tombol Convert yang mati - tidak ada
                // jalan keluar dari layar ini.
                //
                // Menuju SubscriptionPage, bukan Billing: billing masih
                // Fase 5, dan halaman itu sendiri baru dibuat di Fase 4
                // ini. Tombol Subscribe di sana sengaja nonaktif dengan
                // alasan yang tertulis terbuka.
                if (!ok) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: l10n.quotaViewPremium,
                    variant: AppButtonVariant.premium,
                    icon: LucideIcons.crown,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SubscriptionPage(),
                      ),
                    ),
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

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.triangleAlert, color: colors.error, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTypography.body.copyWith(color: colors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.conversion});

  final AsyncValue<ConversionState>? conversion;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final state = conversion?.asData?.value;
    final progress = state?.progress;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            progress?.detailLabel ?? 'Menyiapkan...',
            style: AppTypography.body.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          // DESIGN.md section 4.4: liquid fill, warna primary.
          AppLiquidFillProgress(value: state?.fraction ?? 0.0, height: 12),
        ],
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

class _ActionBar extends ConsumerWidget {
  const _ActionBar({required this.flow});

  final ConvertFlowState flow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(convertFlowProvider.notifier);
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: AppButton(
        label: flow.isBusy
            ? (flow.isBatch
                  ? 'Memproses ${((flow.batchIndex ?? 0) + 1)} dari ${flow.documents.length}...'
                  : 'Mengonversi...')
            : (flow.isBatch
                  ? 'Konversi ${flow.documents.length} file'
                  : 'Convert'),
        icon: LucideIcons.wand,
        size: AppButtonSize.large,
        expand: true,
        isLoading: flow.isBusy,
        // Disabled + pesan di kartu kuota di atas, bukan toast saat ditekan.
        onPressed: flow.canConvert ? () => controller.convert() : null,
      ),
    );
  }
}

String _sizeLabel(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
