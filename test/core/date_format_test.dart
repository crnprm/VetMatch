import 'package:flutter_test/flutter_test.dart';
import 'package:vetmatch/core/date_format.dart';

void main() {
  final now = DateTime(2026, 11, 29, 9);

  test('formatDaysAgo counts calendar days', () {
    expect(formatDaysAgo(DateTime(2026, 11, 29, 1), now), 'bugün');
    expect(formatDaysAgo(DateTime(2026, 11, 28, 23), now), 'dün');
    expect(formatDaysAgo(DateTime(2026, 10, 30), now), '30 gün önce');
  });

  test('dotDateDigits puts dots after the day and the month', () {
    expect(dotDateDigits(''), '');
    expect(dotDateDigits('0'), '0');
    expect(dotDateDigits('08'), '08');
    expect(dotDateDigits('081'), '08.1');
    expect(dotDateDigits('0810'), '08.10');
    expect(dotDateDigits('08102019'), '08.10.2019');
    // Pasted or partly dotted text gives the same result; extra digits drop.
    expect(dotDateDigits('08.10.2019'), '08.10.2019');
    expect(dotDateDigits('8/10/2019123'), '81.02.0191');
  });

  test('parseDate reads only real dd.MM.yyyy dates', () {
    expect(parseDate('08.10.2019'), DateTime(2019, 10, 8));
    expect(parseDate('29.02.2024'), DateTime(2024, 2, 29));
    expect(parseDate('29.02.2023'), isNull);
    expect(parseDate('31.04.2020'), isNull);
    expect(parseDate('08.10.19'), isNull);
    expect(parseDate('08.13.2019'), isNull);
    expect(parseDate(''), isNull);
  });
}
