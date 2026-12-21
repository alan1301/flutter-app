import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';

/// Metadata for each loyalty tier used across customer & admin UI.
class LoyaltyTierMeta {
  const LoyaltyTierMeta({
    required this.code,
    required this.label,
    required this.shortLabel,
    required this.discountPercent,
    required this.minStays,
    required this.minSpent,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
    required this.perks,
    this.isDark = false,
  });

  final String code;
  final String label;
  final String shortLabel;
  final int discountPercent;
  final int minStays;
  final double minSpent;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;
  final List<String> perks;
  final bool isDark;
}

/// Progress metrics toward the next loyalty tier.
class LoyaltyTierProgress {
  const LoyaltyTierProgress({
    required this.isMaxTier,
    required this.currentStays,
    required this.currentSpent,
    this.nextTier,
    required this.stayProgress,
    required this.spentProgress,
    required this.overallProgress,
    required this.remainingStays,
    required this.remainingSpent,
  });

  final bool isMaxTier;
  final int currentStays;
  final double currentSpent;
  final LoyaltyTierMeta? nextTier;
  final double stayProgress;
  final double spentProgress;
  final double overallProgress;
  final int remainingStays;
  final double remainingSpent;
}

/// Metadata for customer flag statuses (`VIP_ATTENTION`, `WATCHLIST`).
class CustomerFlagMeta {
  const CustomerFlagMeta({
    required this.code,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
  });

  final String code;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;
}

