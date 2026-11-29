import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/date_format.dart';
import '../../core/router.dart';
import '../../data/models/health_record.dart';
import '../../providers/transfer_providers.dart';
import '../../providers/vet_providers.dart';
import '../pets/pet_avatar.dart';
import '../pets/pet_labels.dart';
import 'record_box.dart';

/// The records of one box; tapping one opens it.
class VetRecordsScreen extends ConsumerWidget {
  const VetRecordsScreen({super.key, required this.box});

  final RecordBox box;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final records = ref.watch(vetRecordsProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(box.title, style: theme.textTheme.headlineSmall),
        if (box == RecordBox.pending) ...[
          const SizedBox(height: 4),
          Text(
            'En uzun bekleyen en üstte.',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: 12),
        ...switch (records) {
          AsyncData(value: final all) when box.pick(all).isEmpty => [
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Text(switch (box) {
                RecordBox.pending => 'Bekleyen belge yok.',
                RecordBox.approved => 'Henüz onayladığın belge yok.',
                RecordBox.rejected => 'Henüz reddettiğin belge yok.',
              }, textAlign: .center),
            ),
          ],
          AsyncData(value: final all) => [
            for (final r in box.pick(all)) ...[
              _RecordRow(record: r, box: box),
              const SizedBox(height: 10),
            ],
          ],
          AsyncError() => [const Text('Belgeler yüklenemedi.')],
          _ => [const Center(child: CircularProgressIndicator())],
        },
      ],
    );
  }
}

class _RecordRow extends ConsumerWidget {
  const _RecordRow({required this.record, required this.box});

  final HealthRecord record;
  final RecordBox box;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final pet = ref.watch(petProvider(record.petId)).value;
    final owner = ref.watch(userProvider(record.ownerId)).value;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final (status, statusColor) = recordStatus(record, theme.colorScheme, now);

    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(vetRecordPath(box, record.id)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              PetAvatar(petId: record.petId, radius: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(
                      pet?.name ?? '',
                      style: theme.textTheme.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      [
                        if (pet != null) breedLabel(pet.breed),
                        testLabel(record.testType),
                      ].join(' · '),
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 2),
                    if (box == RecordBox.pending)
                      Text(
                        [
                          if (owner != null) owner.name,
                          formatDaysAgo(record.createdAt, now),
                        ].join(' · '),
                        style: muted,
                      )
                    else
                      Text(
                        status,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
