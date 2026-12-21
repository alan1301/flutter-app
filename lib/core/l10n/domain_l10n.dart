import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/rbac/rbac_helper.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Display-layer translators for canonical backend strings, enums, roles,
/// add-ons, room metadata, loyalty tiers, permissions, and admin tab labels.
///
/// IMPORTANT: Never send translated display text back to backend APIs or
/// equality checks against canonical Vietnamese status values.
abstract final class DomainL10n {
  static const Map<String, String> _statusEn = {
    'trống': 'Available',
    'còn trống': 'Available',
    'available': 'Available',
    'ready': 'Available',
    'đang thuê': 'Occupied',
    'đang ở': 'Occupied',
    'occupied': 'Occupied',
    'đã check-in': 'Checked in',
    'checked_in': 'Checked in',
    'checked in': 'Checked in',
    'đã kín lịch': 'Booked',
    'đã kín ngày này': 'Unavailable',
    'booked': 'Booked',
    'đã đặt': 'Reserved',
    'reserved': 'Reserved',
    'đang dọn': 'Cleaning',
    'cleaning': 'Cleaning',
    'bảo trì': 'Maintenance',
    'maintenance': 'Maintenance',
    'tất cả': 'All',
    'đang giữ chỗ': 'Holding',
    'held': 'Holding',
    'chờ xác nhận thanh toán': 'Awaiting payment verification',
    'hết hạn giữ chỗ': 'Hold expired',
    'chờ check-in': 'Pending check-in',
    'chờ xác nhận': 'Pending',
    'pending': 'Pending',
    'đã xác nhận': 'Confirmed',
    'confirmed': 'Confirmed',
    'đã hoàn thành': 'Completed',
    'hoàn thành': 'Completed',
    'đã hoàn tất': 'Completed',
    'hoàn tất': 'Completed',
    'completed': 'Completed',
    'thành công': 'Succeeded',
    'đã hủy': 'Cancelled',
    'cancelled': 'Cancelled',
    'awaiting_payment': 'Awaiting Payment',
    'compensated': 'Compensated',
    'compensating': 'Compensating',
    'đã hoàn tác': 'Compensated',
    'đang hoàn tác': 'Compensating',
    'failed': 'Failed',
    'thất bại': 'Failed',
    'started': 'Started',
    'đang khởi chạy': 'Started',
    'hoạt động': 'Active',
    'active': 'Active',
    'online': 'Online',
    'đã khóa': 'Locked',
    'bị khóa': 'Locked',
    'locked': 'Locked',
    'inactive': 'Locked',
    'đã thanh toán': 'Paid',
    'paid': 'Paid',
    'đặt cọc': 'Deposit',
    'deposit': 'Deposit',
    'deposited': 'Deposit',
    'đã xác minh': 'Verified',
    'verified': 'Verified',
    'vietqr': 'VietQR',
    'tiền mặt': 'Cash',
    'thẻ tín dụng': 'Credit Card',
    'thẻ pos': 'POS Card',
    'chuyển khoản': 'Bank Transfer',
    'thanh toán tại khách sạn': 'Pay at Hotel',
    'thanh toán tại quầy': 'Pay at Front Desk',
    'thanh toán trực tiếp': 'Direct Payment',
  };

  static const Map<String, String> _statusVi = {
    'available': 'Còn trống',
    'ready': 'Còn trống',
    'occupied': 'Đang thuê',
    'checked_in': 'Đã check-in',
    'checked in': 'Đã check-in',
    'booked': 'Đã kín lịch',
    'reserved': 'Đã đặt',
    'pending': 'Chờ xác nhận',
    'confirmed': 'Đã xác nhận',
    'held': 'Đang giữ chỗ',
    'completed': 'Hoàn tất',
    'awaiting_payment': 'Chờ thanh toán',
    'compensated': 'Đã hoàn tác',
    'compensating': 'Đang hoàn tác',
    'failed': 'Thất bại',
    'started': 'Đang khởi chạy',
    'cleaning': 'Đang dọn',
    'maintenance': 'Bảo trì',
    'active': 'Hoạt động',
    'online': 'Hoạt động',
    'locked': 'Đã khóa',
    'inactive': 'Đã khóa',
    'cancelled': 'Đã hủy',
    'paid': 'Đã thanh toán',
    'deposit': 'Đặt cọc',
    'deposited': 'Đặt cọc',
    'verified': 'Đã xác minh',
  };

