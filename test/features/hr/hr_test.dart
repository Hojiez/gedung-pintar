import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/app.dart';
import 'package:gedung_pintar/core/constants/app_strings.dart';
import 'package:gedung_pintar/core/result.dart';
import 'package:gedung_pintar/data/app_dependencies.dart';
import 'package:gedung_pintar/data/mock/mock_company_repository.dart';
import 'package:gedung_pintar/data/mock/mock_employee_repository.dart';
import 'package:gedung_pintar/features/hr/view_models/employee_list_view_model.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(initIntl);

  group('EmployeeListViewModel', () {
    test('HR of company A only sees company A, then adds one', () async {
      final db = freshDb();
      final vm = EmployeeListViewModel(
        user: userById(db, 'user-hr-a'),
        employees: MockEmployeeRepository(db),
        companies: MockCompanyRepository(db),
      );
      await vm.load();
      expect(vm.company?.name, 'PT Contoh Satu');
      expect(
        vm.employees.map((e) => e.id),
        unorderedEquals(['user-emp-a1', 'user-emp-a2']),
      );

      final result = await vm.addEmployee('Karyawan Baru');
      expect(result, isA<Ok<Object>>());
      expect(vm.employees, hasLength(3));
      expect(vm.employees.every((e) => e.companyId == 'cmp-a'), isTrue);
      vm.dispose();
    });

    test('an empty name is rejected by the repository', () async {
      final db = freshDb();
      final vm = EmployeeListViewModel(
        user: userById(db, 'user-hr-a'),
        employees: MockEmployeeRepository(db),
        companies: MockCompanyRepository(db),
      );
      await vm.load();
      expect(failureOf(await vm.addEmployee('  ')), isA<ValidationFailure>());
      expect(vm.employees, hasLength(2));
      vm.dispose();
    });
  });

  testWidgets('HR adds an employee through the form', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GedungPintarApp(dependencies: AppDependencies.mock(freshDb())),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('HR Demo Satu'));
    await tester.pumpAndSettle();

    expect(find.text('Karyawan Demo A1'), findsOneWidget);
    expect(find.text('Karyawan Demo B1'), findsNothing); // other company

    await tester.tap(find.widgetWithText(FilledButton, AppStrings.addEmployee));
    await tester.pumpAndSettle();

    // Empty submit shows the validation message.
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.nameRequired), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Karyawan Demo Baru');
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.employeeAdded), findsOneWidget);
    expect(find.text('Karyawan Demo Baru'), findsOneWidget);
    expect(find.text('3 ${AppStrings.employeeCount}'), findsOneWidget);
  });
}
