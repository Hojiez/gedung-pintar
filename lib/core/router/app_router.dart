import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/admin/views/admin_points_screen.dart';
import '../../features/admin/views/building_services_screen.dart';
import '../../features/admin/views/buildings_screen.dart';
import '../../features/admin/views/company_list_screen.dart';
import '../../features/auth/view_models/login_view_model.dart';
import '../../features/auth/views/change_password_screen.dart';
import '../../features/auth/views/login_screen.dart';
import '../../features/auth/views/terms_screen.dart';
import '../../features/employee/home/views/home_screen.dart';
import '../../features/employee/rewards/views/rewards_screen.dart';
import '../../features/employee/services/views/services_screen.dart';
import '../../features/hr/views/employee_list_screen.dart';
import '../../features/profile/views/profile_screen.dart';
import '../../features/shell/adaptive_shell.dart';
import '../../models/app_user.dart';
import '../session/session_controller.dart';
import '../widgets/placeholder_page.dart';
import 'app_routes.dart';

/// Builds the app's router.
///
/// [redirect] runs on every navigation and whenever the session changes:
/// - not logged in -> login page
/// - terms not accepted yet -> terms page
/// - logged in on the login page, or on another role's URL -> own home page
GoRouter createRouter(SessionController session) {
  return GoRouter(
    initialLocation: AppRoutes.login,
    refreshListenable: session,
    redirect: (context, state) {
      final user = session.currentUser;
      final location = state.matchedLocation;
      final atLogin = location == AppRoutes.login;
      final atChangePassword = location == AppRoutes.changePassword;
      final atTerms = location == AppRoutes.terms;

      if (user == null) return atLogin ? null : AppRoutes.login;
      if (!session.termsAccepted) return atTerms ? null : AppRoutes.terms;
      if (user.needsPasswordChange) {
        return atChangePassword ? null : AppRoutes.changePassword;
      }
      if (atLogin ||
          atTerms ||
          atChangePassword ||
          !location.startsWith(AppRoutes.prefixFor(user.role))) {
        return AppRoutes.homeFor(user.role);
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => LoginViewModel(
            auth: context.read(),
            companies: context.read(),
            session: context.read(),
          )..load(),
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.terms,
        builder: (context, state) => const TermsScreen(),
      ),
      GoRoute(
        path: AppRoutes.changePassword,
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      for (final role in UserRole.values) _roleShell(role),
    ],
  );
}

/// One shell (sidebar / bottom bar) per role, with one branch per menu item.
/// Each branch keeps its own state when switching tabs.
StatefulShellRoute _roleShell(UserRole role) {
  return StatefulShellRoute.indexedStack(
    builder: (context, state, shell) => AdaptiveShell(shell: shell),
    branches: [
      for (final item in AppRoutes.navItemsFor(role))
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: item.path,
              builder: (context, state) => _PerBuilding(page: _pageFor(item)),
            ),
          ],
        ),
    ],
  );
}

/// Rebuilds a page from scratch when the admin switches building. Pages load
/// their data once for the user they were created with, and the shell keeps
/// every tab alive, so without this they would keep the old building's data.
class _PerBuilding extends StatelessWidget {
  const _PerBuilding({required this.page});

  final Widget page;

  @override
  Widget build(BuildContext context) {
    final buildingId = context.select<SessionController, String?>(
      (s) => s.currentUser?.buildingId,
    );
    return KeyedSubtree(key: ValueKey(buildingId), child: page);
  }
}

/// The page for each menu item.
Widget _pageFor(NavItem item) => switch (item.path) {
  AppRoutes.adminBuildings => BuildingsScreen.create(),
  AppRoutes.employeeHome => HomeScreen.create(),
  AppRoutes.employeeServices => ServicesScreen.create(),
  AppRoutes.employeeRewards => RewardsScreen.create(),
  AppRoutes.hrEmployees => EmployeeListScreen.create(),
  AppRoutes.adminCompanies => CompanyListScreen.create(),
  AppRoutes.adminServices => BuildingServicesScreen.create(),
  AppRoutes.adminPoints => AdminPointsScreen.create(),
  AppRoutes.employeeProfile ||
  AppRoutes.hrProfile ||
  AppRoutes.adminProfile => ProfileScreen.create(),
  // Fallback for a menu item without a page yet.
  _ => PlaceholderPage(title: item.label),
};
