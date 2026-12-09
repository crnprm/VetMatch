import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/app_user.dart';
import '../../providers/repository_providers.dart';

/// Where candidates' owners should live: provinces mapped to their chosen
/// districts, an empty set meaning the whole province. No provinces means
/// all of Turkey.
class LocationFilter {
  const LocationFilter([this.places = const {}]);

  final Map<String, Set<String>> places;

  bool get isActive => places.isNotEmpty;

  /// [owner] is null while it is still loading.
  bool matches(AppUser? owner) {
    if (!isActive) return true;
    final districts = places[owner?.city];
    if (districts == null) return false;
    return districts.isEmpty || districts.contains(owner!.district);
  }
}

/// The ticks in the filter sheet, kept as chosen districts per province.
/// A province can stay listed with nothing ticked, so it does not vanish
/// from the district list while it is being edited.
class PlaceSelection {
  PlaceSelection.from(LocationFilter filter, this._all) {
    if (!filter.isActive) {
      setAll(true);
      return;
    }
    for (final MapEntry(key: city, value: districts) in filter.places.entries) {
      _chosen[city] = districts.isEmpty ? {..._all[city]!} : {...districts};
    }
  }

  final Map<String, List<String>> _all;
  final Map<String, Set<String>> _chosen = {};

  bool get isEmpty => _chosen.values.every((d) => d.isEmpty);

  /// True when everything is ticked, false when nothing is, else null.
  bool? get allState => isEmpty
      ? false
      : _all.keys.every((c) => cityState(c) == true)
          ? true
          : null;

  /// True when every district is ticked, false when none is, else null.
  bool? cityState(String city) {
    final chosen = _chosen[city]?.length ?? 0;
    if (chosen == 0) return false;
    return chosen == _all[city]!.length ? true : null;
  }

  /// Listed provinces, in the same order as all provinces.
  List<String> get chosenCities => [for (final c in _all.keys) if (_chosen.containsKey(c)) c];

  bool isDistrictChosen(String city, String district) =>
      _chosen[city]?.contains(district) ?? false;

  void setAll(bool on) {
    _chosen.clear();
    if (on) {
      for (final MapEntry(key: city, value: districts) in _all.entries) {
        _chosen[city] = {...districts};
      }
    }
  }

  void setCity(String city, bool on) =>
      on ? _chosen[city] = {..._all[city]!} : _chosen.remove(city);

  /// Like [setCity], but the province stays listed when unticked.
  void setCityDistricts(String city, bool on) => _chosen[city] = on ? {..._all[city]!} : {};

  void setDistrict(String city, String district, bool on) {
    final chosen = _chosen.putIfAbsent(city, () => {});
    on ? chosen.add(district) : chosen.remove(district);
  }

  LocationFilter toFilter() {
    if (allState == true) return const LocationFilter();
    return LocationFilter({
      for (final city in chosenCities)
        if (cityState(city) == true)
          city: <String>{}
        else if (cityState(city) == null)
          city: {..._chosen[city]!},
    });
  }
}

/// Kept while signed in and shared by all your pets; not saved.
class LocationFilterNotifier extends Notifier<LocationFilter> {
  @override
  LocationFilter build() {
    // Starts empty again when another account signs in.
    ref.watch(authStateProvider.select((uid) => uid.value));
    return const LocationFilter();
  }

  void set(LocationFilter filter) => state = filter;
}

final locationFilterProvider =
    NotifierProvider<LocationFilterNotifier, LocationFilter>(LocationFilterNotifier.new);
