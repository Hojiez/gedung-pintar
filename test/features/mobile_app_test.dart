import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/constants/app_strings.dart';
import 'package:gedung_pintar/data/mock/mock_seed.dart';
import 'package:gedung_pintar/models/app_user.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

/// The mobile app is for employees only.
void main() {
  setUpAll(initIntl);

  Future<void> pumpMobileApp(WidgetTester tester) => pumpGedungApp(
    tester,
    size: phoneSize,
    allowedRoles: const {UserRole.employee},
  );

  testWidgets('login lists only employee accounts', (tester) async {
    await pumpMobileApp(tester);
    expect(find.text('Karyawan Demo A1'), findsOneWidget);
    expect(find.text('HR Demo Satu'), findsNothing);
    expect(find.text('Admin Gedung Demo'), findsNothing);
  });

  testWidgets('an HR account is refused, an employee gets in', (tester) async {
    await pumpMobileApp(tester);
    final fields = find.byType(TextFormField);

    await tester.enterText(fields.at(0), 'hr@contoh-satu.test');
    await tester.enterText(fields.at(1), demoPassword);
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, AppStrings.signIn),
    );
    await tester.tap(find.widgetWithText(FilledButton, AppStrings.signIn));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.webOnlyAccount), findsOneWidget);
    expect(find.text(AppStrings.loginTitle), findsOneWidget); // still here

    await tester.enterText(fields.at(0), 'a1@contoh-satu.test');
    await tester.tap(find.widgetWithText(FilledButton, AppStrings.signIn));
    await tester.pumpAndSettle();
    expect(find.text('Halo, Karyawan Demo A1'), findsOneWidget);
    // Phone layout: bottom navigation with the employee menu.
    expect(find.byType(NavigationBar), findsOneWidget);
    for (final label in [
      AppStrings.navHome,
      AppStrings.navServices,
      AppStrings.navRewards,
    ]) {
      expect(find.text(label), findsWidgets);
    }
  });
}
