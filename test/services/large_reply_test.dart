import 'dart:convert';
import 'dart:io';

import 'package:domark/services/platform/converter_channel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('balasan besar dibaca dari berkas lalu berkasnya dihapus', () async {
    final dir = Directory.systemTemp.createTempSync('domark_reply');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/reply.json')
      ..writeAsStringSync(
        jsonEncode({
          'ok': true,
          'data': {'ok': true, 'markdown': '# besar'},
        }),
      );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.domark/converter'),
          (call) async => jsonEncode({'envelope_file': file.path}),
        );

    final reply = await ConverterChannel.convertDocument('/a.csv');

    expect((reply['data'] as Map)['markdown'], '# besar');
    expect(file.existsSync(), isFalse);
  });

  test('berkas balasan yang rusak tetap dihapus', () async {
    final dir = Directory.systemTemp.createTempSync('domark_reply');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/reply.json')..writeAsStringSync('{rusak');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.domark/converter'),
          (call) async => jsonEncode({'envelope_file': file.path}),
        );

    await expectLater(
      ConverterChannel.convertDocument('/a.csv'),
      throwsFormatException,
    );

    expect(file.existsSync(), isFalse);
  });
}
