import 'package:flutter_test/flutter_test.dart';
import 'package:vetmatch/core/age.dart';

void main() {
  final now = DateTime(2026, 11, 28);

  test('under a month', () {
    expect(formatAge(DateTime(2026, 11, 10), now), '1 aylıktan küçük');
  });

  test('months only under a year', () {
    expect(formatAge(DateTime(2026, 6, 28), now), '5 aylık');
  });

  test('a month is not complete until the same day', () {
    expect(formatAge(DateTime(2026, 6, 29), now), '4 aylık');
  });

  test('whole years', () {
    expect(formatAge(DateTime(2024, 11, 28), now), '2 yaş');
  });

  test('years and months', () {
    expect(formatAge(DateTime(2024, 3, 1), now), '2 yaş 8 ay');
  });

  test('birth date in the future is treated as newborn', () {
    expect(formatAge(DateTime(2027, 1, 1), now), '1 aylıktan küçük');
  });
}
