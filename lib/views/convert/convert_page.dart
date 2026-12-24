// Home/Convert (SPEC.md section 10.1).
//
// Alur: tombol "Pilih file" -> picker native -> halaman konfirmasi
// (validasi + preview singkat) -> progres donut -> halaman hasil.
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
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/quota_segments.dart';
import 'package:domark/controllers/convert/quota_today_provider.dart';
import 'package:domark/views/navigation/app_routes.dart' show AppTab;
import 'package:domark/views/navigation/app_shell.dart';
import 'package:domark/services/checkpoint_service.dart';
import 'package:domark/controllers/convert/convert_flow_controller.dart';
import 'package:domark/views/history/history_detail_page.dart';
import 'package:domark/views/history/history_entry_line.dart';
import 'package:domark/models/onboarding/user_role.dart';
import 'package:domark/views/convert/confirm_convert_page.dart';
import 'package:domark/views/convert/convert_result_page.dart';
import 'package:domark/views/convert/resume_section.dart';

class ConvertPage extends ConsumerStatefulWidget {
  const ConvertPage({super.key});

  @override
  ConsumerState<ConvertPage> createState() => ConvertPageState();
}

class ConvertPageState extends ConsumerState<ConvertPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Kuota berganti hari saat aplikasi di latar belakang: hitung ulang.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(quotaTodayProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Dipanggil FAB navigasi bawah dan memakai alur konversi Home yang sama.
  Future<void> startFromBottomBar() => _startFlow(context, ref);

  @override
  Widget build(BuildContext context) {
    _listenForHomeResumeResult(context, ref);
    final profile = ref.watch(currentProfileProvider).value;
    final l10n = AppLocalizations.of(context);
    final tablet = isTabletWidth(context);
    final hasResume =
        ref.watch(resumableJobsProvider).asData?.value.isNotEmpty ?? false;
    final role = _roleLabel(profile?.role, profile?.customRole, l10n);
    final major = profile?.major?.trim();

    final hero = _QuotaHero(onPick: () => _startFlow(context, ref));
    final batch = AppButton(
      label: l10n.homeBatchConvert,
      icon: LucideIcons.files,
      variant: AppButtonVariant.secondary,
      onPressed: () => _startBatchFlow(context, ref),
    );
    // ResumeSection selalu ada di pohon (ia juga menyegarkan daftar saat
    // aplikasi kembali ke depan), dan merender kosong kalau tidak ada.
    const resume = ResumeSection();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HomeHeader(
          name: profile?.displayName,
          role: [
            ?role,
            if (major != null && major.isNotEmpty) major,
          ].join(', '),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            children: tablet
                ? [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: DmColumn(
                            padding: EdgeInsets.zero,
                            children: [
                              hero,
                              batch,
                              DmTip(
                                title: l10n.homeTipTitle,
                                text: l10n.homeTipBody,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              resume,
                              _RecentHistorySection(limit: hasResume ? 3 : 4),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    DmSectionHead(l10n.homeSupportedFormatsHeading),
                    const SizedBox(height: 10),
                    const DmCard(child: _FormatGrid()),
                  ]
                : [
                    hero,
                    const SizedBox(height: 12),
                    resume,
                    batch,
                    if (!hasResume) ...[
                      const SizedBox(height: 12),
                      DmSectionHead(l10n.homeSupportedFormatsHeading),
                      const SizedBox(height: 10),
                      const _FormatGrid(),
                      const SizedBox(height: 12),
                      const _RecentHistorySection(limit: 1),
                    ],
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
      if (includeHidden == null) {
        flow.reset();
        return;
      }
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
      if (includeHidden == null) {
        ref.read(convertFlowProvider.notifier).reset();
        return;
      }
      ref.read(convertFlowProvider.notifier).decideHiddenSheets(includeHidden);
    }
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ConfirmConvertPage()));
  }

  /// Null berarti user membatalkan.
  Future<bool?> _askAboutHiddenSheets(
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

    return showDmSheet<bool>(
      context,
      dismissible: false,
      builder: (sheetContext) => [
        const Align(
          alignment: Alignment.centerLeft,
          child: DmTile(LucideIcons.eyeOff, tone: DmTone.gold, size: 56),
        ),
        DmText(l10n.xlsxHiddenSheetTitle, size: 21, weight: FontWeight.w700),
        DmText(
          l10n.xlsxHiddenSheetMessage,
          size: 14.5,
          color: context.colors.textSecondary,
        ),
        DmCard(
          radius: 18,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DmText(
                l10n.xlsxHiddenSheetListTitle,
                size: 13,
                weight: FontWeight.w700,
              ),
              const SizedBox(height: 4),
              SelectableText(
                entries,
                style: AppTypography.body.copyWith(
                  fontSize: 14,
                  color: context.colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        AppButton(
          label: l10n.xlsxHiddenSheetVisibleOnly,
          onPressed: () => Navigator.of(sheetContext).pop(false),
        ),
        AppButton(
          label: l10n.xlsxHiddenSheetExportAll,
          variant: AppButtonVariant.secondary,
          onPressed: () => Navigator.of(sheetContext).pop(true),
        ),
        AppButton(
          label: l10n.actionCancel,
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.of(sheetContext).pop(),
        ),
      ],
    );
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
  final String role;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final trimmed = name?.trim() ?? '';
    final greeting = trimmed.isEmpty
        ? l10n.homeGreeting
        : l10n.homeGreetingNamed(trimmed);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.gold,
                shape: BoxShape.circle,
              ),
              child: trimmed.isEmpty
                  ? Icon(LucideIcons.userRound, color: colors.onGold)
                  : Text(
                      trimmed.characters.first.toUpperCase(),
                      textScaler: TextScaler.noScaling,
                      style: AppTypography.body.copyWith(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: colors.onGold,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DmText(greeting, size: 20, weight: FontWeight.w700),
                if (role.isNotEmpty)
                  DmText(role, size: 12.5, color: colors.textSecondary),
              ],
            ),
          ),
          Builder(
            builder: (context) {
              if (!(Scaffold.maybeOf(context)?.hasEndDrawer ?? false)) {
                return const SizedBox.shrink();
              }
              return DmIconButton(
                icon: LucideIcons.menu,
                tooltip: l10n.menu,
                onPressed: Scaffold.of(context).openEndDrawer,
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Kartu hero: sisa kuota hari ini dan CTA utama.
class _QuotaHero extends ConsumerWidget {
  const _QuotaHero({required this.onPick});

  final VoidCallback onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final quota = ref.watch(quotaTodayProvider).asData?.value;
    final total = quota?.dailyLimit ?? kDailyFileLimit;
    final left = quota?.remaining;

    return DmHero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              DmText(
                l10n.homeQuotaToday,
                size: 13.5,
                color: colors.onHeroMuted,
              ),
              DmPill(
                l10n.homeOnDevice,
                tone: DmTone.gold,
                icon: LucideIcons.smartphone,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              style: AppTypography.body.copyWith(
                fontSize: 18,
                color: colors.onHeroMuted,
              ),
              children: [
                TextSpan(
                  text: left?.toString() ?? '-',
                  style: TextStyle(
                    fontSize: 52,
                    height: 1,
                    letterSpacing: -1.5,
                    fontWeight: FontWeight.w700,
                    color: colors.onHero,
                  ),
                ),
                TextSpan(text: '  ${l10n.homeQuotaOf(total)}'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          QuotaSegments(total: total, remaining: left ?? 0),
          const SizedBox(height: 10),
          DmText(
            l10n.homeResetNote(quotaResetClock(quota?.resetAtUtc)),
            size: 12.5,
            color: colors.onHeroMuted,
          ),
          const SizedBox(height: 14),
          AppButton(
            label: l10n.actionPickFile,
            icon: LucideIcons.fileUp,
            variant: AppButtonVariant.gold,
            onPressed: onPick,
          ),
        ],
      ),
    );
  }
}

class _FormatGrid extends StatelessWidget {
  const _FormatGrid();

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final format in const ['DOCX', 'PPTX', 'XLSX', 'CSV', 'PDF'])
        Expanded(
          child: Column(
            children: [
              ExcludeSemantics(child: DmFormatTile(format, size: 58)),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: DmText(format, size: 12.5, weight: FontWeight.w700),
              ),
            ],
          ),
        ),
    ],
  );
}

/// Quick-access riwayat terakhir (SPEC.md section 10.1 item 5). Read-only;
/// tidak dirender kalau belum ada riwayat.
class _RecentHistorySection extends ConsumerWidget {
  const _RecentHistorySection({required this.limit});

  final int limit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = limit > 3
        ? recentConversionsProvider
        : recentHistoryPreviewProvider;
    final entries =
        ref.watch(source).asData?.value ?? const <ConversionHistoryEntry>[];
    if (entries.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DmSectionHead(
          l10n.homeRecentConversions,
          link: l10n.homeSeeAll,
          onLink: () => AppShellState.goToTab(context, AppTab.history),
        ),
        for (final e in entries.take(limit))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: HistoryEntryLine(
              entry: e,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => HistoryDetailPage(entry: e),
                ),
              ),
              trailing: Icon(
                LucideIcons.chevronRight,
                size: 19,
                color: context.colors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}
