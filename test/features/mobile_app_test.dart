import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/constants/app_strings.dart';
import 'package:gedung_pintar/core/theme/app_theme.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
import 'package:gedung_pintar/data/mock/mock_order_repository.dart';
import 'package:gedung_pintar/data/mock/mock_seed.dart';
import 'package:gedung_pintar/features/employee/services/widgets/order_card.dart';
import 'package:gedung_pintar/models/app_user.dart';
import 'package:gedung_pintar/models/order.dart';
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

  testWidgets('services are paid online; an unpaid order can be paid from '
      'the history', (tester) async {
    // The 10 minute payment window runs on the real clock.
    final db = seedDemoData(MockDatabase());
    final a1 = userById(db, 'user-emp-a1');
    await MockOrderRepository(db)
        .createOrder(a1, quantities: {'svc-galon': 1}, paid: false);

    await pumpGedungApp(
      tester,
      size: phoneSize,
      db: db,
      allowedRoles: const {UserRole.employee},
      onlinePayment: true,
    );
    await loginAs(tester, 'Karyawan Demo A1');
    await tester.tap(find.text(AppStrings.navServices).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.tabHistory));
    await tester.pumpAndSettle();

    expect(find.text('Belum dibayar'), findsOneWidget);
    expect(find.text(AppStrings.paymentContinue), findsOneWidget);

    // The mock provider says it is paid.
    await tester.tap(find.text(AppStrings.paymentCheck));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.paymentPaid), findsOneWidget);
    expect(find.text('Menunggu'), findsOneWidget);
    expect(find.text(AppStrings.paymentContinue), findsNothing);
  });

  testWidgets('an unpaid order shows its 10 minute countdown and can switch '
      'payment method', (tester) async {
    final db = seedDemoData(MockDatabase()); // real clock: order is fresh
    final a1 = userById(db, 'user-emp-a1');
    await MockOrderRepository(db)
        .createOrder(a1, quantities: {'svc-galon': 1}, paid: false);
    await pumpGedungApp(
      tester,
      size: phoneSize,
      db: db,
      allowedRoles: const {UserRole.employee},
      onlinePayment: true,
    );
    await loginAs(tester, 'Karyawan Demo A1');
    await tester.tap(find.text(AppStrings.navServices).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.tabHistory));
    await tester.pumpAndSettle();

    expect(find.textContaining(AppStrings.paymentTimeLeft), findsOneWidget);
    expect(find.text(AppStrings.paymentChangeMethod), findsOneWidget);
  });

  testWidgets('an order past its deadline hides the pay buttons and asks '
      'the server to cancel it', (tester) async {
    var expired = 0;
    final order = Order(
      id: '1',
      userId: 'u',
      buildingId: 'b',
      items: const [],
      status: OrderStatus.awaitingPayment,
      createdAt: DateTime.now().subtract(Order.paymentWindow * 2),
      pointsEarned: 0,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: OrderCard(
            order: order,
            onContinuePayment: () {},
            onChangeMethod: () {},
            onExpired: () => expired++,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(expired, 1);
    expect(find.text(AppStrings.paymentTimeUp), findsOneWidget);
    expect(find.text(AppStrings.paymentContinue), findsNothing);
    expect(find.text(AppStrings.paymentChangeMethod), findsNothing);
  });
}
