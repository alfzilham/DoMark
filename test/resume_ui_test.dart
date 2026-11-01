// Tes untuk (3)-(5): wiring checkpoint, jalur resume, dan kartu
// "Lanjutkan" di Home.
//
// Yang diuji, dan kenapa:
//
//   * `checkpointRecorder` SELALU di-assign. Dulu field itu dipanggil di
//     dua tempat tapi tidak pernah diisi, jadi nilainya selalu null dan
//     checkpoint selalu dilewati tanpa error - bentuk kegagalan yang
//     paling tidak terlihat.
//   * Kartu Home memakai DUA syarat sekaligus. Kasus yang diuji
//     termasuk yang paling merusak: Drift punya baris tapi payload
//     Python hilang. Kalau hanya satu syarat, tombolnya muncul lalu
//     gagal saat ditekan.
//   * Ambang membandingkan milidetik dengan milidetik, bukan persen
//     dengan milidetik.
//   * Checkpoint dibuang SEBELUM `recordSuccess()`. Urutannya yang
//     menutup celah dobel-tagih kuota.
//
// CARA MEMALSUKAN SISI PYTHON
// ---------------------------
// `ConverterChannel` adalah kelas statis dengan constructor PRIVAT, jadi
// tidak bisa di-subclass. Aksesnya sengaja ditembus lewat dua provider
// - `resumeSupportProvider` dan `checkpointListingProvider` - yang bisa
// di-override di sini. Kalau suatu saat tes butuh memanggil channel
// langsung, titik injeksi baru yang perlu ditambah, bukan subclass.

import 'dart:io';

import 'package:domark/core/platform_channel/converter_channel.dart';
import 'package:domark/core/providers.dart';
import 'package:domark/features/convert/application/checkpoint_service.dart';
import 'package:domark/features/convert/application/conversion_controller.dart';
import 'package:domark/features/convert/presentation/resume_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

ResumableJob _job({
  required String id,
  String format = 'pdf',
  double workMs = 4000,
  int elementIndex = 40,
  int elementTotal = 100,
}) => ResumableJob.fromJson(<String, dynamic>{
  'id': id,
  'format': format,
  'source_path': '/internal/$id.pdf',
  'source_name': '$id.pdf',
  'element_index': elementIndex,
  'element_total': elementTotal,
  'permille': elementIndex * 1000 ~/ elementTotal,
  'work_ms': workMs,
})!;

ResumePlan _plan(String id) => ResumePlan(
  jobId: id,
  sourceName: '$id.pdf',
  format: 'pdf',
  stage: 'parse',
  permille: 400,
  elementIndex: 40,
  elementTotal: 100,
  markdownSoFar: '',
  assets: const <String>[],
  updatedAt: DateTime(2026, 1, 1),
);

class _MemoryStore implements CheckpointStore {
  _MemoryStore(this.plans);

  final List<ResumePlan> plans;
  final List<String> removed = <String>[];

  @override
  Future<ResumePlan?> load(String jobId) async {
    for (final p in plans) {
      if (p.jobId == jobId) return p;
    }
    return null;
  }

  @override
  Future<void> save(ResumePlan plan) async {}

  @override
  Future<void> markFailed(String jobId) async {}

  @override
  Future<void> remove(String jobId) async {
    removed.add(jobId);
    plans.removeWhere((p) => p.jobId == jobId);
  }

  @override
  Future<List<ResumePlan>> listResumable() async => List.of(plans);

  @override
  Future<void> prune() async {}

  @override
  Future<int> pruneOrphanCheckpoints(Set<String> liveJobIds) async => 0;

  @override
  Future<int> capCheckpointsByDocument() async => 0;
}