  static const Map<String, String> _roleLabelsEn = {
    'ROLE_SYSADMIN': 'System Administrator',
    'ROLE_ADMIN': 'Director / Admin',
    'ROLE_MANAGER': 'Hotel Manager',
    'ROLE_RECEPTIONIST': 'Receptionist',
    'ROLE_CASHIER': 'Cashier / Accountant',
    'ROLE_HOUSEKEEPING': 'Housekeeping',
    'ROLE_USER': 'Guest',
  };

  static const Map<String, String> _roleLabelsVi = {
    'ROLE_SYSADMIN': 'Quản trị hệ thống',
    'ROLE_ADMIN': 'Giám đốc / Quản trị',
    'ROLE_MANAGER': 'Quản lý khách sạn',
    'ROLE_RECEPTIONIST': 'Lễ tân',
    'ROLE_CASHIER': 'Thu ngân / Kế toán',
    'ROLE_HOUSEKEEPING': 'Buồng phòng',
    'ROLE_USER': 'Khách hàng',
  };

  static const Map<String, String> _viRoleNameToId = {
    'quản trị hệ thống': 'ROLE_SYSADMIN',
    'giám đốc / quản trị': 'ROLE_ADMIN',
    'quản lý khách sạn': 'ROLE_MANAGER',
    'lễ tân': 'ROLE_RECEPTIONIST',
    'thu ngân / kế toán': 'ROLE_CASHIER',
    'buồng phòng': 'ROLE_HOUSEKEEPING',
    'khách hàng': 'ROLE_USER',
  };

  static const Map<String, String> _addonLabelsEn = {
    'Buffet Sáng Michelin': 'Michelin Breakfast Buffet',
    'Buffet Ăn Sáng Hoàng Gia': 'Royal Breakfast Buffet',
    'Đưa Đón Sân Bay': 'Airport Transfer',
    'Đưa Đón Sân Bay Khứ Hồi': 'Round-trip Airport Transfer',
    'Lotus Spa': 'Lotus Spa',
    'Lotus Spa VIP': 'Lotus Spa VIP',
  };

  static const Map<String, String> _roomTypeLabelsEn = {
    'Tất cả': 'All',
    'Tất cả hạng phòng': 'All Room Types',
    'Hạng phòng khác': 'Other Room Category',
    'Standard': 'Standard',
    'Superior': 'Superior',
    'Deluxe': 'Deluxe',
    'Suite': 'Suite',
    'Villa': 'Villa',
    'Family': 'Family',
    'Presidential': 'Presidential',
  };

  static const Map<String, String> _txTypeLabelsEn = {
    'Thu tiền cọc': 'Deposit payment',
    'Thu tiền cọc (50%)': 'Deposit payment (50%)',
    'Thu tiền phòng': 'Room payment',
    'Thanh toán toàn bộ': 'Full payment',
    'Thanh toán phần còn lại': 'Remaining balance',
    'Thanh toán trả phòng': 'Checkout settlement',
    'Thanh toán check-out': 'Checkout settlement',
    'Hoàn tiền': 'Refund',
    'Hoàn cọc': 'Deposit refund',
    'Phụ thu': 'Surcharge',
    'Phụ thu minibar': 'Minibar surcharge',
    'Phụ thu dịch vụ': 'Service surcharge',
    'Thu khác': 'Other income',
    'Thu nhập khác': 'Other income',
    'Chi phí khác': 'Other expense',
    'Chi vận hành': 'Operating expense',
    'Thu tiền mặt': 'Cash collection',
    'Cọc phòng': 'Room deposit',
  };

  static const Map<String, String> _genderEn = {
    'Nam': 'Male',
    'Nữ': 'Female',
    'Khác': 'Other',
  };

  static const Map<String, String> _channelEn = {
    'ZALO': 'Zalo',
    'PHONE': 'Phone',
    'EMAIL': 'Email',
  };

