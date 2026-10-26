// Pintu masuk ke Editor dari Preview atau detail Riwayat.
//
// SPEC.md section 10.5: user memilih hasil dari Riwayat atau Preview,
// kemudian editor penuh dibuka dengan path file hasil tersebut.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/navigation/app_routes.dart' show AppTab;
import '../../../core/navigation/app_shell.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_premium_badge.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/line_art_editor_icon.dart';
import '../../subscription/application/premium_access_provider.dart';
import '../../subscription/presentation/subscription_page.dart';

class EditorPage extends ConsumerWidget {
  const EditorPage({super.key, this.tourAnchorKey});

  final GlobalKey? tourAnchorKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final hasPremiumAccess = ref.watch(premiumAccessProvider);

    return Column(
      key: tourAnchorKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(title: 'Editor', menuIcon: LucideIcons.pencilLine),
        Expanded(
          child: AppEmptyState(
            title: 'Editor Markdown',
            tip: hasPremiumAccess
                ? 'Buka hasil dari Riwayat, lalu pilih Edit Markdown.'
                : 'Edit hasil konversi dengan akses Premium.',
            ctaLabel: hasPremiumAccess ? 'Buka Riwayat' : 'Lihat paket Premium',
            onCtaPressed: hasPremiumAccess
                ? () => AppShellState.goToTab(context, AppTab.history)
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SubscriptionPage(),
                    ),
                  ),
            illustration: const AppLineArtEditorIcon(size: 120),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const AppPremiumBadge(),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  hasPremiumAccess
                      ? 'Gunakan Edit Markdown dari Preview atau Riwayat.'
                      : 'Akses Editor Premium menunggu integrasi Billing.',
                  style: AppTypography.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
