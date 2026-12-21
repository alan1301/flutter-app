# Grand Hotel — Ứng Dụng Quản Lý & Đặt Phòng Khách Sạn (Flutter)

Ứng dụng di động **Grand Hotel** (`hotel_mobile_app`) xây dựng bằng Flutter dành cho cả **Khách hàng đặt phòng** và **Quản trị viên / Nhân sự vận hành khách sạn** theo chuẩn phân quyền RBAC, kết nối trực tiếp tới hệ thống Spring Boot + MongoDB Atlas Backend.

---

## 1. Tính năng chính

### Phân hệ Khách hàng
- **Khám phá & Tìm kiếm phòng (`ExploreHomeScreen`, `RoomDetailScreen`):** Lọc theo ngày nhận/trả phòng, hạng phòng (`Standard`, `Superior`, `Suite`, `Villa`), số lượng khách; xem chi tiết tiện nghi 5 sao và chính sách đặt cọc.
- **Lịch trống theo từng phòng (`RoomAvailabilityCalendar`):** Hiển thị ngày đã đặt, ngày đang giữ chỗ và cảnh báo trùng lịch trực quan ngay trên màn hình đặt phòng.
- **Đặt phòng & Thanh toán VietQR (`BookingFlowScreen`, `VietQrPaymentScreen`):** Tự động điền thông tin thành viên & CCCD, tính chi phí phòng + dịch vụ đi kèm (`Buffet Sáng`, `Đưa Đón Sân Bay`, `Lotus Spa VIP`), tùy chọn cọc 50% / 100% / 0%, gửi khóa chống trùng `X-Idempotency-Key`, giữ chỗ VietQR 10 phút theo quy trình Saga và gợi ý phòng thay thế khi gặp xung đột lịch (HTTP 409).
- **Đơn đặt phòng & Hồ sơ định danh (`MyBookingsScreen`, `BookingDetailScreen`, `RegisterScreen`, `ProfileScreen`):** Đăng ký 3 bước kèm chụp/tải ảnh CCCD 2 mặt (tự động nén Base64 `< 1.5MB`), theo dõi trạng thái giữ chỗ/duyệt cọc, hủy đơn chờ check-in.

### Phân hệ Quản trị (RBAC — 7 tab trong `AdminShellScreen`)
- **Dashboard & Báo cáo Excel (`AdminDashboardScreen`):** Thống kê KPI phòng & tài chính, biểu đồ xu hướng 3 năm (`fl_chart`), ma trận 12 tháng và xuất báo cáo `.xlsx` 2 sheet (`excel` + `share_plus`).
- **Quản lý Phòng, Timeline 14 ngày & Check-in/Check-out (`AdminRoomsScreen`, `RoomTimelineView`, `CheckoutBillingScreen`):** Bảng sơ đồ phòng dạng Gantt/Tape Chart 14 ngày, giao chìa khóa, nhận khách Walk-in, thêm/sửa phòng kèm kiểm tra trùng mã phòng, tính phụ thu Minibar + quyết toán trả phòng, xác nhận hoàn tất dọn phòng.
- **Quản lý Đặt phòng & Xem CCCD (`AdminBookingsScreen`, `CccdViewerSheet`):** Lọc đủ 6 trạng thái (gồm `Đang giữ chỗ` và `Hết hạn giữ chỗ`), tìm kiếm theo mã đơn, tên khách, SĐT, CCCD, số phòng và xem ảnh CCCD 2 mặt.
- **Giám Sát Saga (`AdminSagaMonitorScreen`):** Theo dõi tiến trình thực thi và bù trừ (compensation) của các giao dịch đặt phòng phân tán theo thời gian thực.
- **Sổ Quỹ & Thu Chi (`AdminLedgerScreen`, `ManualTxSheet`):** Theo dõi tổng thực thu, duyệt giao dịch VietQR chờ xác nhận, lập phiếu thu tiền mặt/thẻ.
- **Nhân sự & Ma trận Phân quyền (`AdminStaffScreen`, `AdminPermissionsScreen`):** Quản lý tài khoản nội bộ (bảo vệ `ROLE_SYSADMIN`), cấu hình quyền theo 6 nhóm chức năng (13 quyền), bảo vệ 7 vai trò hệ thống và **Role Simulator** cho SysAdmin.
- **Thông báo Realtime (`SseClient`, `AdminNotificationsSheet`):** Nhận sự kiện SSE `/api/public/notifications/stream` kèm cơ chế fallback đồng bộ mỗi 8 giây và xử lý tự động hết hạn phiên 401.

