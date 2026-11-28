import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import '../../data/models/app_user.dart';
import '../../providers/session_providers.dart';

/// Frame around every signed-in page: notifications and profile on top,
/// pets / home / match at the bottom (owners only).
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final isOwner = user?.role == UserRole.owner;
    // Read the top page from the router itself: the shell is not rebuilt with
    // a fresh state when a pushed page is popped.
    final router = GoRouter.of(context);
    return ListenableBuilder(
      listenable: router.routerDelegate,
      builder: (context, _) => _frame(router.state.matchedLocation, user, isOwner),
    );
  }

  Widget _frame(String location, AppUser? user, bool isOwner) {
    return Scaffold(
      appBar: AppBar(
        // The back slot is kept empty on home so the bell never moves.
        leadingWidth: 96,
        leading: Row(
          children: [
            SizedBox(
              width: 48,
              child: location == homePath ? null : const _BackButton(),
            ),
            const _NotificationsButton(),
          ],
        ),
        title: const Text('VetMatch'),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _ProfileButton(user: user),
          ),
        ],
      ),
      body: child,
      bottomNavigationBar: isOwner ? _BottomBar(location: location) : null,
    );
  }
}

/// Goes to the previous page, or home when there is none (bottom bar pages
/// replace each other instead of stacking).
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Geri',
      icon: const Icon(Icons.arrow_back),
      onPressed: () =>
          context.canPop() ? context.pop() : context.go(homePath),
    );
  }
}

class _NotificationsButton extends StatelessWidget {
  const _NotificationsButton();

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<void>(
      tooltip: 'Bildirimler',
      icon: const Icon(Icons.notifications_outlined),
      itemBuilder: (_) => const [
        PopupMenuItem(enabled: false, child: Text('Henüz bildirimin yok.')),
      ],
    );
  }
}

class _ProfileButton extends StatelessWidget {
  const _ProfileButton({required this.user});

  final AppUser? user;

  @override
  Widget build(BuildContext context) {
    final name = user?.name.trim() ?? '';
    return IconButton(
      tooltip: 'Profil',
      // Pushed so the back button returns to the page it was opened from.
      onPressed: () => context.push(profilePath),
      icon: CircleAvatar(
        radius: 16,
        child: name.isEmpty
            ? const Icon(Icons.person, size: 18)
            : Text(name.characters.first.toUpperCase()),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    final onPets = location.startsWith(petsPath);
    final onMatch = location.startsWith(matchPath);
    final onHome = location == homePath || location.startsWith(clinicPathPrefix);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: _NavButton(
                label: 'Hayvanlarım',
                icon: Icons.pets,
                selected: onPets,
                onPressed: () => context.go(petsPath),
              ),
            ),
            const SizedBox(width: 12),
            onHome
                ? IconButton.filled(
                    tooltip: 'Ana sayfa',
                    onPressed: () => context.go(homePath),
                    icon: const Icon(Icons.home),
                  )
                : IconButton.filledTonal(
                    tooltip: 'Ana sayfa',
                    onPressed: () => context.go(homePath),
                    icon: const Icon(Icons.home_outlined),
                  ),
            const SizedBox(width: 12),
            Expanded(
              child: _NavButton(
                label: 'Eşleşme',
                icon: Icons.favorite_outline,
                selected: onMatch,
                onPressed: () => context.go(matchPath),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisAlignment: .center,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 6),
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      ],
    );
    final style = FilledButton.styleFrom(minimumSize: const Size.fromHeight(48));
    return selected
        ? FilledButton(onPressed: onPressed, style: style, child: content)
        : FilledButton.tonal(onPressed: onPressed, style: style, child: content);
  }
}
