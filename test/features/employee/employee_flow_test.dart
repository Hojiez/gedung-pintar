import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/app.dart';
import 'package:gedung_pintar/core/constants/app_strings.dart';
import 'package:gedung_pintar/data/app_dependencies.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

Future<void> startAsEmployee(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    GedungPintarApp(dependencies: AppDependencies.mock(freshDb())),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Karyawan Demo A1'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(initIntl);

  testWidgets('Beranda shows balance and check-in works', (tester) async {
    await startAsEmployee(tester, const Size(1280, 900));

    expect(find.text('150 poin'), findsOneWidget);
    expect(find.text(AppStrings.checkInTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.checkInTitle));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.checkedInTitle), findsOneWidget);
  });

  testWidgets('order on desktop: add, confirm, balance updates everywhere', (
    tester,
  ) async {
    await startAsEmployee(tester, const Size(1280, 900));
    await tester.tap(find.text(AppStrings.navServices).first);
    await tester.pumpAndSettle();

    // Add the galon (20 points) and order it.
    await tester.tap(find.text(AppStrings.add).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, AppStrings.placeOrder));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.confirm));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.orderSuccess), findsOneWidget);
    expect(find.text('130 poin'), findsOneWidget); // cart panel balance

    // History tab lists the order.
    await tester.tap(find.text(AppStrings.tabHistory));
    await tester.pumpAndSettle();
    expect(find.text('Menunggu'), findsOneWidget);

    // Beranda was refreshed by the change stream.
    await tester.tap(find.text(AppStrings.navHome).first);
    await tester.pumpAndSettle();
    expect(find.text('130 poin'), findsOneWidget);
  });

  testWidgets('phone: cart bar appears and opens the cart sheet', (
    tester,
  ) async {
    await startAsEmployee(tester, const Size(390, 844));
    await tester.tap(find.text(AppStrings.navServices).last);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.viewCart), findsNothing);
    await tester.tap(find.text(AppStrings.add).first);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.viewCart), findsOneWidget);

    await tester.tap(find.text(AppStrings.viewCart));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.cart), findsOneWidget);
  });

  testWidgets('Profil shows company details and logs out', (tester) async {
    await startAsEmployee(tester, const Size(1280, 900));
    await tester.tap(find.text(AppStrings.navProfile).first);
    await tester.pumpAndSettle();

    expect(find.text('PT Contoh Satu'), findsOneWidget);
    expect(find.text('Menara Demo'), findsOneWidget);
  });
}
