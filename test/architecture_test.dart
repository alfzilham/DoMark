// Pemeriksa arah dependensi MVC (ADR-002, ARCHITECTURE.md section 6).
//
// Arah impor satu arah: views -> controllers -> services -> models.
// Tes ini gagal bila ada impor yang membalik arah itu.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _layers = ['models', 'services', 'controllers', 'views'];

/// Layer yang boleh diimpor oleh tiap layer (selain dirinya sendiri).
const _allowed = <String, Set<String>>{
  'models': {},
  'services': {'models'},
  'controllers': {'models', 'services'},
  'views': {'models', 'services', 'controllers'},
};

/// Impor views -> services yang sudah ada sebelum pemeriksa ini dibuat.
/// ARCHITECTURE.md menghendaki views memakai controllers; daftar ini hanya
/// boleh menyusut. File baru tidak boleh ditambahkan ke sini.
const _viewsServicesBaseline = <String>{
  'lib/views/convert/confirm_convert_page.dart',
  'lib/views/convert/convert_page.dart',
  'lib/views/convert/convert_result_page.dart',
  'lib/views/convert/resume_foreground_refresh.dart',
  'lib/views/convert/resume_section.dart',
  'lib/views/editor/markdown_editor_page.dart',
  'lib/views/history/history_detail_page.dart',
  'lib/views/preview/preview_page.dart',
  'lib/views/settings/settings_page.dart',
};

final _importRe = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

Iterable<File> _dartFiles(String layer) => Directory('lib/$layer')
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'));

String _norm(String p) => p.replaceAll('\\', '/');

void main() {
  test('lib/ tidak memakai impor relatif atau export antar layer', () {
    final bad = <String>[];
    for (final layer in _layers) {
      for (final f in _dartFiles(layer)) {
        for (final m in _importRe.allMatches(f.readAsStringSync())) {
          final uri = m.group(1)!;
          if (!uri.startsWith('package:') && !uri.startsWith('dart:')) {
            bad.add('${_norm(f.path)} -> $uri');
          }
        }
      }
    }
    expect(bad, isEmpty, reason: 'Pakai package:domark/... : $bad');
  });

  test('arah dependensi views -> controllers -> services -> models', () {
    final violations = <String>[];
    final viewsToServices = <String>{};
    for (final layer in _layers) {
      for (final f in _dartFiles(layer)) {
        final path = _norm(f.path);
        for (final m in _importRe.allMatches(f.readAsStringSync())) {
          final uri = m.group(1)!;
          final hit = RegExp(r'^package:domark/(\w+)/').firstMatch(uri);
          if (hit == null) continue;
          final target = hit.group(1)!;
          if (!_layers.contains(target) || target == layer) continue;
          if (!_allowed[layer]!.contains(target)) {
            violations.add('$path ($layer) -> $uri');
          } else if (layer == 'views' && target == 'services') {
            viewsToServices.add(path);
          }
        }
      }
    }
    expect(violations, isEmpty, reason: 'Impor terbalik: $violations');
    final fresh = viewsToServices.difference(_viewsServicesBaseline);
    expect(
      fresh,
      isEmpty,
      reason: 'View baru mengimpor services langsung; lewatkan controllers: '
          '$fresh',
    );
  });

  test('main.dart dan app.dart hanya di akar lib/', () {
    for (final f in ['lib/main.dart', 'lib/app.dart']) {
      expect(File(f).existsSync(), isTrue, reason: f);
    }
    for (final layer in _layers) {
      expect(
        _dartFiles(layer).where((f) {
          final n = _norm(f.path);
          return n.endsWith('/main.dart') || n.endsWith('/app.dart');
        }),
        isEmpty,
      );
    }
  });
}
