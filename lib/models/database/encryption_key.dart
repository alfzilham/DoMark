// SPEC.md section 6: kunci SQLCipher dilindungi oleh Android Keystore.

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

@immutable
class EncryptionKey {
  const EncryptionKey(this._raw);

  final String _raw;

  String get sqlCipherKey => _raw;

  @override
  bool operator ==(Object other) => other is EncryptionKey && other._raw == _raw;

  @override
  int get hashCode => _raw.hashCode;
}

const String _legacyKeyFileName = '.domark_db_key';
const String _wrappedKeyFileName = '.domark_db_key_v1.json';
const int _keyBytes = 32;

/// Kegagalan pemulihan kunci yang tidak boleh ditangani dengan membuat DB baru.
class EncryptionKeyRecoveryException implements Exception {
  const EncryptionKeyRecoveryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Channel native hanya menjalankan operasi kriptografi dengan Keystore.
class AndroidKeyStoreVault {
  AndroidKeyStoreVault({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('com.domark/keystore');

  final MethodChannel _channel;

  Future<Map<String, String>> wrap(List<int> keyBytes) async {
    final result = await _channel.invokeMapMethod<String, String>(
      'wrapKey',
      {'key': base64Encode(keyBytes)},
    );
    if (result == null || result['nonce'] == null || result['ciphertext'] == null) {
      throw const EncryptionKeyRecoveryException('Respons Android Keystore tidak valid.');
    }
    return result;
  }

  Future<List<int>> unwrap(Map<String, dynamic> envelope) async {
    try {
      final key = await _channel.invokeMethod<String>('unwrapKey', {
        'nonce': envelope['nonce'],
        'ciphertext': envelope['ciphertext'],
      });
      if (key == null) throw const FormatException('Kunci kosong.');
      return base64Decode(key);
    } on PlatformException catch (error) {
      throw EncryptionKeyRecoveryException(
        'Kunci database tidak dapat dibuka dari Android Keystore: ${error.code}',
      );
    } on FormatException {
      throw const EncryptionKeyRecoveryException('Envelope kunci database rusak.');
    }
  }
}

/// Mengambil kunci lama atau membuat envelope baru.
///
/// Kunci plaintext lama sengaja dipertahankan sampai database berhasil dibaca
/// oleh [confirmEncryptionKeyMigration].
Future<EncryptionKey> loadOrCreateEncryptionKey({
  required bool databaseExists,
  AndroidKeyStoreVault? vault,
  Directory? supportDirectory,
}) async {
  final support = supportDirectory ?? await getApplicationSupportDirectory();
  final envelopeFile = File(p.join(support.path, _wrappedKeyFileName));
  final legacyFile = File(p.join(support.path, _legacyKeyFileName));
  final keystore = vault ?? AndroidKeyStoreVault();

  if (await envelopeFile.exists()) {
    try {
      final envelope = await _readEnvelope(envelopeFile);
      final bytes = await keystore.unwrap(envelope);
      final key = _keyFromBytes(bytes);
      if (!isValidKeyFormat(key)) {
        throw const EncryptionKeyRecoveryException('Kunci database memiliki format tidak valid.');
      }
      return key;
    } on EncryptionKeyRecoveryException {
      // Salinan plaintext tetap menjadi jalur pemulihan selama query database
      // belum berhasil. Ini juga membuat retry aman jika envelope rusak.
      if (!await legacyFile.exists()) rethrow;
      final legacyKey = await _readLegacyKey(legacyFile);
      await _writeEnvelope(envelopeFile, legacyKey, keystore);
      return legacyKey;
    }
  }

  if (await legacyFile.exists()) {
    final key = await _readLegacyKey(legacyFile);
    await _writeEnvelope(envelopeFile, key, keystore);
    return key;
  }

  if (databaseExists) {
    throw const EncryptionKeyRecoveryException(
      'Database terenkripsi ditemukan, tetapi kunci pemulihannya tidak ada. Database tidak diubah.',
    );
  }

  final random = Random.secure();
  final bytes = List<int>.generate(_keyBytes, (_) => random.nextInt(256));
  final key = _keyFromBytes(bytes);
  await _writeEnvelope(envelopeFile, key, keystore);
  return key;
}

Future<EncryptionKey> _readLegacyKey(File file) async {
  final key = EncryptionKey((await file.readAsString()).trim());
  if (!isValidKeyFormat(key)) {
    throw const EncryptionKeyRecoveryException('Kunci lama database rusak; data tidak diubah.');
  }
  return key;
}

/// Hapus plaintext hanya setelah database sukses dibuka dan dibaca.
Future<void> confirmEncryptionKeyMigration({Directory? supportDirectory}) async {
  final support = supportDirectory ?? await getApplicationSupportDirectory();
  final legacy = File(p.join(support.path, _legacyKeyFileName));
  if (await legacy.exists()) await legacy.delete();
}

Future<Map<String, dynamic>> _readEnvelope(File file) async {
  try {
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map<String, dynamic> || decoded['version'] != 1) {
      throw const FormatException('Versi envelope tidak didukung.');
    }
    return decoded;
  } on FormatException {
    throw const EncryptionKeyRecoveryException('Envelope kunci database rusak atau tidak didukung.');
  }
}

Future<void> _writeEnvelope(
  File file,
  EncryptionKey key,
  AndroidKeyStoreVault vault,
) async {
  final wrapped = await vault.wrap(_hexToBytes(key.sqlCipherKey));
  final temporary = File('${file.path}.tmp');
  await temporary.writeAsString(
    jsonEncode({'version': 1, ...wrapped}),
    flush: true,
  );
  if (await file.exists()) await file.delete();
  await temporary.rename(file.path);
}

EncryptionKey _keyFromBytes(List<int> bytes) => EncryptionKey(
      bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join(),
    );

List<int> _hexToBytes(String value) => List<int>.generate(
      value.length ~/ 2,
      (index) => int.parse(value.substring(index * 2, index * 2 + 2), radix: 16),
    );

EncryptionKey debugEncryptionKey(String hex) => EncryptionKey(hex);

String encodeKeyForLog(EncryptionKey key) => key.sqlCipherKey;

bool isValidKeyFormat(EncryptionKey key) =>
    key.sqlCipherKey.length == _keyBytes * 2 &&
    RegExp(r'^[0-9a-f]+$').hasMatch(key.sqlCipherKey);

String keyToBase64(EncryptionKey key) => base64Encode(utf8.encode(key.sqlCipherKey));
