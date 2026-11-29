import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/date_format.dart';
import '../../core/router.dart';
import '../../data/models/health_record.dart';
import '../../providers/session_providers.dart';
import '../../providers/vet_providers.dart';
import 'record_box.dart';

/// Greeting, then one box per status: pending, approved, rejected.
class VetHomeScreen extends ConsumerWidget {
  const VetHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final records = ref.watch(vetRecordsProvider);
    final clinics = ref.watch(clinicsProvider).value ?? const [];
    final clinicName = clinics.where((c) => c.id == user?.clinicId).firstOrNull?.name;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        Text('Merhaba, ${user?.name ?? ''}', style: theme.textTheme.headlineSmall),
        if (clinicName != null) ...[
          const SizedBox(height: 4),
          Text(
            clinicName,
            style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: 20),
        switch (records) {
          AsyncData(value: final all) => Column(
            children: [
              for (final box in RecordBox.values) ...[
                _BoxCard(box: box, records: box.pick(all)),
                const SizedBox(height: 12),
              ],
            ],
          ),
          AsyncError() => const Text('Belgeler yüklenemedi.'),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ],
    );
  }
}

class _BoxCard extends StatelessWidget {
  const _BoxCard({required this.box, required this.records});

  final RecordBox box;
  final List<HealthRecord> records;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final highlighted = box == RecordBox.pending;
    final foreground = highlighted ? colors.onPrimary : colors.onSurface;
    final subtle = highlighted ? colors.onPrimary.withValues(alpha: 0.85) : colors.onSurfaceVariant;
    final (icon, iconColor) = switch (box) {
      RecordBox.pending => (Icons.hourglass_top, colors.onPrimary),
      RecordBox.approved => (Icons.check, Colors.green.shade700),
      RecordBox.rejected => (Icons.close, colors.error),
    };

    return Material(
      color: highlighted ? colors.primary : colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push(vetRecordsPath(box)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: highlighted
                    ? colors.onPrimary.withValues(alpha: 0.2)
                    : colors.primaryContainer,
                child: Icon(icon, color: iconColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(
                      box.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(_subtitle(), style: theme.textTheme.bodySmall?.copyWith(color: subtle)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${records.length}',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: records.isEmpty && !highlighted ? subtle : foreground,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _subtitle() {
    final now = DateTime.now();
    if (records.isEmpty) {
      return switch (box) {
        RecordBox.pending => 'Şu an bekleyen belge yok',
        RecordBox.approved => 'Henüz onayladığın belge yok',
        RecordBox.rejected => 'Henüz reddettiğin belge yok',
      };
    }
    return switch (box) {
      // Pending is sorted oldest first, the others newest first.
      RecordBox.pending => 'En eskisi ${formatDaysAgo(records.first.createdAt, now)} geldi',
      RecordBox.approved =>
        'Son onay: '
            '${formatDaysAgo(records.first.approvedAt ?? records.first.createdAt, now)}',
      RecordBox.rejected => 'Red sebebi sahibine gösterilir',
    };
  }
}
