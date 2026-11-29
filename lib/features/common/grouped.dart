import 'package:material_ui/material_ui.dart';

/// "Yaş  2 yaş 8 ay" in a rounded box.
class InfoPill extends StatelessWidget {
  const InfoPill({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        // Peach by day; at night the peach is too light under the yellow
        // label, so the pill takes the card navy.
        color: theme.brightness == Brightness.dark
            ? colors.secondaryContainer
            : colors.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text.rich(
        TextSpan(children: [
          TextSpan(
            text: '$label  ',
            style: TextStyle(color: theme.colorScheme.primary),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ]),
        textAlign: .center,
        style: theme.textTheme.titleMedium,
      ),
    );
  }
}

/// Section title on the left, an optional action on the right.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
          if (action != null)
            TextButton.icon(
              onPressed: onAction,
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.add_circle),
              label: Text(action!),
            ),
        ],
      ),
    );
  }
}

/// Rows in one rounded grey box, split by thin lines.
class InfoGroup extends StatelessWidget {
  const InfoGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0)
              Divider(height: 1, indent: 16, endIndent: 16, color: colors.outlineVariant),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: child,
            ),
          ],
        ],
      ),
    );
  }
}

/// Label on the left, value (or [trailing]) on the right.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key, this.trailing});

  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(label, style: theme.textTheme.bodyLarge),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: .end,
            style: theme.textTheme.bodyLarge
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// A row that opens another page.
class LinkRow extends StatelessWidget {
  const LinkRow({super.key, required this.label, required this.onTap, this.count = 0});

  final String label;
  final VoidCallback onTap;

  /// Shown on the right when above zero.
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
          if (count > 0)
            Text(
              '$count',
              style: theme.textTheme.bodyLarge
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}
