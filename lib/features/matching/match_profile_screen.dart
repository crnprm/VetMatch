import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/age.dart';
import '../../core/date_format.dart';
import '../../core/router.dart';
import '../../data/models/health_record.dart';
import '../../data/models/match_request.dart';
import '../../data/models/pet.dart';
import '../../domain/match_rules.dart';
import '../../providers/match_providers.dart';
import '../../providers/pet_providers.dart';
import '../../providers/repository_providers.dart';
import '../../providers/transfer_providers.dart';
import '../pets/pet_labels.dart';
import 'match_widgets.dart';

/// Another owner's pet as seen while matching [myPetId]: photo, quick facts,
/// approved health records, and what you can do about it at the bottom.
class MatchProfileScreen extends ConsumerWidget {
  const MatchProfileScreen({
    super.key,
    required this.myPetId,
    required this.otherPetId,
  });

  final String myPetId;
  final String otherPetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(petProvider(otherPetId))) {
      AsyncData(value: final pet?) => Column(
          crossAxisAlignment: .stretch,
          children: [
            Expanded(child: _Details(pet: pet)),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: _BottomActions(myPetId: myPetId, other: pet),
              ),
            ),
          ],
        ),
      AsyncData() => const Center(child: Text('Hayvan bulunamadı.')),
      AsyncError() => const Center(child: Text('Hayvan bilgileri yüklenemedi.')),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.pet});

  final Pet pet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final photo = ref.watch(petPhotoProvider(pet.id)).value;
    final records = [
      for (final r in ref.watch(petRecordsProvider(pet.id)).value ?? const <HealthRecord>[])
        if (r.status == HealthStatus.approved) r,
    ];
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
          child: Container(
            height: 300,
            color: theme.colorScheme.primaryContainer,
            child: photo == null
                ? Icon(Icons.pets, size: 96, color: theme.colorScheme.onPrimaryContainer)
                : Image.memory(base64Decode(photo.imageBase64), fit: BoxFit.cover),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Text(pet.name, style: theme.textTheme.headlineMedium),
              Text(
                breedLabel(pet.breed),
                style: theme.textTheme.bodyLarge
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _Fact(
                      icon: pet.sex == Sex.female ? Icons.female : Icons.male,
                      label: 'Cinsiyet',
                      value: sexLabels[pet.sex]!,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Fact(
                      icon: Icons.cake_outlined,
                      label: 'Yaş',
                      value: formatAge(pet.birthDate, DateTime.now()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Fact(
                      icon: Icons.medical_services_outlined,
                      label: 'Kısırlaştırılmış',
                      value: pet.neutered ? 'Evet' : 'Hayır',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Sağlık kayıtları', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              if (records.isEmpty) const Text('Onaylanmış sağlık kaydı yok.'),
              for (final r in records) _RecordCard(record: r),
            ],
          ),
        ),
      ],
    );
  }
}

/// Square tile: icon, small label, value.
class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = theme.colorScheme.onPrimary;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: on),
          const SizedBox(height: 6),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(color: on),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            value,
            style: theme.textTheme.titleSmall
                ?.copyWith(color: on, fontWeight: FontWeight.w700),
            textAlign: .center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.record});

  final HealthRecord record;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final until = record.validUntil;
    final expired = until != null && until.isBefore(DateTime.now());
    final small = theme.textTheme.bodySmall;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(testLabel(record.testType), style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  record.approvedAt == null ? '' : 'Onay: ${formatDate(record.approvedAt!)}',
                  style: small,
                ),
              ),
              if (until != null)
                Text(
                  expired
                      ? 'Süresi doldu: ${formatDate(until)}'
                      : 'Geçerli: ${formatDate(until)}',
                  style: small?.copyWith(color: expired ? theme.colorScheme.error : null),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Accept/reject, waiting, contact details, or for a candidate: Geç / İstek.
class _BottomActions extends ConsumerStatefulWidget {
  const _BottomActions({required this.myPetId, required this.other});

  final String myPetId;
  final Pet other;

  @override
  ConsumerState<_BottomActions> createState() => _BottomActionsState();
}

class _BottomActionsState extends ConsumerState<_BottomActions> {
  bool _busy = false;

  Future<void> _send() async {
    final mine = await ref.read(petProvider(widget.myPetId).future);
    if (mine == null || !mounted) return;
    setState(() => _busy = true);
    await runMatchAction(
      context,
      () => ref
          .read(matchRepositoryProvider)
          .sendRequest(fromPet: mine, toPet: widget.other),
      'İstek gönderildi. Yanıt bekleniyor.',
    );
    if (mounted) setState(() => _busy = false);
  }

  void _skip() {
    ref.read(skippedCandidatesProvider.notifier).skip(widget.myPetId, widget.other.id);
    context.go(matchPetPath(widget.myPetId));
  }

  @override
  Widget build(BuildContext context) {
    bool open(MatchRequest r) =>
        r.status == MatchStatus.pending || r.status == MatchStatus.accepted;
    final inId = MatchRequest.idFor(widget.other.id, widget.myPetId);
    final outId = MatchRequest.idFor(widget.myPetId, widget.other.id);
    final incoming = ref
        .watch(incomingRequestsProvider)
        .value
        ?.where((r) => r.id == inId && open(r))
        .firstOrNull;
    final outgoing = ref
        .watch(outgoingRequestsProvider)
        .value
        ?.where((r) => r.id == outId && open(r))
        .firstOrNull;

    if (incoming != null) {
      return RequestActions(key: ValueKey(inId), request: incoming, incoming: true);
    }
    if (outgoing != null) {
      return RequestActions(key: ValueKey(outId), request: outgoing, incoming: false);
    }
    final skip = OutlinedButton(
      onPressed: _busy ? null : _skip,
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      child: const Text('Geç'),
    );
    // A rejected request can't be sent again until the wait is over, unless
    // the receiver allowed it.
    final rejected = ref
        .watch(outgoingRequestsProvider)
        .value
        ?.where((r) => r.id == outId && r.status == MatchStatus.rejected)
        .firstOrNull;
    if (rejected != null && !canSend(rejected, DateTime.now())) {
      final theme = Theme.of(context);
      return Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(
            'İsteğin reddedildi. ${formatDate(rejected.rejectedAt!.add(resendWait))} '
            'tarihinden sonra tekrar gönderebilirsin.',
            textAlign: .center,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          skip,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: skip),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton(
            onPressed: _busy ? null : _send,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: const Text('İstek gönder'),
          ),
        ),
      ],
    );
  }
}
