// Layar error penuh (board err_* dan failed) dan pengenal jenis error.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/models/validators/conversion_validator.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/page_header.dart';

enum ConversionErrorKind { generic, locked, corrupt, scan, xls }

/// Jenis error dari pesan yang sudah dikurasi `pipeline.MESSAGES` (Python)
/// dan dari hasil validasi. Dikunci oleh
/// test/views/error_state_test.dart terhadap sumber Python.
ConversionErrorKind classifyConversionError({
  String? message,
  ValidationResult? validation,
  String? fileName,
}) {
  final text = (message ?? '').toLowerCase();
  // Pesan bisa datang dalam salah satu dari dua bahasa aplikasi.
  bool says(String Function(AppLocalizations) pick) =>
      AppLocalizations.supportedLocales.any(
        (locale) =>
            text.contains(pick(lookupAppLocalizations(locale)).toLowerCase()),
      );
  if (text.contains('format .xls') || says((l) => l.errLegacyXls)) {
    return ConversionErrorKind.xls;
  }
  if (text.contains('terkunci') ||
      text.contains('terenkripsi') ||
      says((l) => l.errPasswordProtected) ||
      says((l) => l.errEncryptedPdf)) {
    return ConversionErrorKind.locked;
  }
  if (text.contains('mungkin rusak') || says((l) => l.errCorruptDocument)) {
    return ConversionErrorKind.corrupt;
  }
  final isPdf = (fileName ?? '').toLowerCase().endsWith('.pdf');
  final empty =
      validation?.issues.any(
        (issue) => issue.kind == ValidationIssueKind.emptyOutput,
      ) ??
      false;
  if (isPdf &&
      (empty ||
          text.contains('dokumen ini kosong') ||
          says((l) => l.errEmptyDocument))) {
    return ConversionErrorKind.scan;
  }
  return ConversionErrorKind.generic;
}

/// Ikon, judul, dan isi untuk satu jenis error.
(IconData, String, String) describeConversionError(
  AppLocalizations l10n,
  ConversionErrorKind kind,
) => switch (kind) {
  ConversionErrorKind.generic => (
    LucideIcons.triangleAlert,
    l10n.conversionFailed,
    l10n.errFailedBody,
  ),
  ConversionErrorKind.locked => (
    LucideIcons.lockKeyhole,
    l10n.errLockedTitle,
    l10n.errLockedBody,
  ),
  ConversionErrorKind.corrupt => (
    LucideIcons.fileX,
    l10n.errCorruptTitle,
    l10n.errCorruptBody,
  ),
  ConversionErrorKind.scan => (
    LucideIcons.scanLine,
    l10n.errScanTitle,
    l10n.errScanBody,
  ),
  ConversionErrorKind.xls => (
    LucideIcons.fileWarning,
    l10n.errXlsTitle,
    l10n.errXlsBody,
  ),
};

class DmErrorView extends StatelessWidget {
  const DmErrorView({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.onClose,
    required this.actions,
    this.note,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onClose;
  final List<Widget> actions;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: AppLocalizations.of(context).errScreenTitle,
              onClose: onClose,
            ),
            Expanded(
              child: DmCenter(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        color: colors.errorSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 66, color: colors.error),
                    ),
                  ),
                  DmText(
                    title,
                    size: 24,
                    weight: FontWeight.w700,
                    align: TextAlign.center,
                  ),
                  DmText(
                    body,
                    color: colors.textSecondary,
                    align: TextAlign.center,
                  ),
                  if (note != null)
                    DmText(
                      note!,
                      size: 13,
                      color: colors.textSecondary,
                      align: TextAlign.center,
                    ),
                ],
              ),
            ),
            DmBottomActions(children: actions),
          ],
        ),
      ),
    );
  }
}
