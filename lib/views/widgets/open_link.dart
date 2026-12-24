// Buka tautan di aplikasi lain. Kalau tidak ada yang bisa membukanya,
// nilainya disalin.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/controllers/app/link_controller.dart';
import 'package:domark/views/widgets/copy_value.dart';

Future<void> openOrCopy(
  BuildContext context,
  String url, {
  required String fallback,
}) async {
  final open = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(linkOpenerProvider);
  if (await open(url)) return;
  if (!context.mounted) return;
  await copyValue(context, fallback);
}
