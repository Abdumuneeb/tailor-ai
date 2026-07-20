import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_ui/shared_ui.dart';
import '../app_state.dart';
import 'new_order_flow.dart';

class UserShell extends StatefulWidget {
  const UserShell({super.key});
  @override State<UserShell> createState() => _UserShellState();
}

class _UserShellState extends State<UserShell> {
  int index = 0;
  @override Widget build(BuildContext context) => Scaffold(body: SafeArea(child: IndexedStack(index: index, children: const [UserHome(), OrderHistory(), SettingsScreen()])), bottomNavigationBar: NavigationBar(selectedIndex: index, onDestinationSelected: (value) => setState(() => index = value), destinations: [NavigationDestination(icon: const Icon(Icons.home_outlined), label: 'home'.tr()), NavigationDestination(icon: const Icon(Icons.receipt_long_outlined), label: 'orders'.tr()), NavigationDestination(icon: const Icon(Icons.settings_outlined), label: 'settings'.tr())]));
}

class UserHome extends ConsumerWidget {
  const UserHome({super.key});
  @override Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider)!.user;
    final orders = ref.watch(ordersProvider);
    return RefreshIndicator(onRefresh: () => ref.refresh(ordersProvider.future), child: ListView(padding: const EdgeInsets.all(20), children: [Text('app_name'.tr(), style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)), Text('${'welcome'.tr()}, ${user.name}', style: Theme.of(context).textTheme.titleMedium), const SizedBox(height: 28), Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(color: FittingColors.ink, borderRadius: BorderRadius.circular(28)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.straighten, color: FittingColors.saffron, size: 34), const SizedBox(height: 24), Text('new_order'.tr(), style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)), const SizedBox(height: 14), PrimaryButton(label: 'continue'.tr(), onPressed: () { ref.read(orderDraftProvider.notifier).reset(); Navigator.push(context, MaterialPageRoute(builder: (_) => const GarmentScreen())); })])), const SizedBox(height: 24), Text('orders'.tr(), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)), const SizedBox(height: 12), orders.when(data: (items) => items.isEmpty ? const FittingCard(child: Text('No orders yet. Create your first fitting.')) : OrderCard(order: items.first), loading: () => const Center(child: CircularProgressIndicator()), error: (error, _) => ErrorCard(message: error.toString(), retry: () => ref.invalidate(ordersProvider)))]));
  }
}

class OrderHistory extends ConsumerWidget {
  const OrderHistory({super.key});
  @override Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider);
    return RefreshIndicator(onRefresh: () => ref.refresh(ordersProvider.future), child: ListView(padding: const EdgeInsets.all(20), children: [Text('orders'.tr(), style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)), const SizedBox(height: 20), ...orders.when(data: (items) => items.isEmpty ? [const FittingCard(child: Text('No saved orders.'))] : items.map((order) => Padding(padding: const EdgeInsets.only(bottom: 12), child: OrderCard(order: order))).toList(), loading: () => [const Center(child: CircularProgressIndicator())], error: (error, _) => [ErrorCard(message: error.toString(), retry: () => ref.invalidate(ordersProvider))]) ]));
  }
}

class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order});
  final FittingOrder order;
  static const progress = [OrderStatus.placed, OrderStatus.accepted, OrderStatus.cutting, OrderStatus.stitching, OrderStatus.ready, OrderStatus.delivered];
  @override Widget build(BuildContext context) {
    final active = progress.indexOf(order.status);
    return FittingCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text(order.garmentType.replaceAll('_', ' '), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))), StatusBadge(label: order.status.name.tr(), active: true)]), const SizedBox(height: 6), Text('PKR ${order.price.toStringAsFixed(0)} • ${order.photos.length} photos saved'), const SizedBox(height: 18), if (order.status == OrderStatus.cancelled) const StatusBadge(label: 'Cancelled') else OrderTimeline(labels: progress.map((status) => status.name.tr()).toList(), activeIndex: active)]));
  }
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override Widget build(BuildContext context, WidgetRef ref) => ListView(padding: const EdgeInsets.all(20), children: [Text('settings'.tr(), style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)), const SizedBox(height: 20), FittingCard(child: RadioGroup<String>(groupValue: context.locale.languageCode, onChanged: (value) { if (value != null) context.setLocale(Locale(value)); }, child: Column(children: [ListTile(title: Text('english'.tr()), trailing: const Radio<String>(value: 'en')), ListTile(title: Text('urdu'.tr()), trailing: const Radio<String>(value: 'ur'))]))), const SizedBox(height: 12), OutlinedButton.icon(onPressed: () => ref.read(sessionProvider.notifier).signOut(), icon: const Icon(Icons.logout), label: const Text('Sign out'))]);
}

class ErrorCard extends StatelessWidget {
  const ErrorCard({super.key, required this.message, required this.retry});
  final String message;
  final VoidCallback retry;
  @override Widget build(BuildContext context) => FittingCard(child: Column(children: [Icon(Icons.cloud_off, color: Theme.of(context).colorScheme.error), const SizedBox(height: 8), Text(message, textAlign: TextAlign.center), TextButton(onPressed: retry, child: const Text('Try again'))]));
}
