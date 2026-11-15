// Halaman hasil konversi (SPEC.md section 10.2).
//
// PENTING soal paket gratis: sesuai SPEC.md section 4, Preview mode adalah
// fitur Premium. Jadi di free tier halaman ini TIDAK merender markdown -
// hanya memberi Copy / Share / Download. Menampilkan preview penuh di sini
// akan membuka fitur premium tanpa payment.
//
// Yang ditampilkan di free tier:
//   - Berhasil / gagal
//   - Nama file hasil dan ukurannya
//   - Jumlah karakter dan aset gambar
//   - Warning validasi kalau ada (mis. gambar tidak semuanya terekstraksi)
//   - Aksi: Copy, Share, Download, Convert lagi

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:path/path.dart' as p;

import 'package:domark/services/platform/output_store_channel.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/app_card.dart';
import 'package:domark/controllers/convert/convert_flow_controller.dart';
import 'package:domark/controllers/convert/conversion_controller.dart';
import 'package:domark/views/preview/preview_page.dart';
import 'package:domark/controllers/subscription/premium_access_provider.dart';
import 'package:domark/views/subscription/subscription_page.dart';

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

    // Dua kondisi berbeda harus dibedakan, dan hanya satu yang punya
    // penjelasan:
    //
    //   - `conversion == null`  -> alur belum jalan. Fallback jujur.
    //   - `conversion.hasError` -> konversi sudah dicoba dan GAGAL. Ini
    //     kondisi yang paling sering, jadi halaman wajib menampilkannya,
    //     bukan diam-diam jatuh ke fallback.
    //
    // Sebelumnya keduanya jatuh ke teks "Belum ada hasil konversi.", dan
    // seluruh markup gagal di halaman ini tidak pernah tampil sama sekali.
    final failed = conversion?.hasError ?? false;

    if (conversion == null) {
      return Scaffold(
        body: Center(
          child: Text(
            l10n.noConversionResult,
            style: AppTypography.body.copyWith(color: colors.textSecondary),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(failed ? l10n.conversionFailed : l10n.conversionFinished),
        backgroundColor: colors.background,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  _StatusCard(state: state, failed: failed),
                  const SizedBox(height: AppSpacing.md),
                  if (!failed && state != null) ...[
                    _OutputCard(state: state),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _Actions(flow: flow, failed: failed),
                  if (flow.message != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      flow.message!,
                      style: AppTypography.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                  if (!ref.watch(premiumAccessProvider)) ...[
                    const SizedBox(height: AppSpacing.md),
                    const _FreeTierNote(),
                  ],
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md + MediaQuery.of(context).padding.bottom,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.border)),
              ),
              child: AppButton(
                label: l10n.actionConvertAgain,
                icon: LucideIcons.fileText,
                expand: true,
                onPressed: () {
                  ref.read(convertFlowProvider.notifier).reset();
                  Navigator.of(context).maybePop();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BatchResultPage extends StatelessWidget {
  const _BatchResultPage({required this.results});

  final List<BatchDocumentResult> results;

  @override
  Widget build(BuildContext context) {
    final succeeded = results.where((item) => item.success).length;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.conversionBatchResults)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Text(l10n.batchSummary(succeeded, results.length)),
            const SizedBox(height: AppSpacing.md),
            for (final item in results) ...[
              AppCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      item.success
                          ? LucideIcons.circleCheck
                          : LucideIcons.circleAlert,
                      color: item.success
                          ? context.colors.primary
                          : context.colors.error,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.document.displayName),
                          Text(
                            item.success
                                ? l10n.batchConversionSuccess
                                : item.message ?? l10n.conversionFailed,
                            style: AppTypography.caption.copyWith(
                              color: item.success
                                  ? context.colors.textSecondary
                                  : context.colors.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(AppSpacing.md),
        child: AppButton(
          label: l10n.conversionFinished,
          onPressed: () {
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.state, required this.failed});

  /// Null kalau konversi gagal sebelum `ConversionState` terbentuk.
  final ConversionState? state;

  final bool failed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            failed ? LucideIcons.circleAlert : LucideIcons.circleCheck,
            color: failed ? colors.error : colors.primary,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  failed ? l10n.conversionFailed : l10n.conversionSuccess,
                  style: AppTypography.body.copyWith(
                    color: failed ? colors.error : colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (state?.elapsedMs != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    l10n.conversionDuration(_seconds(state!.elapsedMs!)),
                    style: AppTypography.caption.copyWith(
                      color: colors.textSecondary,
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

class _OutputCard extends StatelessWidget {
  const _OutputCard({required this.state});

  final ConversionState state;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final path = state.outputPath;
    // `p.basename`, bukan `Platform.pathSeparator`: pemisah path di
    // Android memang `/`, tapi asumsi platform ini rapuh, dan paket
    // `path` sudah jadi dependency sehingga membersihkannya gratis.
    final name = path == null || path.isEmpty ? '-' : p.basename(path);
    final isZip = name.endsWith('.zip');

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isZip ? LucideIcons.fileArchive : LucideIcons.fileText,
                color: colors.primary,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: 4,
            children: [
              _Stat(
                label: l10n.characters,
                value: '${state.markdown?.length ?? 0}',
              ),
              _Stat(label: l10n.images, value: '${state.imageCount}'),
              _Stat(
                label: l10n.type,
                value: isZip ? l10n.markdownWithAssets : l10n.markdownOnly,
              ),
            ],
          ),
          // Warning validasi: hasil tetap dipakai, tapi ada yang tidak
          // lengkap. Ini harus terlihat, bukan disembunyikan.
          if (state.hasWarning) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: colors.premium.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadii.control),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    LucideIcons.triangleAlert,
                    size: 16,
                    color: colors.premium,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      state.validation!.issues.map((i) => i.message).join(' '),
                      style: AppTypography.caption.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Satu `Text` dengan dua span, bukan dua `Text`: screen reader
    //sebaliknya membaca dua node terpisah sebagai dua item yang tidak
    // berhubungan ("Gambar", lalu "0").
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: AppTypography.caption.copyWith(color: colors.textSecondary),
          ),
          TextSpan(
            text: value,
            style: AppTypography.caption.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({required this.flow, required this.failed});

  final ConvertFlowState flow;
  final bool failed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final path = flow.conversion?.asData?.value.outputPath;
    if (failed || path == null || path.isEmpty) return const SizedBox.shrink();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.resultActionsHeading,
            style: AppTypography.body.copyWith(
              color: context.colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: l10n.copyMarkdown,
            icon: LucideIcons.copy,
            expand: true,
            onPressed: () async {
              final md = flow.conversion!.asData!.value.markdown ?? '';
              // Clipboard adalah hal yang jujur untuk free tier: user
              // mendapat isi markdown-nya tanpa perlu render preview.
              await Clipboard.setData(ClipboardData(text: md));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(l10n.markdownCopied)));
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: l10n.shareFile,
            icon: LucideIcons.share2,
            variant: AppButtonVariant.secondary,
            expand: true,
            onPressed: () => _share(context, path),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: l10n.previewPremium,
            icon: LucideIcons.eye,
            variant: AppButtonVariant.premium,
            expand: true,
            onPressed: () {
              final hasPremiumAccess = ref.read(premiumAccessProvider);
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => hasPremiumAccess
                      ? PreviewPage(outputPath: path)
                      : const SubscriptionPage(),
                ),
              );
            },
          ),
        ],
      ),
    );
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

class _FreeTierNote extends StatelessWidget {
  const _FreeTierNote();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.lock, size: 18, color: colors.premium),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              l10n.freeTierPreviewNote,
              style: AppTypography.caption.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _seconds(int ms) {
  if (ms < 1000) return '$ms ms';
  return '${(ms / 1000).toStringAsFixed(1)} detik';
}
