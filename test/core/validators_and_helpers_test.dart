import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/utils/avatar_helper.dart';
import 'package:hotel_mobile_app/core/utils/form_validators.dart';
import 'package:hotel_mobile_app/core/utils/vietqr_helper.dart';

void main() {
  group('FormValidators', () {
    test('rejects invalid email/phone/cccd and accepts valid VN values', () {
      expect(FormValidators.validateEmail('a@b'), isNotNull);
      expect(FormValidators.validateEmail('qa@test.vn'), isNull);
      expect(FormValidators.validateEmail('user@sub.domain.co.uk'), isNull);

      expect(FormValidators.validateVnPhone('09abc12345'), isNotNull);
      expect(FormValidators.validateVnPhone('123'), isNotNull);
      expect(FormValidators.validateVnPhone('09123456789012345678'), isNotNull);
      expect(FormValidators.validateVnPhone('0912345678'), isNull);
      expect(FormValidators.validateVnPhone('+84912345678'), isNull);
      expect(FormValidators.validateVnPhone('', required: false), isNull);

      expect(FormValidators.validateCccd('12345'), isNotNull);
      expect(FormValidators.validateCccd('abc123456789'), isNotNull);
      expect(FormValidators.validateCccd('123456789'), isNull);
      expect(FormValidators.validateCccd('079095001234'), isNull);
      expect(FormValidators.validateCccd('', required: false), isNull);
    });
  });

  group('AvatarHelper', () {
    test('skips bracketed tags and parentheses when computing initials', () {
      expect(AvatarHelper.getAvatarInitial('[VIP] Minh Anh'), 'M');
      expect(AvatarHelper.getAvatarInitial('(SysAdmin) Hệ Thống'), 'H');
      expect(AvatarHelper.getAvatarInitial('Hệ Thống Quản Trị (SysAdmin)'), 'H');
      expect(AvatarHelper.getAvatarInitial(''), 'K');
      expect(AvatarHelper.getAvatarInitial('   ', fallback: 'Q'), 'Q');
    });
  });

  group('VietQrHelper.normalizeContent', () {
    test('removes hyphens and special symbols matching addInfo', () {
      expect(
        VietQrHelper.normalizeContent('DAT COC BK-8B0DE834'),
        'DAT COC BK8B0DE834',
      );
      expect(
        VietQrHelper.normalizeContent('  QUYET  TOAN BK-101!  '),
        'QUYET TOAN BK101',
      );
    });
  });
}
