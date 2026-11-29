/// "08.11.2026"
String formatDate(DateTime d) => '${d.day.toString().padLeft(2, '0')}.'
    '${d.month.toString().padLeft(2, '0')}.${d.year}';

/// Typed digits shaped as "dd.MM.yyyy": "08102019" → "08.10.2019". Anything
/// that is not a digit is dropped, and so are digits past the eighth.
String dotDateDigits(String text) {
  final digits = text.replaceAll(RegExp(r'\D'), '');
  final d = digits.length > 8 ? digits.substring(0, 8) : digits;
  final buffer = StringBuffer();
  for (var i = 0; i < d.length; i++) {
    if (i == 2 || i == 4) buffer.write('.');
    buffer.write(d[i]);
  }
  return buffer.toString();
}

/// "08.10.2019" → 8 October 2019; null when it is not a real date.
DateTime? parseDate(String text) {
  final m = RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})$').firstMatch(text);
  if (m == null) return null;
  final day = int.parse(m[1]!);
  final month = int.parse(m[2]!);
  final year = int.parse(m[3]!);
  final date = DateTime(year, month, day);
  // DateTime rolls 31.04 over to 01.05; a real date comes back unchanged.
  if (date.year != year || date.month != month || date.day != day) return null;
  return date;
}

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
