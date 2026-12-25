/// Angka harian konversi di perangkat: karakter, jumlah file, dan format.
/// Tidak pernah berisi nama file atau isi dokumen.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:domark/models/activity_day.dart';

class ActivityStore {
  ActivityStore({Future<Directory> Function()? folder})
    : _folder = folder ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _folder;

  Future<File> _file() async =>
      File(p.join((await _folder()).path, 'activity.json'));

  Future<List<ActivityDay>> read() async {
    try {
      final file = await _file();
      if (!file.existsSync()) return [];
      return [
        for (final item in jsonDecode(await file.readAsString()) as List)
          ActivityDay.fromJson(item as Map<String, dynamic>),
      ]..sort((a, b) => a.day.compareTo(b.day));
    } on Exception {
      return [];
    }
  }

  Future<void> record({
    required String format,
    required int chars,
    DateTime? at,
  }) async {
    final day = ActivityDay.keyOf(at ?? DateTime.now());
    final days = {for (final d in await read()) d.day: d};
    final current = days[day] ?? ActivityDay(day: day);
    days[day] = ActivityDay(
      day: day,
      chars: current.chars + chars,
      files: current.files + 1,
      formats: {
        ...current.formats,
        format: (current.formats[format] ?? 0) + 1,
      },
    );
    final kept = days.values.toList()..sort((a, b) => a.day.compareTo(b.day));
    final file = await _file();
    await file.parent.create(recursive: true);
    await file.writeAsString(
      jsonEncode([
        for (final d in kept.skip(kept.length > 400 ? kept.length - 400 : 0))
          d.toJson(),
      ]),
    );
  }
}
