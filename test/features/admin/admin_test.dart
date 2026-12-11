import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/constants/app_strings.dart';
import 'package:gedung_pintar/core/result.dart';
import 'package:gedung_pintar/data/mock/mock_building_repository.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
import 'package:gedung_pintar/models/building.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gedung_pintar/data/mock/mock_company_repository.dart';
import 'package:gedung_pintar/data/mock/mock_service_repository.dart';
import 'package:gedung_pintar/features/admin/view_models/building_services_view_model.dart';
import 'package:gedung_pintar/features/admin/view_models/company_list_view_model.dart';
import 'package:gedung_pintar/models/company.dart';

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

  group('multi-building admin', () {
    MockDatabase dbWithSecondBuilding() {
      final db = freshDb();
      db.buildings.add(
        const Building(
          id: 'bld-2',
          name: 'Menara Kedua',
          totalFloors: 5,
          geofence: GeoFence(latitude: -6.3, longitude: 106.9, radiusMeters: 80),
        ),
      );
      db.buildingAdmins['user-admin']!.add('bld-2');
      return db;
    }

    test('a new building is listed and managed by its creator', () async {
      final db = freshDb();
      final repo = MockBuildingRepository(db);
      final admin = userById(db, 'user-admin');
      final created = unwrap(
        await repo.createBuilding(
          admin,
          name: 'Menara Baru',
          totalFloors: 12,
          latitude: -6.2,
          longitude: 106.8,
        ),
      );
      final mine = unwrap(await repo.listMyBuildings(admin));
      expect(mine.map((b) => b.id), contains(created.id));
      expect(mine, hasLength(2));
    });

    test('switching changes the admin building, only to a managed one', () async {
      final db = dbWithSecondBuilding();
      final repo = MockBuildingRepository(db);
      final admin = userById(db, 'user-admin');
      unwrap(await repo.switchBuilding(admin, 'bld-2'));
      expect(userById(db, 'user-admin').buildingId, 'bld-2');

      db.buildings.add(
        const Building(
          id: 'bld-3',
          name: 'Bukan Milik Admin',
          geofence: GeoFence(latitude: 0, longitude: 0, radiusMeters: 50),
        ),
      );
      expect(
        failureOf(await repo.switchBuilding(admin, 'bld-3')),
        isA<PermissionDenied>(),
      );
      expect(userById(db, 'user-admin').buildingId, 'bld-2');
    });

    test('floors cannot drop below a floor a company already uses', () async {
      final db = freshDb(); // PT Contoh Tiga is on floor 7
      final repo = MockBuildingRepository(db);
      final admin = userById(db, 'user-admin');
      final building = unwrap(await repo.getMyBuilding(admin));
      expect(
        failureOf(
          await repo.updateBuilding(
            admin,
            id: building.id,
            name: building.name,
            totalFloors: 6,
            geofence: building.geofence,
          ),
        ),
        isA<ValidationFailure>(),
      );
      final ok = unwrap(
        await repo.updateBuilding(
          admin,
          id: building.id,
          name: 'Menara Baru Nama',
          totalFloors: 7,
          geofence: building.geofence,
        ),
      );
      expect(ok.name, 'Menara Baru Nama');
      expect(ok.totalFloors, 7);
    });

    testWidgets('pages already opened show the new building after a switch', (
      tester,
    ) async {
      await pumpGedungApp(tester, db: dbWithSecondBuilding());
      await loginAs(tester, 'Admin Gedung Demo');
      await tester.tap(find.text(AppStrings.navServices).first);
      await tester.pumpAndSettle();
      expect(find.text('Galon Air Mineral 19L'), findsOneWidget);

      await tester.tap(find.text(AppStrings.navBuildings).first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Pakai'));
      await tester.pumpAndSettle();

      // The Layanan tab was opened before the switch; it must not keep
      // showing Menara Demo's catalog.
      await tester.tap(find.text(AppStrings.navServices).first);
      await tester.pumpAndSettle();
      expect(find.text('Galon Air Mineral 19L'), findsNothing);
      await tester.tap(find.text(AppStrings.navCompanies).first);
      await tester.pumpAndSettle();
      expect(find.text('PT Contoh Satu'), findsNothing);
      expect(find.text('0 ${AppStrings.companyCount}'), findsOneWidget);
    });
  });

  testWidgets('admin pages show companies and services', (tester) async {
    await pumpGedungApp(tester);
    await loginAs(tester, 'Admin Gedung Demo');

    expect(find.text('PT Contoh Satu'), findsOneWidget);
    expect(find.text('3 ${AppStrings.companyCount}'), findsOneWidget);

    await tester.tap(find.text(AppStrings.navServices).first);
    await tester.pumpAndSettle();
    expect(find.text('Galon Air Mineral 19L'), findsOneWidget);
    expect(find.text('Rp20.000'), findsOneWidget);
  });
}
