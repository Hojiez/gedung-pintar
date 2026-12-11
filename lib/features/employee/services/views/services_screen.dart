import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/delivery/delivery_rules.dart';
import '../../../../core/constants/service_labels.dart';
import '../../../../core/result.dart';
import '../../../../core/session/session_controller.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/page_scaffold.dart';
import '../../../../data/repositories/payment_repository.dart';
import '../../../../models/order.dart';
import '../../../../data/repositories/company_repository.dart';
import '../view_models/services_view_model.dart';
import '../widgets/cart_bar.dart';
import '../widgets/cart_panel.dart';
import '../widgets/order_card.dart';
import '../widgets/order_receipt_dialog.dart';
import '../widgets/service_card.dart';
import 'order_confirm_screen.dart';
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
  final formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController(text: vm.user.name);
  final phoneCtrl = TextEditingController(text: vm.user.phone ?? '');
  final floorCtrl = TextEditingController(text: '1');
  final choice = ValueNotifier<DeliveryChoice?>(null);
  // The delivery floor is one of the floors of the buyer's company.
  final company = switch (await context.read<CompanyRepository>().getMyCompany(
    vm.user,
  )) {
    Ok(:final value) => value,
    Err() => null,
  };
  final floors = (company?.floors.isNotEmpty ?? false) ? company!.floors : [1];
  // Start on the employee's own floor when HR set one.
  floorCtrl.text = '${floors.contains(vm.user.floor) ? vm.user.floor : floors.first}';
  final today = DateTime.now();
  final load = await vm.deliveryLoad(
    today,
    today.add(const Duration(days: 14)),
  );
  if (!context.mounted) return false;

  final confirmed = await Navigator.of(context, rootNavigator: true).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => OrderConfirmScreen(
        vm: vm,
        formKey: formKey,
        nameCtrl: nameCtrl,
        phoneCtrl: phoneCtrl,
        floorCtrl: floorCtrl,
        load: load,
        floors: floors,
        choice: choice,
      ),
    ),
  );
  final delivery = choice.value;
  choice.dispose();
  if (confirmed != true || !context.mounted) return false;
  if (vm.paysOnline) return _payOnline(context, vm, delivery);

  final result = await vm.placeOrder(delivery: delivery);
  if (!context.mounted) return false;
  switch (result) {
    case Ok(:final value):
      await showOrderReceiptDialog(
        context,
        order: value,
        recipientName: nameCtrl.text.trim(),
        recipientPhone: phoneCtrl.text.trim(),
        deliveryFloor: floorCtrl.text.trim(),
      );
      return true;
    case Err(:final failure):
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
      return false;
  }
}

/// Mobile app: pays the cart through the Midtrans payment page.
/// Returns true when the cart was turned into an order (paid or waiting).
Future<bool> _payOnline(
  BuildContext context,
  ServicesViewModel vm,
  DeliveryChoice? delivery,
) async {
  final started = await vm.startPayment(delivery: delivery);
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

/// Mobile app: opens a new payment page so the buyer can pick another
/// payment method, then checks the payment.
Future<void> changePaymentMethod(
  BuildContext context,
  ServicesViewModel vm,
  Order order,
) async {
  switch (await vm.changePaymentMethod(order.id)) {
    case Ok(:final value):
      if (!context.mounted) return;
      await PaymentWebViewScreen.open(
        context,
        paymentUrl: value.paymentUrl,
        finishUrl: vm.paymentFinishUrl,
      );
      if (!context.mounted) return;
      final result = await vm.finishPayment(order.id);
      if (context.mounted) _showPaymentResult(context, result);
    case Err(:final failure):
      if (context.mounted) _snack(context, failure.message);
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
                    mainAxisExtent: 245,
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
          onChangeMethod: canPay
              ? () => changePaymentMethod(context, vm, order)
              : null,
          // Past the deadline: the server cancels it when checked.
          onExpired: order.status == OrderStatus.awaitingPayment
              ? () => vm.finishPayment(order.id)
              : null,
          onViewReceipt: order.isPaid
              ? () => _showReceipt(context, order)
              : null,
        );
      },
    );
  }

  void _showReceipt(BuildContext context, Order order) {
    showOrderReceiptDialog(
      context,
      order: order,
      recipientName: '',
      recipientPhone: '',
      deliveryFloor: '',
      isHistoryView: true,
    );
  }
}
