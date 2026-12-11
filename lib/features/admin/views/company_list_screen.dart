import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/result.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../models/company.dart';
import '../../hr/widgets/credentials_dialog.dart';
import '../view_models/company_list_view_model.dart';
import '../widgets/add_company_dialog.dart';
import '../widgets/admin_list_card.dart';

/// Building admin: the active building floor by floor, with the companies on
/// each floor and a "+" to add one there. Buildings, floors and geofence are
/// managed on the Gedung page.
class CompanyListScreen extends StatelessWidget {
  const CompanyListScreen({super.key});

  static Widget create() => ChangeNotifierProvider(
    create: (context) => CompanyListViewModel(
      user: context.read<SessionController>().currentUser!,
      companies: context.read(),
      buildings: context.read(),
    )..load(),
    child: const CompanyListScreen(),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CompanyListViewModel>();
    final building = vm.building;
    final totalFloors = building?.totalFloors ?? 0;
    // Top floor first, like a stacking plan. Floors a company already uses
    // are shown even if they are above the building's floor count.
    final floors = {
      for (var f = 1; f <= totalFloors; f++) f,
      for (final c in vm.companies) ...c.floors,
    }.toList()..sort((a, b) => b.compareTo(a));
    final unplaced = [
      for (final c in vm.companies)
        if (c.floors.isEmpty) c,
    ];
    return PageScaffold(
      title: AppStrings.navCompanies,
      child: AsyncBody(
        isLoading: vm.isLoading,
        error: vm.loadError,
        onRetry: vm.load,
        builder: (context) => AdminListCard(
          title: building == null
              ? ''
              : '${building.name} ($totalFloors lantai)',
          subtitle: '${vm.companies.length} ${AppStrings.companyCount}',
          emptyState: const EmptyState(
            icon: Icons.business_outlined,
            message: AppStrings.noCompanies,
          ),
          children: [
            for (final f in floors)
              _FloorTile(
                floor: f,
                companies: [
                  for (final c in vm.companies)
                    if (c.floors.contains(f)) c,
                ],
                busy: vm.isSaving,
                onAdd: () => _addCompany(context, vm, totalFloors, f),
              ),
            if (unplaced.isNotEmpty)
              _FloorTile(floor: null, companies: unplaced, busy: true),
          ],
        ),
      ),
    );
  }
}

class _FloorTile extends StatelessWidget {
  const _FloorTile({
    required this.floor,
    required this.companies,
    required this.busy,
    this.onAdd,
  });

  /// Null for the group of companies without a floor.
  final int? floor;
  final List<Company> companies;
  final bool busy;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 6,
      ),
      leading: Container(
        width: 52,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: companies.isEmpty
              ? scheme.surfaceContainerHighest
              : scheme.primary,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          floor == null ? '–' : 'Lt $floor',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: companies.isEmpty ? scheme.onSurfaceVariant : scheme.onPrimary,
          ),
        ),
      ),
      title: companies.isEmpty
          ? Text(
              'Kosong',
              style: TextStyle(color: scheme.onSurfaceVariant),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final c in companies)
                  Text(
                    c.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
              ],
            ),
      subtitle: floor == null ? const Text('Belum punya lantai') : null,
      trailing: onAdd == null
          ? null
          : IconButton(
              tooltip: 'Tambah PT di lantai $floor',
              onPressed: busy ? null : onAdd,
              icon: const Icon(Icons.add_business_outlined),
            ),
    );
  }
}

Future<void> _addCompany(
  BuildContext context,
  CompanyListViewModel vm,
  int totalFloors,
  int floor,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final values = await showAddCompanyDialog(
    context,
    totalFloors: totalFloors,
    floor: floor <= totalFloors ? floor : null,
  );
  if (values == null) return;
  final result = await vm.createCompany(
    name: values.name,
    floors: values.floors,
    hrName: values.hrName,
    hrEmail: values.hrEmail,
  );
  switch (result) {
    case Ok(:final value):
      if (!context.mounted) return;
      await showCredentialsDialog(
        context,
        accounts: [value.hr],
        title: 'Akun HR dibuat',
        body:
            'PT ${value.company.name} ditambahkan. Berikan email dan password '
            'sementara ini ke HR-nya. Password hanya ditampilkan sekali.',
      );
    case Err(:final failure):
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
  }
}
