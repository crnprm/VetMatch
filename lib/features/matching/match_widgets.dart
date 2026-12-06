import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/age.dart';
import '../../data/models/contact.dart';
import '../../data/models/match_request.dart';
import '../../data/models/pet.dart';
import '../../data/repositories/repository_exception.dart';
import '../../providers/match_providers.dart';
import '../../providers/repository_providers.dart';
import '../../providers/transfer_providers.dart';
import '../pets/pet_avatar.dart';
import '../pets/pet_labels.dart';

/// "Sfenks · Dişi · 2 yaş".
String petSummary(Pet p) => [
      breedLabel(p.breed),
      sexLabels[p.sex]!,
      formatAge(p.birthDate, DateTime.now()),
    ].join(' · ');

/// Avatar, name and a short summary; [trailing] sits on the right.
class PetRow extends ConsumerWidget {
  const PetRow({super.key, required this.petId, required this.onTap, this.trailing, this.label});

  final String petId;
  final VoidCallback onTap;
  final Widget? trailing;

  /// A short status line, e.g. "Sana istek gönderdi".
  final String? label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final pet = ref.watch(petProvider(petId)).value;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            PetAvatar(petId: petId, radius: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    pet?.name ?? '',
                    style: theme.textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    pet == null ? '' : petSummary(pet),
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (label != null)
                    Text(
                      label!,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Runs a repository call and reports the result in a snackbar.
Future<void> runMatchAction(
  BuildContext context,
  Future<void> Function() action,
  String done,
) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    messenger.showSnackBar(SnackBar(content: Text(done)));
  } on RepositoryException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('İşlem tamamlanamadı. Lütfen tekrar dene.')),
    );
  }
}

/// What can be done with a request: accept/reject when it came to you,
/// wait/withdraw when you sent it, contact details once matched.
/// [compact] is the short form used in lists.
class RequestActions extends ConsumerStatefulWidget {
  const RequestActions({
    super.key,
    required this.request,
    required this.incoming,
    this.compact = false,
  });

  final MatchRequest request;

  /// True when the signed-in user received it.
  final bool incoming;
  final bool compact;

  @override
  ConsumerState<RequestActions> createState() => _RequestActionsState();
}

class _RequestActionsState extends ConsumerState<RequestActions> {
  bool _busy = false;

  MatchRequest get _r => widget.request;

  Future<void> _run(Future<void> Function() action, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    await runMatchAction(context, action, done);
    if (mounted) setState(() => _busy = false);
  }

  void _accept() => _run(
        () async {
          await ref.read(matchRepositoryProvider).acceptRequest(_r.id);
          // The contact share exists only now that the write is done.
          ref.invalidate(contactProvider(_r.fromOwnerId));
        },
        'Eşleştiniz! İletişim bilgileri artık görünür.',
      );

  Future<void> _reject() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('İsteği reddet'),
        content: const Text(
          'Reddedersen aynı istek 30 gün boyunca tekrar gönderilemez. '
          'Engellersen bu kişi sana bir daha istek gönderemez.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'block'),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Reddet ve engelle'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'reject'),
            child: const Text('Reddet'),
          ),
        ],
      ),
    );
    if (choice == null) return;
    final block = choice == 'block';
    await _run(
      () => ref.read(matchRepositoryProvider).rejectRequest(_r.id, block: block),
      block ? 'İstek reddedildi ve kişi engellendi.' : 'İstek reddedildi.',
    );
  }

  Future<void> _withdraw() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('İsteği geri çek'),
        content: const Text(
          'İstek karşı taraftan kaldırılacak. İstediğin zaman yeniden gönderebilirsin.',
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
    if (ok != true) return;
    await _run(
      () => ref.read(matchRepositoryProvider).withdrawRequest(_r.id),
      'İstek geri çekildi.',
    );
  }

  void _allowResend() => _run(
        () => ref.read(matchRepositoryProvider).allowResend(_r.id),
        '30 gün beklemeden tekrar istek gönderebilir.',
      );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final waiting = Colors.orange.shade800;
    switch (_r.status) {
      case MatchStatus.pending when widget.incoming:
        if (widget.compact) {
          return Row(
            mainAxisSize: .min,
            children: [
              IconButton.outlined(
                tooltip: 'Reddet',
                onPressed: _busy ? null : _reject,
                icon: const Icon(Icons.close),
              ),
              IconButton.filled(
                tooltip: 'Kabul et',
                onPressed: _busy ? null : _accept,
                icon: const Icon(Icons.check),
              ),
            ],
          );
        }
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _busy ? null : _reject,
                child: const Text('Reddet'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _busy ? null : _accept,
                child: const Text('Kabul et'),
              ),
            ),
          ],
        );
      case MatchStatus.pending:
        if (widget.compact) {
          return Text('Beklemede', style: TextStyle(color: waiting));
        }
        return Row(
          children: [
            Expanded(
              child: Text('İstek gönderildi, yanıt bekleniyor.',
                  style: TextStyle(color: waiting)),
            ),
            TextButton(
              onPressed: _busy ? null : _withdraw,
              child: const Text('Geri çek'),
            ),
          ],
        );
      case MatchStatus.accepted:
        if (widget.compact) {
          return Text('Eşleşti', style: TextStyle(color: Colors.green.shade700));
        }
        return ContactRow(uid: widget.incoming ? _r.fromOwnerId : _r.toOwnerId);
      case MatchStatus.rejected:
        final rejected = Text('Reddedildi', style: TextStyle(color: colors.error));
        // Only the one who rejected can lift the 30-day wait.
        if (!widget.incoming || widget.compact) return rejected;
        if (_r.resendAllowed) {
          return Text(
            'Reddedildi. Tekrar istek gönderebilir.',
            style: TextStyle(color: colors.onSurfaceVariant),
          );
        }
        return Row(
          children: [
            Expanded(child: rejected),
            TextButton(
              onPressed: _busy ? null : _allowResend,
              child: const Text('Tekrar istemesine izin ver'),
            ),
          ],
        );
      case MatchStatus.cancelled:
        return Text('İptal edildi', style: TextStyle(color: colors.onSurfaceVariant));
      case MatchStatus.withdrawn:
        return Text('Geri çekildi', style: TextStyle(color: colors.onSurfaceVariant));
    }
  }
}

/// Phone, address, and call and WhatsApp buttons; visible only after
/// acceptance.
class ContactRow extends ConsumerWidget {
  const ContactRow({super.key, required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(contactProvider(uid))) {
      AsyncData(value: Contact(:final phone, :final address)) => Column(
          crossAxisAlignment: .stretch,
          children: [
            Text('Telefon: $phone'),
            if (address != null) Text('Adres: $address'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone)),
                    icon: const Icon(Icons.call_outlined),
                    label: const Text('Ara'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => launchUrl(
                      // wa.me wants the number with country code, digits only.
                      Uri.https('wa.me', '/${phone.replaceAll(RegExp(r'\D'), '')}'),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.chat_outlined),
                    label: const Text('WhatsApp'),
                  ),
                ),
              ],
            ),
          ],
        ),
      AsyncData() => const Text('İletişim bilgisi görünmüyor.'),
      AsyncError() => const Text('İletişim bilgisi yüklenemedi.'),
      _ => const LinearProgressIndicator(),
    };
  }
}
