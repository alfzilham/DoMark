import 'dart:convert';
import 'dart:io';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/models/database/encryption_key.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const _mode = String.fromEnvironment(
  'DOMARK_KEYSTORE_LIFECYCLE_MODE',
  defaultValue: 'seed',
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('data sintetis mengikuti lifecycle Keystore yang dipilih', (
    tester,
  ) async {
    final documents = await getApplicationDocumentsDirectory();
    final support = await getApplicationSupportDirectory();
    final databaseFile = File(p.join(documents.path, 'domark.sqlite'));
    final envelopeFile = File(p.join(support.path, '.domark_db_key_v1.json'));
    final legacyFile = File(p.join(support.path, '.domark_db_key'));

    switch (_mode) {
      case 'seed':
        expect(await databaseFile.exists(), isFalse);
        expect(await envelopeFile.exists(), isFalse);
        expect(await legacyFile.exists(), isFalse);

        final database = await openEncryptedDatabase();
        await database.saveProfile(
          displayName: 'Lifecycle Fixture',
          role: 'student',
          onboardingCompleted: true,
          onboardingStep: 4,
        );
        expect(
          (await database.loadProfile())?.displayName,
          'Lifecycle Fixture',
        );
        await database.close();

        final envelope = jsonDecode(await envelopeFile.readAsString());
        expect(envelope['version'], 1);
        expect((await AndroidKeyStoreVault().unwrap(envelope)).length, 32);
      case 'verify-reopen':
        expect(await databaseFile.exists(), isTrue);
        expect(await envelopeFile.exists(), isTrue);

        final database = await openEncryptedDatabase();
        expect(
          (await database.loadProfile())?.displayName,
          'Lifecycle Fixture',
        );
        await database.close();
      case 'verify-fail-closed':
        expect(await legacyFile.exists(), isFalse);
        final hasDatabase = await databaseFile.exists();
        final hasEnvelope = await envelopeFile.exists();
        expect(hasDatabase, hasEnvelope);

        if (!hasDatabase) {
          final seedDatabase = await openEncryptedDatabase();
          await seedDatabase.saveProfile(
            displayName: 'Lifecycle Fixture',
            role: 'student',
            onboardingCompleted: true,
            onboardingStep: 4,
          );
          await seedDatabase.close();
        }

        final seededDatabase = await openEncryptedDatabase();
        expect(
          (await seededDatabase.loadProfile())?.displayName,
          'Lifecycle Fixture',
        );
        await seededDatabase.close();

        final originalEnvelope = await envelopeFile.readAsString();
        final databaseBeforeFailure = await databaseFile.readAsBytes();
        final envelope = jsonDecode(originalEnvelope) as Map<String, dynamic>;
        envelope['ciphertext'] = base64Encode(const <int>[1, 2, 3]);
        await envelopeFile.writeAsString(jsonEncode(envelope), flush: true);

        await expectLater(
          openEncryptedDatabase(),
          throwsA(isA<EncryptionKeyRecoveryException>()),
        );
        expect(await databaseFile.readAsBytes(), databaseBeforeFailure);
        expect(await legacyFile.exists(), isFalse);

        await envelopeFile.writeAsString(originalEnvelope, flush: true);
        final recoveredDatabase = await openEncryptedDatabase();
        expect(
          (await recoveredDatabase.loadProfile())?.displayName,
          'Lifecycle Fixture',
        );
        await recoveredDatabase.close();
      case 'verify-fresh':
        expect(await databaseFile.exists(), isFalse);
        expect(await envelopeFile.exists(), isFalse);
        expect(await legacyFile.exists(), isFalse);

        final database = await openEncryptedDatabase();
        expect(await database.loadProfile(), isNull);
        await database.close();

        final envelope = jsonDecode(await envelopeFile.readAsString());
        expect(envelope['version'], 1);
        expect((await AndroidKeyStoreVault().unwrap(envelope)).length, 32);
      default:
        fail('Mode lifecycle tidak dikenal: $_mode');
    }
  });
}
