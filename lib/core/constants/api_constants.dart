/// API base URLs, timeouts, and endpoint paths matching the Spring Boot backend.
abstract final class ApiConstants {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:2402/api',
  );
  static const String sseNotificationsUrl = '$baseUrl$publicNotificationsStream';

  // Request timeouts
  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 20);

  // Auth endpoints
  static const String authLogin = '/auth/login';
  static const String authRegister = '/auth/register';
  static const String authMe = '/auth/me';
  static const String authProfile = '/auth/profile';

  // Public and operations endpoints
  static const String publicRooms = '/public/rooms';
  static const String publicRoomsAvailability = '/public/rooms/availability';
  static String publicRoomCalendar(String id) =>
      '/public/rooms/${Uri.encodeComponent(id)}/calendar';
  static String publicRoomById(String id) =>
      '/public/rooms/${Uri.encodeComponent(id)}';

  static const String publicBookings = '/public/bookings';
  static String publicBookingConfirmPayment(String id) =>
      '/public/bookings/${Uri.encodeComponent(id)}/confirm-payment';
  static String publicBookingStatus(String id) =>
      '/public/bookings/${Uri.encodeComponent(id)}/status';

  static const String publicSagas = '/public/sagas';

  static const String publicTransactions = '/public/transactions';
  static const String publicTransactionsSummary = '/public/transactions/summary';
  static const String publicTransactionsPaged = '/public/transactions/paged';
  static String publicTransactionConfirm(String id) =>
      '/public/transactions/${Uri.encodeComponent(id)}/confirm';

  static const String publicRoles = '/public/roles';
  static String publicRoleById(String id) =>
      '/public/roles/${Uri.encodeComponent(id)}';

  static const String publicStaff = '/public/staff';
  static String publicStaffToggleStatus(String id) =>
      '/public/staff/${Uri.encodeComponent(id)}/toggle-status';
  static String publicStaffById(String id) =>
      '/public/staff/${Uri.encodeComponent(id)}';

  static const String publicNotificationsStream = '/public/notifications/stream';
}
