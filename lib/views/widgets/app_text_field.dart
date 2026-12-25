// Input teks dari board desain (tinggi 54, radius 18).
//
// Dipakai di onboarding (nama, role manual, bidang/jurusan). Label selalu
// tampil di atas field (bukan placeholder) supaya label tidak hilang begitu
// user mengetik, dan supaya screen reader punya nama field yang stabil.

import 'package:flutter/material.dart';

import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';

class AppTextField extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasError = errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.label.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          obscureText: obscureText,
          enableSuggestions: !obscureText,
          autocorrect: !obscureText && keyboardType == null,
          keyboardType: keyboardType,
          autofillHints: autofillHints,
          autofocus: autofocus,
          textInputAction: textInputAction,
          maxLength: maxLength,
          style: AppTypography.body.copyWith(color: colors.textPrimary),
          cursorColor: colors.primary,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTypography.body.copyWith(color: colors.textSecondary),
            prefixIcon: icon == null
                ? null
                : Icon(icon, size: 19, color: colors.textSecondary),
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
                  errorText!,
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
