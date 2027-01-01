import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/controllers/app/profile_photo_controller.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';

/// Foto profil bila ada, selain itu inisial nama.
class ProfileAvatar extends ConsumerWidget {
  const ProfileAvatar({super.key, required this.name, this.size = 48});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final photo = ref.watch(profilePhotoProvider).value;
    final trimmed = name.trim();
    final Widget fallback = trimmed.isEmpty
        ? Icon(LucideIcons.userRound, color: colors.onGold, size: size * 0.46)
        : Text(
            trimmed.characters.first.toUpperCase(),
            textScaler: TextScaler.noScaling,
            style: AppTypography.body.copyWith(
              fontSize: size * 0.4,
              fontWeight: FontWeight.w700,
              color: colors.onGold,
            ),
          );
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: colors.gold, shape: BoxShape.circle),
        child: photo == null
            ? fallback
            : Image.file(
                photo,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}
