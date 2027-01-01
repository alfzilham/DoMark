// Pembaruan dalam aplikasi: baca umpan rilis, unduh APK, periksa SHA-256 dan
// sertifikat penandatangan, lalu serahkan ke pemasang Android.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

const String kUpdateFeedUrl = String.fromEnvironment(
  'DOMARK_UPDATE_URL',
  defaultValue: 'https://domark.xyz/release.json',
);

/// HTTPS saja. Alamat lokal hanya untuk uji, dan build rilis menolak
/// cleartext di manifest.
bool _allowed(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  return uri.scheme == 'https' ||
      (uri.scheme == 'http' &&
          (uri.host == '127.0.0.1' || uri.host == '10.0.2.2'));
}

class AppRelease {
  const AppRelease({
    required this.version,
    required this.versionCode,
    required this.apkUrl,
    required this.sha256,
    required this.sizeBytes,
  });

  final String version;
  final int versionCode;
  final String apkUrl;
  final String sha256;
  final int sizeBytes;

  static AppRelease? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final version = json['version'];
    final code = json['versionCode'];
    final url = json['apkUrl'];
    final hash = json['sha256'];
    final size = json['sizeBytes'];
    if (version is! String ||
        code is! int ||
        url is! String ||
        hash is! String ||
        size is! int ||
        size <= 0 ||
        !_allowed(url) ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(hash)) {
      return null;
    }
    return AppRelease(
      version: version,
      versionCode: code,
      apkUrl: url,
      sha256: hash,
      sizeBytes: size,
    );
  }
}

enum UpdateFailure { download, checksum, signature }

class UpdateException implements Exception {
  const UpdateException(this.failure);

  final UpdateFailure failure;

  @override
  String toString() => 'UpdateException(${failure.name})';
}

/// Bagian yang hanya bisa dikerjakan Android.
abstract class UpdatePlatform {
  Future<int> installedVersionCode();

  /// Folder cache untuk APK unduhan.
  Future<String> folder();

  /// Paket dan sertifikat APK sama dengan aplikasi yang terpasang.
  Future<bool> verifyApk(String path);

  Future<bool> canInstall();

  Future<void> openInstallSettings();

  Future<void> install(String path);

  /// Pemeriksaan berkala yang mengirim notifikasi.
  Future<void> schedule(String feedUrl);
}

class AndroidUpdatePlatform implements UpdatePlatform {
  const AndroidUpdatePlatform();

  static const _channel = MethodChannel('com.domark/update');

  Future<T> _call<T>(String method, [Map<String, Object?>? args]) async =>
      (await _channel.invokeMethod<T>(method, args)) as T;

  @override
  Future<int> installedVersionCode() => _call('installedVersionCode');

  @override
  Future<String> folder() => _call('folder');

  @override
  Future<bool> verifyApk(String path) => _call('verifyApk', {'path': path});

  @override
  Future<bool> canInstall() => _call('canInstall');

  @override
  Future<void> openInstallSettings() =>
      _channel.invokeMethod('openInstallSettings');

  @override
  Future<void> install(String path) =>
      _channel.invokeMethod('install', {'path': path});

  @override
  Future<void> schedule(String feedUrl) =>
      _channel.invokeMethod('schedule', {'url': feedUrl});
}

class UpdateService {
  UpdateService(this.platform, this.client, {this.feedUrl = kUpdateFeedUrl});

  final UpdatePlatform platform;
  final http.Client client;
  final String feedUrl;

  /// Rilis yang lebih baru, atau null. Offline dan umpan rusak bukan galat.
  Future<AppRelease?> check() async {
    try {
      final installed = await platform.installedVersionCode();
      final reply = await client
          .get(Uri.parse(feedUrl))
          .timeout(const Duration(seconds: 15));
      if (reply.statusCode != 200) return null;
      final release = AppRelease.fromJson(jsonDecode(reply.body));
      return release != null && release.versionCode > installed
          ? release
          : null;
    } on Exception {
      return null;
    }
  }

  /// Unduh dan periksa. Berkas yang gagal diperiksa dihapus.
  Future<String> download(
    AppRelease release, {
    void Function(double progress)? onProgress,
  }) async {
    final file = File('${await platform.folder()}/DoMark.apk');
    await file.parent.create(recursive: true);
    Future<Never> reject(UpdateFailure failure) async {
      if (await file.exists()) await file.delete();
      throw UpdateException(failure);
    }

    try {
      final reply = await client.send(
        http.Request('GET', Uri.parse(release.apkUrl)),
      );
      if (reply.statusCode != 200) return await reject(UpdateFailure.download);
      final sink = file.openWrite();
      var received = 0;
      try {
        await for (final chunk in reply.stream.timeout(
          const Duration(seconds: 60),
        )) {
          received += chunk.length;
          // Lebih besar dari yang diumumkan: bukan berkas yang diharapkan.
          if (received > release.sizeBytes) break;
          sink.add(chunk);
          onProgress?.call(received / release.sizeBytes);
        }
      } finally {
        await sink.close();
      }
      if (received != release.sizeBytes) {
        return await reject(UpdateFailure.download);
      }
    } on UpdateException {
      rethrow;
    } on Exception {
      return await reject(UpdateFailure.download);
    }
    final digest = await sha256.bind(file.openRead()).first;
    if (digest.toString() != release.sha256) {
      return await reject(UpdateFailure.checksum);
    }
    if (!await platform.verifyApk(file.path)) {
      return await reject(UpdateFailure.signature);
    }
    return file.path;
  }
}
