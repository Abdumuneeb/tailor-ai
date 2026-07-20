import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';
import '../app_state.dart';

class GarmentScreen extends ConsumerWidget {
  const GarmentScreen({super.key});
  @override Widget build(BuildContext context, WidgetRef ref) => Scaffold(appBar: AppBar(title: const Text('Choose a garment')), body: ListView(padding: const EdgeInsets.all(20), children: ['shalwar_kameez', 'kurta', 'shirt', 'trouser'].map((item) => Padding(padding: const EdgeInsets.only(bottom: 12), child: FittingCard(onTap: () { ref.read(orderDraftProvider.notifier).setGarment(item); Navigator.push(context, MaterialPageRoute(builder: (_) => const MeasurementSourceScreen())); }, child: Row(children: [const CircleAvatar(child: Icon(Icons.checkroom)), const SizedBox(width: 16), Text(item.replaceAll('_', ' '), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)), const Spacer(), const Icon(Icons.chevron_right)])))).toList()));
}

class MeasurementSourceScreen extends ConsumerWidget {
  const MeasurementSourceScreen({super.key});
  @override Widget build(BuildContext context, WidgetRef ref) {
    final profiles = ref.watch(profilesProvider);
    return Scaffold(appBar: AppBar(title: const Text('Measurements')), body: ListView(padding: const EdgeInsets.all(20), children: [PrimaryButton(label: 'Take new photos', icon: Icons.camera_alt, onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CaptureScreen()))), const SizedBox(height: 24), Text('Saved profiles', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)), const SizedBox(height: 12), ...profiles.when(data: (items) => items.isEmpty ? [const FittingCard(child: Text('No saved profile yet. Your first AI estimate will appear here.'))] : items.map((profile) => Padding(padding: const EdgeInsets.only(bottom: 10), child: FittingCard(onTap: () { ref.read(orderDraftProvider.notifier).useMeasurement(profile); Navigator.push(context, MaterialPageRoute(builder: (_) => const TailorDiscoveryScreen())); }, child: Row(children: [const Icon(Icons.person_pin_circle, color: FittingColors.jade), const SizedBox(width: 12), Expanded(child: Text('${profile.height.toStringAsFixed(0)} cm • Chest ${profile.chest.toStringAsFixed(1)} cm')), const Icon(Icons.chevron_right)])))).toList(), loading: () => [const Center(child: CircularProgressIndicator())], error: (error, _) => [Text(error.toString())]) ]));
  }
}

class CaptureScreen extends ConsumerStatefulWidget {
  const CaptureScreen({super.key});
  @override ConsumerState<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends ConsumerState<CaptureScreen> with WidgetsBindingObserver {
  CameraController? controller;
  bool front = true, busy = false;
  String? error;
  @override void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); initialize(); }
  Future<void> initialize() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw const AppException('No camera was found on this device.');
      final camera = cameras.where((item) => item.lensDirection == CameraLensDirection.back).firstOrNull ?? cameras.first;
      final next = CameraController(camera, ResolutionPreset.high, enableAudio: false, imageFormatGroup: ImageFormatGroup.jpeg);
      await next.initialize();
      if (!mounted) { await next.dispose(); return; }
      setState(() => controller = next);
    } catch (exception) { if (mounted) setState(() => error = 'Camera could not start: $exception'); }
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) { controller?.dispose(); controller = null; }
    if (state == AppLifecycleState.resumed && controller == null) initialize();
  }
  Future<void> capture() async {
    final camera = controller;
    if (camera == null || !camera.value.isInitialized || busy) return;
    setState(() { busy = true; error = null; });
    try {
      final image = await camera.takePicture();
      final compressed = await PhotoCompressor().compress(await image.readAsBytes());
      ref.read(orderDraftProvider.notifier).setPhoto(front: front, bytes: compressed);
      if (front) { setState(() => front = false); }
      else if (mounted) { await Navigator.push(context, MaterialPageRoute(builder: (_) => const HeightProcessingScreen())); }
    } catch (exception) { if (mounted) setState(() => error = exception is AppException ? exception.message : 'Photo capture failed. Please try again.'); }
    finally { if (mounted) setState(() => busy = false); }
  }
  @override void dispose() { WidgetsBinding.instance.removeObserver(this); controller?.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    final camera = controller;
    return Scaffold(backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: Text(front ? 'Take front photo' : 'Take side photo')), body: error != null && camera == null ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(error!, style: const TextStyle(color: Colors.white), textAlign: TextAlign.center), const SizedBox(height: 16), PrimaryButton(label: 'Try camera again', onPressed: initialize)]))) : Stack(children: [Positioned.fill(child: camera == null || !camera.value.isInitialized ? const Center(child: CircularProgressIndicator()) : Center(child: AspectRatio(aspectRatio: camera.value.aspectRatio, child: CameraPreview(camera)))), const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: PoseGuidePainter(aligned: false)))), Positioned(top: 18, left: 18, right: 18, child: StatusBadge(label: front ? 'Stand straight with arms slightly out' : 'Turn sideways and keep your full body visible')), Positioned(bottom: 22, left: 20, right: 20, child: Column(children: [if (error != null) Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(10), color: Colors.red.shade700, child: Text(error!, style: const TextStyle(color: Colors.white))), PrimaryButton(label: busy ? 'Preparing photo…' : front ? 'Capture front' : 'Capture side', icon: Icons.camera_alt, onPressed: camera?.value.isInitialized == true && !busy ? capture : null)]))]));
  }
}

