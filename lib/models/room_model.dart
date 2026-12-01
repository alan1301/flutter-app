import 'package:hotel_mobile_app/models/json_helpers.dart';

/// Canonical room status values matching `Room.java` and `RoomModel.js`.
abstract final class RoomStatus {
  static const String available = 'Trống';
  static const String occupied = 'Đang thuê';
  static const String reserved = 'Đã đặt';
  static const String cleaning = 'Đang dọn';

  static const List<String> all = [
    available,
    occupied,
    reserved,
    cleaning,
  ];
}

/// Room entity matching `Room.java`.
class RoomModel {
  const RoomModel({
    required this.id,
    required this.name,
    required this.type,
    required this.price,
    this.status = RoomStatus.available,
    this.image,
    this.beds,
    this.view,
    this.size,
    this.maxGuests = 2,
    this.currentGuest,
    this.createdAt,
    this.updatedAt,
  });

  factory RoomModel.fromJson(Map<String, dynamic> json) {
    return RoomModel(
      id: JsonHelpers.parseString(json['id']),
      name: JsonHelpers.parseString(json['name']),
      type: JsonHelpers.parseString(json['type']),
      price: JsonHelpers.parseDouble(json['price']),
      status: JsonHelpers.parseString(
        json['status'],
        fallback: RoomStatus.available,
      ),
      image: JsonHelpers.parseNullableString(json['image']),
      beds: JsonHelpers.parseNullableString(json['beds']),
      view: JsonHelpers.parseNullableString(json['view']),
      size: JsonHelpers.parseNullableString(json['size']),
      maxGuests: JsonHelpers.parseInt(json['maxGuests'], fallback: 2),
      currentGuest: JsonHelpers.parseNullableString(json['currentGuest']),
      createdAt: JsonHelpers.parseDateTime(json['createdAt']),
      updatedAt: JsonHelpers.parseDateTime(json['updatedAt']),
    );
  }

  final String id;
  final String name;
  final String type;
  final double price;
  final String status;
  final String? image;
  final String? beds;
  final String? view;
  final String? size;
  final int maxGuests;
  final String? currentGuest;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isAvailable => status == RoomStatus.available;
  bool get isOccupied => status == RoomStatus.occupied;
  bool get isReserved => status == RoomStatus.reserved;
  bool get isCleaning => status == RoomStatus.cleaning;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'price': price,
      'status': status,
      'image': image,
      'beds': beds,
      'view': view,
      'size': size,
      'maxGuests': maxGuests,
      'currentGuest': currentGuest,
      'createdAt': createdAt?.toUtc().toIso8601String(),
      'updatedAt': updatedAt?.toUtc().toIso8601String(),
    };
  }

  RoomModel copyWith({
    String? id,
    String? name,
    String? type,
    double? price,
    String? status,
    String? image,
    String? beds,
    String? view,
    String? size,
    int? maxGuests,
    String? currentGuest,
    bool clearCurrentGuest = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return RoomModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      price: price ?? this.price,
      status: status ?? this.status,
      image: image ?? this.image,
      beds: beds ?? this.beds,
      view: view ?? this.view,
      size: size ?? this.size,
      maxGuests: maxGuests ?? this.maxGuests,
      currentGuest:
          clearCurrentGuest ? null : (currentGuest ?? this.currentGuest),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RoomModel &&
        other.id == id &&
        other.name == name &&
        other.type == type &&
        other.price == price &&
        other.status == status &&
        other.image == image &&
        other.beds == beds &&
        other.view == view &&
        other.size == size &&
        other.maxGuests == maxGuests &&
        other.currentGuest == currentGuest &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        type,
        price,
        status,
        image,
        beds,
        view,
        size,
        maxGuests,
        currentGuest,
        createdAt,
        updatedAt,
      );

  @override
  String toString() =>
      'RoomModel(id: $id, name: $name, type: $type, status: $status, price: $price)';
}