  static const Map<String, String> _preferenceEn = {
    'Tầng cao': 'High floor',
    'Tầng thấp': 'Low floor',
    'Yên tĩnh': 'Quiet room',
    'Không hút thuốc': 'Non-smoking',
    'Gần thang máy': 'Near elevator',
    'Gối mềm': 'Soft pillows',
    'Giường lớn': 'Large bed',
    'Ăn chay': 'Vegetarian',
    'Dị ứng hải sản': 'Seafood allergy',
    'Check-in sớm': 'Early check-in',
    'Check-out muộn': 'Late check-out',
    'View biển': 'Ocean view',
    'Phòng yên tĩnh': 'Quiet room',
    'Đi cùng trẻ nhỏ': 'Traveling with kids',
    'Khách công tác': 'Business traveler',
    'Cần hóa đơn VAT': 'VAT invoice required',
    'Dị ứng thực phẩm': 'Food allergies',
    'Đưa đón sân bay': 'Airport transfer',
  };

  static const Map<String, ({String label, String shortLabel, List<String> perks})>
      _tierEn = {
    'NEW': (
      label: 'New Guest',
      shortLabel: 'New',
      perks: ['Earn stays automatically with every completed booking'],
    ),
    'MEMBER': (
      label: 'Member',
      shortLabel: 'Member',
      perks: [
        'Returning-guest recognition on online bookings',
        'Priority handling for stay requests',
      ],
    ),
    'SILVER': (
      label: 'Silver Tier',
      shortLabel: 'Silver',
      perks: [
        'Automatic 3% discount on room charges',
        'Priority room assignment based on saved preferences',
      ],
    ),
    'GOLD': (
      label: 'Gold Tier',
      shortLabel: 'Gold',
      perks: [
        'Automatic 5% discount on room charges',
        'Priority early check-in subject to availability',
        'Dedicated front-desk guest care',
      ],
    ),
    'VIP': (
      label: 'Priority Tier',
      shortLabel: 'Priority',
      perks: [
        'Automatic 10% discount on room charges',
        'Priority scenic rooms & flexible check-in',
        'Dedicated 24/7 concierge & guest care',
      ],
    ),
  };

  static const Map<String, String> _flagEn = {
    'NONE': 'Standard',
    'NORMAL': 'Standard',
    'VIP_ATTENTION': 'Priority Care',
    'WATCHLIST': 'Watchlist',
  };

  static const Map<String, String> _noteCategoryEn = {
    'GENERAL': 'General',
    'PREFERENCE': 'Preference',
    'ISSUE': 'Issue',
    'COMPENSATION': 'Compensation',
    'TIER_OVERRIDE': 'Tier Override',
    'CARE': 'Care',
    'COMPLAINT': 'Feedback',
    'ALERT': 'Alert',
  };

  static const Map<String, String> _auditActionLabelsVi = {
    'CREATE_ROOM': 'Thêm phòng mới',
    'UPDATE_ROOM': 'Cập nhật thông tin phòng',
    'UPDATE_ROOM_STATUS': 'Cập nhật trạng thái phòng',
    'DELETE_ROOM': 'Xóa phòng',
    'CREATE_BOOKING': 'Tạo đơn đặt phòng',
    'UPDATE_BOOKING_STATUS': 'Cập nhật trạng thái đơn',
    'CHANGE_BOOKING_ROOM': 'Đổi phòng lưu trú',
    'DELETE_BOOKING': 'Xóa đơn đặt phòng',
    'CREATE_TRANSACTION': 'Tạo giao dịch thu chi',
    'APPROVE_TRANSACTION': 'Duyệt giao dịch',
    'CREATE_STAFF': 'Thêm nhân sự mới',
    'UPDATE_STAFF': 'Cập nhật nhân sự',
    'TOGGLE_STAFF_STATUS': 'Đổi trạng thái tài khoản',
    'DELETE_STAFF': 'Xóa tài khoản nhân sự',
    'GRANT_USER_ROLE': 'Cấp vai trò nhân sự',
    'CREATE_ROLE': 'Tạo vai trò mới',
    'UPDATE_ROLE_PERMISSIONS': 'Cập nhật phân quyền',
    'DELETE_ROLE': 'Xóa vai trò',
    'UPDATE_CUSTOMER_CRM': 'Cập nhật thông tin CSKH',
    'UPDATE_CUSTOMER_TIER': 'Điều chỉnh hạng khách hàng',
    'ADD_CUSTOMER_NOTE': 'Thêm ghi chú CSKH',
    'DELETE_CUSTOMER_NOTE': 'Xóa ghi chú CSKH',
  };

