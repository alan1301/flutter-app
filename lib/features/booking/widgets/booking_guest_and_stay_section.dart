import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/utils/form_validators.dart';
import 'package:hotel_mobile_app/core/widgets/phone_input_field.dart';
import 'package:hotel_mobile_app/features/auth/widgets/cccd_upload_picker.dart';
import 'package:hotel_mobile_app/features/booking/widgets/booking_room_header_and_selector.dart';
import 'package:hotel_mobile_app/features/booking/widgets/room_availability_calendar.dart';

/// Section 1: Customer identity details and front/back CCCD upload pickers.
class BookingGuestInfoSection extends StatelessWidget {
  const BookingGuestInfoSection({
    required this.customerNameController,
    required this.phoneController,
    required this.phoneCountryCode,
    required this.onPhoneCountryCodeChanged,
    required this.cccdController,
    required this.dobController,
    required this.cccdFrontBase64,
    required this.cccdBackBase64,
    required this.isWalkIn,
    required this.isSubmitting,
    required this.onPickDob,
    required this.onCccdFrontChanged,
    required this.onCccdBackChanged,
    super.key,
  });

  final TextEditingController customerNameController;
  final TextEditingController phoneController;
  final String phoneCountryCode;
  final ValueChanged<String> onPhoneCountryCodeChanged;
  final TextEditingController cccdController;
  final TextEditingController dobController;
  final String? cccdFrontBase64;
  final String? cccdBackBase64;
  final bool isWalkIn;
  final bool isSubmitting;
  final VoidCallback onPickDob;
  final ValueChanged<String?> onCccdFrontChanged;
  final ValueChanged<String?> onCccdBackChanged;

