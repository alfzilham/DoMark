// Paket, ringkasan pembayaran, hasil dari PayPal, kelola langganan, riwayat.

import 'package:domark/views/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/controllers/app/link_controller.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/account/account_widgets.dart';
import 'package:domark/views/account/status_pages.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/dm_kit.dart';

const Map<Tier, String> _price = {Tier.plus: '2.99', Tier.pro: '5.99'};

String planName(AppLocalizations l10n, Tier tier) => switch (tier) {
  Tier.guest => l10n.planGuest,
  Tier.free => l10n.planFree,
  Tier.plus => l10n.planPlus,
  Tier.pro => l10n.planPro,
};

String planLimits(AppLocalizations l10n, Tier tier) {
  final limits = PlanLimits.of(tier);
  return limits.unlimited
      ? l10n.planLimitsUnlimited('${limits.maxFileMb}')
      : l10n.planLimits('${limits.dailyFiles}', '${limits.maxFileMb}');
}

String _date(DateTime? d) => d == null ? '-' : ActivityDay.keyOf(d.toLocal());

class PlansPage extends ConsumerWidget {
  const PlansPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(accountProvider).value;
    final current = state?.tier() ?? Tier.guest;
    return AccountScaffold(
      title: l10n.planTitle,
      children: [
        for (final tier in const [Tier.free, Tier.plus, Tier.pro])
          DmCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DmText(planName(l10n, tier), size: 21, weight: FontWeight.w700),
                if (_price[tier] != null)
                  DmText(l10n.planPrice(_price[tier]!), size: 15),
                const SizedBox(height: 4),
                DmText(planLimits(l10n, tier), size: 13.5),
                const SizedBox(height: 10),
                if (tier == current)
                  DmPill(l10n.planCurrent, icon: LucideIcons.check)
                else if (tier != Tier.free &&
                    (state?.signedIn ?? false) &&
                    current == Tier.free)
                  AppButton(
                    label: l10n.planChoose(planName(l10n, tier)),
                    onPressed: () =>
                        openPage<void>(context, CheckoutPage(tier: tier)),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class CheckoutPage extends ConsumerWidget {
  const CheckoutPage({super.key, required this.tier});

  final Tier tier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return AccountScaffold(
      title: l10n.checkoutTitle,
      children: [
        DmCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DmText(planName(l10n, tier), size: 21, weight: FontWeight.w700),
              DmText(l10n.planPrice(_price[tier]!), size: 17),
              const SizedBox(height: 4),
              DmText(planLimits(l10n, tier), size: 13.5),
            ],
          ),
        ),
        DmText(l10n.checkoutNote, size: 13.5),
        if (ref.watch(accountProvider).value?.account?.testPayments ?? true)
          DmNote(icon: LucideIcons.flaskConical, text: l10n.checkoutSandbox),
        ActionButton(
          label: l10n.checkoutPay,
          icon: LucideIcons.externalLink,
          action: () async {
            final lang = Localizations.localeOf(context).languageCode;
            final url = await ref
                .read(accountProvider.notifier)
                .subscribe(tier, lang);
            if (!await ref.read(linkOpenerProvider)(url)) {
              throw const ApiException(0, 'offline');
            }
            if (context.mounted) {
              await openPage<void>(context, const PaymentPage());
            }
          },
        ),
      ],
    );
  }
}

/// Menunggu konfirmasi server setelah kembali dari PayPal.
class PaymentPage extends ConsumerStatefulWidget {
  const PaymentPage({super.key});

