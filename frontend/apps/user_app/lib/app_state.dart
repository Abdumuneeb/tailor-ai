import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_services/shared_services.dart';

class SessionController extends Notifier<AuthSession?> {
  @override AuthSession? build() => null;
  void setSession(AuthSession value) => state = value;
  void signOut() => state = null;
}

final sessionProvider = NotifierProvider<SessionController, AuthSession?>(SessionController.new);
final apiProvider = Provider<ApiClient>((ref) => ApiClient(tokenProvider: () async => ref.read(sessionProvider)?.token));
final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository(ref.watch(apiProvider)));
final measurementRepositoryProvider = Provider<MeasurementRepository>((ref) => MeasurementRepository(ref.watch(apiProvider)));
final orderRepositoryProvider = Provider<OrderRepository>((ref) => OrderRepository(ref.watch(apiProvider)));
final tailorRepositoryProvider = Provider<TailorRepository>((ref) => TailorRepository(ref.watch(apiProvider), Hive.box<String>('tailor_cache')));
final ordersProvider = FutureProvider<List<FittingOrder>>((ref) async {
  final user = ref.watch(sessionProvider)?.user;
  if (user == null) return const [];
  return ref.watch(orderRepositoryProvider).list(userId: user.id);
});
final profilesProvider = FutureProvider<List<MeasurementProfile>>((ref) async {
  final user = ref.watch(sessionProvider)?.user;
  if (user == null) return const [];
  return ref.watch(measurementRepositoryProvider).list(user.id);
});

class OrderDraft {
  const OrderDraft({this.garmentType, this.frontPhoto, this.sidePhoto, this.height = 170, this.estimate, this.measurement});
  final String? garmentType;
  final Uint8List? frontPhoto, sidePhoto;
  final double height;
  final MeasurementEstimate? estimate;
  final MeasurementProfile? measurement;
  OrderDraft copyWith({String? garmentType, Uint8List? frontPhoto, Uint8List? sidePhoto, double? height, MeasurementEstimate? estimate, MeasurementProfile? measurement, bool clearPhotos = false}) => OrderDraft(garmentType: garmentType ?? this.garmentType, frontPhoto: clearPhotos ? null : frontPhoto ?? this.frontPhoto, sidePhoto: clearPhotos ? null : sidePhoto ?? this.sidePhoto, height: height ?? this.height, estimate: estimate ?? this.estimate, measurement: measurement ?? this.measurement);
}

class OrderDraftController extends Notifier<OrderDraft> {
  @override OrderDraft build() => const OrderDraft();
  void reset() => state = const OrderDraft();
  void setGarment(String value) => state = state.copyWith(garmentType: value);
  void setPhoto({required bool front, required Uint8List bytes}) => state = front ? state.copyWith(frontPhoto: bytes) : state.copyWith(sidePhoto: bytes);
  void setEstimate(double height, MeasurementEstimate estimate) => state = state.copyWith(height: height, estimate: estimate);
  void useMeasurement(MeasurementProfile profile) => state = state.copyWith(height: profile.height, measurement: profile, clearPhotos: true);
  void setMeasurement(MeasurementProfile profile) => state = state.copyWith(measurement: profile);
}

final orderDraftProvider = NotifierProvider<OrderDraftController, OrderDraft>(OrderDraftController.new);
