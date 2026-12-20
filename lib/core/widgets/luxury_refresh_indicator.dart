import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';

/// Custom pull-to-refresh wrapper using [RefreshIndicator.noSpinner] with an
/// Architectural Light Luxury status pill overlay matching `DESIGN.md`.
class LuxuryRefreshIndicator extends StatefulWidget {
  const LuxuryRefreshIndicator({
    required this.onRefresh,
    required this.child,
    this.topOffset = 12,
    this.notificationPredicate = defaultScrollNotificationPredicate,
    super.key,
  });

  final Future<void> Function() onRefresh;
  final Widget child;
  final double topOffset;
  final ScrollNotificationPredicate notificationPredicate;

  @override
  State<LuxuryRefreshIndicator> createState() => _LuxuryRefreshIndicatorState();
}

class _LuxuryRefreshIndicatorState extends State<LuxuryRefreshIndicator> {
  RefreshIndicatorStatus? _status;
  double _dragOffset = 0.0;
  double _pullExtent = 0.0;
  bool _hapticFired = false;

  bool get _isRefreshing =>
      _status == RefreshIndicatorStatus.refresh ||
      _status == RefreshIndicatorStatus.snap;

  bool get _isDragging =>
      _status == RefreshIndicatorStatus.drag ||
      _status == RefreshIndicatorStatus.armed;

  bool get _isReadyToRefresh =>
      _status == RefreshIndicatorStatus.armed && _pullExtent >= 1.0;

  bool get _isVisible =>
      _isRefreshing || _isReadyToRefresh || _pullExtent > 0.06;

  void _resetPullState() {
    _dragOffset = 0.0;
    _pullExtent = 0.0;
    _hapticFired = false;
  }

  void _maybeTriggerArmedHaptic() {
    if (_status == RefreshIndicatorStatus.armed &&
        _pullExtent >= 1.0 &&
        !_hapticFired) {
      _hapticFired = true;
      unawaited(HapticFeedback.lightImpact());
    }
  }

  void _handleStatusChange(RefreshIndicatorStatus? nextStatus) {
    if (!mounted) return;
    setState(() {
      _status = nextStatus;
      if (nextStatus == null ||
          nextStatus == RefreshIndicatorStatus.done ||
          nextStatus == RefreshIndicatorStatus.canceled) {
        _resetPullState();
      } else {
        _maybeTriggerArmedHaptic();
      }
    });
  }

  double _triggerExtent(ScrollMetrics metrics) {
    final viewport = metrics.viewportDimension;
    if (!viewport.isFinite || viewport <= 0) return 140.0;
    // Matches Flutter RefreshIndicator's _kDragContainerExtentPercentage = 0.25
    // where _positionController.value reaches 1.0 on ClampingScrollPhysics.
    return viewport * 0.25;
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (!widget.notificationPredicate(notification)) {
      return false;
    }
    if (notification.metrics.axis != Axis.vertical) {
      return false;
    }

    final trigger = _triggerExtent(notification.metrics);
    if (notification is OverscrollNotification) {
      if (!_isDragging || notification.dragDetails == null) {
        return false;
      }
      if (notification.overscroll < 0) {
        _dragOffset =
            (_dragOffset - notification.overscroll).clamp(0.0, trigger * 1.5);
        final next = (_dragOffset / trigger).clamp(0.0, 1.0);
        if ((_pullExtent - next).abs() > 0.015 ||
            (next >= 1.0 && _pullExtent < 1.0)) {
          setState(() {
            _pullExtent = next;
            _maybeTriggerArmedHaptic();
          });
        }
      }
    } else if (notification is ScrollUpdateNotification) {
      if (_isDragging) {
        final pixels = notification.metrics.pixels;
        if (pixels < 0) {
          _dragOffset = (-pixels).clamp(0.0, trigger * 1.5);
          final next = (_dragOffset / trigger).clamp(0.0, 1.0);
          if ((_pullExtent - next).abs() > 0.015 ||
              (next >= 1.0 && _pullExtent < 1.0)) {
            setState(() {
              _pullExtent = next;
              _maybeTriggerArmedHaptic();
            });
          }
        } else if (pixels > 0) {
          if (_pullExtent != 0.0 || _dragOffset != 0.0) {
            setState(_resetPullState);
          }
        } else if (notification.scrollDelta != null &&
            notification.scrollDelta! > 0) {
          _dragOffset = (_dragOffset - notification.scrollDelta!)
              .clamp(0.0, trigger * 1.5);
          final next = (_dragOffset / trigger).clamp(0.0, 1.0);
          if ((_pullExtent - next).abs() > 0.015 || next == 0.0) {
            setState(() {
              _pullExtent = next;
              if (_pullExtent < 0.85) {
                _hapticFired = false;
              }
            });
          }
        }
      } else if (!_isRefreshing && (_pullExtent != 0.0 || _dragOffset != 0.0)) {
        setState(_resetPullState);
      }
    } else if (notification is ScrollEndNotification) {
      if (!_isRefreshing && (_pullExtent != 0.0 || _dragOffset != 0.0)) {
        setState(_resetPullState);
      }
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    final activeStyle = _isRefreshing || _isReadyToRefresh;
    final progress = activeStyle ? 1.0 : _pullExtent.clamp(0.0, 1.0);
    final slideY = -12.0 * (1.0 - progress);
    final opacity = activeStyle ? 1.0 : (progress * 1.4).clamp(0.0, 1.0);

    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _handleScrollNotification,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              overscroll: false,
              physics: const ClampingScrollPhysics(),
            ),
            child: RefreshIndicator.noSpinner(
              onRefresh: widget.onRefresh,
              onStatusChange: _handleStatusChange,
              notificationPredicate: widget.notificationPredicate,
              child: widget.child,
            ),
          ),
        ),
        if (_isVisible)
          Positioned(
            top: widget.topOffset,
            left: 16,
            right: 16,
            child: IgnorePointer(
              child: Center(
                child: Opacity(
                  opacity: opacity,
                  child: Transform.translate(
                    offset: Offset(0, slideY),
                    child: Container(
                      key: const Key('luxury_refresh_pill'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: activeStyle
                            ? AppColors.primarySoft
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: activeStyle
                              ? AppColors.primaryBorder
                              : AppColors.hairline,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.07),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_isRefreshing)
                            const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            )
                          else if (_isReadyToRefresh)
                            const Icon(
                              Icons.refresh_rounded,
                              size: 16,
                              color: AppColors.primary,
                            )
                          else
                            SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                value: progress.clamp(0.1, 1.0),
                                strokeWidth: 2,
                                color: AppColors.primary,
                                backgroundColor: AppColors.hairline,
                              ),
                            ),
                          const SizedBox(width: 8),
                          Text(
                            _isRefreshing
                                ? 'Đang cập nhật...'
                                : _isReadyToRefresh
                                    ? 'Thả ra để làm mới'
                                    : 'Kéo xuống để làm mới',
                            style: TextStyle(
                              color: activeStyle
                                  ? AppColors.primary
                                  : AppColors.onSurfaceMuted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
