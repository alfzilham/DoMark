// `<br>` dari sel tabel tampil sebagai baris baru, bukan teks harfiah.

import 'package:domark/views/widgets/markdown_break.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('br di sel tabel tidak tampil harfiah', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Markdown(
            data: '| a |\n| - |\n| baris1<br>baris2<br/>baris3 |',
            inlineSyntaxes: [BreakTagSyntax()],
          ),
        ),
      ),
    );

    expect(find.textContaining('<br', findRichText: true), findsNothing);
    expect(
      find.textContaining('baris1\nbaris2\nbaris3', findRichText: true),
      findsOneWidget,
    );
  });
}
