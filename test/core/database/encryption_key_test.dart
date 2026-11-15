import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:domark/models/database/encryption_key.dart';

class _MemoryVault extends AndroidKeyStoreVault {
  @override
  Future<Map<String, String>> wrap(List<int> keyBytes) async => {
        'nonce': base64Encode(List<int>.filled(12, 1)),
        'ciphertext': base64Encode(keyBytes),
      };

  @override
  Future<List<int>> unwrap(Map<String, dynamic> envelope) async =>
      base64Decode(envelope['ciphertext'] as String);
}

void main() {
  late Directory directory;
  late _MemoryVault vault;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('domark-key-test-');
    vault = _MemoryVault();
  });

  tearDown(() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  test('migrasi membungkus kunci lama dan menahannya sampai DB tervalidasi', () async {
    const legacy = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    await File('${directory.path}/.domark_db_key').writeAsString(legacy);

    final key = await loadOrCreateEncryptionKey(
      databaseExists: true,
      supportDirectory: directory,
      vault: vault,
    );

    expect(key.sqlCipherKey, legacy);
    expect(await File('${directory.path}/.domark_db_key').exists(), isTrue);
    expect(await File('${directory.path}/.domark_db_key_v1.json').exists(), isTrue);

    await confirmEncryptionKeyMigration(supportDirectory: directory);
    expect(await File('${directory.path}/.domark_db_key').exists(), isFalse);
  });

  test('database tanpa envelope atau kunci lama gagal tertutup', () async {
    await expectLater(
      loadOrCreateEncryptionKey(
        databaseExists: true,
        supportDirectory: directory,
        vault: vault,
      ),
      throwsA(isA<EncryptionKeyRecoveryException>()),
    );
    expect(directory.listSync(), isEmpty);
  });

  test('kunci lama memulihkan envelope rusak tanpa menghapus sumber migrasi', () async {
    const legacy = 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
    await File('${directory.path}/.domark_db_key').writeAsString(legacy);
    await File('${directory.path}/.domark_db_key_v1.json').writeAsString('{rusak');

    final key = await loadOrCreateEncryptionKey(
      databaseExists: true,
      supportDirectory: directory,
      vault: vault,
    );

    expect(key.sqlCipherKey, legacy);
    expect(await File('${directory.path}/.domark_db_key').exists(), isTrue);
    expect(
      jsonDecode(await File('${directory.path}/.domark_db_key_v1.json').readAsString())['version'],
      1,
    );
  });

  test('kunci baru dipersistenkan sebagai envelope dan dapat dibuka lagi', () async {
    final first = await loadOrCreateEncryptionKey(
      databaseExists: false,
      supportDirectory: directory,
      vault: vault,
    );
    final second = await loadOrCreateEncryptionKey(
      databaseExists: true,
      supportDirectory: directory,
      vault: vault,
    );

    expect(isValidKeyFormat(first), isTrue);
    expect(second, first);
    expect(await File('${directory.path}/.domark_db_key').exists(), isFalse);
  });
}
