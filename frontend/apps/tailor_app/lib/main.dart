import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  runApp(EasyLocalization(supportedLocales: const [Locale('en'), Locale('ur')], path: 'packages/shared_ui/assets/translations', fallbackLocale: const Locale('en'), child: const ProviderScope(child: TailorApp())));
}

class TailorSessionController extends Notifier<TailorSession?> {
  @override TailorSession? build() => null;
  void set(TailorSession value) => state = value;
  void clear() => state = null;
}

final tailorSessionProvider = NotifierProvider<TailorSessionController, TailorSession?>(TailorSessionController.new);
final apiProvider = Provider<ApiClient>((ref) => ApiClient(tokenProvider: () async => ref.read(tailorSessionProvider)?.token));
final authProvider = Provider<AuthRepository>((ref) => AuthRepository(ref.watch(apiProvider)));
final ordersRepositoryProvider = Provider<OrderRepository>((ref) => OrderRepository(ref.watch(apiProvider)));
final tailorRepositoryProvider = Provider<TailorRepository>((ref) => TailorRepository(ref.watch(apiProvider)));
final tailorOrdersProvider = FutureProvider<List<FittingOrder>>((ref) async { final tailor = ref.watch(tailorSessionProvider)?.tailor; return tailor == null ? const [] : ref.watch(ordersRepositoryProvider).list(tailorId: tailor.id); });

class TailorApp extends ConsumerWidget {
  const TailorApp({super.key});
  @override Widget build(BuildContext context, WidgetRef ref) => MaterialApp(debugShowCheckedModeBanner: false, locale: context.locale, supportedLocales: context.supportedLocales, localizationsDelegates: context.localizationDelegates, theme: fittingTheme(context.locale), home: ref.watch(tailorSessionProvider) == null ? const TailorLogin() : const TailorShell());
}

class TailorLogin extends ConsumerStatefulWidget { const TailorLogin({super.key}); @override ConsumerState<TailorLogin> createState() => _TailorLoginState(); }
class _TailorLoginState extends ConsumerState<TailorLogin> {
  final shop = TextEditingController(text: 'Libas Studio'), phone = TextEditingController(text: '+923003333333'), city = TextEditingController(text: 'Lahore');
  bool loading = false; String? error;
  Future<void> submit() async { setState(() { loading = true; error = null; }); try { final session = await ref.read(authProvider).developmentTailorSession(shopName: shop.text.trim(), phone: phone.text.trim(), city: city.text.trim()); ref.read(tailorSessionProvider.notifier).set(session); } on AppException catch (exception) { if (mounted) setState(() => error = exception.message); } finally { if (mounted) setState(() => loading = false); } }
  @override void dispose() { shop.dispose(); phone.dispose(); city.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.storefront, size: 48, color: FittingColors.jade), const SizedBox(height: 16), Text('Tailor workspace', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)), const SizedBox(height: 24), TextField(controller: shop, decoration: const InputDecoration(labelText: 'Shop name')), const SizedBox(height: 12), TextField(controller: phone, decoration: const InputDecoration(labelText: 'Phone number')), const SizedBox(height: 12), TextField(controller: city, decoration: const InputDecoration(labelText: 'Service city')), if (error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error))), const SizedBox(height: 18), PrimaryButton(label: loading ? 'Connecting…' : 'Open shop', onPressed: loading ? null : submit)]))))));
}

class TailorShell extends StatefulWidget { const TailorShell({super.key}); @override State<TailorShell> createState() => _TailorShellState(); }
class _TailorShellState extends State<TailorShell> {
  int index = 0;
  @override Widget build(BuildContext context) => Scaffold(body: SafeArea(child: IndexedStack(index: index, children: const [IncomingOrders(), ActiveOrders(), EarningsScreen(), TailorSettings()])), bottomNavigationBar: NavigationBar(selectedIndex: index, onDestinationSelected: (value) => setState(() => index = value), destinations: [NavigationDestination(icon: const Icon(Icons.inbox_outlined), label: 'incoming'.tr()), NavigationDestination(icon: const Icon(Icons.content_cut), label: 'orders'.tr()), NavigationDestination(icon: const Icon(Icons.account_balance_wallet_outlined), label: 'earnings'.tr()), NavigationDestination(icon: const Icon(Icons.settings_outlined), label: 'settings'.tr())]));
}

class IncomingOrders extends ConsumerWidget {
  const IncomingOrders({super.key});
  @override Widget build(BuildContext context, WidgetRef ref) { final orders = ref.watch(tailorOrdersProvider); return RefreshIndicator(onRefresh: () => ref.refresh(tailorOrdersProvider.future), child: ListView(padding: const EdgeInsets.all(20), children: [Text('incoming'.tr(), style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)), const SizedBox(height: 20), ...orders.when(data: (items) { final incoming = items.where((item) => item.status == OrderStatus.placed).toList(); return incoming.isEmpty ? [const FittingCard(child: Text('No incoming requests.'))] : incoming.map((order) => Padding(padding: const EdgeInsets.only(bottom: 12), child: FittingCard(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TailorOrderReview(order: order))), child: Row(children: [const CircleAvatar(child: Icon(Icons.checkroom)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(order.garmentType.replaceAll('_', ' '), style: const TextStyle(fontWeight: FontWeight.bold)), Text('PKR ${order.price.toStringAsFixed(0)} • ${order.photos.length} photos')])), const Icon(Icons.chevron_right)])))).toList(); }, loading: () => [const Center(child: CircularProgressIndicator())], error: (error, _) => [Text(error.toString())]) ])); }
}

