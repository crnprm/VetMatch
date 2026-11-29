import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/distance.dart';
import '../../core/router.dart';
import '../../data/models/app_user.dart';
import '../../data/models/clinic.dart';
import '../../data/models/species.dart';
import '../../providers/location_provider.dart';
import '../../providers/session_providers.dart';
import '../clinics/clinic_labels.dart';
import '../vet/vet_home_screen.dart';
import 'clinic_filter.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(currentUserProvider).value?.role;
    if (role == UserRole.vet) {
      return const VetHomeScreen();
    }

    // Show Malatya right away; move to the real location once it arrives.
    final positionAsync = ref.watch(userPositionProvider);
    final locating = positionAsync.isLoading;
    final position =
        positionAsync.value ?? (point: malatyaCenter, isFallback: true);
    final clinics = ref.watch(clinicsProvider);
    if (clinics.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (clinics.hasError) {
      return const Center(child: Text('Klinikler yüklenemedi.'));
    }
    final sorted = clinicsByDistance(clinics.value!, position.point);
    final filter = ref.watch(clinicFilterProvider);
    final shown = [for (final c in sorted) if (filter.matches(c.clinic)) c];
    final theme = Theme.of(context);

    return Column(
      children: [
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.4,
          child: _ClinicMap(
            // A new key recreates the map so it centres on the new position.
            key: ValueKey(position.point),
            position: position,
            locating: locating,
            clinics: sorted,
            shownIds: {for (final c in shown) c.clinic.id},
          ),
        ),
        _FilterChips(filter: filter),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 4, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${shown.length} klinik',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
              // Keeps the row's height when there is nothing to clear.
              Visibility.maintain(
                visible: filter.isActive,
                child: TextButton(
                  onPressed: () => ref.read(clinicFilterProvider.notifier).clear(),
                  child: const Text('Temizle'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: switch ((sorted.isEmpty, shown.isEmpty)) {
            (true, _) => const Center(child: Text('Yakında klinik bulunamadı.')),
            (_, true) => _NoMatch(
                onClear: () => ref.read(clinicFilterProvider.notifier).clear(),
              ),
            _ => ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                itemCount: shown.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _ClinicCard(
                  clinic: shown[i].clinic,
                  meters: shown[i].meters,
                  chosen: filter.capabilities,
                ),
              ),
          },
        ),
      ],
    );
  }
}

/// Species, a thin divider, then capabilities; scrolls sideways.
class _FilterChips extends ConsumerWidget {
  const _FilterChips({required this.filter});

  final ClinicFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final notifier = ref.read(clinicFilterProvider.notifier);
    Widget chip(String label, bool selected, VoidCallback onTap) => FilterChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
          selectedColor: colors.primaryContainer,
          checkmarkColor: colors.onPrimaryContainer,
          labelStyle: TextStyle(
            color: selected ? colors.onPrimaryContainer : colors.onSurface,
            fontWeight: selected ? FontWeight.w600 : null,
          ),
          side: BorderSide(color: selected ? colors.primary : colors.outlineVariant),
        );

    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
        children: [
          for (final s in Species.values) ...[
            chip(speciesLabels[s]!, filter.species.contains(s), () => notifier.toggleSpecies(s)),
            const SizedBox(width: 8),
          ],
          VerticalDivider(width: 9, indent: 8, endIndent: 8, color: colors.outlineVariant),
          for (final key in capabilityKeys) ...[
            const SizedBox(width: 8),
            chip(
              capabilityLabel(key),
              filter.capabilities.contains(key),
              () => notifier.toggleCapability(key),
            ),
          ],
        ],
      ),
    );
  }
}

class _NoMatch extends StatelessWidget {
  const _NoMatch({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: .min,
          children: [
            Text('Bu filtrelere uyan klinik yok.', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Birkaç seçimi kaldırmayı dene.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onClear, child: const Text('Filtreleri temizle')),
          ],
        ),
      ),
    );
  }
}

class _ClinicMap extends StatelessWidget {
  const _ClinicMap({
    super.key,
    required this.position,
    required this.locating,
    required this.clinics,
    required this.shownIds,
  });

  final UserPosition position;
  final bool locating;
  final List<({Clinic clinic, double meters})> clinics;

  /// Clinics that pass the filter; the others are drawn faded.
  final Set<String> shownIds;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      children: [
        FlutterMap(
          options: MapOptions(initialCenter: position.point, initialZoom: 13),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.vetmatch.vetmatch',
            ),
            MarkerLayer(
              markers: [
                for (final c in clinics)
                  Marker(
                    point: c.clinic.location,
                    width: 40,
                    height: 40,
                    child: GestureDetector(
                      onTap: () => context.go(clinicPath(c.clinic.id)),
                      child: Tooltip(
                        message: c.clinic.name,
                        child: Opacity(
                          opacity: shownIds.contains(c.clinic.id) ? 1 : 0.3,
                          child: Icon(Icons.location_on, size: 40, color: colors.error),
                        ),
                      ),
                    ),
                  ),
                if (!position.isFallback)
                  Marker(
                    point: position.point,
                    width: 20,
                    height: 20,
                    child: _UserDot(color: colors.primary),
                  ),
              ],
            ),
            const RichAttributionWidget(
              attributions: [TextSourceAttribution('OpenStreetMap katkıcıları')],
            ),
          ],
        ),
        if (position.isFallback)
          Positioned(
            top: 8,
            left: 8,
            right: 8,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Text(
                  locating
                      ? 'Konumun alınıyor…'
                      : 'Konumun alınamadı, Malatya merkezi gösteriliyor.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _UserDot extends StatelessWidget {
  const _UserDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
      ),
    );
  }
}

class _ClinicCard extends StatelessWidget {
  const _ClinicCard({required this.clinic, required this.meters, required this.chosen});

  final Clinic clinic;
  final double meters;

  /// Capabilities picked in the filter, shown as tags.
  final Set<String> chosen;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final species = [for (final s in clinic.species) speciesLabels[s]!].join(', ');
    final details = [formatDistance(meters), if (species.isNotEmpty) species];
    final line = Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '${details.join(' · ')} · '),
          const WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Icon(Icons.star, size: 14, color: Colors.amber),
          ),
          TextSpan(text: ' ${formatRating(clinic.googleRating)}'),
        ],
      ),
    );
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const Icon(Icons.local_hospital_outlined),
        title: Text(clinic.name, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: chosen.isEmpty
            ? line
            : Column(
                crossAxisAlignment: .start,
                children: [
                  line,
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final key in capabilityKeys)
                        if (chosen.contains(key))
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              child: Text(
                                capabilityLabel(key),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: colors.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ),
                    ],
                  ),
                ],
              ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.go(clinicPath(clinic.id)),
      ),
    );
  }
}
