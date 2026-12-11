import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/router/app_routes.dart';
import '../../core/widgets/app_tour.dart';
import '../../core/widgets/theme_toggle_button.dart';
import '../../core/session/session_controller.dart';
import 'app_sidebar.dart';

/// The frame around every logged-in page.
///
/// Wide screens: sidebar on the left. Narrow screens: app bar on top and a
/// bottom navigation bar. Both show the same menu for the user's role.
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({super.key, required this.shell});

  /// Provided by go_router; knows the current tab and keeps each tab's state.
  final StatefulNavigationShell shell;

  void _goTo(int index) {
    // Tapping the current tab again returns to its first page.
    shell.goBranch(index, initialLocation: index == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final user = session.currentUser;
    // Briefly null while logging out, before the router redirects.
    if (user == null) return const SizedBox.shrink();

    final items = AppRoutes.navItemsFor(user.role);
    final index = shell.currentIndex;

    if (isWideLayout(context)) {
      return Scaffold(
        body: Row(
          children: [
            KeyedSubtree(
              key: AppTour.navigationKey,
              child: AppSidebar(
                items: items,
                selectedIndex: index,
                onSelect: _goTo,
                user: user,
                onLogout: session.signOut,
              ),
            ),
            Expanded(child: shell),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(items[index].label),
        actions: [
          const ThemeToggleButton(),
          IconButton(
            tooltip: AppStrings.logout,
            icon: const Icon(Icons.logout),
            onPressed: session.signOut,
          ),
        ],
      ),
      body: shell,
      bottomNavigationBar: KeyedSubtree(
        key: AppTour.navigationKey,
        child: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: _goTo,
          destinations: [
            for (final item in items)
              NavigationDestination(
                icon: Icon(item.icon),
                selectedIcon: Icon(item.selectedIcon),
                label: item.label,
              ),
          ],
        ),
      ),
    );
  }
}
