import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/constants/app_strings.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(initIntl);

  testWidgets('Beranda shows balance, streak, and check-in works', (
    tester,
  ) async {
    await pumpGedungApp(tester);
    await loginAs(tester, 'Karyawan Demo A1');

    expect(find.text('150 poin'), findsOneWidget);
    expect(find.text(AppStrings.streakTitle), findsOneWidget);
    await tester.tap(find.text(AppStrings.checkInTitle));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.checkedInTitle), findsOneWidget);
  });

  testWidgets('buying a service earns points shown on Beranda', (tester) async {
    await pumpGedungApp(tester);
    await loginAs(tester, 'Karyawan Demo A1');
    await tester.tap(find.text(AppStrings.navServices).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.add).first); // galon Rp20.000
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, AppStrings.placeOrder));
    await tester.pumpAndSettle();
    // The order form needs a phone number; then the receipt is shown.
    await tester.enterText(find.widgetWithText(TextFormField, 'No. HP'), '0812');
    await tester.tap(find.text(AppStrings.confirm));
    await tester.pumpAndSettle();
    expect(find.text('Struk Pesanan'), findsOneWidget);
    await tester.tap(find.text(AppStrings.close));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.tabHistory));
    await tester.pumpAndSettle();
    expect(find.text('Menunggu'), findsOneWidget);

    await tester.tap(find.text(AppStrings.navHome).first);
    await tester.pumpAndSettle();
    expect(find.text('152 poin'), findsOneWidget);
  });

  testWidgets('Loyalty Shop: redeem a voucher, too expensive is disabled', (
    tester,
  ) async {
    await pumpGedungApp(tester);
    await loginAs(tester, 'Karyawan Demo A1');
    await tester.tap(find.text(AppStrings.navRewards).first);
    await tester.pumpAndSettle();

    // 150 points: parking (200) shows how many points are missing.
    expect(find.text('Kurang 50 poin'), findsOneWidget);

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.redeem).first,
    ); // laundry 100
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.confirmRedeem));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.voucherTitle), findsOneWidget);
    expect(find.textContaining('GP-'), findsOneWidget);

    await tester.tap(find.text(AppStrings.close));
    await tester.pumpAndSettle();
    expect(find.text('50 poin'), findsWidgets);
  });

  testWidgets('phone: cart bar appears and opens the cart sheet', (
    tester,
  ) async {
    await pumpGedungApp(tester, size: phoneSize);
    await loginAs(tester, 'Karyawan Demo A1');
    await tester.tap(find.text(AppStrings.navServices).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.add).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.viewCart));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.cart), findsOneWidget);
  });

  testWidgets('Profil shows company details', (tester) async {
    await pumpGedungApp(tester);
    await loginAs(tester, 'Karyawan Demo A1');
    await tester.tap(find.text(AppStrings.navProfile).first);
    await tester.pumpAndSettle();
    expect(find.text('PT Contoh Satu'), findsOneWidget);
    expect(find.text('Menara Demo'), findsOneWidget);
  });
}
