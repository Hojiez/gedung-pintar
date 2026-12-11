import 'package:flutter/foundation.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/consent/consent_store.dart';
import 'core/platform/face_service_factory.dart';
import 'core/platform/file_service_factory.dart';
import 'core/platform/location_service_factory.dart';
import 'data/app_dependencies.dart';
import 'data/mock/mock_database.dart';
import 'data/mock/mock_seed.dart';
import 'data/supabase/supabase_config.dart';
import 'models/app_user.dart';

/// `flutter run --dart-define=USE_MOCK=true` runs on in-memory demo data
/// instead of Supabase (no internet needed).
const _useMock = bool.fromEnvironment('USE_MOCK');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Indonesian month names for dates ("28 Nov 2026").
  await initializeDateFormatting('id_ID');

  // Clean web URLs (/karyawan/beranda instead of /#/karyawan/beranda).
  // Does nothing on Android.
  usePathUrlStrategy();

  final AppDependencies dependencies;
  if (_useMock) {
    dependencies = AppDependencies.mock(
      seedDemoData(
        MockDatabase(latency: const Duration(milliseconds: 300)),
        withHistory: true,
      ),
    );
  } else {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    );
    dependencies = AppDependencies.supabase(Supabase.instance.client);
  }

  runApp(
    GedungPintarApp(
      dependencies: dependencies,
      fileService: createFileService(),
      locationService: createLocationService(),
      faceService: createFaceService(),
      consentStore: PrefsConsentStore(),
      // The mobile app is for employees; HR and admins use the web app.
      allowedRoles: kIsWeb ? null : const {UserRole.employee},
    ),
  );
}
