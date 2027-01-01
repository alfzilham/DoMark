// Tawaran paket berbayar, sekali, tepat setelah akun dibuat.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/account/account_widgets.dart';
import 'package:domark/views/account/billing_pages.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/dm_kit.dart';

bool shouldOfferPlans(Account? account, {bool flag = kBillingFlag}) =>
    flag &&
    account != null &&
    account.newAccount &&
    account.billingEnabled &&
    account.plan == Tier.free;

Future<void> showPlanOffer(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (sheet) {
    final l10n = AppLocalizations.of(sheet);
    return SafeArea(
      child: SingleChildScrollView(
        child: DmColumn(
          maxWidth: 560,
          gap: 12,
          children: [
            DmText(l10n.offerTitle, size: 22, weight: FontWeight.w700),
            DmText(l10n.offerBody, size: 14.5),
            for (final (tier, price) in const [
              (Tier.plus, '2.99'),
              (Tier.pro, '5.99'),
            ])
              DmRow(
                lead: const DmTile(LucideIcons.sparkles),
                title: '${planName(l10n, tier)}, ${l10n.planPrice(price)}',
                subtitle: planLimits(l10n, tier),
              ),
            AppButton(
              label: l10n.offerSee,
              size: AppButtonSize.large,
              onPressed: () {
                final navigator = Navigator.of(sheet);
                navigator.pop();
                openPage<void>(navigator.context, const PlansPage());
              },
            ),
            AppButton(
              label: l10n.offerLater,
              variant: AppButtonVariant.text,
              onPressed: () => Navigator.of(sheet).pop(),
            ),
          ],
        ),
      ),
    );
  },
);
