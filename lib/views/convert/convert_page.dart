// Home/Convert (SPEC.md section 10.1).
//
// Alur: tombol "Convert File" -> picker native -> halaman konfirmasi
// (validasi + preview singkat) -> progress liquid fill -> halaman hasil.
//
// CTA membuka picker sistem (SAF) secara langsung - ini yang ditulis di
// SPEC.md section 10.1 setelah revisi Batch 3b, BUKAN penyimpangan dari
// SPEC. Alasannya sudah dikunci di sana: picker SAF menampilkan Files
// serta Google Drive/OneDrive secara otomatis kalau aplikasi tersebut
// terpasang (keduanya mendaftarkan DocumentsProvider), sehingga entri
// terpisah tidak menambah pilihan apa pun; Camera dan Photos tidak
// relevan karena aplikasi ini menerima dokumen terstruktur, bukan
// gambar - mengambil foto berarti butuh OCR yang di luar scope.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/controllers/app/notification_controller.dart';
import 'package:domark/services/platform/document_importer_channel.dart';
import 'package:domark/controllers/onboarding/current_profile_provider.dart';
import 'package:domark/controllers/history/history_providers.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/app_card.dart';
import 'package:domark/views/widgets/app_section_header.dart';
import 'package:domark/services/checkpoint_service.dart';
import 'package:domark/controllers/convert/convert_flow_controller.dart';
import 'package:domark/views/history/history_detail_page.dart';
import 'package:domark/views/history/history_entry_line.dart';
import 'package:domark/models/onboarding/user_role.dart';
import 'package:domark/views/convert/confirm_convert_page.dart';
import 'package:domark/views/convert/convert_result_page.dart';
import 'package:domark/views/convert/resume_section.dart';

class ConvertPage extends ConsumerStatefulWidget {
  const ConvertPage({super.key, this.tourAnchorKey});

  /// Disorot oleh App Tour step 1 (SPEC.md section 9).
  final GlobalKey? tourAnchorKey;

  @override
  ConsumerState<ConvertPage> createState() => ConvertPageState();
}

class ConvertPageState extends ConsumerState<ConvertPage> {
  /// Dipanggil FAB navigasi bawah dan memakai alur konversi Home yang sama.
  Future<void> startFromBottomBar() => _startFlow(context, ref);