  static const Map<String, String> _auditActionLabelsEn = {
    'CREATE_ROOM': 'Create room',
    'UPDATE_ROOM': 'Update room details',
    'UPDATE_ROOM_STATUS': 'Update room status',
    'DELETE_ROOM': 'Delete room',
    'CREATE_BOOKING': 'Create booking',
    'UPDATE_BOOKING_STATUS': 'Update booking status',
    'CHANGE_BOOKING_ROOM': 'Change room assignment',
    'DELETE_BOOKING': 'Delete booking',
    'CREATE_TRANSACTION': 'Create transaction',
    'APPROVE_TRANSACTION': 'Approve transaction',
    'CREATE_STAFF': 'Add staff account',
    'UPDATE_STAFF': 'Update staff account',
    'TOGGLE_STAFF_STATUS': 'Toggle account status',
    'DELETE_STAFF': 'Delete staff account',
    'GRANT_USER_ROLE': 'Grant staff role',
    'CREATE_ROLE': 'Create role',
    'UPDATE_ROLE_PERMISSIONS': 'Update permissions',
    'DELETE_ROLE': 'Delete role',
    'UPDATE_CUSTOMER_CRM': 'Update customer CRM',
    'UPDATE_CUSTOMER_TIER': 'Adjust loyalty tier',
    'ADD_CUSTOMER_NOTE': 'Add CRM note',
    'DELETE_CUSTOMER_NOTE': 'Delete CRM note',
  };

  static final RegExp _mongoObjectIdRegex = RegExp(r'^[a-fA-F0-9]{24}$');
  static final RegExp _roleTokenRegex = RegExp(r'\bROLE_[A-Z0-9_]+\b');
  static final RegExp _parenObjectIdRegex = RegExp(r'\s*\([a-fA-F0-9]{24}\)');
  static final RegExp _standaloneObjectIdRegex = RegExp(r'\b[a-fA-F0-9]{24}\b');

  static const Map<String, String> _sagaTypeEn = {
    'CREATE_BOOKING': 'Create booking',
    'CONFIRM_PAYMENT': 'Confirm payment',
    'CANCEL_BOOKING': 'Cancel booking',
    'EXPIRE_HOLD': 'Expire room hold',
    'CHANGE_ROOM': 'Change room',
  };

  static const Map<String, String> _sagaStepActionEn = {
    'FORWARD': 'Execute',
    'COMPENSATE': 'Compensate',
  };

  static const Map<String, ({String label, String shortLabel, String title})>
      _adminTabEn = {
    AdminTabIds.dashboard: (
      label: 'Overview',
      shortLabel: 'Home',
      title: 'Overview',
    ),
    AdminTabIds.roomsManagement: (
      label: 'Rooms Management',
      shortLabel: 'Rooms',
      title: 'Rooms Management',
    ),
    AdminTabIds.bookingsManagement: (
      label: 'Bookings & Guest ID',
      shortLabel: 'Bookings',
      title: 'Bookings',
    ),
    AdminTabIds.customersManagement: (
      label: 'Customers & CRM',
      shortLabel: 'Guests',
      title: 'Customers & CRM',
    ),
    AdminTabIds.sagaMonitor: (
      label: 'Saga Monitor',
      shortLabel: 'Saga',
      title: 'Saga & Distributed Transactions',
    ),
    AdminTabIds.financialLedger: (
      label: 'Financial Ledger',
      shortLabel: 'Ledger',
      title: 'Financial Ledger',
    ),
    AdminTabIds.usersManagement: (
      label: 'Admins & Staff',
      shortLabel: 'Staff',
      title: 'Admins & Staff',
    ),
    AdminTabIds.permissionsConfig: (
      label: 'Permissions Matrix',
      shortLabel: 'Access',
      title: 'Permissions Matrix',
    ),
    AdminTabIds.auditLogs: (
      label: 'Audit Logs',
      shortLabel: 'Logs',
      title: 'System Activity Audit Logs',
    ),
  };

