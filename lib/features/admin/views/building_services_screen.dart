import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../view_models/building_services_view_model.dart';
import '../widgets/admin_list_card.dart';
import '../widgets/service_tile.dart';

/// Building admin: services offered in the building.
class BuildingServicesScreen extends StatelessWidget {
  const BuildingServicesScreen({super.key});

  static Widget create() => ChangeNotifierProvider(
    create: (context) => BuildingServicesViewModel(
      user: context.read<SessionController>().currentUser!,
      services: context.read(),
    )..load(),
    child: const BuildingServicesScreen(),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BuildingServicesViewModel>();
    return PageScaffold(
      title: AppStrings.navServices,
      child: AsyncBody(
        isLoading: vm.isLoading,
        error: vm.loadError,
        onRetry: vm.load,
        builder: (context) => AdminListCard(
          subtitle: '${vm.services.length} ${AppStrings.serviceCount}',
          emptyState: const EmptyState(
            icon: Icons.storefront_outlined,
            message: AppStrings.noBuildingServices,
          ),
          children: [for (final s in vm.services) ServiceTile(service: s)],
        ),
      ),
    );
  }
}
