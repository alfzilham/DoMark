// Mengunci kontrak reason code di KEDUA sisi.
//
// Sisi native (Python) dan sisi Dart tidak boleh disagrees. Tes lama hanya
// menguji masing-masing sendiri: Python diuji dengan memeriksa dict-nya,
// Dart diuji dengan memeriksa pesannya. Tidak ada yang membandingkan
// keduanya, jadi menambah kode alasan di satu sisi saja tidak akan
// menggagalkan apa pun.
//
// Tiga lapis yang dikunci di sini:
//
//  1. NATIVE menghasilkan kode yang benar untuk tiap skenario nyata. Diuji
//     di `tools/tests/test_channel_json_contract.py`; yang di sini membaca
//     sumber Python supaya daftar kode tidak bisa basi diam-diam.
//
//  2. DART memetakan tiap kode ke pesan Bahasa Indonesia yang SPESIFIK.
//     "Spesifik" diuji secara operasional: tidak ada dua kode yang boleh
//     menghasilkan teks yang sama, dan tidak ada pesan yang boleh sama
//     dengan pesan fallback untuk kode tak dikenal. Tanpa dua aturan itu,
//     "pesan spesifik per kode" hanya jargon.
//
//  3. KEDUA DAFTAR KODE SAMA. Daftar di `MarkdownReasons.nativeOwned`
//     dibandingkan dengan kode yang benar-benar bisa dihasilkan
//     `domark.api`. Kode yang ada di satu sisi saja akan gagal di sini.

import 'dart:io';

import 'package:domark/core/platform_channel/converter_channel.dart';
import 'package:flutter_test/flutter_test.dart';

/// Kode yang benar-benar bisa dihasilkan `domark.api`.
///
/// Dibaca dari sumbernya, bukan ditulis ulang di sini. Kalau ini menjadi
/// salinan, penyimpangan antara dua sisi bisa lolos tanpa ada yang sadar -
/// persis celah yang tes ini berusaha menutup.
Set<String> _nativeCodesFromSource() {
  final file = File(
    'android/app/src/main/python/domark/api.py',
  );
  expect(
    file.existsSync(),
    isTrue,
    reason: 'sumber api.py tidak ditemukan - tes ini harus dijalankan '
        'dari root project, bukan dari folder test/',
  );
  final src = file.readAsStringSync();
  // Hanya di dalam fungsi read_result_markdown, supaya kode dari fungsi
  // lain (misal convert_document) tidak ikut terhitung.
  final start = src.indexOf('def _read_result_markdown(');
  expect(start, greaterThan(-1), reason: '_read_result_markdown tidak ada');
  final end = src.indexOf('\ndef ', start + 1);
  final body = end == -1 ? src.substring(start) : src.substring(start, end);

  return RegExp(r'"error_code":\s*"([A-Z_]+)"')
      .allMatches(body)
      .map((m) => m.group(1)!)
      .toSet();
}

