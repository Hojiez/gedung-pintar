import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/payment/payment_gateway_factory.dart';
import 'core/platform/file_service_factory.dart';
import 'data/app_dependencies.dart';
import 'data/mock/mock_database.dart';
import 'data/mock/mock_seed.dart';

Future<void> main() async {
  // Indonesian month names for dates ("28 Nov 2026").
  await initializeDateFormatting('id_ID');

  // Clean web URLs (/karyawan/beranda instead of /#/karyawan/beranda).
  // Does nothing on Android.
  usePathUrlStrategy();

  // Phase 1: in-memory mock data with a small fake network delay.
  final db = seedDemoData(
    MockDatabase(latency: const Duration(milliseconds: 300)),
    withHistory: true,
  );

  runApp(
    GedungPintarApp(
      dependencies: AppDependencies.mock(db),
      fileService: createFileService(),
      paymentGateway: createPaymentGateway(),
    ),
  );
}