class TailorOrderReview extends ConsumerStatefulWidget { const TailorOrderReview({super.key, required this.order}); final FittingOrder order; @override ConsumerState<TailorOrderReview> createState() => _TailorOrderReviewState(); }
class _TailorOrderReviewState extends ConsumerState<TailorOrderReview> {
  late final Map<String, TextEditingController> fields; bool saving = false; String? error;
  @override void initState() { super.initState(); final m=widget.order.measurement; fields={'Chest':TextEditingController(text:m.chest.toStringAsFixed(1)),'Waist':TextEditingController(text:m.waist.toStringAsFixed(1)),'Shoulder':TextEditingController(text:m.shoulder.toStringAsFixed(1)),'Sleeve':TextEditingController(text:m.sleeveLength.toStringAsFixed(1))}; }
  Future<void> accept() async { final values=fields.map((key,value)=>MapEntry(key,double.tryParse(value.text))); if(values.values.any((value)=>value==null||value<=0)){setState(()=>error='Enter valid measurements.');return;} setState(() { saving=true; error=null; }); try { final repo=ref.read(ordersRepositoryProvider); await repo.overrideMeasurements(widget.order.id,chest:values['Chest']!,waist:values['Waist']!,shoulder:values['Shoulder']!,sleeveLength:values['Sleeve']!); await repo.changeStatus(widget.order.id,OrderStatus.accepted); ref.invalidate(tailorOrdersProvider); if(mounted) Navigator.pop(context); } on AppException catch(exception){if(mounted)setState(()=>error=exception.message);} finally {if(mounted)setState(()=>saving=false);} }
  @override void dispose(){for(final value in fields.values){value.dispose();}super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.order.garmentType.replaceAll('_',' '))),body:ListView(padding:const EdgeInsets.all(20),children:[Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:FittingColors.mint,borderRadius:BorderRadius.circular(14)),child:Text('AI draft • ${widget.order.photos.length} source photos\nAdjust every field before accepting.')),const SizedBox(height:16),...fields.entries.map((entry)=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextField(controller:entry.value,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:'${entry.key} (cm)')))),if(error!=null)Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),PrimaryButton(label:saving?'Saving…':'Confirm measurements and accept',icon:Icons.check,onPressed:saving?null:accept)]));
}

class ActiveOrders extends ConsumerWidget {
  const ActiveOrders({super.key});
  static const next = {OrderStatus.accepted: OrderStatus.cutting, OrderStatus.cutting: OrderStatus.stitching, OrderStatus.stitching: OrderStatus.ready, OrderStatus.ready: OrderStatus.delivered};
  @override Widget build(BuildContext context, WidgetRef ref) { final orders=ref.watch(tailorOrdersProvider); return ListView(padding:const EdgeInsets.all(20),children:[Text('orders'.tr(),style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),const SizedBox(height:20),...orders.when(data:(items){final active=items.where((item)=>next.containsKey(item.status)).toList();return active.isEmpty?[const FittingCard(child:Text('No active orders.'))]:active.map((order)=>Padding(padding:const EdgeInsets.only(bottom:12),child:FittingCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(order.garmentType.replaceAll('_',' '),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:17)),const SizedBox(height:8),StatusBadge(label:order.status.name.tr(),active:true),const SizedBox(height:14),PrimaryButton(label:'Move to ${next[order.status]!.name.tr()}',onPressed:()async{await ref.read(ordersRepositoryProvider).changeStatus(order.id,next[order.status]!);ref.invalidate(tailorOrdersProvider);})])))).toList();},loading:()=>[const Center(child:CircularProgressIndicator())],error:(error,_)=>[Text(error.toString())])]); }
}

class EarningsScreen extends ConsumerWidget { const EarningsScreen({super.key}); @override Widget build(BuildContext context,WidgetRef ref){final orders=ref.watch(tailorOrdersProvider);return ListView(padding:const EdgeInsets.all(20),children:[Text('earnings'.tr(),style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),const SizedBox(height:20),orders.when(data:(items){final delivered=items.where((item)=>item.status==OrderStatus.delivered).toList();final total=delivered.fold<double>(0,(sum,item)=>sum+item.price);return Container(padding:const EdgeInsets.all(24),decoration:BoxDecoration(color:FittingColors.ink,borderRadius:BorderRadius.circular(24)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('COMPLETED',style:TextStyle(color:Colors.white70)),Text('PKR ${total.toStringAsFixed(0)}',style:const TextStyle(color:Colors.white,fontSize:30,fontWeight:FontWeight.bold)),Text('${delivered.length} delivered orders',style:const TextStyle(color:Colors.white70))]));},loading:()=>const Center(child:CircularProgressIndicator()),error:(error,_)=>Text(error.toString()))]);} }

class TailorSettings extends ConsumerWidget { const TailorSettings({super.key}); @override Widget build(BuildContext context,WidgetRef ref){final session=ref.watch(tailorSessionProvider)!;return ListView(padding:const EdgeInsets.all(20),children:[Text('settings'.tr(),style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),const SizedBox(height:20),FittingCard(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.store)),title:Text(session.tailor.shopName),subtitle:Text('${session.tailor.city} • ${session.tailor.services.length} services'),trailing:session.tailor.verified?const Icon(Icons.verified,color:FittingColors.jade):null)),const SizedBox(height:12),FittingCard(child:RadioGroup<String>(groupValue:context.locale.languageCode,onChanged:(value){if(value!=null)context.setLocale(Locale(value));},child:Column(children:[ListTile(title:Text('english'.tr()),trailing:const Radio<String>(value:'en')),ListTile(title:Text('urdu'.tr()),trailing:const Radio<String>(value:'ur'))]))),const SizedBox(height:12),OutlinedButton.icon(onPressed:()=>ref.read(tailorSessionProvider.notifier).clear(),icon:const Icon(Icons.logout),label:const Text('Sign out'))]);} }