  @override
  Widget build(BuildContext context) {
    return BookingSectionCard(
      title: context.tr(
        '1. Thông Tin Khách Hàng & Định Danh CCCD',
        '1. Guest Details & ID Verification',
      ),
      icon: Icons.badge_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            key: const Key('booking_customer_name_field'),
            controller: customerNameController,
            enabled: !isSubmitting,
            maxLength: 120,
            inputFormatters: [UpperCaseTextFormatter()],
            decoration: InputDecoration(
              counterText: '',
              labelText: context.tr(
                'Tên quý khách (In hoa như CCCD) *',
                'Full name (as on ID) *',
              ),
              prefixIcon: const Icon(
                Icons.person_rounded,
                color: AppColors.primary,
              ),
            ),
            validator: (v) => FormValidators.validateHumanName(
              v,
              required: true,
              min: 2,
              max: 120,
              labelVi: 'họ tên khách hàng',
              labelEn: 'guest full name',
              isEn: context.isEn,
            ),
          ),
          const SizedBox(height: 12),
          PhoneInputField(
            fieldKey: const Key('booking_phone_field'),
            controller: phoneController,
            countryCode: phoneCountryCode,
            onCountryCodeChanged: onPhoneCountryCodeChanged,
            enabled: !isSubmitting,
            required: true,
            labelText: context.tr(
              'Số điện thoại liên hệ *',
              'Contact phone number *',
            ),
            hintText: '0987612345',
            iconColor: AppColors.primary,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  key: const Key('booking_cccd_field'),
                  controller: cccdController,
                  enabled: !isSubmitting,
                  maxLength: 12,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    counterText: '',
                    labelText: context.tr(
                      'Số CCCD / CMND *',
                      'National ID (9/12 digits) *',
                    ),
                    prefixIcon: const Icon(
                      Icons.credit_card_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  validator: (v) => FormValidators.validateCccd(
                    v,
                    required: true,
                    isEn: context.isEn,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  key: const Key('booking_dob_field'),
                  controller: dobController,
                  readOnly: true,
                  enabled: !isSubmitting,
                  onTap: onPickDob,
                  decoration: InputDecoration(
                    labelText: context.tr('Ngày sinh', 'Date of birth'),
                    hintText: 'dd/MM/yyyy',
                    prefixIcon: const Icon(
                      Icons.cake_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  validator: (v) => FormValidators.validateDob(
                    v,
                    required: false,
                    minAge: 14,
                    maxAge: 120,
                    isEn: context.isEn,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            isWalkIn
                ? context.tr(
                    'Ảnh chụp CCCD đối chiếu (tùy chọn khi nhận phòng trực tiếp):',
                    'ID photos for verification (optional for walk-in check-in):',
                  )
                : context.tr(
                    'Ảnh chụp CCCD đối chiếu (tự động đồng bộ từ hồ sơ):',
                    'ID photos for verification (synced from your profile):',
                  ),
            style: const TextStyle(
              color: AppColors.onSurfaceMuted,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: CccdUploadPicker(
                  key: const Key('booking_cccd_front_picker'),
                  label: context.tr('CCCD Mặt Trước', 'ID Front'),
                  imageBase64: cccdFrontBase64,
                  enabled: !isSubmitting,
                  onImageChanged: onCccdFrontChanged,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: CccdUploadPicker(
                  key: const Key('booking_cccd_back_picker'),
                  label: context.tr('CCCD Mặt Sau', 'ID Back'),
                  imageBase64: cccdBackBase64,
                  enabled: !isSubmitting,
                  onImageChanged: onCccdBackChanged,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Section 2: Stay dates, guest count selector, and live room availability calendar.
class BookingStayAndCalendarSection extends StatelessWidget {
  const BookingStayAndCalendarSection({
    required this.roomId,
    required this.checkIn,
    required this.checkOut,
    required this.nights,
    required this.maxGuests,
    required this.guestCount,
    required this.dateError,
    required this.isSubmitting,
    required this.minDate,
    required this.onPickCheckIn,
    required this.onPickCheckOut,
    required this.onGuestCountChanged,
    required this.onSelectCalendarRange,
    super.key,
  });

  final String roomId;
  final String checkIn;
  final String checkOut;
  final int nights;
  final int maxGuests;
  final int guestCount;
  final String? dateError;
  final bool isSubmitting;
  final String? minDate;
  final VoidCallback onPickCheckIn;
  final VoidCallback onPickCheckOut;
  final ValueChanged<int> onGuestCountChanged;
  final void Function({required String checkIn, required String checkOut})
      onSelectCalendarRange;

  @override
  Widget build(BuildContext context) {
    return BookingSectionCard(
      title: context.tr(
        '2. Thời Gian Lưu Trú & Lịch Phòng Trống',
        '2. Stay Dates & Availability Calendar',
      ),
      icon: Icons.calendar_month_rounded,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(AppColors.radiusFull),
          border: Border.all(color: AppColors.primaryBorder),
        ),
        child: Text(
          context.tr(
            '$nights đêm',
            '$nights ${nights == 1 ? 'night' : 'nights'}',
          ),
          style: AppTheme.monoStyle(
            fontSize: 12,
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _StayDateTile(
                  key: const Key('booking_checkin_field'),
                  label: context.tr('Ngày nhận phòng', 'Check-in'),
                  value: DateFormatter.formatDate(checkIn),
                  icon: Icons.event_available_rounded,
                  onTap: isSubmitting ? null : onPickCheckIn,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StayDateTile(
                  key: const Key('booking_checkout_field'),
                  label: context.tr('Ngày trả phòng', 'Check-out'),
                  value: DateFormatter.formatDate(checkOut),
                  icon: Icons.event_busy_rounded,
                  onTap: isSubmitting ? null : onPickCheckOut,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            key: const Key('booking_guest_count_selector'),
            initialValue: guestCount,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: context.tr(
                'Số khách lưu trú (tối đa $maxGuests khách)',
                'Guests (max $maxGuests)',
              ),
              prefixIcon: const Icon(
                Icons.group_rounded,
                color: AppColors.primary,
              ),
            ),
            items: List.generate(maxGuests, (idx) => idx + 1)
                .map(
                  (count) => DropdownMenuItem<int>(
                    value: count,
                    child: Text(
                      context.tr(
                        '$count khách',
                        '$count ${count == 1 ? 'guest' : 'guests'}',
                      ),
                      style: const TextStyle(fontSize: 13.5),
                    ),
                  ),
                )
                .toList(),
            onChanged: isSubmitting
                ? null
                : (val) {
                    if (val != null) {
                      onGuestCountChanged(val);
                    }
                  },
          ),
          if (dateError != null) ...[
            const SizedBox(height: 10),
            Text(
              dateError!,
              style: const TextStyle(
                color: AppColors.statusOccupiedText,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 14),
          RoomAvailabilityCalendar(
            roomId: roomId,
            checkIn: checkIn,
            checkOut: checkOut,
            minDate: minDate,
            onSelectRange: onSelectCalendarRange,
          ),
        ],
      ),
    );
  }
}

class _StayDateTile extends StatelessWidget {
  const _StayDateTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppColors.radiusControl),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: AppColors.primary, size: 18),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        ),
        child: Text(
          value,
          style: AppTheme.monoStyle(
            fontSize: 13,
            color: AppColors.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
