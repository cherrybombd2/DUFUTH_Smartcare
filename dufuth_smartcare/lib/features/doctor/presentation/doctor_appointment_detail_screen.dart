import 'package:flutter/material.dart';

import '../../../core/models/doctor_appointment.dart';
import '../../../core/services/doctor_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/gender_portrait.dart';

class DoctorAppointmentDetailScreen extends StatefulWidget {
  const DoctorAppointmentDetailScreen({
    super.key,
    required this.appointment,
    required this.doctorService,
  });

  final DoctorAppointment appointment;
  final DoctorService doctorService;

  @override
  State<DoctorAppointmentDetailScreen> createState() =>
      _DoctorAppointmentDetailScreenState();
}

class _DoctorAppointmentDetailScreenState
    extends State<DoctorAppointmentDetailScreen> {
  late DoctorAppointment _appointment;

  @override
  void initState() {
    super.initState();
    _appointment = widget.appointment;
  }

  void _handlePop() {
    Navigator.of(context).pop(_appointment);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<DoctorAppointment>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          return;
        }
        _handlePop();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F8FF),
        appBar: AppBar(
          title: const Text('Appointment Detail'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _handlePop,
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 20,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GenderPortrait(
                          gender: _appointment.patientGender,
                          maleAssetPath: 'assets/nav/profile_boy_tryout.png',
                          femaleAssetPath: 'assets/nav/profile_girl_tryout.png',
                          width: 56,
                          height: 56,
                          fallbackBackgroundColor: const Color(0xFFD7E7FF),
                          fallbackIconColor: AppTheme.brandBlue,
                          fallbackIconSize: 28,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _appointment.patientName,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.brandBlueDark,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _appointment.departmentName,
                                style: const TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        _StatusPill(status: _appointment.status),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _DetailRow(
                      icon: Icons.calendar_today_outlined,
                      label: 'Date',
                      value: _dateLabel(_appointment.appointmentDate),
                    ),
                    _DetailRow(
                      icon: Icons.access_time_rounded,
                      label: 'Time',
                      value: '${_appointment.startTime} - ${_appointment.endTime}',
                    ),
                    _DetailRow(
                      icon: Icons.person_outline_rounded,
                      label: 'Patient UID',
                      value: _appointment.patientUid,
                    ),
                    _DetailRow(
                      icon: Icons.mail_outline_rounded,
                      label: 'Email',
                      value: _appointment.patientEmail ?? 'Not provided',
                    ),
                    _DetailRow(
                      icon: Icons.call_outlined,
                      label: 'Phone',
                      value: _appointment.patientPhone ?? 'Not provided',
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7FAFF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'This appointment view is read-only for doctors. Please contact reception or an administrator if the visit status needs to be updated.',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _dateLabel(String rawValue) {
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
    return '${months[parsed.month]} ${parsed.day}, ${parsed.year}';
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.brandBlue, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final tone = _statusTone(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: tone.foreground,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }

  ({Color background, Color foreground}) _statusTone(String value) {
    switch (value.toLowerCase()) {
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
      case 'cancelled':
        return (
          background: const Color(0xFFFEE4E2),
          foreground: const Color(0xFFB42318),
        );
      case 'booked':
      default:
        return (
          background: const Color(0xFFE8F0FF),
          foreground: const Color(0xFF155EEF),
        );
    }
  }
}
