// Ubah profil, dibuka dari ikon pensil di Pengaturan.

import 'dart:async';

import 'package:domark/controllers/app/profile_photo_controller.dart';
import 'package:domark/views/widgets/profile_avatar.dart';
import 'package:domark/controllers/account/account_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/controllers/onboarding/current_profile_provider.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/models/onboarding/onboarding_validation.dart';
import 'package:domark/models/onboarding/user_role.dart';
import 'package:domark/views/onboarding/onboarding_form_pages.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/app_text_field.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/page_header.dart';

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _name = TextEditingController();
  final _customRole = TextEditingController();
  final _major = TextEditingController();
  UserRole? _role;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(currentProfileProvider).value;
    _name.text = profile?.displayName ?? '';
    _customRole.text = profile?.customRole ?? '';
    _major.text = profile?.major ?? '';
    final role = profile?.role;
    _role = role == null ? null : UserRole.fromStorageKey(role);
  }

  @override
  void dispose() {
    _name.dispose();
    _customRole.dispose();
    _major.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    try {
      await ref
          .read(profileEditorProvider)
          .save(
            displayName: _name.text,
            role: _role!,
            customRole: _customRole.text,
            major: _major.text,
          );
      if (ref.read(accountProvider).value?.signedIn ?? false) {
        // Nama akun ikut; gagal (mis. offline) tidak membatalkan simpan lokal.
        unawaited(
          ref
              .read(accountProvider.notifier)
              .updateName(_name.text.trim())
              .catchError((Object _) {}),
        );
      }
      messenger.showSnackBar(SnackBar(content: Text(l10n.profileSaved)));
      navigator.pop();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.profileSaveFailed)));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final showsCustom = OnboardingValidation.showsCustomRoleField(_role);
    final valid =
        OnboardingValidation.isNameStepValid(_name.text) &&
        OnboardingValidation.isRoleStepValid(
          role: _role,
          customRole: _customRole.text,
        );
    void refresh(String _) => setState(() {});

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: l10n.profileEdit,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: ListView(
                children: [
                  DmColumn(
                    maxWidth: 560,
                    gap: 10,
                    children: [
                      _PhotoRow(name: _name.text),
                      AppTextField(
                        label: l10n.settingsName,
                        icon: LucideIcons.userRound,
                        controller: _name,
                        maxLength: 60,
                        errorText: OnboardingValidation.nameError(_name.text),
                        onChanged: refresh,
                      ),
                      for (final role in UserRole.values)
                        RoleOption(
                          key: ValueKey('role-${role.name}'),
                          icon: switch (role) {
                            UserRole.mahasiswa => LucideIcons.graduationCap,
                            UserRole.dosen => LucideIcons.presentation,
                            UserRole.profesional => LucideIcons.briefcase,
                            UserRole.lainnya => LucideIcons.shapes,
                          },
                          label: switch (role) {
                            UserRole.mahasiswa => l10n.roleStudent,
                            UserRole.dosen => l10n.roleTeacher,
                            UserRole.profesional => l10n.roleProfessional,
                            UserRole.lainnya => l10n.roleOther,
                          },
                          selected: _role == role,
                          onTap: () => setState(() => _role = role),
                        ),
                      if (showsCustom)
                        AppTextField(
                          label: l10n.onboardingOtherRole,
                          controller: _customRole,
                          maxLength: 60,
                          onChanged: refresh,
                        ),
                      if (OnboardingValidation.showsMajorField(_role))
                        AppTextField(
                          label:
                              '${l10n.onboardingMajorField} '
                              '(${l10n.onboardingOptional})',
                          controller: _major,
                          maxLength: 80,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            DmBottomActions(
              children: [
                AppButton(
                  label: l10n.actionSave,
                  icon: LucideIcons.check,
                  size: AppButtonSize.large,
                  onPressed: valid && !_saving ? _save : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoRow extends ConsumerWidget {
  const _PhotoRow({required this.name});

  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final hasPhoto = ref.watch(profilePhotoProvider).value != null;
    final photos = ref.read(profilePhotoProvider.notifier);
    Future<void> run(Future<void> Function() action) async {
      final messenger = ScaffoldMessenger.of(context);
      try {
        await action();
      } on Exception {
        messenger.showSnackBar(SnackBar(content: Text(l10n.photoFailed)));
      }
    }

    return Column(
      children: [
        ProfileAvatar(name: name, size: 96),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton(
              onPressed: () => run(photos.change),
              child: Text(l10n.photoChange),
            ),
            if (hasPhoto)
              TextButton(
                onPressed: () => run(photos.remove),
                child: Text(l10n.photoRemove),
              ),
          ],
        ),
        DmText(l10n.photoNote, size: 12.5),
      ],
    );
  }
}