  @override
  ConsumerState<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends ConsumerState<PaymentPage> {
  late Future<Tier> _result = _check();

  Future<Tier> _check() => ref.read(accountProvider.notifier).confirmPayment();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FutureBuilder<Tier>(
      future: _result,
      builder: (context, snapshot) {
        void retry() => setState(() {
          _result = _check();
        });
        void done() => Navigator.of(context).popUntil((route) => route.isFirst);
        if (snapshot.connectionState != ConnectionState.done) {
          return StatusScaffold(
            good: true,
            icon: LucideIcons.loader,
            title: l10n.checkoutTitle,
            body: l10n.payProcessing,
            actions: const [DmSkeletonList(rows: 1)],
          );
        }
        if (snapshot.hasError) {
          return StatusScaffold(
            icon: LucideIcons.circleX,
            title: l10n.payFailed,
            body: l10n.payFailedBody,
            actions: [AppButton(label: l10n.stRetry, onPressed: retry)],
          );
        }
        final paid = snapshot.data == Tier.plus || snapshot.data == Tier.pro;
        return StatusScaffold(
          good: paid,
          icon: paid ? LucideIcons.check : LucideIcons.hourglass,
          title: paid ? l10n.paySuccess : l10n.payPending,
          body: paid ? l10n.paySuccessBody : l10n.payPendingBody,
          actions: [
            if (!paid) AppButton(label: l10n.payCheckAgain, onPressed: retry),
            AppButton(
              label: l10n.accContinue,
              variant: paid
                  ? AppButtonVariant.primary
                  : AppButtonVariant.secondary,
              onPressed: done,
            ),
          ],
        );
      },
    );
  }
}

class PaymentCanceledPage extends StatelessWidget {
  const PaymentCanceledPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StatusScaffold(
      icon: LucideIcons.circleSlash,
      title: l10n.payCanceled,
      body: l10n.payCanceledBody,
      actions: [
        AppButton(
          label: l10n.accContinue,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}

class ManageSubscriptionPage extends ConsumerWidget {
  const ManageSubscriptionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final account = ref.watch(accountProvider).value?.account;
    final tier = ref.watch(accountProvider).value?.tier() ?? Tier.free;
    final active = account?.status == 'ACTIVE';
    return AccountScaffold(
      title: l10n.subManage,
      children: [
        DmCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DmText(planName(l10n, tier), size: 21, weight: FontWeight.w700),
              DmText(planLimits(l10n, tier), size: 13.5),
              if (account?.periodEnd != null)
                DmText(
                  active
                      ? l10n.subRenews(_date(account!.periodEnd))
                      : l10n.subEnds(_date(account!.periodEnd)),
                  size: 13.5,
                ),
            ],
          ),
        ),
        AppButton(
          label: l10n.subHistory,
          variant: AppButtonVariant.secondary,
          onPressed: () => openPage<void>(context, const PaymentHistoryPage()),
        ),
        if (active)
          ActionButton(
            label: l10n.subCancel,
            variant: AppButtonVariant.danger,
            action: () async {
              final yes = await showDialog<bool>(
                context: context,
                builder: (dialog) => AlertDialog(
                  title: Text(l10n.subCancelAsk),
                  content: Text(l10n.subCancelBody),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(dialog).pop(false),
                      child: Text(l10n.subKeep),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(dialog).pop(true),
                      child: Text(l10n.subCancel),
                    ),
                  ],
                ),
              );
              if (yes == true) {
                await ref.read(accountProvider.notifier).cancelSubscription();
              }
            },
          ),
      ],
    );
  }
}

class PaymentHistoryPage extends ConsumerStatefulWidget {
  const PaymentHistoryPage({super.key});

  @override
  ConsumerState<PaymentHistoryPage> createState() => _PaymentHistoryPageState();
}

class _PaymentHistoryPageState extends ConsumerState<PaymentHistoryPage> {
  late final Future<List<Map<String, dynamic>>> _payments = ref
      .read(accountProvider.notifier)
      .payments();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AccountScaffold(
      title: l10n.subHistory,
      children: [
        FutureBuilder(
          future: _payments,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return DmNote(
                icon: LucideIcons.wifiOff,
                text: l10n.stOfflineBody,
                tone: DmTone.error,
              );
            }
            final items = snapshot.data;
            if (items == null) {
              return const DmSkeletonList();
            }
            if (items.isEmpty) return DmText(l10n.subNoPayments, size: 14.5);
            return Column(
              children: [
                for (final p in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: DmRow(
                      lead: const DmTile(LucideIcons.receipt),
                      title: '${p['currency']} ${p['amount']}',
                      subtitle: '${p['paidAt'] ?? ''}'.split('T').first,
                      trailing: DmPill(
                        switch (p['status']) {
                          'COMPLETED' => l10n.subPaid,
                          'REFUNDED' => l10n.subRefundedRow,
                          _ => l10n.subFailedRow,
                        },
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
