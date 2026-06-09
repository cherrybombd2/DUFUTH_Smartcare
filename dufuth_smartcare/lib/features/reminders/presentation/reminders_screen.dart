import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/models/reminder_summary.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/booking_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/gender_portrait.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({
    super.key,
    required this.bookingService,
  });

  final BookingService bookingService;

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  late Future<List<ReminderSummary>> _remindersFuture;
  List<ReminderSummary> _cachedReminders = const [];
  bool _hasLoadedReminders = false;
  String? _message;
  bool _messageIsError = false;
  String? _busyReminderId;
  bool _isMarkingAllRead = false;
  Timer? _visibilityRefreshTimer;

  @override
  void initState() {
    super.initState();
    _remindersFuture = _fetchReminders();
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
  void dispose() {
    _visibilityRefreshTimer?.cancel();
    super.dispose();
  }

  Future<List<ReminderSummary>> _fetchReminders() async {
    final items = await widget.bookingService.fetchMyReminderSummaries();
    if (mounted) {
      _cachedReminders = items;
      _hasLoadedReminders = true;
    }
    return items;
  }

  Future<void> _refresh() async {
    final nextFuture = _fetchReminders();
    setState(() {
      _remindersFuture = nextFuture;
    });
    await nextFuture;
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      return error.detail;
    }
    return 'We could not load your reminders right now.';
  }

  Future<void> _updateReminderStatus(
    ReminderSummary reminder,
    String status,
    String successMessage,
  ) async {
    final previousReminders = List<ReminderSummary>.from(_cachedReminders);
    final optimisticReminders = _cachedReminders
        .map(
          (item) => item.id == reminder.id ? item.copyWith(status: status) : item,
        )
        .toList(growable: false);

    setState(() {
      _cachedReminders = optimisticReminders;
      _busyReminderId = reminder.id;
      _message = null;
      _messageIsError = false;
    });

    try {
      await widget.bookingService.updateReminder(
        reminderId: reminder.id,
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
        _cachedReminders = previousReminders;
        _message = _friendlyError(error);
        _messageIsError = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _busyReminderId = null;
        });
      }
    }
  }

  Future<void> _markAllAsRead(List<ReminderSummary> reminders) async {
    final pending = reminders.where((item) => item.status == 'pending').toList();
    if (pending.isEmpty) {
      return;
    }

    final previousReminders = List<ReminderSummary>.from(_cachedReminders);
    final pendingIds = pending.map((item) => item.id).toSet();
    setState(() {
      _isMarkingAllRead = true;
      _cachedReminders = _cachedReminders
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
      for (final reminder in pending) {
        await widget.bookingService.updateReminder(
          reminderId: reminder.id,
          status: 'read',
        );
      }
      await _refresh();
      if (!mounted) {
        return;
      }
      setState(() {
        _message = 'All pending reminders marked as read.';
        _messageIsError = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _cachedReminders = previousReminders;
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

  List<ReminderSummary> _sortedReminders(List<ReminderSummary> reminders) {
    final sorted = List<ReminderSummary>.from(reminders);
    sorted.sort((left, right) {
      final statusCompare = _statusRank(left.status).compareTo(_statusRank(right.status));
      if (statusCompare != 0) {
        return statusCompare;
      }

      final leftDate = DateTime.tryParse(left.remindAt) ?? DateTime(2100);
      final rightDate = DateTime.tryParse(right.remindAt) ?? DateTime(2100);
      return leftDate.compareTo(rightDate);
    });
    return sorted;
  }

  List<ReminderSummary> _visibleReminders(List<ReminderSummary> reminders) {
    return reminders
        .where((reminder) => !_isExpiredReminder(reminder))
        .toList(growable: false);
  }

  bool _isExpiredReminder(ReminderSummary reminder) {
    final appointmentDateTime = _appointmentStartDateTime(reminder);
    if (appointmentDateTime != null) {
      return !appointmentDateTime.isAfter(DateTime.now());
    }

    final remindAt = DateTime.tryParse(reminder.remindAt)?.toLocal();
    if (remindAt != null) {
      return !remindAt.isAfter(DateTime.now());
    }

    return false;
  }

  DateTime? _appointmentStartDateTime(ReminderSummary reminder) {
    final date = reminder.appointmentDate.trim();
    final startTime = reminder.startTime.trim();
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

  ReminderSummary? _nextActiveReminder(List<ReminderSummary> reminders) {
    for (final reminder in reminders) {
      if (reminder.status != 'dismissed') {
        return reminder;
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

  String _friendlyRemindAt(String value) {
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
    if (difference == 1) {
      return 'Tomorrow - $timeLabel';
    }
    return '${_monthName(parsed.month)} ${parsed.day} - $timeLabel';
  }

  String _appointmentSummary(ReminderSummary reminder) {
    final parsed = DateTime.tryParse(reminder.appointmentDate);
    final dateLabel = parsed == null
        ? reminder.appointmentDate
        : _friendlyAppointmentDate(parsed);
    return '$dateLabel   ${reminder.startTime}';
  }

  String _friendlyReminderTitle(ReminderSummary reminder) {
    final type = reminder.reminderType.trim().toLowerCase();
    if (type == 'appointment_reminder') {
      return 'Upcoming appointment reminder';
    }
    return reminder.title;
  }

  String _friendlyReminderMessage(ReminderSummary reminder) {
    final type = reminder.reminderType.trim().toLowerCase();
    if (type != 'appointment_reminder') {
      return reminder.message;
    }

    final parsed = DateTime.tryParse(reminder.appointmentDate);
    final dateLabel = parsed == null
        ? reminder.appointmentDate
        : _friendlyAppointmentDate(parsed);
    final timeLabel = _friendlyClockLabel(reminder.startTime);

    return 'You have an appointment with ${reminder.doctorName} '
        '$dateLabel at $timeLabel.';
  }

  String _friendlyAppointmentDate(DateTime parsed) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(parsed.year, parsed.month, parsed.day);
    final difference = target.difference(today).inDays;

    if (difference == 0) {
      return 'Today';
    }
    if (difference == 1) {
      return 'Tomorrow';
    }
    return '${_monthName(parsed.month)} ${parsed.day}';
  }

  String _friendlyClockLabel(String value) {
    final parsed = DateTime.tryParse('2000-01-01T${value.trim()}');
    if (parsed == null) {
      return value;
    }
    return _formatTime(parsed);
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
    final mediaQuery = MediaQuery.of(context);
    final textScale =
        mediaQuery.textScaler.scale(1).clamp(1.0, 1.1).toDouble();

    return MediaQuery(
      data: mediaQuery.copyWith(
        textScaler: TextScaler.linear(textScale),
      ),
      child: Scaffold(
        backgroundColor: AppTheme.surfacePage,
        appBar: AppBar(title: const Text('Reminders')),
        body: FutureBuilder<List<ReminderSummary>>(
          future: _remindersFuture,
          builder: (context, snapshot) {
            final reminders = _visibleReminders(
              _sortedReminders(snapshot.data ?? _cachedReminders),
            );
            final nextReminder = _nextActiveReminder(reminders);
            final hasVisibleReminders = _hasLoadedReminders || snapshot.data != null;
            final isRefreshingWithVisibleData =
                snapshot.connectionState != ConnectionState.done &&
                    hasVisibleReminders;

            if (snapshot.connectionState != ConnectionState.done &&
                !hasVisibleReminders) {
              return const AppSkeletonList(itemCount: 3);
            }

            if (snapshot.hasError && !hasVisibleReminders) {
              return AppErrorView(
                message: _friendlyError(snapshot.error!),
                onRetry: _refresh,
              );
            }

            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                key: const ValueKey('reminders-screen'),
                padding: AppTheme.pagePadding,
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
                    'Reminders',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppTheme.brandBlueDark),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Track upcoming appointment reminders and clear the ones you have already handled.',
                    style: TextStyle(
                      color: AppTheme.textMuted,
                      height: 1.4,
                    ),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 14),
                    AppStatusBanner(
                      message: _message!,
                      isError: _messageIsError,
                    ),
                  ],
                  const SizedBox(height: 18),
                  if (nextReminder != null) ...[
                    _NextAppointmentCard(
                      reminder: nextReminder,
                      appointmentSummary: _appointmentSummary(nextReminder),
                    ),
                    const SizedBox(height: 22),
                  ],
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'REMINDERS',
                          style: TextStyle(
                            letterSpacing: 0.8,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1D2939),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _isMarkingAllRead
                            ? null
                            : () => _markAllAsRead(reminders),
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
                  if (reminders.isEmpty)
                    const AppEmptyView(
                      title: 'No reminders yet',
                      message: 'Appointment reminders will appear here once you book a consultation.',
                      icon: Icons.notifications_none_rounded,
                    )
                  else
                    ...reminders.map(
                      (reminder) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _ReminderCard(
                          reminder: reminder,
                          isBusy: _busyReminderId == reminder.id,
                          statusColors: _statusColors(reminder.status),
                          remindAtLabel: _friendlyRemindAt(reminder.remindAt),
                          displayTitle: _friendlyReminderTitle(reminder),
                          displayMessage: _friendlyReminderMessage(reminder),
                          onMarkRead: reminder.status == 'pending'
                              ? () => _updateReminderStatus(
                                    reminder,
                                    'read',
                                    'Reminder marked as read.',
                                  )
                              : null,
                          onDismiss: reminder.status == 'dismissed'
                              ? null
                              : () => _updateReminderStatus(
                                    reminder,
                                    'dismissed',
                                    'Reminder dismissed.',
                                  ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _NextAppointmentCard extends StatelessWidget {
  const _NextAppointmentCard({
    required this.reminder,
    required this.appointmentSummary,
  });

  final ReminderSummary reminder;
  final String appointmentSummary;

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
                'NEXT APPOINTMENT',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                reminder.departmentName.isNotEmpty
                    ? '${reminder.departmentName} Consultation'
                    : reminder.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  GenderPortrait(
                    gender: reminder.doctorGender,
                    maleAssetPath: 'assets/profile/boy_3d.png',
                    femaleAssetPath: 'assets/profile/girl_3d.png',
                    width: 36,
                    height: 36,
                    fallbackBackgroundColor: Colors.white24,
                    fallbackIconColor: Colors.white,
                    fallbackIconSize: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '$appointmentSummary   ${reminder.doctorName}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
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

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.reminder,
    required this.isBusy,
    required this.statusColors,
    required this.remindAtLabel,
    required this.displayTitle,
    required this.displayMessage,
    this.onMarkRead,
    this.onDismiss,
  });

  final ReminderSummary reminder;
  final bool isBusy;
  final ({Color background, Color foreground}) statusColors;
  final String remindAtLabel;
  final String displayTitle;
  final String displayMessage;
  final VoidCallback? onMarkRead;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: statusColors.background,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              reminder.status.toUpperCase(),
              style: TextStyle(
                color: statusColors.foreground,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            displayTitle,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: Color(0xFF1D2939),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            displayMessage,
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
                gender: reminder.doctorGender,
                maleAssetPath: 'assets/profile/boy_3d.png',
                femaleAssetPath: 'assets/profile/girl_3d.png',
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
                      reminder.doctorName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D2939),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      reminder.departmentName,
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
                  'Posted $remindAtLabel',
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
                    minimumSize: const Size.fromHeight(46),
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
                    minimumSize: const Size.fromHeight(46),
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
}