/// Mempompa provider dengan override yang diberikan, lalu mengembalikan
/// container-nya supaya bisa dibaca di luar pohon widget.
///
/// PANGGIL SATU KALI PER `testWidgets`. Bukan sekadar soal kebersihan:
/// memompa `ProviderScope` kedua dengan tipe yang sama me-*reuse*
/// `State`-nya, sehingga container LAMA beserta override LAMA masih
/// hidup dan `containerOf` mengembalikan object yang sama persis
/// (`identical(c1, c2) == true`, terukur). Test kedua diam-diam akan
/// membaca jawaban dari override pertama dan gagal dengan pesan yang
/// menyesatkan.
///
/// [buildCard] menentukan apa yang benar-benar ada di pohon widget.
/// Kalau `false`, yang dipompa `SizedBox.shrink()` - provider-nya tetap
/// dibangun, tapi `ResumeSection` TIDAK. Dipakai untuk menguji daftar
/// murni tanpa widget.
///
/// Kalau `true`, yang dipompa `ResumeSection` sungguhan, supaya
/// `find.text(...)` benar-benar mencari di widget yang dibangun. Tanpa
/// ini, test widget jadi vakum: `findsNothing` hijau tanpa pernah
/// memeriksa apa pun.
Future<ProviderContainer> _pump(
  WidgetTester tester, {
  required List<ResumePlan> drift,
  required ResumeListing listing,
  Set<String> formats = const <String>{'pdf'},
  double minWorkMs = 50,
  bool buildCard = false,
  Future<void> Function(ResumableJob)? onLaunch,
  Future<void> Function(String checkpointId)? onDrop,
}) async {
  useTallTestSurface(tester, width: 420);
  final db = createTestDatabase();
  addTearDown(db.close);
  final store = _MemoryStore(drift);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWith((ref) async => db),
        checkpointStoreProvider.overrideWith((ref) async => store),
        resumeSupportProvider.overrideWith(
          (ref) async => ResumeSupport(formats: formats, minWorkMs: minWorkMs),
        ),
        checkpointListingProvider.overrideWith((ref) async => listing),
        if (onLaunch != null)
          resumeLauncherProvider.overrideWithValue(onLaunch),
        if (onDrop != null) checkpointDropProvider.overrideWithValue(onDrop),
      ],
      child: LocalizedTestApp(
        home: Scaffold(
          body: buildCard ? const ResumeSection() : const SizedBox.shrink(),
        ),
      ),
    ),
  );
  return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
}

