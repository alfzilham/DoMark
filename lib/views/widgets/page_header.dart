// Bar atas halaman (board: tinggi minimum 68).
//
// Halaman tab: judul 27/700. Halaman yang di-push: tombol bulat kembali atau
// tutup di kiri, judul 21/700. Aksi ada di kanan.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/widgets/dm_kit.dart';

class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    this.onBack,
    this.onClose,
    this.actions = const [],
  });

  final String title;

  /// Tombol kembali di kiri.
  final VoidCallback? onBack;

  /// Tombol tutup (X) di kiri, dipakai kalau [onBack] null.
  final VoidCallback? onClose;

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final pushed = onBack != null || onClose != null;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 68),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        child: Row(
          children: [
            if (pushed) ...[
              DmIconButton(
                icon: onBack != null ? LucideIcons.arrowLeft : LucideIcons.x,
                tooltip: onBack != null ? l10n.back : l10n.close,
                onPressed: onBack ?? onClose,
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  // Judul sudah besar; dibatasi supaya tidak pecah di
                  // tengah kata di samping tombol aksi.
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: actions.isEmpty ? 1.6 : 1.2),
                  style: (pushed ? AppTypography.h2 : AppTypography.h1)
                      .copyWith(color: colors.textPrimary),
                ),
              ),
            ),
            for (final action in actions) ...[const SizedBox(width: 8), action],
          ],
        ),
      ),
    );
  }
}
