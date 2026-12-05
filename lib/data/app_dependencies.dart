import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'mock/mock_attendance_repository.dart';
import 'mock/mock_auth_repository.dart';
import 'mock/mock_building_repository.dart';
import 'mock/mock_company_repository.dart';
import 'mock/mock_database.dart';
import 'mock/mock_employee_repository.dart';
import 'mock/mock_loyalty_repository.dart';
import 'mock/mock_order_repository.dart';
import 'mock/mock_payment_repository.dart';
import 'mock/mock_reward_repository.dart';
import 'mock/mock_service_repository.dart';

import 'supabase/supabase_attendance_repository.dart';
import 'supabase/supabase_auth_repository.dart';
import 'supabase/supabase_building_repository.dart';
import 'supabase/supabase_company_repository.dart';
import 'supabase/supabase_employee_repository.dart';
import 'supabase/supabase_loyalty_repository.dart';
import 'supabase/supabase_order_repository.dart';
import 'supabase/supabase_payment_repository.dart';
import 'supabase/supabase_reward_repository.dart';
import 'supabase/supabase_service_repository.dart';
import 'supabase/supabase_support.dart';
import 'repositories/attendance_repository.dart';
import 'repositories/auth_repository.dart';
import 'repositories/building_repository.dart';
import 'repositories/company_repository.dart';
import 'repositories/employee_repository.dart';
import 'repositories/loyalty_repository.dart';
import 'repositories/order_repository.dart';
import 'repositories/payment_repository.dart';
import 'repositories/reward_repository.dart';
import 'repositories/service_repository.dart';

/// Every repository the app uses, typed by its interface.
///
/// This is the single place that decides which implementation is used.
/// The app uses [AppDependencies.supabase]; tests use [AppDependencies.mock].
/// No screen or view model knows which one it gets.
class AppDependencies {
  const AppDependencies({
    required this.auth,
    required this.buildings,
    required this.companies,
    required this.employees,
    required this.loyalty,
    required this.services,
    required this.orders,
    required this.attendance,
    required this.rewards,
    this.payments,
  });

  /// With [onlinePayment], services are paid through a simulated online
  /// payment (like the mobile app) instead of at the counter.
  factory AppDependencies.mock(MockDatabase db, {bool onlinePayment = false}) {
    final orders = MockOrderRepository(db);
    return AppDependencies(
      auth: MockAuthRepository(db),
      buildings: MockBuildingRepository(db),
      companies: MockCompanyRepository(db),
      employees: MockEmployeeRepository(db),
      loyalty: MockLoyaltyRepository(db),
      services: MockServiceRepository(db),
      orders: orders,
      attendance: MockAttendanceRepository(db),
      rewards: MockRewardRepository(db),
      payments: onlinePayment ? MockPaymentRepository(orders) : null,
    );
  }

  factory AppDependencies.supabase(SupabaseClient client) {
    final changes = PointsChanges();
    return AppDependencies(
      auth: SupabaseAuthRepository(client),
      buildings: SupabaseBuildingRepository(client),
      companies: SupabaseCompanyRepository(client),
      employees: SupabaseEmployeeRepository(client),
      loyalty: SupabaseLoyaltyRepository(client, changes),
      services: SupabaseServiceRepository(client),
      orders: SupabaseOrderRepository(client, changes),
      attendance: SupabaseAttendanceRepository(client, changes),
      rewards: SupabaseRewardRepository(client, changes),
      // Online payment (Midtrans) is for the mobile app only for now; the
      // website pays at the counter.
      payments: kIsWeb ? null : SupabasePaymentRepository(client, changes),
    );
  }

  final AuthRepository auth;
  final BuildingRepository buildings;
  final CompanyRepository companies;
  final EmployeeRepository employees;
  final LoyaltyRepository loyalty;
  final ServiceRepository services;
  final OrderRepository orders;
  final AttendanceRepository attendance;
  final RewardRepository rewards;

  /// Null when services are paid at the counter (the website).
  final PaymentRepository? payments;
}
