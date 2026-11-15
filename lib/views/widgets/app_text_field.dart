// DESIGN.md section 2-3 & 7 - input teks dan pilihan.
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
  });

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
          style: AppTypography.caption.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: controller,
          onChanged: onChanged,
          autofocus: autofocus,
          textInputAction: textInputAction,
          maxLength: maxLength,
          style: AppTypography.body.copyWith(color: colors.textPrimary),
          cursorColor: colors.primary,
          // Panjang error message ikut state, supaya layout tidak melompat
          // saat pesan validasi muncul/hilang.
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTypography.body.copyWith(color: colors.textSecondary),
            filled: true,
            fillColor: colors.backgroundAlternate,
            counterText: '',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 14,
            ),
            // DESIGN.md section 7: tinggi field >= 48dp.
            constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
            border: _border(colors.border),
            enabledBorder: _border(colors.border),
            focusedBorder: _border(
              hasError ? colors.error : colors.primary,
              width: 1.6,
            ),
            errorBorder: _border(colors.error),
            focusedErrorBorder: _border(colors.error, width: 1.6),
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
      borderRadius: BorderRadius.circular(AppRadii.control),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}

/// Pilihan dari daftar tetap (dropdown role, SPEC.md section 9).
///
/// Dipakai DropdownButtonFormField (bukan DropdownMenu) supaya perilakunya
/// konsisten dengan [AppTextField] dan ukurannya bisa dikontrol penuh
/// mengikuti token spacing/radius.
class AppSelectField<T> extends StatelessWidget {
  const AppSelectField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.labelBuilder,
    required this.onChanged,
    this.hint,
  });

  final String label;
  final T? value;
  final List<T> items;
  final String Function(T) labelBuilder;
  final ValueChanged<T?> onChanged;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          hint: hint == null
              ? null
              : Text(
                  hint!,
                  style: AppTypography.body.copyWith(color: colors.textSecondary),
                ),
          icon: Icon(
            Icons.expand_more,
            color: colors.textSecondary,
          ),
          dropdownColor: colors.surface,
          borderRadius: BorderRadius.circular(AppRadii.control),
          style: AppTypography.body.copyWith(color: colors.textPrimary),
          items: [
            for (final item in items)
              DropdownMenuItem<T>(
                value: item,
                child: Text(
                  labelBuilder(item),
                  style: AppTypography.body.copyWith(color: colors.textPrimary),
                ),
              ),
          ],
          onChanged: onChanged,
          decoration: InputDecoration(
            filled: true,
            fillColor: colors.backgroundAlternate,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 14,
            ),
            constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
            border: _border(colors.border),
            enabledBorder: _border(colors.border),
            focusedBorder: _border(colors.primary, width: 1.6),
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _border(Color color, {double width = 1.0}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.control),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
