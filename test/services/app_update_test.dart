import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:domark/services/platform/app_update.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Platform implements UpdatePlatform {
  _Platform(this.dir);

  final Directory dir;
  var trusted = true;

  @override
  Future<int> installedVersionCode() async => 5;
  @override
  Future<String> folder() async => dir.path;
  @override
  Future<bool> verifyApk(String path) async => trusted;
  @override
  Future<bool> canInstall() async => true;
  @override
  Future<void> openInstallSettings() async {}
  @override
  Future<void> install(String path) async {}
  @override
  Future<void> schedule(String feedUrl) async {}
}

void main() {
  final apk = utf8.encode('not really an apk');
  late Directory dir;
  late _Platform platform;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('domark_update');
    platform = _Platform(dir);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Map<String, Object?> feed({
    int code = 6,
    String url = 'https://dl.test/DoMark.apk',
    String? hash,
    int? size,
  }) => {
    'version': '0.1.1',
    'versionCode': code,
    'apkUrl': url,
    'sha256': hash ?? sha256.convert(apk).toString(),
    'sizeBytes': size ?? apk.length,
  };

  UpdateService service(Map<String, Object?> json, {int status = 200}) =>
      UpdateService(
        platform,
        MockClient(
          (r) async => r.url.path.endsWith('.json')
              ? http.Response(jsonEncode(json), status)
              : http.Response.bytes(apk, 200),
        ),
        feedUrl: 'https://feed.test/release.json',
      );

  test('hanya rilis yang lebih baru yang ditawarkan', () async {
    expect((await service(feed()).check())?.version, '0.1.1');
    expect(await service(feed(code: 5)).check(), isNull);
    expect(await service(feed(), status: 500).check(), isNull);
  });

  test('umpan yang tidak aman ditolak', () async {
    expect(await service(feed(url: 'http://dl.test/a.apk')).check(), isNull);
    expect(await service(feed(url: 'file:///sdcard/a.apk')).check(), isNull);
    expect(await service(feed(hash: 'abc')).check(), isNull);
    expect(await service({'version': '9'}).check(), isNull);
  });

  test('unduhan yang cocok disimpan dan progresnya sampai penuh', () async {
    final s = service(feed());
    var last = 0.0;
    final path = await s.download(
      (await s.check())!,
      onProgress: (p) => last = p,
    );
    expect(File(path).readAsBytesSync(), apk);
    expect(last, 1.0);
  });

  Future<void> rejected(
    Map<String, Object?> json,
    UpdateFailure failure,
  ) async {
    final s = service(json);
    await expectLater(
      s.download((await s.check())!),
      throwsA(
        isA<UpdateException>().having((e) => e.failure, 'failure', failure),
      ),
    );
    expect(File('${dir.path}/DoMark.apk').existsSync(), isFalse);
  }

  test('isi lain ditolak dan dihapus', () async {
    await rejected(feed(hash: 'a' * 64), UpdateFailure.checksum);
    await rejected(feed(size: apk.length - 1), UpdateFailure.download);
    await rejected(feed(size: apk.length + 1), UpdateFailure.download);
  });

  test('tanda tangan lain ditolak dan dihapus', () async {
    platform.trusted = false;
    await rejected(feed(), UpdateFailure.signature);
  });
}
