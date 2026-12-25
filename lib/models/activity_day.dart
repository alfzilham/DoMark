/// Aktivitas satu hari (angka saja).
class ActivityDay {
  const ActivityDay({
    required this.day,
    this.chars = 0,
    this.files = 0,
    this.formats = const {},
  });

  factory ActivityDay.fromJson(Map<String, dynamic> json) => ActivityDay(
    day: json['day'] as String,
    chars: (json['chars'] as num?)?.toInt() ?? 0,
    files: (json['files'] as num?)?.toInt() ?? 0,
    formats: {
      for (final e in (json['formats'] as Map? ?? const {}).entries)
        '${e.key}': (e.value as num).toInt(),
    },
  );

  /// `YYYY-MM-DD` menurut jam perangkat.
  final String day;
  final int chars;
  final int files;
  final Map<String, int> formats;

  static String keyOf(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-'
      '${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
    'day': day,
    'chars': chars,
    'files': files,
    'formats': formats,
  };
}

/// Jumlah hari berturut-turut sampai [today] (atau kemarin) yang ada konversi.
int streakOf(Iterable<ActivityDay> days, DateTime today) {
  final active = {for (final d in days) if (d.files > 0) d.day};
  var cursor = DateTime(today.year, today.month, today.day);
  if (!active.contains(ActivityDay.keyOf(cursor))) {
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }
  var streak = 0;
  while (active.contains(ActivityDay.keyOf(cursor))) {
    streak++;
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }
  return streak;
}