class HeightProcessingScreen extends ConsumerStatefulWidget {
  const HeightProcessingScreen({super.key});
  @override ConsumerState<HeightProcessingScreen> createState() => _HeightProcessingScreenState();
}

class _HeightProcessingScreenState extends ConsumerState<HeightProcessingScreen> {
  final height = TextEditingController(text: '170');
  bool processing = false;
  String? error;
  @override void dispose() { height.dispose(); super.dispose(); }
  Future<void> process() async {
    final value = double.tryParse(height.text);
    final draft = ref.read(orderDraftProvider);
    if (value == null || value < 80 || value > 250) { setState(() => error = 'Enter a height between 80 and 250 cm.'); return; }
    if (draft.frontPhoto == null || draft.sidePhoto == null) { setState(() => error = 'Both photos are required.'); return; }
    setState(() { processing = true; error = null; });
    try {
      final estimate = await ref.read(measurementRepositoryProvider).estimate(front: draft.frontPhoto!, side: draft.sidePhoto!, height: value);
      if (estimate.retakeRequired) { setState(() => error = estimate.message ?? 'The pose was not clear. Retake both photos.'); return; }
      ref.read(orderDraftProvider.notifier).setEstimate(value, estimate);
      if (mounted) await Navigator.push(context, MaterialPageRoute(builder: (_) => const MeasurementReviewScreen()));
    } on AppException catch (exception) { if (mounted) setState(() => error = exception.message); }
    finally { if (mounted) setState(() => processing = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Your height')),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(children: [
            const Icon(Icons.auto_awesome, size: 54, color: FittingColors.jade),
            const SizedBox(height: 16),
            Text('Scale the AI estimate', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Your height provides the real-world scale for the pose landmarks.', textAlign: TextAlign.center),
            const SizedBox(height: 24),
            TextField(controller: height, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Height (cm)')),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error))),
            const SizedBox(height: 18),
            PrimaryButton(label: processing ? 'AI is analyzing both photos…' : 'Estimate measurements', icon: Icons.auto_awesome, onPressed: processing ? null : process),
            if (error != null) TextButton(onPressed: () => Navigator.pop(context), child: const Text('Retake photos')),
          ]),
        ),
      ),
    ),
  );
}

class MeasurementReviewScreen extends ConsumerStatefulWidget {
  const MeasurementReviewScreen({super.key});
  @override ConsumerState<MeasurementReviewScreen> createState() => _MeasurementReviewScreenState();
}

class _MeasurementReviewScreenState extends ConsumerState<MeasurementReviewScreen> {
  late final Map<String, TextEditingController> fields;
  bool saving = false;
  String? error;
  @override void initState() {
    super.initState();
    final estimate = ref.read(orderDraftProvider).estimate!;
    fields = {'Chest': TextEditingController(text: estimate.chest!.toStringAsFixed(1)), 'Waist': TextEditingController(text: estimate.waist!.toStringAsFixed(1)), 'Shoulder': TextEditingController(text: estimate.shoulder!.toStringAsFixed(1)), 'Sleeve': TextEditingController(text: estimate.sleeveLength!.toStringAsFixed(1))};
  }
  @override void dispose() { for (final field in fields.values) { field.dispose(); } super.dispose(); }
  Future<void> save() async {
    final values = fields.map((key, value) => MapEntry(key, double.tryParse(value.text)));
    if (values.values.any((value) => value == null || value <= 0)) { setState(() => error = 'Enter a valid number for every measurement.'); return; }
    setState(() { saving = true; error = null; });
    try {
      final draft = ref.read(orderDraftProvider); final user = ref.read(sessionProvider)!.user;
      final profile = await ref.read(measurementRepositoryProvider).create(userId: user.id, chest: values['Chest']!, waist: values['Waist']!, shoulder: values['Shoulder']!, sleeveLength: values['Sleeve']!, height: draft.height);
      ref.read(orderDraftProvider.notifier).setMeasurement(profile); ref.invalidate(profilesProvider);
      if (mounted) await Navigator.push(context, MaterialPageRoute(builder: (_) => const TailorDiscoveryScreen()));
    } on AppException catch (exception) { if (mounted) setState(() => error = exception.message); }
    finally { if (mounted) setState(() => saving = false); }
  }
  @override Widget build(BuildContext context) { final confidence = ref.watch(orderDraftProvider).estimate!.confidence; return Scaffold(appBar: AppBar(title: const Text('Review measurements')), body: ListView(padding: const EdgeInsets.all(20), children: [Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: FittingColors.mint, borderRadius: BorderRadius.circular(14)), child: Row(children: [const Icon(Icons.auto_awesome, color: FittingColors.jade), const SizedBox(width: 10), Expanded(child: Text('AI estimate • ${(confidence * 100).toStringAsFixed(0)}% landmark confidence\nYour tailor will confirm before cutting.'))])), const SizedBox(height: 18), ...fields.entries.map((entry) => Padding(padding: const EdgeInsets.only(bottom: 12), child: TextField(controller: entry.value, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: '${entry.key} (cm)')))), if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)), const SizedBox(height: 8), PrimaryButton(label: saving ? 'Saving profile…' : 'Save and find a tailor', onPressed: saving ? null : save)])); }
}

