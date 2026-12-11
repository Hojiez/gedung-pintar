import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/delivery/delivery_rules.dart';
import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/attendance_record.dart';
import '../../models/building.dart';
import '../../models/company.dart';
import '../../models/loyalty_transaction.dart';
import '../../models/order.dart';
import '../../models/reward_item.dart';
import '../../models/reward_redemption.dart';
import '../../models/service_item.dart';

typedef Row = Map<String, dynamic>;

/// Runs a Supabase call and turns its errors into [AppFailure]s.
///
/// The database functions raise these SQLSTATE codes on purpose
/// (see supabase/migrations/0001_schema.sql):
///   22023 invalid input, P0002 not found, 42501 no access,
///   GP001 not enough points.
Future<Result<T>> guard<T>(Future<T> Function() call) async {
  try {
    return Result.ok(await call());
  } on PostgrestException catch (e) {
    return Result.err(failureFromPostgrest(e));
  } on AuthException catch (e) {
    return Result.err(
      e.code == 'invalid_credentials'
          ? const ValidationFailure('Email atau password salah.')
          : ServerFailure(e.message),
    );
  } on TimeoutException {
    return const Result.err(ServerFailure());
  } catch (_) {
    // No internet, DNS failure, unexpected response...
    return const Result.err(ServerFailure());
  }
}

AppFailure failureFromPostgrest(PostgrestException e) => switch (e.code) {
  '22023' => ValidationFailure(e.message),
  'P0002' => NotFound(e.message),
  'PGRST116' => const NotFound(), // .single() found no row
  '42501' => const PermissionDenied(),
  'GP001' => _insufficientPoints(e),
  _ => const ServerFailure(),
};

AppFailure _insufficientPoints(PostgrestException e) {
  try {
    final detail = jsonDecode(e.details as String) as Map<String, dynamic>;
    return InsufficientPoints(
      required: detail['required'] as int,
      available: detail['available'] as int,
    );
  } catch (_) {
    return ValidationFailure(e.message);
  }
}

// ---------------------------------------------------------------- mapping
// Database rows (snake_case) to the app's models.

DateTime _time(Object? value) => DateTime.parse(value as String).toLocal();

UserRole roleFromDb(String value) => switch (value) {
  'admin_gedung' => UserRole.adminGedung,
  'hr' => UserRole.hr,
  _ => UserRole.employee,
};

AppUser userFromRow(Row r) => AppUser(
  id: r['id'] as String,
  buildingId: r['building_id'] as String,
  companyId: r['company_id'] as String?,
  role: roleFromDb(r['role'] as String),
  name: r['name'] as String,
  email: r['email'] as String,
  employeeNumber: r['employee_number'] as String?,
  avatarUrl: r['avatar_url'] as String?,
  phone: r['phone'] as String?,
  floor: (r['floor'] as num?)?.toInt(),
  mustChangePassword: (r['must_change_password'] as bool?) ?? false,
  passwordResetRequestedAt: r['password_reset_requested_at'] == null
      ? null
      : _time(r['password_reset_requested_at']),
);

Building buildingFromRow(Row r) => Building(
  id: r['id'] as String,
  name: r['name'] as String,
  totalFloors: (r['total_floors'] as num?)?.toInt() ?? 10,
  geofence: GeoFence(
    latitude: (r['latitude'] as num).toDouble(),
    longitude: (r['longitude'] as num).toDouble(),
    radiusMeters: (r['radius_meters'] as num).toDouble(),
  ),
);

Company companyFromRow(Row r) => Company(
  id: r['id'] as String,
  buildingId: r['building_id'] as String,
  name: r['name'] as String,
  floors: [for (final f in r['floors'] as List) f as int],
);

LoyaltyTransaction transactionFromRow(Row r) => LoyaltyTransaction(
  userId: r['user_id'] as String,
  amount: r['amount'] as int,
  reason: r['reason'] as String,
  createdAt: _time(r['created_at']),
);

ServiceItem serviceFromRow(Row r) => ServiceItem(
  id: r['id'] as String,
  buildingId: r['building_id'] as String,
  name: r['name'] as String,
  priceRupiah: r['price_rupiah'] as int,
  category: ServiceCategory.values.byName(r['category'] as String),
);

/// Expects the order's items embedded as `order_items`.
/// The database spells statuses in snake_case.
OrderStatus orderStatusFromDb(String status) => switch (status) {
  'awaiting_payment' => OrderStatus.awaitingPayment,
  _ => OrderStatus.values.byName(status),
};

Order orderFromRow(Row r) {
  final items = [for (final i in r['order_items'] as List) i as Row]
    ..sort((a, b) => (a['line_no'] as int).compareTo(b['line_no'] as int));
  return Order(
    id: '${r['id']}',
    userId: r['user_id'] as String,
    buildingId: r['building_id'] as String,
    items: [
      for (final i in items)
        OrderLine(
          serviceItemId: i['service_id'] as String,
          name: i['name'] as String,
          priceRupiah: i['price_rupiah'] as int,
          quantity: i['quantity'] as int,
        ),
    ],
    status: orderStatusFromDb(r['status'] as String),
    createdAt: _time(r['created_at']),
    pointsEarned: r['points_earned'] as int,
    paymentUrl: r['payment_url'] as String?,
    deliveryMode: DeliveryMode.values.byName(
      (r['delivery_mode'] as String?) ?? 'regular',
    ),
    deliverySlot: r['delivery_slot'] == null ? null : _time(r['delivery_slot']),
    deliveryFee: (r['delivery_fee'] as int?) ?? 0,
  );
}

AttendanceRecord attendanceFromRow(Row r) => AttendanceRecord(
  id: '${r['id']}',
  userId: r['user_id'] as String,
  companyId: r['company_id'] as String,
  buildingId: r['building_id'] as String,
  checkInAt: _time(r['check_in_at']),
);

RewardItem rewardFromRow(Row r) => RewardItem(
  id: r['id'] as String,
  buildingId: r['building_id'] as String,
  name: r['name'] as String,
  description: r['description'] as String,
  costPoints: r['cost_points'] as int,
  category: RewardCategory.values.byName(r['category'] as String),
);

RewardRedemption redemptionFromRow(Row r) => RewardRedemption(
  id: '${r['id']}',
  userId: r['user_id'] as String,
  buildingId: r['building_id'] as String,
  rewardId: r['reward_id'] as String,
  rewardName: r['reward_name'] as String,
  costPoints: r['cost_points'] as int,
  voucherCode: r['voucher_code'] as String,
  createdAt: _time(r['created_at']),
);

/// Tells screens that points changed (after buying, redeeming or a streak
/// bonus), like the mock database's change stream.
class PointsChanges {
  final _controller = StreamController<void>.broadcast();
  Stream<void> get stream => _controller.stream;
  void notify() => _controller.add(null);
}
