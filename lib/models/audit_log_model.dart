import 'package:hotel_mobile_app/models/json_helpers.dart';

/// System activity audit log record matching backend `AuditLog` document.
class AuditLogModel {
  const AuditLogModel({
    required this.id,
    this.actorUsername,
    this.actorName,
    this.actorRole,
    required this.action,
    required this.entityType,
    this.entityId,
    this.summary,
    this.details = const {},
    this.ipAddress,
    this.createdAt,
  });

  factory AuditLogModel.fromJson(Map<String, dynamic> json) {
    return AuditLogModel(
      id: JsonHelpers.parseString(json['id']),
      actorUsername: JsonHelpers.parseNullableString(json['actorUsername']),
      actorName: JsonHelpers.parseNullableString(json['actorName']),
      actorRole: JsonHelpers.parseNullableString(json['actorRole']),
      action: JsonHelpers.parseString(json['action']),
      entityType: JsonHelpers.parseString(json['entityType']),
      entityId: JsonHelpers.parseNullableString(json['entityId']),
      summary: JsonHelpers.parseNullableString(json['summary']),
      details: JsonHelpers.parseDynamicMap(json['details']),
      ipAddress: JsonHelpers.parseNullableString(json['ipAddress']),
      createdAt: JsonHelpers.parseDateTime(json['createdAt']),
    );
  }

  final String id;
  final String? actorUsername;
  final String? actorName;
  final String? actorRole;
  final String action;
  final String entityType;
  final String? entityId;
  final String? summary;
  final Map<String, dynamic> details;
  final String? ipAddress;
  final DateTime? createdAt;
}
