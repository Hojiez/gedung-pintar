import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/app.dart';
import 'package:gedung_pintar/core/constants/app_strings.dart';
import 'package:gedung_pintar/data/app_dependencies.dart';
import 'package:gedung_pintar/features/auth/views/login_screen.dart';
import 'package:gedung_pintar/features/shell/adaptive_shell.dart';
import 'package:gedung_pintar/features/shell/app_sidebar.dart';
import 'package:gedung_pintar/features/shell/sidebar_item.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

/// Starts the whole app with fresh mock data at the given screen size.
Future<void> pumpApp(WidgetTester tester, {Size size = desktop}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    GedungPintarApp(dependencies: AppDependencies.mock(freshDb())),
  );
  await tester.pumpAndSettle();
}

const desktop = Size(1280, 800);
const phone = Size(390, 844);

Future<void> loginAs(WidgetTester tester, String name) async {
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

/// Finds a menu entry by label, in the sidebar or in the bottom bar.
/// Only looks inside menu items, so other text (like a role name) is ignored.
Finder menuItem(String label) => find.byWidgetPredicate(
  (w) =>
      (w is SidebarItem && w.item.label == label) ||
      (w is NavigationDestination && w.label == label),
);

void expectMenu(List<String> expected, {List<String> absent = const []}) {
  for (final label in expected) {
    expect(menuItem(label), findsOneWidget, reason: 'menu "$label"');
  }
  for (final label in absent) {
    expect(menuItem(label), findsNothing, reason: 'no menu "$label"');
  }
}

void main() {
  setUpAll(initIntl);

  testWidgets('login shows exactly the three demo accounts', (tester) async {
    await pumpApp(tester);

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Admin Gedung Demo'), findsOneWidget);
    expect(find.text('HR Demo Satu'), findsOneWidget);
    expect(find.text('Karyawan Demo A1'), findsOneWidget);
    // Company name comes from the repository, not hard-coded.
    expect(find.text('HR · PT Contoh Satu'), findsOneWidget);
  });

  testWidgets('employee gets Beranda, Layanan, Profil', (tester) async {
    await pumpApp(tester);
    await loginAs(tester, 'Karyawan Demo A1');

    expect(find.byType(AdaptiveShell), findsOneWidget);
    expectMenu(
      [AppStrings.navHome, AppStrings.navServices, AppStrings.navProfile],
      absent: [AppStrings.navCompanies, AppStrings.navEmployees],
    );
  });

  testWidgets('HR gets Karyawan and Profil', (tester) async {
    await pumpApp(tester);
    await loginAs(tester, 'HR Demo Satu');

    expectMenu(
      [AppStrings.navEmployees, AppStrings.navProfile],
      absent: [AppStrings.navHome, AppStrings.navCompanies],
    );
  });

  testWidgets('building admin gets Perusahaan, Layanan, Profil', (
    tester,
  ) async {
    await pumpApp(tester);
    await loginAs(tester, 'Admin Gedung Demo');

    expectMenu(
      [AppStrings.navCompanies, AppStrings.navServices, AppStrings.navProfile],
      absent: [AppStrings.navHome, AppStrings.navEmployees],
    );
  });

  testWidgets('an employee cannot open an admin URL', (tester) async {
    await pumpApp(tester);
    await loginAs(tester, 'Karyawan Demo A1');

    final router = GoRouter.of(tester.element(find.byType(AdaptiveShell)));
    router.go('/admin/perusahaan');
    await tester.pumpAndSettle();

    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/karyawan/beranda',
    );
  });

  testWidgets('switching tabs changes the selected menu item', (tester) async {
    await pumpApp(tester);
    await loginAs(tester, 'Karyawan Demo A1');

    await tester.tap(menuItem(AppStrings.navServices));
    await tester.pumpAndSettle();

    final router = GoRouter.of(tester.element(find.byType(AdaptiveShell)));
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/karyawan/layanan',
    );
  });

  testWidgets('desktop uses the sidebar, logout returns to login', (
    tester,
  ) async {
    await pumpApp(tester, size: desktop);
    await loginAs(tester, 'Karyawan Demo A1');

    expect(find.byType(AppSidebar), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.tap(find.text(AppStrings.logout));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('phone uses the bottom bar, logout icon returns to login', (
    tester,
  ) async {
    await pumpApp(tester, size: phone);
    await loginAs(tester, 'Karyawan Demo A1');

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(AppSidebar), findsNothing);

    await tester.tap(find.byTooltip(AppStrings.logout));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
