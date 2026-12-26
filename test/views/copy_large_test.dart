import 'package:domark/views/widgets/copy_value.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

void main() {
  testWidgets('menyalin teks yang terlalu besar memberi tahu pengguna', (
    tester,
  ) async {
    // Android menolak clipboard di atas sekitar 1 MB.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          throw PlatformException(code: 'TransactionTooLargeException');
        }
        return null;
      },
    );
    await tester.pumpWidget(
      LocalizedTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => copyMarkdown(context, '# besar', 'Tersalin'),
              child: const Text('salin'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('salin'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Tersalin'), findsNothing);
    expect(
      find.text('Terlalu besar untuk disalin. Bagikan berkasnya saja.'),
      findsOneWidget,
    );
  });
}
