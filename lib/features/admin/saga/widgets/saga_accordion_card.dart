import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/utils/display_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/models/booking_saga_model.dart';

/// Compact KPI stat card for the distributed Saga monitor grid.
class SagaKpiCard extends StatelessWidget {
  const SagaKpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.valueColor,
    this.accentTop = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool accentTop;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radiusCard),
        border: Border.all(color: AppColors.hairline),
      ),
      foregroundDecoration: accentTop
          ? const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.primary, width: 2.5),
              ),
              borderRadius: BorderRadius.all(Radius.circular(16)),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.onSurfaceMuted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTheme.monoStyle(
              fontSize: 22,
              color: valueColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Expandable accordion card showing a booking Saga execution and its step logs.
class SagaAccordionCard extends StatelessWidget {
  const SagaAccordionCard({
    super.key,
    required this.saga,
    required this.expanded,
    required this.onToggle,
  });

  final BookingSagaModel saga;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final durMs = saga.durationMs;
    final durLabel = durMs == null
        ? '---'
        : (durMs >= 1000
            ? '${(durMs / 1000).toStringAsFixed(2)}s'
            : '${durMs}ms');

    return Card(
      key: Key('saga_card_${saga.id}'),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(AppColors.radiusCard),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${DisplayFormatter.friendlyCode(saga.id, prefix: 'GD')} · ${saga.localizedSagaType(isEn: context.isEn)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.monoStyle(
                            fontSize: 12,
                            color: AppColors.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge.fromStatus(saga.status, compact: true),
                      const SizedBox(width: 4),
                      Icon(
                        expanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color: AppColors.onSurfaceMuted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr(
                      'Đơn ${DisplayFormatter.friendlyCode(saga.bookingId, prefix: 'BK')} · Phòng ${saga.roomId} · ${DateFormatter.formatRange(saga.checkIn, saga.checkOut)}',
                      'Booking ${DisplayFormatter.friendlyCode(saga.bookingId, prefix: 'BK')} · Room ${saga.roomId} · ${DateFormatter.formatRange(saga.checkIn, saga.checkOut)}',
                    ),
                    style: AppTheme.monoStyle(
                      fontSize: 11.5,
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr(
                      '${saga.steps.length} bước · $durLabel${saga.createdAt != null ? ' · ${DateFormatter.formatDateTime(saga.createdAt)}' : ''}',
                      '${saga.steps.length} ${saga.steps.length == 1 ? 'step' : 'steps'} · $durLabel${saga.createdAt != null ? ' · ${DateFormatter.formatDateTime(saga.createdAt)}' : ''}',
                    ),
                    style: AppTheme.monoStyle(
                      fontSize: 11,
                      color: AppColors.onSurfaceSubtle,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (saga.failureReason != null &&
                      saga.failureReason!.trim().isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.statusOccupiedBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        context.tr(
                          'Nguyên nhân: ${saga.failureReason}',
                          'Reason: ${saga.failureReason}',
                        ),
                        style: const TextStyle(
                          color: AppColors.statusOccupiedText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Text(
                    context.tr(
                      'Bước hiện tại: ${saga.localizedCurrentStep(isEn: false)}',
                      'Current step: ${saga.localizedCurrentStep(isEn: true)}',
                    ),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < saga.steps.length; i++)
                    _SagaStepRow(index: i + 1, step: saga.steps[i]),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SagaStepRow extends StatelessWidget {
  const _SagaStepRow({required this.index, required this.step});

  final int index;
  final SagaStepLog step;

  @override
  Widget build(BuildContext context) {
    final actionBg = step.isCompensate
        ? AppColors.statusPendingBg
        : AppColors.statusInfoBg;
    final actionText = step.isCompensate
        ? AppColors.statusPendingText
        : AppColors.statusInfoText;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '#$index',
                style: AppTheme.monoStyle(
                  fontSize: 11,
                  color: AppColors.onSurfaceSubtle,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: actionBg,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  step.localizedAction(isEn: context.isEn),
                  style: TextStyle(
                    fontSize: 10.5,
                    color: actionText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              StatusBadge.fromStatus(step.status, compact: true),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            step.localizedLabel(isEn: context.isEn),
            style: const TextStyle(
              color: AppColors.onSurface,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (step.detail.trim().isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              step.detail,
              style: const TextStyle(
                color: AppColors.onSurfaceMuted,
                fontSize: 11.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
