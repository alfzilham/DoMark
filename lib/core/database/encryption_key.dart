// SPEC.md section 6 - kunci enkripsi SQLCipher.
//
// Kunci dibuat acak pada first run dan disimpan di internal storage app
// (mode 600). Ini cukup untuk Fase 1.
//
// CATATAN KEAMANAN: file kunci di internal storage masih bisa dibaca jika
// device sudah di-root atau di-backup.
//
// TODO Fase 4: migrasi ke Android Keystore, lihat SPEC.md section 6.
// Kunci harus diturunkan dari (dan tidak pernah menyentuh) Keystore,
// sehingga tidak bisa diekstrak meski device sudah di-root atau undergo
// backup. Batas kuota harian dan anti-cheat time-server (§6) dikerjakan
// di fase yang sama.

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

@immutable
class EncryptionKey {
  const EncryptionKey(this._raw);

  final String _raw;

  /// Bentuk yang dipakai di `PRAGMA key = '...'`.
  ///
  /// Hanya hex, jadi tidak perlu escaping kutip di SQL.
  String get sqlCipherKey => _raw;

  @override
  bool operator ==(Object other) => other is EncryptionKey && other._raw == _raw;

  @override
  int get hashCode => _raw.hashCode;
}

const String _kKeyFileName = '.domark_db_key';
const int _kKeyBytes = 32; // 256-bit

/// Ambil kunci dari disk, atau buat baru kalau belum ada.
Future<EncryptionKey> loadOrCreateEncryptionKey() async {
  final dir = await getApplicationSupportDirectory();
  final file = File(p.join(dir.path, _kKeyFileName));

  if (await file.exists()) {
    final raw = (await file.readAsString()).trim();
    if (raw.isNotEmpty) return EncryptionKey(raw);
  }

  final rnd = Random.secure();
  final bytes = List<int>.generate(_kKeyBytes, (_) => rnd.nextInt(256));
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  // Tulis lalu set permissions restrictive. Best-effort: sebagian filesystem
  // Android tidak mendukung chmod, jadi kegagalan tidak boleh fatally.
  try {
    await file.writeAsString(hex, flush: true);
    await Process.run('chmod', ['600', file.path]);
  } catch (_) {
    // diabaikan - lihat catatan di atas file ini
  }

  return EncryptionKey(hex);
}

/// Test helper: kunci tetap agar test bisa direproduksi.
EncryptionKey debugEncryptionKey(String hex) => EncryptionKey(hex);

/// Eksposisi untuk test/debug.
String encodeKeyForLog(EncryptionKey k) => k.sqlCipherKey;

/// Dipakai test untuk memastikan format kunci valid (hex lowercase).
bool isValidKeyFormat(EncryptionKey k) {
  if (k.sqlCipherKey.length != _kKeyBytes * 2) return false;
  return RegExp(r'^[0-9a-f]+$').hasMatch(k.sqlCipherKey);
}

/// Base64 dari kunci, untuk konsumen lain bila diperlukan.
String keyToBase64(EncryptionKey k) => base64Encode(utf8.encode(k.sqlCipherKey));
