import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/age.dart';
import '../../core/date_format.dart';
import '../../core/router.dart';
import '../../data/models/health_record.dart';
import '../../data/models/pet.dart';
import '../../providers/pet_providers.dart';
import '../../providers/repository_providers.dart';
import '../../providers/session_providers.dart';
import '../../providers/transfer_providers.dart';
import '../clinics/clinic_labels.dart';
import 'pet_avatar.dart';
import 'pet_labels.dart';

/// Big centred photo and name, two quick facts, then grouped sections.
class PetDetailScreen extends ConsumerWidget {
  const PetDetailScreen({super.key, required this.petId});

  final String petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pets = ref.watch(myPetsProvider);
    if (pets.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final pet = pets.value?.where((p) => p.id == petId).firstOrNull;
    if (pet == null) {
      return const Center(child: Text('Hayvan bulunamadı.'));
    }
    final theme = Theme.of(context);
    const sectionGap = SizedBox(height: 24);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => context.go(editPetPath(pet.id)),
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.edit_outlined, size: 20),
            label: const Text('Düzenle'),
          ),
        ),
        Center(child: PetAvatar(petId: pet.id, radius: 88)),
        const SizedBox(height: 16),
        Text(
          pet.name,
          textAlign: .center,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: 4),
        Text(
          '${speciesLabels[pet.species]} · ${breedLabel(pet.breed)}',
          textAlign: .center,
          style: theme.textTheme.bodyLarge
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _Pill(
                label: 'Yaş',
                value: formatAge(pet.birthDate, DateTime.now()),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: _Pill(label: 'Cinsiyet', value: sexLabels[pet.sex]!)),
          ],
        ),
        sectionGap,
        const _SectionHeader(title: 'Bilgiler'),
        _Group(children: [
          _InfoRow('Doğum tarihi', formatDate(pet.birthDate)),
          _InfoRow('Kısırlaştırılmış', pet.neutered ? 'Evet' : 'Hayır'),
          _InfoRow('Çip numarası', pet.chipNo),
        ]),
        sectionGap,
        _HealthRecords(pet: pet),
        sectionGap,
        _Transfer(pet: pet),
      ],
    );
  }
}

/// "Yaş  2 yaş 8 ay" in a rounded box.
class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text.rich(
        TextSpan(children: [
          TextSpan(
            text: '$label  ',
            style: TextStyle(color: theme.colorScheme.primary),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ]),
        textAlign: .center,
        style: theme.textTheme.titleMedium,
      ),
    );
  }
}

/// Section title on the left, an optional action on the right.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
          if (action != null)
            TextButton.icon(
              onPressed: onAction,
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.add_circle),
              label: Text(action!),
            ),
        ],
      ),
    );
  }
}

/// Rows in one rounded grey box, split by thin lines.
class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0)
              Divider(height: 1, indent: 16, endIndent: 16, color: colors.outlineVariant),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: child,
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
        const SizedBox(width: 12),
        Text(
          value,
          style: theme.textTheme.bodyLarge
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _Transfer extends ConsumerWidget {
  const _Transfer({required this.pet});

  final Pet pet;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(transferRepositoryProvider).cancelTransfer(pet.id);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Devir isteği iptal edilemedi. Lütfen tekrar dene.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(outgoingTransfersProvider).value?[pet.id];
    final receiver = pending == null
        ? null
        : ref.watch(userProvider(pending.toOwnerId)).value;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _SectionHeader(
          title: 'Devir',
          action: pending == null ? 'Devret' : null,
          onAction: () => context.go(transferPath(pet.id)),
        ),
        _Group(children: [
          if (pending == null)
            Text('${pet.name} adlı hayvanı başka bir hayvan sahibine devredebilirsin.')
          else
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Devir isteği gönderildi: ${receiver?.name ?? ''}. Yanıt bekleniyor.',
                    style: TextStyle(color: Colors.orange.shade800),
                  ),
                ),
                TextButton(
                  onPressed: () => _cancel(context, ref),
                  child: const Text('İptal et'),
                ),
              ],
            ),
        ]),
      ],
    );
  }
}

class _HealthRecords extends ConsumerWidget {
  const _HealthRecords({required this.pet});

  final Pet pet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clinics = ref.watch(clinicsProvider).value ?? const [];
    String clinicName(String id) =>
        clinics.where((c) => c.id == id).firstOrNull?.name ?? '';
    final rule = ref.watch(breedRulesProvider).value?[pet.breed];
    final needsTests = rule != null && rule.requiredTests.isNotEmpty;

    final rows = switch (ref.watch(petRecordsProvider(pet.id))) {
      AsyncData(value: final list) when list.isEmpty =>
        [const Text('Henüz sağlık belgesi yok.')],
      AsyncData(value: final list) => [
          for (final r in list)
            _RecordTile(record: r, clinicName: clinicName(r.clinicId)),
        ],
      AsyncError() => [const Text('Sağlık belgeleri yüklenemedi.')],
      _ => [const LinearProgressIndicator()],
    };

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _SectionHeader(
          title: 'Sağlık belgeleri',
          action: needsTests ? 'Belge yükle' : null,
          onAction: () => context.go(uploadHealthPath(pet.id)),
        ),
        _Group(children: rows),
        if (!needsTests)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4),
            child: Text(
              'Bu ırk için gerekli test tanımlı değil.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

class _RecordTile extends ConsumerWidget {
  const _RecordTile({required this.record, required this.clinicName});

  final HealthRecord record;
  final String clinicName;

  Future<void> _withdraw(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Belgeyi geri çek'),
        content: const Text(
          'Belge veteriner onayından çıkarılacak. Daha sonra yeniden yükleyebilirsin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Geri çek'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(healthRepositoryProvider).withdrawRecord(record.id);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Belge geri çekilemedi. Lütfen tekrar dene.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final (status, color) = _status(record, theme.colorScheme);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Text(testLabel(record.testType), style: theme.textTheme.titleSmall),
              if (clinicName.isNotEmpty)
                Text(clinicName, style: theme.textTheme.bodySmall),
              const SizedBox(height: 2),
              Text(status, style: TextStyle(color: color)),
            ],
          ),
        ),
        if (record.status == HealthStatus.pending)
          TextButton(
            onPressed: () => _withdraw(context, ref),
            child: const Text('Geri çek'),
          ),
      ],
    );
  }

  /// "Expired" is not stored; it is derived from `validUntil` (PLAN.md).
  static (String, Color) _status(HealthRecord r, ColorScheme colors) {
    return switch (r.status) {
      HealthStatus.approved
          when r.validUntil != null && r.validUntil!.isBefore(DateTime.now()) =>
        ('Süresi doldu (${formatDate(r.validUntil!)})', colors.error),
      HealthStatus.approved => (
          r.validUntil == null
              ? 'Onaylandı'
              : 'Onaylandı · ${formatDate(r.validUntil!)} tarihine kadar geçerli',
          Colors.green.shade700,
        ),
      HealthStatus.pending => ('Veteriner onayı bekliyor', Colors.orange.shade800),
      HealthStatus.rejected => (
          r.rejectionReason == null
              ? 'Reddedildi'
              : 'Reddedildi: ${r.rejectionReason}',
          colors.error,
        ),
      HealthStatus.withdrawn => ('Geri çekildi', colors.onSurfaceVariant),
    };
  }
}
