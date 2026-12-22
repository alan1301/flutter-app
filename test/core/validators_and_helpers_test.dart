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
      expect(FormValidators.validateVnPhone('091234567'), isNotNull);
      expect(FormValidators.validateVnPhone('09123456789'), isNotNull);
      expect(FormValidators.validateVnPhone('1234567890'), isNotNull);
      expect(FormValidators.validateVnPhone('0000000000'), isNotNull);
      expect(FormValidators.validateVnPhone('09123456789012345678'), isNotNull);
      expect(FormValidators.validateVnPhone('+84912345678'), isNotNull);
      expect(FormValidators.validateVnPhone('+84 1234567890'), isNotNull);
      expect(FormValidators.validateVnPhone('+84 098761234'), isNotNull);
      expect(FormValidators.validateVnPhone('+1 123456789'), isNotNull);
      expect(FormValidators.validateVnPhone('+1 0000000000'), isNotNull);
      expect(FormValidators.validateVnPhone('+84 0987612345'), isNull);
      expect(FormValidators.validateVnPhone('+1 4155552671'), isNull);
      expect(FormValidators.validateVnPhone('+1 0987612345'), isNull);
      expect(FormValidators.validateVnPhone('0987612345'), isNull);
      expect(FormValidators.validateVnPhone('0381234567'), isNull);
      expect(
        FormValidators.validateVnPhone('4155552671', countryCode: '+1'),
        isNull,
      );
      expect(
        FormValidators.validateVnPhone('4155552671', countryCode: '+84'),
        isNotNull,
      );
      expect(FormValidators.validateVnPhone('', required: false), isNull);

      expect(
        FormValidators.splitPhoneNumber('+1 4155552671'),
        (countryCode: '+1', localNumber: '4155552671'),
      );
      expect(
        FormValidators.splitPhoneNumber('0987612345'),
        (countryCode: '+84', localNumber: '0987612345'),
      );
      expect(
        FormValidators.composePhoneNumber('+84', '0987612345'),
        '+84 0987612345',
      );
      expect(FormValidators.composePhoneNumber('+84', ''), '');

      expect(kCountryPhoneCodes.length, greaterThanOrEqualTo(140));
      expect(getCountryFlagEmoji('VN'), '🇻🇳');
      expect(getCountryFlagEmoji('US'), '🇺🇸');
      expect(
        kCountryPhoneCodes.every((c) => RegExp(r'^\+[1-9]\d{0,3}$').hasMatch(c.code)),
        isTrue,
      );
      expect(filterCountryPhoneCodes('viet nam').first.iso, 'VN');
      expect(
        filterCountryPhoneCodes('han quoc').any((c) => c.iso == 'KR'),
        isTrue,
      );
      expect(
        filterCountryPhoneCodes('+81').any((c) => c.iso == 'JP'),
        isTrue,
      );
      expect(findCountryByDialCode('+1', preferredIso: 'CA').iso, 'CA');

      expect(FormValidators.validateEmail('a..b@example.com'), isNotNull);
      expect(FormValidators.validateEmail('admin@test.local'), isNull);

      expect(FormValidators.validateCccd('12345'), isNotNull);
      expect(FormValidators.validateCccd('abc123456789'), isNotNull);
      expect(FormValidators.validateCccd('123456789'), isNull);
      expect(FormValidators.validateCccd('079095001234'), isNull);
      expect(FormValidators.validateCccd('', required: false), isNull);
    });

    test('validates extended CRUD fields consistently', () {
      expect(FormValidators.validateHumanName('12345'), isNotNull);
      expect(FormValidators.validateHumanName('A'), isNotNull);
      expect(FormValidators.validateHumanName('Nguyễn Văn A'), isNull);

      expect(FormValidators.validateUsername('ab'), isNotNull);
      expect(FormValidators.validateUsername('nguyễn văn'), isNotNull);
      expect(FormValidators.validateUsername('staff_01.vn'), isNull);

      expect(FormValidators.validatePassword('        '), isNotNull);
      expect(FormValidators.validatePassword('1234567'), isNotNull);
      expect(FormValidators.validatePassword('secret123'), isNull);

      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final tomorrowIso =
          '${tomorrow.year.toString().padLeft(4, '0')}-${tomorrow.month.toString().padLeft(2, '0')}-${tomorrow.day.toString().padLeft(2, '0')}';
      expect(FormValidators.validateDob(tomorrowIso), isNotNull);
      expect(FormValidators.validateDob('2020-01-01'), isNotNull);
      expect(FormValidators.validateDob('1899-12-31'), isNotNull);
      expect(FormValidators.validateDob('1995-05-10'), isNull);

      expect(
        FormValidators.validateCccdDate('1990-01-01', dobText: '1995-05-10'),
        isNotNull,
      );
      expect(FormValidators.validateCccdDate(tomorrowIso), isNotNull);
      expect(
        FormValidators.validateCccdDate('2021-05-10', dobText: '1995-05-10'),
        isNull,
      );

      expect(FormValidators.validateTaxCode('12345'), isNotNull);
      expect(FormValidators.validateTaxCode('0123456789'), isNull);
      expect(FormValidators.validateTaxCode('0123456789-001'), isNull);
      expect(FormValidators.validateTaxCode('', required: false), isNull);

      expect(FormValidators.validatePositiveVnd('0'), isNotNull);
      expect(FormValidators.validatePositiveVnd('100.5'), isNotNull);
      expect(
        FormValidators.validatePositiveVnd('2000000000', max: 1000000000),
        isNotNull,
      );
      expect(
        FormValidators.validatePositiveVnd('1500000', max: 1000000000),
        isNull,
      );

      expect(FormValidators.validateIntRange('0', min: 1, max: 50), isNotNull);
      expect(FormValidators.validateIntRange('51', min: 1, max: 50), isNotNull);
      expect(FormValidators.validateIntRange('4', min: 1, max: 50), isNull);

      expect(FormValidators.validateRoomId(''), isNotNull);
      expect(FormValidators.validateRoomId('Phòng 101'), isNotNull);
      expect(FormValidators.validateRoomId('VIP-101_A'), isNull);

      expect(
        FormValidators.validateHttpOrDataImageUrl('javascript:alert(1)'),
        isNotNull,
      );
      expect(
        FormValidators.validateHttpOrDataImageUrl(
          'data:image/svg+xml;base64,PHN2Zz4=',
        ),
        isNotNull,
      );
      expect(
        FormValidators.validateHttpOrDataImageUrl('https://cdn.example.com/a.jpg'),
        isNull,
      );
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
