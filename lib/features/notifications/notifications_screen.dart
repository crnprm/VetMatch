import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/date_format.dart';
import '../../core/router.dart';
import '../../providers/session_providers.dart';
import '../../providers/transfer_providers.dart';
import '../pets/pet_labels.dart';
import 'notification_providers.dart';
import 'owner_notifications.dart';

/// The owner's notifications, unseen ones under "Yeni". Opening the page
/// marks everything seen, but items stay under "Yeni" until it is left.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  late final Set<String> _seenAtOpen = ref.read(seenNotificationsProvider);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final list = ref.watch(ownerNotificationsProvider);
    final seen = ref.watch(seenNotificationsProvider);
    if (list.any((n) => !seen.contains(n.key))) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(seenNotificationsProvider.notifier).markSeen(list.map((n) => n.key));
        }
      });
    }
    final fresh = [for (final n in list) if (!_seenAtOpen.contains(n.key)) n];
    final older = [for (final n in list) if (_seenAtOpen.contains(n.key)) n];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text('Bildirimler', style: theme.textTheme.headlineSmall),
        if (list.isEmpty) const _Empty(),
        if (fresh.isNotEmpty) ...[
          const _GroupTitle('Yeni'),
          for (final n in fresh) _NotificationTile(notification: n, isNew: true),
        ],
        if (older.isNotEmpty) ...[
          const _GroupTitle('Önceki'),
          for (final n in older) _NotificationTile(notification: n, isNew: false),
        ],
        if (list.isNotEmpty)
          Align(
            alignment: .centerRight,
            child: TextButton.icon(
              onPressed: () => _clearAll(list),
              icon: const Icon(Icons.delete_sweep_outlined, size: 18),
              label: const Text('Bildirimleri temizle'),
            ),
          ),
      ],
    );
  }

  Future<void> _clearAll(List<OwnerNotification> list) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bildirimler temizlensin mi?'),
        content: Text('${list.length} bildirimin hepsi silinecek.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Temizle'),
          ),
        ],
      ),
    );
    if (ok == true) {
      ref.read(deletedNotificationsProvider.notifier).delete(list.map((n) => n.key));
    }
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 120),
      child: Column(
        children: [
          Icon(
            Icons.notifications_none,
            size: 56,
            color: theme.colorScheme.primary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 8),
          Text('Henüz bildirimin yok', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Belgen onaylandığında ya da biri hayvanınla eşleşmek istediğinde '
            'burada görürsün.',
            textAlign: .center,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  const _NotificationTile({required this.notification, required this.isNew});

  final OwnerNotification notification;
  final bool isNew;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = notification;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pet = ref.watch(petProvider(n.petId)).value?.name ?? '';
    final otherPet =
        n.otherPetId == null ? '' : ref.watch(petProvider(n.otherPetId!)).value?.name ?? '';
    final otherUser =
        n.otherUserId == null ? '' : ref.watch(userProvider(n.otherUserId!)).value?.name ?? '';
    final clinics = ref.watch(clinicsProvider).value ?? const [];
    final record = n.record;
    final clinic = record == null
        ? null
        : clinics.where((c) => c.id == record.clinicId).firstOrNull?.name;

    const bold = TextStyle(fontWeight: FontWeight.w700);
    final (IconData icon, Color iconColor, List<InlineSpan> text, String? footer) =
        switch (n.kind) {
      NotificationKind.approved => (
          Icons.check,
          Colors.green.shade700,
          [
            TextSpan(text: pet, style: bold),
            TextSpan(text: ' · ${testLabel(record!.testType)} belgen onaylandı.'),
            if (record.validUntil != null)
              TextSpan(text: ' ${formatDate(record.validUntil!)} tarihine kadar geçerli.'),
          ],
          null,
        ),
      NotificationKind.rejected => (
          Icons.close,
          colors.error,
          [
            TextSpan(text: pet, style: bold),
            TextSpan(text: ' · ${testLabel(record!.testType)} belgen reddedildi'),
            if (record.rejectionReason != null) ...[
              const TextSpan(text: ': '),
              TextSpan(
                text: '"${record.rejectionReason}"',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
            const TextSpan(text: '. Yeniden yükleyebilirsin.'),
          ],
          clinic,
        ),
      NotificationKind.matchRequest => (
          Icons.favorite,
          colors.primary,
          [
            TextSpan(text: otherPet, style: bold),
            const TextSpan(text: ', '),
            TextSpan(text: pet, style: bold),
            const TextSpan(text: ' ile eşleşmek istiyor.'),
          ],
          null,
        ),
      NotificationKind.matchAccepted => (
          Icons.favorite,
          Colors.green.shade700,
          [
            TextSpan(text: pet, style: bold),
            const TextSpan(text: ' ile '),
            TextSpan(text: otherPet, style: bold),
            const TextSpan(text: ' eşleşti. İletişim bilgileri açıldı.'),
          ],
          'Eşleşme',
        ),
      NotificationKind.transfer => (
          Icons.swap_horiz,
          colors.primary,
          [
            TextSpan(text: otherUser, style: bold),
            const TextSpan(text: ' sana '),
            TextSpan(text: pet, style: bold),
            const TextSpan(text: ' adlı hayvanı devretmek istiyor.'),
          ],
          null,
        ),
    };
    final subline = n.showTime ? formatDaysAgo(n.time, DateTime.now()) : footer;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isNew ? colors.primaryContainer : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push(switch (n.kind) {
            NotificationKind.approved || NotificationKind.rejected => petPath(n.petId),
            NotificationKind.matchRequest => incomingPath(n.petId),
            NotificationKind.matchAccepted => matchProfilePath(n.petId, n.otherPetId!),
            NotificationKind.transfer => petsPath,
          }),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
            child: Row(
              crossAxisAlignment: .start,
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: colors.surface,
                  child: Icon(icon, size: 20, color: iconColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      Text.rich(TextSpan(children: text), style: theme.textTheme.bodyMedium),
                      if (subline != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          subline,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
                if (isNew)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, top: 6),
                    child: CircleAvatar(radius: 4, backgroundColor: colors.primary),
                  ),
                IconButton(
                  tooltip: 'Bildirimi sil',
                  visualDensity: VisualDensity.compact,
                  iconSize: 20,
                  color: colors.onSurfaceVariant,
                  onPressed: () =>
                      ref.read(deletedNotificationsProvider.notifier).delete([n.key]),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
