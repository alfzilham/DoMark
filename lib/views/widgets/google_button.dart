// Tombol "Lanjutkan dengan Google" menurut pedoman merek Google: warna tetap
// (bukan warna aplikasi) dan logo resmi tanpa perubahan, dipotong dari
// signin-assets.zip (developers.google.com/identity/branding-guidelines).

import 'package:flutter/material.dart';

class GoogleButton extends StatelessWidget {
  const GoogleButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = dark ? const Color(0xFF131314) : const Color(0xFFFFFFFF);
    final line = dark ? const Color(0xFF8E918F) : const Color(0xFF747775);
    final text = dark ? const Color(0xFFE3E3E3) : const Color(0xFF1F1F1F);
    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        backgroundColor: fill,
        disabledBackgroundColor: fill,
        foregroundColor: text,
        side: BorderSide(color: line),
        shape: const StadiumBorder(),
      ),
      child: busy
          ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: text),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ExcludeSemantics(
                  child: Image.asset(
                    'assets/branding/google/g-${dark ? 'dark' : 'light'}.png',
                    width: 20,
                    height: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: text,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
