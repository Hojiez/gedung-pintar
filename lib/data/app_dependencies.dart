import 'mock/mock_attendance_repository.dart';
import 'mock/mock_auth_repository.dart';
import 'mock/mock_building_repository.dart';
import 'mock/mock_company_repository.dart';
import 'mock/mock_database.dart';
import 'mock/mock_employee_repository.dart';
import 'mock/mock_loyalty_repository.dart';
import 'mock/mock_order_repository.dart';
import 'mock/mock_reward_repository.dart';
import 'mock/mock_service_repository.dart';
import 'repositories/attendance_repository.dart';
import 'repositories/auth_repository.dart';
import 'repositories/building_repository.dart';
import 'repositories/company_repository.dart';
import 'repositories/employee_repository.dart';
import 'repositories/loyalty_repository.dart';
import 'repositories/order_repository.dart';
import 'repositories/reward_repository.dart';
import 'repositories/service_repository.dart';

/// Every repository the app uses, typed by its interface.
///
/// This is the single place that decides which implementation is used.
/// To move to Supabase, add an `AppDependencies.supabase(...)` factory here;
/// no screen or view model has to change.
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
  });

  factory AppDependencies.mock(MockDatabase db) => AppDependencies(
    auth: MockAuthRepository(db),
    buildings: MockBuildingRepository(db),
    companies: MockCompanyRepository(db),
    employees: MockEmployeeRepository(db),
    loyalty: MockLoyaltyRepository(db),
    services: MockServiceRepository(db),
    orders: MockOrderRepository(db),
    attendance: MockAttendanceRepository(db),
    rewards: MockRewardRepository(db),
  );

  final AuthRepository auth;
  final BuildingRepository buildings;
  final CompanyRepository companies;
  final EmployeeRepository employees;
  final LoyaltyRepository loyalty;
  final ServiceRepository services;
  final OrderRepository orders;
  final AttendanceRepository attendance;
  final RewardRepository rewards;
}