/// Metadata for shift handover / customer care note categories.
class CustomerNoteCategoryMeta {
  const CustomerNoteCategoryMeta({
    required this.code,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String code;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
}

/// Ordered loyalty tiers matching backend `CustomerCrmService`.
/// Internal code `VIP` is preserved for API/DB compatibility while UI displays `Hạng Priority`.
const List<LoyaltyTierMeta> kLoyaltyTierOrder = [
  LoyaltyTierMeta(
    code: 'NEW',
    label: 'Khách mới',
    shortLabel: 'Mới',
    discountPercent: 0,
    minStays: 0,
    minSpent: 0,
    backgroundColor: Color(0xFFF3F4F6),
    foregroundColor: Color(0xFF4B5563),
    borderColor: Color(0xFFD1D5DB),
    perks: ['Tích lũy lượt lưu trú sau mỗi đơn hoàn thành'],
  ),
  LoyaltyTierMeta(
    code: 'MEMBER',
    label: 'Thân thiết',
    shortLabel: 'Thân thiết',
    discountPercent: 0,
    minStays: 1,
    minSpent: 3000000,
    backgroundColor: Color(0xFFECFDF5),
    foregroundColor: Color(0xFF047857),
    borderColor: Color(0xFFA7F3D0),
    perks: [
      'Ghi nhận khách quen khi đặt phòng trực tuyến',
      'Ưu tiên xử lý yêu cầu lưu trú',
    ],
  ),
  LoyaltyTierMeta(
    code: 'SILVER',
    label: 'Hạng Bạc',
    shortLabel: 'Bạc',
    discountPercent: 3,
    minStays: 4,
    minSpent: 15000000,
    backgroundColor: Color(0xFFF1F5F9),
    foregroundColor: Color(0xFF334155),
    borderColor: Color(0xFFCBD5E1),
    perks: [
      'Chiết khấu tự động 3% trên tiền phòng',
      'Ưu tiên chọn phòng theo sở thích đã lưu',
    ],
  ),
  LoyaltyTierMeta(
    code: 'GOLD',
    label: 'Hạng Vàng',
    shortLabel: 'Vàng',
    discountPercent: 5,
    minStays: 8,
    minSpent: 40000000,
    backgroundColor: Color(0xFFFFFBEB),
    foregroundColor: Color(0xFFB45309),
    borderColor: Color(0xFFFCD34D),
    perks: [
      'Chiết khấu tự động 5% trên tiền phòng',
      'Ưu tiên nhận phòng sớm khi có phòng trống',
      'Chăm sóc riêng bởi bộ phận Lễ tân',
    ],
  ),
  LoyaltyTierMeta(
    code: 'VIP',
    label: 'Hạng Priority',
    shortLabel: 'Priority',
    discountPercent: 10,
    minStays: 15,
    minSpent: 80000000,
    backgroundColor: Color(0xFF532408),
    foregroundColor: Color(0xFFFDE68A),
    borderColor: Color(0xFFB45309),
    isDark: true,
    perks: [
      'Chiết khấu tự động 10% trên tiền phòng',
      'Ưu tiên giữ phòng đẹp & nhận phòng linh hoạt',
      'Hỗ trợ CSKH chuyên biệt 24/7',
    ],
  ),
];

const List<String> kCustomerPreferencePresets = [
  'Tầng cao',
  'Tầng thấp',
  'Không hút thuốc',
  'Phòng yên tĩnh',
  'View biển',
  'Gối mềm',
  'Đi cùng trẻ nhỏ',
  'Khách công tác',
  'Cần hóa đơn VAT',
  'Dị ứng thực phẩm',
  'Đưa đón sân bay',
  'Check-in sớm',
];

const Map<String, CustomerFlagMeta> kCustomerFlagMeta = {
  'NORMAL': CustomerFlagMeta(
    code: 'NORMAL',
    label: 'Bình thường',
    backgroundColor: Color(0xFFF3F4F6),
    foregroundColor: Color(0xFF4B5563),
    borderColor: Color(0xFFE5E7EB),
  ),
  'VIP_ATTENTION': CustomerFlagMeta(
    code: 'VIP_ATTENTION',
    label: 'Ưu tiên đặc biệt',
    backgroundColor: Color(0xFFFEF3C7),
    foregroundColor: Color(0xFF92400E),
    borderColor: Color(0xFFF59E0B),
  ),
  'WATCHLIST': CustomerFlagMeta(
    code: 'WATCHLIST',
    label: 'Cần lưu ý',
    backgroundColor: Color(0xFFFEE2E2),
    foregroundColor: Color(0xFFB91C1C),
    borderColor: Color(0xFFF87171),
  ),
};

const Map<String, CustomerNoteCategoryMeta> kCustomerNoteCategoryMeta = {
  'PREFERENCE': CustomerNoteCategoryMeta(
    code: 'PREFERENCE',
    label: 'Sở thích',
    backgroundColor: Color(0xFFE0F2FE),
    foregroundColor: Color(0xFF0369A1),
  ),
  'CARE': CustomerNoteCategoryMeta(
    code: 'CARE',
    label: 'Chăm sóc',
    backgroundColor: Color(0xFFECFDF5),
    foregroundColor: Color(0xFF047857),
  ),
  'COMPLAINT': CustomerNoteCategoryMeta(
    code: 'COMPLAINT',
    label: 'Phản ánh',
    backgroundColor: Color(0xFFFFFBEB),
    foregroundColor: Color(0xFFB45309),
  ),
  'ALERT': CustomerNoteCategoryMeta(
    code: 'ALERT',
    label: 'Cảnh báo',
    backgroundColor: Color(0xFFFEE2E2),
    foregroundColor: Color(0xFFB91C1C),
  ),
};

const Map<String, String> kPreferredChannelLabels = {
  'ZALO': 'Zalo',
  'PHONE': 'Điện thoại',
  'EMAIL': 'Email',
};

/// Returns the [LoyaltyTierMeta] for a raw tier code (defaults to `NEW`).
LoyaltyTierMeta getLoyaltyTierMeta(String? rawTier, {bool? isEn}) {
  final code = (rawTier ?? 'NEW').trim().toUpperCase();
  var base = kLoyaltyTierOrder.first;
  for (final tier in kLoyaltyTierOrder) {
    if (tier.code == code) {
      base = tier;
      break;
    }
  }
  final useEn = isEn ?? AppL10n.isEn;
  if (!useEn) return base;
  final enCopy = DomainL10n.tierEnCopy(base.code);
  if (enCopy == null) return base;
  return LoyaltyTierMeta(
    code: base.code,
    label: enCopy.label,
    shortLabel: enCopy.shortLabel,
    discountPercent: base.discountPercent,
    minStays: base.minStays,
    minSpent: base.minSpent,
    backgroundColor: base.backgroundColor,
    foregroundColor: base.foregroundColor,
    borderColor: base.borderColor,
    perks: enCopy.perks,
    isDark: base.isDark,
  );
}

/// Computes progress toward the next loyalty tier based on completed stays and paid spend.
LoyaltyTierProgress getNextTierProgress({
  required String? tierCode,
  required int completedStays,
  required double totalSpent,
  bool? isEn,
}) {
  final normalized = getLoyaltyTierMeta(tierCode, isEn: isEn).code;
  final currentIdx = kLoyaltyTierOrder.indexWhere((t) => t.code == normalized);
  final safeIdx = currentIdx < 0 ? 0 : currentIdx;
  final safeStays = completedStays < 0 ? 0 : completedStays;
  final safeSpent = totalSpent < 0 ? 0.0 : totalSpent;

  if (safeIdx >= kLoyaltyTierOrder.length - 1) {
    return LoyaltyTierProgress(
      isMaxTier: true,
      currentStays: safeStays,
      currentSpent: safeSpent,
      stayProgress: 1.0,
      spentProgress: 1.0,
      overallProgress: 1.0,
      remainingStays: 0,
      remainingSpent: 0.0,
    );
  }

  final next = getLoyaltyTierMeta(kLoyaltyTierOrder[safeIdx + 1].code, isEn: isEn);
  final stayProgress = next.minStays <= 0
      ? 1.0
      : (safeStays / next.minStays).clamp(0.0, 1.0);
  final spentProgress = next.minSpent <= 0
      ? 1.0
      : (safeSpent / next.minSpent).clamp(0.0, 1.0);
  final remainingStays = (next.minStays - safeStays).clamp(0, 999999);
  final remainingSpent = (next.minSpent - safeSpent).clamp(0.0, double.infinity);

  return LoyaltyTierProgress(
    isMaxTier: false,
    currentStays: safeStays,
    currentSpent: safeSpent,
    nextTier: next,
    stayProgress: stayProgress,
    spentProgress: spentProgress,
    overallProgress: stayProgress > spentProgress ? stayProgress : spentProgress,
    remainingStays: remainingStays,
    remainingSpent: remainingSpent,
  );
}

/// Formats tier threshold summary text, e.g. `15 lượt hoặc 80.000.000 ₫`.
String formatTierThreshold(LoyaltyTierMeta tier, {bool? isEn}) {
  final useEn = isEn ?? AppL10n.isEn;
  if (tier.minStays == 0 && tier.minSpent == 0) {
    return useEn ? 'Default' : 'Mặc định';
  }
  return useEn
      ? '${tier.minStays} stays or ${CurrencyFormatter.formatVND(tier.minSpent)}'
      : '${tier.minStays} lượt hoặc ${CurrencyFormatter.formatVND(tier.minSpent)}';
}

CustomerFlagMeta getCustomerFlagMeta(String? flagStatus, {bool? isEn}) {
  final raw = (flagStatus ?? 'NORMAL').trim().toUpperCase();
  final code = (raw.isEmpty || raw == 'NONE') ? 'NORMAL' : raw;
  final base = kCustomerFlagMeta[code] ?? kCustomerFlagMeta['NORMAL']!;
  final useEn = isEn ?? AppL10n.isEn;
  if (!useEn) return base;
  return CustomerFlagMeta(
    code: base.code,
    label: DomainL10n.customerFlagLabel(base.code, base.label, isEn: true),
    backgroundColor: base.backgroundColor,
    foregroundColor: base.foregroundColor,
    borderColor: base.borderColor,
  );
}

CustomerNoteCategoryMeta getCustomerNoteCategoryMeta(String? category, {bool? isEn}) {
  final raw = (category ?? 'CARE').trim().toUpperCase();
  final code = (raw.isEmpty || raw == 'GENERAL') ? 'CARE' : raw;
  final base = kCustomerNoteCategoryMeta[code] ?? kCustomerNoteCategoryMeta['CARE']!;
  final useEn = isEn ?? AppL10n.isEn;
  if (!useEn) return base;
  return CustomerNoteCategoryMeta(
    code: base.code,
    label: DomainL10n.noteCategoryLabel(base.code, base.label, isEn: true),
    backgroundColor: base.backgroundColor,
    foregroundColor: base.foregroundColor,
  );
}
