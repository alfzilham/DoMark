// Dua lapis pemulihan untuk native call yang timeout.
//
// LAPISAN 1 - retry berbatas. Timeout bukan jawaban final: Chaquopy cold
// start yang lambat tapi tidak menggantung akan menjawab setelah batasnya,
// dan effort itu terbuang. Retry memakai retry BERBATAS, karena Chaquopy
// yang benar-benar mati tidak akan pernah menjawab dan loop tanpa batas
// hanya mengubah hang menjadi pembakaran CPU.
//
// LAPISAN 2 - auto-invalidate saat kembali dari background.
//
// TEMUAN YANG MEMBUAT LAPISAN 2 WAJIB ADA
// ---------------------------------------
// Riverpod 3.4.3 memperlakukan `TimeoutException` KHUSUS. Provider
// `FutureProvider` yang future-nya gagal dengan `TimeoutException` TIDAK
// pernah bergerak ke `AsyncError`. Ia MACET di `AsyncLoading` dengan
// error menempel di dalamnya, selamanya.
//
// Terukur di sini, bukan diasumsikan:
//
//   StateError      -> [AsyncLoading, AsyncError]    <- normal
//   dependent-nya    -> [AsyncLoading, AsyncError]    <- normal
//   TimeoutException -> [AsyncLoading, AsyncLoading]  <- MACET
//   .timeout() reject-> [AsyncLoading, AsyncLoading]  <- MACET
//
// Ini persis gejala yang dilaporkan: kartu "Lanjutkan" tidak muncul, dan
// tidak ada error yang terlihat - karena memang tidak ada error, hanya
// loading yang tidak pernah selesai. `AsyncValue.isLoading == true` selama
// selamanya, jadi `resumeStuckAfter` melaporkannya sebagai "macet", dan
// itu satu-satunya petunjuk yang pernah sampai ke logcat.
//
// Efeknya untuk retry: exhaustion yang melempar `TimeoutException` membuat
// `resumeSupportProvider` macet, jadi tanpa invalidate kedua syarat itu
// tidak akan pernah terpenuhi lagi di sesi ini. Test di bawah mengukur
// bahwa 'invalidate' benar-benar memulihkannya, bukan hanya harapan.

import 'dart:async';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/core/platform_channel/converter_channel.dart';
import 'package:domark/core/platform_channel/native_call_retry.dart';
import 'package:domark/core/providers.dart';
import 'package:domark/features/convert/application/checkpoint_service.dart';
import 'package:domark/features/convert/presentation/resume_foreground_refresh.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Jam palsu: mencatat durasi yang diminta, tidak pernah benar-benar
/// menunggu.
///
/// [budget] adalah pengaman terhadap retry tak terbatas. Kalau ada loop yang
/// tidak berhenti, test gagal dengan pesan yang jelas di percobaan ke-
/// [budget] - bukan hang sampai test timeout. Itu pembeda antara "test
/// membuktikan retry terbatas" dan "test kebetulan selesai".
class FakeClock {
  FakeClock({this.budget = 12});

  final int budget;
  final List<Duration> sleeps = [];

  Future<void> sleep(Duration d) async {
    if (sleeps.length >= budget) {
      throw StateError(
        'jam palsu kehabisan budget setelah ${sleeps.length} kali menunggu - '
        'retry-nya tidak berhenti, dan itu justru hal yang harus diuji '
        'bahwa TIDAK terjadi',
      );
    }
    sleeps.add(d);
  }

  int get backoffCount => sleeps.length;
  Duration get totalBackoff =>
      sleeps.fold(Duration.zero, (a, b) => a + b);
}

/// Widget yang membawa mixin produksi, sama seperti `ResumeSection`.
///
/// Dipisah supaya test ini tidak perlu memompa seluruh Home, tapi tetap
/// melalui observer sungguhan yang didaftarkan ke `WidgetsBinding` - yang
/// tidak bisa dijangkau kalau test memanggil `invalidate` secara langsung.
class _HostResmi extends ConsumerStatefulWidget {
  const _HostResmi();

  @override
  ConsumerState<_HostResmi> createState() => _HostResmiState();
}

