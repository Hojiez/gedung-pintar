import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/session_controller.dart';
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
        builder: (context) => ListView(
          children: [
            GreetingHeader(name: vm.user.name, company: vm.company),
            const SizedBox(height: 20),
            const _TopCards(),
            if (vm.streak case final streak?) ...[
              const SizedBox(height: 16),
              StreakCard(streak: streak),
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
    );
  }
}

/// Balance and check-in side by side on wide screens, stacked on phones.
class _TopCards extends StatelessWidget {
  const _TopCards();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final balance = PointsBalanceCard(points: vm.points);
    final checkIn = CheckInCard(
      checkedInAt: vm.todayCheckIn?.checkInAt,
      isBusy: vm.isCheckingIn,
      onCheckIn: vm.checkIn,
      onResetDemo: vm.hasCheckedInToday ? vm.resetTodayAttendance : null,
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
