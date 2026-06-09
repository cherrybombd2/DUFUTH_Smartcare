import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/models/reminder_summary.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/doctor_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/gender_portrait.dart';

class DoctorAlertsScreen extends StatefulWidget {
  const DoctorAlertsScreen({
    super.key,
    required this.doctorService,
    this.refreshSeed = 0,
  });

  final DoctorService doctorService;
  final int refreshSeed;

  @override
  State<DoctorAlertsScreen> createState() => _DoctorAlertsScreenState();
}

class _DoctorAlertsScreenState extends State<DoctorAlertsScreen> {
  late Future<List<ReminderSummary>> _alertsFuture;
  List<ReminderSummary> _cachedAlerts = const [];
  bool _hasLoadedAlerts = false;
  String? _message;
  bool _messageIsError = false;
  String? _busyAlertId;
  bool _isMarkingAllRead = false;
  Timer? _visibilityRefreshTimer;

  @override
  void initState() {
    super.initState();
    _alertsFuture = _fetchAlerts();
    _visibilityRefreshTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) {
        if (mounted) {
          setState(() {});
        }
      },
    );
  }

  @override
  void didUpdateWidget(covariant DoctorAlertsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSeed != widget.refreshSeed) {
      _refresh();
    }
  }

  @override
  void dispose() {
    _visibilityRefreshTimer?.cancel();
    super.dispose();
  }

  Future<List<ReminderSummary>> _fetchAlerts() async {
    final items = await widget.doctorService.fetchAlertSummaries();
    if (mounted) {
      _cachedAlerts = items;
      _hasLoadedAlerts = true;
    }
    return items;
  }

  Future<void> _refresh() async {
    final nextFuture = _fetchAlerts();
    setState(() {
      _alertsFuture = nextFuture;
    });
    await nextFuture;
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      return error.detail;
    }
    return 'We could not load doctor alerts right now.';
  }

  Future<void> _updateAlertStatus(
    ReminderSummary alert,
    String status,
    String successMessage,
  ) async {
    final previousAlerts = List<ReminderSummary>.from(_cachedAlerts);
    final optimisticAlerts = _cachedAlerts
        .map((item) => item.id == alert.id ? item.copyWith(status: status) : item)
        .toList(growable: false);

    setState(() {
      _cachedAlerts = optimisticAlerts;
      _busyAlertId = alert.id;
      _message = null;
      _messageIsError = false;
    });

    try {
      await widget.doctorService.updateAlert(
        alertId: alert.id,
        status: status,
      );
      await _refresh();
      if (!mounted) {
        return;
      }
      setState(() {
        _message = successMessage;
        _messageIsError = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _cachedAlerts = previousAlerts;
        _message = _friendlyError(error);
        _messageIsError = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _busyAlertId = null;
        });
      }
    }
  }

  Future<void> _markAllAsRead(List<ReminderSummary> alerts) async {
    final pending = alerts.where((item) => item.status == 'pending').toList();
    if (pending.isEmpty) {
      return;
    }

    final previousAlerts = List<ReminderSummary>.from(_cachedAlerts);
    final pendingIds = pending.map((item) => item.id).toSet();
    setState(() {
      _isMarkingAllRead = true;
      _cachedAlerts = _cachedAlerts
          .map(
            (item) => pendingIds.contains(item.id)
                ? item.copyWith(status: 'read')
                : item,
          )
          .toList(growable: false);
      _message = null;
      _messageIsError = false;
    });

    try {
      for (final alert in pending) {
        await widget.doctorService.updateAlert(
          alertId: alert.id,
          status: 'read',
        );
      }
      await _refresh();
      if (!mounted) {
        return;
      }
      setState(() {
        _message = 'All pending alerts marked as read.';
        _messageIsError = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _cachedAlerts = previousAlerts;
        _message = _friendlyError(error);
        _messageIsError = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isMarkingAllRead = false;
        });
      }
    }
  }

  List<ReminderSummary> _sortedAlerts(List<ReminderSummary> alerts) {
    final sorted = List<ReminderSummary>.from(alerts);
    sorted.sort((left, right) {
      final statusCompare = _statusRank(left.status).compareTo(_statusRank(right.status));
      if (statusCompare != 0) {
        return statusCompare;
      }
      final leftDate = DateTime.tryParse(left.remindAt) ?? DateTime(1970);
      final rightDate = DateTime.tryParse(right.remindAt) ?? DateTime(1970);
      return rightDate.compareTo(leftDate);
    });
    return sorted;
  }

  List<ReminderSummary> _visibleAlerts(List<ReminderSummary> alerts) {
    return alerts
        .where(
          (alert) =>
              alert.status.toLowerCase() != 'dismissed' &&
              !_isExpiredAlert(alert),
        )
        .toList(growable: false);
  }

  bool _isExpiredAlert(ReminderSummary alert) {
    final appointmentDateTime = _appointmentStartDateTime(alert);
    if (appointmentDateTime != null) {
      return !appointmentDateTime.isAfter(DateTime.now());
    }

    final remindAt = DateTime.tryParse(alert.remindAt)?.toLocal();
    if (remindAt != null) {
      return !remindAt.isAfter(DateTime.now());
    }

    return false;
  }

  DateTime? _appointmentStartDateTime(ReminderSummary alert) {
    final date = alert.appointmentDate.trim();
    final startTime = alert.startTime.trim();
    if (date.isEmpty || startTime.isEmpty) {
      return null;
    }
    return DateTime.tryParse('${date}T$startTime');
  }

  int _statusRank(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 0;
      case 'read':
        return 1;
      case 'dismissed':
        return 2;
      default:
        return 5;
    }
  }

  ReminderSummary? _latestActiveAlert(List<ReminderSummary> alerts) {
    for (final alert in alerts) {
      if (alert.status != 'dismissed') {
        return alert;
      }
    }
    return null;
  }

  ({Color background, Color foreground}) _statusColors(String status) {
    switch (status.toLowerCase()) {
      case 'read':
        return (
          background: const Color(0xFFF0F2F5),
          foreground: const Color(0xFF667085),
        );
      case 'dismissed':
        return (
          background: const Color(0xFFF2F4F7),
          foreground: const Color(0xFF475467),
        );
      case 'pending':
      default:
        return (
          background: const Color(0xFFE6EFFF),
          foreground: const Color(0xFF4E7FE8),
        );
    }
  }

  ({Color background, Color foreground, IconData icon}) _typeStyle(String type) {
    switch (type) {
      case 'appointment_cancelled':
        return (
          background: const Color(0xFFFEE4E2),
          foreground: const Color(0xFFB42318),
          icon: Icons.event_busy_rounded,
        );
      case 'appointment_rescheduled':
        return (
          background: const Color(0xFFFFF4E5),
          foreground: const Color(0xFFB54708),
          icon: Icons.update_rounded,
        );
      case 'new_booking':
      default:
        return (
          background: const Color(0xFFE8FBF4),
          foreground: const Color(0xFF067647),
          icon: Icons.event_available_rounded,
        );
    }
  }

  String _friendlyPostedAt(String value) {
    final parsed = DateTime.tryParse(value)?.toLocal();
    if (parsed == null) {
      return value;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(parsed.year, parsed.month, parsed.day);
    final difference = target.difference(today).inDays;

    final timeLabel = _formatTime(parsed);
    if (difference == 0) {
      return 'Today - $timeLabel';
    }
    if (difference == -1) {
      return 'Yesterday - $timeLabel';
    }
    return '${_monthName(parsed.month)} ${parsed.day} - $timeLabel';
  }

  String _appointmentSummary(ReminderSummary alert) {
    final parsed = DateTime.tryParse(alert.appointmentDate);
    final dateLabel = parsed == null
        ? alert.appointmentDate
        : '${_monthName(parsed.month)} ${parsed.day}, ${parsed.year}';
    return '$dateLabel   ${alert.startTime}';
  }

  String _formatTime(DateTime value) {
    final hour = value.hour == 0
        ? 12
        : value.hour > 12
            ? value.hour - 12
            : value.hour;
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  String _monthName(int month) {
    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month];
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ReminderSummary>>(
      future: _alertsFuture,
      builder: (context, snapshot) {
        final allAlerts = _sortedAlerts(snapshot.data ?? _cachedAlerts);
        final alerts = _visibleAlerts(allAlerts);
        final latestAlert = _latestActiveAlert(alerts);
        final hasVisibleAlerts = _hasLoadedAlerts || snapshot.data != null;
        final isRefreshingWithVisibleData =
            snapshot.connectionState != ConnectionState.done && hasVisibleAlerts;

        if (snapshot.connectionState != ConnectionState.done && !hasVisibleAlerts) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError && !hasVisibleAlerts) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 42,
                    color: Color(0xFFB42318),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _friendlyError(snapshot.error!),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: _refresh,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            key: const ValueKey('doctor-alerts-screen'),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            children: [
              if (isRefreshingWithVisibleData) ...[
                const LinearProgressIndicator(
                  minHeight: 3,
                  color: AppTheme.brandBlue,
                  backgroundColor: Color(0xFFDCE8FF),
                ),
                const SizedBox(height: 14),
              ],
              const Text(
                'Doctor Alerts',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.brandBlueDark,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Stay on top of new bookings, cancellations, and reschedules tied to your clinic schedule.',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  height: 1.4,
                ),
              ),
              if (_message != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _messageIsError
                        ? const Color(0xFFFEE4E2)
                        : const Color(0xFFE8FBF4),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    _message!,
                    style: TextStyle(
                      color: _messageIsError
                          ? const Color(0xFFB42318)
                          : const Color(0xFF067647),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              if (latestAlert != null) ...[
                _DoctorAlertHero(
                  alert: latestAlert,
                  appointmentSummary: _appointmentSummary(latestAlert),
                  typeStyle: _typeStyle(latestAlert.reminderType),
                ),
                const SizedBox(height: 22),
              ],
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'ALERTS',
                      style: TextStyle(
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1D2939),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _isMarkingAllRead ? null : () => _markAllAsRead(alerts),
                    child: Text(
                      _isMarkingAllRead ? 'Updating...' : 'Mark all as read',
                      style: const TextStyle(
                        color: AppTheme.brandBlue,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (alerts.isEmpty)
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.notifications_none_rounded,
                        size: 42,
                        color: AppTheme.brandBlue,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'No doctor alerts yet',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.brandBlueDark,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'New patient bookings and schedule changes linked to your profile will appear here. Dismissed alerts stay hidden.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                )
              else
                ...alerts.map(
                  (alert) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _DoctorAlertCard(
                      alert: alert,
                      isBusy: _busyAlertId == alert.id,
                      statusColors: _statusColors(alert.status),
                      typeStyle: _typeStyle(alert.reminderType),
                      postedAtLabel: _friendlyPostedAt(alert.remindAt),
                      onMarkRead: alert.status == 'pending'
                          ? () => _updateAlertStatus(
                                alert,
                                'read',
                                'Alert marked as read.',
                              )
                          : null,
                      onDismiss: alert.status == 'dismissed'
                          ? null
                          : () => _updateAlertStatus(
                                alert,
                                'dismissed',
                                'Alert dismissed.',
                              ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _DoctorAlertHero extends StatelessWidget {
  const _DoctorAlertHero({
    required this.alert,
    required this.appointmentSummary,
    required this.typeStyle,
  });

  final ReminderSummary alert;
  final String appointmentSummary;
  final ({Color background, Color foreground, IconData icon}) typeStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [Color(0xFF4B8FF5), Color(0xFF73A8F7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -8,
            right: -16,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'LATEST ALERT',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                alert.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  GenderPortrait(
                    gender: alert.patientGender,
                    maleAssetPath: 'assets/nav/profile_boy_tryout.png',
                    femaleAssetPath: 'assets/nav/profile_girl_tryout.png',
                    width: 36,
                    height: 36,
                    fallbackBackgroundColor: Colors.white24,
                    fallbackIconColor: Colors.white,
                    fallbackIconSize: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${alert.patientName ?? 'Patient'}   $appointmentSummary',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(typeStyle.icon, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    alert.reminderType.replaceAll('_', ' ').toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DoctorAlertCard extends StatelessWidget {
  const _DoctorAlertCard({
    required this.alert,
    required this.isBusy,
    required this.statusColors,
    required this.typeStyle,
    required this.postedAtLabel,
    this.onMarkRead,
    this.onDismiss,
  });

  final ReminderSummary alert;
  final bool isBusy;
  final ({Color background, Color foreground}) statusColors;
  final ({Color background, Color foreground, IconData icon}) typeStyle;
  final String postedAtLabel;
  final VoidCallback? onMarkRead;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColors.background,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  alert.status.toUpperCase(),
                  style: TextStyle(
                    color: statusColors.foreground,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: typeStyle.background,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(typeStyle.icon, size: 14, color: typeStyle.foreground),
                    const SizedBox(width: 6),
                    Text(
                      _typeLabel(alert.reminderType),
                      style: TextStyle(
                        color: typeStyle.foreground,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            alert.title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: AppTheme.brandBlueDark,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            alert.message,
            style: const TextStyle(
              color: AppTheme.textMuted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          Row(
            children: [
              GenderPortrait(
                gender: alert.patientGender,
                maleAssetPath: 'assets/nav/profile_boy_tryout.png',
                femaleAssetPath: 'assets/nav/profile_girl_tryout.png',
                width: 44,
                height: 44,
                fallbackBackgroundColor: const Color(0xFFE8F0FF),
                fallbackIconColor: AppTheme.brandBlue,
                fallbackIconSize: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alert.patientName ?? 'Patient',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D2939),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${alert.departmentName}   ${alert.appointmentDate}   ${alert.startTime}',
                      style: const TextStyle(
                        color: Color(0xFF98A2B3),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 18,
                color: AppTheme.brandBlue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Posted $postedAtLabel',
                  style: const TextStyle(
                    color: Color(0xFF475467),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: isBusy ? null : onMarkRead,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF4B8FF5),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: Text(
                    isBusy && onMarkRead != null ? 'Updating...' : 'Mark Read',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: isBusy ? null : onDismiss,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFD0D5DD)),
                    foregroundColor: const Color(0xFF667085),
                    minimumSize: const Size(0, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: Text(
                    isBusy && onDismiss != null ? 'Updating...' : 'Dismiss',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _typeLabel(String value) {
    switch (value) {
      case 'appointment_cancelled':
        return 'CANCELLED';
      case 'appointment_rescheduled':
        return 'RESCHEDULED';
      case 'new_booking':
      default:
        return 'BOOKED';
    }
  }
}
