/// Single permission definition in the RBAC permission matrix.
class PermissionItem {
  const PermissionItem({
    required this.key,
    required this.label,
    required this.description,
  });

  final String key;
  final String label;
  final String description;
}

/// Logical group of RBAC permissions shown in the permissions matrix.
class PermissionGroup {
  const PermissionGroup({
    required this.groupName,
    required this.permissions,
  });

  final String groupName;
  final List<PermissionItem> permissions;
}

/// All 17 permission keys used for role-based access control.
abstract final class PermissionKeys {
  static const String viewKpi = 'view_kpi';
  static const String viewRevenue = 'view_revenue';
  static const String manageRooms = 'manage_rooms';
  static const String roomCheckinCheckout = 'room_checkin_checkout';
  static const String roomCleaning = 'room_cleaning';
  static const String manageBookings = 'manage_bookings';
  static const String createBooking = 'create_booking';
  static const String cancelBooking = 'cancel_booking';
  static const String manageFinances = 'manage_finances';
  static const String viewStaff = 'view_staff';
  static const String manageStaff = 'manage_staff';
  static const String configPermissions = 'config_permissions';
  static const String systemReset = 'system_reset';
  static const String viewCustomers = 'view_customers';
  static const String manageCustomerNotes = 'manage_customer_notes';
  static const String manageCustomers = 'manage_customers';
  static const String manageCustomerTier = 'manage_customer_tier';

  static const List<String> all = [
    viewKpi,
    viewRevenue,
    manageRooms,
    roomCheckinCheckout,
    roomCleaning,
    manageBookings,
    createBooking,
    cancelBooking,
    manageFinances,
    viewStaff,
    manageStaff,
    configPermissions,
    systemReset,
    viewCustomers,
    manageCustomerNotes,
    manageCustomers,
    manageCustomerTier,
  ];
}

/// Canonical admin navigation tab identifiers.
abstract final class AdminTabIds {
  static const String dashboard = 'dashboard';
  static const String roomsManagement = 'rooms-management';
  static const String bookingsManagement = 'bookings-management';
  static const String customersManagement = 'customers-management';
  static const String sagaMonitor = 'saga-monitor';
  static const String financialLedger = 'financial-ledger';
  static const String usersManagement = 'users-management';
  static const String permissionsConfig = 'permissions-config';

  static const List<String> all = [
    dashboard,
    roomsManagement,
    bookingsManagement,
    customersManagement,
    sagaMonitor,
    financialLedger,
    usersManagement,
    permissionsConfig,
  ];
}

/// The 7 permission groups encompassing all 17 RBAC permissions.
const List<PermissionGroup> kPermissionGroups = [
  PermissionGroup(
    groupName: '1. Thống Kê & Báo Cáo',
    permissions: [
      PermissionItem(
        key: PermissionKeys.viewKpi,
        label: 'Xem bảng tổng quan KPI khách sạn',
        description: 'Xem số phòng trống, đang thuê, tỷ lệ lấp đầy',
      ),
      PermissionItem(
        key: PermissionKeys.viewRevenue,
        label: 'Xem báo cáo doanh thu & sổ quỹ tiền tệ',
        description: 'Xem tổng tiền tích lũy và dòng tiền thu chi',
      ),
    ],
  ),
  PermissionGroup(
    groupName: '2. Quản Lý Phòng Nghỉ',
    permissions: [
      PermissionItem(
        key: PermissionKeys.manageRooms,
        label: 'Thêm / Sửa thông tin danh mục phòng',
        description: 'Tạo phòng mới, đổi giá phòng',
      ),
      PermissionItem(
        key: PermissionKeys.roomCheckinCheckout,
        label: 'Thực hiện Check-in & Trả phòng (Bill)',
        description: 'Giao nhận chìa khóa và xuất hóa đơn',
      ),
      PermissionItem(
        key: PermissionKeys.roomCleaning,
        label: 'Cập nhật trạng thái buồng phòng dọn dẹp',
        description: 'Đổi trạng thái phòng đang dọn sang sẵn sàng',
      ),
    ],
  ),
  PermissionGroup(
    groupName: '3. Quản Lý Đặt Phòng & Tiền Cọc',
    permissions: [
      PermissionItem(
        key: PermissionKeys.manageBookings,
        label: 'Xem danh sách tất cả đơn đặt phòng & CCCD',
        description: 'Xem thông tin khách, tiền cọc và kiểm tra ảnh CCCD',
      ),
      PermissionItem(
        key: PermissionKeys.createBooking,
        label: 'Tạo đơn đặt phòng trực tiếp (Walk-in)',
        description: 'Lập đơn đặt mới cho khách đến nhận phòng ngay',
      ),
      PermissionItem(
        key: PermissionKeys.cancelBooking,
        label: 'Hủy bỏ đơn đặt phòng của khách',
        description: 'Hủy đơn và hoàn cọc/hủy phòng',
      ),
    ],
  ),
  PermissionGroup(
    groupName: '4. Thu Ngân & Sổ Quỹ Tiền Tệ',
    permissions: [
      PermissionItem(
        key: PermissionKeys.manageFinances,
        label: 'Quản lý thu ngân & ghi nhận giao dịch',
        description: 'Xem nhật ký thu tiền, thu tiền cọc và tiền mặt',
      ),
    ],
  ),
  PermissionGroup(
    groupName: '5. Quản Lý Nhân Sự & Phân Quyền',
    permissions: [
      PermissionItem(
        key: PermissionKeys.viewStaff,
        label: 'Xem danh sách tài khoản nhân sự',
        description: 'Xem danh sách nhân viên nội bộ',
      ),
      PermissionItem(
        key: PermissionKeys.manageStaff,
        label: 'Thêm, sửa, khóa tài khoản nhân viên',
        description: 'Gán vai trò và quản lý tài khoản nhân viên',
      ),
      PermissionItem(
        key: PermissionKeys.configPermissions,
        label: 'Cấu hình chi tiết ma trận quyền hạn',
        description: 'Bật/tắt các quyền của từng vai trò',
      ),
    ],
  ),
  PermissionGroup(
    groupName: '6. Quản Trị Hệ Thống',
    permissions: [
      PermissionItem(
        key: PermissionKeys.systemReset,
        label: 'Khôi phục dữ liệu gốc hệ thống',
        description: 'Reset dữ liệu mẫu của khách sạn',
      ),
    ],
  ),
  PermissionGroup(
    groupName: '7. Quản Lý Khách Hàng & CSKH',
    permissions: [
      PermissionItem(
        key: PermissionKeys.viewCustomers,
        label: 'Xem danh sách & thông tin khách hàng',
        description: 'Xem lịch sử lưu trú, hạng khách và sở thích CSKH',
      ),
      PermissionItem(
        key: PermissionKeys.manageCustomerNotes,
        label: 'Thêm ghi chú CSKH & cập nhật sở thích',
        description: 'Ghi chú theo ca, kênh liên hệ ưu tiên và thông tin VAT',
      ),
      PermissionItem(
        key: PermissionKeys.manageCustomers,
        label: 'Gắn cờ lưu ý khách hàng & xóa ghi chú',
        description: 'Đánh dấu Ưu tiên CSKH / Cần lưu ý và xóa ghi chú',
      ),
      PermissionItem(
        key: PermissionKeys.manageCustomerTier,
        label: 'Điều chỉnh hạng thành viên thủ công',
        description: 'Chỉ Admin / Giám đốc được đổi hạng hoặc đặt lại tự động',
      ),
    ],
  ),
];

