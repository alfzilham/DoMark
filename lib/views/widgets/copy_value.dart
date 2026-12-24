// Salin teks dan beri tahu. Aplikasi tidak membuka tautan (tanpa izin
// internet dan tanpa url_launcher), jadi tautan dan kontak disalin.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:domark/l10n/generated/app_localizations.dart';

Future<void> copyValue(BuildContext context, String value) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = AppLocalizations.of(context).copiedValue(value);
  await Clipboard.setData(ClipboardData(text: value));
  messenger.showSnackBar(SnackBar(content: Text(message)));
}
