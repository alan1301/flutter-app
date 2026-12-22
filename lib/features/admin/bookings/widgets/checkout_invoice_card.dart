import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/brand_logo.dart';
import 'package:hotel_mobile_app/features/admin/bookings/utils/checkout_bill_calculator.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Itemized checkout invoice card with editable minibar charge and totals breakdown.
class CheckoutInvoiceCard extends StatelessWidget {
  const CheckoutInvoiceCard({
    super.key,
    required this.room,
    required this.booking,
    required this.bill,
    required this.invoiceId,
    required this.todayLabel,
    required this.guestName,
    required this.minibarController,
    required this.isSubmitting,
    required this.onMinibarChanged,
    this.pendingVietQrAmount = 0.0,
  });

  final RoomModel room;
  final BookingModel? booking;
  final CheckoutBillSummary bill;
  final String invoiceId;
  final String todayLabel;
  final String guestName;
  final TextEditingController minibarController;
  final bool isSubmitting;
  final ValueChanged<String> onMinibarChanged;
  final double pendingVietQrAmount;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppColors.radiusLg),
        side: BorderSide(color: AppColors.goldPrimary.withValues(alpha: 0.55)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const BrandLogo(width: 36, height: 30),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'GRAND HOTEL & RESORTS',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    color: AppColors.navyDark,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              context.tr(
                                'Phiếu thanh toán & quyết toán tiền cọc',
                                'Checkout invoice & deposit settlement',
                              ),
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.navyDark,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        invoiceId,
                        style: const TextStyle(
                          color: AppColors.goldLight,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      todayLabel,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('KHÁCH HÀNG (CCCD)', 'GUEST (ID)'),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        guestName,
                        style: const TextStyle(
                          color: AppColors.navyDark,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.tr(
                          '${booking?.phone?.trim().isNotEmpty == true ? booking!.phone!.trim() : '---'} • CCCD: ${booking?.cccd?.trim().isNotEmpty == true ? booking!.cccd!.trim() : '---'}',
                          '${booking?.phone?.trim().isNotEmpty == true ? booking!.phone!.trim() : '---'} • ID: ${booking?.cccd?.trim().isNotEmpty == true ? booking!.cccd!.trim() : '---'}',
                        ),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      context.tr('PHÒNG LƯU TRÚ', 'ROOM'),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr('Phòng ${room.id}', 'Room ${room.id}'),
                      style: const TextStyle(
                        color: AppColors.goldDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${room.name} (${DomainL10n.roomType(room.type, isEn: context.isEn)})',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              context.tr('CHI TIẾT KHOẢN MỤC', 'ITEMIZED CHARGES'),
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            _BillItemRow(
              title: context.tr(
                'Tiền phòng (${room.name})',
                'Room charge (${room.name})',
              ),
              detail: context.tr(
                '${bill.nights} đêm x ${CurrencyFormatter.formatVND(room.price)}',
                '${bill.nights} ${bill.nights == 1 ? 'night' : 'nights'} x ${CurrencyFormatter.formatVND(room.price)}',
              ),
              amountText: CurrencyFormatter.formatVND(bill.roomTotal),
              isStrong: true,
            ),
            if (bill.loyaltyDiscountAmount > 0) ...[
              const Divider(height: 14),
              _BillItemRow(
                title: context.tr(
                  'Ưu đãi thành viên (-${bill.loyaltyDiscountPercent}%)',
                  'Member discount (-${bill.loyaltyDiscountPercent}%)',
                ),
                detail: context.tr(
                  'Áp dụng trên tiền phòng gốc',
                  'Applied to base room rate',
                ),
                amountText:
                    '- ${CurrencyFormatter.formatVND(bill.loyaltyDiscountAmount)}',
              ),
            ],
            for (final addon in bill.addonLines) ...[
              const Divider(height: 14),
              _BillItemRow(
                title: context.tr(
                  'Dịch vụ: ${addon.name}',
                  'Add-on: ${DomainL10n.addon(addon.name, isEn: true)}',
                ),
                detail: addon.unitPrice > 0
                    ? (addon.isPerNight
                        ? context.tr(
                            '${bill.nights} ngày x ${CurrencyFormatter.formatVND(addon.unitPrice)}',
                            '${bill.nights} ${bill.nights == 1 ? 'night' : 'nights'} x ${CurrencyFormatter.formatVND(addon.unitPrice)}',
                          )
                        : context.tr(
                            'Gói dịch vụ theo đơn',
                            'Per-booking package',
                          ))
                    : addon.detail,
                amountText: addon.lineTotal > 0
                    ? CurrencyFormatter.formatVND(addon.lineTotal)
                    : context.tr('Đã bao gồm', 'Included'),
              ),
            ],
            const Divider(height: 16),
            TextField(
              key: const Key('checkout_minibar_field'),
              controller: minibarController,
              enabled: !isSubmitting && booking != null,
              keyboardType: TextInputType.number,
              maxLength: 10,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: onMinibarChanged,
              decoration: InputDecoration(
                counterText: '',
                labelText: context.tr(
                  'Phí Minibar / Phụ thu phát sinh (VNĐ)',
                  'Minibar / Extra Charges (VND)',
                ),
                hintText: '0',
                prefixIcon: const Icon(
                  Icons.local_bar_outlined,
                  color: AppColors.goldDark,
                ),
                isDense: true,
              ),
            ),
            if (bill.minibar > 0) ...[
              const Divider(height: 14),
              _BillItemRow(
                title: context.tr(
                  'Mini-bar & Dịch vụ phát sinh',
                  'Minibar & Extra Services',
                ),
                detail: context.tr('Phụ thu dịch vụ phòng', 'Room surcharge'),
                amountText: CurrencyFormatter.formatVND(bill.minibar),
              ),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(AppColors.radiusMd),
                border: Border.all(color: AppColors.borderColor),
              ),
              child: Column(
                children: [
                  _TotalRow(
                    label: context.tr('Tổng chi phí kỳ nghỉ', 'Total Stay'),
                    value: CurrencyFormatter.formatVND(bill.grandTotal),
                    valueColor: AppColors.navyDark,
                    isStrong: true,
                  ),
                  const SizedBox(height: 8),
                  _TotalRow(
                    label: context.tr(
                      'Đã đặt cọc (${booking?.depositMethod?.trim().isNotEmpty == true ? booking!.depositMethod!.trim() : 'Đã cọc'})',
                      'Deposit paid (${booking?.depositMethod?.trim().isNotEmpty == true ? DomainL10n.paymentMethod(booking!.depositMethod!.trim(), isEn: true) : 'Deposit'})',
                    ),
                    value: '- ${CurrencyFormatter.formatVND(bill.depositPaid)}',
                    valueColor: AppColors.purpleDark,
                  ),
                  if (bill.pendingDeposit > 0 || pendingVietQrAmount > 0) ...[
                    const SizedBox(height: 8),
                    Container(
                      key: const Key('checkout_pending_deposit_warning'),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.65),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            size: 16,
                            color: AppColors.warningDark,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              pendingVietQrAmount > 0
                                  ? context.tr(
                                      'Cảnh báo: Có ${CurrencyFormatter.formatVND(pendingVietQrAmount)} chuyển khoản VietQR đang chờ duyệt tại Sổ quỹ (chưa tính vào đã thu).',
                                      'Warning: ${CurrencyFormatter.formatVND(pendingVietQrAmount)} VietQR transfer is pending ledger approval (not counted as paid).',
                                    )
                                  : context.tr(
                                      'Cảnh báo: Có ${CurrencyFormatter.formatVND(bill.pendingDeposit)} tiền cọc đang chờ duyệt (chưa tính vào đã thu).',
                                      'Warning: ${CurrencyFormatter.formatVND(bill.pendingDeposit)} deposit is still pending approval (not counted as paid).',
                                    ),
                              style: const TextStyle(
                                color: AppColors.warningDark,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(
                      color: AppColors.goldPrimary,
                      thickness: 1.5,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          context.tr(
                            'SỐ TIỀN CÒN PHẢI THU',
                            'BALANCE DUE',
                          ),
                          style: TextStyle(
                            color: AppColors.navyDark,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatVND(bill.remaining),
                        key: const Key('checkout_remaining_text'),
                        style: const TextStyle(
                          color: AppColors.dangerDark,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BillItemRow extends StatelessWidget {
  const _BillItemRow({
    required this.title,
    required this.detail,
    required this.amountText,
    this.isStrong = false,
  });

  final String title;
  final String detail;
  final String amountText;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: AppColors.navyDark,
                  fontSize: 13.5,
                  fontWeight: isStrong ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                detail,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          amountText,
          style: TextStyle(
            color: AppColors.navyDark,
            fontSize: 13.5,
            fontWeight: isStrong ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.value,
    required this.valueColor,
    this.isStrong = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              fontWeight: isStrong ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: isStrong ? 14.5 : 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
