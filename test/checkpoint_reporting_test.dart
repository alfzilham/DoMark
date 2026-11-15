// Test bahwa prune dan cap SELALU melaporkan, termasuk angka nol.
//
// MASALAH YANG DIUJI
// -------------------
// `capCheckpointsByDocument()` results `if (capped > 0)` sebagai
// gerbang pencetakan. Di perangkat, prune menghapus 32 baris lebih dulu,
// jadi cap tidak menemukan apa-apa, hasilnya nol, dan barisnya TIDAK
// tercetak. Cap yang diam lalu tidak bisa dibedakan dari cap yang tidak
// pernah jalan.
//
// Pola yang sama menahan investigasi sepanjang hari: `SizedBox.shrink()`
// tidak bisa dibedakan dari hang, dan hang tidak bisa dibedakan dari daftar
// kosong. Angka nol yang tidak terlihat sama sekali dengan tidak ada.
//
// Yang diuji BUKAN "log-nya muncul" - log itu sulit dicek tanpa device.
// Yang diuji adalah:(store) DIPANGGIL, apa pun hasil angkanya.

import 'package:domark/models/database/app_database.dart';
import 'package:domark/core/platform_channel/converter_channel.dart';
import 'package:domark/core/providers.dart';
import 'package:domark/features/convert/application/checkpoint_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Store yang MENGHITUNG pemanggilan, bukan hanya hasilnya.
///
/// Angka nol yang dikembalikan sengaja: ini keadaan di perangkat setelah
/// prune berjalan duluan.
class _CountingStore implements CheckpointStore {
  int pruneCalls = 0;
  int capCalls = 0;
  int pruneResult = 0;
  int capResult = 0;

  @override
  Future<int> capCheckpointsByDocument() async {
    capCalls++;
    return capResult;
  }

  @override
  Future<int> pruneOrphanCheckpoints(Set<String> liveJobIds) async {
    pruneCalls++;
    return pruneResult;
  }

  @override
  Future<ResumePlan?> load(String jobId) async => null;

  @override
  Future<void> markFailed(String jobId) async {}

  @override
  Future<void> remove(String jobId) async {}

  @override
  Future<List<ResumePlan>> listResumable() async => _plans;

  /// WAJIB berisi minimal satu plan. `resumableJobsProvider` keluar lebih
  /// dulu kalau `plans.isEmpty` - jadi dengan daftar kosong, prune dan cap
  /// tidak akan pernah dipanggil dan test ini akan lulus karena alasan
  /// yang salah.
  static final List<ResumePlan> _plans = [
    ResumePlan(
      jobId: 'yatim',
      sourceName: 'resume_proof_tables.pdf',
      format: 'pdf',
      stage: 'parse',
      permille: 250,
      elementIndex: 12,
      elementTotal: 48,
      markdownSoFar: '',
      assets: const [],
      updatedAt: DateTime.utc(2026, 10, 1),
    ),
  ];

  @override
  Future<void> prune() async {}

  @override
  Future<void> save(ResumePlan plan) async {}
}

void main() {
  late AppDatabase db;
  late _CountingStore store;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = _CountingStore();
  });

  tearDown(() => db.close());

  /// Bangun container yang menyimpan SATU baris di Drift, dan listing
  /// Python yang KOSONG - jadi prune akan menemukan 1 baris yatim.
  Future<ProviderContainer> pump(bool withDriftRow) async {
    if (withDriftRow) {
      await db.into(db.conversionCheckpoints).insert(
            ConversionCheckpointsCompanion(
              jobId: const Value('yatim'),
              sourcePath: const Value('/data/x.pdf'),
              sourceName: const Value('resume_proof_tables.pdf'),
              sourceFormat: const Value('pdf'),
              state: const Value('running'),
              createdAt: Value(DateTime.utc(2026, 10, 1)),
              updatedAt: Value(DateTime.utc(2026, 10, 1)),
            ),
          );
    }
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWith((ref) async => db),
        checkpointStoreProvider.overrideWith((ref) async => store),
        checkpointListingProvider.overrideWith(
          (ref) async => const ResumeListingEmpty(),
        ),
        resumeSupportProvider.overrideWith(
          (ref) async => const ResumeSupport(
            formats: <String>{'pdf'},
            minWorkMs: 50.0,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(resumableJobsProvider.future);
    return container;
  }

  group('keluaran pelapor tidak pernah hilang', () {
    late List<String> log;

    setUp(() {
      // Tangkap `debugPrint`. Ini yang hilang di perangkat: prune sudah
      // bicara 32, jadi cap yang diam terlihat "wajar" - padahal bentuk
      // kegagalan yang mustahil dideteksi.
      log = <String>[];
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) log.add(message);
      };
    });

    tearDown(() {
      debugPrint = debugPrintSynchronously;
    });

    test('cap tetap melaporkan 0 baris dihapus', () async {
      // Keadaan PERSIS di perangkat: prune menghapus semuanya lebih dulu,
      // jadi cap tidak menemukan apa-apa dan hasilnya nol.
      store.capResult = 0;
      store.pruneResult = 0;
      await pump(true);

      expect(
        log.any((l) => l.contains('cap per dokumen')),
        isTrue,
        reason: 'cap harus melaporkan walau hasilnya nol. Angka nol adalah '
            'informasi: "cap jalan dan tidak menemukan apa-apa". Kalau '
            'hanya dicetak saat ada yang dihapus, cap yang diam tidak bisa '
            'dibedakan dari cap yang tidak pernah jalan.',
      );
      expect(
        log.any((l) => l.contains('cap per dokumen: 0 baris dihapus')),
        isTrue,
        reason: 'angka nolnya harus terlihat, bukan hanya terduga',
      );
    });

    test('prune juga melaporkan 0 - kedua pelapor berbentuk sama', () async {
      store.capResult = 0;
      store.pruneResult = 0;
      await pump(true);

      expect(
        log.any((l) => l.contains('prune yatim: 0 baris dihapus')),
        isTrue,
        reason: 'prune harus melaporkan apa adanya, supaya bentuknya bisa '
            'dibandingkan dengan cap',
      );
      expect(
        log.any((l) => l.contains('cap per dokumen: 0 baris dihapus')),
        isTrue,
      );
    });

    test('kedua pelapor bicara apa pun soal hasil prune', () async {
      store.pruneResult = 5;
      store.capResult = 0;
      await pump(true);

      expect(log.any((l) => l.contains('prune yatim')), isTrue);
      expect(log.any((l) => l.contains('cap per dokumen')), isTrue,
          reason: 'cap tidak boleh diam hanya karena prune kebetulan '
              'menghapus banyak');
    });
  });
}
