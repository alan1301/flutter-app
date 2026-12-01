import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/network/api_response.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Registration payload matching backend `RegisterRequest.java` and `ModalsView.jsx`.
class RegisterPayload {
  const RegisterPayload({
    required this.fullName,
    required this.phone,
    required this.email,
    required this.dob,
    required this.gender,
    required this.nationality,
    required this.address,
    required this.cccd,
    required this.cccdDate,
    required this.cccdPlace,
    required this.password,
    this.username,
    this.cccdFront,
    this.cccdBack,
    this.avatar,
  });

  final String fullName;
  final String phone;
  final String email;
  final String dob;
  final String gender;
  final String nationality;
  final String address;
  final String cccd;
  final String cccdDate;
  final String cccdPlace;
  final String password;
  final String? username;
  final String? cccdFront;
  final String? cccdBack;
  final String? avatar;

  Map<String, dynamic> toJson() {
    final normalizedName = fullName.trim().toUpperCase();
    final trimmedEmail = email.trim();
    final resolvedUsername =
        (username != null && username!.trim().isNotEmpty)
            ? username!.trim()
            : trimmedEmail;
    final resolvedAvatar = (avatar != null && avatar!.trim().isNotEmpty)
        ? avatar!.trim()
        : (normalizedName.isNotEmpty ? normalizedName.substring(0, 1) : 'U');

    final front = cccdFront?.trim();
    final back = cccdBack?.trim();

    return {
      'username': resolvedUsername,
      'password': password,
      'fullName': normalizedName,
      'email': trimmedEmail,
      'phone': phone.trim(),
      'dob': dob.trim(),
      'gender': gender.trim(),
      'nationality': nationality.trim(),
      'address': address.trim(),
      'cccd': cccd.trim(),
      'cccdDate': cccdDate.trim(),
      'cccdPlace': cccdPlace.trim(),
      if (front != null && front.isNotEmpty) 'cccdFront': front,
      if (back != null && back.isNotEmpty) 'cccdBack': back,
      'avatar': resolvedAvatar,
    };
  }
}

/// Profile update payload matching backend `ProfileUpdateRequest.java` and `ModalsView.jsx`.
class ProfileUpdatePayload {
  const ProfileUpdatePayload({
    required this.fullName,
    required this.phone,
    required this.dob,
    required this.gender,
    required this.nationality,
    required this.address,
    required this.cccd,
    required this.cccdDate,
    required this.cccdPlace,
    this.cccdFront,
    this.cccdBack,
    this.avatar,
  });

  final String fullName;
  final String phone;
  final String dob;
  final String gender;
  final String nationality;
  final String address;
  final String cccd;
  final String cccdDate;
  final String cccdPlace;
  final String? cccdFront;
  final String? cccdBack;
  final String? avatar;

  Map<String, dynamic> toJson() {
    final normalizedName = fullName.trim().toUpperCase();
    final resolvedAvatar = (avatar != null && avatar!.trim().isNotEmpty)
        ? avatar!.trim()
        : (normalizedName.isNotEmpty ? normalizedName.substring(0, 1) : 'U');

    return {
      'fullName': normalizedName,
      'name': normalizedName,
      'phone': phone.trim(),
      'dob': dob.trim(),
      'gender': gender.trim(),
      'nationality': nationality.trim(),
      'address': address.trim(),
      'cccd': cccd.trim(),
      'cccdDate': cccdDate.trim(),
      'cccdPlace': cccdPlace.trim(),
      if (cccdFront != null) 'cccdFront': cccdFront!.trim(),
      if (cccdBack != null) 'cccdBack': cccdBack!.trim(),
      'avatar': resolvedAvatar,
    };
  }
}

/// Repository encapsulating `/api/auth/*` endpoints from `AuthController.java`.
class AuthRepository {
  AuthRepository({required this.dioClient});

  final DioClient dioClient;

  /// Authenticates by username, email, phone, or CCCD (`POST /auth/login`).
  Future<UserModel> login({
    required String usernameOrEmail,
    required String password,
  }) async {
    final response = await dioClient.post<dynamic>(
      ApiConstants.authLogin,
      data: {
        'usernameOrEmail': usernameOrEmail.trim(),
        'password': password,
      },
    );
    return _parseAuthResponse(
      response.data,
      requireToken: true,
      fallbackError: 'Tài khoản hoặc mật khẩu không chính xác.',
    );
  }

  /// Registers a new customer account with CCCD info & images (`POST /auth/register`).
  Future<UserModel> register(RegisterPayload payload) async {
    final response = await dioClient.post<dynamic>(
      ApiConstants.authRegister,
      data: payload.toJson(),
    );
    return _parseAuthResponse(
      response.data,
      requireToken: true,
      fallbackError: 'Không thể đăng ký tài khoản trên máy chủ.',
    );
  }

  /// Fetches the authenticated user's profile and `effectivePermissions` (`GET /auth/me`).
  Future<UserModel> getMe() async {
    final response = await dioClient.get<dynamic>(ApiConstants.authMe);
    return _parseAuthResponse(
      response.data,
      requireToken: false,
      fallbackError: 'Không thể đồng bộ thông tin tài khoản.',
    );
  }

  /// Updates the authenticated user's profile & CCCD images (`PUT /auth/profile`).
  Future<UserModel> updateProfile(ProfileUpdatePayload payload) async {
    final response = await dioClient.put<dynamic>(
      ApiConstants.authProfile,
      data: payload.toJson(),
    );
    return _parseAuthResponse(
      response.data,
      requireToken: false,
      fallbackError: 'Không thể cập nhật hồ sơ cá nhân.',
    );
  }

  UserModel _parseAuthResponse(
    Object? rawBody, {
    required bool requireToken,
    required String fallbackError,
  }) {
    final Map<String, dynamic> envelopeMap;
    if (rawBody is Map<String, dynamic>) {
      envelopeMap = rawBody;
    } else if (rawBody is Map) {
      envelopeMap = Map<String, dynamic>.from(rawBody);
    } else {
      throw ApiException(
        message: fallbackError,
        type: ApiErrorType.unknown,
      );
    }

    final apiResponse = ApiResponse<UserModel>.fromJson(
      envelopeMap,
      (data) {
        if (data is Map<String, dynamic>) {
          return UserModel.fromJson(data);
        }
        if (data is Map) {
          return UserModel.fromJson(Map<String, dynamic>.from(data));
        }
        throw ApiException(
          message: fallbackError,
          type: ApiErrorType.unknown,
        );
      },
    );

    if (!apiResponse.success || apiResponse.data == null) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : fallbackError;
      throw ApiException(
        message: msg,
        type: ApiErrorType.badRequest,
      );
    }

    final user = apiResponse.data!;
    if (requireToken && (user.token == null || user.token!.trim().isEmpty)) {
      throw ApiException(
        message: fallbackError,
        type: ApiErrorType.unauthorized,
      );
    }
    return user;
  }
}

/// Provides the singleton [AuthRepository].
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(dioClient: ref.watch(dioClientProvider)),
);
