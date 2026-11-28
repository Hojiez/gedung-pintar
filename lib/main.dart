import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/app_dependencies.dart';
import 'data/mock/mock_database.dart';
import 'data/mock/mock_seed.dart';

void main() {
  // Clean web URLs (/karyawan/beranda instead of /#/karyawan/beranda).
  // Does nothing on Android.
  usePathUrlStrategy();

  // Phase 1: in-memory mock data with a small fake network delay.
  final db = seedDemoData(
    MockDatabase(latency: const Duration(milliseconds: 300)),
  );

  runApp(GedungPintarApp(dependencies: AppDependencies.mock(db)));
}
