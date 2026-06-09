import 'package:flutter/material.dart';

import '../../../core/models/admin_appointment_summary.dart';
import '../../../core/models/department.dart';
import '../../../core/models/doctor.dart';
import '../../../core/services/admin_service.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_theme.dart';
import 'admin_page_header.dart';

enum _AppointmentViewFilter {
  upcoming,
  past,
  cancelled,
  all,
}

class AdminAppointmentsScreen extends StatefulWidget {
  const AdminAppointmentsScreen({
    super.key,
    required this.adminService,
  });

  final AdminService adminService;

  @override
  State<AdminAppointmentsScreen> createState() => _AdminAppointmentsScreenState();
}

class _AdminAppointmentsScreenState extends State<AdminAppointmentsScreen> {
  late Future<_AdminAppointmentsData> _screenFuture;
  _AdminAppointmentsData? _cachedData;
  String? _selectedDepartmentId;
  String? _selectedDoctorId;
  DateTime? _selectedDate;
  _AppointmentViewFilter _selectedViewFilter = _AppointmentViewFilter.upcoming;

  @override
  void initState() {
    super.initState();
    _screenFuture = _loadData();
  }

  Future<_AdminAppointmentsData> _loadData() async {
    final results = await Future.wait<Object>([
      widget.adminService.fetchDepartments(),
      widget.adminService.fetchDoctors(),
      widget.adminService.fetchAppointmentSummaries(
        departmentId: _selectedDepartmentId,
        doctorId: _selectedDoctorId,
        date: _selectedDate == null ? null : _formatDate(_selectedDate!),
      ),
    ]);
    final departments = results[0] as List<Department>;
    final doctors = results[1] as List<Doctor>;
    final appointments = results[2] as List<AdminAppointmentSummary>;
    final data = _AdminAppointmentsData(
      departments: departments,
      doctors: doctors,
      appointments: appointments,
    );
    if (mounted) {
      _cachedData = data;
    }
    return data;
  }

  Future<void> _refresh() async {
    final nextFuture = _loadData();
    setState(() {
      _screenFuture = nextFuture;
    });
    await nextFuture;
  }

