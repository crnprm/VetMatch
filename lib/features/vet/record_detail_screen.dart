import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/age.dart';
import '../../core/date_format.dart';
import '../../data/models/health_record.dart';
import '../../data/models/pet.dart';
import '../../providers/pet_providers.dart';
import '../../providers/repository_providers.dart';
import '../../providers/transfer_providers.dart';
import '../../providers/vet_providers.dart';
import '../common/grouped.dart';
import '../pets/pet_avatar.dart';
import '../pets/pet_labels.dart';
import 'record_box.dart';

/// One record sent to the vet: the pet, the document image and, while it is
/// pending, Reject / Approve at the bottom.
class RecordDetailScreen extends ConsumerWidget {
  const RecordDetailScreen({super.key, required this.recordId});

  final String recordId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(vetRecordsProvider);
    if (records.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final record = records.value?.where((r) => r.id == recordId).firstOrNull;
    final pet = record == null ? null : ref.watch(petProvider(record.petId));
    if (record == null || pet == null) {
      return const Center(child: Text('Belge bulunamadı.'));
    }
    if (pet.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (pet.value == null) {
      return const Center(child: Text('Belge bulunamadı.'));
    }

    return Column(
      children: [
        Expanded(
          child: _Details(record: record, pet: pet.value!),
        ),
        if (record.status == HealthStatus.pending) _DecisionBar(record: record, pet: pet.value!),
      ],
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.record, required this.pet});

  final HealthRecord record;
  final Pet pet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final owner = ref.watch(userProvider(record.ownerId)).value;
    final months = validityMonths(ref, pet, record.testType);
    final (status, statusColor) = recordStatus(record, theme.colorScheme, now);
    const gap = SizedBox(height: 24);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Row(
          children: [
            PetAvatar(petId: pet.id, radius: 32),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(pet.name, style: theme.textTheme.headlineSmall),
                  Text(
                    [breedLabel(pet.breed), if (owner != null) 'Sahibi: ${owner.name}'].join(' · '),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            InfoPill(label: 'Cinsiyet', value: sexLabels[pet.sex]!),
            InfoPill(label: 'Yaş', value: formatAge(pet.birthDate, now)),
            InfoPill(label: 'Kısır', value: pet.neutered ? 'Evet' : 'Hayır'),
          ],
        ),
        gap,
        const SectionHeader(title: 'Test'),
        InfoGroup(
          children: [
            Text(testLabel(record.testType), style: theme.textTheme.titleSmall),
            if (record.status != HealthStatus.pending)
              Text(status, style: TextStyle(color: statusColor)),
          ],
        ),
        gap,
        const SectionHeader(title: 'Belge'),
        _DocumentImage(recordId: record.id),
        gap,
        InfoGroup(
          children: [
            InfoRow('Çip numarası', pet.chipNo),
            InfoRow('Doğum tarihi', formatDate(pet.birthDate)),
            InfoRow('Gönderildi', formatDate(record.createdAt)),
            if (record.status == HealthStatus.pending && months != null)
              InfoRow('Geçerlilik süresi', '$months ay'),
            if (record.approvedAt != null) InfoRow('Onay tarihi', formatDate(record.approvedAt!)),
            if (record.validUntil != null)
              InfoRow('Geçerlilik bitişi', formatDate(record.validUntil!)),
            if (record.rejectionReason != null) InfoRow('Red sebebi', record.rejectionReason!),
          ],
        ),
      ],
    );
  }
}

/// Months the breed rule gives this test, or null when no rule covers it.
int? validityMonths(WidgetRef ref, Pet pet, String testType) {
  final rule = ref.watch(breedRulesProvider).value?[pet.breed];
  return rule?.requiredTests.where((t) => t.testType == testType).firstOrNull?.validityMonths;
}

class _DocumentImage extends ConsumerWidget {
  const _DocumentImage({required this.recordId});

