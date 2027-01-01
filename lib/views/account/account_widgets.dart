// Bagian bersama layar akun dan langganan.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/account/status_pages.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/page_header.dart';

/// Pesan untuk kode galat backend; null kalau layar status yang menangani.
String accountError(AppLocalizations l10n, ApiException e) => switch (e.code) {
  'INVALID_EMAIL_OR_PASSWORD' || 'INVALID_PASSWORD' => l10n.errAccCredentials,
  'INVALID_OTP' || 'OTP_EXPIRED' => l10n.errAccCode,
  'INVALID_EMAIL' => l10n.errAccEmail,
  'PASSWORD_TOO_SHORT' => l10n.errAccPassword,
  'offline' => l10n.stOfflineBody,
  'google_unavailable' => l10n.errAccGoogle,
  'google_other_account' => l10n.errAccGoogleOther,
  'OAUTH_LINK_ERROR' => l10n.errAccGoogleLink,
  _ when e.status == 429 || e.code == 'TOO_MANY_ATTEMPTS' => l10n.errAccTooMany,
  _ => l10n.errAccGeneric,
};

Future<T?> openPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: (_) => page));

void showNotice(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

/// Halaman dengan judul, tombol kembali, dan isi yang bisa digulir.
class AccountScaffold extends StatelessWidget {
  const AccountScaffold({
    super.key,
    required this.title,
    required this.children,
    this.bottom,
  });

  final String title;
  final List<Widget> children;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          AppPageHeader(
            title: title,
            onBack: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: DmColumn(maxWidth: 560, children: children),
            ),
          ),
          if (bottom != null)
            Padding(padding: const EdgeInsets.all(18), child: bottom),
        ],
      ),
    ),
  );
}

/// Menjalankan satu aksi jaringan: tombol sibuk, pesan galat, layar offline
/// atau sesi berakhir bila perlu.
class ActionButton extends ConsumerStatefulWidget {
  const ActionButton({
    super.key,
    required this.label,
    required this.action,
    this.validate,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.builder,
  });

  final String label;
  final Future<void> Function() action;

  /// Pesan bila isian belum lengkap; null berarti boleh jalan.
  final String? Function()? validate;
  final AppButtonVariant variant;
  final IconData? icon;

  /// Tombol lain dengan perilaku sibuk dan galat yang sama.
  final Widget Function(VoidCallback run, bool busy)? builder;

  @override
  ConsumerState<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends ConsumerState<ActionButton> {
  bool _busy = false;
  String? _error;

  Future<void> _run() async {
    final invalid = widget.validate?.call();
    if (invalid != null) return setState(() => _error = invalid);
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.action();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.offline) {
        await openPage<void>(context, const NoInternetPage());
      } else if (e.signedOut) {
        await ref.read(accountProvider.notifier).refresh();
        if (mounted) await openPage<void>(context, const SessionExpiredPage());
      } else {
        setState(() => _error = accountError(l10n, e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      if (_error != null) ...[
        Semantics(
          liveRegion: true,
          child: DmNote(
            icon: LucideIcons.circleAlert,
            text: _error!,
            tone: DmTone.error,
          ),
        ),
        const SizedBox(height: 10),
      ],
      widget.builder?.call(_run, _busy) ??
          AppButton(
            label: widget.label,
            icon: widget.icon,
            variant: widget.variant,
            size: AppButtonSize.large,
            isLoading: _busy,
            onPressed: _run,
          ),
    ],
  );
}
