import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import '../../data/models/app_user.dart';
import '../../providers/match_providers.dart';
import '../../providers/pet_providers.dart';
import '../../providers/profile_providers.dart';
import '../../providers/repository_providers.dart';
import '../../providers/session_providers.dart';
import '../common/grouped.dart';
import '../vet/my_clinic_screen.dart';
import 'user_avatar.dart';

/// Owners only; a vet sees their clinic instead. Laid out like the pet page: big photo and name, two quick facts, then
/// grouped sections.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    if (user == null) return const Center(child: CircularProgressIndicator());
    if (user.role == UserRole.vet) return MyClinicScreen(user: user);
    final theme = Theme.of(context);
    final contact = ref.watch(contactProvider(user.id)).value;
    final petCount = ref.watch(myPetsProvider).value?.length ?? 0;
    final blocked = ref.watch(blockedIdsProvider).value?.length ?? 0;
    final spam = ref.watch(spamSenderIdsProvider).value?.length ?? 0;
    const gap = SizedBox(height: 24);
    const none = '—';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => context.push(profileEditPath),
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.edit_outlined, size: 20),
            label: const Text('Düzenle'),
          ),
        ),
        Center(child: UserAvatar(uid: user.id, radius: 72)),
        const SizedBox(height: 16),
        Text(user.name, textAlign: .center, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'Hayvan sahibi',
          textAlign: .center,
          style: theme.textTheme.bodyLarge
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: InfoPill(label: 'Hayvan', value: '$petCount')),
            const SizedBox(width: 12),
            Expanded(child: InfoPill(label: 'İl', value: user.city ?? none)),
          ],
        ),
        gap,
        const SectionHeader(title: 'İletişim'),
        InfoGroup(children: [
          InfoRow('Telefon', contact?.phone ?? none),
          InfoRow('İl / İlçe', _place(user) ?? none),
          if (contact?.address?.trim().isNotEmpty ?? false)
            InfoRow('Açık adres', contact!.address!),
        ]),
        Padding(
          padding: const EdgeInsets.only(top: 8, left: 4),
          child: Text(
            'Telefonunu ve açık adresini sadece eşleştiğin kişiler görür. '
            'İl ve ilçe herkese açıktır.',
            style: theme.textTheme.bodySmall,
          ),
        ),
        gap,
        const SectionHeader(title: 'Hesap'),
        InfoGroup(children: [
          InfoRow(
            'Paylaşım kodu',
            user.shareCode,
            trailing: IconButton(
              tooltip: 'Kopyala',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.copy, size: 20),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: user.shareCode));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Paylaşım kodu kopyalandı.')),
                  );
                }
              },
            ),
          ),
        ]),
        gap,
        const SectionHeader(title: 'Gizlilik'),
        InfoGroup(children: [
          LinkRow(
            label: 'Engellenenler',
            count: blocked,
            onTap: () => context.push(blockedPath),
          ),
          LinkRow(
            label: 'Spam kutusu',
            count: spam,
            onTap: () => context.push(spamPath),
          ),
        ]),
        const SizedBox(height: 32),
        OutlinedButton.icon(
          onPressed: () => ref.read(authRepositoryProvider).signOut(),
          icon: const Icon(Icons.logout),
          label: const Text('Çıkış yap'),
        ),
      ],
    );
  }

  static String? _place(AppUser u) => switch ((u.city, u.district)) {
        (final c?, final d?) => '$d / $c',
        (final c?, null) => c,
        _ => null,
      };
}
