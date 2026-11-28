import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/constants/app_strings.dart';
import 'package:gedung_pintar/features/auth/views/login_screen.dart';
import 'package:gedung_pintar/features/shell/adaptive_shell.dart';
import 'package:gedung_pintar/features/shell/app_sidebar.dart';
import 'package:gedung_pintar/features/shell/sidebar_item.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

/// Finds a menu entry by label, in the sidebar or in the bottom bar.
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

String currentPath(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(AdaptiveShell)))
        .routerDelegate
        .currentConfiguration
        .uri
        .path;

void main() {
  setUpAll(initIntl);

  testWidgets('login shows the three demo accounts and the email form', (
    tester,
  ) async {
    await pumpGedungApp(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Admin Gedung Demo'), findsOneWidget);
    expect(find.text('HR · PT Contoh Satu'), findsOneWidget);
    expect(find.text(AppStrings.signIn), findsOneWidget);
  });

  testWidgets('email + password login works and wrong password is refused', (
    tester,
  ) async {
    await pumpGedungApp(tester);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'a1@contoh-satu.test',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'salah');
    await tester.tap(find.text(AppStrings.signIn));
    await tester.pumpAndSettle();
    expect(find.text('Email atau password salah.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(1), 'demo1234');
    await tester.tap(find.text(AppStrings.signIn));
    await tester.pumpAndSettle();
    expect(find.byType(AdaptiveShell), findsOneWidget);
    expect(find.text('Halo, Karyawan Demo A1'), findsOneWidget);
  });

  testWidgets('employee gets Beranda, Layanan, Hadiah, Profil', (tester) async {
    await pumpGedungApp(tester);
    await loginAs(tester, 'Karyawan Demo A1');
    expectMenu(
      [
        AppStrings.navHome,
        AppStrings.navServices,
        AppStrings.navRewards,
        AppStrings.navProfile,
      ],
      absent: [AppStrings.navCompanies, AppStrings.navEmployees],
    );
  });

  testWidgets('HR gets Karyawan and Profil', (tester) async {
    await pumpGedungApp(tester);
    await loginAs(tester, 'HR Demo Satu');
    expectMenu(
      [AppStrings.navEmployees, AppStrings.navProfile],
      absent: [AppStrings.navHome, AppStrings.navRewards],
    );
  });

  testWidgets('building admin gets Perusahaan, Layanan, Profil', (
    tester,
  ) async {
    await pumpGedungApp(tester);
    await loginAs(tester, 'Admin Gedung Demo');
    expectMenu(
      [AppStrings.navCompanies, AppStrings.navServices, AppStrings.navProfile],
      absent: [
        AppStrings.navHome,
        AppStrings.navEmployees,
        AppStrings.navRewards,
      ],
    );
  });

  testWidgets('an employee cannot open an admin URL', (tester) async {
    await pumpGedungApp(tester);
    await loginAs(tester, 'Karyawan Demo A1');
    GoRouter.of(tester.element(find.byType(AdaptiveShell)))
        .go('/admin/perusahaan');
    await tester.pumpAndSettle();
    expect(currentPath(tester), '/karyawan/beranda');
  });

  testWidgets('desktop uses the sidebar, logout returns to login', (
    tester,
  ) async {
    await pumpGedungApp(tester);
    await loginAs(tester, 'Karyawan Demo A1');
    expect(find.byType(AppSidebar), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.text(AppStrings.logout).first);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('phone uses the bottom bar, logout icon returns to login', (
    tester,
  ) async {
    await pumpGedungApp(tester, size: phoneSize);
    await loginAs(tester, 'Karyawan Demo A1');
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(AppSidebar), findsNothing);
    await tester.tap(find.byTooltip(AppStrings.logout));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
