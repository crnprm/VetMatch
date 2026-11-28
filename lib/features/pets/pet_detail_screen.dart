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
import '../common/info_section.dart';
import 'pet_avatar.dart';
import 'pet_labels.dart';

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

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            PetAvatar(petId: pet.id, radius: 40),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(pet.name, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  Text(
                    '${speciesLabels[pet.species]} · ${breedLabel(pet.breed)}',
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'Düzenle',
              onPressed: () => context.go(editPetPath(pet.id)),
              icon: const Icon(Icons.edit_outlined),
            ),
          ],
        ),
        const SizedBox(height: 16),
        InfoSection(
          title: 'Bilgiler',
          icon: Icons.info_outline,
          child: _PetInfo(pet: pet),
        ),
        InfoSection(
          title: 'Sağlık belgeleri',
          icon: Icons.assignment_outlined,
          child: _HealthRecords(pet: pet),
        ),
        InfoSection(
          title: 'Devir',
          icon: Icons.swap_horiz,
          child: _Transfer(pet: pet),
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
    if (pending == null) {
      return Column(
        crossAxisAlignment: .stretch,
        children: [
          Text('${pet.name} adlı hayvanı başka bir hayvan sahibine devredebilirsin.'),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => context.go(transferPath(pet.id)),
            icon: const Icon(Icons.swap_horiz),
            label: const Text('Devret'),
          ),
        ],
      );
    }
    final receiver = ref.watch(userProvider(pending.toOwnerId)).value;
    return Row(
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
    );
  }
}

class _PetInfo extends StatelessWidget {
  const _PetInfo({required this.pet});

  final Pet pet;

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('Tür', speciesLabels[pet.species]!),
      ('Irk', breedLabel(pet.breed)),
      ('Cinsiyet', sexLabels[pet.sex]!),
      ('Yaş', formatAge(pet.birthDate, DateTime.now())),
      ('Doğum tarihi', formatDate(pet.birthDate)),
      ('Kısırlaştırılmış', pet.neutered ? 'Evet' : 'Hayır'),
      ('Çip numarası', pet.chipNo),
    ];
    final labelStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        );
    return Column(
      children: [
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: .start,
              children: [
                SizedBox(width: 130, child: Text(label, style: labelStyle)),
                Expanded(child: Text(value)),
              ],
            ),
          ),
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

    final records = switch (ref.watch(petRecordsProvider(pet.id))) {
      AsyncData(value: final list) when list.isEmpty =>
        const Text('Henüz sağlık belgesi yok.'),
      AsyncData(value: final list) => Column(
          crossAxisAlignment: .start,
          children: [
            for (final r in list)
              _RecordTile(record: r, clinicName: clinicName(r.clinicId)),
          ],
        ),
      AsyncError() => const Text('Sağlık belgeleri yüklenemedi.'),
      _ => const LinearProgressIndicator(),
    };

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        records,
        const SizedBox(height: 12),
        if (needsTests)
          OutlinedButton.icon(
            onPressed: () => context.go(uploadHealthPath(pet.id)),
            icon: const Icon(Icons.upload_file_outlined),
            label: const Text('Belge yükle'),
          )
        else
          Text(
            'Bu ırk için gerekli test tanımlı değil.',
            style: Theme.of(context).textTheme.bodySmall,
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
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
      ),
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
