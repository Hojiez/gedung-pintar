import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/app.dart';
import 'package:gedung_pintar/core/consent/consent_store.dart';
import 'package:gedung_pintar/core/platform/face_service.dart';
import 'package:gedung_pintar/core/platform/file_service.dart';
import 'package:gedung_pintar/core/platform/location_service.dart';
import 'package:gedung_pintar/core/result.dart';
import 'package:gedung_pintar/data/app_dependencies.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
import 'package:gedung_pintar/data/mock/mock_seed.dart';
import 'package:gedung_pintar/models/app_user.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

/// A fresh seeded database for each test, with a fixed clock
/// (Sunday 1 Feb 2026, 08:00). No attendance history.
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

/// Records saved files and returns a prepared file when asked to pick one.
class FakeFileService implements FileService {
  final saved = <String, String>{};
  PickedTextFile? nextPick;

  @override
  Future<Result<void>> saveTextFile(String fileName, String content) async {
    saved[fileName] = content;
    return const Result.ok(null);
  }

  @override
  Future<Result<PickedTextFile?>> pickTextFile({
    required List<String> extensions,
  }) async => Result.ok(nextPick);
}

/// Always reports a position, so check-in works without a GPS.
class FakeLocationService implements LocationService {
  @override
  Future<GeoPosition?> getCurrentPosition() async =>
      const GeoPosition(latitude: -6.2, longitude: 106.8);
}

/// A face check that always passes, so widget tests need no camera.
class FakeFaceService implements FaceService {
  FakeFaceService({this.supported = true, this.verifies = true});

  @override
  final bool supported;
  final bool verifies;
  bool deleted = false;

  @override
  Future<bool> isEnrolled(String userId) async => true;

  @override
  Future<bool> enroll(BuildContext context, String userId) async => true;

  @override
  Future<bool> verify(BuildContext context, String userId) async => verifies;

  @override
  Future<void> delete(String userId) async => deleted = true;
}

const desktopSize = Size(1280, 900);
const phoneSize = Size(390, 844);

/// Starts the whole app with mock data at [size].
Future<void> pumpGedungApp(
  WidgetTester tester, {
  Size size = desktopSize,
  MockDatabase? db,
  FileService? files,
  Set<UserRole>? allowedRoles,
  bool onlinePayment = false,
  ConsentStore? consentStore,
  FaceService? faceService,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    GedungPintarApp(
      dependencies: AppDependencies.mock(
        db ?? freshDb(),
        onlinePayment: onlinePayment,
      ),
      fileService: files ?? FakeFileService(),
      locationService: FakeLocationService(),
      faceService: faceService ?? FakeFaceService(),
      consentStore: consentStore ?? MemoryConsentStore(acceptedByDefault: true),
      allowedRoles: allowedRoles,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> loginAs(WidgetTester tester, String name) async {
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}
