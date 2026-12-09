import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/clinic.dart';
import '../../data/models/species.dart';
import '../../providers/repository_providers.dart';

/// Chips chosen on the home page. A clinic stays when it treats every chosen
/// species and offers every chosen capability.
class ClinicFilter {
  const ClinicFilter({this.species = const {}, this.capabilities = const {}});

  final Set<Species> species;
  final Set<String> capabilities;

  bool get isActive => species.isNotEmpty || capabilities.isNotEmpty;

  bool matches(Clinic c) =>
      c.species.toSet().containsAll(species) &&
      c.capabilities.toSet().containsAll(capabilities);

  ClinicFilter toggleSpecies(Species s) => ClinicFilter(
        species: _toggle(species, s),
        capabilities: capabilities,
      );

  ClinicFilter toggleCapability(String key) => ClinicFilter(
        species: species,
        capabilities: _toggle(capabilities, key),
      );

  static Set<T> _toggle<T>(Set<T> set, T value) =>
      set.contains(value) ? ({...set}..remove(value)) : {...set, value};
}

/// Kept while signed in, so it survives switching tabs; not saved.
class ClinicFilterNotifier extends Notifier<ClinicFilter> {
  @override
  ClinicFilter build() {
    // Starts empty again when another account signs in.
    ref.watch(authStateProvider.select((uid) => uid.value));
    return const ClinicFilter();
  }

  void toggleSpecies(Species s) => state = state.toggleSpecies(s);

  void toggleCapability(String key) => state = state.toggleCapability(key);

  void clear() => state = const ClinicFilter();
}

final clinicFilterProvider =
    NotifierProvider<ClinicFilterNotifier, ClinicFilter>(ClinicFilterNotifier.new);
