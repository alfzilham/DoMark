// Home/Convert (SPEC.md section 10.1).
//
// Alur: tombol "Convert File" -> picker native -> halaman konfirmasi
// (validasi + preview singkat) -> progress liquid fill -> halaman hasil.
//
// CATATAN TENTANG ACTION SHEET. SPEC.md section 10.1 menyebut action sheet
// dengan Camera, Photos, Files, Google Drive, OneDrive. Yang diimplementasi
// sekarang hanya satu jalur: picker `ACTION_OPEN_DOCUMENT` (Storage Access
// Framework). Alasannya:
//   - Camera dan Photos menghasilkan gambar, sedangkan format input yang
//     didukung hanya .docx/.pptx/.xlsx/.pdf. Mengambil foto butuh OCR,
//     yang sama sekali di luar scope. Dua opsi itu tidak punya tujuan.
//   - Google Drive dan OneDrive TIDAK butuh entri terpisah: kalau aplikasi
//     Drive/OneDrive terpasang, keduanya mendaftarkan DocumentsProvider, jadi
//     sudah muncul sebagai pilihan di dalam picker SAF. Menulis entri
//     "Google Drive" yang memanggil picker yang sama hanya menambah langkah.
//
// Action sheet dengan satu opsi tidak menambah pilihan apa pun, jadi CTA
// langsung membuka picker. Penyimpangan dari SPEC ini dicatat di
// IMPLEMENTATION_PLAN.md untuk ditinjau, bukan diam-diam diputuskan.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../../convert/application/convert_flow_controller.dart';
import '../../onboarding/domain/user_role.dart';
import 'confirm_convert_page.dart';

class ConvertPage extends ConsumerWidget {
  const ConvertPage({super.key, this.tourAnchorKey});

  /// Disorot oleh App Tour step 1 (SPEC.md section 9).
  final GlobalKey? tourAnchorKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final profile = ref.watch(currentProfileProvider).value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HomeHeader(
          name: profile?.displayName,
          role: _roleLabel(profile?.role, profile?.customRole),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              AppButton(
                key: tourAnchorKey,
                label: 'Convert File',
                icon: LucideIcons.fileText,
                size: AppButtonSize.large,
                onPressed: () => _startFlow(context, ref),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Pilih format .docx, .pptx, .xlsx, atau .pdf. Semua diproses '
                'di perangkat ini.',
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const SectionHeader('Yang bisa dikonversi'),
              const _FormatGrid(),
              const SizedBox(height: AppSpacing.lg),
              AppCard(
                child: Row(
                  children: [
                    Icon(LucideIcons.shield, color: colors.primary),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Dokumen tidak pernah meninggalkan HP kamu.',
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

    await flow.pick();

    // `pick()` mengembalikan void, jadi yang menentukan "ada file" adalah
    // state. Kalau stage kembali ke `picking`, berarti user membatalkan
    // atau impor gagal - keduanya sudah punya messaging-nya sendiri di Home.
    if (!context.mounted) return;
    if (ref.read(convertFlowProvider).stage == FlowStage.picking) return;

    await navigator.push(
      MaterialPageRoute<void>(builder: (_) => const ConfirmConvertPage()),
    );
  }

  /// Label role untuk sapaan di Home.
  ///
  /// Untuk role "Lainnya" teks yang diketik user, bukan label
  /// generik "Lainnya" - sama seperti yang dilakukan drawer. Kalau tidak,
  /// user yang mengisi role manual akan melihat "Lainnya" di Home dan
  /// berpikir inputnya hilang.
  String? _roleLabel(String? key, String? customRole) {
    if (key == null) return null;
    final role = UserRole.fromStorageKey(key);
    if (role == UserRole.lainnya) {
      final custom = customRole?.trim();
      return (custom == null || custom.isEmpty) ? role.label : custom;
    }
    return role.label;
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.name, required this.role});

  final String? name;
  final String? role;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final greeting = name == null || name!.trim().isEmpty
        ? 'Halo!'
        : 'Halo, ${name!.trim()}!';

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
          // DESIGN.md section 7: 48x48dp.
          Builder(
            builder: (context) => IconButton(
              onPressed: Scaffold.of(context).openDrawer,
              icon: Icon(LucideIcons.menu, color: colors.textPrimary),
              tooltip: 'Menu',
              constraints: const BoxConstraints(
                minWidth: AppSpacing.minTapTarget,
                minHeight: AppSpacing.minTapTarget,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormatGrid extends StatelessWidget {
  const _FormatGrid();

  static const List<(String, String, String)> _items = <(String, String, String)>[
    ('DOCX', 'Dokumen kata', 'Heading, bold, tabel, gambar'),
    ('PPTX', 'Presentasi', 'Per slide, plus gambar'),
    ('XLSX', 'Spreadsheet', 'Tabel per sheet'),
    ('PDF', 'Dokumen PDF', 'Outline atau heuristik font'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      children: [
        for (final (ext, title, desc) in _items)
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
                      color: colors.backgroundAlternate,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.border),
                    ),
                    child: Text(
                      ext,
                      style: AppTypography.rawMarkdown.copyWith(
                        fontSize: 11,
                        color: colors.primary,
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
                          title,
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
