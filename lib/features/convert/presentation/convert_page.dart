// Placeholder tab Home/Convert.
//
// ISI LENGKAP Home ada di Fase 4 (SPEC.md section 10.1: tombol Convert File
// -> action sheet Camera/Photos/Files/Drive, halaman konfirmasi, progress
// liquid fill). Fase 3 hanya diminta membangun navigasinya, jadi halaman ini
// sengaja dibuat dengan CTA Convert yang INERT - tombolnya tampil supaya App
// Tour (SPEC.md section 9 step 3) punya target sorotan yang nyata, tapi
// tidak menjalankan konversi apa pun.
//
// Memasang CTA di sini sebagai implementasi sementara. Kalau Fase 4
// mengganti halaman ini, tour anchor ikut hilang dan AppTourPage sudah
// punya fallback panel full-screen, jadi tidak crash.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../../onboarding/domain/user_role.dart';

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
                // Fase 4 mengisi action sheet Camera / Photos / Files /
                // Drive. Tombol sengaja nonaktif sekarang: menampilkan CTA
                // aktif yang tidak melakukan apa pun lebih buruk daripada
                // terlihat grey.
                onPressed: null,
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
