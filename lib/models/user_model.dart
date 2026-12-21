import 'package:flutter/foundation.dart';
import 'package:hotel_mobile_app/core/rbac/rbac_helper.dart';
import 'package:hotel_mobile_app/models/json_helpers.dart';

/// User and authentication profile entity.
class UserModel {
  const UserModel({
    required this.id,
    required this.username,
    this.token,
    this.tokenType = 'Bearer',
    this.fullName = '',
    this.name = '',
    this.roleId = '',
    this.roleName = '',
    this.department,
    this.avatar,
    this.shift,
    this.joinDate,
    this.notes,
    this.status = 'active',
    this.email,
    this.phone,
    this.dob,
    this.gender,
    this.nationality,
    this.address,
    this.cccd,
    this.cccdDate,
    this.cccdPlace,
    this.cccdFront,
    this.cccdBack,
    this.lastLogin,
    this.loginCount = 0,
    this.isReturningLogin = false,
    this.customerProfileId,
    this.loyaltyTier = 'NEW',
    this.loyaltyDiscountPercent = 0,
    this.completedStays = 0,
    this.totalSpent = 0.0,
    this.roles = const [],
    this.customPermissions = const {},
    this.effectivePermissions = const {},
    this.active = true,
    this.createdAt,
    this.updatedAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawStatus = JsonHelpers.parseNullableString(json['status']);
    final hasActiveField =
        json.containsKey('active') && json['active'] != null;
    final resolvedActive = hasActiveField
        ? JsonHelpers.parseBool(json['active'], fallback: true)
        : (rawStatus == null || rawStatus.toLowerCase() != 'locked');
    final resolvedStatus = (rawStatus != null && rawStatus.trim().isNotEmpty)
        ? rawStatus
        : (resolvedActive ? 'active' : 'locked');
    final parsedLoginCount = JsonHelpers.parseInt(json['loginCount'], fallback: 0);
    final hasReturningField =
        json.containsKey('returningLogin') && json['returningLogin'] != null;
    final parsedReturningLogin = hasReturningField
        ? JsonHelpers.parseBool(json['returningLogin'], fallback: false)
        : parsedLoginCount > 1;

    return UserModel(
      id: JsonHelpers.parseString(json['id']),
      username: JsonHelpers.parseString(json['username']),
      token: JsonHelpers.parseNullableString(json['token']),
      tokenType: JsonHelpers.parseNullableString(json['type']) ?? 'Bearer',
      fullName: JsonHelpers.parseString(json['fullName']),
      name: JsonHelpers.parseString(json['name']),
      roleId: JsonHelpers.parseString(json['roleId']),
      roleName: JsonHelpers.parseString(json['roleName']),
      department: JsonHelpers.parseNullableString(json['department']),
      avatar: JsonHelpers.parseNullableString(json['avatar']),
      shift: JsonHelpers.parseNullableString(json['shift']),
      joinDate: JsonHelpers.parseNullableString(json['joinDate']),
      notes: JsonHelpers.parseNullableString(json['notes']),
      status: resolvedStatus,
      email: JsonHelpers.parseNullableString(json['email']),
      phone: JsonHelpers.parseNullableString(json['phone']),
      dob: JsonHelpers.parseNullableString(json['dob']),
      gender: JsonHelpers.parseNullableString(json['gender']),
      nationality: JsonHelpers.parseNullableString(json['nationality']),
      address: JsonHelpers.parseNullableString(json['address']),
      cccd: JsonHelpers.parseNullableString(json['cccd']),
      cccdDate: JsonHelpers.parseNullableString(json['cccdDate']),
      cccdPlace: JsonHelpers.parseNullableString(json['cccdPlace']),
      cccdFront: JsonHelpers.parseNullableString(json['cccdFront']),
      cccdBack: JsonHelpers.parseNullableString(json['cccdBack']),
      lastLogin: JsonHelpers.parseNullableString(json['lastLogin']),
      loginCount: parsedLoginCount,
      isReturningLogin: parsedReturningLogin,
      customerProfileId: JsonHelpers.parseNullableString(
        json['customerProfileId'],
      ),
      loyaltyTier: JsonHelpers.parseString(
        json['loyaltyTier'],
        fallback: 'NEW',
      ),
      loyaltyDiscountPercent: JsonHelpers.parseInt(
        json['loyaltyDiscountPercent'],
        fallback: 0,
      ),
      completedStays: JsonHelpers.parseInt(json['completedStays'], fallback: 0),
      totalSpent: JsonHelpers.parseDouble(json['totalSpent']),
      roles: JsonHelpers.parseStringList(json['roles']),
      customPermissions: JsonHelpers.parseBoolMap(json['customPermissions']),
      effectivePermissions:
          JsonHelpers.parseBoolMap(json['effectivePermissions']),
      active: resolvedActive,
      createdAt: JsonHelpers.parseDateTime(json['createdAt']),
      updatedAt: JsonHelpers.parseDateTime(json['updatedAt']),
    );
  }

  final String id;
  final String username;
  final String? token;
  final String? tokenType;
  final String fullName;
  final String name;
  final String roleId;
  final String roleName;
  final String? department;
  final String? avatar;
  final String? shift;
  final String? joinDate;
  final String? notes;
  final String status;
  final String? email;
  final String? phone;
  final String? dob;
  final String? gender;
  final String? nationality;
  final String? address;
  final String? cccd;
  final String? cccdDate;
  final String? cccdPlace;
  final String? cccdFront;
  final String? cccdBack;
  final String? lastLogin;
  final int loginCount;
  final bool isReturningLogin;
  final String? customerProfileId;
  final String loyaltyTier;
  final int loyaltyDiscountPercent;
  final int completedStays;
  final double totalSpent;
  final List<String> roles;
  final Map<String, bool> customPermissions;
  final Map<String, bool> effectivePermissions;
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Human-friendly display name falling back from `name` -> `fullName` -> `username`.
  String get displayName {
    if (name.trim().isNotEmpty) return name;
    if (fullName.trim().isNotEmpty) return fullName;
    return username;
  }

  String get customerGreeting => isReturningLogin
      ? 'Chào mừng trở lại, $displayName'
      : 'Xin chào, $displayName';

  bool get isLocked => !active || status.toLowerCase() == 'locked';

  /// Returns `true` when the account holds the `ROLE_SYSADMIN` system role.
  bool get isSysAdmin {
    if (username.trim().toLowerCase() == 'sysadmin') return true;
    if (RbacHelper.normalizeRoleId(roleId) == 'ROLE_SYSADMIN') return true;
    return roles.any((r) => RbacHelper.normalizeRoleId(r) == 'ROLE_SYSADMIN');
  }

  /// True for any staff/admin account (any non-`ROLE_USER` role or SysAdmin).
  bool get hasAdminAccess {
    if (isSysAdmin) return true;
    final normalizedRoles = roles
        .map(RbacHelper.normalizeRoleId)
        .where((r) => r.isNotEmpty);
    if (normalizedRoles.any((r) => r != 'ROLE_USER')) return true;

    final normPrimary = RbacHelper.normalizeRoleId(roleId);
    return normPrimary.isNotEmpty && normPrimary != 'ROLE_USER';
  }

  /// Resolves the canonical primary role ID for this user.
  String get normalizedRoleId {
    final normPrimary = RbacHelper.normalizeRoleId(roleId);
    if (normPrimary.isNotEmpty) return normPrimary;
    final normRoles = roles
        .map(RbacHelper.normalizeRoleId)
        .where((r) => r.isNotEmpty)
        .toList();
    if (normRoles.contains('ROLE_SYSADMIN')) return 'ROLE_SYSADMIN';
    if (normRoles.isNotEmpty) return normRoles.first;
    return 'ROLE_USER';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'token': token,
      'type': tokenType,
      'fullName': fullName,
      'name': name,
      'roleId': roleId,
      'roleName': roleName,
      'department': department,
      'avatar': avatar,
      'shift': shift,
      'joinDate': joinDate,
      'notes': notes,
      'status': status,
      'email': email,
      'phone': phone,
      'dob': dob,
      'gender': gender,
      'nationality': nationality,
      'address': address,
      'cccd': cccd,
      'cccdDate': cccdDate,
      'cccdPlace': cccdPlace,
      'cccdFront': cccdFront,
      'cccdBack': cccdBack,
      'lastLogin': lastLogin,
      'loginCount': loginCount,
      'returningLogin': isReturningLogin,
      if (customerProfileId != null) 'customerProfileId': customerProfileId,
      'loyaltyTier': loyaltyTier,
      'loyaltyDiscountPercent': loyaltyDiscountPercent,
      'completedStays': completedStays,
      'totalSpent': totalSpent,
      'roles': List<String>.from(roles),
      'customPermissions': Map<String, bool>.from(customPermissions),
      'effectivePermissions': Map<String, bool>.from(effectivePermissions),
      'active': active,
      'createdAt': createdAt?.toUtc().toIso8601String(),
      'updatedAt': updatedAt?.toUtc().toIso8601String(),
    };
  }