/// English definitions for the same 7 permission groups and 17 RBAC keys.
const List<PermissionGroup> kPermissionGroupsEn = [
  PermissionGroup(
    groupName: '1. Analytics & Reports',
    permissions: [
      PermissionItem(
        key: PermissionKeys.viewKpi,
        label: 'View hotel KPI dashboard',
        description: 'See available rooms, occupancy, and key metrics',
      ),
      PermissionItem(
        key: PermissionKeys.viewRevenue,
        label: 'View revenue & financial reports',
        description: 'See cumulative revenue and cashflow summaries',
      ),
    ],
  ),
  PermissionGroup(
    groupName: '2. Room Operations',
    permissions: [
      PermissionItem(
        key: PermissionKeys.manageRooms,
        label: 'Add / Edit room inventory',
        description: 'Create new rooms and update nightly rates',
      ),
      PermissionItem(
        key: PermissionKeys.roomCheckinCheckout,
        label: 'Check-in & Check-out (Billing)',
        description: 'Hand over keys and settle guest folios',
      ),
      PermissionItem(
        key: PermissionKeys.roomCleaning,
        label: 'Update housekeeping status',
        description: 'Mark cleaning rooms as ready for check-in',
      ),
    ],
  ),
  PermissionGroup(
    groupName: '3. Bookings & Deposits',
    permissions: [
      PermissionItem(
        key: PermissionKeys.manageBookings,
        label: 'View all bookings & guest IDs',
        description: 'Inspect guest profiles, deposits, and ID photos',
      ),
      PermissionItem(
        key: PermissionKeys.createBooking,
        label: 'Create walk-in bookings',
        description: 'Register direct front-desk reservations',
      ),
      PermissionItem(
        key: PermissionKeys.cancelBooking,
        label: 'Cancel guest bookings',
        description: 'Cancel bookings and release room holds',
      ),
    ],
  ),
  PermissionGroup(
    groupName: '4. Cashier & Financial Ledger',
    permissions: [
      PermissionItem(
        key: PermissionKeys.manageFinances,
        label: 'Manage cashier & record transactions',
        description: 'View payment logs, collect deposits, and record cash',
      ),
    ],
  ),
  PermissionGroup(
    groupName: '5. Staff & Access Control',
    permissions: [
      PermissionItem(
        key: PermissionKeys.viewStaff,
        label: 'View staff directory',
        description: 'Inspect internal employee accounts',
      ),
      PermissionItem(
        key: PermissionKeys.manageStaff,
        label: 'Add, edit, and lock staff accounts',
        description: 'Assign roles and manage employee status',
      ),
      PermissionItem(
        key: PermissionKeys.configPermissions,
        label: 'Configure permission matrix',
        description: 'Enable or disable permissions per role',
      ),
    ],
  ),
  PermissionGroup(
    groupName: '6. System Administration',
    permissions: [
      PermissionItem(
        key: PermissionKeys.systemReset,
        label: 'Reset system demo data',
        description: 'Restore default sample hotel data',
      ),
    ],
  ),
  PermissionGroup(
    groupName: '7. Customers & CRM',
    permissions: [
      PermissionItem(
        key: PermissionKeys.viewCustomers,
        label: 'View customers & profiles',
        description: 'See stay history, loyalty tiers, and preferences',
      ),
      PermissionItem(
        key: PermissionKeys.manageCustomerNotes,
        label: 'Add CRM notes & update preferences',
        description: 'Shift handover notes, preferred channels, and VAT info',
      ),
      PermissionItem(
        key: PermissionKeys.manageCustomers,
        label: 'Set attention flags & delete notes',
        description: 'Flag Priority Care / Watchlist and remove notes',
      ),
      PermissionItem(
        key: PermissionKeys.manageCustomerTier,
        label: 'Override loyalty tier manually',
        description: 'Admin / Director only: change tier or restore auto mode',
      ),
    ],
  ),
];
