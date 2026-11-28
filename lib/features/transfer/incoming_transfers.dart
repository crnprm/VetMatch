import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/transfer_request.dart';
import '../../providers/repository_providers.dart';
import '../../providers/transfer_providers.dart';
import '../clinics/clinic_labels.dart';
import '../common/info_section.dart';
import '../pets/pet_avatar.dart';
import '../pets/pet_labels.dart';
import 'transfer_screen.dart';

/// Pending transfers offered to the signed-in owner; empty when there are none.
class IncomingTransfers extends ConsumerWidget {
  const IncomingTransfers({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(incomingTransfersProvider).value ?? const [];
    if (list.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return InfoSection(
      title: 'Devir istekleri',
      icon: Icons.swap_horiz,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          // Keyed so a tile's busy state does not move to the next request
          // when one is answered and leaves the list.
          for (final t in list) _IncomingTile(key: ValueKey(t.petId), transfer: t),
          Text(
            petvetNote,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _IncomingTile extends ConsumerStatefulWidget {
  const _IncomingTile({super.key, required this.transfer});

  final TransferRequest transfer;

  @override
  ConsumerState<_IncomingTile> createState() => _IncomingTileState();
}

class _IncomingTileState extends ConsumerState<_IncomingTile> {
  bool _busy = false;

  Future<void> _answer({required bool accept}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final repo = ref.read(transferRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (accept) {
        await repo.acceptTransfer(widget.transfer.petId);
      } else {
        await repo.rejectTransfer(widget.transfer.petId);
      }
      messenger.showSnackBar(SnackBar(
        content: Text(accept
            ? 'Hayvan artık senin listende.'
            : 'Devir isteği reddedildi.'),
      ));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(
        content: Text('İşlem tamamlanamadı. Lütfen tekrar dene.'),
      ));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.transfer;
    final pet = ref.watch(petProvider(t.petId)).value;
    final sender = ref.watch(userProvider(t.fromOwnerId)).value;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              PetAvatar(petId: t.petId, radius: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(pet?.name ?? '', style: theme.textTheme.titleMedium),
                    if (pet != null)
                      Text(
                        '${speciesLabels[pet.species]} · ${breedLabel(pet.breed)}',
                      ),
                    Text(
                      '${sender?.name ?? ''} sana devretmek istiyor.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : () => _answer(accept: false),
                  child: const Text('Reddet'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: _busy ? null : () => _answer(accept: true),
                  child: const Text('Kabul et'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
