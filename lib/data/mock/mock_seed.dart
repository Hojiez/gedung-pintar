import '../../core/loyalty/loyalty_rules.dart';
import '../../models/app_user.dart';
import '../../models/building.dart';
import '../../models/company.dart';
import '../../models/loyalty_account.dart';
import '../../models/loyalty_transaction.dart';
import '../../models/reward_item.dart';
import '../../models/service_item.dart';
import 'mock_attendance_repository.dart';
import 'mock_database.dart';

/// Ids of the three accounts offered on the login screen.
/// Screens never use these; only the mock AuthRepository does.
const demoLoginUserIds = ['user-admin', 'user-hr-a', 'user-emp-a1'];

/// Password of every seeded account, shown on the login screen.
const demoPassword = 'demo1234';

/// Fills [db] with dummy data. All names and emails are fictional
/// (the `.test` domain is reserved and never reaches a real mailbox).
///
/// [withHistory] adds the last two weeks of check-ins, so the streak is
/// visible in the demo. Tests leave it off to start from a clean state.
MockDatabase seedDemoData(MockDatabase db, {bool withHistory = false}) {
  final start = DateTime(2026, 1, 1);

  db.buildings.add(
    const Building(
      id: 'bld-1',
      name: 'Menara Demo',
      geofence: GeoFence(latitude: -6.2, longitude: 106.8, radiusMeters: 100),
    ),
  );

  db.buildingAdmins['user-admin'] = {'bld-1'};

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
      email: 'admin@menara-demo.test',
    ),
    AppUser(
      id: 'user-hr-a',
      buildingId: 'bld-1',
      companyId: 'cmp-a',
      role: UserRole.hr,
      name: 'HR Demo Satu',
      email: 'hr@contoh-satu.test',
      employeeNumber: 'HR-001',
    ),
    AppUser(
      id: 'user-emp-a1',
      buildingId: 'bld-1',
      companyId: 'cmp-a',
      role: UserRole.employee,
      name: 'Karyawan Demo A1',
      email: 'a1@contoh-satu.test',
      employeeNumber: 'EMP-001',
    ),
    AppUser(
      id: 'user-emp-a2',
      buildingId: 'bld-1',
      companyId: 'cmp-a',
      role: UserRole.employee,
      name: 'Karyawan Demo A2',
      email: 'a2@contoh-satu.test',
      employeeNumber: 'EMP-002',
    ),
    AppUser(
      id: 'user-hr-b',
      buildingId: 'bld-1',
      companyId: 'cmp-b',
      role: UserRole.hr,
      name: 'HR Demo Dua',
      email: 'hr@contoh-dua.test',
      employeeNumber: 'HR-001',
    ),
    AppUser(
      id: 'user-emp-b1',
      buildingId: 'bld-1',
      companyId: 'cmp-b',
      role: UserRole.employee,
      name: 'Karyawan Demo B1',
      email: 'b1@contoh-dua.test',
      employeeNumber: 'EMP-001',
    ),
  ]);
  for (final user in db.users) {
    db.passwords[user.email] = demoPassword;
  }

  // Every company member gets a points account with a welcome bonus.
  for (final user in db.users.where((u) => u.companyId != null)) {
    db.loyaltyAccounts[user.id] = LoyaltyAccount(
      userId: user.id,
      points: LoyaltyRules.welcomeBonus,
    );
    db.loyaltyTransactions.add(
      LoyaltyTransaction(
        userId: user.id,
        amount: LoyaltyRules.welcomeBonus,
        reason: 'Bonus selamat datang',
        createdAt: start,
      ),
    );
  }

  // Services are paid in Rupiah: 1 point per Rp10.000.
  db.services.addAll(const [
    ServiceItem(
      id: 'svc-galon',
      buildingId: 'bld-1',
      name: 'Galon Air Mineral 19L',
      priceRupiah: 20000,
      category: ServiceCategory.galon,
    ),
    ServiceItem(
      id: 'svc-drink',
      buildingId: 'bld-1',
      name: 'Minuman Kaleng',
      priceRupiah: 8000,
      category: ServiceCategory.vending,
    ),
    ServiceItem(
      id: 'svc-snack',
      buildingId: 'bld-1',
      name: 'Snack Ringan',
      priceRupiah: 5000,
      category: ServiceCategory.vending,
    ),
    ServiceItem(
      id: 'svc-bread',
      buildingId: 'bld-1',
      name: 'Roti Isi',
      priceRupiah: 12000,
      category: ServiceCategory.market,
    ),
    ServiceItem(
      id: 'svc-laundry',
      buildingId: 'bld-1',
      name: 'Cuci Kering per kg',
      priceRupiah: 15000,
      category: ServiceCategory.laundry,
    ),
  ]);

  // Loyalty Shop. An employee with a full streak and normal spending earns
  // roughly 200–250 points a month, so a coffee takes a few weeks and the
  // tumbler about two months.
  db.rewards.addAll(const [
    RewardItem(
      id: 'rwd-laundry',
      buildingId: 'bld-1',
      name: 'Cuci Kering Gratis 1 kg',
      description: 'Senilai Rp15.000 di laundry gedung.',
      costPoints: 100,
      category: RewardCategory.laundry,
    ),
    RewardItem(
      id: 'rwd-coffee',
      buildingId: 'bld-1',
      name: 'Voucher Kopi',
      description: 'Senilai Rp25.000 di kafe lobi.',
      costPoints: 150,
      category: RewardCategory.food,
    ),
    RewardItem(
      id: 'rwd-parking',
      buildingId: 'bld-1',
      name: 'Parkir Gratis 1 Hari',
      description: 'Berlaku untuk mobil atau motor.',
      costPoints: 200,
      category: RewardCategory.parking,
    ),
    RewardItem(
      id: 'rwd-lunch',
      buildingId: 'bld-1',
      name: 'Voucher Makan Siang',
      description: 'Senilai Rp50.000 di food court.',
      costPoints: 300,
      category: RewardCategory.food,
    ),
    RewardItem(
      id: 'rwd-tumbler',
      buildingId: 'bld-1',
      name: 'Tumbler Gedung Pintar',
      description: 'Merchandise resmi gedung.',
      costPoints: 500,
      category: RewardCategory.merchandise,
    ),
  ]);

  if (withHistory) _seedAttendanceHistory(db);
  return db;
}

/// Check-ins on every workday of the last two weeks and on this week's
/// workdays before today, for every company member. Uses the same code as
/// a real check-in, so streak bonuses are added the same way.
void _seedAttendanceHistory(MockDatabase db) {
  final attendance = MockAttendanceRepository(db);
  final today = db.now();
  final todayDate = DateTime(today.year, today.month, today.day);
  final thisMonday = DateTime(
    today.year,
    today.month,
    today.day - (today.weekday - 1),
  );

  for (final user in db.users.where((u) => u.companyId != null)) {
    for (var dayOffset = -14; dayOffset < 7; dayOffset++) {
      final day = DateTime(
        thisMonday.year,
        thisMonday.month,
        thisMonday.day + dayOffset,
        8,
        5,
      );
      if (day.weekday > DateTime.friday) continue;
      if (!day.isBefore(todayDate)) break;
      attendance.recordCheckIn(user, day);
    }
  }
}
