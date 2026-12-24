// Wikilink, hapus semua riwayat, ubah profil, hapus file batch, dan batal.

import 'dart:async';
import 'dart:convert';

import 'package:domark/controllers/app/wikilink_controller.dart';
import 'package:domark/controllers/convert/convert_flow_controller.dart';
import 'package:domark/controllers/history/history_providers.dart';
import 'package:domark/controllers/onboarding/current_profile_provider.dart';
import 'package:domark/models/database/app_database.dart';
import 'package:domark/models/onboarding/user_role.dart';
import 'package:domark/services/database_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

const _converter = MethodChannel('com.domark/converter');
const _importer = MethodChannel('com.domark/documentImporter');
const _output = MethodChannel('com.domark/output');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ProviderContainer container;
  late List<String> deleted;
  late List<MethodCall> converterCalls;
  late Completer<String> conversion;

  Map<String, Object?> doc(String name) => {
    'uri': 'content://test/$name',
    'displayName': name,
    'path': '/imported/$name',
    'format': name.split('.').last,
    'copiedBytes': 1024,
    'declaredBytes': 1024,
    'copyMillis': 1,
  };

  setUp(() {
    db = createTestDatabase();
    deleted = [];
    converterCalls = [];
    conversion = Completer<String>();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_converter, (call) async {
      converterCalls.add(call);
      if (call.method == 'convertDocument') return conversion.future;
      return null;
    });
    messenger.setMockMethodCallHandler(_importer, (call) async {
      return [doc('a.csv'), doc('b.csv')];
    });
    messenger.setMockMethodCallHandler(_output, (call) async {
      final path = (call.arguments as Map)['path'] as String?;
      if (call.method == 'deleteIfExists') deleted.add(path!);
      return true;
    });
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWith((ref) async => db)],
    );
  });

  tearDown(() async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_converter, null);
    messenger.setMockMethodCallHandler(_importer, null);
    messenger.setMockMethodCallHandler(_output, null);
    container.dispose();
    await db.close();
  });

  test('wikilink mati secara default dan tersimpan', () async {
    expect(await container.read(wikilinkProvider.future), isFalse);
    await container.read(wikilinkProvider.notifier).setEnabled(true);
    container.invalidate(wikilinkProvider);
    expect(await container.read(wikilinkProvider.future), isTrue);
  });

  test('hapus semua riwayat membuang baris dan file hasil', () async {
    for (final name in ['satu', 'dua']) {
      await db.addConversion(
        sourceFileName: '$name.csv',
        sourceFormat: 'csv',
        outputPath: '/converted/$name.md',
        outputType: 'md',
      );
    }
    expect(await container.read(historyActionsProvider).deleteAll(), 2);
    expect(await db.recentConversions(), isEmpty);
    expect(deleted, hasLength(2));
  });

  test('ubah profil tidak mengulang onboarding', () async {
    await db.saveProfile(
      displayName: 'Lama',
      role: UserRole.mahasiswa.storageKey,
      onboardingCompleted: true,
      onboardingStep: 3,
    );
    await container
        .read(profileEditorProvider)
        .save(displayName: 'Baru', role: UserRole.dosen, major: 'Fisika');
    final profile = await db.loadProfile();
    expect(profile!.displayName, 'Baru');
    expect(profile.role, UserRole.dosen.storageKey);
    expect(profile.onboardingCompleted, isTrue);
    expect(profile.onboardingStep, 3);
  });

  test('hapus satu file dari batch menyisakan konfirmasi tunggal', () async {
    final flow = container.read(convertFlowProvider.notifier);
    await flow.pickBatch();
    expect(container.read(convertFlowProvider).isBatch, isTrue);
    await flow.removeFromBatch(0);
    final state = container.read(convertFlowProvider);
    expect(state.isBatch, isFalse);
    expect(state.document!.displayName, 'b.csv');
    expect(state.canConvert, isTrue);
    expect(deleted, ['/imported/a.csv']);
  });

  test('batal: tanpa kuota, tanpa riwayat, hasil dibuang', () async {
    final flow = container.read(convertFlowProvider.notifier);
    await flow.pickBatch();
    final done = flow.convert();
    while (!converterCalls.any((c) => c.method == 'convertDocument')) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await flow.cancel();
    conversion.complete(
      jsonEncode({
        'ok': true,
        'data': {
          'markdown': '| a |\n| - |',
          'output': {'path': '/converted/a.md'},
        },
      }),
    );
    expect(await done, isFalse);
    expect(converterCalls.map((c) => c.method), contains('cancelConversion'));
    expect(container.read(convertFlowProvider).stage, FlowStage.picking);
    expect(await db.recentConversions(), isEmpty);
    expect((await db.latestUsage())?.usageCount ?? 0, 0);
    expect(deleted, contains('/converted/a.md'));
  });
}
