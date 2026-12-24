// Bahasa aplikasi ikut dikirim ke mesin, karena mesin menulis teks ke
// dalam Markdown.

import 'dart:ui' show Locale;

import 'package:domark/l10n/current_l10n.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/services/platform/converter_channel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.domark/converter');
  final sent = <String, Object?>{};

  setUp(() {
    sent.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          sent[call.method] = (call.arguments as Map)['language'];
          return '{"ok": false, "error_code": "x"}';
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    setCurrentL10n(lookupAppLocalizations(const Locale('id')));
  });

  for (final code in ['id', 'en']) {
    test('konversi, resume, dan gabung memakai bahasa $code', () async {
      setCurrentL10n(lookupAppLocalizations(Locale(code)));
      await ConverterChannel.convertDocument('/a.csv');
      await ConverterChannel.resumeParse('/a.pdf', 'cp');
      await ConverterChannel.mergeResultMarkdown(
        paths: ['/a.md', '/b.md'],
        sourceNames: ['a.md', 'b.md'],
        title: 't',
        includeToc: true,
      );
      expect(sent, {
        ConverterChannel.mConvert: code,
        ConverterChannel.mResumeParse: code,
        ConverterChannel.mMergeResultMarkdown: code,
      });
    });
  }
}
