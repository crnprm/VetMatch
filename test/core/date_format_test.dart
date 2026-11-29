import 'package:flutter_test/flutter_test.dart';
import 'package:vetmatch/core/date_format.dart';

void main() {
  final now = DateTime(2026, 11, 29, 9);

  test('formatDaysAgo counts calendar days', () {
    expect(formatDaysAgo(DateTime(2026, 11, 29, 1), now), 'bugün');
    expect(formatDaysAgo(DateTime(2026, 11, 28, 23), now), 'dün');
    expect(formatDaysAgo(DateTime(2026, 10, 30), now), '30 gün önce');
  });
}
