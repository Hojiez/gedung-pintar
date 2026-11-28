import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/app.dart';
import 'package:gedung_pintar/core/constants/app_strings.dart';
import 'package:gedung_pintar/data/app_dependencies.dart';
import 'package:gedung_pintar/data/mock/mock_building_repository.dart';
import 'package:gedung_pintar/data/mock/mock_company_repository.dart';
import 'package:gedung_pintar/data/mock/mock_service_repository.dart';
import 'package:gedung_pintar/features/admin/view_models/building_services_view_model.dart';
import 'package:gedung_pintar/features/admin/view_models/company_list_view_model.dart';
import 'package:gedung_pintar/models/company.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

void main() {
  setUpAll(initIntl);

  test('admin sees only companies of their building', () async {
    final db = freshDb()
      ..companies.add(
        const Company(
          id: 'cmp-x',
          buildingId: 'bld-2',
          name: 'PT Gedung Lain',
          floors: [1],
        ),
      );
    final vm = CompanyListViewModel(
      user: userById(db, 'user-admin'),
      companies: MockCompanyRepository(db),
      buildings: MockBuildingRepository(db),
    );
    await vm.load();
    expect(vm.building?.name, 'Menara Demo');
    expect(
      vm.companies.map((c) => c.id),
      unorderedEquals(['cmp-a', 'cmp-b', 'cmp-c']),
    );
    vm.dispose();
  });

  test('admin sees the building services', () async {
    final db = freshDb();
    final vm = BuildingServicesViewModel(
      user: userById(db, 'user-admin'),
      services: MockServiceRepository(db),
    );
    await vm.load();
    expect(vm.services, hasLength(5));
    vm.dispose();
  });

  testWidgets('admin pages show companies and services', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GedungPintarApp(dependencies: AppDependencies.mock(freshDb())),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Admin Gedung Demo'));
    await tester.pumpAndSettle();

    expect(find.text('PT Contoh Satu'), findsOneWidget);
    expect(find.text('PT Contoh Tiga'), findsOneWidget);
    expect(find.text('3 ${AppStrings.companyCount}'), findsOneWidget);

    await tester.tap(find.text(AppStrings.navServices).first);
    await tester.pumpAndSettle();
    expect(find.text('Galon Air Mineral 19L'), findsOneWidget);
    expect(find.text('5 ${AppStrings.serviceCount}'), findsOneWidget);
  });
}
