import '../../models/app_user.dart';
import '../../models/building.dart';
import '../../models/company.dart';
import '../../models/loyalty_account.dart';
import '../../models/loyalty_transaction.dart';
import '../../models/service_item.dart';
import 'mock_database.dart';

/// Ids of the three accounts offered on the login screen.
/// Screens never use these; only the mock AuthRepository does.
const demoLoginUserIds = ['user-admin', 'user-hr-a', 'user-emp-a1'];

/// Fills [db] with dummy data. All names are fictional.
MockDatabase seedDemoData(MockDatabase db) {
  final start = DateTime(2026, 1, 1);

  db.buildings.add(
    const Building(
      id: 'bld-1',
      name: 'Menara Demo',
      geofence: GeoFence(latitude: -6.2, longitude: 106.8, radiusMeters: 100),
    ),
  );

  db.companies.addAll(const [
    Company(
      id: 'cmp-a',
      buildingId: 'bld-1',
      name: 'PT Contoh Satu',
      floors: [3, 4],
    ),
    Company(
      id: 'cmp-b',
      buildingId: 'bld-1',
      name: 'PT Contoh Dua',
      floors: [5],
    ),
    Company(
      id: 'cmp-c',
      buildingId: 'bld-1',
      name: 'PT Contoh Tiga',
      floors: [6, 7],
    ),
  ]);

  db.users.addAll(const [
    AppUser(
      id: 'user-admin',
      buildingId: 'bld-1',
      companyId: null,
      role: UserRole.adminGedung,
      name: 'Admin Gedung Demo',
    ),
    AppUser(
      id: 'user-hr-a',
      buildingId: 'bld-1',
      companyId: 'cmp-a',
      role: UserRole.hr,
      name: 'HR Demo Satu',
    ),
    AppUser(
      id: 'user-emp-a1',
      buildingId: 'bld-1',
      companyId: 'cmp-a',
      role: UserRole.employee,
      name: 'Karyawan Demo A1',
    ),
    AppUser(
      id: 'user-emp-a2',
      buildingId: 'bld-1',
      companyId: 'cmp-a',
      role: UserRole.employee,
      name: 'Karyawan Demo A2',
    ),
    AppUser(
      id: 'user-hr-b',
      buildingId: 'bld-1',
      companyId: 'cmp-b',
      role: UserRole.hr,
      name: 'HR Demo Dua',
    ),
    AppUser(
      id: 'user-emp-b1',
      buildingId: 'bld-1',
      companyId: 'cmp-b',
      role: UserRole.employee,
      name: 'Karyawan Demo B1',
    ),
  ]);

  // Every company member gets a points account with a welcome bonus.
  for (final user in db.users.where((u) => u.companyId != null)) {
    db.loyaltyAccounts[user.id] = LoyaltyAccount(userId: user.id, points: 150);
    db.loyaltyTransactions.add(
      LoyaltyTransaction(
        userId: user.id,
        amount: 150,
        reason: 'Bonus selamat datang',
        createdAt: start,
      ),
    );
  }

  db.services.addAll(const [
    ServiceItem(
      id: 'svc-galon',
      buildingId: 'bld-1',
      name: 'Galon Air Mineral 19L',
      pricePoints: 20,
      category: ServiceCategory.galon,
    ),
    ServiceItem(
      id: 'svc-drink',
      buildingId: 'bld-1',
      name: 'Minuman Kaleng',
      pricePoints: 8,
      category: ServiceCategory.vending,
    ),
    ServiceItem(
      id: 'svc-snack',
      buildingId: 'bld-1',
      name: 'Snack Ringan',
      pricePoints: 5,
      category: ServiceCategory.vending,
    ),
    ServiceItem(
      id: 'svc-bread',
      buildingId: 'bld-1',
      name: 'Roti Isi',
      pricePoints: 10,
      category: ServiceCategory.market,
    ),
    ServiceItem(
      id: 'svc-laundry',
      buildingId: 'bld-1',
      name: 'Cuci Kering per kg',
      pricePoints: 30,
      category: ServiceCategory.laundry,
    ),
  ]);

  return db;
}