  final String recordId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final doc = ref.watch(healthDocumentProvider(recordId));
    final box = BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: colors.outlineVariant),
    );
    return switch (doc) {
      AsyncData(value: final d?) => Builder(
        builder: (context) {
          final bytes = base64Decode(d.imageBase64);
          return GestureDetector(
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => _FullScreenImage(bytes: bytes),
            ),
            child: Container(
              height: 260,
              decoration: box,
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.memory(bytes, fit: BoxFit.contain),
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.onSurface.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        child: Text(
                          'Büyütmek için dokun',
                          style: TextStyle(color: colors.surface, fontSize: 12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      AsyncData() || AsyncError() => Container(
        height: 120,
        decoration: box,
        alignment: Alignment.center,
        child: const Text('Belge görseli açılamadı.'),
      ),
      _ => Container(
        height: 260,
        decoration: box,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(),
      ),
    };
  }
}

/// Zoom and pan with two fingers; the close button returns to the record.
class _FullScreenImage extends StatelessWidget {
  const _FullScreenImage({required this.bytes});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(maxScale: 6, child: Center(child: Image.memory(bytes))),
          ),
          SafeArea(
            child: IconButton(
              tooltip: 'Kapat',
              color: Colors.white,
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _DecisionBar extends ConsumerStatefulWidget {
  const _DecisionBar({required this.record, required this.pet});

  final HealthRecord record;
  final Pet pet;

  @override
  ConsumerState<_DecisionBar> createState() => _DecisionBarState();
}

class _DecisionBarState extends ConsumerState<_DecisionBar> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
      context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('İşlem yapılamadı. Lütfen tekrar dene.')));
    }
  }

  Future<void> _approve() async {
    final months = validityMonths(ref, widget.pet, widget.record.testType) ?? 12;
    final now = DateTime.now();
    final validUntil = await showDialog<DateTime>(
      context: context,
      builder: (_) => _ApproveDialog(initial: DateTime(now.year, now.month + months, now.day)),
    );
    if (validUntil == null) return;
    await _run(
      () => ref
          .read(healthRepositoryProvider)
          .approveRecord(widget.record.id, validUntil: validUntil),
      'Belge onaylandı.',
    );
  }

  Future<void> _reject() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _RejectDialog(),
    );
    if (reason == null) return;
    await _run(
      () => ref.read(healthRepositoryProvider).rejectRecord(widget.record.id, reason: reason),
      'Belge reddedildi.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = ButtonStyle(minimumSize: WidgetStateProperty.all(const Size.fromHeight(48)));
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : _reject,
                  style: style,
                  child: const Text('Reddet'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _busy ? null : _approve,
                  style: style,
                  child: const Text('Onayla'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks until when the approval is valid; starts from the breed rule.
class _ApproveDialog extends StatefulWidget {
  const _ApproveDialog({required this.initial});

  final DateTime initial;

  @override
  State<_ApproveDialog> createState() => _ApproveDialogState();
}

class _ApproveDialogState extends State<_ApproveDialog> {
  late DateTime _validUntil = widget.initial;

  Future<void> _pick() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _validUntil,
      firstDate: now.add(const Duration(days: 1)),
      lastDate: DateTime(now.year + 10, now.month, now.day),
      helpText: 'Geçerlilik bitişi',
      cancelText: 'Vazgeç',
      confirmText: 'Seç',
      // The picker's own text entry adds no dots between day, month and year.
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (picked != null) setState(() => _validUntil = picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Belgeyi onayla'),
      content: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .start,
        children: [
          const Text('Onay şu tarihe kadar geçerli olacak:'),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(formatDate(_validUntil), style: theme.textTheme.titleLarge),
              const Spacer(),
              TextButton(onPressed: _pick, child: const Text('Değiştir')),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
        FilledButton(
          onPressed: () => Navigator.pop(context, _validUntil),
          child: const Text('Onayla'),
        ),
      ],
    );
  }
}

/// A reason is required; the owner sees it and can upload again.
class _RejectDialog extends StatefulWidget {
  const _RejectDialog();

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _reason.text.trim();
    return AlertDialog(
      title: const Text('Belgeyi reddet'),
      content: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .start,
        children: [
          const Text('Sebebi hayvan sahibi görecek ve belgeyi yeniden yükleyebilecek.'),
          const SizedBox(height: 12),
          TextField(
            controller: _reason,
            autofocus: true,
            maxLength: 120,
            minLines: 2,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Red sebebi',
              hintText: 'Ör. Rapor okunmuyor',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
        FilledButton(
          onPressed: text.isEmpty ? null : () => Navigator.pop(context, text),
          child: const Text('Reddet'),
        ),
      ],
    );
  }
}
