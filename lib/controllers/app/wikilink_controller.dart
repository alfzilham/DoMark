// Gaya tautan gambar (SPEC.md section 3.5), disimpan di database terenkripsi.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/services/database_provider.dart';

/// True: gambar ditulis `![[nama]]`. Default-nya tautan Markdown standar.
class WikilinkController extends AsyncNotifier<bool> {
  static const _preferenceKey = 'image_wikilink';

  @override
  Future<bool> build() async {
    final db = await ref.watch(databaseProvider.future);
    return await db.readPreference(_preferenceKey) == 'true';
  }

  Future<void> setEnabled(bool enabled) async {
    final db = await ref.read(databaseProvider.future);
    if (enabled) {
      await db.writePreference(_preferenceKey, 'true');
    } else {
      await db.deletePreference(_preferenceKey);
    }
    state = AsyncData(enabled);
  }
}

final wikilinkProvider = AsyncNotifierProvider<WikilinkController, bool>(
  WikilinkController.new,
);
