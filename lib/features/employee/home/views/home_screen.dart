import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/platform/face_service.dart';
import '../../../../core/session/session_controller.dart';
import '../../../../core/widgets/app_tour.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/page_scaffold.dart';
import '../view_models/home_view_model.dart';
import '../widgets/check_in_card.dart';
import '../widgets/greeting_header.dart';
import '../widgets/points_balance_card.dart';
import '../widgets/streak_card.dart';
import '../widgets/transaction_tile.dart';

/// Employee home: greeting, points balance, check-in, recent points.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// Creates the screen together with its view model.
  static Widget create() => ChangeNotifierProvider(
    create: (context) {
      final session = context.read<SessionController>();
      session.refreshCurrentUser();
      return HomeViewModel(
        user: session.currentUser!,
        loyalty: context.read(),
        attendance: context.read(),
        companies: context.read(),
        location: context.read(),
      )..load();
    },
    child: const HomeScreen(),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    return PageScaffold(
      title: AppStrings.navHome,
      child: AsyncBody(
        isLoading: vm.isLoading,
        error: vm.loadError,
        onRetry: vm.load,
        builder: (context) => RefreshIndicator(
          onRefresh: vm.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              const _AutoTour(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: GreetingHeader(
                      name: vm.user.name,
                      company: vm.company,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _startTour(context),
                    icon: const Icon(Icons.tour_outlined),
                    label: const Text(AppStrings.tourStart),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const _TopCards(),
              if (vm.streak case final streak?) ...[
                const SizedBox(height: 16),
                KeyedSubtree(
                  key: _TourTargets.streak,
                  child: StreakCard(streak: streak),
                ),
              ],
              if (vm.checkInError case final error?) ...[
                const SizedBox(height: 12),
                ErrorView(message: error.message),
              ],
              const SizedBox(height: 28),
              Text(
                AppStrings.recentPoints,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Card(
                key: _TourTargets.history,
                child: vm.recentTransactions.isEmpty
                    ? const EmptyState(
                        icon: Icons.receipt_long_outlined,
                        message: AppStrings.noTransactions,
                      )
                    : Column(
                        children: [
                          for (final t in vm.recentTransactions)
                            TransactionTile(transaction: t),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the home tour points at. One home screen exists at a time.
abstract final class _TourTargets {
  static final points = GlobalKey(debugLabel: 'tour-points');
  static final checkIn = GlobalKey(debugLabel: 'tour-check-in');
  static final streak = GlobalKey(debugLabel: 'tour-streak');
  static final history = GlobalKey(debugLabel: 'tour-history');
}

Future<void> _startTour(BuildContext context) {
  context.read<SessionController>().markTourSeen();
  return AppTour.show(context, [
    TourStep(
      target: _TourTargets.points,
      title: AppStrings.tourPointsTitle,
      body: AppStrings.tourPointsBody,
    ),
    TourStep(
      target: _TourTargets.checkIn,
      title: AppStrings.tourCheckInTitle,
      body: AppStrings.tourCheckInBody,
    ),
    TourStep(
      target: _TourTargets.streak,
      title: AppStrings.tourStreakTitle,
      body: AppStrings.tourStreakBody,
    ),
    TourStep(
      target: _TourTargets.history,
      title: AppStrings.tourHistoryTitle,
      body: AppStrings.tourHistoryBody,
    ),
    TourStep(
      target: AppTour.navigationKey,
      title: AppStrings.tourMenuTitle,
      body: AppStrings.tourMenuBody,
    ),
  ]);
}

/// Starts the tour once, the first time this user opens the home page.
class _AutoTour extends StatefulWidget {
  const _AutoTour();

  @override
  State<_AutoTour> createState() => _AutoTourState();
}

class _AutoTourState extends State<_AutoTour> {
  @override
  void initState() {
    super.initState();
    if (context.read<SessionController>().tourSeen) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startTour(context);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Balance and check-in side by side on wide screens, stacked on phones.
class _TopCards extends StatelessWidget {
  const _TopCards();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final balance = KeyedSubtree(
      key: _TourTargets.points,
      child: PointsBalanceCard(points: vm.points),
    );
    final checkIn = KeyedSubtree(
      key: _TourTargets.checkIn,
      child: CheckInCard(
        checkedInAt: vm.todayCheckIn?.checkInAt,
        isBusy: vm.isCheckingIn,
        onCheckIn: () => vm.checkIn(
          verifyFace: () => _verifyFace(context, context.read(), vm.user.id),
        ),
        disabledReason: context.read<FaceService>().supported
            ? null
            : AppStrings.checkInWebOnly,
        onResetDemo: vm.hasCheckedInToday ? vm.resetTodayAttendance : null,
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 640) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [balance, const SizedBox(height: 12), checkIn],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 2, child: balance),
              const SizedBox(width: 16),
              Expanded(flex: 3, child: checkIn),
            ],
          ),
        );
      },
    );
  }
}

/// Registers the face on the first check-in (after consent), then runs the
/// liveness challenge and match.
Future<bool> _verifyFace(
  BuildContext context,
  FaceService face,
  String userId,
) async {
  if (!await face.isEnrolled(userId)) {
    if (!context.mounted) return false;
    final agreed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.faceConsentTitle),
        content: const Text(AppStrings.faceConsentBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.faceConsentDecline),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(AppStrings.faceConsentAgree),
          ),
        ],
      ),
    );
    if (agreed != true || !context.mounted) return false;
    if (!await face.enroll(context, userId) || !context.mounted) return false;
    // Let the phone release the camera before the verification opens it again;
    // right away, its preview came up black.
    await Future<void>.delayed(const Duration(seconds: 1));
    if (!context.mounted) return false;
  }
  if (!context.mounted) return false;
  return face.verify(context, userId);
}
