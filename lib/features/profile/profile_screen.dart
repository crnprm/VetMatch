import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/repository_providers.dart';
import '../../providers/session_providers.dart';

/// For now only shows who is signed in and lets them sign out.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        CircleAvatar(
          radius: 40,
          child: const Icon(Icons.person, size: 40),
        ),
        const SizedBox(height: 12),
        Text(
          user?.name ?? '',
          textAlign: .center,
          style: theme.textTheme.titleLarge,
        ),
        if (user != null) ...[
          const SizedBox(height: 4),
          Text('Paylaşım kodun: ${user.shareCode}', textAlign: .center),
        ],
        const SizedBox(height: 32),
        OutlinedButton.icon(
          onPressed: () => ref.read(authRepositoryProvider).signOut(),
          icon: const Icon(Icons.logout),
          label: const Text('Çıkış yap'),
        ),
      ],
    );
  }
}
