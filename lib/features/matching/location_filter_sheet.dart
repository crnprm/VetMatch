import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/place_search.dart';
import '../../core/turkey_places.dart';
import 'location_filter.dart';

/// Bottom sheet for choosing where candidates' owners should live: any
/// number of provinces, each whole or narrowed to some districts.
Future<void> showLocationFilterSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _LocationFilterSheet(),
    );

class _LocationFilterSheet extends ConsumerStatefulWidget {
  const _LocationFilterSheet();

  @override
  ConsumerState<_LocationFilterSheet> createState() => _LocationFilterSheetState();
}

class _LocationFilterSheetState extends ConsumerState<_LocationFilterSheet> {
  late final _selection =
      PlaceSelection.from(ref.read(locationFilterProvider), turkeyDistricts);
  String _cityQuery = '';
  String _districtQuery = '';

  void _apply(LocationFilter filter) {
    ref.read(locationFilterProvider.notifier).set(filter);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cityCount =
        _selection.chosenCities.where((c) => _selection.cityState(c) != false).length;
    return Padding(
      // Keeps the search boxes above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        child: DefaultTabController(
          length: 2,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('Konum', style: theme.textTheme.titleLarge),
              ),
              TabBar(
                tabs: [
                  Tab(text: _selection.allState == true ? 'İl (tümü)' : 'İl ($cityCount)'),
                  const Tab(text: 'İlçe'),
                ],
              ),
              Expanded(child: TabBarView(children: [_cityTab(), _districtTab()])),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _apply(const LocationFilter()),
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        child: const Text('Temizle'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed:
                            _selection.isEmpty ? null : () => _apply(_selection.toFilter()),
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        child: Text(_selection.isEmpty ? 'Bir yer seç' : 'Uygula'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cityTab() {
    final cities = [
      for (final c in turkeyDistricts.keys)
        if (placeMatches(c, _cityQuery)) c,
    ];
    return Column(
      children: [
        _SearchBox(hint: 'İl ara', onChanged: (q) => setState(() => _cityQuery = q)),
        Expanded(
          child: ListView(
            children: [
              if (_cityQuery.trim().isEmpty) ...[
                _Tick(
                  title: 'Tümünü seç',
                  value: _selection.allState,
                  onChanged: (on) => setState(() => _selection.setAll(on)),
                ),
                const Divider(height: 1),
              ],
              for (final c in cities)
                _Tick(
                  title: c,
                  subtitle: _partLabel(c),
                  value: _selection.cityState(c),
                  onChanged: (on) => setState(() => _selection.setCity(c, on)),
                ),
              if (cities.isEmpty) const _Hint('Bu adla bir il yok.'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _districtTab() {
    final cities = _selection.chosenCities;
    if (cities.isEmpty) return const _Hint('Önce İl sekmesinden il seç.');
    final query = _districtQuery.trim();
    return Column(
      children: [
        _SearchBox(hint: 'İlçe ara', onChanged: (q) => setState(() => _districtQuery = q)),
        Expanded(
          child: ListView(
            children: query.isNotEmpty
                ? [
                    for (final c in cities)
                      for (final d in turkeyDistricts[c]!)
                        if (placeMatches(d, query))
                          _Tick(
                            title: d,
                            subtitle: c,
                            value: _selection.isDistrictChosen(c, d),
                            onChanged: (on) =>
                                setState(() => _selection.setDistrict(c, d, on)),
                          ),
                  ]
                : [
                    const _Hint('Bir ili açıp sadece istediğin ilçeleri bırakabilirsin.'),
                    for (final c in cities)
                      ExpansionTile(
                        title: Text(c),
                        subtitle: Text(_partLabel(c) ?? 'Tüm ilçeler'),
                        children: [
                          _Tick(
                            title: 'Tümünü seç',
                            value: _selection.cityState(c),
                            onChanged: (on) =>
                                setState(() => _selection.setCityDistricts(c, on)),
                          ),
                          for (final d in turkeyDistricts[c]!)
                            _Tick(
                              title: d,
                              value: _selection.isDistrictChosen(c, d),
                              onChanged: (on) =>
                                  setState(() => _selection.setDistrict(c, d, on)),
                            ),
                        ],
                      ),
                  ],
          ),
        ),
      ],
    );
  }

  /// "3 / 15 ilçe" when only some districts are ticked; null when all are.
  String? _partLabel(String city) {
    final all = turkeyDistricts[city]!;
    return switch (_selection.cityState(city)) {
      true => null,
      false => _selection.chosenCities.contains(city) ? 'İlçe seçilmedi' : null,
      null => '${all.where((d) => _selection.isDistrictChosen(city, d)).length}'
          ' / ${all.length} ilçe',
    };
  }
}

/// A checkbox row; a half-ticked box becomes fully ticked when tapped.
class _Tick extends StatelessWidget {
  const _Tick({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool? value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      dense: true,
      tristate: true,
      controlAffinity: ListTileControlAffinity.leading,
      value: value,
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      onChanged: (_) => onChanged(value != true),
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.hint, required this.onChanged});

  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: TextField(
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Icon(Icons.search),
          isDense: true,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        text,
        textAlign: .center,
        style: theme.textTheme.bodyMedium
            ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }
}
