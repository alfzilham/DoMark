// Salin teks dan beri tahu.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:domark/l10n/generated/app_localizations.dart';

Future<void> copyValue(BuildContext context, String value) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = AppLocalizations.of(context).copiedValue(value);
  await Clipboard.setData(ClipboardData(text: value));
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

/// Salin Markdown. Android menolak clipboard di atas sekitar 1 MB, jadi hasil
/// besar harus dibagikan sebagai berkas.
Future<void> copyMarkdown(
  BuildContext context,
  String markdown,
  String copied,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final tooLarge = AppLocalizations.of(context).copyTooLarge;
  var message = copied;
  try {
    await Clipboard.setData(ClipboardData(text: markdown));
  } on PlatformException {
    message = tooLarge;
  }
  messenger.showSnackBar(SnackBar(content: Text(message)));
}
