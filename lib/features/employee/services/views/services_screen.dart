import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/service_labels.dart';
import '../../../../core/format/formatters.dart';
import '../../../../core/result.dart';
import '../../../../core/session/session_controller.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/page_scaffold.dart';
import '../../../../core/widgets/points_label.dart';
import '../../../../data/repositories/payment_repository.dart';
import '../../../../models/order.dart';
import '../view_models/services_view_model.dart';
import '../widgets/cart_bar.dart';
import '../widgets/cart_panel.dart';
import '../widgets/order_card.dart';
import '../widgets/service_card.dart';
import 'payment_web_view_screen.dart';

/// Layanan: order services with points ("Pesan" tab) and see past orders
/// ("Riwayat" tab).
class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});

  static Widget create() => ChangeNotifierProvider(
    create: (context) => ServicesViewModel(
      user: context.read<SessionController>().currentUser!,
      services: context.read(),
      orders: context.read(),
      payments: context.read<PaymentRepository?>(),
    )..load(),
    child: const ServicesScreen(),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ServicesViewModel>();
    return PageScaffold(
      title: AppStrings.navServices,
      maxWidth: 1200,
      child: DefaultTabController(
        length: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: AppStrings.tabOrder),
                Tab(text: AppStrings.tabHistory),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: AsyncBody(
                isLoading: vm.isLoading,
                error: vm.loadError,
                onRetry: vm.load,
                builder: (context) =>
                    const TabBarView(children: [_OrderTab(), _HistoryTab()]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for confirmation, places the order, and shows the result.
/// Returns true when the order was created.
Future<bool> submitOrder(BuildContext context, ServicesViewModel vm) async {
  final confirmed = await showConfirmDialog(
    context,
    title: AppStrings.confirmOrderTitle,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          vm.paysOnline
              ? AppStrings.confirmOrderBodyOnline
              : AppStrings.confirmOrderBody,
        ),
        const SizedBox(height: 12),
        Text(
          Formatters.rupiah(vm.cartTotal),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        const SizedBox(height: 4),
        PointsLabel(points: vm.pointsToEarn, prefix: '+'),
      ],
    ),
  );
  if (!confirmed || !context.mounted) return false;
  if (vm.paysOnline) return _payOnline(context, vm);

  final result = await vm.placeOrder();
  if (!context.mounted) return false;
  final message = switch (result) {
    Ok() => AppStrings.orderSuccess,
    Err(:final failure) => failure.message,
  };
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  return result is Ok;
}

/// Mobile app: pays the cart through the Midtrans payment page.
/// Returns true when the cart was turned into an order (paid or waiting).
Future<bool> _payOnline(BuildContext context, ServicesViewModel vm) async {
  final started = await vm.startPayment();
  if (!context.mounted) return false;
  switch (started) {
    case Err(:final failure):
      _snack(context, failure.message);
      return false;
    case Ok(value: final checkout):
      await PaymentWebViewScreen.open(
        context,
        paymentUrl: checkout.paymentUrl,
        finishUrl: vm.paymentFinishUrl,
      );
      if (!context.mounted) return false;
      final result = await vm.finishPayment(checkout.orderId, fromCart: true);
      if (!context.mounted) return false;
      _showPaymentResult(context, result);
      return ServicesViewModel.keepsOrder(result);
  }
}

/// Mobile app: reopens the payment page of an order still waiting for
/// payment, then checks it again.
Future<void> continuePayment(
  BuildContext context,
  ServicesViewModel vm,
  Order order, {
  bool openPage = true,
}) async {
  final url = order.paymentUrl;
  if (openPage && url != null) {
    await PaymentWebViewScreen.open(
      context,
      paymentUrl: url,
      finishUrl: vm.paymentFinishUrl,
    );
    if (!context.mounted) return;
  }
  final result = await vm.finishPayment(order.id);
  if (context.mounted) _showPaymentResult(context, result);
}

void _showPaymentResult(BuildContext context, Result<OrderStatus> result) {
  _snack(context, switch (result) {
    Ok(value: OrderStatus.pending || OrderStatus.done) =>
      AppStrings.paymentPaid,
    Ok(value: OrderStatus.awaitingPayment) => AppStrings.paymentWaiting,
    Ok(value: OrderStatus.cancelled) => AppStrings.paymentCancelled,
    Err(:final failure) => failure.message,
  });
}

void _snack(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));

class _OrderTab extends StatelessWidget {
  const _OrderTab();

  static const _sidePanelBreakpoint = 820.0;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ServicesViewModel>();
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _sidePanelBreakpoint) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(child: _Catalog()),
              const SizedBox(width: 24),
              SizedBox(
                width: 320,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: CartPanel(onSubmit: () => submitOrder(context, vm)),
                  ),
                ),
              ),
            ],
          );
        }
        return Column(
          children: [
            const Expanded(child: _Catalog()),
            if (!vm.isCartEmpty) ...[
              const SizedBox(height: 12),
              CartBar(
                count: vm.cartCount,
                total: vm.cartTotal,
                onOpen: () => _openCartSheet(context, vm),
              ),
            ],
          ],
        );
      },
    );
  }

  void _openCartSheet(BuildContext context, ServicesViewModel vm) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => ChangeNotifierProvider.value(
        value: vm,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: CartPanel(
            onSubmit: () async {
              final ok = await submitOrder(sheetContext, vm);
              if (ok && sheetContext.mounted) Navigator.of(sheetContext).pop();
            },
          ),
        ),
      ),
    );
  }
}

/// Category filter and the grid of services.
class _Catalog extends StatelessWidget {
  const _Catalog();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ServicesViewModel>();
    final services = vm.visibleServices;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text(AppStrings.allCategories),
              selected: vm.selectedCategory == null,
              onSelected: (_) => vm.selectCategory(null),
            ),
            for (final category in vm.categories)
              ChoiceChip(
                label: Text(category.label),
                avatar: Icon(category.icon, size: 18),
                selected: vm.selectedCategory == category,
                onSelected: (_) => vm.selectCategory(category),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: services.isEmpty
              ? const EmptyState(
                  icon: Icons.storefront_outlined,
                  message: AppStrings.noServices,
                )
              : GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 260,
                    mainAxisExtent: 210,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: services.length,
                  itemBuilder: (context, i) {
                    final item = services[i];
                    return ServiceCard(
                      item: item,
                      quantity: vm.quantityOf(item),
                      onIncrement: () => vm.increment(item),
                      onDecrement: () => vm.decrement(item),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ServicesViewModel>();
    final orders = vm.orders;
    if (orders.isEmpty) {
      return const Align(
        alignment: Alignment.topCenter,
        child: EmptyState(
          icon: Icons.receipt_long_outlined,
          message: AppStrings.noOrders,
        ),
      );
    }
    return ListView.separated(
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final order = orders[i];
        final canPay =
            vm.paysOnline &&
            !vm.isPlacingOrder &&
            order.status == OrderStatus.awaitingPayment;
        return OrderCard(
          order: order,
          onContinuePayment: canPay
              ? () => continuePayment(context, vm, order)
              : null,
          onCheckPayment: canPay
              ? () => continuePayment(context, vm, order, openPage: false)
              : null,
        );
      },
    );
  }
}
