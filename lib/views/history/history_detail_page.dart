// Halaman detail satu entry Riwayat (SPEC.md section 10.3 + 10.2).
//
// Berbeda dari `ConvertResultPage` yang hidup dari state converter di
// memori: halaman ini dibangun ulang dari baris database, jadi harus
// membaca file hasilnya sendiri lewat `readResultMarkdown`.
//
// FREE TIER (sesuai SPEC.md section 4 dan section 10.2)
//   Copy  -> butuh teks markdown, dibaca dari file hasil
//   Share -> perlu path file, tidak perlu teks
//   Preview RENDER -> fitur premium, jadi TIDAK dirender di sini.
//     Yang ditampilkan adalah catatan paywall, bukan teks yangYA dipotong
//     sebagian. Preview yang masih setengah jadi lebih buruk dikunci penuh
//     karena user mengira aplikasinya rusak.
//
// Kalau file hasilnya sudah hilang (user membersihnya lewat file manager,
// atau tersimpan di device lain), halaman ini harus tetap berguna untuk
// Share dan hapus - jadi kegagalannya tidak diblokir total, hanya tombol
// Copy yang nonaktif.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/platform/converter_channel.dart';
import 'package:domark/services/platform/output_store_channel.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/app_card.dart';
import 'package:domark/views/widgets/format_badge.dart';
import 'package:domark/views/editor/markdown_editor_page.dart';
import 'package:domark/views/preview/preview_page.dart';
import 'package:domark/controllers/subscription/premium_access_provider.dart';
import 'package:domark/views/subscription/subscription_page.dart';
import 'package:domark/views/history/history_format.dart';

class HistoryDetailPage extends ConsumerStatefulWidget {
  const HistoryDetailPage({super.key, required this.entry});

  final ConversionHistoryEntry entry;

  @override
  ConsumerState<HistoryDetailPage> createState() => _HistoryDetailPageState();
}

