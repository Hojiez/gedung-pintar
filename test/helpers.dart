import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:gedung_pintar/core/result.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
import 'package:gedung_pintar/data/mock/mock_seed.dart';
import 'package:gedung_pintar/models/app_user.dart';

/// A fresh seeded database for each test, with a fixed clock.
MockDatabase freshDb() =>
    seedDemoData(MockDatabase(clock: () => DateTime(2026, 2, 1, 8)));

AppUser userById(MockDatabase db, String id) =>
    db.users.firstWhere((u) => u.id == id);

/// Returns the value of an Ok result, or fails the test.
T unwrap<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final failure) => fail('Expected Ok, got $failure'),
};

/// Returns the failure of an Err result, or fails the test.
AppFailure failureOf<T>(Result<T> result) => switch (result) {
  Ok(:final value) => fail('Expected Err, got Ok($value)'),
  Err(:final failure) => failure,
};

/// Loads Indonesian date names. Call in `setUpAll` for tests that show dates.
Future<void> initIntl() => initializeDateFormatting('id_ID');
