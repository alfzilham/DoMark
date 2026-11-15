// Preferensi bahasa aplikasi, disimpan di database terenkripsi.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/services/database_provider.dart';

enum AppLanguage { system, indonesian, english }

extension AppLanguageLocale on AppLanguage {
  Locale? get locale => switch (this) {
    AppLanguage.system => null,
    AppLanguage.indonesian => const Locale('id'),
    AppLanguage.english => const Locale('en'),
  };

  String get storageValue => switch (this) {
    AppLanguage.system => 'system',
    AppLanguage.indonesian => 'id',
    AppLanguage.english => 'en',
  };

  static AppLanguage fromStorageValue(String? value) => switch (value) {
    'id' => AppLanguage.indonesian,
    'en' => AppLanguage.english,
    _ => AppLanguage.system,
  };
}

class AppLanguageController extends AsyncNotifier<AppLanguage> {
  static const _preferenceKey = 'app_language';

  @override
  Future<AppLanguage> build() async {
    final db = await ref.watch(databaseProvider.future);
    return AppLanguageLocale.fromStorageValue(
      await db.readPreference(_preferenceKey),
    );
  }

  Future<void> setLanguage(AppLanguage language) async {
    final db = await ref.read(databaseProvider.future);
    if (language == AppLanguage.system) {
      await db.deletePreference(_preferenceKey);
    } else {
      await db.writePreference(_preferenceKey, language.storageValue);
    }
    state = AsyncData(language);
  }
}

final appLanguageProvider =
    AsyncNotifierProvider<AppLanguageController, AppLanguage>(
      AppLanguageController.new,
    );
