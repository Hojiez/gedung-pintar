import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/constants/app_strings.dart';
import 'package:gedung_pintar/core/platform/file_service.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// Picks a floor in the add-employee dialog.
Future<void> pickFloor(WidgetTester tester, int floor) async {
  await tester.tap(find.byType(DropdownButtonFormField<int>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Lantai $floor').last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(initIntl);

  testWidgets('an employee added by HR can log in and sees their points', (
    tester,
  ) async {
    final db = freshDb();
    await pumpGedungApp(tester, db: db);
    await loginAs(tester, 'HR Demo Satu');
    await tester.tap(find.widgetWithText(FilledButton, AppStrings.addEmployee));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Nando');
    await tester.enterText(fields.at(1), 'nando@contoh-satu.test');
    await pickFloor(tester, 3);
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();
    final password = db.passwords['nando@contoh-satu.test']!;
    await tester.tap(find.text(AppStrings.close));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.logout).first);
    await tester.pumpAndSettle();

    final login = find.byType(TextFormField);
    await tester.enterText(login.at(0), 'nando@contoh-satu.test');
    await tester.enterText(login.at(1), password);
    await tester.tap(find.widgetWithText(FilledButton, AppStrings.signIn));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.changePasswordTitle), findsOneWidget);
    final newPwFields = find.byType(TextFormField);
    await tester.enterText(newPwFields.at(0), 'rahasia123');
    await tester.enterText(newPwFields.at(1), 'rahasia123');
    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.saveNewPassword),
    );
    await tester.pumpAndSettle();

    expect(find.text('Halo, Nando'), findsOneWidget);
    expect(find.text('150 poin'), findsOneWidget);
    expect(find.text('Bonus selamat datang'), findsOneWidget);
    await tester.tap(find.text(AppStrings.navRewards).first);
    await tester.pumpAndSettle();
    expect(find.text('Voucher Kopi'), findsOneWidget);
    expect(find.text('Akun poin tidak ditemukan.'), findsNothing);
  });

  testWidgets('HR adds one employee and sees the temporary password', (
    tester,
  ) async {
    await pumpGedungApp(tester);
    await loginAs(tester, 'HR Demo Satu');
    expect(find.text('Karyawan Demo A1'), findsOneWidget);
    expect(find.text('Karyawan Demo B1'), findsNothing); // other company

    await tester.tap(find.widgetWithText(FilledButton, AppStrings.addEmployee));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.nameRequired), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Karyawan Demo Baru');
    await tester.enterText(fields.at(1), 'baru@contoh-satu.test');
    // The floor is required.
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.floorRequired), findsOneWidget);
    await pickFloor(tester, 4);
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.accountsCreatedTitle), findsOneWidget);
    await tester.tap(find.text(AppStrings.close));
    await tester.pumpAndSettle();
    expect(find.text('Karyawan Demo Baru'), findsOneWidget);
    expect(find.text('baru@contoh-satu.test · EMP-003 · Lantai 4'), findsOneWidget);
    expect(find.text('3 ${AppStrings.employeeCount}'), findsOneWidget);
  });

  testWidgets('HR downloads the template and imports a CSV', (tester) async {
    final files = FakeFileService();
    await pumpGedungApp(tester, files: files);
    await loginAs(tester, 'HR Demo Satu');

    await tester.tap(find.text(AppStrings.downloadTemplate));
    await tester.pumpAndSettle();
    expect(files.saved['template_karyawan.csv'], 'nama,email\r\n');

    files.nextPick = const PickedTextFile(
      name: 'karyawan.csv',
      content:
          'nama;email\nImpor Satu;i1@x.test\n'
          'Impor Dua;i2@x.test\n',
    );
    await tester.tap(find.text(AppStrings.uploadCsv));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('2 ${AppStrings.importConfirmBody}'),
      findsOneWidget,
    );
    await tester.tap(find.text(AppStrings.importAction));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.accountsCreatedTitle), findsOneWidget);
    expect(find.text(AppStrings.downloadPasswords), findsNothing);
    expect(find.text(AppStrings.copyAll), findsOneWidget);
    await tester.tap(find.text(AppStrings.close));
    await tester.pumpAndSettle();
    expect(find.text('4 ${AppStrings.employeeCount}'), findsOneWidget);
    expect(find.byTooltip(AppStrings.viewInitialPassword), findsNWidgets(2));
  });

  testWidgets('an import with bad rows saves nothing and lists the rows', (
    tester,
  ) async {
    final files = FakeFileService()
      ..nextPick = const PickedTextFile(
        name: 'salah.csv',
        content: 'nama,email\nOk,ok@x.test\n,tanpa-nama@x.test\n',
      );
    await pumpGedungApp(tester, files: files);
    await loginAs(tester, 'HR Demo Satu');
    await tester.tap(find.text(AppStrings.uploadCsv));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.importAction));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.importErrorsTitle), findsOneWidget);
    expect(find.text('${AppStrings.row} 3: Nama wajib diisi.'), findsOneWidget);
    await tester.tap(find.text(AppStrings.close));
    await tester.pumpAndSettle();
    expect(find.text('2 ${AppStrings.employeeCount}'), findsOneWidget);
  });
}
