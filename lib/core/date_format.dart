/// "08.11.2026"
String formatDate(DateTime d) => '${d.day.toString().padLeft(2, '0')}.'
    '${d.month.toString().padLeft(2, '0')}.${d.year}';

/// "bugün", "dün", "5 gün önce", counted in calendar days.
String formatDaysAgo(DateTime d, DateTime now) {
  final days = DateTime(now.year, now.month, now.day)
      .difference(DateTime(d.year, d.month, d.day))
      .inDays;
  return switch (days) {
    <= 0 => 'bugün',
    1 => 'dün',
    _ => '$days gün önce',
  };
}
