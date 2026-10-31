import 'dart:convert';
import 'dart:io';

import 'package:domark/core/platform_channel/converter_channel.dart';
import 'package:domark/features/convert/application/checkpoint_service.dart';
import 'package:domark/features/convert/application/conversion_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class _CapturingCheckpointRecorder extends CheckpointRecorder {
  _CapturingCheckpointRecorder() : super.lazy(() async => null);

  final jobIds = <String>[];

  @override
  void start(
    String jobId, {
    required String sourceName,
    required String format,
    int sourceSize = 0,
  }) {
    jobIds.add(jobId);
    super.start(
      jobId,
      sourceName: sourceName,
      format: format,
      sourceSize: sourceSize,
    );
  }
}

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
    final legacyXls = File(p.join(fixtureDirectory.path, 'legacy.xls'));
    await legacyXls.writeAsBytes(utf8.encode('fixture sintetis'));
    final missingDocx = File(p.join(fixtureDirectory.path, 'missing.docx'));
    final corruptDocx = File(p.join(fixtureDirectory.path, 'corrupt.docx'));
    final corruptPptx = File(p.join(fixtureDirectory.path, 'corrupt.pptx'));
    final corruptXlsx = File(p.join(fixtureDirectory.path, 'corrupt.xlsx'));
    final corruptPdf = File(p.join(fixtureDirectory.path, 'corrupt.pdf'));
    final corruptBytes = utf8.encode('bukan dokumen yang valid');
    for (final file in [corruptDocx, corruptPptx, corruptXlsx, corruptPdf]) {
      await file.writeAsBytes(corruptBytes);
    }
    final emptyPdf = File(p.join(fixtureDirectory.path, 'empty.pdf'));
    await emptyPdf.writeAsBytes(const <int>[]);
    final encryptedPdf = File(p.join(fixtureDirectory.path, 'encrypted.pdf'));
    await encryptedPdf.writeAsBytes(
      base64Decode(
        'JVBERi0xLjMKJeLjz9MKMSAwIG9iago8PAovUHJvZHVjZXIgPGNmNzRkYmY2ZjQ+Cj4+CmVuZG9iagoyIDAgb2JqCjw8Ci9UeXBlIC9QYWdlcwovQ291bnQgMQovS2lkcyBbIDQgMCBSIF0KPj4KZW5kb2JqCjMgMCBvYmoKPDwKL1R5cGUgL0NhdGFsb2cKL1BhZ2VzIDIgMCBSCj4+CmVuZG9iago0IDAgb2JqCjw8Ci9UeXBlIC9QYWdlCi9SZXNvdXJjZXMgPDwKPj4KL01lZGlhQm94IFsgMC4wIDAuMCA3MiA3MiBdCi9QYXJlbnQgMiAwIFIKPj4KZW5kb2JqCjUgMCBvYmoKPDwKL1YgMgovUiAzCi9MZW5ndGggMTI4Ci9QIDQyOTQ5NjcyOTIKL0ZpbHRlciAvU3RhbmRhcmQKL08gPDBhYWVlMjkyYTBhODQ3NmY0NjRjYjJkZDAwZjIyYjUwZTllNmVkY2FiYzhhOWQ5OTdlODhmOTllNWJhMmExYmY+Ci9VIDxhYWI1MTk4NTkyYWY5ZTA1MWYzN2NlZjhiYzY1ZjM3ZTI4YmY0ZTVlNGU3NThhNDE2NDAwNGU1NmZmZmEwMTA4Pgo+PgplbmRvYmoKeHJlZgowIDYKMDAwMDAwMDAwMCA2NTUzNSBmIAowMDAwMDAwMDE1IDAwMDAwIG4gCjAwMDAwMDAwNTkgMDAwMDAgbiAKMDAwMDAwMDExOCAwMDAwMCBuIAowMDAwMDAwMTY3IDAwMDAwIG4gCjAwMDAwMDAyNTkgMDAwMDAgbiAKdHJhaWxlcgo8PAovU2l6ZSA2Ci9Sb290IDMgMCBSCi9JbmZvIDEgMCBSCi9JRCBbIDw2NDY2NjM2MTY2MzUzNDMyMzczOTMwMzMzMjMwMzY2NDY0MzEzMTM0MzQzMTY0MzA2MjM1NjI2MTM5MzYzMTYyPiA8NjQ2NjYzNjE2NjM1MzQzMjM3MzkzMDMzMzIzMDM2NjQ2NDMxMzEzNDM0MzE2NDMwNjIzNTYyNjEzOTM2MzE2Mj4gXQovRW5jcnlwdCA1IDAgUgo+PgpzdGFydHhyZWYKNDc0CiUlRU9GCg==',
      ),
    );

    final container = ProviderContainer();
    final recorder = _CapturingCheckpointRecorder();
    try {
      final controller = container.read(conversionControllerProvider.notifier);
      // Recorder menangkap id pekerjaan tanpa membuka database. Id itu
      // dipakai untuk menghapus checkpoint Python yang dibuat saat gagal.
      controller.checkpointRecorder = recorder;

      final cases = <({File file, String messagePart})>[
        (file: unsupported, messagePart: 'Format txt tidak didukung'),
        (file: legacyXls, messagePart: 'Excel 97-2003'),
        (file: missingDocx, messagePart: 'File tidak ditemukan'),
        (file: corruptDocx, messagePart: 'mungkin rusak'),
        (file: corruptPptx, messagePart: 'mungkin rusak'),
        (file: corruptXlsx, messagePart: 'mungkin rusak'),
        (file: corruptPdf, messagePart: 'mungkin rusak'),
        (file: emptyPdf, messagePart: 'Dokumen ini kosong'),
        (file: encryptedPdf, messagePart: 'File PDF ini terenkripsi'),
      ];

      for (final scenario in cases) {
        final firstNewJob = recorder.jobIds.length;
        try {
          await controller.start(
            scenario.file.path,
            displayName: p.basename(scenario.file.path),
            writeOutput: false,
          );

          final firstFailure = container.read(conversionControllerProvider);
          expect(firstFailure.hasError, isTrue, reason: scenario.file.path);
          expect(firstFailure.phase, ConversionPhase.failed);
          expect(firstFailure.userMessage, contains(scenario.messagePart));

          // Mengulang pekerjaan menguji retry lewat controller dan native.
          await controller.start(
            scenario.file.path,
            displayName: p.basename(scenario.file.path),
            writeOutput: false,
          );
          final retryFailure = container.read(conversionControllerProvider);
          expect(retryFailure.hasError, isTrue, reason: scenario.file.path);
          expect(retryFailure.phase, ConversionPhase.failed);
          expect(retryFailure.userMessage, contains(scenario.messagePart));
        } finally {
          for (final jobId in recorder.jobIds.skip(firstNewJob)) {
            await ConverterChannel.dropCheckpoint(jobId);
          }
        }
      }
    } finally {
      container.dispose();
      if (await fixtureDirectory.exists()) {
        await fixtureDirectory.delete(recursive: true);
      }
    }
  });
}
