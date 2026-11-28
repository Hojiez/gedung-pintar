import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../models/company.dart';

/// "Halo, [name]" and the user's company and floors.
class GreetingHeader extends StatelessWidget {
  const GreetingHeader({super.key, required this.name, this.company});

  final String name;
  final Company? company;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final company = this.company;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${AppStrings.greeting}, $name',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (company != null) ...[
          const SizedBox(height: 4),
          Text(
            '${company.name} · ${AppStrings.floors} ${company.floors.join(', ')}',
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}
