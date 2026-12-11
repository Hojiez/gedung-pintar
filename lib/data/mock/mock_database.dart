import 'dart:async';

import '../../models/app_user.dart';
import '../../models/attendance_record.dart';
import '../../models/building.dart';
import '../../models/company.dart';
import '../../models/loyalty_account.dart';
import '../../models/loyalty_transaction.dart';
import '../../models/order.dart';
import '../../models/reward_item.dart';
import '../../models/reward_redemption.dart';
import '../../models/service_item.dart';

/// In-memory "tables" shared by all mock repositories.
///
/// It plays the role a real database (Supabase/Postgres) will play later.
/// Data is lost when the app restarts.
class MockDatabase {
  MockDatabase({this.latency = Duration.zero, DateTime Function()? clock})
    : now = clock ?? DateTime.now;

  /// Fake network delay so loading states are visible in the app.
  /// Tests use [Duration.zero].
  final Duration latency;

  /// Current time. Tests can pass a fixed clock.
  final DateTime Function() now;

  final List<Building> buildings = [];
  final List<Company> companies = [];
  final List<AppUser> users = [];

  /// Admin user id -> ids of the buildings that admin manages.
  final Map<String, Set<String>> buildingAdmins = {};
  final Map<String, LoyaltyAccount> loyaltyAccounts = {};
  final List<LoyaltyTransaction> loyaltyTransactions = [];
  final List<ServiceItem> services = [];
  final List<Order> orders = [];
  final List<AttendanceRecord> attendance = [];
  final List<RewardItem> rewards = [];
  final List<RewardRedemption> redemptions = [];

  /// Email (lower case) -> password. Plain text is only acceptable in this
  /// mock; Supabase Auth stores hashed passwords on the server.
  final Map<String, String> passwords = {};

  /// userId -> initial temporary password, cleared once the employee changes it.
  final Map<String, String> initialPasswords = {};

  int _sequence = 0;

  final _changes = StreamController<String>.broadcast();

  /// Emits a table name ("loyalty", "orders", ...) whenever it changes.
  /// Stands in for Supabase Realtime.
  Stream<String> get changes => _changes.stream;

  void markChanged(String table) => _changes.add(table);

  /// Generates ids like `order-1`, `user-2`.
  String nextId(String prefix) => '$prefix-${++_sequence}';

  Future<void> simulateLatency() =>
      latency == Duration.zero ? Future.value() : Future.delayed(latency);
}