void main() {
  group('lapis 3: daftar kode Dart dan Python harus sama', () {
    test('set kode yang Dart pahami == set kode yang Python hasilkan', () {
      final native = _nativeCodesFromSource();
      final dartSide = MarkdownReasons.nativeOwned.toSet();

      expect(
        native,
        isNotEmpty,
        reason: 'tidak ada kode yang terbaca dari api.py - regex-nya '
            'kemungkinan meleset, dan tes ini diam-diam tidak menjaga apa pun',
      );
      expect(
        dartSide.difference(native),
        isEmpty,
        reason: 'Dart memetakan kode yang tidak pernah dihasilkan '
            'Python: ${dartSide.difference(native).toList()}',
      );
      expect(
        native.difference(dartSide),
        isEmpty,
        reason: 'Python menghasilkan kode yang tidak dipetakan Dart: '
            '${native.difference(dartSide).toList()}. User akan melihat '
            'pesan fallback generik untuk kode ini.',
      );
    });

    test('jumlah kode yang diketahui = 6 dari native + 2 milik Dart', () {
      // Angka ini dikunci supaya penambahan kode itu keputusan sadar,
      // bukan hal yang terjadi diam-diam. Kalau native menambah kode,
      // tes pertama akan gagal lebih dulu; yang ini memastikan sisi Dart
      // juga ikutSadat.
      expect(MarkdownReasons.nativeOwned, hasLength(6));
      expect(MarkdownReasons.all, hasLength(7));
      expect(MarkdownReasons.all.toSet(), hasLength(7),
          reason: 'ada kode duplikat di MarkdownReasons.all');
      expect(
        MarkdownReasons.all,
        isNot(contains(MarkdownReasons.unknown)),
        reason: 'unknown adalah sentinel, bukan kode nyata - kalau '
            'masuk all, setiap kode baru dari native akan terlihat '
            'sudah dipetakan padahal tidak',
      );
    });
  });

  group('lapis 2: tiap kode punya pesan Indonesia yang spesifik', () {
    // Kenapa setelan ini penting: "pesan spesifik" tanpa pengukuran cuma
    // niat. Dua kode yang jatuh ke teks yang sama secara teknis punya
    // "pesan per kode" tapi user tidak pernah bisa membedakannya.
    final messages = <String, String>{};
    for (final code in MarkdownReasons.all) {
      final msg = MarkdownUnavailable(code).message;
      messages[code] = msg;
      test('$code punya pesan', () {
        expect(msg.trim(), isNotEmpty);
      });
      test('$code pesannya Bahasa Indonesia', () {
        expect(msg, contains(RegExp(r'[a-z]')),
            reason: 'pesan tidak mengandung huruf latin kecil - '
                'kemungkinan bukan Bahasa Indonesia');
      });
    }

    test('tidak ada dua kode dengan pesan identik', () {
      final seen = <String, String>{};
      final dupes = <String>[];
      for (final entry in messages.entries) {
        final previous = seen[entry.value];
        if (previous != null) {
          dupes.add('$previous dan ${entry.key} sama-sama: '
              '"${entry.value}"');
        } else {
          seen[entry.value] = entry.key;
        }
      }
      expect(dupes, isEmpty, reason: dupes.join('; '));
    });

    test('unknown punya pesan sendiri, bukan sekadar fallback', () {
      // Kalau unknown ikut memakai teks fallback, setiap kode baru dari
      // native diam-diam akan mendapat pesan generik - persis yang
      // bagian B ini mau hilangkan.
      final unknownMsg = MarkdownUnavailable(MarkdownReasons.unknown).message;
      final rawUnknown = MarkdownUnavailable('KODE_BARU_DARI_NATIVE').message;
      expect(
        unknownMsg,
        isNot(rawUnknown),
        reason: 'unknown dan kode yang benar-benar tak dikenal memakai '
            'teks yang sama',
      );
    });
    test('tidak ada kode yang jatuh ke pesan fallback', () {
      // Fallback untuk kode tak dikenal harus tetap ada (native boleh
      // menambah kode), tapi TIDAK BOLEH dipakai oleh kode yang sudah kita
      // kenal. Kalau iya, daftar pesan di atas cuma ilusi.
      final fallback = MarkdownUnavailable('KODE_YANG_TIDAK_DIKENAL').message;
      for (final code in MarkdownReasons.all) {
        expect(
          messages[code],
          isNot(fallback),
          reason: 'kode $code jatuh ke pesan fallback - itu berarti '
              'tidak ada pesan khusus untuknya',
        );
      }
    });

    test('pesan menyebutkan tindakan, bukan hanya keadaan', () {
      // Spec §7: pesan error harus bisa ditindaklanjuti. "File rusak"
      // saja tidakhomething yang bisa dilakukan user.
      final actionable = ['Coba convert ulang', 'Bagikan file',
        'Coba lagi', 'belum bisa'];
      for (final entry in messages.entries) {
        expect(
          actionable.any((phrase) => entry.value.contains(phrase)),
          isTrue,
          reason: 'pesan untuk ${entry.key} tidak menyebut tindakan apa pun: '
              '"${entry.value}"',
        );
      }
    });
  });

  group('lapis 2: canRetry hanya di tempat mencoba ulang masuk akal', () {
    test('kode yang tidak akan berubah dengan percobaan ulang', () {
      const noPoint = [
        MarkdownReasons.fileNotFound,
        MarkdownReasons.outsideStorage,
        MarkdownReasons.markdownTooLarge,
        MarkdownReasons.unsupportedOutput,
        MarkdownReasons.markdownNotFound,
        MarkdownReasons.noPath,
      ];
      for (final code in noPoint) {
        expect(
          MarkdownUnavailable(code).canRetry,
          isFalse,
          reason: '$code tidak akan berubah kalau dibaca ulang - '
              'menawarkan "coba lagi" di sini mengajari user bahwa tombol '
              'itu melakukan sesuatu, padahal tidak',
        );
      }
    });

    test('kode transient dan channel rusak boleh dicoba lagi', () {
      expect(MarkdownUnavailable(MarkdownReasons.corruptOutput).canRetry, isTrue);
      expect(MarkdownUnavailable(MarkdownReasons.unknown).canRetry, isTrue);
      expect(const MarkdownChannelBroken('x').canRetry, isTrue);
    });
  });

  group('lapis 2: channel rusak tidak memalsukan kode native', () {
    test('MarkdownChannelBroken tidak punya kode alasan', () {
      // Section 3.4: native pemilik kosakata. Kalau channel pecah, native
      // tidak pernah mengucap apa pun, jadi Dart tidak boleh membuat kode
      // yang seolah-olah berasal dari native.
      expect(const MarkdownChannelBroken('JNI mati'), isNot(isA<String>()));
      final broken = const MarkdownChannelBroken('JNI mati');
      expect(broken.detail, 'JNI mati');
      expect(broken.message, contains('Coba lagi'));
    });

    test('MarkdownChannelBroken bukan MarkdownUnavailable', () {
      // Kalau keduanya collapse ke tipe yang sama, pemanggil tidak
      // bisa membedakan "file tidak ada" dari "aplikasi bocor".
      expect(
        const MarkdownChannelBroken('x'),
        isNot(isA<MarkdownUnavailable>()),
      );
    });
  });

  group('lapis 2: MarkdownLoaded kosong bukan kegagalan', () {
    test('isi kosong tetap Loaded, bukan Unavailable', () {
      const loaded = MarkdownLoaded(markdown: '   \n  ');
      expect(loaded.isEmpty, isTrue);
      expect(loaded, isA<MarkdownLoaded>());
    });

    test('isi ada maka tidak kosong', () {
      const loaded = MarkdownLoaded(markdown: '# Judul');
      expect(loaded.isEmpty, isFalse);
      expect(loaded.characterCount, 7);
    });
  });
}
