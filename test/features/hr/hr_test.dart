import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/constants/app_strings.dart';
import 'package:gedung_pintar/core/platform/file_service.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(initIntl);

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
    await tester.enterText(fields.at(2), 'EMP-010');
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.accountsCreatedTitle), findsOneWidget);
    await tester.tap(find.text(AppStrings.close));
    await tester.pumpAndSettle();
    expect(find.text('Karyawan Demo Baru'), findsOneWidget);
    expect(find.text('3 ${AppStrings.employeeCount}'), findsOneWidget);
  });

  testWidgets('HR downloads the template and imports a CSV', (tester) async {
    final files = FakeFileService();
    await pumpGedungApp(tester, files: files);
    await loginAs(tester, 'HR Demo Satu');

    await tester.tap(find.text(AppStrings.downloadTemplate));
    await tester.pumpAndSettle();
    expect(
      files.saved['template_karyawan.csv'],
      'nama,email,nomor_karyawan\r\n',
    );

    files.nextPick = const PickedTextFile(
      name: 'karyawan.csv',
      content:
          'nama;email;nomor_karyawan\nImpor Satu;i1@x.test;EMP-31\n'
          'Impor Dua;i2@x.test;EMP-32\n',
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
    await tester.tap(find.text(AppStrings.downloadPasswords));
    await tester.pumpAndSettle();
    expect(
      files.saved['password_karyawan.csv'],
      contains('Impor Satu,i1@x.test,EMP-31,'),
    );
    await tester.tap(find.text(AppStrings.close));
    await tester.pumpAndSettle();
    expect(find.text('4 ${AppStrings.employeeCount}'), findsOneWidget);
  });

  testWidgets('an import with bad rows saves nothing and lists the rows', (
    tester,
  ) async {
    final files = FakeFileService()
      ..nextPick = const PickedTextFile(
        name: 'salah.csv',
        content: 'nama,email,nomor_karyawan\nOk,ok@x.test,EMP-41\n,tanpa-nama@x.test,EMP-42\n',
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
