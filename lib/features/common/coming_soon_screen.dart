import 'package:material_ui/material_ui.dart';

/// Stand-in for a page that is not built yet.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: .min,
          children: [
            Icon(icon, size: 48, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(title, textAlign: .center, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            const Text('Bu bölüm yakında eklenecek.', textAlign: .center),
          ],
        ),
      ),
    );
  }
}
