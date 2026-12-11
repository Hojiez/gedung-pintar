import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../models/company.dart';

/// One company in the admin's list, with the floors it occupies.
class CompanyTile extends StatelessWidget {
  const CompanyTile({super.key, required this.company});

  final Company company;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        child: const Icon(Icons.business),
      ),
      title: Text(
        company.name,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text('${AppStrings.floors} ${company.floors.join(', ')}'),
    );
  }
}
