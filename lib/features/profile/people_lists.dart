import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/match_providers.dart';
import '../../providers/profile_providers.dart';
import '../../providers/repository_providers.dart';
import '../../providers/transfer_providers.dart';
import 'user_avatar.dart';

/// People you blocked, each with "Engeli kaldır".
class BlockedScreen extends ConsumerWidget {
  const BlockedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _PeopleList(
      title: 'Engellenenler',
      ids: ref.watch(blockedIdsProvider),
      emptyText: 'Engellediğin kimse yok.',
      actions: (uid) => [
        _ActionButton(
          label: 'Engeli kaldır',
          done: 'Engel kaldırıldı.',
          confirm: 'Bu kişi sana yeniden eşleşme isteği gönderebilecek.',
          action: (me) => ref.read(blockRepositoryProvider).unblock(me, uid),
        ),
      ],
    );
  }
}

/// People who sent too many requests; mark them as fine or block them.
class SpamScreen extends ConsumerWidget {
  const SpamScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _PeopleList(
      title: 'Spam kutusu',
      ids: ref.watch(spamSenderIdsProvider),
      emptyText: 'Spam kutun boş.',
      note: 'Kısa sürede çok fazla istek gönderen kişiler burada toplanır. '
          'İstekleri sen karar verene kadar gelen istekler listende görünmez.',
      actions: (uid) => [
        _ActionButton(
          label: 'Engelle',
          done: 'Kişi engellendi.',
          outlined: true,
          action: (me) => ref.read(blockRepositoryProvider).block(me, uid),
        ),
        const SizedBox(width: 8),
        _ActionButton(
          label: 'Spam değil',
          done: 'Kişi spam kutusundan çıkarıldı.',
          action: (me) => ref.read(matchRepositoryProvider).markNotSpam(me, uid),
        ),
      ],
    );
  }
}

class _PeopleList extends ConsumerWidget {
  const _PeopleList({
    required this.title,
    required this.ids,
    required this.emptyText,
    required this.actions,
    this.note,
  });

  final String title;
  final AsyncValue<Set<String>> ids;
  final String emptyText;
  final String? note;
  final List<Widget> Function(String uid) actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return switch (ids) {
      AsyncData(value: final set) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(title, style: theme.textTheme.titleLarge),
            if (note != null) ...[
              const SizedBox(height: 4),
              Text(note!, style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: 12),
            if (set.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(emptyText, textAlign: .center),
              ),
            for (final uid in set)
              Padding(
                key: ValueKey(uid),
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    UserAvatar(uid: uid, radius: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        ref.watch(userProvider(uid)).value?.name ?? '',
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ...actions(uid),
                  ],
                ),
              ),
          ],
        ),
      AsyncError() => const Center(child: Text('Liste yüklenemedi.')),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

/// Runs [action] for the signed-in user and reports the result.
class _ActionButton extends ConsumerStatefulWidget {
  const _ActionButton({
    required this.label,
    required this.done,
    required this.action,
    this.outlined = false,
    this.confirm,
  });

  final String label;
  final String done;
  final Future<void> Function(String myUid) action;
  final bool outlined;

  /// When set, asked in a dialog before the action runs.
  final String? confirm;

  @override
  ConsumerState<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends ConsumerState<_ActionButton> {
  bool _busy = false;

  Future<void> _run() async {
    final me = ref.read(authStateProvider).value;
    if (_busy || me == null) return;
    final confirm = widget.confirm;
    if (confirm != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('${widget.label}?'),
          content: Text(confirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Vazgeç'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(widget.label),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.action(me);
      messenger.showSnackBar(SnackBar(content: Text(widget.done)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('İşlem tamamlanamadı. Lütfen tekrar dene.')),
      );
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final child = Text(widget.label);
    return widget.outlined
        ? OutlinedButton(onPressed: _busy ? null : _run, child: child)
        : FilledButton.tonal(onPressed: _busy ? null : _run, child: child);
  }
}