class TailorDiscoveryScreen extends ConsumerStatefulWidget {
  const TailorDiscoveryScreen({super.key});
  @override ConsumerState<TailorDiscoveryScreen> createState() => _TailorDiscoveryScreenState();
}

class _TailorDiscoveryScreenState extends ConsumerState<TailorDiscoveryScreen> {
  final search = TextEditingController();
  final debouncer = Debouncer();
  late Future<List<Tailor>> results;
  String? placingId, error;
  @override void initState() { super.initState(); results = load(); }
  Future<List<Tailor>> load([bool refresh = false]) { final user = ref.read(sessionProvider)!.user; final garment = ref.read(orderDraftProvider).garmentType; return ref.read(tailorRepositoryProvider).search(city: user.city, query: search.text.trim(), garmentType: garment, refresh: refresh); }
  void reload() => setState(() => results = load());
  Future<void> place(Tailor tailor) async {
    final draft = ref.read(orderDraftProvider); final user = ref.read(sessionProvider)!.user;
    final matching = tailor.services.where((item) => item.garmentType == draft.garmentType).toList();
    if (matching.isEmpty || draft.measurement == null) { setState(() => error = 'This tailor does not currently price the selected garment.'); return; }
    setState(() { placingId = tailor.id; error = null; });
    try {
      final order = await ref.read(orderRepositoryProvider).create(userId: user.id, tailorId: tailor.id, measurementId: draft.measurement!.id, garmentType: draft.garmentType!, price: matching.first.basePrice);
      if (draft.frontPhoto != null) await ref.read(orderRepositoryProvider).uploadPhoto(orderId: order.id, angle: 'front', bytes: draft.frontPhoto!);
      if (draft.sidePhoto != null) await ref.read(orderRepositoryProvider).uploadPhoto(orderId: order.id, angle: 'side', bytes: draft.sidePhoto!);
      ref.invalidate(ordersProvider);
      if (!mounted) return;
      final photoMessage = draft.frontPhoto == null ? 'The order and saved measurements are ready for tailor review.' : 'The order, measurements, and both photos are saved for tailor review.';
      await showDialog<void>(context: context, barrierDismissible: false, builder: (_) => AlertDialog(icon: const Icon(Icons.check_circle, color: FittingColors.jade, size: 54), title: const Text('Order placed'), content: Text(photoMessage), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Done'))]));
      if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
    } on AppException catch (exception) { if (mounted) setState(() => error = exception.message); }
    finally { if (mounted) setState(() => placingId = null); }
  }
  @override void dispose() { search.dispose(); debouncer.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Find a tailor')), body: RefreshIndicator(onRefresh: () async => setState(() => results = load(true)), child: ListView(padding: const EdgeInsets.all(20), children: [TextField(controller: search, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search by shop or city'), onChanged: (_) => debouncer.run(reload)), if (error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error))), const SizedBox(height: 16), FutureBuilder<List<Tailor>>(future: results, builder: (context, snapshot) { if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator()); if (snapshot.hasError) return Text(snapshot.error.toString()); final items = snapshot.data ?? const []; if (items.isEmpty) return const FittingCard(child: Text('No matching tailors were found in your city.')); return Column(children: items.map((tailor) { final draft = ref.read(orderDraftProvider); final services = tailor.services.where((item) => item.garmentType == draft.garmentType).toList(); final price = services.isEmpty ? null : services.first.basePrice; return Padding(padding: const EdgeInsets.only(bottom: 12), child: FittingCard(onTap: placingId == null && price != null ? () => place(tailor) : null, child: Row(children: [const CircleAvatar(child: Icon(Icons.storefront)), const SizedBox(width: 14), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Flexible(child: Text(tailor.shopName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))), if (tailor.verified) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.verified, size: 18, color: FittingColors.jade))]), Text('${tailor.city} • ${price == null ? 'Unavailable' : 'PKR ${price.toStringAsFixed(0)}'}') ])), if (placingId == tailor.id) const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)) else const Icon(Icons.chevron_right)]))); }).toList()); })])));
}