  @override
  Widget build(BuildContext context) {
    _listenForHomeResumeResult(context, ref);
    final colors = context.colors;
    final profile = ref.watch(currentProfileProvider).value;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HomeHeader(
          name: profile?.displayName,
          role: _roleLabel(profile?.role, profile?.customRole, l10n),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              AppButton(
                key: widget.tourAnchorKey,
                label: l10n.actionConvertFile,
                icon: LucideIcons.fileText,
                size: AppButtonSize.large,
                onPressed: () => _startFlow(context, ref),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: l10n.homeBatchConvert,
                variant: AppButtonVariant.secondary,
                onPressed: () => _startBatchFlow(context, ref),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.homeSupportedFormats,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              // SPEC.md section 10.1 butir tambahan: Home menampilkan
              // pekerjaan yang belum selesai. Diletakkan SEBELUM
              // "Yang bisa dikonversi" karena lebih penting: kalau ada
              // pekerjaan yang terpotong, itu hal pertama yang perlu
              // diputuskan user, bukan informasi format.
              const ResumeSection(),
              const SizedBox(height: AppSpacing.lg),
              SectionHeader(l10n.homeSupportedFormatsHeading),
              _FormatGrid(),
              const SizedBox(height: AppSpacing.lg),
              // SPEC.md section 10.1 item 5: Home menampilkan
              // quick-access riwayat terakhir. Read-only - tanpa
              // swipe hapus, karena menghapus dari Home adalah
              // tindakan yang terlalu cepat untuk sengaja, dan
              // tidak ada tempat untuk undo di sana.
              const _RecentHistorySection(),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                child: Row(
                  children: [
                    Icon(LucideIcons.shield, color: colors.primary),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        l10n.homePrivacy,
                        style: AppTypography.body.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Buka picker, lalu navigasi ke halaman konfirmasi.
  ///
  /// Navigasi dilakukan SETELAH picker selesai, bukan sebelum. Kalau
  /// halaman konfirmasi dibuka lebih dulu dan user batal memilih, kita
  /// meninggalkan user di layar yang isinya "Tidak ada file yang dipilih" -
  /// experiences yang membingungkan. Picker dulu, baru pindah halaman.
  Future<void> _startFlow(BuildContext context, WidgetRef ref) async {
    final flow = ref.read(convertFlowProvider.notifier);
    final navigator = Navigator.of(context);

    // SPEC.md section 4: notifikasi saat konversi selesai. Izinnya
    // diminta di sini - setelah user menekan tombol utama, sebelum picker
    // terbuka - karena di titik itu alasan popsinya jelas: "kami akan
    // memberitahu kalau selesai".
    //
    // Kalau izin sudah diberikan, method ini keluar tanpa dialog. Kalau
    // user menolak, Android berhenti menampilkan dialog setelah penolakan
    // ke-2, jadi konsekuensinya hanya panggilan sunyi - tidak ada dialog
    // berulang yang mengganggu. Menyimpan penanda "sudah pernah ditanya"
    // butuh kolom baru di Drift plus migrasi, dan itu tidak sebanding
    // dengan hemat satu dialog.
    //
    // Panggilan ini tidak boleh menggagalkan konversi: user yang tidak
    // care soal notifikasi tetap harus bisa mengonversi dokumennya.
    if (!await ref.read(notificationControllerProvider).canNotify()) {
      await ref.read(notificationControllerProvider).requestPermission();
    }

    await flow.pick();

    // `pick()` mengembalikan void, jadi yang menentukan "ada file" adalah
    // state. Kalau stage kembali ke `picking`, berarti user membatalkan
    // atau impor gagal - keduanya sudah punya messaging-nya sendiri di Home.
    if (!context.mounted) return;
    final state = ref.read(convertFlowProvider);
    if (state.stage == FlowStage.picking) return;
    if (state.needsHiddenSheetConfirmation) {
      final includeHidden = await _askAboutHiddenSheets(context, state);
      if (!context.mounted) return;
      flow.decideHiddenSheets(includeHidden);
    }

    await navigator.push(
      MaterialPageRoute<void>(builder: (_) => const ConfirmConvertPage()),
    );
  }

  Future<void> _startBatchFlow(BuildContext context, WidgetRef ref) async {
    if (!await ref.read(notificationControllerProvider).canNotify()) {
      await ref.read(notificationControllerProvider).requestPermission();
    }
    await ref.read(convertFlowProvider.notifier).pickBatch();
    if (!context.mounted) return;
    final flow = ref.read(convertFlowProvider);
    if (flow.stage != FlowStage.confirming) return;
    if (flow.needsHiddenSheetConfirmation) {
      final includeHidden = await _askAboutHiddenSheets(context, flow);
      if (!context.mounted) return;
      ref.read(convertFlowProvider.notifier).decideHiddenSheets(includeHidden);
    }
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ConfirmConvertPage()));
  }

  Future<bool> _askAboutHiddenSheets(
    BuildContext context,
    ConvertFlowState flow,
  ) async {
    final l10n = AppLocalizations.of(context);
    final documents = <ImportedDocument>[
      if (flow.isBatch) ...flow.documents,
      if (!flow.isBatch && flow.document != null) flow.document!,
    ];
    final entries = flow.hiddenSheetsByPath.entries
        .map((entry) {
          final document = documents.firstWhere(
            (item) => item.path == entry.key,
            orElse: () => ImportedDocument(
              uri: entry.key,
              displayName: entry.key.split(RegExp(r'[/\\]')).last,
              path: entry.key,
              format: 'xlsx',
              copiedBytes: 0,
              copyMillis: 0,
            ),
          );
          return l10n.xlsxHiddenSheetFile(
            document.displayName,
            entry.value
                .map((sheet) => '${sheet.name} (${sheet.state})')
                .join(', '),
          );
        })
        .join('\n');

    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.xlsxHiddenSheetTitle),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.xlsxHiddenSheetMessage),
                  const SizedBox(height: 12),
                  Text(l10n.xlsxHiddenSheetListTitle),
                  const SizedBox(height: 8),
                  SelectableText(entries),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.xlsxHiddenSheetVisibleOnly),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.xlsxHiddenSheetExportAll),
              ),
            ],
          ),
        ) ??
        false;
  }

  /// Label role untuk sapaan di Home.
  ///
  /// Untuk role "Lainnya" teks yang diketik user, bukan label
  /// generik "Lainnya" - sama seperti yang dilakukan drawer. Kalau tidak,
  /// user yang mengisi role manual akan melihat "Lainnya" di Home dan
  /// berpikir inputnya hilang.
  String? _roleLabel(String? key, String? customRole, AppLocalizations l10n) {
    if (key == null) return null;
    final role = UserRole.fromStorageKey(key);
    if (role == UserRole.lainnya) {
      final custom = customRole?.trim();
      return (custom == null || custom.isEmpty) ? l10n.roleOther : custom;
    }
    return switch (role) {
      UserRole.mahasiswa => l10n.roleStudent,
      UserRole.dosen => l10n.roleTeacher,
      UserRole.profesional => l10n.roleProfessional,
      UserRole.lainnya => l10n.roleOther,
    };
  }
}

