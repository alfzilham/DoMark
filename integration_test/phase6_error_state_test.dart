import 'dart:io';

import 'package:domark/features/convert/application/conversion_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('error state konversi tetap jelas dan dapat dicoba ulang', (
    tester,
  ) async {
    final support = await getApplicationSupportDirectory();
    final fixtureDirectory = Directory(
      p.join(
        support.path,
        'phase6-error-fixtures-${DateTime.now().microsecondsSinceEpoch}',
      ),
    );
    await fixtureDirectory.create(recursive: true);

    final unsupported = File(p.join(fixtureDirectory.path, 'unsupported.txt'));
    await unsupported.writeAsString('fixture sintetis');
    final corruptDocx = File(p.join(fixtureDirectory.path, 'corrupt.docx'));
    await corruptDocx.writeAsBytes('bukan arsip Office'.codeUnits);
    final emptyPdf = File(p.join(fixtureDirectory.path, 'empty.pdf'));
    await emptyPdf.writeAsBytes(const <int>[]);

    final container = ProviderContainer();
    try {
      final controller = container.read(conversionControllerProvider.notifier);
      // Kegagalan konversi tidak perlu checkpoint. Hindari membuka database
      // package validasi agar tes ini tidak membaca atau mengubah data aplikasi.
      controller.checkpointRecorder = null;

      final cases = <({File file, String messagePart})>[
        (file: unsupported, messagePart: 'tidak didukung'),
        (file: corruptDocx, messagePart: 'mungkin rusak'),
        (file: emptyPdf, messagePart: 'Dokumen ini kosong'),
      ];

      for (final scenario in cases) {
        await controller.start(
          scenario.file.path,
          displayName: p.basename(scenario.file.path),
          writeOutput: false,
        );

        final firstFailure = container.read(conversionControllerProvider);
        expect(firstFailure.hasError, isTrue, reason: scenario.file.path);
        expect(firstFailure.phase, ConversionPhase.failed);
        expect(firstFailure.userMessage, contains(scenario.messagePart));

        // Mengulang pekerjaan yang sama mewakili aksi retry: error kembali
        // menjadi state terkelola dan tidak menjatuhkan proses aplikasi.
        await controller.start(
          scenario.file.path,
          displayName: p.basename(scenario.file.path),
          writeOutput: false,
        );
        final retryFailure = container.read(conversionControllerProvider);
        expect(retryFailure.hasError, isTrue, reason: scenario.file.path);
        expect(retryFailure.phase, ConversionPhase.failed);
        expect(retryFailure.userMessage, contains(scenario.messagePart));
      }
    } finally {
      container.dispose();
      if (await fixtureDirectory.exists()) {
        await fixtureDirectory.delete(recursive: true);
      }
    }
  });
}
