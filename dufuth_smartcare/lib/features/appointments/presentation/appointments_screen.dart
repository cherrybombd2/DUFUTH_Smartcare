import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/models/patient_appointment_summary.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/booking_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../booking/presentation/book_appointment_screen.dart';

enum _AppointmentView {
  upcoming,
  history,
}

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({
    super.key,
    required this.bookingService,
    required this.onBookNow,
    required this.onAppointmentsChanged,
    this.refreshSeed = 0,
  });

  final BookingService bookingService;
  final VoidCallback onBookNow;
  final Future<void> Function() onAppointmentsChanged;
  final int refreshSeed;

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  late Future<List<PatientAppointmentSummary>> _appointmentsFuture;
  List<PatientAppointmentSummary> _cachedAppointments = const [];
  bool _hasLoadedAppointments = false;
  String? _actionMessage;
  String? _busyAppointmentId;
  bool _actionMessageIsError = false;
  _AppointmentView _selectedView = _AppointmentView.upcoming;
  Timer? _visibilityRefreshTimer;

  @override
  void initState() {
    super.initState();
    _appointmentsFuture = _fetchAppointments();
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

  @override
  void didUpdateWidget(covariant AppointmentsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSeed != widget.refreshSeed) {
      _appointmentsFuture = _fetchAppointments();
    }
  }

  Future<List<PatientAppointmentSummary>> _fetchAppointments() async {
    final items = await widget.bookingService.fetchMyAppointmentSummaries();
    if (mounted) {
      _cachedAppointments = items;
      _hasLoadedAppointments = true;
    }
    return items;
  }

  Future<void> _refresh() async {
    final nextFuture = _fetchAppointments();
    setState(() {
      _appointmentsFuture = nextFuture;
    });
    await nextFuture;
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      return error.detail;
    }
    return 'We could not load your appointments right now.';
  }

  Future<void> _cancelAppointment(PatientAppointmentSummary appointment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Appointment?'),
        content: const Text(
          'Are you sure you want to cancel this appointment?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep Appointment'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB42318),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    final previousAppointments = List<PatientAppointmentSummary>.from(
      _cachedAppointments,
    );
    final optimisticAppointments = _cachedAppointments
        .map(
          (item) => item.id == appointment.id
              ? item.copyWith(status: 'cancelled')
              : item,
        )
        .toList(growable: false);

    setState(() {
      _cachedAppointments = optimisticAppointments;
      _busyAppointmentId = appointment.id;
      _actionMessage = null;
      _actionMessageIsError = false;
    });

    try {
      await widget.bookingService.cancelAppointment(appointment.id);
      await _refresh();
      await widget.onAppointmentsChanged();
      if (!mounted) {
        return;
      }
      setState(() {
        _actionMessage = 'Appointment cancelled successfully.';
        _actionMessageIsError = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _cachedAppointments = previousAppointments;
        _actionMessage = _friendlyError(error);
        _actionMessageIsError = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _busyAppointmentId = null;
        });
      }
    }
  }

  Future<void> _rescheduleAppointment(
    PatientAppointmentSummary appointment,
  ) async {
    final updatedAppointment = await Navigator.of(context).push<Object?>(
      MaterialPageRoute(
        builder: (context) => BookAppointmentScreen(
          bookingService: widget.bookingService,
          existingAppointment: appointment,
        ),
      ),
    );

    if (!mounted || updatedAppointment == null) {
      return;
    }

    await _refresh();
    await widget.onAppointmentsChanged();
    if (!mounted) {
      return;
    }
    setState(() {
      _actionMessage = 'Appointment rescheduled successfully.';
      _actionMessageIsError = false;
    });
  }

  List<PatientAppointmentSummary> _upcomingAppointments(
    List<PatientAppointmentSummary> appointments,
  ) {
    final sorted = appointments.where(_isVisibleAppointment).toList();
    sorted.sort((left, right) {
      final dateCompare = _sortDate(left).compareTo(_sortDate(right));
      if (dateCompare != 0) {
        return dateCompare;
      }
      return left.startTime.compareTo(right.startTime);
    });
    return sorted;
  }

  List<PatientAppointmentSummary> _historyAppointments(
    List<PatientAppointmentSummary> appointments,
  ) {
    final sorted = appointments
        .where((appointment) => !_isVisibleAppointment(appointment))
        .toList();
    sorted.sort((left, right) {
      final dateCompare = _historySortDate(right).compareTo(_historySortDate(left));
      if (dateCompare != 0) {
        return dateCompare;
      }
      return right.startTime.compareTo(left.startTime);
    });
    return sorted;
  }

  bool _isVisibleAppointment(PatientAppointmentSummary appointment) {
    if (appointment.status.toLowerCase() == 'cancelled') {
      return false;
    }

    final endDateTime = _appointmentEndDateTime(appointment);
    if (endDateTime == null) {
      return true;
    }

    return endDateTime.isAfter(DateTime.now());
  }

  DateTime _sortDate(PatientAppointmentSummary appointment) {
    final parsed = DateTime.tryParse(appointment.appointmentDate);
    return parsed ?? DateTime(2100);
  }

  DateTime _historySortDate(PatientAppointmentSummary appointment) {
    return _appointmentEndDateTime(appointment) ??
        _appointmentStartDateTime(appointment) ??
        _sortDate(appointment);
  }

  DateTime? _appointmentStartDateTime(PatientAppointmentSummary appointment) {
    final date = appointment.appointmentDate.trim();
    final startTime = appointment.startTime.trim();
    if (date.isEmpty || startTime.isEmpty) {
      return null;
    }

    return DateTime.tryParse('${date}T$startTime');
  }

  DateTime? _appointmentEndDateTime(PatientAppointmentSummary appointment) {
    final date = appointment.appointmentDate.trim();
    final endTime = appointment.endTime.trim();
    if (date.isEmpty || endTime.isEmpty) {
      return null;
    }

    return DateTime.tryParse('${date}T$endTime');
  }

  String _displayStatusLabel(
    PatientAppointmentSummary appointment, {
    required bool inHistory,
  }) {
    final rawStatus = appointment.status.toLowerCase();
    if (rawStatus == 'cancelled') {
      return 'cancelled';
    }
    if (inHistory) {
      return 'past';
    }
    return 'booked';
  }

  ({Color background, Color foreground}) _statusColors(String status) {
    switch (status.toLowerCase()) {
      case 'cancelled':
        return (
          background: const Color(0xFFFEE4E2),
          foreground: const Color(0xFFB42318),
        );
      case 'past':
        return (
          background: const Color(0xFFEFF4FF),
          foreground: const Color(0xFF175CD3),
        );
      case 'booked':
      default:
        return (
          background: const Color(0xFFE8FBF4),
          foreground: const Color(0xFF067647),
        );
    }
  }

  String _dateLabel(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      return value;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(parsed.year, parsed.month, parsed.day);
    final difference = target.difference(today).inDays;
    final month = _monthName(parsed.month);

    if (difference == 0) {
      return 'Today, $month ${parsed.day}';
    }
    if (difference == 1) {
      return 'Tomorrow, $month ${parsed.day}';
    }
    return '$month ${parsed.day}, ${parsed.year}';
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
    return FutureBuilder<List<PatientAppointmentSummary>>(
      future: _appointmentsFuture,
      builder: (context, snapshot) {
        final appointmentsFromSnapshot = snapshot.data;
        final allAppointments = appointmentsFromSnapshot ?? _cachedAppointments;
        final upcomingAppointments = _upcomingAppointments(allAppointments);
        final historyAppointments = _historyAppointments(allAppointments);
        final showingHistory = _selectedView == _AppointmentView.history;
        final appointments =
            showingHistory ? historyAppointments : upcomingAppointments;
        final hasVisibleAppointments =
            _hasLoadedAppointments || appointmentsFromSnapshot != null;
        final isRefreshingWithVisibleData =
            snapshot.connectionState != ConnectionState.done && hasVisibleAppointments;

        if (snapshot.connectionState != ConnectionState.done && !hasVisibleAppointments) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError && !hasVisibleAppointments) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Color(0xFFB42318),
                    size: 42,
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
            key: const ValueKey('appointments-screen'),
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
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Appointments',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.brandBlueDark,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: widget.onBookNow,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Book'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Review your upcoming appointments or look back at past and cancelled visits.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCE8FF),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _AppointmentsViewButton(
                        label: 'Upcoming',
                        isSelected: _selectedView == _AppointmentView.upcoming,
                        onTap: () {
                          setState(() {
                            _selectedView = _AppointmentView.upcoming;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _AppointmentsViewButton(
                        label: 'History',
                        isSelected: _selectedView == _AppointmentView.history,
                        onTap: () {
                          setState(() {
                            _selectedView = _AppointmentView.history;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),
              if (_actionMessage != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _actionMessageIsError
                        ? const Color(0xFFFEE4E2)
                        : const Color(0xFFE8FBF4),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    _actionMessage!,
                    style: TextStyle(
                      color: _actionMessageIsError
                          ? const Color(0xFFB42318)
                          : const Color(0xFF067647),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              if (appointments.isEmpty)
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.calendar_month_outlined,
                        size: 42,
                        color: AppTheme.brandBlue,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        showingHistory
                            ? 'No appointment history yet'
                            : 'No upcoming appointments',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.brandBlueDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        showingHistory
                            ? 'Past visits and cancelled appointments will appear here once you have appointment activity.'
                            : 'Your confirmed consultations will appear here once you book a time slot.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppTheme.textMuted),
                      ),
                      if (!showingHistory) ...[
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: widget.onBookNow,
                          child: const Text('Book your first appointment'),
                        ),
                      ],
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: appointments.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final appointment = appointments[index];
                    final statusLabel = _displayStatusLabel(
                      appointment,
                      inHistory: showingHistory,
                    );
                    return _AppointmentCard(
                      appointment: appointment,
                      isBusy: !showingHistory && _busyAppointmentId == appointment.id,
                      showActions: !showingHistory,
                      statusLabel: statusLabel,
                      statusColors: _statusColors(statusLabel),
                      dateLabel: _dateLabel(appointment.appointmentDate),
                      onReschedule: showingHistory || appointment.status == 'cancelled'
                          ? null
                          : () => _rescheduleAppointment(appointment),
                      onCancel: showingHistory || appointment.status == 'cancelled'
                          ? null
                          : () => _cancelAppointment(appointment),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({
    required this.appointment,
    required this.isBusy,
    required this.showActions,
    required this.statusLabel,
    required this.statusColors,
    required this.dateLabel,
    this.onReschedule,
    this.onCancel,
  });

  final PatientAppointmentSummary appointment;
  final bool isBusy;
  final bool showActions;
  final String statusLabel;
  final ({Color background, Color foreground}) statusColors;
  final String dateLabel;
  final VoidCallback? onReschedule;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final isCancelled = appointment.status == 'cancelled';
    final isPast = statusLabel.toLowerCase() == 'past';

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
              Expanded(
                child: Text(
                  appointment.doctorName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: AppTheme.brandBlueDark,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColors.background,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusLabel.toUpperCase(),
                  style: TextStyle(
                    color: statusColors.foreground,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            appointment.departmentName,
            style: const TextStyle(color: AppTheme.textMuted),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: AppTheme.brandBlue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  dateLabel,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.access_time_rounded,
                size: 18,
                color: AppTheme.brandBlue,
              ),
              const SizedBox(width: 8),
              Text(
                '${appointment.startTime} - ${appointment.endTime}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          if (showActions && !isCancelled) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.brandBlueDark,
                      side: const BorderSide(color: Color(0xFFD6E0EE)),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: isBusy ? null : onReschedule,
                    child: const Text('Reschedule'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB42318),
                      side: const BorderSide(color: Color(0xFFFDB0AC)),
                      backgroundColor: const Color(0xFFFFF0F0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: isBusy ? null : onCancel,
                    child: Text(
                      isBusy ? 'Cancelling...' : 'Cancel',
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 14),
            Text(
              isCancelled
                  ? 'This appointment was cancelled. The time slot has been released for future booking.'
                  : isPast
                      ? 'This appointment time has already passed and is now kept in your history.'
                      : 'This appointment is not currently available for changes.',
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AppointmentsViewButton extends StatelessWidget {
  const _AppointmentsViewButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: isSelected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: isSelected ? AppTheme.brandBlueDark : AppTheme.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
