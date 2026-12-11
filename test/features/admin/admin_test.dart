import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/constants/app_strings.dart';
import 'package:gedung_pintar/core/result.dart';
import 'package:gedung_pintar/data/repositories/company_repository.dart';
import 'package:gedung_pintar/models/app_user.dart';
import 'package:gedung_pintar/data/mock/mock_building_repository.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
import 'package:gedung_pintar/models/building.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gedung_pintar/data/mock/mock_company_repository.dart';
import 'package:gedung_pintar/data/mock/mock_service_repository.dart';
import 'package:gedung_pintar/features/admin/view_models/building_services_view_model.dart';
import 'package:gedung_pintar/features/admin/view_models/company_list_view_model.dart';
import 'package:gedung_pintar/models/company.dart';
import 'package:gedung_pintar/models/service_item.dart';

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
          geofence: GeoFence(
            latitude: -6.3,
            longitude: 106.9,
            radiusMeters: 80,
          ),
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

    test(
      'switching changes the admin building, only to a managed one',
      () async {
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
      },
    );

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

  group('companies and catalog', () {
    CompanyRepository companiesOf(MockDatabase db) => MockCompanyRepository(db);

    Future<Result<NewCompany>> add(
      MockDatabase db, {
      String name = 'PT Baru',
      List<int> floors = const [2],
      String hrEmail = 'hr@baru.test',
    }) => companiesOf(db).createCompany(
      userById(db, 'user-admin'),
      name: name,
      floors: floors,
      hrName: 'HR Baru',
      hrEmail: hrEmail,
    );

    test('a new company gets its floors sorted and an HR login', () async {
      final db = freshDb();
      final made = unwrap(await add(db, floors: [4, 2, 4]));
      expect(made.company.floors, [2, 4]);
      expect(made.hr.user.role, UserRole.hr);
      expect(made.hr.user.companyId, made.company.id);
      expect(made.hr.user.mustChangePassword, isTrue);
      expect(db.passwords['hr@baru.test'], made.hr.temporaryPassword);
      final listed = unwrap(
        await companiesOf(db)
            .listCompaniesInMyBuilding(userById(db, 'user-admin')),
      );
      expect(listed.map((c) => c.name), contains('PT Baru'));
    });

    test('bad floors, names and e-mails are rejected', () async {
      final db = freshDb(); // 10 floors, PT Contoh Satu exists
      expect(failureOf(await add(db, floors: [])), isA<ValidationFailure>());
      expect(failureOf(await add(db, floors: [11])), isA<ValidationFailure>());
      expect(failureOf(await add(db, floors: [0])), isA<ValidationFailure>());
      expect(
        failureOf(await add(db, name: 'pt contoh satu')),
        isA<ValidationFailure>(),
      );
      expect(
        failureOf(await add(db, hrEmail: 'hr@contoh-satu.test')),
        isA<ValidationFailure>(),
      );
      expect(
        failureOf(await add(db, hrEmail: 'bukan-email')),
        isA<ValidationFailure>(),
      );
      expect(db.companies, hasLength(3)); // nothing was saved
    });

    test('only the building admin can add a company', () async {
      final db = freshDb();
      expect(
        failureOf(
          await companiesOf(db).createCompany(
            userById(db, 'user-hr-a'),
            name: 'PT Nakal',
            floors: const [1],
            hrName: 'X',
            hrEmail: 'x@nakal.test',
          ),
        ),
        isA<PermissionDenied>(),
      );
    });

    test('a new building copies the catalog only when asked', () async {
      final db = freshDb();
      final repo = MockBuildingRepository(db);
      final admin = userById(db, 'user-admin');
      final sourceServices = db.services
          .where((s) => s.buildingId == 'bld-1')
          .length;
      final sourceRewards = db.rewards
          .where((r) => r.buildingId == 'bld-1')
          .length;

      final copied = unwrap(
        await repo.createBuilding(
          admin,
          name: 'Dengan Salinan',
          totalFloors: 5,
          latitude: 0,
          longitude: 0,
          copyCatalogFrom: 'bld-1',
        ),
      );
      final empty = unwrap(
        await repo.createBuilding(
          admin,
          name: 'Tanpa Salinan',
          totalFloors: 5,
          latitude: 0,
          longitude: 0,
        ),
      );
      expect(
        db.services.where((s) => s.buildingId == copied.id),
        hasLength(sourceServices),
      );
      expect(
        db.rewards.where((r) => r.buildingId == copied.id),
        hasLength(sourceRewards),
      );
      expect(db.services.where((s) => s.buildingId == empty.id), isEmpty);
      // Copies are new rows, not shared ones.
      final ids = db.services.map((s) => s.id).toSet();
      expect(ids, hasLength(db.services.length));
    });

    test(
      'the catalog cannot be copied from a building the admin does not manage',
      () async {
        final db = freshDb();
        db.buildings.add(
          const Building(
            id: 'bld-x',
            name: 'Bukan Milik Admin',
            geofence: GeoFence(latitude: 0, longitude: 0, radiusMeters: 50),
          ),
        );
        expect(
          failureOf(
            await MockBuildingRepository(db).createBuilding(
              userById(db, 'user-admin'),
              name: 'Curang',
              totalFloors: 3,
              latitude: 0,
              longitude: 0,
              copyCatalogFrom: 'bld-x',
            ),
          ),
          isA<PermissionDenied>(),
        );
        expect(db.buildings.where((b) => b.name == 'Curang'), isEmpty);
      },
    );

    testWidgets('admin adds a PT on a floor and its HR can log in', (
      tester,
    ) async {
      final db = freshDb();
      await pumpGedungApp(tester, db: db);
      await loginAs(tester, 'Admin Gedung Demo');

      await tester.tap(find.byTooltip('Tambah PT di lantai 9'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'PT Lantai Sembilan');
      await tester.enterText(fields.at(1), 'Hera');
      await tester.enterText(fields.at(2), 'hera@lantai9.test');
      await tester.tap(find.text(AppStrings.save));
      await tester.pumpAndSettle();

      // The password is shown once; the floor now lists the company.
      final password = db.passwords['hera@lantai9.test']!;
      expect(find.text(password), findsOneWidget);
      await tester.tap(find.text(AppStrings.close));
      await tester.pumpAndSettle();
      expect(find.text('PT Lantai Sembilan'), findsOneWidget);

      await tester.tap(find.text(AppStrings.logout).first);
      await tester.pumpAndSettle();
      final login = find.byType(TextFormField);
      await tester.enterText(login.at(0), 'hera@lantai9.test');
      await tester.enterText(login.at(1), password);
      await tester.tap(find.widgetWithText(FilledButton, AppStrings.signIn));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.changePasswordTitle), findsOneWidget);
    });
  });

  testWidgets('the floor list card is as tall as its rows, not the page', (
    tester,
  ) async {
    await pumpGedungApp(tester); // Menara Demo: 10 floors, 900 px window
    await loginAs(tester, 'Admin Gedung Demo');
    final card = tester.getSize(find.byType(Card).first);
    final rows = tester.getSize(find.byType(ListTile).first).height * 10;
    expect(card.height, lessThan(rows + 40));
  });

  group('product search, filter and edit', () {
    BuildingServicesViewModel vmFor(MockDatabase db) => BuildingServicesViewModel(
      user: userById(db, 'user-admin'),
      services: MockServiceRepository(db),
    );

    test('search ignores case, the category filter narrows, clear resets', () async {
      final vm = vmFor(freshDb());
      await vm.load();
      expect(vm.visible, hasLength(5));

      vm.setQuery('  GALON ');
      expect(vm.visible.map((s) => s.name), ['Galon Air Mineral 19L']);

      vm.setQuery('');
      vm.setCategory(ServiceCategory.vending);
      expect(vm.visible.map((s) => s.name), ['Minuman Kaleng', 'Snack Ringan']);
      expect(vm.countIn(ServiceCategory.vending), 2);

      vm.setQuery('snack'); // both together
      expect(vm.visible.map((s) => s.name), ['Snack Ringan']);

      vm.clearFilters();
      expect(vm.visible, hasLength(5));
      expect(vm.isFiltering, isFalse);
      vm.dispose();
    });

    test('editing changes the product in place and keeps the filter', () async {
      final db = freshDb();
      final vm = vmFor(db);
      await vm.load();
      vm.setCategory(ServiceCategory.market);
      final roti = vm.services.firstWhere((s) => s.name == 'Roti Isi');
      unwrap(
        await vm.updateService(
          roti.id,
          name: ' Roti Isi Coklat ',
          priceRupiah: 17000,
          category: ServiceCategory.market,
        ),
      );
      expect(vm.visible.map((s) => s.name), contains('Roti Isi Coklat'));
      expect(vm.services, hasLength(5)); // edited, not added
      expect(db.services.firstWhere((s) => s.id == roti.id).priceRupiah, 17000);
      vm.dispose();
    });

    test('bad edits and other buildings are rejected', () async {
      final db = freshDb();
      db.services.add(
        const ServiceItem(
          id: 'svc-other',
          buildingId: 'bld-2',
          name: 'Produk Gedung Lain',
          priceRupiah: 1000,
          category: ServiceCategory.market,
        ),
      );
      final repo = MockServiceRepository(db);
      final admin = userById(db, 'user-admin');
      final own = db.services.first;
      Future<Result<ServiceItem>> edit(String id, {String name = 'X', int price = 1}) =>
          repo.updateService(
            admin,
            id: id,
            name: name,
            priceRupiah: price,
            category: ServiceCategory.market,
          );
      expect(failureOf(await edit(own.id, name: '  ')), isA<ValidationFailure>());
      expect(failureOf(await edit(own.id, price: -1)), isA<ValidationFailure>());
      expect(failureOf(await edit('svc-other')), isA<NotFound>());
      expect(db.services.firstWhere((s) => s.id == 'svc-other').name, 'Produk Gedung Lain');
      expect(
        failureOf(
          await repo.updateService(
            userById(db, 'user-hr-a'),
            id: own.id,
            name: 'X',
            priceRupiah: 1,
            category: ServiceCategory.market,
          ),
        ),
        isA<PermissionDenied>(),
      );
    });

    testWidgets('admin searches, filters and edits a product', (tester) async {
      await pumpGedungApp(tester);
      await loginAs(tester, 'Admin Gedung Demo');
      await tester.tap(find.text(AppStrings.navServices).first);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'galon');
      await tester.pumpAndSettle();
      expect(find.text('Galon Air Mineral 19L'), findsOneWidget);
      expect(find.text('Roti Isi'), findsNothing);
      expect(find.text('1 dari 5 ${AppStrings.serviceCount}'), findsOneWidget);

      await tester.tap(find.byTooltip('Hapus pencarian'));
      await tester.pumpAndSettle();
      expect(find.text('Roti Isi'), findsOneWidget);

      await tester.tap(find.text('Vending (2)'));
      await tester.pumpAndSettle();
      expect(find.text('Snack Ringan'), findsOneWidget);
      expect(find.text('Roti Isi'), findsNothing);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Tidak ada produk yang cocok.'), findsOneWidget);
      await tester.tap(find.text('Hapus filter'));
      await tester.pumpAndSettle();
      expect(find.text('Roti Isi'), findsOneWidget);

      await tester.tap(find.byTooltip('Edit Roti Isi'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Produk / Layanan'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(1), '17000');
      await tester.tap(find.text(AppStrings.save));
      await tester.pumpAndSettle();
      expect(find.text('Rp17.000'), findsOneWidget);
      expect(find.text('"Roti Isi" diperbarui.'), findsOneWidget);
    });
  });

  testWidgets('admin pages show companies and services', (tester) async {
    await pumpGedungApp(tester);
    await loginAs(tester, 'Admin Gedung Demo');

    // PT Contoh Satu rents floors 3 and 4, so it is listed under both.
    expect(find.text('PT Contoh Satu'), findsNWidgets(2));
    expect(find.text('3 ${AppStrings.companyCount}'), findsOneWidget);

    await tester.tap(find.text(AppStrings.navServices).first);
    await tester.pumpAndSettle();
    expect(find.text('Galon Air Mineral 19L'), findsOneWidget);
    expect(find.text('Rp20.000'), findsOneWidget);
  });
}
