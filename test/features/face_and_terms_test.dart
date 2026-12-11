import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/constants/app_strings.dart';
import 'package:gedung_pintar/core/consent/consent_store.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  setUpAll(initIntl);

  testWidgets('first login shows the terms; accepting opens Beranda', (
    tester,
  ) async {
    await pumpGedungApp(tester, consentStore: MemoryConsentStore());
    await loginAs(tester, 'Karyawan Demo A1');
    expect(find.text(AppStrings.termsTitle), findsOneWidget);

    // Continue stays disabled until the box is ticked.
    final next = find.widgetWithText(FilledButton, AppStrings.termsContinue);
    expect(tester.widget<FilledButton>(next).onPressed, isNull);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.checkInTitle), findsOneWidget);
  });

  testWidgets('a failed face check blocks the check-in', (tester) async {
    await pumpGedungApp(tester, faceService: FakeFaceService(verifies: false));
    await loginAs(tester, 'Karyawan Demo A1');
    await tester.tap(find.text(AppStrings.checkInTitle));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.faceCancelled), findsOneWidget);
    expect(find.text(AppStrings.checkedInTitle), findsNothing);
  });

  testWidgets('without face support (web) check-in is off', (tester) async {
    await pumpGedungApp(tester, faceService: FakeFaceService(supported: false));
    await loginAs(tester, 'Karyawan Demo A1');
    expect(find.text(AppStrings.checkInWebOnly), findsOneWidget);
    await tester.tap(find.text(AppStrings.checkInTitle));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.checkedInTitle), findsNothing);
  });

  testWidgets('Profil can delete the face data', (tester) async {
    final face = FakeFaceService();
    await pumpGedungApp(tester, faceService: face);
    await loginAs(tester, 'Karyawan Demo A1');
    await tester.tap(find.text(AppStrings.navProfile).first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(AppStrings.faceDataDelete));
    await tester.tap(find.text(AppStrings.faceDataDelete));
    await tester.pumpAndSettle();
    expect(face.deleted, isTrue);
    expect(find.text(AppStrings.faceDataNone), findsOneWidget);
  });
}