  Future<void> _pickFilterDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      _selectedDate = picked;
    });
    await _refresh();
  }

  List<Doctor> _filterDoctorsForDepartment(
    List<Doctor> doctors,
    String? departmentId,
  ) {
    if (departmentId == null || departmentId.isEmpty) {
      return doctors;
    }
    return doctors.where((item) => item.departmentId == departmentId).toList();
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      return error.detail;
    }
    return 'We could not load appointments right now.';
  }

  String _formatDate(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  String _friendlyDate(String rawDate) {
    final parsed = DateTime.tryParse(rawDate);
    if (parsed == null) {
      return rawDate;
    }
    return '${_monthName(parsed.month)} ${parsed.day}, ${parsed.year}';
  }


  String _monthName(int month) {
    const months = <String>[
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
    return months[month - 1];
  }

  bool _isPastAppointment(AdminAppointmentSummary appointment) {
    final appointmentEnd = DateTime.tryParse(
      '${appointment.appointmentDate}T${appointment.endTime}',
    );
    if (appointmentEnd != null) {
      return !appointmentEnd.isAfter(DateTime.now());
    }

    final appointmentDate = DateTime.tryParse(appointment.appointmentDate);
    if (appointmentDate == null) {
      return false;
    }

    final today = DateTime.now();
    final normalizedAppointmentDate = DateTime(
      appointmentDate.year,
      appointmentDate.month,
      appointmentDate.day,
    );
    final normalizedToday = DateTime(today.year, today.month, today.day);
    return normalizedAppointmentDate.isBefore(normalizedToday);
  }

  _AppointmentViewMetrics _buildViewMetrics(
    List<AdminAppointmentSummary> appointments,
  ) {
    final upcoming = <AdminAppointmentSummary>[];
    final past = <AdminAppointmentSummary>[];
    final cancelled = <AdminAppointmentSummary>[];

    for (final appointment in appointments) {
      final isCancelled = appointment.status == 'cancelled';
      final isPast = _isPastAppointment(appointment);

      if (isCancelled) {
        cancelled.add(appointment);
      } else if (isPast) {
        past.add(appointment);
      } else {
        upcoming.add(appointment);
      }
    }

    int sortAscending(
      AdminAppointmentSummary left,
      AdminAppointmentSummary right,
    ) {
      final leftDateTime =
          DateTime.tryParse('${left.appointmentDate}T${left.startTime}') ??
              DateTime(2100);
      final rightDateTime =
          DateTime.tryParse('${right.appointmentDate}T${right.startTime}') ??
              DateTime(2100);
      return leftDateTime.compareTo(rightDateTime);
    }

    int sortDescending(
      AdminAppointmentSummary left,
      AdminAppointmentSummary right,
    ) =>
        sortAscending(right, left);

    upcoming.sort(sortAscending);
    past.sort(sortDescending);
    cancelled.sort(sortDescending);

    final allAppointments = [
      ...upcoming,
      ...past,
      ...cancelled,
    ]..sort(sortAscending);

    return _AppointmentViewMetrics(
      upcoming: upcoming,
      past: past,
      cancelled: cancelled,
      all: allAppointments,
    );
  }

  String _emptyStateMessage() {
    switch (_selectedViewFilter) {
      case _AppointmentViewFilter.upcoming:
        return 'There are no upcoming appointments matching the current filters.';
      case _AppointmentViewFilter.past:
        return 'There are no past appointments matching the current filters.';
      case _AppointmentViewFilter.cancelled:
        return 'There are no cancelled appointments matching the current filters.';
      case _AppointmentViewFilter.all:
        return 'Try changing your filters or wait for new bookings to come in.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FF),
      appBar: AppBar(
        title: const Text('Manage Appointments'),
      ),
      body: FutureBuilder<_AdminAppointmentsData>(
        future: _screenFuture,
        builder: (context, snapshot) {
          final data = snapshot.data ?? _cachedData;
          final hasVisibleData = data != null;
          final isRefreshingWithVisibleData =
              snapshot.connectionState != ConnectionState.done && hasVisibleData;

          if (snapshot.connectionState != ConnectionState.done && !hasVisibleData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError && !hasVisibleData) {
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

          final dataResolved = data!;
          final doctorsForFilter = _filterDoctorsForDepartment(
            dataResolved.doctors,
            _selectedDepartmentId,
          );
          final viewMetrics = _buildViewMetrics(dataResolved.appointments);
          final visibleAppointments = switch (_selectedViewFilter) {
            _AppointmentViewFilter.upcoming => viewMetrics.upcoming,
            _AppointmentViewFilter.past => viewMetrics.past,
            _AppointmentViewFilter.cancelled => viewMetrics.cancelled,
            _AppointmentViewFilter.all => viewMetrics.all,
          };

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 100),
              children: [
                if (isRefreshingWithVisibleData) ...[
                  const LinearProgressIndicator(
                    minHeight: 3,
                    color: AppTheme.brandBlue,
                    backgroundColor: Color(0xFFDCE8FF),
                  ),
                  const SizedBox(height: 14),
                ],
                const AdminPageHeader(
                  title: 'Appointments',
                  description:
                      'Review active bookings first, then switch to past, cancelled, or full history when needed.',
                  assetPath: 'assets/nav/dashboard_calendar.png',
                  iconTint: Color(0xFFF1EDFF),
                ),
                const SizedBox(height: 18),
                Container(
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
                      const Text(
                        'Filters',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: AppTheme.brandBlueDark,
                        ),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedDepartmentId,
                        decoration: const InputDecoration(labelText: 'Department'),
                        items: [
                          const DropdownMenuItem<String>(
                            value: '',
                            child: Text('All Departments'),
                          ),
                          ...dataResolved.departments.map(
                            (department) => DropdownMenuItem<String>(
                              value: department.id,
                              child: Text(department.name),
                            ),
                          ),
                        ],
                        onChanged: (value) async {
                          setState(() {
                            _selectedDepartmentId =
                                value == null || value.isEmpty ? null : value;
                            if (_selectedDoctorId != null &&
                                !_filterDoctorsForDepartment(
                                  dataResolved.doctors,
                                  _selectedDepartmentId,
                                ).any((item) => item.id == _selectedDoctorId)) {
                              _selectedDoctorId = null;
                            }
                          });
                          await _refresh();
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedDoctorId,
                        decoration: const InputDecoration(labelText: 'Doctor'),
                        items: [
                          const DropdownMenuItem<String>(
                            value: '',
                            child: Text('All Doctors'),
                          ),
                          ...doctorsForFilter.map(
                            (doctor) => DropdownMenuItem<String>(
                              value: doctor.id,
                              child: Text(doctor.fullName),
                            ),
                          ),
                        ],
                        onChanged: (value) async {
                          setState(() {
                            _selectedDoctorId =
                                value == null || value.isEmpty ? null : value;
                          });
                          await _refresh();
                        },
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCE8FF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _AppointmentFilterChip(
                                label: 'Upcoming',
                                count: viewMetrics.upcoming.length,
                                isSelected:
                                    _selectedViewFilter == _AppointmentViewFilter.upcoming,
                                onTap: () {
                                  setState(() {
                                    _selectedViewFilter = _AppointmentViewFilter.upcoming;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _AppointmentFilterChip(
                                label: 'Past',
                                count: viewMetrics.past.length,
                                isSelected:
                                    _selectedViewFilter == _AppointmentViewFilter.past,
                                onTap: () {
                                  setState(() {
                                    _selectedViewFilter = _AppointmentViewFilter.past;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _AppointmentFilterChip(
                                label: 'Cancelled',
                                count: viewMetrics.cancelled.length,
                                isSelected:
                                    _selectedViewFilter == _AppointmentViewFilter.cancelled,
                                onTap: () {
                                  setState(() {
                                    _selectedViewFilter = _AppointmentViewFilter.cancelled;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _AppointmentFilterChip(
                                label: 'All',
                                count: viewMetrics.all.length,
                                isSelected:
                                    _selectedViewFilter == _AppointmentViewFilter.all,
                                onTap: () {
                                  setState(() {
                                    _selectedViewFilter = _AppointmentViewFilter.all;
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _pickFilterDate,
                              icon: const Icon(Icons.calendar_month_rounded),
                              label: Text(
                                _selectedDate == null
                                    ? 'Filter by Date'
                                    : _friendlyDate(_formatDate(_selectedDate!)),
                              ),
                            ),
                          ),
                          if (_selectedDate != null) ...[
                            const SizedBox(width: 12),
                            IconButton.filledTonal(
                              onPressed: () async {
                                setState(() {
                                  _selectedDate = null;
                                });
                                await _refresh();
                              },
                              icon: const Icon(Icons.close_rounded),
                              tooltip: 'Clear date filter',
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (visibleAppointments.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.event_busy_rounded,
                          size: 42,
                          color: AppTheme.brandBlue,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No appointments found',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.brandBlueDark,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          _emptyStateMessage(),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: visibleAppointments.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final appointment = visibleAppointments[index];
                      return _AdminAppointmentCard(
                        appointment: appointment,
                        friendlyDate: _friendlyDate(appointment.appointmentDate),
                        isPast: _isPastAppointment(appointment),
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AppointmentFilterChip extends StatelessWidget {
  const _AppointmentFilterChip({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? Colors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            '$label ($count)',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? AppTheme.brandBlueDark : AppTheme.textMuted,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminAppointmentsData {
  const _AdminAppointmentsData({
    required this.departments,
    required this.doctors,
    required this.appointments,
  });

  final List<Department> departments;
  final List<Doctor> doctors;
  final List<AdminAppointmentSummary> appointments;
}

class _AppointmentViewMetrics {
  const _AppointmentViewMetrics({
    required this.upcoming,
    required this.past,
    required this.cancelled,
    required this.all,
  });

  final List<AdminAppointmentSummary> upcoming;
  final List<AdminAppointmentSummary> past;
  final List<AdminAppointmentSummary> cancelled;
  final List<AdminAppointmentSummary> all;
}

class _AdminAppointmentCard extends StatelessWidget {
  const _AdminAppointmentCard({
    required this.appointment,
    required this.friendlyDate,
    required this.isPast,
  });

  final AdminAppointmentSummary appointment;
  final String friendlyDate;
  final bool isPast;

  @override
  Widget build(BuildContext context) {
    final isCancelled = appointment.status == 'cancelled';
    final badgeLabel = isCancelled
        ? 'CANCELLED'
        : isPast
            ? 'PAST'
            : 'BOOKED';
    final badgeBackground = isCancelled
        ? const Color(0xFFFEE4E2)
        : isPast
            ? const Color(0xFFFFF4E5)
            : const Color(0xFFE8FBF4);
    final badgeText = isCancelled
        ? const Color(0xFFB42318)
        : isPast
            ? const Color(0xFFB54708)
            : const Color(0xFF067647);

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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: badgeBackground,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    color: badgeText,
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
          const SizedBox(height: 8),
          Text(
            '$friendlyDate - ${appointment.startTime} - ${appointment.endTime}',
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (isCancelled) ...[
            const SizedBox(height: 8),
            const Text(
              'This appointment has been cancelled and should not count as an upcoming visit.',
              style: TextStyle(
                color: Color(0xFFB42318),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else if (isPast) ...[
            const SizedBox(height: 8),
            const Text(
              'This appointment is now in the past and is shown here for reference.',
              style: TextStyle(
                color: Color(0xFFB54708),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
