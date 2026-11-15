import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/controllers/app/language_controller.dart';
import 'package:domark/features/settings/presentation/settings_page.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late ProviderContainer container;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWith((ref) async => database)],
    );
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  test('bahasa awal mengikuti sistem dan pilihan tersimpan lokal', () async {
    final initial = await container.read(appLanguageProvider.future);
    expect(initial, AppLanguage.system);
    expect(initial.locale, isNull);

    await container
        .read(appLanguageProvider.notifier)
        .setLanguage(AppLanguage.english);
    expect(container.read(appLanguageProvider).value, AppLanguage.english);
    expect(await database.readPreference('app_language'), 'en');

    await container
        .read(appLanguageProvider.notifier)
        .setLanguage(AppLanguage.system);
    expect(await database.readPreference('app_language'), isNull);
  });

  test('migrasi skema 4 membuat tabel preferensi', () async {
    await database.close();
    database = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (rawDb) => rawDb.execute('PRAGMA user_version = 4;'),
      ),
    );

    await database.writePreference('app_language', 'id');
    expect(await database.readPreference('app_language'), 'id');
    expect(database.schemaVersion, 5);
  });

  testWidgets('pilihan bahasa di Settings mengubah UI dan tersimpan', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWith((ref) async => database)],
        child: Consumer(
          builder: (context, ref, _) {
            final language = ref.watch(appLanguageProvider).asData?.value;
            return MaterialApp(
              locale: language?.locale,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(body: SettingsPage()),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<AppLanguage>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();

    expect(await database.readPreference('app_language'), 'en');
    expect(find.text('Language'), findsOneWidget);
  });
}
