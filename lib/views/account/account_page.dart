// Profil akun: peta aktivitas, total, runtun, format, paket, dan pengaturan.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/controllers/convert/quota_today_provider.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/account/account_widgets.dart';
import 'package:domark/views/account/activity_heatmap.dart';
import 'package:domark/views/account/auth_pages.dart';
import 'package:domark/views/account/billing_pages.dart';
import 'package:domark/views/account/security_pages.dart';
import 'package:domark/views/settings/edit_profile_page.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/profile_avatar.dart';

class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(accountProvider).value ?? const AccountState();
    final account = state.account;
    final tier = state.tier();
    final days = ref.watch(activityProvider).value ?? const <ActivityDay>[];
    final quota = ref.watch(quotaTodayProvider).value;
    final billing = kBillingFlag && (account?.billingEnabled ?? false);

    var chars = 0;
    var files = 0;
    final formats = <String, int>{};
    for (final d in days) {
      chars += d.chars;
      files += d.files;
      d.formats.forEach((k, v) => formats[k] = (formats[k] ?? 0) + v);
    }

    Widget row(IconData icon, String title, Widget page) => DmRow(
      lead: DmTile(icon),
      title: title,
      trailing: const Icon(LucideIcons.chevronRight, size: 19),
      onTap: () => openPage<void>(context, page),
    );

    return AccountScaffold(
      title: l10n.accTitle,
      children: [
        DmCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ProfileAvatar(name: account?.name ?? '', size: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DmText(
                          account == null ? l10n.accGuest : account.name,
                          size: 21,
                          weight: FontWeight.w700,
                        ),
                        DmText(account?.email ?? l10n.accGuestBody, size: 13.5),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DmPill('${l10n.planCurrent}: ${planName(l10n, tier)}'),
              if (quota != null) ...[
                const SizedBox(height: 6),
                DmText(
                  PlanLimits.of(tier).unlimited
                      ? l10n.planUnlimited
                      : l10n.planRemaining(
                          '${quota.remaining}',
                          '${quota.dailyLimit}',
                        ),
                  size: 13.5,
                ),
              ],
              if (account == null) ...[
                const SizedBox(height: 12),
                AppButton(
                  label: l10n.accSignIn,
                  onPressed: () => openPage<void>(context, const LoginPage()),
                ),
              ],
            ],
          ),
        ),
        DmSectionHead(l10n.actTitle),
        DmStats([
          ('$chars', l10n.actChars),
          ('$files', l10n.actFiles),
          ('${streakOf(days, DateTime.now())}', l10n.actStreak),
        ]),
        DmCard(child: ActivityHeatmap(days: days)),
        if (formats.isEmpty)
          DmText(l10n.actEmpty, size: 13.5)
        else ...[
          DmSectionHead(l10n.actFormats),
          DmStats([
            for (final e
                in (formats.entries.toList()
                      ..sort((a, b) => b.value.compareTo(a.value)))
                    .take(3))
              ('${e.value}', e.key.toUpperCase()),
          ]),
        ],
        if (billing) ...[
          row(LucideIcons.creditCard, l10n.planTitle, const PlansPage()),
          if (tier != Tier.free)
            row(
              LucideIcons.repeat,
              l10n.subManage,
              const ManageSubscriptionPage(),
            ),
        ],
        if (account != null) ...[
          row(
            LucideIcons.userRound,
            l10n.accEditProfile,
            const EditProfilePage(),
          ),
          row(LucideIcons.mail, l10n.accChangeEmail, const ChangeEmailPage()),
          // Gagal memeriksa (offline) tetap menampilkan menunya.
          if (ref.watch(hasPasswordProvider)
              case AsyncData(value: true) || AsyncError())
            row(
              LucideIcons.keyRound,
              l10n.accChangePassword,
              const ChangePasswordPage(),
            ),
          row(LucideIcons.smartphone, l10n.accDevices, const DevicesPage()),
          AppButton(
            label: l10n.accSignOut,
            variant: AppButtonVariant.secondary,
            onPressed: () => ref.read(accountProvider.notifier).signOut(),
          ),
          AppButton(
            label: l10n.accDelete,
            variant: AppButtonVariant.text,
            onPressed: () => openPage<void>(context, const DeleteAccountPage()),
          ),
        ],
      ],
    );
  }
}
