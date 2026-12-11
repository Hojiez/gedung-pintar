import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../view_models/company_list_view_model.dart';
import '../widgets/admin_list_card.dart';
import '../widgets/company_tile.dart';

/// Building admin: all companies in the active building. Buildings, floors and
/// geofence are managed on the Gedung page.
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
    return PageScaffold(
      title: AppStrings.navCompanies,
      child: AsyncBody(
        isLoading: vm.isLoading,
        error: vm.loadError,
        onRetry: vm.load,
        builder: (context) => AdminListCard(
          title: building == null
              ? ''
              : '${building.name} (${building.totalFloors} lantai)',
          subtitle: '${vm.companies.length} ${AppStrings.companyCount}',
          emptyState: const EmptyState(
            icon: Icons.business_outlined,
            message: AppStrings.noCompanies,
          ),
          children: [for (final c in vm.companies) CompanyTile(company: c)],
        ),
      ),
    );
  }
}