  static const Map<String, ({String label, String shortLabel, String title})>
      _adminTabVi = {
    AdminTabIds.dashboard: (
      label: 'Tổng quan',
      shortLabel: 'Tổng quan',
      title: 'Tổng quan',
    ),
    AdminTabIds.roomsManagement: (
      label: 'Quản Lý Phòng',
      shortLabel: 'Phòng',
      title: 'Quản Lý Phòng',
    ),
    AdminTabIds.bookingsManagement: (
      label: 'Quản Lý Đặt Phòng & CCCD',
      shortLabel: 'Đơn đặt',
      title: 'Quản Lý Đặt Phòng',
    ),
    AdminTabIds.customersManagement: (
      label: 'Khách Hàng & CSKH',
      shortLabel: 'Khách hàng',
      title: 'Khách Hàng & CSKH',
    ),
    AdminTabIds.sagaMonitor: (
      label: 'Giám Sát Saga',
      shortLabel: 'Saga',
      title: 'Giám Sát Saga & Giao Dịch Phân Tán',
    ),
    AdminTabIds.financialLedger: (
      label: 'Sổ Quỹ & Thu Chi',
      shortLabel: 'Sổ quỹ',
      title: 'Sổ Quỹ & Thu Chi',
    ),
    AdminTabIds.usersManagement: (
      label: 'Quản Trị Viên & Nhân Sự',
      shortLabel: 'Nhân sự',
      title: 'Quản Trị Viên & Nhân Sự',
    ),
    AdminTabIds.permissionsConfig: (
      label: 'Cấu Hình Phân Quyền',
      shortLabel: 'Phân quyền',
      title: 'Cấu Hình Phân Quyền',
    ),
    AdminTabIds.auditLogs: (
      label: 'Nhật Ký Hoạt Động',
      shortLabel: 'Nhật ký',
      title: 'Nhật Ký Hoạt Động Hệ Thống',
    ),
  };

  static final List<({RegExp pattern, String replacement})> _roomMetaEn = [
    (pattern: RegExp(r'\bGiường\s+đôi\s+King\b', caseSensitive: false), replacement: 'King Bed'),
    (pattern: RegExp(r'\bGiường\s+đôi\s+Queen\b', caseSensitive: false), replacement: 'Queen Bed'),
    (pattern: RegExp(r'\b2\s*giường\s*đơn\b', caseSensitive: false), replacement: '2 Twin Beds'),
    (pattern: RegExp(r'\b2\s*giường\s*đôi\b', caseSensitive: false), replacement: '2 Double Beds'),
    (pattern: RegExp(r'\b1\s*giường\s*King\b', caseSensitive: false), replacement: '1 King Bed'),
    (pattern: RegExp(r'\b1\s*giường\s*Queen\b', caseSensitive: false), replacement: '1 Queen Bed'),
    (pattern: RegExp(r'\b1\s*giường\s*đôi\b', caseSensitive: false), replacement: '1 Double Bed'),
    (pattern: RegExp(r'\bGiường\s+King\b', caseSensitive: false), replacement: 'King Bed'),
    (pattern: RegExp(r'\bGiường\s+Queen\b', caseSensitive: false), replacement: 'Queen Bed'),
    (pattern: RegExp(r'\bGiường\s+đơn\b', caseSensitive: false), replacement: 'Twin Bed'),
    (pattern: RegExp(r'\bGiường\s+đôi\b', caseSensitive: false), replacement: 'Double Bed'),
    (pattern: RegExp(r'\bHướng\s+biển\s+toàn\s+cảnh\b', caseSensitive: false), replacement: 'Panoramic Ocean View'),
    (pattern: RegExp(r'\bHướng\s+biển\b', caseSensitive: false), replacement: 'Ocean View'),
    (pattern: RegExp(r'\bView\s+biển\b', caseSensitive: false), replacement: 'Ocean View'),
    (pattern: RegExp(r'\bHướng\s+vịnh\s+biển\b', caseSensitive: false), replacement: 'Bay View'),
    (pattern: RegExp(r'\bHướng\s+vịnh\b', caseSensitive: false), replacement: 'Bay View'),
    (pattern: RegExp(r'\bHướng\s+hồ\s+bơi\b', caseSensitive: false), replacement: 'Pool View'),
    (pattern: RegExp(r'\bView\s+hồ\s+bơi\b', caseSensitive: false), replacement: 'Pool View'),
    (pattern: RegExp(r'\bHướng\s+vườn\b', caseSensitive: false), replacement: 'Garden View'),
    (pattern: RegExp(r'\bView\s+vườn\b', caseSensitive: false), replacement: 'Garden View'),
    (pattern: RegExp(r'\bHướng\s+thành\s+phố\b', caseSensitive: false), replacement: 'City View'),
    (pattern: RegExp(r'\bView\s+thành\s+phố\b', caseSensitive: false), replacement: 'City View'),
    (pattern: RegExp(r'\bHướng\s+núi\b', caseSensitive: false), replacement: 'Mountain View'),
    (pattern: RegExp(r'\bToàn\s+cảnh\b', caseSensitive: false), replacement: 'Panoramic'),
    (pattern: RegExp(r'\bBan\s+công\s+riêng\b', caseSensitive: false), replacement: 'Private Balcony'),
    (pattern: RegExp(r'\bHồ\s+bơi\s+riêng\b', caseSensitive: false), replacement: 'Private Pool'),
    (pattern: RegExp(r'\bTầng\s+cao\b', caseSensitive: false), replacement: 'High Floor'),
    (pattern: RegExp(r'\bPhòng\s+gia\s+đình\b', caseSensitive: false), replacement: 'Family Room'),
    (pattern: RegExp(r'\bPhòng\s+', caseSensitive: false), replacement: 'Room '),
    (pattern: RegExp(r'\bBiệt\s+thự\s+', caseSensitive: false), replacement: 'Villa '),
  ];

