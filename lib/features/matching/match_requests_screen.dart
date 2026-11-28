import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import '../../data/models/match_request.dart';
import '../../providers/match_providers.dart';
import 'match_widgets.dart';

/// Requests that came to, or went from, one of your pets.
class MatchRequestsScreen extends ConsumerWidget {
  const MatchRequestsScreen({super.key, required this.petId, required this.incoming});

  final String petId;
  final bool incoming;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = incoming ? incomingRequestsProvider : outgoingRequestsProvider;
    return switch (ref.watch(source)) {
      AsyncData(value: final all) => _list(context, [
          for (final r in all)
            if ((incoming ? r.toPetId : r.fromPetId) == petId) r,
        ]),
      AsyncError() => const Center(child: Text('İstekler yüklenemedi.')),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  Widget _list(BuildContext context, List<MatchRequest> list) {
    final theme = Theme.of(context);
    bool open(MatchRequest r) =>
        r.status == MatchStatus.pending || r.status == MatchStatus.accepted;
    final sections = [
      ('Bekleyen', [for (final r in list) if (r.status == MatchStatus.pending) r]),
      ('Eşleştikleri', [for (final r in list) if (r.status == MatchStatus.accepted) r]),
      // Your own closed requests; closed ones you received are not shown.
      if (!incoming) ('Geçmiş', [for (final r in list) if (!open(r)) r]),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            incoming ? 'Gelen istekler' : 'Gönderilen istekler',
            style: theme.textTheme.titleLarge,
          ),
        ),
        if (sections.every((s) => s.$2.isEmpty))
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              incoming ? 'Henüz gelen bir istek yok.' : 'Henüz istek göndermedin.',
              textAlign: .center,
            ),
          ),
        for (final (title, requests) in sections)
          if (requests.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
              child: Text(title, style: theme.textTheme.titleSmall),
            ),
            for (final r in requests)
              PetRow(
                // Keyed so a row's busy state stays with its own request.
                key: ValueKey(r.id),
                petId: incoming ? r.fromPetId : r.toPetId,
                onTap: () => context.go(
                  matchProfilePath(petId, incoming ? r.fromPetId : r.toPetId),
                ),
                trailing: RequestActions(request: r, incoming: incoming, compact: true),
              ),
          ],
      ],
    );
  }
}
