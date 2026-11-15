import 'dart:convert';
import 'dart:io';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/models/database/encryption_key.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/main.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'migrasi nyata memakai Keystore dan mempertahankan data SQLCipher sintetis',
    (tester) async {
      final support = await getApplicationSupportDirectory();
      final documents = await getApplicationDocumentsDirectory();
      final databaseFile = File(p.join(documents.path, 'domark.sqlite'));
      final legacyFile = File(p.join(support.path, '.domark_db_key'));
      final envelopeFile = File(p.join(support.path, '.domark_db_key_v1.json'));
      final temporaryEnvelope = File('${envelopeFile.path}.tmp');

      // Jangan menghapus atau menimpa state yang sudah ada di package validasi.
      expect(await databaseFile.exists(), isFalse);
      expect(await legacyFile.exists(), isFalse);
      expect(await envelopeFile.exists(), isFalse);
      expect(await temporaryEnvelope.exists(), isFalse);

      // Instalasi baru membuat envelope Keystore dan database kosong.
      final freshDatabase = await openEncryptedDatabase();
      final freshEnvelope = await _readEnvelope(envelopeFile);
      expect(freshEnvelope['version'], 1);
      expect((await AndroidKeyStoreVault().unwrap(freshEnvelope)).length, 32);
      expect(await legacyFile.exists(), isFalse);
      await freshDatabase.close();

      // Isi data contoh pada database lama yang masih memakai kunci plaintext.
      await envelopeFile.delete();
      await _deleteDatabaseFiles(databaseFile);
      const legacyKey =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      await legacyFile.writeAsString(legacyKey, flush: true);
      final seedDatabase = AppDatabase(
        NativeDatabase(
          databaseFile,
          setup: (database) => database.execute("PRAGMA key = '$legacyKey';"),
        ),
      );
      await seedDatabase.saveProfile(
        displayName: 'Fixture User',
        role: 'student',
        onboardingCompleted: true,
        onboardingStep: 4,
      );
      await seedDatabase.close();

      // Migrasi memakai kunci lama yang sama dan hanya menghapus plaintext
      // setelah query produksi membuka database dengan benar.
      final migratedDatabase = await openEncryptedDatabase();
      expect(
        (await migratedDatabase.loadProfile())?.displayName,
        'Fixture User',
      );
      expect(await legacyFile.exists(), isFalse);
      final migratedEnvelope = await _readEnvelope(envelopeFile);
      final recoveredBytes = await AndroidKeyStoreVault().unwrap(
        migratedEnvelope,
      );
      expect(_hex(recoveredBytes), legacyKey);
      await migratedDatabase.close();

      // Kombinasi envelope dan kunci lama mewakili retry setelah proses
      // berhenti sebelum penghapusan file plaintext.
      await legacyFile.writeAsString(legacyKey, flush: true);
      final retriedDatabase = await openEncryptedDatabase();
      expect(
        (await retriedDatabase.loadProfile())?.displayName,
        'Fixture User',
      );
      expect(await legacyFile.exists(), isFalse);
      await retriedDatabase.close();

      // Envelope rusak dapat dipulihkan dari kunci lama selama sumber lama
      // masih tersedia.
      await legacyFile.writeAsString(legacyKey, flush: true);
      await envelopeFile.writeAsString('{rusak', flush: true);
      final recoveredDatabase = await openEncryptedDatabase();
      expect(
        (await recoveredDatabase.loadProfile())?.displayName,
        'Fixture User',
      );
      expect(await legacyFile.exists(), isFalse);
      await recoveredDatabase.close();

      // Tanpa envelope maupun kunci lama, database tetap byte-identik dan
      // pembukaan gagal tertutup tanpa menghasilkan kunci pengganti.
      final databaseBeforeFailure = await databaseFile.readAsBytes();
      await envelopeFile.delete();
      await expectLater(
        openEncryptedDatabase(),
        throwsA(isA<EncryptionKeyRecoveryException>()),
      );
      expect(await databaseFile.readAsBytes(), databaseBeforeFailure);
      expect(await legacyFile.exists(), isFalse);
      expect(await envelopeFile.exists(), isFalse);

      // Validasi UI aplikasi normal terhadap database gagal yang sama, bukan
      // hanya memeriksa exception dari fungsi pembuka database.
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const DoMarkApp(),
        ),
      );
      for (var frame = 0; frame < 20; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      // State ini memperlihatkan apakah error tertahan di provider database
      // atau hanya tidak diteruskan oleh gate UI.
      expect(
        container.read(databaseProvider).hasError,
        isTrue,
        reason: 'State database: ${container.read(databaseProvider)}',
      );
      expect(find.text('DoMark tidak bisa dibuka'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );
}

Future<Map<String, dynamic>> _readEnvelope(File file) async =>
    jsonDecode(await file.readAsString()) as Map<String, dynamic>;

Future<void> _deleteDatabaseFiles(File file) async {
  for (final suffix in ['', '-journal', '-wal', '-shm']) {
    final companion = File('${file.path}$suffix');
    if (await companion.exists()) await companion.delete();
  }
}

String _hex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
