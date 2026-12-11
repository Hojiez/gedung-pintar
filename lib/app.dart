import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_strings.dart';
import 'core/consent/consent_store.dart';
import 'core/platform/face_service.dart';
import 'core/platform/file_service.dart';
import 'core/platform/location_service.dart';
import 'core/router/app_router.dart';
import 'core/session/session_controller.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'data/app_dependencies.dart';
import 'data/repositories/attendance_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/building_repository.dart';
import 'data/repositories/company_repository.dart';
import 'data/repositories/employee_repository.dart';
import 'data/repositories/loyalty_repository.dart';
import 'data/repositories/order_repository.dart';
import 'data/repositories/payment_repository.dart';
import 'data/repositories/reward_repository.dart';
import 'data/repositories/service_repository.dart';
import 'models/app_user.dart';

/// The root widget.
///
/// Makes every repository and the session available to the whole widget tree
/// through `provider`, then starts the router.
class GedungPintarApp extends StatefulWidget {
  const GedungPintarApp({
    super.key,
    required this.dependencies,
    required this.fileService,
    required this.locationService,
    required this.faceService,
    required this.consentStore,
    this.allowedRoles,
  });

  final AppDependencies dependencies;

  /// Platform file access (web download/upload). Tests pass a fake.
  final FileService fileService;

  /// GPS lookup for check-in. Tests pass a fake.
  final LocationService locationService;

  /// Camera face check for attendance (mobile only). Tests pass a fake.
  final FaceService faceService;

  /// Remembers accepted terms. Tests pass an in-memory one.
  final ConsentStore consentStore;

  /// Roles that may log in. Null means everyone (the web app).
  final Set<UserRole>? allowedRoles;

  @override
  State<GedungPintarApp> createState() => _GedungPintarAppState();
}

class _GedungPintarAppState extends State<GedungPintarApp> {
  late final SessionController _session = SessionController(
    widget.dependencies.auth,
    widget.dependencies.buildings,
    consent: widget.consentStore,
    allowedRoles: widget.allowedRoles,
  );
  late final GoRouter _router = createRouter(_session);
  final _theme = ThemeController();
  // Built once, not on every rebuild.
  final _light = buildAppTheme();
  final _dark = buildAppTheme(brightness: Brightness.dark);

  @override
  void initState() {
    super.initState();
    _session.restore();
    _theme.load();
  }

  @override
  void dispose() {
    _theme.dispose();
    _router.dispose();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deps = widget.dependencies;
    return MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: deps.auth),
        Provider<BuildingRepository>.value(value: deps.buildings),
        Provider<CompanyRepository>.value(value: deps.companies),
        Provider<EmployeeRepository>.value(value: deps.employees),
        Provider<LoyaltyRepository>.value(value: deps.loyalty),
        Provider<ServiceRepository>.value(value: deps.services),
        Provider<OrderRepository>.value(value: deps.orders),
        Provider<AttendanceRepository>.value(value: deps.attendance),
        Provider<RewardRepository>.value(value: deps.rewards),
        Provider<PaymentRepository?>.value(value: deps.payments),
        Provider<FileService>.value(value: widget.fileService),
        Provider<LocationService>.value(value: widget.locationService),
        Provider<FaceService>.value(value: widget.faceService),
        ChangeNotifierProvider.value(value: _session),
        ChangeNotifierProvider.value(value: _theme),
      ],
      child: Consumer<ThemeController>(
        builder: (context, theme, _) => MaterialApp.router(
          title: AppStrings.appName,
          debugShowCheckedModeBanner: false,
          theme: _light,
          darkTheme: _dark,
          themeMode: theme.mode,
          // Default 200ms fade re-lerps the whole theme and rebuilds every
          // themed widget each frame; an instant switch is one rebuild.
          themeAnimationStyle: AnimationStyle.noAnimation,
          routerConfig: _router,
        ),
      ),
    );
  }
}
