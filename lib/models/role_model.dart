import 'package:flutter/foundation.dart';
import 'package:hotel_mobile_app/models/json_helpers.dart';

/// Role & permission matrix model matching `Role.java`.
class RoleModel {
  const RoleModel({
    required this.id,
    required this.name,
    this.description = '',
    this.badgeColor = '#64748b',
    this.permissions = const {},
  });

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    return RoleModel(
      id: JsonHelpers.parseString(json['id']),
      name: JsonHelpers.parseString(json['name']),
      description: JsonHelpers.parseString(json['description']),
      badgeColor: JsonHelpers.parseString(
        json['badgeColor'],
        fallback: '#64748b',
      ),
      permissions: JsonHelpers.parseBoolMap(json['permissions']),
    );
  }

  final String id;
  final String name;
  final String description;
  final String badgeColor;
  final Map<String, bool> permissions;

  /// Checks whether [key] is explicitly enabled in this role's permissions map.
  bool hasPermissionKey(String key) => permissions[key] == true;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'badgeColor': badgeColor,
      'permissions': Map<String, bool>.from(permissions),
    };
  }

  RoleModel copyWith({
    String? id,
    String? name,
    String? description,
    String? badgeColor,
    Map<String, bool>? permissions,
  }) {
    return RoleModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      badgeColor: badgeColor ?? this.badgeColor,
      permissions: permissions != null
          ? Map<String, bool>.unmodifiable(permissions)
          : this.permissions,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RoleModel &&
        other.id == id &&
        other.name == name &&
        other.description == description &&
        other.badgeColor == badgeColor &&
        mapEquals(other.permissions, permissions);
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        description,
        badgeColor,
        Object.hashAllUnordered(
          permissions.entries.map((e) => Object.hash(e.key, e.value)),
        ),
      );

  @override
  String toString() =>
      'RoleModel(id: $id, name: $name, permissions: ${permissions.length})';
}
