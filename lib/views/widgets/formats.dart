// Format angka dan ukuran mengikuti bahasa aktif.

import 'package:flutter/widgets.dart';

bool _indonesian(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'id';

/// "1,2 MB" (id) atau "1.2 MB" (en).
String sizeLabel(BuildContext context, int bytes) {
  if (bytes <= 0) return '-';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  final mb = (bytes / (1024 * 1024)).toStringAsFixed(1);
  return '${_indonesian(context) ? mb.replaceAll('.', ',') : mb} MB';
}

/// Bilangan bulat dengan pemisah ribuan.
String countLabel(BuildContext context, int n) {
  final separator = _indonesian(context) ? '.' : ',';
  return '$n'.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]}$separator',
  );
}