  UserModel copyWith({
    String? id,
    String? username,
    String? token,
    String? tokenType,
    String? fullName,
    String? name,
    String? roleId,
    String? roleName,
    String? department,
    String? avatar,
    String? shift,
    String? joinDate,
    String? notes,
    String? status,
    String? email,
    String? phone,
    String? dob,
    String? gender,
    String? nationality,
    String? address,
    String? cccd,
    String? cccdDate,
    String? cccdPlace,
    String? cccdFront,
    String? cccdBack,
    String? lastLogin,
    int? loginCount,
    bool? isReturningLogin,
    String? customerProfileId,
    String? loyaltyTier,
    int? loyaltyDiscountPercent,
    int? completedStays,
    double? totalSpent,
    List<String>? roles,
    Map<String, bool>? customPermissions,
    Map<String, bool>? effectivePermissions,
    bool? active,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      token: token ?? this.token,
      tokenType: tokenType ?? this.tokenType,
      fullName: fullName ?? this.fullName,
      name: name ?? this.name,
      roleId: roleId ?? this.roleId,
      roleName: roleName ?? this.roleName,
      department: department ?? this.department,
      avatar: avatar ?? this.avatar,
      shift: shift ?? this.shift,
      joinDate: joinDate ?? this.joinDate,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      dob: dob ?? this.dob,
      gender: gender ?? this.gender,
      nationality: nationality ?? this.nationality,
      address: address ?? this.address,
      cccd: cccd ?? this.cccd,
      cccdDate: cccdDate ?? this.cccdDate,
      cccdPlace: cccdPlace ?? this.cccdPlace,
      cccdFront: cccdFront ?? this.cccdFront,
      cccdBack: cccdBack ?? this.cccdBack,
      lastLogin: lastLogin ?? this.lastLogin,
      loginCount: loginCount ?? this.loginCount,
      isReturningLogin: isReturningLogin ?? this.isReturningLogin,
      customerProfileId: customerProfileId ?? this.customerProfileId,
      loyaltyTier: loyaltyTier ?? this.loyaltyTier,
      loyaltyDiscountPercent:
          loyaltyDiscountPercent ?? this.loyaltyDiscountPercent,
      completedStays: completedStays ?? this.completedStays,
      totalSpent: totalSpent ?? this.totalSpent,
      roles: roles != null ? List<String>.unmodifiable(roles) : this.roles,
      customPermissions: customPermissions != null
          ? Map<String, bool>.unmodifiable(customPermissions)
          : this.customPermissions,
      effectivePermissions: effectivePermissions != null
          ? Map<String, bool>.unmodifiable(effectivePermissions)
          : this.effectivePermissions,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel &&
        other.id == id &&
        other.username == username &&
        other.token == token &&
        other.tokenType == tokenType &&
        other.fullName == fullName &&
        other.name == name &&
        other.roleId == roleId &&
        other.roleName == roleName &&
        other.department == department &&
        other.avatar == avatar &&
        other.shift == shift &&
        other.joinDate == joinDate &&
        other.notes == notes &&
        other.status == status &&
        other.email == email &&
        other.phone == phone &&
        other.dob == dob &&
        other.gender == gender &&
        other.nationality == nationality &&
        other.address == address &&
        other.cccd == cccd &&
        other.cccdDate == cccdDate &&
        other.cccdPlace == cccdPlace &&
        other.cccdFront == cccdFront &&
        other.cccdBack == cccdBack &&
        other.lastLogin == lastLogin &&
        other.loginCount == loginCount &&
        other.isReturningLogin == isReturningLogin &&
        other.customerProfileId == customerProfileId &&
        other.loyaltyTier == loyaltyTier &&
        other.loyaltyDiscountPercent == loyaltyDiscountPercent &&
        other.completedStays == completedStays &&
        other.totalSpent == totalSpent &&
        listEquals(other.roles, roles) &&
        mapEquals(other.customPermissions, customPermissions) &&
        mapEquals(other.effectivePermissions, effectivePermissions) &&
        other.active == active &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        username,
        token,
        tokenType,
        fullName,
        name,
        roleId,
        roleName,
        department,
        avatar,
        shift,
        joinDate,
        notes,
        status,
        email,
        phone,
        dob,
        gender,
        nationality,
        address,
        cccd,
        cccdDate,
        cccdPlace,
        cccdFront,
        cccdBack,
        lastLogin,
        loginCount,
        isReturningLogin,
        customerProfileId,
        loyaltyTier,
        loyaltyDiscountPercent,
        completedStays,
        totalSpent,
        Object.hashAll(roles),
        Object.hashAllUnordered(
          customPermissions.entries.map((e) => Object.hash(e.key, e.value)),
        ),
        Object.hashAllUnordered(
          effectivePermissions.entries.map((e) => Object.hash(e.key, e.value)),
        ),
        active,
        createdAt,
        updatedAt,
      ]);

  @override
  String toString() =>
      'UserModel(id: $id, username: $username, roleId: $roleId, active: $active)';
}
