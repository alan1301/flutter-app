import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/models/booking_conflict_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Recovery card displayed after an HTTP 409 booking date conflict.
class BookingConflictRecoveryCard extends StatelessWidget {
  const BookingConflictRecoveryCard({
    required this.conflictMessage,
    required this.conflictPayload,
    required this.currentNights,
    required this.onApplySuggestedDate,
    required this.onSelectAlternativeRoom,
    super.key,
  });

  final String conflictMessage;
  final BookingConflictPayload? conflictPayload;
  final int currentNights;
  final void Function(String nextAvailableDate, int currentNights)
      onApplySuggestedDate;
  final ValueChanged<RoomModel> onSelectAlternativeRoom;

  @override
  Widget build(BuildContext context) {
    final conflict = conflictPayload;
    final altRooms = (conflict?.alternativeRooms ?? const <RoomModel>[])
        .take(3)
        .toList(growable: false);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.statusOccupiedBg,
        borderRadius: BorderRadius.circular(AppColors.radiusCard),
        border: Border.all(color: const Color(0xFFFCA5A5), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.event_busy_rounded,
                color: AppColors.statusOccupiedText,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr(
                    'Phòng bị trùng lịch đặt phòng',
                    'Room Schedule Conflict',
                  ),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.statusOccupiedText,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            conflictMessage,
            style: const TextStyle(
              color: AppColors.statusOccupiedText,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          if (conflict != null && conflict.conflictingDates.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: conflict.conflictingDates
                  .map(
                    (d) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFFCA5A5)),
                      ),
                      child: Text(
                        DateFormatter.formatDate(d),
                        style: AppTheme.monoStyle(
                          fontSize: 11,
                          color: AppColors.statusOccupiedText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (conflict?.nextAvailableDate != null) ...[
            const SizedBox(height: 12),
            LuxuryButton(
              key: const Key('booking_conflict_apply_date_btn'),
              label: context.tr(
                'Đổi sang ngày trống gần nhất (${DateFormatter.formatDate(conflict!.nextAvailableDate)})',
                'Switch to next available date (${DateFormatter.formatDate(conflict.nextAvailableDate)})',
              ),
              icon: Icons.event_repeat_rounded,
              variant: LuxuryButtonVariant.gold,
              isSmall: true,
              fullWidth: true,
              onPressed: () => onApplySuggestedDate(
                conflict.nextAvailableDate!,
                currentNights,
              ),
            ),
          ],
          if (altRooms.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              context.tr(
                'Phòng trống thay thế cùng thời gian:',
                'Available alternative rooms for these dates:',
              ),
              style: const TextStyle(
                color: AppColors.onSurface,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            for (final alt in altRooms)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppColors.radiusControl),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(
                              'Phòng ${alt.id} • ${alt.name}',
                              'Room ${alt.id} • ${alt.name}',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.onSurface,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.tr(
                              '${alt.type} · ${CurrencyFormatter.formatVND(alt.price)}/đêm',
                              '${DomainL10n.roomType(alt.type, isEn: true)} · ${CurrencyFormatter.formatVND(alt.price)}/night',
                            ),
                            style: AppTheme.monoStyle(
                              fontSize: 11.5,
                              color: AppColors.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    LuxuryButton(
                      key: Key('booking_conflict_alt_room_${alt.id}'),
                      label: context.tr('Chọn phòng này', 'Select room'),
                      variant: LuxuryButtonVariant.outlineGold,
                      isSmall: true,
                      onPressed: () => onSelectAlternativeRoom(alt),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
