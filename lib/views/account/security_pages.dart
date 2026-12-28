// Ganti email, ganti kata sandi, perangkat, dan hapus akun.

import 'package:domark/views/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/account/account_widgets.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/app_text_field.dart';
import 'package:domark/views/widgets/dm_kit.dart';

class ChangeEmailPage extends ConsumerStatefulWidget {
  const ChangeEmailPage({super.key});

  @override
  ConsumerState<ChangeEmailPage> createState() => _ChangeEmailPageState();
}

class _ChangeEmailPageState extends ConsumerState<ChangeEmailPage> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final account = ref.read(accountProvider.notifier);
    return AccountScaffold(
      title: l10n.accChangeEmail,
      children: [
        AppTextField(
          label: l10n.accNewEmail,
          controller: _email,
          keyboardType: TextInputType.emailAddress,
        ),
        if (_sent) ...[
          DmText(l10n.accVerifyBody(_email.text.trim()), size: 14.5),
          AppTextField(
            label: l10n.accCode,
            controller: _code,
            keyboardType: TextInputType.number,
            maxLength: 6,
          ),
        ],
        ActionButton(
          key: ValueKey(_sent),
          label: _sent ? l10n.accVerify : l10n.accSendCode,
          validate: () => _email.text.contains('@') ? null : l10n.errAccEmail,
          action: () async {
            if (!_sent) {
              await account.requestEmailChange(_email.text.trim());
              if (mounted) setState(() => _sent = true);
              return;
            }
            await account.changeEmail(_email.text.trim(), _code.text.trim());
            if (context.mounted) {
              showNotice(context, l10n.accEmailChanged);
              Navigator.of(context).pop();
            }
          },
        ),
      ],
    );
  }
}

class ChangePasswordPage extends ConsumerStatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final _current = TextEditingController();
  final _next = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AccountScaffold(
      title: l10n.accChangePassword,
      children: [
        AppTextField(
          label: l10n.accCurrentPassword,
          controller: _current,
          obscureText: true,
        ),
        AppTextField(
          label: l10n.accNewPassword,
          hint: l10n.accPasswordHint,
          controller: _next,
          obscureText: true,
        ),
        ActionButton(
          label: l10n.accSavePassword,
          validate: () => _next.text.length >= 8 ? null : l10n.errAccPassword,
          action: () async {
            await ref
                .read(accountProvider.notifier)
                .changePassword(_current.text, _next.text);
            if (context.mounted) {
              showNotice(context, l10n.accSaved);
              Navigator.of(context).pop();
            }
          },
        ),
      ],
    );
  }
}

class DevicesPage extends ConsumerStatefulWidget {
  const DevicesPage({super.key});

  @override
  ConsumerState<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends ConsumerState<DevicesPage> {
  late Future<List<Map<String, dynamic>>> _sessions = _load();

  Future<List<Map<String, dynamic>>> _load() =>
      ref.read(accountProvider.notifier).sessions();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AccountScaffold(
      title: l10n.accDevices,
      children: [
        FutureBuilder(
          future: _sessions,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              final error = snapshot.error;
              return DmNote(
                icon: LucideIcons.wifiOff,
                text: error is ApiException
                    ? accountError(l10n, error)
                    : l10n.errAccGeneric,
                tone: DmTone.error,
              );
            }
            final items = snapshot.data;
            if (items == null) {
              return const DmSkeletonList();
            }
            return Column(
              children: [
                for (final s in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: DmRow(
                      lead: const DmTile(LucideIcons.smartphone),
                      title: '${s['userAgent'] ?? ''}'.isEmpty
                          ? l10n.accOtherDevice
                          : '${s['userAgent']}',
                      subtitle: '${s['updatedAt'] ?? ''}'.split('T').first,
                      trailing: DmIconButton(
                        icon: LucideIcons.logOut,
                        tooltip: l10n.accRevoke,
                        onPressed: () async {
                          try {
                            await ref
                                .read(accountProvider.notifier)
                                .revokeSession('${s['token']}');
                          } on ApiException catch (e) {
                            if (context.mounted) {
                              showNotice(context, accountError(l10n, e));
                            }
                          }
                          if (mounted) {
                            setState(() {
                              _sessions = _load();
                            });
                          }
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

class DeleteAccountPage extends ConsumerStatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  ConsumerState<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends ConsumerState<DeleteAccountPage> {
  final _password = TextEditingController();

  /// Akun dari Google tidak punya kata sandi. Bila daftar akun gagal dibaca
  /// (offline), tetap tampilkan kolom kata sandi.
  late final Future<bool> _hasPassword =
      ref.read(googleIdentityProvider) == null
      ? Future.value(true)
      : ref
            .read(accountProvider.notifier)
            .hasPassword()
            .catchError((Object _) => true);

  void _deleted(BuildContext context) {
    showNotice(context, AppLocalizations.of(context).accDeleted);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AccountScaffold(
      title: l10n.accDelete,
      children: [
        DmNote(
          icon: LucideIcons.triangleAlert,
          text: l10n.accDeleteBody,
          tone: DmTone.error,
        ),
        FutureBuilder<bool>(
          future: _hasPassword,
          builder: (context, snapshot) => switch (snapshot.data) {
            null => const DmSkeletonList(rows: 1),
            true => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: l10n.accPassword,
                  controller: _password,
                  obscureText: true,
                ),
                const SizedBox(height: 14),
                ActionButton(
                  label: l10n.accDeleteConfirm,
                  variant: AppButtonVariant.danger,
                  validate: () =>
                      _password.text.isEmpty ? l10n.errAccRequired : null,
                  action: () async {
                    await ref
                        .read(accountProvider.notifier)
                        .deleteAccount(_password.text);
                    if (context.mounted) _deleted(context);
                  },
                ),
              ],
            ),
            false => ActionButton(
              label: l10n.accDeleteGoogle,
              variant: AppButtonVariant.danger,
              action: () async {
                final done = await ref
                    .read(accountProvider.notifier)
                    .deleteGoogleAccount();
                if (done && context.mounted) _deleted(context);
              },
            ),
          },
        ),
      ],
    );
  }
}