class _HistoryDetailPageState extends ConsumerState<HistoryDetailPage> {
  Future<MarkdownLoad>? _markdown;
  bool _copied = false;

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
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final e = widget.entry;
    final path = e.outputPath;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.detailTitle),
        backgroundColor: colors.background,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            _SourceCard(entry: e),
            const SizedBox(height: AppSpacing.md),
            _StatsCard(entry: e),
            const SizedBox(height: AppSpacing.md),
            FutureBuilder<MarkdownLoad>(
              future: _markdown,
              builder: (context, snap) => _Actions(
                entry: e,
                load: snap.connectionState == ConnectionState.waiting
                    ? null
                    : snap.data,
                copied: _copied,
                onCopy: (m) => _copy(m),
                onShare: path.isEmpty ? null : () => _share(path),
                onPreview: path.isEmpty ? null : () => _openPreview(path),
                onEdit: path.isEmpty ? null : () => _openEditor(path),
                onRetryLoad: _load,
              ),
            ),
            if (!ref.watch(premiumAccessProvider)) ...[
              const SizedBox(height: AppSpacing.md),
              const _PremiumNote(),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _copy(String markdown) async {
    final messenger = ScaffoldMessenger.of(context);
    final copiedMessage = AppLocalizations.of(context).detailCopied;
    await Clipboard.setData(ClipboardData(text: markdown));
    messenger.showSnackBar(SnackBar(content: Text(copiedMessage)));
    if (mounted) setState(() => _copied = true);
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
    final hasPremiumAccess = ref.read(premiumAccessProvider);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => hasPremiumAccess
            ? PreviewPage(outputPath: path)
            : const SubscriptionPage(),
      ),
    );
  }

  void _openEditor(String path) {
    final hasPremiumAccess = ref.read(premiumAccessProvider);
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => hasPremiumAccess
                ? MarkdownEditorPage(outputPath: path)
                : const SubscriptionPage(),
          ),
        )
        .then((_) {
          if (mounted) setState(_load);
        });
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({required this.entry});

  final ConversionHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppCard(
      child: Row(
        children: [
          FormatBadge(format: entry.sourceFormat),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.sourceFileName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatHistoryDate(entry.createdAt),
                  style: AppTypography.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                if (entry.outputPath.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    entry.outputType == 'zip'
                        ? 'Markdown + aset gambar'
                        : 'Markdown',
                    style: AppTypography.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ] else
                  Text(
                    'File hasil sudah tidak ada di perangkat ini.',
                    style: AppTypography.caption.copyWith(color: colors.error),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.entry});

  final ConversionHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ringkasan',
            style: AppTypography.body.copyWith(
              color: context.colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Satu Text ber-span, bukan beberapa Text terpisah, supaya screen
          // reader membacanya sebagai satu pasangan label-nilai.
          Text.rich(
            TextSpan(
              children: [
                _stat(context, 'Karakter', '${entry.characterCount}'),
                TextSpan(
                  text: '  \u00b7  ',
                  style: AppTypography.caption.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
                _stat(context, 'Gambar', '${entry.assetCount}'),
                TextSpan(
                  text: '  \u00b7  ',
                  style: AppTypography.caption.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
                _stat(context, 'Asal', formatBytes(entry.sourceSizeBytes)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  TextSpan _stat(BuildContext context, String label, String value) {
    final colors = context.colors;
    return TextSpan(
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
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.entry,
    required this.load,
    required this.copied,
    required this.onCopy,
    required this.onShare,
    required this.onPreview,
    required this.onEdit,
    required this.onRetryLoad,
  });

  final ConversionHistoryEntry entry;

  /// Hasil baca markdown, atau `null` kalau masih membaca.
  final MarkdownLoad? load;
  final bool copied;
  final void Function(String markdown) onCopy;
  final VoidCallback? onShare;
  final VoidCallback? onPreview;
  final VoidCallback? onEdit;
  final VoidCallback onRetryLoad;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final noPath = entry.outputPath.isEmpty;
    final unreadable = _unreadableOf(load);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Simpan atau bagikan hasilnya',
            style: AppTypography.body.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (noPath)
            _UnreadableNote(
              message:
                  'Entry ini tetap ada, tapi lokasi file hasilnya '
                  'tidak diketahui. Coba convert ulang dokumennya.',
              canRetry: false,
              onRetryLoad: onRetryLoad,
            )
          else if (load == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (unreadable != null)
            // Pesan di sini berasal dari kode alasan milik native atau
            // dari pelaporan channel yang rusak - bukan satu teks generik
            // untuk semua kemungkinan. Tombol "coba lagi" hanya muncul
            // kalau mencoba ulang masuk akal: file yang hilang tidak akan
            // kembali karena kita mencarinya lagi.
            _UnreadableNote(
              message: unreadable.$1,
              canRetry: unreadable.$2,
              onRetryLoad: onRetryLoad,
            )
          else if (load is MarkdownLoaded && (load! as MarkdownLoaded).isEmpty)
            const _UnreadableNote(
              message:
                  'File hasilnya terbaca tapi isinya kosong, jadi '
                  'tidak ada teks yang bisa disalin.',
              canRetry: false,
            )
          else
            AppButton(
              label: copied
                  ? AppLocalizations.of(context).detailCopiedLabel
                  : AppLocalizations.of(context).copyMarkdown,
              icon: copied ? LucideIcons.check : LucideIcons.copy,
              expand: true,
              onPressed: () => onCopy((load! as MarkdownLoaded).markdown),
            ),
          if (!noPath) ...[
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: AppLocalizations.of(context).shareFile,
              icon: LucideIcons.share2,
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: onShare,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: AppLocalizations.of(context).previewPremium,
              icon: LucideIcons.eye,
              variant: AppButtonVariant.premium,
              expand: true,
              onPressed: onPreview,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: AppLocalizations.of(context).editMarkdownPremium,
              icon: LucideIcons.pencilLine,
              variant: AppButtonVariant.premium,
              expand: true,
              onPressed: onEdit,
            ),
          ],
        ],
      ),
    );
  }

  /// Pesan + boleh-coba-lagi untuk hasil baca yang gagal.
  ///
  /// Mengembalikan `null` kalau baca berhasil. Ketiga varian
  /// [MarkdownLoad] punya jawaban berbeda dan tidak boleh disamakan:
  /// satu berarti file tidak ada, satu berarti salurannya rusak, dan
  /// `MarkdownLoaded` yang kosong bukan kegagalan sama sekali.
  static (String, bool)? _unreadableOf(MarkdownLoad? load) {
    if (load is MarkdownUnavailable) return (load.message, load.canRetry);
    if (load is MarkdownChannelBroken) return (load.message, load.canRetry);
    return null;
  }
}

/// Catatan bahwa teks markdown tidak bisa ditampilkan.
///
/// Dipakai untuk semua bentuk kegagalan, karena bentuk INI yang dulu jadi
/// masalah: file hilang, file di luar penyimpanan, arsip rusak, dan
/// saluran yang rusak semuanya dirender sebagai tombol Copy grey tanpa
/// satu kata pun penjelasan. User tidak punya apa pun untuk dilakukan.
///
/// Tombol "coba lagi" sengaja disembunyikan kalau [canRetry] false. Untuk
/// file yang sudah hilang, mencoba ulang tidak akan mengubah apa pun, dan
/// tombol yang terlihat bisa diketuk tapi tidak melakukan apa-apa adalah
/// Instruksi palsu - lebih buruk daripada tidak ada.
class _UnreadableNote extends StatelessWidget {
  const _UnreadableNote({
    required this.message,
    required this.canRetry,
    this.onRetryLoad,
  });

  final String message;
  final bool canRetry;
  final VoidCallback? onRetryLoad;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(LucideIcons.triangleAlert, size: 18, color: colors.error),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: AppTypography.caption.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        if (canRetry && onRetryLoad != null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: AppLocalizations.of(context).retryLoad,
            icon: LucideIcons.rotateCw,
            variant: AppButtonVariant.secondary,
            expand: true,
            onPressed: onRetryLoad,
          ),
        ],
      ],
    );
  }
}

class _PremiumNote extends StatelessWidget {
  const _PremiumNote();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.lock, size: 18, color: colors.premium),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              AppLocalizations.of(context).freeTierPreviewNote,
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
