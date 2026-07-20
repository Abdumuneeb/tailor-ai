enum OrderStatus { placed, accepted, cutting, stitching, ready, delivered, cancelled }

OrderStatus orderStatusFromJson(String value) => OrderStatus.values.byName(value);

Map<String, Object?> _typed(Object? value) => (value! as Map).cast<String, Object?>();

class FittingUser {
  const FittingUser({required this.id, required this.name, required this.phone, required this.city});
  final String id, name, phone, city;
  factory FittingUser.fromJson(Map<String, Object?> json) => FittingUser(id: json['id']! as String, name: json['name']! as String, phone: json['phone']! as String, city: json['city']! as String);
}

class AuthSession {
  const AuthSession({required this.token, required this.user});
  final String token;
  final FittingUser user;
  factory AuthSession.fromJson(Map<String, Object?> json) => AuthSession(token: json['token']! as String, user: FittingUser.fromJson(_typed(json['user'])));
}

class TailorSession {
  const TailorSession({required this.token, required this.tailor});
  final String token;
  final Tailor tailor;
  factory TailorSession.fromJson(Map<String, Object?> json) => TailorSession(token: json['token']! as String, tailor: Tailor.fromJson(_typed(json['tailor'])));
}

class MeasurementProfile {
  const MeasurementProfile({required this.id, required this.userId, required this.chest, required this.waist, required this.shoulder, required this.sleeveLength, required this.height, required this.tailorAdjusted});
  final String id, userId;
  final double chest, waist, shoulder, sleeveLength, height;
  final bool tailorAdjusted;
  factory MeasurementProfile.fromJson(Map<String, Object?> json) => MeasurementProfile(
    id: json['id']! as String, userId: json['user_id']! as String,
    chest: (json['chest']! as num).toDouble(), waist: (json['waist']! as num).toDouble(),
    shoulder: (json['shoulder']! as num).toDouble(), sleeveLength: (json['sleeve_length']! as num).toDouble(),
    height: (json['height']! as num).toDouble(), tailorAdjusted: json['tailor_adjusted']! as bool);
}

class TailorService {
  const TailorService({required this.id, required this.tailorId, required this.garmentType, required this.basePrice});
  final String id, tailorId, garmentType;
  final double basePrice;
  factory TailorService.fromJson(Map<String, Object?> json) => TailorService(id: json['id']! as String, tailorId: json['tailor_id']! as String, garmentType: json['garment_type']! as String, basePrice: (json['base_price']! as num).toDouble());
}

class Tailor {
  const Tailor({required this.id, required this.shopName, required this.city, required this.phone, required this.verified, required this.services});
  final String id, shopName, city, phone;
  final bool verified;
  final List<TailorService> services;
  factory Tailor.fromJson(Map<String, Object?> json) => Tailor(id: json['id']! as String, shopName: json['shop_name']! as String, city: json['city']! as String, phone: json['phone']! as String, verified: json['verified']! as bool, services: (json['services'] as List? ?? const []).map((item) => TailorService.fromJson(_typed(item))).toList());
}

class StatusEvent {
  const StatusEvent({required this.status, required this.updatedAt});
  final OrderStatus status;
  final DateTime updatedAt;
  factory StatusEvent.fromJson(Map<String, Object?> json) => StatusEvent(status: orderStatusFromJson(json['status']! as String), updatedAt: DateTime.parse(json['updated_at']! as String));
}

class OrderPhoto {
  const OrderPhoto({required this.id, required this.url, required this.angle});
  final String id, url, angle;
  factory OrderPhoto.fromJson(Map<String, Object?> json) => OrderPhoto(id: json['id']! as String, url: json['photo_url']! as String, angle: json['angle']! as String);
}

class FittingOrder {
  const FittingOrder({required this.id, required this.userId, required this.tailorId, required this.measurementId, required this.garmentType, required this.status, required this.price, required this.statusLog, required this.measurement, required this.photos, this.dueDate});
  final String id, userId, tailorId, measurementId, garmentType;
  final OrderStatus status;
  final double price;
  final DateTime? dueDate;
  final List<StatusEvent> statusLog;
  final MeasurementProfile measurement;
  final List<OrderPhoto> photos;
  factory FittingOrder.fromJson(Map<String, Object?> json) => FittingOrder(
    id: json['id']! as String, userId: json['user_id']! as String, tailorId: json['tailor_id']! as String,
    measurementId: json['measurement_id']! as String, garmentType: json['garment_type']! as String,
    status: orderStatusFromJson(json['status']! as String), price: (json['price']! as num).toDouble(),
    dueDate: json['due_date'] == null ? null : DateTime.parse(json['due_date']! as String),
    statusLog: (json['status_log'] as List? ?? const []).map((item) => StatusEvent.fromJson(_typed(item))).toList(),
    measurement: MeasurementProfile.fromJson(_typed(json['measurement'])),
    photos: (json['photos'] as List? ?? const []).map((item) => OrderPhoto.fromJson(_typed(item))).toList());
}

class MeasurementEstimate {
  const MeasurementEstimate({this.chest, this.waist, this.shoulder, this.sleeveLength, required this.confidence, required this.quality, required this.retakeRequired, this.message});
  final double? chest, waist, shoulder, sleeveLength;
  final double confidence;
  final String quality;
  final bool retakeRequired;
  final String? message;
  factory MeasurementEstimate.fromJson(Map<String, Object?> json) => MeasurementEstimate(chest: (json['chest'] as num?)?.toDouble(), waist: (json['waist'] as num?)?.toDouble(), shoulder: (json['shoulder'] as num?)?.toDouble(), sleeveLength: (json['sleeve_length'] as num?)?.toDouble(), confidence: (json['confidence']! as num).toDouble(), quality: json['quality']! as String, retakeRequired: json['retake_required']! as bool, message: json['message'] as String?);
}