class _HostResmiState extends ConsumerState<_HostResmi>
    with ResumeForegroundRefresh {
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

void main() {
  group('lapisan 1: timeout dapat retry BERBATAS', () {
    test('timeout lalu BERHASIL -> DATA, bukan error', () async {
      final jam = FakeClock();
      var percobaan = 0;

      // Dua timeout lalu satu jawaban. Persis keadaan Chaquopy yang cold
      // start lambat: panggilan pertama dibuang, panggilan berikutnya
      // dijawab karena interpreter sudah dimuat.
      final hasil = await withTimeoutRetry<String>(
        call: () async {
          percobaan++;
          if (percobaan < 3) {
            throw TimeoutException('simulasi cold start', Duration.zero);
          }
          return 'formats: pdf';
        },
        timeout: const Duration(milliseconds: 50),
        backoff: const Duration(milliseconds: 400),
        sleep: jam.sleep,
      );

      expect(
        hasil,
        'formats: pdf',
        reason: 'retry yang berhasil harus mengembalikan DATA. Kalau ini '
            'melempar, timeout masih diperlakukan sebagai jawaban final, '
            'dan itu bentuk kegagalan yang asli.',
      );
      expect(percobaan, 3, reason: 'dua timeout lalu satu keberhasilan');
      expect(
        jam.backoffCount,
        2,
        reason: 'jeda hanya terjadi ANTAR percobaan yang gagal, tidak '
            'setelah yang berhasil',
      );
    });

    test('jumlah percobaan TERBATAS, exhaustion jadi error TERLIHAT',
        () async {
      final jam = FakeClock();
      final log = <String>[];
      var percobaan = 0;

      Object? ditangkap;
      try {
        await withTimeoutRetry<String>(
          call: () async {
            percobaan++;
            throw TimeoutException(
              'tidak akan pernah menjawab',
              const Duration(milliseconds: 50),
            );
          },
          timeout: const Duration(milliseconds: 50),
          maxAttempts: 3,
          backoff: const Duration(milliseconds: 400),
          sleep: jam.sleep,
          onLog: log.add,
        );
      } catch (e) {
        ditangkap = e;
      }

      // INI yang membuat test ini bukan bukti vakum. Retry tak terbatas
      // juga akan "berhasil" setiap kali satu percobaan akhirnya berhasil;
      // yang membedakan adalah jumlah percobaannya.
      expect(
        percobaan,
        3,
        reason: 'harus persis 3 percobaan. Lebih sedikit berarti retry tidak '
            'jalan sama sekali. Lebih banyak berarti retry tidak berbatas, '
            'dan Chaquopy yang benar-benar mati akan membakar CPU tanpa '
            'pernah selesai.',
      );
      expect(jam.backoffCount, 2, reason: 'jeda = percobaan - 1');
      expect(
        jam.totalBackoff,
        const Duration(milliseconds: 800),
        reason: '2 x 400 ms. Angka ini yang menentukan total menunggu dan '
            'jadi bagian dari apa yang user-Alami.',
      );

      expect(
        ditangkap,
        isA<TimeoutException>(),
        reason: 'exhaustion harus jadi error yang bisa ditangkap',
      );
      expect(
        '$ditangkap',
        contains('3 percobaan'),
        reason: 'pesan harus menyebut jumlah percobaannya, supaya angka yang '
            'muncul di logcat bisa dibaca dan bukan hanya "gagal"',
      );
      expect(log, isNotEmpty, reason: 'exhaustion wajib dilaporkan');
      expect(
        log.where((l) => l.contains('retry habis')),
        hasLength(1),
        reason: 'pelaporan exhaustion tepat satu kali, di akhir. Kalau lebih, '
            'logcat terisi spam dan sinyal aslinya hilang.',
      );
    });

    test('kegagalan BUKAN timeout tidak dicoba ulang', () async {
      // Ini yang membedakan retry dari loop bodoh. PlatformException tidak
      // akan berubah kalau kita menunggu 400 ms lebih lama, dan mencobanya
      // berulang hanya membuang waktu serta menutup pesan aslinya.
      final jam = FakeClock();
      var percobaan = 0;

      await expectLater(
        withTimeoutRetry<String>(
          call: () async {
            percobaan++;
            throw PlatformException(code: 'PYTHON_REJECTED');
          },
          timeout: const Duration(milliseconds: 50),
          maxAttempts: 3,
          sleep: jam.sleep,
        ),
        throwsA(isA<PlatformException>()),
      );

      expect(percobaan, 1,
          reason: 'hanya satu percobaan - kesalahan non-timeout final sejak awal');
      expect(jam.backoffCount, 0, reason: 'tidak ada jeda, tidak ada retry');
    });

    test('angka batasnya diikat test, dan worst case bisa disebut', () {
      expect(kNativeCallTimeout, const Duration(seconds: 10));
      expect(kNativeCallMaxAttempts, 3);
      expect(kNativeCallBackoff, const Duration(milliseconds: 400));

      // 3 x 10 detik + 2 x 400 ms = 30,8 detik. Ini yang dilihat user kalau
      // Chaquopy benar-benar mati: 30,8 detik lalu kartu tidak muncul, dan
      // lapis 2 yang memulihkannya.
      final total = kNativeCallTimeout * kNativeCallMaxAttempts +
          kNativeCallBackoff * (kNativeCallMaxAttempts - 1);
      expect(
        total,
        const Duration(seconds: 30, milliseconds: 800),
        reason: 'worst case harus bisa disebut angkanya',
      );
    });

    test('resumeSupport() benar-benar mengulang pemanggilan channel',
        () async {
      // Menguji yang dipanggil produksi, bukan hanya helper-nya. Kalau
      // resumeSupport() punya jalur timeout sendiri, test helper di atas
      // tidak berarti apa-apa untuk jalur yang dipakai Home.
      TestWidgetsFlutterBinding.ensureInitialized();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const channel = MethodChannel('com.domark/converter');
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      final jam = FakeClock();
      var dipanggil = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        dipanggil++;
        // Tidak pernah menjawab: perlakuan TimeoutException terjadi di sisi
        // pemanggil, sama seperti native yang hang.
        return Completer<String?>().future;
      });

      await expectLater(
        ConverterChannel.resumeSupport(
          timeout: const Duration(milliseconds: 50),
          maxAttempts: 3,
          backoff: const Duration(milliseconds: 400),
          sleep: jam.sleep,
        ),
        throwsA(isA<TimeoutException>()),
      );

      expect(
        dipanggil,
        3,
        reason: 'resumeSupport() harus mengulang pemanggilan channel, bukan '
            'hanya retry di lapisan atas yang tidak dipakai',
      );
      expect(jam.backoffCount, 2);
    });

    test('resumeSupport() yang timeout lalu dijawab -> DATA', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const channel = MethodChannel('com.domark/converter');
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      final jam = FakeClock();
      var dipanggil = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        dipanggil++;
        if (dipanggil < 2) return Completer<String?>().future;
        return '{"formats": ["pdf", "pptx"], "min_work_ms": 50.0}';
      });

      final support = await ConverterChannel.resumeSupport(
        timeout: const Duration(milliseconds: 50),
        maxAttempts: 3,
        backoff: const Duration(milliseconds: 400),
        sleep: jam.sleep,
      );

      expect(
        support.unknown,
        isFalse,
        reason: 'retry yang berhasil harus mengembalikan support yang '
            'terbaca. `unknown` berarti "tidak ada yang bisa dilanjutkan", '
            'dan itu bentuk kegagalan yang paling merusak kepercayaan.',
      );
      expect(support.formats, {'pdf', 'pptx'});
      expect(dipanggil, 2);
    });
  });

  group('lapisan 2: kembali dari background meng-invalidate daftar resume', () {
    test('hanya state resumed yang memicu', () {
      // paused, inactive, dan hidden terjadi juga saat notifikasi masuk atau
      // panel sistem menutup. Invalidate di sana membuang panggilan native
      // untuk hal yang bukan masalah, dan di Home itu berarti kedipan.
      var dipicu = 0;
      final observer = ForegroundRefreshObserver(() => dipicu++);

      observer.didChangeAppLifecycleState(AppLifecycleState.detached);
      observer.didChangeAppLifecycleState(AppLifecycleState.inactive);
      observer.didChangeAppLifecycleState(AppLifecycleState.paused);
      observer.didChangeAppLifecycleState(AppLifecycleState.hidden);
      expect(dipicu, 0, reason: 'empat state ini bukan "user kembali"');

      observer.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(dipicu, 1);
    });

    testWidgets('provider yang MACET di AsyncLoading pulih setelah invalidate',
        (tester) async {
      TestWidgetsFlutterBinding.ensureInitialized();

      // Keadaan produksi yang nyata: resumeSupportProvider gagal dengan
      // TimeoutException, jadi Riverpod meninggalkannya MACET di
      // AsyncLoading dengan error menempel - bukan AsyncError.
      var evaluasi = 0;
      var masihGagal = true;
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final store = DriftCheckpointStore(db);
      await store.save(
        ResumePlan(
          jobId: 'j-1',
          sourceName: 'resume_proof_tables.pdf',
          format: 'pdf',
          stage: 'parse',
          permille: 250,
          elementIndex: 12,
          elementTotal: 48,
          markdownSoFar: '# sebagian',
          assets: const [],
          updatedAt: DateTime.utc(2026, 10, 2, 15, 44),
          sourceSize: 646461,
        ),
      );

      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWith((ref) async => db),
          checkpointStoreProvider.overrideWith((ref) async => store),
          checkpointListingProvider.overrideWith(
            (ref) async => const ResumeListingEmpty(),
          ),
          resumeSupportProvider.overrideWith((ref) async {
            evaluasi++;
            if (masihGagal) {
              throw TimeoutException(
                'simulasi cold start yang kehabisan retry',
                const Duration(seconds: 10),
              );
            }
            return const ResumeSupport(formats: {'pdf'}, minWorkMs: 50);
          }),
        ],
      );
      addTearDown(container.dispose);

      final dicatat = <String>[];
      container.listen<AsyncValue<ResumeSupport>>(
        resumeSupportProvider,
        (prev, next) => dicatat.add(next.runtimeType.toString()),
        fireImmediately: true,
      );

      // Widget pembawa mixin produksi, persis seperti `ResumeSection`.
      // Arahkan state ke `paused` dulu supaya transisi ke `resumed` di
      // bawah benar-benar terjadi, dan bukan no-op karena state-nya
      // memang sudah `resumed`.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const _HostResmi(),
        ),
      );
      tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.paused,
      );
      await tester.pump();

      // Biarkan provider sempat dievaluasi sampai macet.
      await tester.pump(const Duration(milliseconds: 50));

      final macet = container.read(resumeSupportProvider);
      expect(
        macet.hasError,
        isTrue,
        reason: 'error harus menempel di state - itu yang membuat keadaan ini '
            'berbeda dari "memang tidak ada yang bisa dilanjutkan"',
      );
      expect(
        macet.isLoading,
        isTrue,
        reason: 'Riverpod 3.4.3 TIDAK pernah memindahkan TimeoutException ke '
            'AsyncError. Provider MACET di AsyncLoading. Kalau ini '
            'berubah jadi isLoading false, temuannya berubah dan '
            'harus ditulis ulang.',
      );
      final evaluasinyaSaatMacet = evaluasi;
      expect(evaluasinyaSaatMacet, 1, reason: 'satu kali evaluasi, lalu macet');

      // Kembali dari background: Chaquopy sudah hangat sekarang.
      //
      // RANTAI YANG DIPAKAI DISINI ADALAH RANTAI PRODUKSI, bukan
      // `container.invalidate(...)` langsung. Urutannya: WidgetsBinding
      // memanggil observer yang didaftarkan mixin -> mixin mengecek state
      // -> `invalidateResumeOnForeground` meng-invalidate ketiga provider.
      //
      // Ini bukan sekadar gaya. Versi pertama test ini memanggil
      // `container.invalidate` langsung, dan kontrol negatif TIDAK
      // menangkapnya - artinya test itu menguji `invalidate`, bukan kode
      // yang memanggilnya. Persis kelas bug yang biasa kita temui di test
      // Home listener.
      masihGagal = false;
      tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      );
      await tester.pump(const Duration(milliseconds: 50));

      final sesudah = container.read(resumeSupportProvider);
      expect(
        evaluasinyaSaatMacet,
        1,
        reason: 'sebelum invalidate harus tetap macet - kalau tidak, test ini '
            'tidak membuktikan apa-apa',
      );
      expect(
        sesudah.isLoading,
        isFalse,
        reason: 'invalidate harus mengeluarkan provider dari keadaan macet',
      );
      expect(
        sesudah.hasError,
        isFalse,
        reason: 'dan errornya harus hilang, karena Chaquopy sudah hangat',
      );
      expect(
        sesudah.value?.formats,
        {'pdf'},
        reason: 'hasil akhirnya harus DATA yang terbaca',
      );
      expect(
        evaluasi,
        2,
        reason: 'provider harus benar-benar dievaluasi ulang, bukan hanya '
            'dibaca ulang dari cache. Angka ini yang membuktikan invalidate '
            'bekerja dan bukan no-op.',
      );
    });
  });
}
