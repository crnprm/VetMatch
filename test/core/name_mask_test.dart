import 'package:flutter_test/flutter_test.dart';
import 'package:vetmatch/core/name_mask.dart';

void main() {
  test('keeps first names and the surname initial, stars the rest', () {
    expect(maskSurname('Ayşe Yılmaz'), 'Ayşe Y*****');
    expect(maskSurname('Mehmet Öz'), 'Mehmet Ö*');
    expect(maskSurname('Ayşe Nur Karaosmanoğlu'), 'Ayşe Nur K************');
  });

  test('a single name or extra spaces', () {
    expect(maskSurname('Su'), 'Su');
    expect(maskSurname('  Zeynep   Ak  '), 'Zeynep A*');
  });

  test('masking twice changes nothing', () {
    expect(maskSurname(maskSurname('Ayşe Yılmaz')), 'Ayşe Y*****');
  });
}
