import 'package:flutter_test/flutter_test.dart';
import 'package:vetmatch/data/models/app_user.dart';
import 'package:vetmatch/features/matching/location_filter.dart';

AppUser owner({String? city, String? district}) => AppUser(
      id: 'u',
      role: UserRole.owner,
      name: 'Su',
      shareCode: 'VM-U',
      city: city,
      district: district,
    );

const places = {
  'Adana': ['Ceyhan', 'Seyhan'],
  'Hatay': ['Antakya', 'Dörtyol', 'İskenderun'],
  'Osmaniye': ['Kadirli', 'Merkez'],
};

void main() {
  group('LocationFilter', () {
    final iskenderun = owner(city: 'Hatay', district: 'İskenderun');
    final antakya = owner(city: 'Hatay', district: 'Antakya');
    final kadirli = owner(city: 'Osmaniye', district: 'Kadirli');
    final adana = owner(city: 'Adana', district: 'Seyhan');
    final nowhere = owner();

    test('no places keeps everyone, even owners with no place', () {
      const f = LocationFilter();
      expect(f.isActive, isFalse);
      for (final o in [iskenderun, adana, nowhere, null]) {
        expect(f.matches(o), isTrue);
      }
    });

    test('a whole province and some districts of another', () {
      const f = LocationFilter({
        'Hatay': {},
        'Osmaniye': {'Kadirli'},
      });
      expect(f.isActive, isTrue);
      expect(f.matches(iskenderun), isTrue);
      expect(f.matches(antakya), isTrue);
      expect(f.matches(kadirli), isTrue);
      expect(f.matches(owner(city: 'Osmaniye', district: 'Merkez')), isFalse);
      expect(f.matches(adana), isFalse);
      expect(f.matches(nowhere), isFalse);
      expect(f.matches(null), isFalse);
    });
  });

  group('PlaceSelection', () {
    test('no filter starts with everything chosen', () {
      final s = PlaceSelection.from(const LocationFilter(), places);
      expect(s.allState, isTrue);
      expect(s.cityState('Hatay'), isTrue);
      expect(s.toFilter().isActive, isFalse);
    });

    test('unticking all, then one province gives that whole province', () {
      final s = PlaceSelection.from(const LocationFilter(), places)
        ..setAll(false);
      expect(s.allState, isFalse);
      expect(s.isEmpty, isTrue);
      s.setCity('Hatay', true);
      expect(s.allState, isNull);
      expect(s.toFilter().places, {'Hatay': <String>{}});
    });

    test('picking districts narrows the province', () {
      final s = PlaceSelection.from(const LocationFilter({'Hatay': {}}), places)
        ..setDistrict('Hatay', 'Antakya', false)
        ..setDistrict('Hatay', 'Dörtyol', false);
      expect(s.cityState('Hatay'), isNull);
      expect(s.toFilter().places, {
        'Hatay': {'İskenderun'},
      });
      s.setDistrict('Hatay', 'Antakya', true);
      s.setDistrict('Hatay', 'Dörtyol', true);
      expect(s.cityState('Hatay'), isTrue);
      expect(s.toFilter().places, {'Hatay': <String>{}});
    });

    test('a province with every district unticked stays listed but is not used', () {
      final s = PlaceSelection.from(const LocationFilter({'Hatay': {}, 'Adana': {}}), places)
        ..setCityDistricts('Hatay', false);
      expect(s.chosenCities, ['Adana', 'Hatay']);
      expect(s.cityState('Hatay'), isFalse);
      expect(s.toFilter().places, {'Adana': <String>{}});
    });

    test('a filter with districts opens with only those ticked', () {
      final s = PlaceSelection.from(
        const LocationFilter({'Osmaniye': {'Kadirli'}}),
        places,
      );
      expect(s.cityState('Osmaniye'), isNull);
      expect(s.isDistrictChosen('Osmaniye', 'Kadirli'), isTrue);
      expect(s.isDistrictChosen('Osmaniye', 'Merkez'), isFalse);
      expect(s.cityState('Hatay'), isFalse);
    });

    test('everything ticked by hand is the same as no filter', () {
      final s = PlaceSelection.from(const LocationFilter({'Hatay': {}}), places)
        ..setCity('Adana', true)
        ..setCity('Osmaniye', true);
      expect(s.allState, isTrue);
      expect(s.toFilter().isActive, isFalse);
    });
  });
}
