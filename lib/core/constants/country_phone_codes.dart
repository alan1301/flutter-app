/// Country calling code entry synchronized with Web FE and Backend validation.
class CountryPhoneCode {
  const CountryPhoneCode({
    required this.code,
    required this.iso,
    required this.nameVi,
    required this.nameEn,
  });

  final String code;
  final String iso;
  final String nameVi;
  final String nameEn;

  String get flag => getCountryFlagEmoji(iso);
}

const String kDefaultPhoneCountryCode = '+84';
const String kDefaultPhoneCountryIso = 'VN';
const List<String> kPopularCountryIsos = [
  'VN',
  'US',
  'GB',
  'JP',
  'KR',
  'SG',
  'AU',
  'CN',
];

const List<CountryPhoneCode> kCountryPhoneCodes = [
  CountryPhoneCode(code: '+84', iso: 'VN', nameVi: 'Việt Nam', nameEn: 'Vietnam'),
  CountryPhoneCode(code: '+1', iso: 'US', nameVi: 'Hoa Kỳ', nameEn: 'United States'),
  CountryPhoneCode(code: '+44', iso: 'GB', nameVi: 'Vương quốc Anh', nameEn: 'United Kingdom'),
  CountryPhoneCode(code: '+81', iso: 'JP', nameVi: 'Nhật Bản', nameEn: 'Japan'),
  CountryPhoneCode(code: '+82', iso: 'KR', nameVi: 'Hàn Quốc', nameEn: 'South Korea'),
  CountryPhoneCode(code: '+65', iso: 'SG', nameVi: 'Singapore', nameEn: 'Singapore'),
  CountryPhoneCode(code: '+61', iso: 'AU', nameVi: 'Úc', nameEn: 'Australia'),
  CountryPhoneCode(code: '+86', iso: 'CN', nameVi: 'Trung Quốc', nameEn: 'China'),
  CountryPhoneCode(code: '+93', iso: 'AF', nameVi: 'Afghanistan', nameEn: 'Afghanistan'),
  CountryPhoneCode(code: '+355', iso: 'AL', nameVi: 'Albania', nameEn: 'Albania'),
  CountryPhoneCode(code: '+213', iso: 'DZ', nameVi: 'Algeria', nameEn: 'Algeria'),
  CountryPhoneCode(code: '+376', iso: 'AD', nameVi: 'Andorra', nameEn: 'Andorra'),
  CountryPhoneCode(code: '+244', iso: 'AO', nameVi: 'Angola', nameEn: 'Angola'),
  CountryPhoneCode(code: '+54', iso: 'AR', nameVi: 'Argentina', nameEn: 'Argentina'),
  CountryPhoneCode(code: '+374', iso: 'AM', nameVi: 'Armenia', nameEn: 'Armenia'),
  CountryPhoneCode(code: '+43', iso: 'AT', nameVi: 'Áo', nameEn: 'Austria'),
  CountryPhoneCode(code: '+994', iso: 'AZ', nameVi: 'Azerbaijan', nameEn: 'Azerbaijan'),
  CountryPhoneCode(code: '+973', iso: 'BH', nameVi: 'Bahrain', nameEn: 'Bahrain'),
  CountryPhoneCode(code: '+880', iso: 'BD', nameVi: 'Bangladesh', nameEn: 'Bangladesh'),
  CountryPhoneCode(code: '+375', iso: 'BY', nameVi: 'Belarus', nameEn: 'Belarus'),
  CountryPhoneCode(code: '+32', iso: 'BE', nameVi: 'Bỉ', nameEn: 'Belgium'),
  CountryPhoneCode(code: '+501', iso: 'BZ', nameVi: 'Belize', nameEn: 'Belize'),
  CountryPhoneCode(code: '+229', iso: 'BJ', nameVi: 'Benin', nameEn: 'Benin'),
  CountryPhoneCode(code: '+975', iso: 'BT', nameVi: 'Bhutan', nameEn: 'Bhutan'),
  CountryPhoneCode(code: '+591', iso: 'BO', nameVi: 'Bolivia', nameEn: 'Bolivia'),
  CountryPhoneCode(code: '+387', iso: 'BA', nameVi: 'Bosnia và Herzegovina', nameEn: 'Bosnia and Herzegovina'),
  CountryPhoneCode(code: '+267', iso: 'BW', nameVi: 'Botswana', nameEn: 'Botswana'),
  CountryPhoneCode(code: '+55', iso: 'BR', nameVi: 'Brazil', nameEn: 'Brazil'),
  CountryPhoneCode(code: '+673', iso: 'BN', nameVi: 'Brunei', nameEn: 'Brunei'),
  CountryPhoneCode(code: '+359', iso: 'BG', nameVi: 'Bulgaria', nameEn: 'Bulgaria'),
  CountryPhoneCode(code: '+226', iso: 'BF', nameVi: 'Burkina Faso', nameEn: 'Burkina Faso'),
  CountryPhoneCode(code: '+257', iso: 'BI', nameVi: 'Burundi', nameEn: 'Burundi'),
  CountryPhoneCode(code: '+855', iso: 'KH', nameVi: 'Campuchia', nameEn: 'Cambodia'),
  CountryPhoneCode(code: '+237', iso: 'CM', nameVi: 'Cameroon', nameEn: 'Cameroon'),
  CountryPhoneCode(code: '+1', iso: 'CA', nameVi: 'Canada', nameEn: 'Canada'),
  CountryPhoneCode(code: '+238', iso: 'CV', nameVi: 'Cape Verde', nameEn: 'Cape Verde'),
  CountryPhoneCode(code: '+236', iso: 'CF', nameVi: 'Cộng hòa Trung Phi', nameEn: 'Central African Republic'),
  CountryPhoneCode(code: '+235', iso: 'TD', nameVi: 'Chad', nameEn: 'Chad'),
  CountryPhoneCode(code: '+56', iso: 'CL', nameVi: 'Chile', nameEn: 'Chile'),
  CountryPhoneCode(code: '+57', iso: 'CO', nameVi: 'Colombia', nameEn: 'Colombia'),
  CountryPhoneCode(code: '+242', iso: 'CG', nameVi: 'Congo', nameEn: 'Congo'),
  CountryPhoneCode(code: '+243', iso: 'CD', nameVi: 'CHDC Congo', nameEn: 'DR Congo'),
  CountryPhoneCode(code: '+506', iso: 'CR', nameVi: 'Costa Rica', nameEn: 'Costa Rica'),
  CountryPhoneCode(code: '+225', iso: 'CI', nameVi: 'Bờ Biển Ngà', nameEn: 'Ivory Coast'),
  CountryPhoneCode(code: '+385', iso: 'HR', nameVi: 'Croatia', nameEn: 'Croatia'),
  CountryPhoneCode(code: '+53', iso: 'CU', nameVi: 'Cuba', nameEn: 'Cuba'),
  CountryPhoneCode(code: '+357', iso: 'CY', nameVi: 'Síp', nameEn: 'Cyprus'),
  CountryPhoneCode(code: '+420', iso: 'CZ', nameVi: 'Séc', nameEn: 'Czechia'),
  CountryPhoneCode(code: '+45', iso: 'DK', nameVi: 'Đan Mạch', nameEn: 'Denmark'),
  CountryPhoneCode(code: '+253', iso: 'DJ', nameVi: 'Djibouti', nameEn: 'Djibouti'),
  CountryPhoneCode(code: '+593', iso: 'EC', nameVi: 'Ecuador', nameEn: 'Ecuador'),
  CountryPhoneCode(code: '+20', iso: 'EG', nameVi: 'Ai Cập', nameEn: 'Egypt'),
  CountryPhoneCode(code: '+503', iso: 'SV', nameVi: 'El Salvador', nameEn: 'El Salvador'),
  CountryPhoneCode(code: '+372', iso: 'EE', nameVi: 'Estonia', nameEn: 'Estonia'),
  CountryPhoneCode(code: '+251', iso: 'ET', nameVi: 'Ethiopia', nameEn: 'Ethiopia'),
  CountryPhoneCode(code: '+679', iso: 'FJ', nameVi: 'Fiji', nameEn: 'Fiji'),
  CountryPhoneCode(code: '+358', iso: 'FI', nameVi: 'Phần Lan', nameEn: 'Finland'),
  CountryPhoneCode(code: '+33', iso: 'FR', nameVi: 'Pháp', nameEn: 'France'),
  CountryPhoneCode(code: '+241', iso: 'GA', nameVi: 'Gabon', nameEn: 'Gabon'),
  CountryPhoneCode(code: '+220', iso: 'GM', nameVi: 'Gambia', nameEn: 'Gambia'),
  CountryPhoneCode(code: '+995', iso: 'GE', nameVi: 'Georgia', nameEn: 'Georgia'),
  CountryPhoneCode(code: '+49', iso: 'DE', nameVi: 'Đức', nameEn: 'Germany'),
  CountryPhoneCode(code: '+233', iso: 'GH', nameVi: 'Ghana', nameEn: 'Ghana'),
  CountryPhoneCode(code: '+30', iso: 'GR', nameVi: 'Hy Lạp', nameEn: 'Greece'),
  CountryPhoneCode(code: '+299', iso: 'GL', nameVi: 'Greenland', nameEn: 'Greenland'),
  CountryPhoneCode(code: '+502', iso: 'GT', nameVi: 'Guatemala', nameEn: 'Guatemala'),
  CountryPhoneCode(code: '+224', iso: 'GN', nameVi: 'Guinea', nameEn: 'Guinea'),
  CountryPhoneCode(code: '+592', iso: 'GY', nameVi: 'Guyana', nameEn: 'Guyana'),
  CountryPhoneCode(code: '+509', iso: 'HT', nameVi: 'Haiti', nameEn: 'Haiti'),
  CountryPhoneCode(code: '+504', iso: 'HN', nameVi: 'Honduras', nameEn: 'Honduras'),
  CountryPhoneCode(code: '+852', iso: 'HK', nameVi: 'Hồng Kông', nameEn: 'Hong Kong'),
  CountryPhoneCode(code: '+36', iso: 'HU', nameVi: 'Hungary', nameEn: 'Hungary'),
  CountryPhoneCode(code: '+354', iso: 'IS', nameVi: 'Iceland', nameEn: 'Iceland'),
  CountryPhoneCode(code: '+91', iso: 'IN', nameVi: 'Ấn Độ', nameEn: 'India'),
  CountryPhoneCode(code: '+62', iso: 'ID', nameVi: 'Indonesia', nameEn: 'Indonesia'),
  CountryPhoneCode(code: '+98', iso: 'IR', nameVi: 'Iran', nameEn: 'Iran'),
  CountryPhoneCode(code: '+964', iso: 'IQ', nameVi: 'Iraq', nameEn: 'Iraq'),
  CountryPhoneCode(code: '+353', iso: 'IE', nameVi: 'Ireland', nameEn: 'Ireland'),
  CountryPhoneCode(code: '+972', iso: 'IL', nameVi: 'Israel', nameEn: 'Israel'),
  CountryPhoneCode(code: '+39', iso: 'IT', nameVi: 'Ý', nameEn: 'Italy'),
  CountryPhoneCode(code: '+962', iso: 'JO', nameVi: 'Jordan', nameEn: 'Jordan'),
  CountryPhoneCode(code: '+7', iso: 'RU', nameVi: 'Nga', nameEn: 'Russia'),
  CountryPhoneCode(code: '+7', iso: 'KZ', nameVi: 'Kazakhstan', nameEn: 'Kazakhstan'),
  CountryPhoneCode(code: '+254', iso: 'KE', nameVi: 'Kenya', nameEn: 'Kenya'),
  CountryPhoneCode(code: '+965', iso: 'KW', nameVi: 'Kuwait', nameEn: 'Kuwait'),
  CountryPhoneCode(code: '+996', iso: 'KG', nameVi: 'Kyrgyzstan', nameEn: 'Kyrgyzstan'),
  CountryPhoneCode(code: '+856', iso: 'LA', nameVi: 'Lào', nameEn: 'Laos'),
  CountryPhoneCode(code: '+371', iso: 'LV', nameVi: 'Latvia', nameEn: 'Latvia'),
  CountryPhoneCode(code: '+961', iso: 'LB', nameVi: 'Li-băng', nameEn: 'Lebanon'),
  CountryPhoneCode(code: '+266', iso: 'LS', nameVi: 'Lesotho', nameEn: 'Lesotho'),
  CountryPhoneCode(code: '+231', iso: 'LR', nameVi: 'Liberia', nameEn: 'Liberia'),
  CountryPhoneCode(code: '+218', iso: 'LY', nameVi: 'Libya', nameEn: 'Libya'),
  CountryPhoneCode(code: '+423', iso: 'LI', nameVi: 'Liechtenstein', nameEn: 'Liechtenstein'),
  CountryPhoneCode(code: '+370', iso: 'LT', nameVi: 'Litva', nameEn: 'Lithuania'),
  CountryPhoneCode(code: '+352', iso: 'LU', nameVi: 'Luxembourg', nameEn: 'Luxembourg'),
  CountryPhoneCode(code: '+853', iso: 'MO', nameVi: 'Ma Cao', nameEn: 'Macao'),
  CountryPhoneCode(code: '+261', iso: 'MG', nameVi: 'Madagascar', nameEn: 'Madagascar'),
  CountryPhoneCode(code: '+265', iso: 'MW', nameVi: 'Malawi', nameEn: 'Malawi'),
  CountryPhoneCode(code: '+60', iso: 'MY', nameVi: 'Malaysia', nameEn: 'Malaysia'),
  CountryPhoneCode(code: '+960', iso: 'MV', nameVi: 'Maldives', nameEn: 'Maldives'),
  CountryPhoneCode(code: '+223', iso: 'ML', nameVi: 'Mali', nameEn: 'Mali'),
  CountryPhoneCode(code: '+356', iso: 'MT', nameVi: 'Malta', nameEn: 'Malta'),
  CountryPhoneCode(code: '+222', iso: 'MR', nameVi: 'Mauritania', nameEn: 'Mauritania'),
  CountryPhoneCode(code: '+230', iso: 'MU', nameVi: 'Mauritius', nameEn: 'Mauritius'),
  CountryPhoneCode(code: '+52', iso: 'MX', nameVi: 'Mexico', nameEn: 'Mexico'),
  CountryPhoneCode(code: '+373', iso: 'MD', nameVi: 'Moldova', nameEn: 'Moldova'),
  CountryPhoneCode(code: '+377', iso: 'MC', nameVi: 'Monaco', nameEn: 'Monaco'),
  CountryPhoneCode(code: '+976', iso: 'MN', nameVi: 'Mông Cổ', nameEn: 'Mongolia'),
  CountryPhoneCode(code: '+382', iso: 'ME', nameVi: 'Montenegro', nameEn: 'Montenegro'),
  CountryPhoneCode(code: '+212', iso: 'MA', nameVi: 'Ma-rốc', nameEn: 'Morocco'),
  CountryPhoneCode(code: '+258', iso: 'MZ', nameVi: 'Mozambique', nameEn: 'Mozambique'),
  CountryPhoneCode(code: '+95', iso: 'MM', nameVi: 'Myanmar', nameEn: 'Myanmar'),
  CountryPhoneCode(code: '+264', iso: 'NA', nameVi: 'Namibia', nameEn: 'Namibia'),
  CountryPhoneCode(code: '+977', iso: 'NP', nameVi: 'Nepal', nameEn: 'Nepal'),
  CountryPhoneCode(code: '+31', iso: 'NL', nameVi: 'Hà Lan', nameEn: 'Netherlands'),
  CountryPhoneCode(code: '+64', iso: 'NZ', nameVi: 'New Zealand', nameEn: 'New Zealand'),
  CountryPhoneCode(code: '+505', iso: 'NI', nameVi: 'Nicaragua', nameEn: 'Nicaragua'),
  CountryPhoneCode(code: '+227', iso: 'NE', nameVi: 'Niger', nameEn: 'Niger'),
  CountryPhoneCode(code: '+234', iso: 'NG', nameVi: 'Nigeria', nameEn: 'Nigeria'),
  CountryPhoneCode(code: '+850', iso: 'KP', nameVi: 'Triều Tiên', nameEn: 'North Korea'),
  CountryPhoneCode(code: '+389', iso: 'MK', nameVi: 'Bắc Macedonia', nameEn: 'North Macedonia'),
  CountryPhoneCode(code: '+47', iso: 'NO', nameVi: 'Na Uy', nameEn: 'Norway'),
  CountryPhoneCode(code: '+968', iso: 'OM', nameVi: 'Oman', nameEn: 'Oman'),
  CountryPhoneCode(code: '+92', iso: 'PK', nameVi: 'Pakistan', nameEn: 'Pakistan'),
  CountryPhoneCode(code: '+970', iso: 'PS', nameVi: 'Palestine', nameEn: 'Palestine'),
  CountryPhoneCode(code: '+507', iso: 'PA', nameVi: 'Panama', nameEn: 'Panama'),
  CountryPhoneCode(code: '+675', iso: 'PG', nameVi: 'Papua New Guinea', nameEn: 'Papua New Guinea'),
  CountryPhoneCode(code: '+595', iso: 'PY', nameVi: 'Paraguay', nameEn: 'Paraguay'),
  CountryPhoneCode(code: '+51', iso: 'PE', nameVi: 'Peru', nameEn: 'Peru'),
  CountryPhoneCode(code: '+63', iso: 'PH', nameVi: 'Philippines', nameEn: 'Philippines'),
  CountryPhoneCode(code: '+48', iso: 'PL', nameVi: 'Ba Lan', nameEn: 'Poland'),
  CountryPhoneCode(code: '+351', iso: 'PT', nameVi: 'Bồ Đào Nha', nameEn: 'Portugal'),
  CountryPhoneCode(code: '+974', iso: 'QA', nameVi: 'Qatar', nameEn: 'Qatar'),
  CountryPhoneCode(code: '+40', iso: 'RO', nameVi: 'Romania', nameEn: 'Romania'),
  CountryPhoneCode(code: '+250', iso: 'RW', nameVi: 'Rwanda', nameEn: 'Rwanda'),
  CountryPhoneCode(code: '+966', iso: 'SA', nameVi: 'Ả Rập Xê Út', nameEn: 'Saudi Arabia'),
  CountryPhoneCode(code: '+221', iso: 'SN', nameVi: 'Senegal', nameEn: 'Senegal'),
  CountryPhoneCode(code: '+381', iso: 'RS', nameVi: 'Serbia', nameEn: 'Serbia'),
  CountryPhoneCode(code: '+232', iso: 'SL', nameVi: 'Sierra Leone', nameEn: 'Sierra Leone'),
  CountryPhoneCode(code: '+421', iso: 'SK', nameVi: 'Slovakia', nameEn: 'Slovakia'),
  CountryPhoneCode(code: '+386', iso: 'SI', nameVi: 'Slovenia', nameEn: 'Slovenia'),
  CountryPhoneCode(code: '+252', iso: 'SO', nameVi: 'Somalia', nameEn: 'Somalia'),
  CountryPhoneCode(code: '+27', iso: 'ZA', nameVi: 'Nam Phi', nameEn: 'South Africa'),
  CountryPhoneCode(code: '+34', iso: 'ES', nameVi: 'Tây Ban Nha', nameEn: 'Spain'),
  CountryPhoneCode(code: '+94', iso: 'LK', nameVi: 'Sri Lanka', nameEn: 'Sri Lanka'),
  CountryPhoneCode(code: '+249', iso: 'SD', nameVi: 'Sudan', nameEn: 'Sudan'),
  CountryPhoneCode(code: '+597', iso: 'SR', nameVi: 'Suriname', nameEn: 'Suriname'),
  CountryPhoneCode(code: '+46', iso: 'SE', nameVi: 'Thụy Điển', nameEn: 'Sweden'),
  CountryPhoneCode(code: '+41', iso: 'CH', nameVi: 'Thụy Sĩ', nameEn: 'Switzerland'),
  CountryPhoneCode(code: '+963', iso: 'SY', nameVi: 'Syria', nameEn: 'Syria'),
  CountryPhoneCode(code: '+886', iso: 'TW', nameVi: 'Đài Loan', nameEn: 'Taiwan'),
  CountryPhoneCode(code: '+992', iso: 'TJ', nameVi: 'Tajikistan', nameEn: 'Tajikistan'),
  CountryPhoneCode(code: '+255', iso: 'TZ', nameVi: 'Tanzania', nameEn: 'Tanzania'),
  CountryPhoneCode(code: '+66', iso: 'TH', nameVi: 'Thái Lan', nameEn: 'Thailand'),
  CountryPhoneCode(code: '+670', iso: 'TL', nameVi: 'Đông Timor', nameEn: 'Timor-Leste'),
  CountryPhoneCode(code: '+228', iso: 'TG', nameVi: 'Togo', nameEn: 'Togo'),
  CountryPhoneCode(code: '+216', iso: 'TN', nameVi: 'Tunisia', nameEn: 'Tunisia'),
  CountryPhoneCode(code: '+90', iso: 'TR', nameVi: 'Thổ Nhĩ Kỳ', nameEn: 'Turkey'),
  CountryPhoneCode(code: '+993', iso: 'TM', nameVi: 'Turkmenistan', nameEn: 'Turkmenistan'),
  CountryPhoneCode(code: '+256', iso: 'UG', nameVi: 'Uganda', nameEn: 'Uganda'),
  CountryPhoneCode(code: '+380', iso: 'UA', nameVi: 'Ukraine', nameEn: 'Ukraine'),
  CountryPhoneCode(code: '+971', iso: 'AE', nameVi: 'UAE', nameEn: 'United Arab Emirates'),
  CountryPhoneCode(code: '+598', iso: 'UY', nameVi: 'Uruguay', nameEn: 'Uruguay'),
  CountryPhoneCode(code: '+998', iso: 'UZ', nameVi: 'Uzbekistan', nameEn: 'Uzbekistan'),
  CountryPhoneCode(code: '+58', iso: 'VE', nameVi: 'Venezuela', nameEn: 'Venezuela'),
  CountryPhoneCode(code: '+967', iso: 'YE', nameVi: 'Yemen', nameEn: 'Yemen'),
  CountryPhoneCode(code: '+260', iso: 'ZM', nameVi: 'Zambia', nameEn: 'Zambia'),
  CountryPhoneCode(code: '+263', iso: 'ZW', nameVi: 'Zimbabwe', nameEn: 'Zimbabwe'),
];

