/// VietQR bank transfer configuration matching `TransactionModel.js`.
abstract final class BankConfig {
  static const String bankId = 'MB';
  static const String accountNo = '098888899';
  static const String accountName = 'GRAND HOTEL AND RESORTS';
  static const String template = 'compact2';
  static const String vietQrBaseUrl = 'https://img.vietqr.io/image';
}