  static String status(String raw, {bool? isEn}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final key = trimmed.toLowerCase();
    final useEn = isEn ?? AppL10n.isEn;
    if (useEn) return _statusEn[key] ?? trimmed;
    return _statusVi[key] ?? trimmed;
  }

  static String paymentMethod(String method, {bool? isEn}) =>
      status(method, isEn: isEn);

  static String roomType(String raw, {bool? isEn}) {
    final trimmed = raw.trim();
    final useEn = isEn ?? AppL10n.isEn;
    if (!useEn) return trimmed;
    return _roomTypeLabelsEn[trimmed] ?? trimmed;
  }

  static String roomMeta(String raw, {bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    if (!useEn || raw.isEmpty) return raw;
    var out = raw;
    for (final entry in _roomMetaEn) {
      out = out.replaceAll(entry.pattern, entry.replacement);
    }
    return out;
  }

  static String roomDescription(String rawType, {bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    final key = rawType.trim().toLowerCase();
    if (useEn) {
      if (key.contains('villa')) {
        return 'Private architectural sanctuary with a heated pool, expansive sundeck, bespoke butler service, and unobstructed coastal views.';
      }
      if (key.contains('suite')) {
        return 'Separate living lounge, marble soaking tub, curated minibar, and panoramic balcony crafted for extended five-star stays.';
      }
      if (key.contains('superior')) {
        return 'Generously proportioned guestroom balancing warm oak interiors, floor-to-ceiling daylight, and private terrace seating.';
      }
      return 'Refined minimalist sanctuary featuring acoustic insulation, crisp Egyptian cotton linens, and serene contemporary comforts.';
    }
    if (key.contains('villa')) {
      return 'Không gian biệt lập với hồ bơi riêng, sân hiên rộng mở, quản gia tận tâm và tầm nhìn biển ngoạn mục.';
    }
    if (key.contains('suite')) {
      return 'Phòng khách tách biệt, bồn tắm đá cẩm thạch, minibar tuyển chọn và ban công rộng cho kỳ nghỉ 5 sao trọn vẹn.';
    }
    if (key.contains('superior')) {
      return 'Diện tích rộng rãi, hài hòa giữa nội thất gỗ ấm áp, ánh sáng tự nhiên và góc ban công thư giãn.';
    }
    return 'Không gian tối giản tinh tế, cách âm tuyệt đối, bộ ga gối cotton cao cấp và đầy đủ tiện nghi nghỉ dưỡng.';
  }

  static List<String> roomAmenities(String rawType, {bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    final key = rawType.trim().toLowerCase();
    if (useEn) {
      final base = [
        'High-speed Wi-Fi',
        'Smart TV 55"',
        'Nespresso machine',
        'Rain shower',
        '24/7 Room Service',
      ];
      if (key.contains('villa')) {
        return ['Private heated pool', 'Dedicated butler', ...base, 'Wine cellar'];
      }
      if (key.contains('suite')) {
        return ['Private lounge', 'Soaking bathtub', ...base];
      }
      if (key.contains('superior')) {
        return ['Ocean-facing balcony', ...base];
      }
      return base;
    }
    final base = [
      'Wi-Fi tốc độ cao',
      'Smart TV 55"',
      'Máy pha cà phê Nespresso',
      'Vòi sen mưa',
      'Phục vụ phòng 24/7',
    ];
    if (key.contains('villa')) {
      return ['Hồ bơi nước ấm riêng', 'Quản gia riêng', ...base, 'Tủ rượu vang'];
    }
    if (key.contains('suite')) {
      return ['Phòng khách riêng', 'Bồn tắm nằm', ...base];
    }
    if (key.contains('superior')) {
      return ['Ban công thoáng rộng', ...base];
    }
    return base;
  }

  static String addon(String key, {bool? isEn}) {
    final trimmed = key.trim();
    final useEn = isEn ?? AppL10n.isEn;
    if (!useEn) return trimmed;
    return _addonLabelsEn[trimmed] ?? trimmed;
  }

  static String transactionType(String raw, {bool? isEn}) {
    final trimmed = raw.trim();
    final useEn = isEn ?? AppL10n.isEn;
    if (!useEn || trimmed.isEmpty) return trimmed;
    if (_txTypeLabelsEn.containsKey(trimmed)) return _txTypeLabelsEn[trimmed]!;
    if (trimmed.startsWith('Đặt cọc')) {
      return trimmed.replaceFirst('Đặt cọc', 'Deposit');
    }
    if (trimmed.startsWith('Thu tiền phòng')) {
      return trimmed.replaceFirst('Thu tiền phòng', 'Room payment');
    }
    if (trimmed.startsWith('Thu tiền cọc')) {
      return trimmed.replaceFirst('Thu tiền cọc', 'Deposit payment');
    }
    if (trimmed.startsWith('Thanh toán')) {
      return trimmed.replaceFirst('Thanh toán', 'Payment');
    }
    if (trimmed.startsWith('Hoàn tiền')) {
      return trimmed.replaceFirst('Hoàn tiền', 'Refund');
    }
    if (trimmed.startsWith('Hoàn cọc')) {
      return trimmed.replaceFirst('Hoàn cọc', 'Deposit refund');
    }
    if (trimmed.startsWith('Phụ thu')) {
      return trimmed.replaceFirst('Phụ thu', 'Surcharge');
    }
    return trimmed;
  }

  static String roleName(String? roleIdOrName, {bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    final raw = (roleIdOrName ?? '').trim();
    if (raw.isEmpty) return useEn ? 'Staff' : 'Nhân sự';

    final mappedFromVi = _viRoleNameToId[raw.toLowerCase()];
    final canonicalId = mappedFromVi ?? RbacHelper.normalizeRoleId(raw);
    if (useEn) {
      if (_roleLabelsEn.containsKey(canonicalId)) {
        return _roleLabelsEn[canonicalId]!;
      }
      if (raw.toUpperCase().startsWith('ROLE_')) {
        return raw
            .substring(5)
            .replaceAll('_', ' ')
            .toLowerCase()
            .split(' ')
            .where((w) => w.isNotEmpty)
            .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
            .join(' ');
      }
      return raw;
    }

    // Vietnamese UI keeps backend-provided display names untouched; only raw
    // `ROLE_*` identifiers are mapped to friendly labels.
    if (raw.toUpperCase().startsWith('ROLE_') &&
        _roleLabelsVi.containsKey(canonicalId)) {
      return _roleLabelsVi[canonicalId]!;
    }
    return raw;
  }

  static String gender(String? raw, {bool? isEn}) {
    final trimmed = (raw ?? '').trim();
    final useEn = isEn ?? AppL10n.isEn;
    if (!useEn) return trimmed;
    return _genderEn[trimmed] ?? trimmed;
  }

  static String preferredChannel(String? channel, {bool? isEn}) {
    final key = (channel ?? '').trim().toUpperCase();
    final useEn = isEn ?? AppL10n.isEn;
    if (useEn) return _channelEn[key] ?? (channel ?? '');
    return switch (key) {
      'PHONE' => 'Điện thoại',
      'ZALO' => 'Zalo',
      'EMAIL' => 'Email',
      _ => channel ?? '',
    };
  }

  static String preferenceTag(String tag, {bool? isEn}) {
    final trimmed = tag.trim();
    final useEn = isEn ?? AppL10n.isEn;
    if (!useEn) return trimmed;
    return _preferenceEn[trimmed] ?? trimmed;
  }

  static ({String label, String shortLabel, List<String> perks})? tierEnCopy(
    String code,
  ) =>
      _tierEn[code.trim().toUpperCase()];

  static String customerFlagLabel(String code, String fallback, {bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    if (!useEn) return fallback;
    return _flagEn[code.trim().toUpperCase()] ?? fallback;
  }

  static String noteCategoryLabel(String code, String fallback, {bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    if (!useEn) return fallback;
    return _noteCategoryEn[code.trim().toUpperCase()] ?? fallback;
  }

  static String sagaStatus(String raw, {bool? isEn}) => status(raw, isEn: isEn);

  static String sagaType(String raw, {bool? isEn}) {
    final key = raw.trim().toUpperCase();
    final useEn = isEn ?? AppL10n.isEn;
    if (useEn) return _sagaTypeEn[key] ?? raw;
    return switch (key) {
      'CREATE_BOOKING' => 'Tạo đơn đặt phòng',
      'CONFIRM_PAYMENT' => 'Xác nhận thanh toán',
      'CANCEL_BOOKING' => 'Hủy đơn đặt phòng',
      'EXPIRE_HOLD' => 'Hết hạn giữ chỗ',
      'CHANGE_ROOM' => 'Đổi phòng lưu trú',
      _ => raw,
    };
  }

  static String sagaStepAction(String raw, {bool? isEn}) {
    final key = raw.trim().toUpperCase();
    final useEn = isEn ?? AppL10n.isEn;
    if (useEn) return _sagaStepActionEn[key] ?? raw;
    return switch (key) {
      'FORWARD' => 'Thực thi',
      'COMPENSATE' => 'Hoàn tác',
      _ => raw,
    };
  }

  static String adminTabLabel(String tabId, {bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    return (useEn ? _adminTabEn[tabId]?.label : _adminTabVi[tabId]?.label) ??
        tabId;
  }

  static String adminTabShortLabel(String tabId, {bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    return (useEn
            ? _adminTabEn[tabId]?.shortLabel
            : _adminTabVi[tabId]?.shortLabel) ??
        tabId;
  }

  static String adminTabTitle(String tabId, {bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    return (useEn ? _adminTabEn[tabId]?.title : _adminTabVi[tabId]?.title) ??
        tabId;
  }

  static String auditActionLabel(String? action, {bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    final raw = (action ?? '').trim();
    if (raw.isEmpty) return useEn ? 'System action' : 'Thao tác hệ thống';
    final upper = raw.toUpperCase();
    if (useEn && _auditActionLabelsEn.containsKey(upper)) {
      return _auditActionLabelsEn[upper]!;
    }
    if (!useEn && _auditActionLabelsVi.containsKey(upper)) {
      return _auditActionLabelsVi[upper]!;
    }
    final words = raw.replaceAll('_', ' ').toLowerCase();
    return words.isEmpty
        ? raw
        : '${words[0].toUpperCase()}${words.substring(1)}';
  }

  static String sanitizeEntityIdForDisplay(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty || _mongoObjectIdRegex.hasMatch(trimmed)) {
      return '';
    }
    return trimmed;
  }

  static String sanitizeTechnicalCopy(String? text, {bool? isEn}) {
    if (text == null || text.isEmpty) return '';
    final useEn = isEn ?? AppL10n.isEn;
    var result = text.replaceAllMapped(_roleTokenRegex, (match) {
      final token = match.group(0) ?? '';
      return roleName(token, isEn: useEn);
    });
    result = result.replaceAll(_parenObjectIdRegex, '');
    result = result.replaceAll(_standaloneObjectIdRegex, '');
    result = result
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .replaceAllMapped(RegExp(r'\s+([,.;:!?])'), (m) => m.group(1) ?? '')
        .trim();
    return result;
  }

  static String customerGreeting(UserModel user, {bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    if (useEn) {
      return user.isReturningLogin
          ? 'Welcome back, ${user.displayName}'
          : 'Hello, ${user.displayName}';
    }
    return user.isReturningLogin
        ? 'Chào mừng trở lại, ${user.displayName}'
        : 'Xin chào, ${user.displayName}';
  }

  static List<PermissionGroup> permissionGroups({bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    if (!useEn) return kPermissionGroups;
    return kPermissionGroupsEn;
  }
}