String getCountryFlagEmoji(String iso) {
  final code = iso.trim().toUpperCase();
  if (!RegExp(r'^[A-Z]{2}$').hasMatch(code)) return '🌐';
  const base = 0x1F1E6;
  return String.fromCharCodes([
    base + (code.codeUnitAt(0) - 65),
    base + (code.codeUnitAt(1) - 65),
  ]);
}

String normalizeCountrySearch(String raw) {
  var text = raw.trim().toLowerCase();
  const replacements = <String, String>{
    'à': 'a', 'á': 'a', 'ạ': 'a', 'ả': 'a', 'ã': 'a',
    'â': 'a', 'ầ': 'a', 'ấ': 'a', 'ậ': 'a', 'ẩ': 'a', 'ẫ': 'a',
    'ă': 'a', 'ằ': 'a', 'ắ': 'a', 'ặ': 'a', 'ẳ': 'a', 'ẵ': 'a',
    'è': 'e', 'é': 'e', 'ẹ': 'e', 'ẻ': 'e', 'ẽ': 'e',
    'ê': 'e', 'ề': 'e', 'ế': 'e', 'ệ': 'e', 'ể': 'e', 'ễ': 'e',
    'ì': 'i', 'í': 'i', 'ị': 'i', 'ỉ': 'i', 'ĩ': 'i',
    'ò': 'o', 'ó': 'o', 'ọ': 'o', 'ỏ': 'o', 'õ': 'o',
    'ô': 'o', 'ồ': 'o', 'ố': 'o', 'ộ': 'o', 'ổ': 'o', 'ỗ': 'o',
    'ơ': 'o', 'ờ': 'o', 'ớ': 'o', 'ợ': 'o', 'ở': 'o', 'ỡ': 'o',
    'ù': 'u', 'ú': 'u', 'ụ': 'u', 'ủ': 'u', 'ũ': 'u',
    'ư': 'u', 'ừ': 'u', 'ứ': 'u', 'ự': 'u', 'ử': 'u', 'ữ': 'u',
    'ỳ': 'y', 'ý': 'y', 'ỵ': 'y', 'ỷ': 'y', 'ỹ': 'y',
    'đ': 'd',
  };
  final buffer = StringBuffer();
  for (final rune in text.runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(replacements[ch] ?? ch);
  }
  return buffer.toString();
}

