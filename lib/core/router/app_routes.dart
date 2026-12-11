import 'package:material_ui/material_ui.dart';

import '../../models/app_user.dart';
import '../constants/app_strings.dart';

/// One entry in a role's menu.
class NavItem {
  const NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.path,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String path;
}

/// Every URL in the app. Each role lives under its own prefix.
abstract final class AppRoutes {
  static const login = '/login';
  static const changePassword = '/ganti-password';
  static const terms = '/syarat';

  static const employeeHome = '/karyawan/beranda';
  static const employeeServices = '/karyawan/layanan';
  static const employeeRewards = '/karyawan/hadiah';
  static const employeeProfile = '/karyawan/profil';

  static const hrEmployees = '/hr/karyawan';
  static const hrProfile = '/hr/profil';

  static const adminBuildings = '/admin/gedung';
  static const adminCompanies = '/admin/perusahaan';
  static const adminServices = '/admin/layanan';
  static const adminPoints = '/admin/poin';
  static const adminProfile = '/admin/profil';

  /// URL prefix a role is allowed to visit.
  static String prefixFor(UserRole role) => switch (role) {
    UserRole.employee => '/karyawan/',
    UserRole.hr => '/hr/',
    UserRole.adminGedung => '/admin/',
  };

  /// First page after login.
  static String homeFor(UserRole role) => navItemsFor(role).first.path;

  /// The menu of each role. Used by the router and the sidebar/bottom bar.
  static List<NavItem> navItemsFor(UserRole role) => switch (role) {
    UserRole.employee => const [
      NavItem(
        label: AppStrings.navHome,
        icon: Icons.home_outlined,
        selectedIcon: Icons.home,
        path: employeeHome,
      ),
      NavItem(
        label: AppStrings.navServices,
        icon: Icons.storefront_outlined,
        selectedIcon: Icons.storefront,
        path: employeeServices,
      ),
      NavItem(
        label: AppStrings.navRewards,
        icon: Icons.redeem_outlined,
        selectedIcon: Icons.redeem,
        path: employeeRewards,
      ),
      NavItem(
        label: AppStrings.navProfile,
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
        path: employeeProfile,
      ),
    ],
    UserRole.hr => const [
      NavItem(
        label: AppStrings.navEmployees,
        icon: Icons.groups_outlined,
        selectedIcon: Icons.groups,
        path: hrEmployees,
      ),
      NavItem(
        label: AppStrings.navProfile,
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
        path: hrProfile,
      ),
    ],
    UserRole.adminGedung => const [
      NavItem(
        label: AppStrings.navCompanies,
        icon: Icons.business_outlined,
        selectedIcon: Icons.business,
        path: adminCompanies,
      ),
      NavItem(
        label: AppStrings.navBuildings,
        icon: Icons.domain_outlined,
        selectedIcon: Icons.domain,
        path: adminBuildings,
      ),
      NavItem(
        label: AppStrings.navServices,
        icon: Icons.storefront_outlined,
        selectedIcon: Icons.storefront,
        path: adminServices,
      ),
      NavItem(
        label: AppStrings.navPoints,
        icon: Icons.stars_outlined,
        selectedIcon: Icons.stars,
        path: adminPoints,
      ),
      NavItem(
        label: AppStrings.navProfile,
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
        path: adminProfile,
      ),
    ],
  };
}