/// Navigasi ke halaman hasil setelah resume dari Home selesai.
///
/// INI YANG SEBELUMNYA TIDAK ADA, dan Ketiadaan inilah yang membuat user
/// menekan "Lanjutkan" 31 kali. Rantainya berjalan, konversi selesai,
/// checkpoint terbuang - tapi `Home` tidak punya satu pun `ref.listen`,
/// jadi tidak ada navigasi, tidak ada snackbar, tidak ada apa pun. Tekan
/// pertama berhasil dan user tidak punya cara apa pun untuk mengetahuinya.
///
/// Bentuknya sama persis dengan listener di `confirm_convert_page.dart`,
/// dan disalin ke sana dengan alasan yang sama: `ref.listen` di dalam
/// `build` dijamin Riverpod hanya dipanggil saat nilai benar-benar berubah,
/// jadi halaman hasil tidak akan ter-push dua kali.
///
/// `homeResumeInFlightProvider` membatasi ini ke resume yang benar-benar
/// dimulai dari Home. Tanpa itu, `Home` masih hidup di nav stack saat user
/// mengonversi lewat picker dan akan menavigate kedua kali.
void _listenForHomeResumeResult(BuildContext context, WidgetRef ref) {
  ref.listen<ConvertFlowState>(convertFlowProvider, (prev, next) {
    if (prev?.stage == next.stage) return;
    if (next.stage != FlowStage.done && next.stage != FlowStage.failed) {
      return;
    }
    if (!ref.read(homeResumeInFlightProvider)) return;

    // Kegagalan juga dipush, sama seperti di halaman konfirmasi: user
    // menekan "Lanjutkan", lalu berhak tahu apa yang terjadi - termasuk
    // bahwa payload-nya sudah hilang.
    // Kartu harus hilang begitu pekerjaan selesai. Kalau tidak, user
    // kembali ke Home dan menemukan kartu yang menunjuk ke payload yang
    // sudah dibuang - persis kondisi yatim yang ditemukan di device.
    ref.invalidate(resumableJobsProvider);
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ConvertResultPage()));
  });
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.name, required this.role});

  final String? name;
  final String? role;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final greeting = name == null || name!.trim().isEmpty
        ? l10n.homeGreeting
        : l10n.homeGreetingNamed(name!.trim());

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: AppTypography.h1.copyWith(color: colors.textPrimary),
                ),
                if (role != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    role!,
                    style: AppTypography.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          // DESIGN.md section 7: 48x48dp. Di tablet tidak ada drawer (rail
          // menggantikan navigasi), jadi tombol menu tidak ditampilkan.
          Builder(
            builder: (context) {
              if (!(Scaffold.maybeOf(context)?.hasDrawer ?? false)) {
                return const SizedBox.shrink();
              }
              return IconButton(
                onPressed: Scaffold.of(context).openDrawer,
                icon: Icon(LucideIcons.menu, color: colors.textPrimary),
                tooltip: l10n.menu,
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.minTapTarget,
                  minHeight: AppSpacing.minTapTarget,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _FormatGrid extends StatelessWidget {
  const _FormatGrid();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final items = <(String, String, String, Color, Color)>[
      (
        'DOCX',
        l10n.formatDocx,
        l10n.formatDocxDetails,
        colors.primary,
        colors.onPrimary,
      ),
      (
        'PPTX',
        l10n.formatPptx,
        l10n.formatPptxDetails,
        colors.terraSoft,
        colors.terra,
      ),
      (
        'XLSX',
        l10n.formatXlsx,
        l10n.formatXlsxDetails,
        colors.goldSoft,
        colors.textPrimary,
      ),
      (
        'PDF',
        l10n.formatPdf,
        l10n.formatPdfDetails,
        colors.soft,
        colors.textPrimary,
      ),
    ];

    return Column(
      children: [
        for (final (ext, formatTitle, desc, tileBg, tileFg) in items)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: tileBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      ext,
                      style: AppTypography.rawMarkdown.copyWith(
                        fontSize: 11,
                        color: tileFg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatTitle,
                          style: AppTypography.body.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          desc,
                          style: AppTypography.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Quick-access riwayat terakhir (SPEC.md section 10.1 item 5).
///
/// Sepenuhnya read-only. Kalau belum ada riwayat, bagian ini TIDAK
/// dirender sama sekali - bukan menampilkan empty state. Di Home sudah
/// ada CTA utama dan penjelasan format; empty state kedua hanya menambah
/// kebisingan. Empty state yang tepat sudah ada di tab Riwayat.
class _RecentHistorySection extends ConsumerWidget {
  const _RecentHistorySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(recentHistoryPreviewProvider);
    final entries = async.asData?.value ?? const <ConversionHistoryEntry>[];
    if (entries.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(l10n.homeLastConverted),
        for (final e in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => HistoryDetailPage(entry: e),
                ),
              ),
              // Chevron disembunyikan: tiga chevron beruntun di Home
              // terlihat ramai, dan ke mana pun kartu ini membawa
              // sudah jelas dari posisinya.
              child: HistoryEntryLine(entry: e, showChevron: false),
            ),
          ),
      ],
    );
  }
}
