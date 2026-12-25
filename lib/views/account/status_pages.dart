// Layar keadaan: kuota habis, sesi berakhir, tanpa internet.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/account/auth_pages.dart';
import 'package:domark/views/account/billing_pages.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/page_header.dart';

class StatusScaffold extends StatelessWidget {
  const StatusScaffold({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.actions,
    this.good = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final List<Widget> actions;
  final bool good;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: title,
              onClose: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: DmCenter(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        color: good ? colors.gold : colors.errorSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        size: 58,
                        color: good ? colors.onGold : colors.error,
                      ),
                    ),
                  ),
                  DmText(body, size: 15, align: TextAlign.center),
                  ...actions,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NoInternetPage extends StatelessWidget {
  const NoInternetPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StatusScaffold(
      icon: LucideIcons.wifiOff,
      title: l10n.stOfflineTitle,
      body: l10n.stOfflineBody,
      actions: [
        AppButton(
          label: l10n.stRetry,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}

class SessionExpiredPage extends StatelessWidget {
  const SessionExpiredPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StatusScaffold(
      icon: LucideIcons.lock,
      title: l10n.stExpiredTitle,
      body: l10n.stExpiredBody,
      actions: [
        AppButton(
          label: l10n.accSignIn,
          onPressed: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(builder: (_) => const LoginPage()),
          ),
        ),
      ],
    );
  }
}

/// Batas tamu atau harian tercapai.
class QuotaExhaustedPage extends ConsumerWidget {
  const QuotaExhaustedPage({
    super.key,
    required this.body,
    this.extraActions = const [],
  });

  final String body;
  final List<Widget> extraActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final account = ref.watch(accountProvider).value;
    final signedIn = account?.signedIn ?? false;
    final plans =
        kBillingFlag &&
        (account?.account?.billingEnabled ?? false) &&
        account?.tier() != Tier.pro;
    return StatusScaffold(
      icon: LucideIcons.timer,
      title: signedIn ? l10n.stQuotaTitle : l10n.stTrialTitle,
      body: body,
      actions: [
        if (!signedIn)
          AppButton(
            label: l10n.accSignIn,
            size: AppButtonSize.large,
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const LoginPage())),
          ),
        if (plans)
          AppButton(
            label: l10n.stSeePlans,
            size: AppButtonSize.large,
            variant: AppButtonVariant.gold,
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const PlansPage())),
          ),
        ...extraActions,
      ],
    );
  }
}
