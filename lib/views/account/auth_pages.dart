// Masuk, daftar, verifikasi email, dan lupa kata sandi.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/account/account_widgets.dart';
import 'package:domark/views/account/plan_offer.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/widgets/app_line_art.dart';
import 'package:domark/views/settings/legal_page.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/app_text_field.dart';
import 'package:domark/views/widgets/google_button.dart';
import 'package:domark/views/widgets/dm_kit.dart';

/// Kembali ke layar pertama sebelum alur masuk dibuka.
/// [created] false untuk masuk biasa: tawaran paket hanya setelah akun dibuat.
void _finish(BuildContext context, WidgetRef ref, {bool created = true}) {
  final navigator = Navigator.of(context);
  final account = ref.read(accountProvider).value?.account;
  final offer =
      created && shouldOfferPlans(account, flag: ref.read(billingFlagProvider));
  navigator.popUntil((route) => route.isFirst);
  if (offer) showPlanOffer(navigator.context);
}

/// Isian masuk dan daftar dalam satu kartu.
class _FormCard extends StatelessWidget {
  const _FormCard(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DmCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const SizedBox(height: 14),
          child,
        ],
      ],
    ),
  );
}

/// Kepala layar masuk dan daftar: logo, judul, dan satu kalimat.
class _AuthHero extends StatelessWidget {
  const _AuthHero({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DmHero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kartu hijau selalu memakai mark gelap.
          Image.asset(
            kDoMarkDarkLogoAssetPath,
            width: 48,
            height: 48,
            excludeFromSemantics: true,
          ),
          const SizedBox(height: 14),
          DmText(
            title,
            size: 26,
            weight: FontWeight.w700,
            color: colors.onHero,
          ),
          const SizedBox(height: 6),
          DmText(body, size: 14, color: colors.onHeroMuted),
        ],
      ),
    );
  }
}

mixin _Fields<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  final code = TextEditingController();

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    code.dispose();
    super.dispose();
  }

  AccountController get account => ref.read(accountProvider.notifier);

  Widget emailField(AppLocalizations l10n) => AppTextField(
    label: l10n.accEmail,
    controller: email,
    keyboardType: TextInputType.emailAddress,
    autofillHints: const [AutofillHints.email],
    textInputAction: TextInputAction.next,
  );

  Widget passwordField(String label, {String? hint}) => AppTextField(
    label: label,
    hint: hint,
    controller: password,
    obscureText: true,
    autofillHints: const [AutofillHints.password],
  );

  Widget codeField(AppLocalizations l10n) => AppTextField(
    label: l10n.accCode,
    controller: code,
    keyboardType: TextInputType.number,
    autofillHints: const [AutofillHints.oneTimeCode],
    maxLength: 6,
  );
}

/// Tombol Google, hanya bila build ini membawa client id.
class _GoogleSection extends ConsumerWidget {
  const _GoogleSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(googleIdentityProvider) == null) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ActionButton(
          label: l10n.accGoogle,
          builder: (run, busy) =>
              GoogleButton(label: l10n.accGoogle, busy: busy, onPressed: run),
          action: () async {
            final signedIn = await ref
                .read(accountProvider.notifier)
                .signInWithGoogle();
            if (signedIn && context.mounted) _finish(context, ref);
          },
        ),
        const SizedBox(height: 8),
        DmText(l10n.accGoogleConsent, size: 12.5, align: TextAlign.center),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: DmText(l10n.accOr, size: 13),
            ),
            const Expanded(child: Divider()),
          ],
        ),
      ],
    );
  }
}

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> with _Fields {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AccountScaffold(
      title: l10n.accSignIn,
      children: [
        _AuthHero(title: l10n.authWelcome, body: l10n.authWelcomeBody),
        const _GoogleSection(),
        _FormCard([
          emailField(l10n),
          passwordField(l10n.accPassword),
          ActionButton(
            label: l10n.accSignIn,
            validate: () => email.text.trim().isEmpty || password.text.isEmpty
                ? l10n.errAccRequired
                : null,
            action: () async {
              try {
                await account.signIn(email.text.trim(), password.text);
                if (context.mounted) _finish(context, ref, created: false);
              } on ApiException catch (e) {
                if (e.code != 'EMAIL_NOT_VERIFIED') rethrow;
                await account.resendVerification(email.text.trim());
                if (context.mounted) {
                  await openPage<void>(
                    context,
                    VerifyEmailPage(email: email.text.trim()),
                  );
                }
              }
            },
          ),
        ]),
        AppButton(
          label: l10n.accForgot,
          variant: AppButtonVariant.text,
          onPressed: () => openPage<void>(context, const ForgotPasswordPage()),
        ),
        AppButton(
          label: l10n.accNoAccount,
          variant: AppButtonVariant.text,
          onPressed: () => openPage<void>(context, const SignupPage()),
        ),
      ],
    );
  }
}

class SignupPage extends ConsumerStatefulWidget {
  const SignupPage({super.key});

