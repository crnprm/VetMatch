import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import '../../data/models/app_user.dart';
import '../../providers/session_providers.dart';
import '../auth/auth_background.dart';
import '../auth/vet_match_logo.dart';
import '../../providers/vet_providers.dart';
import '../notifications/notification_providers.dart';
import '../profile/user_avatar.dart';
import '../assistant/mrrbot_cat.dart';
import 'theme_toggle.dart';
import '../vet/record_box.dart';

/// Frame around every signed-in page: back on the top left, notifications
/// and profile on the top right,
/// pets / home / MrrBot / match at the bottom (owners only).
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
      builder: (context, _) => _frame(context, router.state.matchedLocation, user, isOwner),
    );
  }

  Widget _frame(BuildContext context, String location, AppUser? user, bool isOwner) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: location == homePath ? null : const _BackButton(),
        // Same heart-paw as the login logo, in the app bar's white.
        title: Row(
          mainAxisSize: .min,
          children: [
            const ThemeToggle(),
            // Heavy italic like the login logo.
            const Text(
              'VetMatch',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                letterSpacing: -0.7,
              ),
            ),
            const SizedBox(width: 6),
            Transform.rotate(
              angle: 20 * math.pi / 180,
              child: HeartPaw(size: 22, color: Theme.of(context).appBarTheme.foregroundColor!),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          _NotificationsButton(isVet: user?.role == UserRole.vet),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _ProfileButton(user: user),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [const PawHeartPattern(), child],
      ),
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

/// For a vet: the number of pending records, opening that list. For an owner:
/// unseen notifications, opening the notifications page.
class _NotificationsButton extends ConsumerWidget {
  const _NotificationsButton({required this.isVet});

  final bool isVet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (isVet) {
      final pending = ref.watch(vetPendingProvider).length;
      return IconButton(
        tooltip: 'Bekleyen belgeler',
        onPressed: () => context.push(vetRecordsPath(RecordBox.pending)),
        icon: Badge(
          isLabelVisible: pending > 0,
          label: Text('$pending'),
          child: const Icon(Icons.notifications_outlined),
        ),
      );
    }
    final unread = ref.watch(unreadNotificationCountProvider);
    return IconButton(
      tooltip: 'Bildirimler',
      onPressed: () => context.push(notificationsPath),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

class _ProfileButton extends StatelessWidget {
  const _ProfileButton({required this.user});

  final AppUser? user;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Profil',
      // Pushed so the back button returns to the page it was opened from.
      onPressed: () => context.push(profilePath),
      icon: user == null
          ? const CircleAvatar(radius: 16, child: Icon(Icons.person, size: 18))
          : UserAvatar(uid: user!.id, radius: 16),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    final onHome = location == homePath || location.startsWith(clinicPathPrefix);
    final onAssistant = location.startsWith(assistantPath);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          spacing: 10,
          children: [
            _NavButton(
              tooltip: 'Hayvanlarım',
              selected: location.startsWith(petsPath),
              icon: const Icon(Icons.pets),
              onPressed: () => context.go(petsPath),
            ),
            _NavButton(
              tooltip: 'Ana sayfa',
              selected: onHome,
              icon: Icon(onHome ? Icons.home : Icons.home_outlined),
              onPressed: () => context.go(homePath),
            ),
            _NavButton(
              tooltip: 'MrrBot',
              selected: onAssistant,
              icon: const MrrBotFace(size: 30),
              onPressed: () => context.go(assistantPath),
            ),
            _NavButton(
              tooltip: 'Eşleşme',
              selected: location.startsWith(matchPath),
              icon: const Icon(Icons.favorite_outline),
              onPressed: () => context.go(matchPath),
            ),
          ],
        ),
      ),
    );
  }
}

/// One of four equal boxes; icon only, the name shows on long press.
class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.tooltip,
    required this.icon,
    required this.selected,
    required this.onPressed,
  });

  final String tooltip;
  final Widget icon;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      padding: EdgeInsets.zero,
    );
    return Expanded(
      child: Tooltip(
        message: tooltip,
        child: selected
            ? FilledButton(onPressed: onPressed, style: style, child: icon)
            : FilledButton.tonal(onPressed: onPressed, style: style, child: icon),
      ),
    );
  }
}
