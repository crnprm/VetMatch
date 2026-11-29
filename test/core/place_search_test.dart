import 'package:flutter_test/flutter_test.dart';
import 'package:vetmatch/core/place_search.dart';

void main() {
  test('finds places whatever the case and Turkish letters', () {
    expect(placeMatches('İzmir', 'izmir'), isTrue);
    expect(placeMatches('İzmir', 'IZMIR'), isTrue);
    expect(placeMatches('Iğdır', 'igdir'), isTrue);
    expect(placeMatches('Çorum', 'corum'), isTrue);
    expect(placeMatches('Şanlıurfa', 'sanliurfa'), isTrue);
    expect(placeMatches('Muğla', 'MUĞ'), isTrue);
  });

  test('matches any part of the name', () {
    expect(placeMatches('Zonguldak', 'zong'), isTrue);
    expect(placeMatches('Kahramanmaraş', 'maraş'), isTrue);
    expect(placeMatches('Zonguldak', 'izmir'), isFalse);
    expect(placeMatches('Zonguldak', ''), isTrue);
  });
}
