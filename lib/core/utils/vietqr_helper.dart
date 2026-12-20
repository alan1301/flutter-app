import 'package:hotel_mobile_app/core/constants/bank_config.dart';

/// VietQR image URL generator matching `TransactionModel.js`.
abstract final class VietQrHelper {
  /// Normalizes transfer content identically to the `addInfo` encoded in VietQR URLs.
  static String normalizeContent(String content) {
    return content
        .replaceAll(RegExp(r'[^a-zA-Z0-9 ]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Generates a VietQR transfer image URL using [BankConfig] defaults.
  static String generateVietQrUrl({
    required num amount,
    required String content,
    String bankId = BankConfig.bankId,
    String accountNo = BankConfig.accountNo,
    String accountName = BankConfig.accountName,
    String template = BankConfig.template,
  }) {
    final safeAmount = amount < 0 ? 0 : amount.round();
    final cleanContent = normalizeContent(content);
    final encodedContent = Uri.encodeComponent(cleanContent);
    final encodedAccountName = Uri.encodeComponent(accountName);
    return '${BankConfig.vietQrBaseUrl}/$bankId-$accountNo-$template.png'
        '?amount=$safeAmount&addInfo=$encodedContent&accountName=$encodedAccountName';
  }
}
