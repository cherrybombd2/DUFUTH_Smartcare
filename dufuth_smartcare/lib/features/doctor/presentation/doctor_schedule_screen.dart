import 'package:flutter/material.dart';

import '../../../core/models/availability_slot.dart';
import '../../../core/models/doctor_appointment_summary.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/doctor_service.dart';
import '../../../core/theme/app_theme.dart';
import 'doctor_appointment_detail_screen.dart';

class DoctorScheduleScreen extends StatefulWidget {
  const DoctorScheduleScreen({
    super.key,
    required this.doctorService,
    this.refreshSeed = 0,
  });

  final DoctorService doctorService;
  final int refreshSeed;

  @override
  State<DoctorScheduleScreen> createState() => _DoctorScheduleScreenState();
}

class _DoctorScheduleScreenState extends State<DoctorScheduleScreen> {
  late Future<_DoctorScheduleData> _scheduleFuture;
  List<AvailabilitySlot> _cachedSlots = const [];
  Map<String, DoctorAppointmentSummary> _cachedAppointmentsById = const {};
  bool _hasLoadedSlots = false;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _scheduleFuture = _fetchScheduleData();
  }

  @override
  void didUpdateWidget(covariant DoctorScheduleScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSeed != widget.refreshSeed) {
      _refresh();
    }
  }

  Future<_DoctorScheduleData> _fetchScheduleData() async {
    final date = _dateValue(_selectedDate);
    final results = await Future.wait([
      widget.doctorService.fetchScheduleSlots(date: date),
      widget.doctorService.fetchAppointmentSummaries(date: date),
    ]);
    final items = results[0] as List<AvailabilitySlot>;
    final appointments = results[1] as List<DoctorAppointmentSummary>;
    final appointmentsById = {
      for (final item in appointments) item.id: item,
    };
    if (mounted) {
      _cachedSlots = items;
      _cachedAppointmentsById = appointmentsById;
      _hasLoadedSlots = true;
    }
    return _DoctorScheduleData(
      slots: items,
      appointmentsById: appointmentsById,
    );
  }

  Future<void> _refresh() async {
    final nextFuture = _fetchScheduleData();
    setState(() {
      _scheduleFuture = nextFuture;
    });
    await nextFuture;
  }

  Future<void> _openBookedSlot(AvailabilitySlot slot) async {
    final appointmentId = slot.appointmentId?.trim() ?? '';
    if (appointmentId.isEmpty) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Appointment details are not available for this slot yet.'),
        ),
      );
      return;
    }

    try {
      final detail = await widget.doctorService.fetchAppointmentDetail(appointmentId);
      if (!mounted) {
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => DoctorAppointmentDetailScreen(
            appointment: detail,
            doctorService: widget.doctorService,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      final message = _friendlyError(error);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      _selectedDate = picked;
      _scheduleFuture = _fetchScheduleData();
    });
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      return error.detail;
    }
    return 'We could not load your schedule right now.';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_DoctorScheduleData>(
      future: _scheduleFuture,
      builder: (context, snapshot) {
        final scheduleData = snapshot.data;
        final slots = scheduleData?.slots ?? _cachedSlots;
        final appointmentsById =
            scheduleData?.appointmentsById ?? _cachedAppointmentsById;
        final hasVisibleSlots = _hasLoadedSlots || snapshot.data != null;
        final isRefreshingWithVisibleData =
            snapshot.connectionState != ConnectionState.done && hasVisibleSlots;

        if (snapshot.connectionState != ConnectionState.done && !hasVisibleSlots) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError && !hasVisibleSlots) {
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

        final grouped = _groupByStatus(slots);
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
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'My Schedule',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.brandBlueDark,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_month_rounded),
                    label: Text(_dateLabel(_selectedDate)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Review your available, booked, and blocked slots for the selected day.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _ScheduleMetricCard(
                      label: 'Booked',
                      value: '${grouped.booked.length}',
                      color: const Color(0xFFEAF2FF),
                      accent: AppTheme.brandBlue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ScheduleMetricCard(
                      label: 'Available',
                      value: '${grouped.available.length}',
                      color: const Color(0xFFE8FBF4),
                      accent: const Color(0xFF067647),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ScheduleMetricCard(
                      label: 'Blocked',
                      value: '${grouped.blocked.length}',
                      color: const Color(0xFFFFF4E5),
                      accent: const Color(0xFFB54708),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (slots.isEmpty)
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 42,
                        color: AppTheme.brandBlue,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'No slots for this date',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.brandBlueDark,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'When admin assigns availability to your profile, your working schedule will appear here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                )
              else ...[
                if (grouped.booked.isNotEmpty)
                  _ScheduleSection(
                    title: 'Booked',
                    slots: grouped.booked,
                    chipColor: const Color(0xFFEAF2FF),
                    chipTextColor: AppTheme.brandBlue,
                    onSlotTap: _openBookedSlot,
                    appointmentsById: appointmentsById,
                  ),
                if (grouped.available.isNotEmpty)
                  _ScheduleSection(
                    title: 'Available',
                    slots: grouped.available,
                    chipColor: const Color(0xFFE8FBF4),
                    chipTextColor: const Color(0xFF067647),
                  ),
                if (grouped.blocked.isNotEmpty)
                  _ScheduleSection(
                    title: 'Blocked',
                    slots: grouped.blocked,
                    chipColor: const Color(0xFFFFF4E5),
                    chipTextColor: const Color(0xFFB54708),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  ({List<AvailabilitySlot> booked, List<AvailabilitySlot> available, List<AvailabilitySlot> blocked})
      _groupByStatus(List<AvailabilitySlot> slots) {
    final booked = <AvailabilitySlot>[];
    final available = <AvailabilitySlot>[];
    final blocked = <AvailabilitySlot>[];
    for (final slot in slots) {
      switch (slot.status.toLowerCase()) {
        case 'booked':
          booked.add(slot);
          break;
        case 'blocked':
          blocked.add(slot);
          break;
        default:
          available.add(slot);
      }
    }
    return (booked: booked, available: available, blocked: blocked);
  }

  String _dateValue(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  String _dateLabel(DateTime value) {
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
    return '${months[value.month]} ${value.day}';
  }
}

class _ScheduleMetricCard extends StatelessWidget {
  const _ScheduleMetricCard({
    required this.label,
    required this.value,
    required this.color,
    required this.accent,
  });

  final String label;
  final String value;
  final Color color;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleSection extends StatelessWidget {
  const _ScheduleSection({
    required this.title,
    required this.slots,
    required this.chipColor,
    required this.chipTextColor,
    this.onSlotTap,
    this.appointmentsById = const {},
  });

  final String title;
  final List<AvailabilitySlot> slots;
  final Color chipColor;
  final Color chipTextColor;
  final Future<void> Function(AvailabilitySlot slot)? onSlotTap;
  final Map<String, DoctorAppointmentSummary> appointmentsById;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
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
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.brandBlueDark,
              ),
            ),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: slots.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final slot = slots[index];
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: onSlotTap == null ? null : () => onSlotTap!(slot),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${slot.startTime} - ${slot.endTime}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                _patientNameWidget(slot),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (onSlotTap != null) ...[
                                const Icon(
                                  Icons.open_in_new_rounded,
                                  size: 18,
                                  color: AppTheme.textMuted,
                                ),
                                const SizedBox(height: 8),
                              ],
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: chipColor,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  slot.status.toUpperCase(),
                                  style: TextStyle(
                                    color: chipTextColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String? _patientNameForSlot(AvailabilitySlot slot) {
    final appointmentId = slot.appointmentId?.trim() ?? '';
    if (appointmentId.isEmpty) {
      return null;
    }
    final appointment = appointmentsById[appointmentId];
    final patientName = appointment?.patientName.trim() ?? '';
    return patientName.isEmpty ? null : patientName;
  }

  Widget _patientNameWidget(AvailabilitySlot slot) {
    final patientName = _patientNameForSlot(slot);
    if (patientName == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        patientName,
        style: const TextStyle(
          color: AppTheme.textMuted,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _DoctorScheduleData {
  const _DoctorScheduleData({
    required this.slots,
    required this.appointmentsById,
  });

  final List<AvailabilitySlot> slots;
  final Map<String, DoctorAppointmentSummary> appointmentsById;
}
