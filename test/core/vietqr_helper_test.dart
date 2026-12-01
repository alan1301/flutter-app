import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/utils/vietqr_helper.dart';

void main() {
  group('VietQrHelper.generateVietQrUrl', () {
    test('builds URL using MB BankConfig defaults and sanitizes content', () {
      final url = VietQrHelper.generateVietQrUrl(
        amount: 1500000,
        content: r'COC BK-1082 @#$!',
      );

      expect(
        url,
        'https://img.vietqr.io/image/MB-098888899-compact2.png'
        '?amount=1500000'
        '&addInfo=COC%20BK1082%20'
        '&accountName=GRAND%20HOTEL%20AND%20RESORTS',
      );
    });

    test('clamps negative amount to 0 and rounds decimals', () {
      final negativeUrl = VietQrHelper.generateVietQrUrl(
        amount: -500,
        content: 'TEST',
      );
      final decimalUrl = VietQrHelper.generateVietQrUrl(
        amount: 250000.6,
        content: 'THANH TOAN 101',
      );

      expect(negativeUrl, contains('amount=0'));
      expect(decimalUrl, contains('amount=250001'));
      expect(decimalUrl, contains('addInfo=THANH%20TOAN%20101'));
    });
  });
}
