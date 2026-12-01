import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/app.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/storage/prefs_service.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _EmptySecureStorage extends SecureStorageService {
  @override
  Future<String?> readToken() async => null;

  @override
  Future<bool> hasToken() async => false;

  @override
  Future<void> saveToken(String token) async {}

  @override
  Future<void> deleteToken() async {}

  @override
  Future<void> clearAll() async {}
}

void main() {
  testWidgets('GrandHotelApp boots from Splash into Customer Explore shell', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secureStorageServiceProvider.overrideWithValue(_EmptySecureStorage()),
          prefsServiceProvider.overrideWithValue(PrefsService()),
        ],
        child: const GrandHotelApp(),
      ),
    );

    expect(find.text('GRAND HOTEL & RESORTS'), findsOneWidget);
    expect(find.text('Đang khởi tạo phiên làm việc...'), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('Khám phá'), findsOneWidget);
    expect(find.text('Đơn của tôi'), findsOneWidget);
    expect(find.text('Tài khoản'), findsOneWidget);
  });
}