---

## 2. Yêu cầu môi trường

- **Flutter SDK:** `3.47.9` trở lên (channel `stable`)
- **Dart SDK:** `3.13.7` trở lên
- **Android Build:**
  - Java JDK `17` (ví dụ JDK 17 đi kèm Android Studio)
  - Android SDK (`compileSdk` / `targetSdk` theo cấu hình `flutter` trong `android/app/build.gradle.kts`)
- **iOS Build (chỉ trên macOS):**
  - Xcode đầy đủ (cài từ App Store hoặc Apple Developer)
  - CocoaPods (`1.17.0` trở lên)

Kiểm tra nhanh môi trường trên máy:
```bash
flutter doctor -v
```

---

## 3. Cấu trúc thư mục & Cấu hình API

```text
hotel_mobile_app/
├── lib/
│   ├── app.dart                  # GrandHotelApp (MaterialApp.router, GoRouter, session 401 toast)
│   ├── main.dart                 # Entry point
│   ├── core/
│   │   ├── constants/            # ApiConstants, BankConfig, AddonPrices
│   │   ├── network/              # DioClient (JWT + 401 interceptor), ApiException (tiếng Việt), SseClient
│   │   ├── providers/            # Riverpod core providers
│   │   ├── rbac/                 # PermissionGroups & RbacHelper
│   │   ├── router/               # AppRouter & RBAC route guards
│   │   ├── storage/              # FlutterSecureStorage & SharedPreferences
│   │   ├── theme/                # AppColors & AppTheme
│   │   ├── utils/                # CurrencyFormatter, BookingPriceCalculator, FormValidators, AvatarHelper, ImageBase64Helper, VietQrHelper
│   │   └── widgets/              # LuxuryButton, StatusBadge, ToastHelper, ux_state_widgets.dart (Shimmer/ErrorRetry)
│   ├── features/
│   │   ├── auth/                 # Login, Register (3 bước + CCCD), Profile
│   │   ├── rooms/                # ExploreHome, RoomDetail, RoomCard
│   │   ├── booking/              # BookingFlow, VietQrPayment, MyBookings, BookingDetail, RoomAvailabilityCalendar
│   │   ├── admin/                # Dashboard, Rooms (+ RoomTimelineView), Bookings, Checkout, Saga, Ledger, Staff, Permissions, Shell + SSE
│   │   └── shell/                # SplashScreen, CustomerShell
│   └── models/                   # UserModel, RoomModel, BookingModel, BookingSagaModel, BookingConflictPayload, TransactionModel, FinancialSummaryModel, RoleModel, NotificationModel
├── test/                         # Bộ unit & widget tests (offline, hermetic)
├── android/                      # Cấu hình Android (label "Grand Hotel", network_security_config.xml)
└── ios/                          # Cấu hình iOS (CFBundleDisplayName "Grand Hotel", ATS & quyền Camera/Photos)
```

### Cấu hình kết nối Backend
- **API Base URL mặc định:** `http://10.0.2.2:2402/api` (khai báo tại `lib/core/constants/api_constants.dart`, phù hợp cho Android Emulator).
- **Tùy chỉnh môi trường qua `--dart-define`:**
  ```bash
  # Android Emulator (mặc định)
  flutter run

  # iOS Simulator / macOS local
  flutter run --dart-define=API_BASE_URL=http://localhost:2402/api

  # Server triển khai hoặc thiết bị thật
  flutter run --dart-define=API_BASE_URL=http://<host>:2402/api
  ```
