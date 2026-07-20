import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:hive/hive.dart';
import 'package:shared_models/shared_models.dart';

class AppException implements Exception {
  const AppException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override String toString() => message;
}

class Environment {
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8000/api/v1');
}

class ApiClient {
  ApiClient({required Future<String?> Function() tokenProvider, String baseUrl = Environment.apiBaseUrl}) : _tokenProvider = tokenProvider, _dio = Dio(BaseOptions(baseUrl: baseUrl, connectTimeout: const Duration(seconds: 10), sendTimeout: const Duration(seconds: 45), receiveTimeout: const Duration(seconds: 45))) {
    _dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) async {
      final token = await _tokenProvider();
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    }));
  }
  final Dio _dio;
  final Future<String?> Function() _tokenProvider;

  Future<Map<String, Object?>> getJson(String path, {Map<String, Object?>? query}) => _guard(() async => (await _dio.get<Map<String, Object?>>(path, queryParameters: query)).data!);
  Future<Map<String, Object?>> postJson(String path, Map<String, Object?> body) => _guard(() async => (await _dio.post<Map<String, Object?>>(path, data: body)).data!);
  Future<Map<String, Object?>> patchJson(String path, Map<String, Object?> body) => _guard(() async => (await _dio.patch<Map<String, Object?>>(path, data: body)).data!);
  Future<Map<String, Object?>> postMultipart(String path, FormData form) => _guard(() async => (await _dio.post<Map<String, Object?>>(path, data: form)).data!);

  Future<T> _guard<T>(Future<T> Function() request) async {
    try { return await request(); }
    on DioException catch (error) {
      final data = error.response?.data;
      final detail = data is Map ? data['detail']?.toString() : null;
      throw AppException(detail ?? 'Could not connect. Check the server and your internet connection.', statusCode: error.response?.statusCode);
    } on TimeoutException { throw const AppException('The request took too long. Please try again.'); }
  }
}

abstract interface class AuthGateway {
  Future<void> requestOtp(String phone, void Function(String verificationId) codeSent);
  Future<String?> verifyOtp(String verificationId, String smsCode);
  Future<String?> token();
}

class FirebasePhoneAuthGateway implements AuthGateway {
  FirebasePhoneAuthGateway(this._auth);
  final FirebaseAuth _auth;
  @override Future<void> requestOtp(String phone, void Function(String) codeSent) => _auth.verifyPhoneNumber(phoneNumber: phone, verificationCompleted: (credential) async { await _auth.signInWithCredential(credential); }, verificationFailed: (error) => throw AppException(error.message ?? 'Phone verification failed.'), codeSent: (id, _) => codeSent(id), codeAutoRetrievalTimeout: (_) {});
  @override Future<String?> verifyOtp(String verificationId, String smsCode) async { await _auth.signInWithCredential(PhoneAuthProvider.credential(verificationId: verificationId, smsCode: smsCode)); return token(); }
  @override Future<String?> token() async {
    final user = _auth.currentUser;
    return user == null ? null : await user.getIdToken();
  }
}

class AuthRepository {
  const AuthRepository(this.api);
  final ApiClient api;
  Future<AuthSession> developmentSession({required String name, required String phone, required String city}) async => AuthSession.fromJson(await api.postJson('/auth/session', {'otp_token': 'dev-otp', 'name': name, 'phone': phone, 'city': city}));
  Future<TailorSession> developmentTailorSession({required String shopName, required String phone, required String city}) async => TailorSession.fromJson(await api.postJson('/auth/tailor-session', {'otp_token': 'dev-otp', 'shop_name': shopName, 'phone': phone, 'city': city}));
}

class MeasurementRepository {
  const MeasurementRepository(this.api);
  final ApiClient api;
  Future<MeasurementEstimate> estimate({required Uint8List front, required Uint8List side, required double height}) async {
    final response = await api.postMultipart('/measurements/estimate', FormData.fromMap({
      'front': MultipartFile.fromBytes(front, filename: 'front.jpg', contentType: DioMediaType('image', 'jpeg')),
      'side': MultipartFile.fromBytes(side, filename: 'side.jpg', contentType: DioMediaType('image', 'jpeg')),
      'height_cm': height,
    }));
    return MeasurementEstimate.fromJson(response);
  }
  Future<MeasurementProfile> create({required String userId, required double chest, required double waist, required double shoulder, required double sleeveLength, required double height}) async => MeasurementProfile.fromJson(await api.postJson('/measurements', {'user_id': userId, 'chest': chest, 'waist': waist, 'shoulder': shoulder, 'sleeve_length': sleeveLength, 'height': height, 'tailor_adjusted': false}));
  Future<List<MeasurementProfile>> list(String userId) async {
    final response = await api.getJson('/measurements', query: {'user_id': userId});
    return (response['items']! as List).map((item) => MeasurementProfile.fromJson((item as Map).cast<String, Object?>())).toList();
  }
}

