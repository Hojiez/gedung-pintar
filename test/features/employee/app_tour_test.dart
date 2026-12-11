import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/consent/consent_store.dart';
import 'package:gedung_pintar/core/constants/app_strings.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(initIntl);

  for (final (name, size) in [('desktop', desktopSize), ('phone', phoneSize)]) {
    testWidgets('first visit shows the tour; skip ends it for good ($name)', (
      tester,
    ) async {
      await pumpGedungApp(
        tester,
        size: size,
        consentStore: MemoryConsentStore(
          acceptedByDefault: true,
          tourSeenByDefault: false,
        ),
      );
      await loginAs(tester, 'Karyawan Demo A1');

      // Streak card is shown for this user, so all five steps run.
      expect(find.text(AppStrings.tourPointsTitle), findsOneWidget);
      expect(find.text('1/5'), findsOneWidget);

      await tester.tap(find.text(AppStrings.tourNext));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.tourCheckInTitle), findsOneWidget);
      expect(find.text('2/5'), findsOneWidget);

      await tester.tap(find.text(AppStrings.tourSkip));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.tourCheckInTitle), findsNothing);

      // Leaving and coming back does not start it again.
      await tester.tap(find.text(AppStrings.navServices).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.navHome).first);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.tourPointsTitle), findsNothing);

      // The button replays it, through to the menu step.
      await tester.ensureVisible(find.text(AppStrings.tourStart));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.tourStart));
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.text(AppStrings.tourNext));
        await tester.pumpAndSettle();
      }
      expect(find.text(AppStrings.tourMenuBody), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, AppStrings.tourDone));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.tourMenuBody), findsNothing);
    });
  }
}