CountryPhoneCode findCountryByDialCode(
  String dialCode, {
  String? preferredIso,
}) {
  final normalizedCode = dialCode.trim().isEmpty
      ? kDefaultPhoneCountryCode
      : dialCode.trim();
  final normalizedIso = preferredIso?.trim().toUpperCase() ?? '';
  if (normalizedIso.isNotEmpty) {
    for (final item in kCountryPhoneCodes) {
      if (item.iso == normalizedIso && item.code == normalizedCode) {
        return item;
      }
    }
  }
  for (final item in kCountryPhoneCodes) {
    if (item.code == normalizedCode) {
      return item;
    }
  }
  return CountryPhoneCode(
    code: normalizedCode,
    iso: '',
    nameVi: normalizedCode,
    nameEn: normalizedCode,
  );
}

List<CountryPhoneCode> filterCountryPhoneCodes(String query) {
  final q = normalizeCountrySearch(query);
  if (q.isEmpty) return kCountryPhoneCodes;
  final qDigits = q.startsWith('+') ? q.substring(1) : q;
  final isDigits = qDigits.isNotEmpty && RegExp(r'^\d+$').hasMatch(qDigits);
  return kCountryPhoneCodes.where((item) {
    final nameVi = normalizeCountrySearch(item.nameVi);
    final nameEn = normalizeCountrySearch(item.nameEn);
    final iso = item.iso.toLowerCase();
    final code = item.code.toLowerCase();
    final codeDigits = code.substring(1);
    return nameVi.contains(q) ||
        nameEn.contains(q) ||
        iso.contains(q) ||
        code.contains(q) ||
        (isDigits && codeDigits.startsWith(qDigits));
  }).toList(growable: false);
}
