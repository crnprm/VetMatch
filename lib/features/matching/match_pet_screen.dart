import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/date_format.dart';
import '../../core/router.dart';
import '../../data/models/match_request.dart';
import '../../data/models/pet.dart';
import '../../domain/eligibility.dart';
import '../../providers/match_providers.dart';
import '../../providers/pet_providers.dart';
import '../../providers/transfer_providers.dart';
import '../pets/pet_avatar.dart';
import '../pets/pet_labels.dart';
import 'location_filter.dart';
import 'location_filter_sheet.dart';
import 'match_widgets.dart';

/// Matching for one of your pets: its request buttons stay on top, the
/// candidates scroll below.
class MatchPetScreen extends ConsumerWidget {
  const MatchPetScreen({super.key, required this.petId});

  final String petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final pet = ref
        .watch(myPetsProvider)
        .value
        ?.where((p) => p.id == petId)
        .firstOrNull;
    final incoming = ref.watch(incomingRequestsProvider).value ?? const [];
    final outgoing = ref.watch(outgoingRequestsProvider).value ?? const [];
    final waitingIn = incoming
        .where((r) => r.toPetId == petId && r.status == MatchStatus.pending)
        .length;
    final waitingOut = outgoing
        .where((r) => r.fromPetId == petId && r.status == MatchStatus.pending)
        .length;
    final problems = ref.watch(myPetProblemsProvider(petId));
    final filter = ref.watch(locationFilterProvider);
    final candidates = [
      for (final c in ref.watch(candidatesProvider(petId)))
        if (!filter.isActive ||
            filter.matches(ref.watch(userProvider(c.ownerId)).value))
          c,
    ];

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              PetAvatar(petId: petId, radius: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  pet == null ? '' : '${pet.name} için eşleşme',
                  style: theme.textTheme.titleLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: _RequestsButton(
                  label: 'Gelen',
                  icon: Icons.call_received,
                  count: waitingIn,
                  onPressed: () => context.go(incomingPath(petId)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _RequestsButton(
                  label: 'Gönderilen',
                  icon: Icons.call_made,
                  count: waitingOut,
                  onPressed: () => context.go(outgoingPath(petId)),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 4),
          child: Row(
            children: [
              Text('Adaylar', style: theme.textTheme.titleLarge),
              const Spacer(),
              IconButton(
                tooltip: 'Konuma göre filtrele',
                onPressed: () => showLocationFilterSheet(context),
                icon: Badge(
                  isLabelVisible: filter.isActive,
                  smallSize: 8,
                  child: const Icon(Icons.tune),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: problems != null && problems.isNotEmpty && pet != null
              ? _NotEligible(pet: pet, problems: problems)
              : candidates.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          filter.isActive
                              ? 'Seçtiğin konumda uygun aday yok.'
                              : 'Şu an uygun aday yok.',
                          textAlign: .center,
                        ),
                        if (filter.isActive)
                          TextButton(
                            onPressed: () => ref
                                .read(locationFilterProvider.notifier)
                                .set(const LocationFilter()),
                            child: const Text("Tüm Türkiye'yi göster"),
                          ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                  children: [
                    for (final c in candidates)
                      PetRow(
                        key: ValueKey(c.id),
                        petId: c.id,
                        label: switch (pairStatus(petId, c.id, [
                          ...incoming,
                          ...outgoing,
                        ])) {
                          PairStatus.iSent => 'İstek gönderdin',
                          PairStatus.theySent => 'Sana istek gönderdi',
                          PairStatus.matched => 'Eşleştiniz',
                          PairStatus.none => null,
                        },
                        onTap: () => context.go(matchProfilePath(petId, c.id)),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Tells the owner why their pet gets no candidates.
class _NotEligible extends StatelessWidget {
  const _NotEligible({required this.pet, required this.problems});

  final Pet pet;
  final List<EligibilityProblem> problems;

  static String _age(int months) =>
      months % 12 == 0 ? '${months ~/ 12} yaşında' : '$months aylık';

  String _text(EligibilityProblem p) => switch (p) {
    NoBreedRule() when pet.breed == 'mixed' =>
      'Melez hayvanlar eşleştirmeye kapalı',
    NoBreedRule() when noChipSpecies.contains(pet.species) =>
      '${breedLabel(pet.breed)} eşleştirmeye kapalı',
    NoBreedRule() => 'Bu ırk için eşleştirme kuralı yok',
    Neutered() => 'Kısırlaştırılmış',
    TooYoung(:final minAgeMonths) =>
      'Eşleşme için en az ${_age(minAgeMonths)} olmalı',
    TooOld(:final maxAgeMonths) =>
      'Eşleşme için en fazla ${_age(maxAgeMonths)} olmalı',
    MissingTest(:final testType) => 'Eksik test: ${testLabel(testType)}',
    PendingTest(:final testType) =>
      'Veteriner onayı bekleniyor: ${testLabel(testType)}',
    ExpiredTest(:final testType, :final validUntil) =>
      'Süresi dolmuş test: ${testLabel(testType)} (${formatDate(validUntil)})',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          '${pet.name} şu an eşleşmeye uygun değil:',
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        for (final p in problems)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: .start,
              children: [
                const Text('•  '),
                Expanded(
                  child: Text(_text(p), style: theme.textTheme.bodyMedium),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Tonal button with the number of waiting requests as a badge.
class _RequestsButton extends StatelessWidget {
  const _RequestsButton({
    required this.label,
    required this.icon,
    required this.count,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonalIcon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: Icon(icon),
      ),
      label: Text(label),
    );
  }
}