ResumeListing _listing(List<ResumableJob> jobs) =>
    jobs.isEmpty ? const ResumeListingEmpty() : ResumeListingItems(jobs);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CheckpointRecorder benar-benar dipakai', () {
    test('tidak pernah null setelah controller dibangun', () async {
      // Uji paling penting di berkas ini. Dulu field `checkpointRecorder`
      // ada dan dipanggil di dua tempat, tapi tidak pernah di-assign -
      // jadi nilainya selalu null, semua jalur checkpoint berjalan tanpa
      // melakukan apa pun, dan tidak ada error apa pun yang muncul.
      final db = createTestDatabase();
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWith((ref) async => db),
          checkpointStoreProvider.overrideWith(
            (ref) async => DriftCheckpointStore(db),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(conversionControllerProvider.notifier);
      expect(
        controller.checkpointRecorder,
        isNotNull,
        reason: 'recorder wajib di-assign di build(), bukan hanya nullable',
      );
    });
  });

  group('resumableJobsProvider - dua syarat', () {
    testWidgets('Drift kosong + Python ada -> tidak tampil', (tester) async {
      // Python punya checkpoint tapi baris index tidak ada. Tanpa baris
      // tidak ada yang tahu file mana yang tidak selesai.
      final c = await _pump(
        tester,
        drift: const <ResumePlan>[],
        listing: _listing(<ResumableJob>[_job(id: 'a')]),
      );
      expect(await c.read(resumableJobsProvider.future), isEmpty);
    });

    testWidgets('Drift ada + Python ada -> tampil', (tester) async {
      final c = await _pump(
        tester,
        drift: <ResumePlan>[_plan('a')],
        listing: _listing(<ResumableJob>[_job(id: 'a')]),
      );
      final jobs = await c.read(resumableJobsProvider.future);
      expect(jobs, hasLength(1));
      expect(jobs.single.id, 'a');
    });

    testWidgets('Drift ada + Python hilang -> tidak tampil', (tester) async {
      // Kasus yang paling merusak kalau hanya satu syarat yang dipakai:
      // Drift punya baris, jadi syarat pertama terpenuhi, tapi payload
      // Python tidak ada. Kalau kartu tetap tampil, user menekan
      // "Lanjutkan" lalu tidak terjadi apa pun.
      final c = await _pump(
        tester,
        drift: <ResumePlan>[_plan('a')],
        listing: const ResumeListingEmpty(),
      );
      expect(
        await c.read(resumableJobsProvider.future),
        isEmpty,
        reason: 'baris Drift tanpa payload Python tidak boleh ditawarkan',
      );
    });

    testWidgets('id tidak cocok -> tidak tampil', (tester) async {
      // Drift punya 'a', Python punya 'b'. Dua-duanya nyata, tapi bukan
      // pekerjaan yang sama.
      final c = await _pump(
        tester,
        drift: <ResumePlan>[_plan('a')],
        listing: _listing(<ResumableJob>[_job(id: 'b')]),
      );
      expect(await c.read(resumableJobsProvider.future), isEmpty);
    });

    testWidgets('format tidak didukung -> tidak tampil', (tester) async {
      final c = await _pump(
        tester,
        drift: <ResumePlan>[_plan('a')],
        listing: _listing(<ResumableJob>[_job(id: 'a', format: 'xlsx')]),
      );
      expect(
        await c.read(resumableJobsProvider.future),
        isEmpty,
        reason: 'xlsx resume selalu lebih lambat dari mengulang sendiri',
      );
    });

    testWidgets('kerja di bawah ambang -> tidak tampil', (tester) async {
      final c = await _pump(
        tester,
        drift: <ResumePlan>[_plan('a')],
        listing: _listing(<ResumableJob>[_job(id: 'a', workMs: 10)]),
      );
      expect(await c.read(resumableJobsProvider.future), isEmpty);
    });

    testWidgets('channel tidak bisa dipercaya -> tidak tampil', (tester) async {
      final c = await _pump(
        tester,
        drift: <ResumePlan>[_plan('a')],
        listing: const ResumeListingUnavailable(),
      );
      expect(await c.read(resumableJobsProvider.future), isEmpty);
    });

    testWidgets('ambang: kerja jauh di atas ambang -> tampil', (tester) async {
      final c = await _pump(
        tester,
        drift: <ResumePlan>[_plan('a')],
        listing: _listing(<ResumableJob>[_job(id: 'a', workMs: 4000)]),
      );
      expect(
        await c.read(resumableJobsProvider.future),
        hasLength(1),
        reason: '4000 ms kerja jauh di atas ambang 50 ms',
      );
    });

    testWidgets('ambang: kerja di bawah ambang -> tidak tampil', (
      tester,
    ) async {
      // Sengaja test TERPISAH dari yang di atas, bukan satu test dengan
      // dua `_pump`. Alasannya teknis dan mudah terlewat: memompa
      // `ProviderScope` kedua dengan tipe yang sama ME-REUSE `State`-nya,
      // jadi container lama beserta override LAMA masih hidup dan
      // `containerOf` mengembalikan object yang sama persis.
      // Terbukti saat di-debug: `identical(c1, c2) == true`.
      //
      // Akibatnya pembacaan kedua mendapat jawaban dari override
      // pertama, dan test gagal dengan pesan yang menyesatkan - terlihat
      // seperti bug ambang, padahal filternya benar.
      //
      // Satu `_pump` per `testWidgets` adalah satu-satunya bentuk yang
      // tidak bergantung pada lifetimes container.
      final c = await _pump(
        tester,
        drift: <ResumePlan>[_plan('a')],
        listing: _listing(<ResumableJob>[_job(id: 'a', workMs: 10)]),
      );
      expect(
        await c.read(resumableJobsProvider.future),
        isEmpty,
        reason: '10 ms kerja di bawah ambang, walau persentasenya sama',
      );
    });
  });

  group('kartu Lanjutkan di Home', () {
    testWidgets('tidak ada apa-apa saat daftar kosong', (tester) async {
      // `buildCard: true` WAJIB. Tanpa itu yang dipompa `SizedBox`
      // kosong dan `find.text('Lanjutkan')` selalu nol - test-nya hijau
      // tanpa pernah memeriksa apa pun. Ini bentuk test vakum yang paling
      // mudah lolos tanpa disadari.
      await _pump(
        tester,
        drift: const <ResumePlan>[],
        listing: const ResumeListingEmpty(),
        buildCard: true,
      );
      await tester.pumpAndSettle();

      expect(
        find.byType(ResumeSection),
        findsOneWidget,
        reason: 'kartu harus benar-benar ada di pohon widget',
      );
      expect(find.text('Lanjutkan'), findsNothing);
      expect(find.text('Konversi belum selesai'), findsNothing);
    });

    testWidgets('kartu muncul saat kedua syarat terpenuhi', (tester) async {
      final launched = <String>[];
      await _pump(
        tester,
        drift: <ResumePlan>[_plan('a')],
        listing: _listing(<ResumableJob>[
          _job(id: 'a', elementIndex: 40, elementTotal: 100),
        ]),
        buildCard: true,
        onLaunch: (job) async => launched.add(job.id),
      );
      await tester.pumpAndSettle();

      expect(find.text('Konversi belum selesai'), findsOneWidget);
      // Nama file dan posisi harus muncul - itu yang membuat user tahu
      // apakah dia mau melanjutkan dokumen yang benar.
      expect(find.textContaining('a.pdf'), findsOneWidget);
      expect(find.textContaining('40 dari 100 halaman'), findsOneWidget);

      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      expect(launched, <String>['a']);
    });

    testWidgets('Drift ada tapi Python hilang -> kartu TIDAK muncul', (
      tester,
    ) async {
      // Kontrol negatif di level WIDGET, bukan cuma di level provider.
      //
      // Tes provider di atas sudah membuktikan daftar kosongnya benar.
      // Tes ini membuktikan daftar kosong itu SADAPNYA bikin widget
      // tidak tampil - kalau widget-nya_entah menaruh ReserveSection
      // di luar daftar, atau punya kondisi sendiri, provider yang benar
      // saja tidak cukup.
      //
      // Versi tanpa syarat kedua akan gagal di sini: `drift` berisi
      // baris, jadi daftar tetap terisi dan "Lanjutkan" muncul.
      await _pump(
        tester,
        drift: <ResumePlan>[_plan('a')],
        listing: const ResumeListingEmpty(),
        buildCard: true,
      );
      await tester.pumpAndSettle();

      expect(find.byType(ResumeSection), findsOneWidget);
      expect(
        find.text('Lanjutkan'),
        findsNothing,
        reason: 'baris Drift tanpa payload Python tidak boleh jadi tombol',
      );
      expect(find.text('Konversi belum selesai'), findsNothing);
    });

    testWidgets('Abaikan membuang kedua sisi, bukan hanya yang di Drift', (
      tester,
    ) async {
      // Kalau hanya baris SQLite yang dihapus, syarat pertama provider
      // tetap terpenuhi dan kartunya muncul lagi di build berikutnya -
      // padahal user sudah menekan "Abaikan". Bug yang hanya terlihat
      // setelah menutup dan membuka aplikasi.
      final dropped = <String>[];
      await _pump(
        tester,
        drift: <ResumePlan>[_plan('a')],
        listing: _listing(<ResumableJob>[_job(id: 'a')]),
        buildCard: true,
        onDrop: (id) async => dropped.add(id),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Abaikan'));
      await tester.pumpAndSettle();

      expect(dropped, <String>[
        'a',
      ], reason: 'folder checkpoint di Python juga harus dibuang');
      // Syarat pertama ikut hilang karena store ikut diubah, jadi
      // kartu tidak muncul lagi setelah build ulang.
      expect(find.text('Lanjutkan'), findsNothing);
    });
  });

  group('urutan pembuangan checkpoint', () {
    // Setiap blok sukses harus membuang checkpoint SEBELUM kuota
    // ditagih, dan diuji per blok - bukan sekali untuk seluruh file.
    //
    // Bentuk lama membandingkan kemunculan PERTAMA `finish()` dengan
    // kemunculan PERTAMA `recordSuccess()` di seluruh file. Itu salah
    // begitu ada dua call site: `finish()` kini hidup di dalam helper
    // `_dropCheckpoint()`, dan helper itu didefinisikan sebelum
    // `convert()`. Hasilnya tes melaporkan urutan terbalik padahal tiap
    // blok sudah benar.
    const targets = <String, String>{
      'convert': 'Future<bool> convert() async {',
      'resumeJob': 'Future<bool> resumeJob({',
    };

    test('setiap jalur sukses membuang checkpoint sebelum menagih kuota', () {
      final src = File(
        'lib/features/convert/application/convert_flow_controller.dart',
      ).readAsStringSync();

      // Batas blok = awal method target BERIKUTNYA. Tidak pakai regex
      // untuk menebak bentuk deklarasi Dart: `^  (?:Future|void|...) `
      // tidak pernah cocok dengan `  Future<bool> convert() async {`
      // karena pola itu menuntut spasi setelah "Future", sedangkan
      // kodenya `Future<bool>`. Akibatnya blok "convert" menelan dua
      // jalur sekaligus dan urutannya terlihat terbalik.
      final mulai = <String, int>{
        for (final e in targets.entries) e.key: src.indexOf(e.value),
      };
      for (final e in mulai.entries) {
        expect(
          e.value,
          greaterThan(-1),
          reason: '${e.key} tidak ada di berkas',
        );
      }

      var diperiksa = 0;
      for (final entry in targets.entries) {
        final dari = mulai[entry.key]!;

        // Akhir blok = awal method target lain yang terletak setelahnya.
        var sampai = src.length;
        for (final a in mulai.values) {
          if (a > dari && a < sampai) sampai = a;
        }
        // Komentar dibuang dulu. Blok `convert` memuat penjelasan
        // panjang yang menyebut `recordSuccess()` di dalam teks
        // komentar, dan pencarian pertama akan mendarat di sana - bukan
        // di pemanggilan sungguhan. Hasilnya urutan dilaporkan terbalik
        // padahal kodenya benar: kesalahan yang sama dengan test
        // vakum, hanya arahnya lain.
        final blok = _tanpaKomentar(src.substring(dari, sampai));

        final buang = blok.indexOf('await _dropCheckpoint();');
        final tagih = blok.indexOf('recordSuccess()');
        expect(
          buang,
          greaterThan(-1),
          reason: '${entry.key} tidak membuang checkpoint',
        );
        expect(
          tagih,
          greaterThan(-1),
          reason: '${entry.key} tidak menagih kuota',
        );
        expect(
          buang,
          lessThan(tagih),
          reason:
              '${entry.key}: checkpoint harus dibuang sebelum kuota '
              'ditagih, kalau tidak ada jendela dobel-tagih',
        );
        diperiksa++;
      }
      expect(
        diperiksa,
        targets.length,
        reason: 'semua jalur sukses harus ikut diperiksa',
      );
    });

    test('helper pembuangan tidak pernah melempar ke jalur sukses', () {
      // `finish()` menulis ke database. Kalau helper-nya melempar, dan
      // pemanggilnya ada di jalur sukses, dokumen yang sudah jadi ikut
      // dianggap gagal. Jadi helper wajib dibungkus try/catch.
      final src = File(
        'lib/features/convert/application/convert_flow_controller.dart',
      ).readAsStringSync();
      final helper = src.substring(
        src.indexOf('Future<void> _dropCheckpoint()'),
      );
      expect(helper, contains('try {'));
      expect(helper, contains('catch'));
    });
  });
}

/// Buang komentar baris dan blok dari potongan Dart.
///
/// Dipakai oleh tes yang membaca sumber sebagai teks. Kode yang
/// commenting soal urutannya sendiri akan menyesatkan pencarian naif.
String _tanpaKomentar(String sumber) {
  final tanpaBlok = sumber.replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), ' ');
  return tanpaBlok
      .split('\n')
      .map((baris) {
        // Menjaga agar string yang berisi `//` tidak ikut terpotong.
        final dalamKutip = RegExp(r'''("([^"\\]|\\.)*"|'([^'\\]|\\.)*')''');
        var hasil = '';
        var i = 0;
        while (i < baris.length) {
          if (baris.startsWith('//', i)) break;
          if (baris[i] == '"' || baris[i] == "'") {
            final m = dalamKutip.matchAsPrefix(baris, i);
            final cocok = m?.group(0);
            if (cocok != null) {
              hasil += cocok;
              i += m!.end;
              continue;
            }
          }
          hasil += baris[i];
          i++;
        }
        return hasil;
      })
      .join('\n');
}