class TailorRepository {
  TailorRepository(this.api, [this.cache]);
  final ApiClient api;
  final Box<String>? cache;
  static const ttl = Duration(minutes: 5);
  Future<List<Tailor>> search({required String city, String? query, String? garmentType, bool refresh = false}) async {
    final key = 'tailors:$city:${query ?? ''}:${garmentType ?? ''}';
    final cachedAt = cache?.get('$key:at');
    if (!refresh && cachedAt != null && DateTime.now().difference(DateTime.parse(cachedAt)) < ttl) {
      final raw = cache?.get(key);
      if (raw != null) return (jsonDecode(raw) as List).map((item) => Tailor.fromJson((item as Map).cast<String, Object?>())).toList();
    }
    final response = await api.getJson('/tailors', query: {'city': city, if (query?.isNotEmpty == true) 'query': query, if (garmentType != null) 'garment_type': garmentType});
    final rawItems = response['items']! as List;
    final items = rawItems.map((item) => Tailor.fromJson((item as Map).cast<String, Object?>())).toList();
    await cache?.put(key, jsonEncode(rawItems)); await cache?.put('$key:at', DateTime.now().toIso8601String());
    return items;
  }
  Future<TailorService> addService(String tailorId, {required String garmentType, required double basePrice}) async => TailorService.fromJson(await api.postJson('/tailors/$tailorId/services', {'garment_type': garmentType, 'base_price': basePrice}));
}

class OrderRepository {
  const OrderRepository(this.api);
  final ApiClient api;
  Future<List<FittingOrder>> list({String? userId, String? tailorId}) async {
    final response = await api.getJson('/orders', query: {if (userId != null) 'user_id': userId, if (tailorId != null) 'tailor_id': tailorId});
    return (response['items']! as List).map((item) => FittingOrder.fromJson((item as Map).cast<String, Object?>())).toList();
  }
  Future<FittingOrder> create({required String userId, required String tailorId, required String measurementId, required String garmentType, required double price}) async => FittingOrder.fromJson(await api.postJson('/orders', {'user_id': userId, 'tailor_id': tailorId, 'measurement_id': measurementId, 'garment_type': garmentType, 'price': price}));
  Future<void> uploadPhoto({required String orderId, required String angle, required Uint8List bytes}) async {
    await api.postMultipart('/orders/$orderId/photos/upload', FormData.fromMap({'angle': angle, 'photo': MultipartFile.fromBytes(bytes, filename: '$angle.jpg', contentType: DioMediaType('image', 'jpeg'))}));
  }
  Future<FittingOrder> changeStatus(String id, OrderStatus status) async => FittingOrder.fromJson(await api.patchJson('/orders/$id/status', {'status': status.name}));
  Future<MeasurementProfile> overrideMeasurements(String orderId, {required double chest, required double waist, required double shoulder, required double sleeveLength}) async => MeasurementProfile.fromJson(await api.patchJson('/orders/$orderId/measurements', {'chest': chest, 'waist': waist, 'shoulder': shoulder, 'sleeve_length': sleeveLength}));
}

class PhotoCompressor {
  Future<Uint8List> compress(Uint8List input) async {
    var result = await FlutterImageCompress.compressWithList(input, minWidth: 1080, minHeight: 1440, quality: 72, format: CompressFormat.jpeg);
    if (result.length > 550000) result = await FlutterImageCompress.compressWithList(result, minWidth: 900, minHeight: 1200, quality: 52, format: CompressFormat.jpeg);
    if (result.isEmpty) throw const AppException('Could not prepare the photo. Please retake it.');
    return result;
  }
}

class Debouncer {
  Debouncer([this.delay = const Duration(milliseconds: 350)]);
  final Duration delay;
  Timer? _timer;
  void run(void Function() action) { _timer?.cancel(); _timer = Timer(delay, action); }
  void dispose() => _timer?.cancel();
}
