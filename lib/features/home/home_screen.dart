import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/distance.dart';
import '../../core/router.dart';
import '../../data/models/app_user.dart';
import '../../data/models/clinic.dart';
import '../../providers/location_provider.dart';
import '../../providers/session_providers.dart';
import '../clinics/clinic_labels.dart';
import '../common/coming_soon_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(currentUserProvider).value?.role;
    if (role == UserRole.vet) {
      return const ComingSoonScreen(
        title: 'Bekleyen belgeler',
        icon: Icons.assignment_outlined,
      );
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
          ),
        ),
        Expanded(
          child: sorted.isEmpty
              ? const Center(child: Text('Yakında klinik bulunamadı.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: sorted.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _ClinicCard(
                    clinic: sorted[i].clinic,
                    meters: sorted[i].meters,
                  ),
                ),
        ),
      ],
    );
  }
}

class _ClinicMap extends StatelessWidget {
  const _ClinicMap({
    super.key,
    required this.position,
    required this.locating,
    required this.clinics,
  });

  final UserPosition position;
  final bool locating;
  final List<({Clinic clinic, double meters})> clinics;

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
                        child: Icon(Icons.location_on, size: 40, color: colors.error),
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
  const _ClinicCard({required this.clinic, required this.meters});

  final Clinic clinic;
  final double meters;

  @override
  Widget build(BuildContext context) {
    final species = [for (final s in clinic.species) speciesLabels[s]!].join(', ');
    final details = [formatDistance(meters), if (species.isNotEmpty) species];
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const Icon(Icons.local_hospital_outlined),
        title: Text(clinic.name, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text.rich(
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
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.go(clinicPath(clinic.id)),
      ),
    );
  }
}