- **SSE Stream URL:** `$baseUrl/public/notifications/stream` (tự động ghép từ `ApiConstants.baseUrl`).
- **Android HTTP Cleartext:** Đã cấu hình `android:usesCleartextTraffic="true"` trong `android/app/src/main/AndroidManifest.xml` và whitelist các domain `10.0.2.2`, `localhost`, `127.0.0.1`, `103.82.26.60` trong `android/app/src/main/res/xml/network_security_config.xml`.
- **iOS ATS & Permissions:** Đã bật `NSAllowsArbitraryLoads` cùng `NSCameraUsageDescription` và `NSPhotoLibraryUsageDescription` trong `ios/Runner/Info.plist`.

---

## 4. Cài đặt & Chạy ứng dụng (Development)

### Bước 1: Cài đặt thư viện
```bash
cd hotel_mobile_app
flutter pub get
```

### Bước 2: Chạy trên Android Emulator hoặc thiết bị Android
1. Mở Android Studio → **Device Manager** → khởi động một máy ảo Android (hoặc chạy lệnh bên dưới):
   ```bash
   flutter emulators
   flutter emulators --launch <emulator_id>
   ```
2. Kiểm tra thiết bị đang kết nối và chạy ứng dụng:
   ```bash
   flutter devices
   flutter run
   ```
   > **Lưu ý:** Nếu máy cài nhiều bản `adb` (Android SDK và Homebrew), đảm bảo `flutter devices` nhận đúng một thiết bị trước khi `flutter run`.

### Bước 3: Chạy trên iOS Simulator (macOS đã cài đủ Xcode)
1. Cài CocoaPods dependencies (lần đầu hoặc sau khi thêm plugin native):
   ```bash
   cd ios && pod install && cd ..
   ```
2. Mở iOS Simulator và chạy ứng dụng:
   ```bash
   open -a Simulator
   flutter devices
   flutter run --dart-define=API_BASE_URL=http://localhost:2402/api
   ```

---

## 5. Kiểm tra chất lượng & Kiểm thử

### Phân tích tĩnh (0 errors, 0 warnings)
```bash
flutter analyze
```

### Chạy toàn bộ Unit & Widget Tests (offline)
```bash
flutter test
```

---

## 6. Hướng dẫn Build Release

### Android APK / App Bundle
1. Build APK release (có thể truyền `API_BASE_URL` tương ứng môi trường triển khai):
   ```bash
   flutter build apk --release --dart-define=API_BASE_URL=http://<host>:2402/api
   ```
   Tệp đầu ra:
   `build/app/outputs/flutter-apk/app-release.apk`
2. Build Android App Bundle (`.aab`) để phát hành lên Google Play (cần cấu hình keystore release trong `android/key.properties` và `android/app/build.gradle.kts` trước khi phát hành chính thức):
   ```bash
   flutter build appbundle --release --dart-define=API_BASE_URL=http://<host>:2402/api
   ```

### iOS Build Release / Simulator Archive (macOS)
1. Cài đặt **Xcode** đầy đủ từ Mac App Store (hoặc Apple Developer Portal), sau đó trỏ `xcode-select` và hoàn tất cấu hình lần đầu:
   ```bash
   sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
   sudo xcodebuild -runFirstLaunch
   ```
2. Cài đặt CocoaPods cho runner iOS:
   ```bash
   cd ios && pod install && cd ..
   ```
3. Build iOS không ký (kiểm tra biên dịch Release trên CI hoặc trước khi Archive):
   ```bash
   flutter build ios --no-codesign --dart-define=API_BASE_URL=http://<host>:2402/api
   ```
4. Để ký và xuất `.ipa` phát hành App Store / TestFlight:
   - Mở `ios/Runner.xcworkspace` bằng Xcode.
   - Cấu hình **Team**, **Signing Certificate**, và **Bundle Identifier** (`Runner` target → *Signing & Capabilities*).
   - Chọn **Product → Archive** hoặc chạy `flutter build ipa`.
