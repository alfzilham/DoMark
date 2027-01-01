// Input teks dari board desain (tinggi 54, radius 18).
//
// Dipakai di onboarding (nama, role manual, bidang/jurusan). Label selalu
// tampil di atas field (bukan placeholder) supaya label tidak hilang begitu
// user mengetik, dan supaya screen reader punya nama field yang stabil.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/l10n/current_l10n.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';

class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.errorText,
    this.onChanged,
    this.textInputAction,
    this.maxLength,
    this.autofocus = false,
    this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.autofillHints,
    this.onSubmitted,
  });

  final bool obscureText;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;

  final IconData? icon;

  final String label;
  final TextEditingController? controller;
  final String? hint;

  /// Ditampilkan di bawah field dengan warna `error` (DESIGN.md section 2).
  final String? errorText;

  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final int? maxLength;
  final bool autofocus;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _hidden = widget.obscureText;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasError = widget.errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: AppTypography.label.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: widget.controller,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          obscureText: _hidden,
          enableSuggestions: !widget.obscureText,
          autocorrect: !widget.obscureText && widget.keyboardType == null,
          keyboardType: widget.keyboardType,
          autofillHints: widget.autofillHints,
          autofocus: widget.autofocus,
          textInputAction: widget.textInputAction,
          maxLength: widget.maxLength,
          style: AppTypography.body.copyWith(color: colors.textPrimary),
          cursorColor: colors.primary,
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: AppTypography.body.copyWith(color: colors.textSecondary),
            prefixIcon: widget.icon == null
                ? null
                : Icon(widget.icon, size: 19, color: colors.textSecondary),
            suffixIcon: !widget.obscureText
                ? null
                : IconButton(
                    tooltip: _hidden
                        ? currentL10n.showPassword
                        : currentL10n.hidePassword,
                    icon: Icon(
                      _hidden ? LucideIcons.eye : LucideIcons.eyeOff,
                      size: 19,
                      color: colors.textSecondary,
                    ),
                    onPressed: () => setState(() => _hidden = !_hidden),
                  ),
            filled: true,
            fillColor: colors.surface,
            counterText: '',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 16,
            ),
            constraints: const BoxConstraints(minHeight: 54),
            border: _border(colors.edge, width: 1.5),
            enabledBorder: _border(colors.edge, width: 1.5),
            focusedBorder: _border(
              hasError ? colors.error : colors.primary,
              width: 2,
            ),
            errorBorder: _border(colors.error, width: 1.5),
            focusedErrorBorder: _border(colors.error, width: 2),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline, size: 14, color: colors.error),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  widget.errorText!,
                  style: AppTypography.caption.copyWith(color: colors.error),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  OutlineInputBorder _border(Color color, {double width = 1.0}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.input),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
