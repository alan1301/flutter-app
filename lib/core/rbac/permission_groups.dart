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

/// Logical group of permissions matching `PERMISSION_GROUPS` in `UserModel.js`.
class PermissionGroup {
  const PermissionGroup({
    required this.groupName,
    required this.permissions,
  });

  final String groupName;
  final List<PermissionItem> permissions;
}

/// All 13 permission keys defined in `project_fe/src/models/UserModel.js`.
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
  ];
}

/// Canonical admin navigation tab identifiers matching `AdminSidebarView.jsx`.
abstract final class AdminTabIds {
  static const String dashboard = 'dashboard';
  static const String roomsManagement = 'rooms-management';
  static const String bookingsManagement = 'bookings-management';
  static const String sagaMonitor = 'saga-monitor';
  static const String financialLedger = 'financial-ledger';
  static const String usersManagement = 'users-management';
  static const String permissionsConfig = 'permissions-config';

  static const List<String> all = [
    dashboard,
    roomsManagement,
    bookingsManagement,
    sagaMonitor,
    financialLedger,
    usersManagement,
    permissionsConfig,
  ];
}

/// 6 permission groups / 13 permissions matching `project_fe/src/models/UserModel.js`.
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
];
