import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/app.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/network/sse_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/storage/prefs_service.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/features/admin/data/admin_transactions_provider.dart';
import 'package:hotel_mobile_app/features/admin/ledger/admin_ledger_screen.dart';
import 'package:hotel_mobile_app/features/admin/ledger/manual_tx_sheet.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSecureStorage extends SecureStorageService {
  _FakeSecureStorage({this.token});

  String? token;

  @override
  Future<void> saveToken(String token) async => this.token = token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> deleteToken() async => token = null;

  @override
  Future<bool> hasToken() async => token != null && token!.isNotEmpty;

  @override
  Future<void> clearAll() async => token = null;
}

class _FakeSseClient extends SseClient {
  _FakeSseClient() : super(url: 'http://fake.local/stream');

  @override
  bool get isConnected => true;

  @override
  void connect({
    required String? token,
    required void Function(Map<String, dynamic> eventJson) onEvent,
    void Function()? onOpen,
    void Function(Object error)? onError,
    void Function()? onUnauthorized,
  }) {
    onOpen?.call();
  }

  @override
  void disconnect() {}

  @override
  void dispose() {}
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

List<Map<String, dynamic>> _buildRoles({bool canManageFinances = true}) => [
      {
        'id': 'ROLE_CASHIER',
        'name': 'Thu Ngân',
        'badgeColor': '#D4AF37',
        'permissions': {
          PermissionKeys.viewKpi: true,
          PermissionKeys.viewRevenue: true,
          PermissionKeys.manageFinances: canManageFinances,
          PermissionKeys.roomCheckinCheckout: canManageFinances,
        },
      },
    ];

List<Map<String, dynamic>> _buildBookings() => [
      {
        'id': 'BK-101',
        'customerName': 'NGUYỄN VĂN AN',
        'roomId': '101',
        'roomName': 'Deluxe Ocean',
        'checkIn': '2026-04-01',
        'checkOut': '2026-04-03',
        'nights': 2,
        'totalAmount': 4000000,
        'depositAmount': 2000000,
        'paidAmount': 1000000,
        'remainingAmount': 3000000,
        'status': 'Chờ check-in',
      },
      {
        'id': 'BK-102',
        'customerName': 'LÊ THỊ HOA',
        'roomId': '102',
        'roomName': 'Royal Suite',
        'checkIn': '2026-04-01',
        'checkOut': '2026-04-02',
        'nights': 1,
        'totalAmount': 3500000,
        'depositAmount': 1500000,
        'paidAmount': 1500000,
        'remainingAmount': 2000000,
        'status': 'Đã check-in',
      },
      {
        'id': 'BK-103',
        'customerName': 'PHẠM MINH',
        'roomId': '103',
        'roomName': 'Standard',
        'checkIn': '2026-03-01',
        'checkOut': '2026-03-02',
        'nights': 1,
        'totalAmount': 1500000,
        'depositAmount': 1500000,
        'paidAmount': 1500000,
        'remainingAmount': 0,
        'status': 'Đã hoàn thành',
      },
    ];

List<Map<String, dynamic>> _buildTransactions() => [
      {
        'id': 'TX-PENDING',
        'bookingId': 'BK-101',
        'customerName': 'NGUYỄN VĂN AN',
        'type': 'Đặt cọc 50% VietQR',
        'method': 'VietQR',
        'amount': 2000000,
        'date': '10:00 01/04/2026',
        'staff': 'Cổng Online VietQR',
        'year': 2026,
        'month': 4,
        'status': 'Chờ xác nhận',
      },
      {
        'id': 'TX-QR-DONE',
        'bookingId': 'BK-102',
        'customerName': 'LÊ THỊ HOA',
        'type': 'Thanh toán tiền phòng',
        'method': 'VietQR',
        'amount': 3500000,
        'date': '09:30 01/04/2026',
        'staff': 'Thu Ngân B',
        'year': 2026,
        'month': 4,
        'status': 'Đã hoàn tất',
      },
      {
        'id': 'TX-CASH-DONE',
        'bookingId': 'BK-103',
        'customerName': 'PHẠM MINH',
        'type': 'Thu tiền mặt tại quầy',
        'method': 'Tiền mặt',
        'amount': 1500000,
        'date': '08:15 01/04/2026',
        'staff': 'Thu Ngân B',
        'year': 2026,
        'month': 4,
        'status': 'Thành công',
      },
      {
        'id': 'TX-CANCELLED',
        'bookingId': 'BK-104',
        'customerName': 'TRẦN QUỐC',
        'type': 'Đặt cọc bị hủy',
        'method': 'Thẻ tín dụng',
        'amount': 900000,
        'date': '07:00 01/04/2026',
        'staff': 'Thu Ngân B',
        'year': 2026,
        'month': 4,
        'status': 'Đã hủy',
      },
    ];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('TransactionsNotifier & Single Source of Truth', () {
    test('loads transactions, creates THU-LE manual tx, and confirms VietQR syncing Bookings', () async {
      final storage = _FakeSecureStorage(token: 'cashier-jwt');
      final prefs = PrefsService();
      final txs = _buildTransactions();
      final bookings = _buildBookings();
      var bookingsFetchCount = 0;
      Map<String, dynamic>? postedPayload;

      final container = ProviderContainer(
        overrides: [
          secureStorageServiceProvider.overrideWithValue(storage),
          prefsServiceProvider.overrideWithValue(prefs),
          sseClientFactoryProvider.overrideWithValue(() => _FakeSseClient()),
          dioClientProvider.overrideWith((ref) {
            return DioClient(
              secureStorage: storage,
              onUnauthorized: () {},
              httpClientAdapter: _StubAdapter((options) async {
                if (options.path == ApiConstants.authMe) {
                  return _json({
                    'success': true,
                    'data': {
                      'id': 'NV-CASH',
                      'username': 'thungan',
                      'fullName': 'THU NGÂN B',
                      'roleId': 'ROLE_CASHIER',
                      'roles': ['ROLE_CASHIER'],
                    },
                  });
                }
                if (options.path == ApiConstants.publicRoles) {
                  return _json({'success': true, 'data': _buildRoles()});
                }
                if (options.path == ApiConstants.publicStaff) {
                  return _json({'success': true, 'data': const []});
                }
                if (options.path == ApiConstants.publicBookings) {
                  bookingsFetchCount++;
                  return _json({'success': true, 'data': bookings});
                }
                if (options.path == ApiConstants.publicTransactions &&
                    options.method == 'GET') {
                  return _json({'success': true, 'data': txs});
                }
                if (options.path == ApiConstants.publicTransactions &&
                    options.method == 'POST') {
                  postedPayload = Map<String, dynamic>.from(
                    options.data as Map,
                  );
                  final created = {
                    ...postedPayload!,
                    'id': 'TX-MANUAL-1',
                  };
                  txs.insert(0, created);
                  return _json({'success': true, 'data': created});
                }
                if (options.path ==
                        ApiConstants.publicTransactionConfirm('TX-PENDING') &&
                    options.method == 'PUT') {
                  final txIdx = txs.indexWhere((t) => t['id'] == 'TX-PENDING');
                  txs[txIdx] = {
                    ...txs[txIdx],
                    'status': TransactionStatus.completed,
                    'staff': 'VietQR (Duyệt: THU NGÂN B)',
                  };
                  bookings[0] = {
                    ...bookings[0],
                    'paidAmount': 3000000,
                    'remainingAmount': 1000000,
                  };
                  return _json({'success': true, 'data': txs[txIdx]});
                }
                return _json({'success': true, 'data': const []});
              }),
            );
          }),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authProvider.notifier).initialize();
      await container.read(adminContextProvider.notifier).loadStaffAndRoles();
      await container.read(bookingsProvider.notifier).loadBookings();
      await container.read(transactionsProvider.notifier).loadTransactions();

      expect(
        identical(
          container.read(transactionsProvider),
          container.read(adminTransactionsProvider),
        ),
        isTrue,
      );

      final initialState = container.read(transactionsProvider);
      expect(initialState.pendingConfirmationCount, 1);
      expect(initialState.totalCollected, 5000000);
      expect(initialState.totalVietQr, 3500000);
      expect(initialState.totalCash, 1500000);

      final created = await container
          .read(transactionsProvider.notifier)
          .createManualTransaction(
            customerName: 'Khách VIP',
            amount: 500000,
            method: PaymentMethod.cash,
            reason: 'Phụ thu minibar',
          );
      expect(created, isNotNull);
      expect(postedPayload?['bookingId'], 'THU-LE');
      expect(postedPayload?['status'], TransactionStatus.completed);
      expect(postedPayload?['customerName'], 'KHÁCH VIP');
      expect(container.read(transactionsProvider).totalCash, 2000000);

      final beforeBookingsCount = bookingsFetchCount;
      final confirmed = await container
          .read(transactionsProvider.notifier)
          .confirmTransaction('TX-PENDING');
      expect(confirmed, isNotNull);
      expect(confirmed?.status, TransactionStatus.completed);
      expect(bookingsFetchCount, greaterThan(beforeBookingsCount));
      expect(container.read(transactionsProvider).pendingConfirmationCount, 0);
      expect(
        container.read(bookingsProvider).findById('BK-101')?.paidAmount,
        3000000,
      );
    });
  });

  group('AdminLedgerScreen & ManualTxSheet', () {
    testWidgets('displays 4 KPI cards, filters by search/method/status, confirms VietQR, and adds manual tx', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage(token: 'cashier-jwt');
      final prefs = PrefsService();
      final txs = _buildTransactions();
      final bookings = _buildBookings();
      var confirmCalls = 0;
      Map<String, dynamic>? manualTxPosted;

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            secureStorageServiceProvider.overrideWithValue(storage),
            prefsServiceProvider.overrideWithValue(prefs),
            sseClientFactoryProvider.overrideWithValue(() => _FakeSseClient()),
            dioClientProvider.overrideWith((ref) {
              return DioClient(
                secureStorage: storage,
                onUnauthorized: () =>
                    ref.read(authProvider.notifier).handleSessionExpired(),
                httpClientAdapter: _StubAdapter((options) async {
                  if (options.path == ApiConstants.authMe) {
                    return _json({
                      'success': true,
                      'data': {
                        'id': 'NV-CASH',
                        'username': 'thungan',
                        'fullName': 'THU NGÂN B',
                        'roleId': 'ROLE_CASHIER',
                        'roles': ['ROLE_CASHIER'],
                      },
                    });
                  }
                  if (options.path == ApiConstants.publicRoles) {
                    return _json({'success': true, 'data': _buildRoles()});
                  }
                  if (options.path == ApiConstants.publicStaff) {
                    return _json({'success': true, 'data': const []});
                  }
                  if (options.path == ApiConstants.publicBookings) {
                    return _json({'success': true, 'data': bookings});
                  }
                  if (options.path == ApiConstants.publicTransactions &&
                      options.method == 'GET') {
                    return _json({'success': true, 'data': txs});
                  }
                  if (options.path == ApiConstants.publicTransactions &&
                      options.method == 'POST') {
                    manualTxPosted = Map<String, dynamic>.from(
                      options.data as Map,
                    );
                    final saved = {
                      ...manualTxPosted!,
                      'id': 'TX-NEW-99',
                    };
                    txs.insert(0, saved);
                    return _json({'success': true, 'data': saved});
                  }
                  if (options.path ==
                          ApiConstants.publicTransactionConfirm('TX-PENDING') &&
                      options.method == 'PUT') {
                    confirmCalls++;
                    final txIdx = txs.indexWhere((t) => t['id'] == 'TX-PENDING');
                    txs[txIdx] = {
                      ...txs[txIdx],
                      'status': TransactionStatus.completed,
                      'staff': 'VietQR (Duyệt: THU NGÂN B)',
                    };
                    bookings[0] = {
                      ...bookings[0],
                      'paidAmount': 3000000,
                      'remainingAmount': 1000000,
                    };
                    return _json({'success': true, 'data': txs[txIdx]});
                  }
                  return _json({'success': true, 'data': const []});
                }),
              );
            }),
          ],
          child: const GrandHotelApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Sổ quỹ tab via BottomNavigationBar
      await tester.tap(find.byKey(const Key('bottom_nav_financial-ledger')));
      await tester.pumpAndSettle();
      expect(find.byType(AdminLedgerScreen), findsOneWidget);

      // 4 KPI cards rendered with expected figures
      expect(find.byKey(const Key('ledger_kpi_total')), findsOneWidget);
      expect(find.byKey(const Key('ledger_kpi_vietqr')), findsOneWidget);
      expect(find.byKey(const Key('ledger_kpi_cash')), findsOneWidget);
      expect(find.byKey(const Key('ledger_kpi_deposit')), findsOneWidget);
      expect(find.text('1 đã duyệt • 1 chờ duyệt'), findsOneWidget);
      expect(find.text('2.500.000 ₫'), findsOneWidget);

      // Filter by method = Tiền mặt
      final cashChip = find.byKey(const Key('ledger_method_Tiền mặt'));
      await tester.ensureVisible(cashChip);
      await tester.tap(cashChip);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ledger_tx_card_TX-CASH-DONE')), findsOneWidget);
      expect(find.byKey(const Key('ledger_tx_card_TX-PENDING')), findsNothing);

      // Reset method, filter by status = Đã hoàn tất (includes 'Đã hoàn tất' & 'Thành công')
      await tester.ensureVisible(find.byKey(const Key('ledger_method_ALL')));
      await tester.tap(find.byKey(const Key('ledger_method_ALL')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('ledger_status_Đã hoàn tất')));
      await tester.tap(find.byKey(const Key('ledger_status_Đã hoàn tất')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ledger_tx_card_TX-QR-DONE')), findsOneWidget);
      expect(find.byKey(const Key('ledger_tx_card_TX-CASH-DONE')), findsOneWidget);
      expect(find.byKey(const Key('ledger_tx_card_TX-PENDING')), findsNothing);

      // Filter by status = Chờ xác nhận and confirm TX-PENDING
      await tester.ensureVisible(find.byKey(const Key('ledger_status_Chờ xác nhận')));
      await tester.tap(find.byKey(const Key('ledger_status_Chờ xác nhận')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ledger_tx_card_TX-PENDING')), findsOneWidget);

      final confirmBtn = find.byKey(const Key('confirm_tx_btn_TX-PENDING'));
      await tester.ensureVisible(confirmBtn);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(find.text('Xác nhận đã thu tiền'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm_tx_dialog_ok_btn')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(GrandHotelApp)),
      );
      expect(confirmCalls, 1);
      expect(container.read(transactionsProvider).pendingConfirmationCount, 0);

      // Reset status filter to ALL and verify search works
      await tester.ensureVisible(find.byKey(const Key('ledger_status_ALL')));
      await tester.tap(find.byKey(const Key('ledger_status_ALL')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('ledger_search_field')),
        'PHẠM MINH',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ledger_tx_card_TX-CASH-DONE')), findsOneWidget);
      expect(find.byKey(const Key('ledger_tx_card_TX-QR-DONE')), findsNothing);

      await tester.enterText(find.byKey(const Key('ledger_search_field')), '');
      await tester.pumpAndSettle();

      // Open ManualTxSheet via FAB
      await tester.tap(find.byKey(const Key('ledger_add_manual_tx_fab')));
      await tester.pumpAndSettle();
      expect(find.byType(ManualTxSheet), findsOneWidget);

      // Validate empty submit
      await tester.ensureVisible(find.byKey(const Key('manual_tx_submit_btn')));
      await tester.tap(find.byKey(const Key('manual_tx_submit_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Vui lòng nhập tên khách hàng.'), findsOneWidget);

      // Fill form and submit
      await tester.enterText(
        find.byKey(const Key('manual_tx_customer_field')),
        'Trịnh Thăng Bình',
      );
      await tester.enterText(
        find.byKey(const Key('manual_tx_amount_field')),
        '750000',
      );
      await tester.enterText(
        find.byKey(const Key('manual_tx_reason_field')),
        'Phụ thu ăn sáng',
      );
      await tester.ensureVisible(find.byKey(const Key('manual_tx_submit_btn')));
      await tester.tap(find.byKey(const Key('manual_tx_submit_btn')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(manualTxPosted, isNotNull);
      expect(manualTxPosted?['bookingId'], 'THU-LE');
      expect(manualTxPosted?['status'], TransactionStatus.completed);
      expect(manualTxPosted?['amount'], 750000);
      expect(find.byKey(const Key('ledger_tx_card_TX-NEW-99')), findsOneWidget);
    });

    testWidgets('hides confirm button and FAB when user lacks manage_finances and room_checkin_checkout', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage(token: 'viewer-jwt');
      final prefs = PrefsService();

      final container = ProviderContainer(
        overrides: [
          secureStorageServiceProvider.overrideWithValue(storage),
          prefsServiceProvider.overrideWithValue(prefs),
          dioClientProvider.overrideWith((ref) {
            return DioClient(
              secureStorage: storage,
              onUnauthorized: () {},
              httpClientAdapter: _StubAdapter((options) async {
                if (options.path == ApiConstants.authMe) {
                  return _json({
                    'success': true,
                    'data': {
                      'id': 'NV-VIEW',
                      'username': 'viewer',
                      'fullName': 'XEM BÁO CÁO',
                      'roleId': 'ROLE_CASHIER',
                      'roles': ['ROLE_CASHIER'],
                    },
                  });
                }
                if (options.path == ApiConstants.publicRoles) {
                  return _json({
                    'success': true,
                    'data': _buildRoles(canManageFinances: false),
                  });
                }
                if (options.path == ApiConstants.publicTransactions) {
                  return _json({
                    'success': true,
                    'data': _buildTransactions(),
                  });
                }
                return _json({'success': true, 'data': const []});
              }),
            );
          }),
        ],
      );
      addTearDown(container.dispose);

      await tester.runAsync(() async {
        await container.read(authProvider.notifier).initialize();
        await container.read(adminContextProvider.notifier).loadStaffAndRoles();
        await container.read(transactionsProvider.notifier).loadTransactions();
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(body: AdminLedgerScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ledger_add_manual_tx_fab')), findsNothing);
      expect(find.byKey(const Key('confirm_tx_btn_TX-PENDING')), findsNothing);
    });
  });
}
