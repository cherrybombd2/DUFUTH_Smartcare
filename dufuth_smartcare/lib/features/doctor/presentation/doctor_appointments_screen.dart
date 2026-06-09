import 'package:flutter/material.dart';

import '../../../core/models/doctor_appointment.dart';
import '../../../core/models/doctor_appointment_summary.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/doctor_service.dart';
import '../../../core/theme/app_theme.dart';
import 'doctor_appointment_detail_screen.dart';

class DoctorAppointmentsScreen extends StatefulWidget {
  const DoctorAppointmentsScreen({
    super.key,
    required this.doctorService,
  });

  final DoctorService doctorService;

  @override
  State<DoctorAppointmentsScreen> createState() => _DoctorAppointmentsScreenState();
}

class _DoctorAppointmentsScreenState extends State<DoctorAppointmentsScreen> {
  late Future<List<DoctorAppointmentSummary>> _appointmentsFuture;
  List<DoctorAppointmentSummary> _cachedAppointments = const [];
  bool _hasLoadedAppointments = false;
  String _statusFilter = '';

  @override
  void initState() {
    super.initState();
    _appointmentsFuture = _fetchAppointments();
  }

  Future<List<DoctorAppointmentSummary>> _fetchAppointments() async {
    final items = await widget.doctorService.fetchAppointmentSummaries(
      statusFilter: _statusFilter.isEmpty ? null : _statusFilter,
    );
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
    return 'We could not load your appointment list right now.';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<DoctorAppointmentSummary>>(
      future: _appointmentsFuture,
      builder: (context, snapshot) {
        final appointments = snapshot.data ?? _cachedAppointments;
        final hasVisibleAppointments =
            _hasLoadedAppointments || snapshot.data != null;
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
                'My Appointments',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.brandBlueDark,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Track the patients assigned to you and open each visit for quick context before the consultation begins.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _StatusFilterChip(
                    label: 'All',
                    selected: _statusFilter.isEmpty,
                    onSelected: () {
                      setState(() {
                        _statusFilter = '';
                        _appointmentsFuture = _fetchAppointments();
                      });
                    },
                  ),
                  _StatusFilterChip(
                    label: 'Booked',
                    selected: _statusFilter == 'booked',
                    onSelected: () {
                      setState(() {
                        _statusFilter = 'booked';
                        _appointmentsFuture = _fetchAppointments();
                      });
                    },
                  ),
                  _StatusFilterChip(
                    label: 'Cancelled',
                    selected: _statusFilter == 'cancelled',
                    onSelected: () {
                      setState(() {
                        _statusFilter = 'cancelled';
                        _appointmentsFuture = _fetchAppointments();
                      });
                    },
                  ),
                  _StatusFilterChip(
                    label: 'Completed',
                    selected: _statusFilter == 'completed',
                    onSelected: () {
                      setState(() {
                        _statusFilter = 'completed';
                        _appointmentsFuture = _fetchAppointments();
                      });
                    },
                  ),
                  _StatusFilterChip(
                    label: 'No-Show',
                    selected: _statusFilter == 'no_show',
                    onSelected: () {
                      setState(() {
                        _statusFilter = 'no_show';
                        _appointmentsFuture = _fetchAppointments();
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (appointments.isEmpty)
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.event_available_rounded,
                        size: 42,
                        color: AppTheme.brandBlue,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'No appointments here yet',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.brandBlueDark,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Once patients book a slot tied to your profile, those visits will appear here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                )
              else
                ...appointments.map(
                  (appointment) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _DoctorAppointmentCard(
                      appointment: appointment,
                      onTap: () async {
                        final navigator = Navigator.of(context);
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          final detail =
                              await widget.doctorService.fetchAppointmentDetail(
                            appointment.id,
                          );
                          if (!mounted) {
                            return;
                          }
                          final updated = await navigator.push<DoctorAppointment>(
                            MaterialPageRoute<DoctorAppointment>(
                              builder: (context) => DoctorAppointmentDetailScreen(
                                appointment: detail,
                                doctorService: widget.doctorService,
                              ),
                            ),
                          );
                          if (!mounted || updated == null) {
                            return;
                          }
                          setState(() {
                            _cachedAppointments = _cachedAppointments
                                .map(
                                  (item) => item.id == updated.id
                                      ? item.copyWith(
                                          patientName: updated.patientName,
                                          patientGender: updated.patientGender,
                                          departmentName: updated.departmentName,
                                          doctorId: updated.doctorId,
                                          doctorName: updated.doctorName,
                                          appointmentDate:
                                              updated.appointmentDate,
                                          startTime: updated.startTime,
                                          endTime: updated.endTime,
                                          status: updated.status,
                                        )
                                      : item,
                                )
                                .toList(growable: false);
                          });
                        } catch (error) {
                          if (!mounted) {
                            return;
                          }
                          final message = _friendlyError(error);
                          messenger.showSnackBar(
                            SnackBar(content: Text(message)),
                          );
                        }
                      },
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

class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: AppTheme.brandBlueSoft,
      labelStyle: TextStyle(
        color: selected ? AppTheme.brandBlueDark : AppTheme.textMuted,
        fontWeight: FontWeight.w700,
      ),
      side: BorderSide(
        color: selected ? Colors.transparent : const Color(0xFFD8E2F2),
      ),
      backgroundColor: Colors.white,
    );
  }
}

class _DoctorAppointmentCard extends StatelessWidget {
  const _DoctorAppointmentCard({
    required this.appointment,
    required this.onTap,
  });

  final DoctorAppointmentSummary appointment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = _statusTone(appointment.status);

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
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
                    appointment.patientName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: AppTheme.brandBlueDark,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: tone.background,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _statusLabel(appointment.status),
                    style: TextStyle(
                      color: tone.foreground,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              appointment.departmentName,
              style: const TextStyle(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 12),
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
                    '${_monthName(appointment.appointmentDate)} ${_dayNumber(appointment.appointmentDate)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.access_time_rounded,
                  size: 18,
                  color: AppTheme.brandBlue,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${appointment.startTime} - ${appointment.endTime}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.textMuted,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  ({Color background, Color foreground}) _statusTone(String status) {
    switch (status.toLowerCase()) {
      case 'cancelled':
        return (
          background: const Color(0xFFFEE4E2),
          foreground: const Color(0xFFB42318),
        );
      case 'completed':
        return (
          background: const Color(0xFFE8FBF4),
          foreground: const Color(0xFF067647),
        );
      case 'no_show':
        return (
          background: const Color(0xFFFFF4E5),
          foreground: const Color(0xFFB54708),
        );
      case 'booked':
      default:
        return (
          background: const Color(0xFFE8F0FF),
          foreground: const Color(0xFF155EEF),
        );
    }
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'no_show':
        return 'NO-SHOW';
      default:
        return status.toUpperCase();
    }
  }

  String _monthName(String rawValue) {
    final parsed = DateTime.tryParse(rawValue);
    if (parsed == null) {
      return rawValue;
    }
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
    return months[parsed.month];
  }

  String _dayNumber(String rawValue) {
    final parsed = DateTime.tryParse(rawValue);
    if (parsed == null) {
      return '';
    }
    return '${parsed.day}, ${parsed.year}';
  }
}
