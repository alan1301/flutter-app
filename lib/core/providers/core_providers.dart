import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/storage/prefs_service.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/core/utils/image_base64_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';

/// Provides encrypted token storage backed by `FlutterSecureStorage`.
final secureStorageServiceProvider = Provider<SecureStorageService>(
  (ref) => SecureStorageService(),
);

/// Provides non-sensitive local session preferences backed by `SharedPreferences`.
final prefsServiceProvider = Provider<PrefsService>(
  (ref) => PrefsService(),
);

/// Provides image picking and < 1.5MB Base64 compression utilities.
final imageBase64HelperProvider = Provider<ImageBase64Helper>(
  (ref) => ImageBase64Helper(),
);

/// Provides the shared [DioClient] with JWT injection and 401 session expiry handling.
final dioClientProvider = Provider<DioClient>((ref) {
  final secureStorage = ref.watch(secureStorageServiceProvider);
  final client = DioClient(
    secureStorage: secureStorage,
    onUnauthorized: () => ref.read(authProvider.notifier).handleSessionExpired(),
  );
  ref.onDispose(() => client.dio.close(force: true));
  return client;
});
