import 'package:material_ui/material_ui.dart';

/// A heading, a count, and a card with a divided list. Shared by both
/// admin pages.
class AdminListCard extends StatelessWidget {
  const AdminListCard({
    super.key,
    this.title,
    required this.subtitle,
    required this.emptyState,
    required this.children,
  });

  final String? title;
  final String subtitle;
  final Widget emptyState;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title case final title? when title.isNotEmpty)
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        Text(
          subtitle,
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        // Flexible, not Expanded: the card is as tall as its rows and only
        // scrolls when they do not fit, so a short list leaves no empty space.
        Flexible(
          child: children.isEmpty
              ? Align(alignment: Alignment.topCenter, child: emptyState)
              : Card(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: children.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) => children[i],
                  ),
                ),
        ),
      ],
    );
  }
}