  @override
  ConsumerState<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends ConsumerState<SignupPage> with _Fields {
  bool _agreed = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AccountScaffold(
      title: l10n.accSignUp,
      children: [
        _AuthHero(title: l10n.authCreate, body: l10n.authCreateBody),
        const _GoogleSection(),
        _FormCard([
          AppTextField(
            label: l10n.accName,
            controller: name,
            autofillHints: const [AutofillHints.name],
            maxLength: 60,
          ),
          emailField(l10n),
          passwordField(l10n.accPassword, hint: l10n.accPasswordHint),
          CheckboxListTile(
            value: _agreed,
            onChanged: (v) => setState(() => _agreed = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: DmText(l10n.accConsent, size: 13.5),
          ),
          AppButton(
            label: l10n.accReadTerms,
            variant: AppButtonVariant.text,
            onPressed: () => openPage<void>(context, const LegalPage.terms()),
          ),
          AppButton(
            label: l10n.accReadPrivacy,
            variant: AppButtonVariant.text,
            onPressed: () => openPage<void>(context, const LegalPage.privacy()),
          ),
          ActionButton(
            label: l10n.accSignUp,
            validate: () {
              if (name.text.trim().isEmpty || email.text.trim().isEmpty) {
                return l10n.errAccRequired;
              }
              if (password.text.length < 8) return l10n.errAccPassword;
              return _agreed ? null : l10n.errAccConsent;
            },
            action: () async {
              await account.signUp(
                name.text.trim(),
                email.text.trim(),
                password.text,
              );
              if (context.mounted) {
                await openPage<void>(
                  context,
                  VerifyEmailPage(email: email.text.trim()),
                );
              }
            },
          ),
        ]),
      ],
    );
  }
}

class VerifyEmailPage extends ConsumerStatefulWidget {
  const VerifyEmailPage({super.key, required this.email});

  final String email;

  @override
  ConsumerState<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends ConsumerState<VerifyEmailPage>
    with _Fields {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AccountScaffold(
      title: l10n.accVerifyTitle,
      children: [
        DmText(l10n.accVerifyBody(widget.email), size: 14.5),
        codeField(l10n),
        ActionButton(
          label: l10n.accVerify,
          validate: () => code.text.trim().length == 6 ? null : l10n.errAccCode,
          action: () async {
            await account.verifyEmail(widget.email, code.text.trim());
            if (context.mounted) _finish(context, ref);
          },
        ),
        ActionButton(
          label: l10n.accResend,
          variant: AppButtonVariant.text,
          action: () async {
            await account.resendVerification(widget.email);
            if (context.mounted) showNotice(context, l10n.accCodeSent);
          },
        ),
      ],
    );
  }
}

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage>
    with _Fields {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AccountScaffold(
      title: l10n.accForgotTitle,
      children: [
        DmText(l10n.accForgotBody, size: 14.5),
        emailField(l10n),
        ActionButton(
          label: l10n.accSendCode,
          validate: () => email.text.contains('@') ? null : l10n.errAccEmail,
          action: () async {
            await account.requestPasswordReset(email.text.trim());
            if (context.mounted) {
              await openPage<void>(
                context,
                ResetCodePage(email: email.text.trim()),
              );
            }
          },
        ),
      ],
    );
  }
}

class ResetCodePage extends ConsumerStatefulWidget {
  const ResetCodePage({super.key, required this.email});

  final String email;

  @override
  ConsumerState<ResetCodePage> createState() => _ResetCodePageState();
}

class _ResetCodePageState extends ConsumerState<ResetCodePage> with _Fields {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AccountScaffold(
      title: l10n.accVerifyTitle,
      children: [
        DmText(l10n.accVerifyBody(widget.email), size: 14.5),
        codeField(l10n),
        ActionButton(
          label: l10n.accContinue,
          validate: () => code.text.trim().length == 6 ? null : l10n.errAccCode,
          action: () async {
            await account.checkResetCode(widget.email, code.text.trim());
            if (context.mounted) {
              await openPage<void>(
                context,
                NewPasswordPage(email: widget.email, code: code.text.trim()),
              );
            }
          },
        ),
      ],
    );
  }
}

class NewPasswordPage extends ConsumerStatefulWidget {
  const NewPasswordPage({super.key, required this.email, required this.code});

  final String email;
  final String code;

  @override
  ConsumerState<NewPasswordPage> createState() => _NewPasswordPageState();
}

class _NewPasswordPageState extends ConsumerState<NewPasswordPage>
    with _Fields {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AccountScaffold(
      title: l10n.accForgotTitle,
      children: [
        passwordField(l10n.accNewPassword, hint: l10n.accPasswordHint),
        ActionButton(
          label: l10n.accSavePassword,
          validate: () =>
              password.text.length >= 8 ? null : l10n.errAccPassword,
          action: () async {
            await account.resetPassword(
              widget.email,
              widget.code,
              password.text,
            );
            if (!context.mounted) return;
            showNotice(context, l10n.accPasswordSaved);
            _finish(context, ref);
            await openPage<void>(context, const LoginPage());
          },
        ),
      ],
    );
  }
}
