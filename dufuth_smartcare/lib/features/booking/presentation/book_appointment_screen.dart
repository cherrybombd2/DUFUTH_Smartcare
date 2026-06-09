import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/models/availability_slot.dart';
import '../../../core/models/department.dart';
import '../../../core/models/doctor.dart';
import '../../../core/models/patient_appointment_summary.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/booking_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/gender_portrait.dart';

class BookAppointmentScreen extends StatefulWidget {
  const BookAppointmentScreen({
    super.key,
    required this.bookingService,
    this.existingAppointment,
  });

  final BookingService bookingService;
  final PatientAppointmentSummary? existingAppointment;

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  late Future<List<Department>> _departmentsFuture;
  late final List<DateTime> _dateOptions;
  List<Doctor> _doctors = const [];
  List<AvailabilitySlot> _slots = const [];
  Department? _selectedDepartment;
  Doctor? _selectedDoctor;
  AvailabilitySlot? _selectedSlot;
  DateTime _selectedDate = DateTime.now();
  bool _loadingDoctors = false;
  bool _loadingSlots = false;
  bool _submitting = false;
  bool _refreshingReferenceData = false;
  bool _prefillAttempted = false;
  String? _errorMessage;
  Timer? _slotVisibilityTimer;

  bool get _isReschedule => widget.existingAppointment != null;
  String? get _lockedDepartmentId => widget.existingAppointment?.departmentId;

  @override
  void initState() {
    super.initState();
    final existingAppointment = widget.existingAppointment;
    if (existingAppointment != null) {
      _selectedDate = _parseDate(existingAppointment.appointmentDate) ?? DateTime.now();
    }
    _dateOptions = _buildDateOptions();
    _departmentsFuture = _fetchDepartmentsWithOptionalPrefill();
    _slotVisibilityTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _refreshVisibleSlots(),
    );
  }

  @override
  void dispose() {
    _slotVisibilityTimer?.cancel();
    super.dispose();
  }

  Future<List<Department>> _fetchDepartmentsWithOptionalPrefill() async {
    final departments = await widget.bookingService.fetchDepartments();
    if (widget.existingAppointment != null && !_prefillAttempted) {
      Future<void>.microtask(() async {
        if (!mounted) {
          return;
        }
        await _prefillFromAppointment(departments);
      });
    }
    return departments;
  }

  Future<void> _selectDepartment(Department department) async {
    setState(() {
      _selectedDepartment = department;
      _selectedDoctor = null;
      _selectedSlot = null;
      _doctors = const [];
      _slots = const [];
      _loadingDoctors = true;
      _errorMessage = null;
    });

    try {
      final doctors = await widget.bookingService.fetchDoctors(
        departmentId: department.id,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _doctors = doctors;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = _friendlyError(error);
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingDoctors = false;
        });
      }
    }
  }

  Future<void> _selectDoctor(Doctor doctor) async {
    setState(() {
      _selectedDoctor = doctor;
      _selectedSlot = null;
      _slots = const [];
    });
    await _loadSlots();
  }

  Future<void> _prefillFromAppointment(List<Department> departments) async {
    final existingAppointment = widget.existingAppointment;
    if (_prefillAttempted || existingAppointment == null) {
      return;
    }
    _prefillAttempted = true;

    final department = _firstDepartmentById(
      departments,
      existingAppointment.departmentId,
    );
    if (department == null) {
      return;
    }

    await _selectDepartment(department);
    if (!mounted) {
      return;
    }

    final doctor = _firstDoctorById(_doctors, existingAppointment.doctorId);
    if (doctor == null) {
      return;
    }

    await _selectDoctor(doctor);
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      initialDate: _selectedDate,
    );
    if (selected == null) {
      return;
    }
    setState(() {
      _selectedDate = selected;
      _selectedSlot = null;
      _slots = const [];
    });
    if (_selectedDoctor != null) {
      await _loadSlots();
    }
  }

  Future<void> _loadSlots() async {
    final department = _selectedDepartment;
    final doctor = _selectedDoctor;
    if (department == null || doctor == null) {
      return;
    }

    setState(() {
      _loadingSlots = true;
      _errorMessage = null;
    });

    try {
      final slots = await widget.bookingService.fetchAvailableSlots(
        departmentId: department.id,
        doctorId: doctor.id,
        date: _dateLabel(_selectedDate),
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _slots = slots;
        _selectedSlot = slots.isEmpty ? null : slots.first;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = _friendlyError(error);
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingSlots = false;
        });
      }
    }
  }

  Future<void> _refreshVisibleSlots() async {
    if (!mounted || _loadingSlots || _submitting) {
      return;
    }

    final department = _selectedDepartment;
    final doctor = _selectedDoctor;
    if (department == null || doctor == null) {
      return;
    }

    final previousSlotId = _selectedSlot?.id;

    try {
      final slots = await widget.bookingService.fetchAvailableSlots(
        departmentId: department.id,
        doctorId: doctor.id,
        date: _dateLabel(_selectedDate),
      );
      if (!mounted) {
        return;
      }

      AvailabilitySlot? nextSlot;
      if (previousSlotId != null) {
        for (final slot in slots) {
          if (slot.id == previousSlotId) {
            nextSlot = slot;
            break;
          }
        }
      }
      nextSlot ??= slots.isEmpty ? null : slots.first;

      setState(() {
        _slots = slots;
        _selectedSlot = nextSlot;
      });
    } catch (_) {
      // Keep the current slot list if a background refresh fails.
    }
  }

  Future<void> _refreshReferenceData() async {
    final previousDepartmentId = _selectedDepartment?.id;
    final previousDoctorId = _selectedDoctor?.id;
    final previousSlotId = _selectedSlot?.id;

    setState(() {
      _refreshingReferenceData = true;
      _errorMessage = null;
    });

    widget.bookingService.clearReferenceCache();

    try {
      final departments = await widget.bookingService.fetchDepartments();
      if (!mounted) {
        return;
      }

      final nextDepartment = previousDepartmentId == null
          ? null
          : _firstDepartmentById(departments, previousDepartmentId);

      setState(() {
        _departmentsFuture = Future<List<Department>>.value(departments);
        _prefillAttempted = widget.existingAppointment != null;
        _selectedDepartment = nextDepartment;
        if (nextDepartment == null) {
          _selectedDoctor = null;
          _selectedSlot = null;
          _doctors = const [];
          _slots = const [];
        }
      });

      if (nextDepartment == null) {
        return;
      }

      final doctors = await widget.bookingService.fetchDoctors(
        departmentId: nextDepartment.id,
      );
      if (!mounted) {
        return;
      }

      final nextDoctor = previousDoctorId == null
          ? null
          : _firstDoctorById(doctors, previousDoctorId);

      setState(() {
        _doctors = doctors;
        _selectedDoctor = nextDoctor;
        if (nextDoctor == null) {
          _selectedSlot = null;
          _slots = const [];
        }
      });

      if (nextDoctor == null) {
        return;
      }

      final slots = await widget.bookingService.fetchAvailableSlots(
        departmentId: nextDepartment.id,
        doctorId: nextDoctor.id,
        date: _dateLabel(_selectedDate),
      );
      if (!mounted) {
        return;
      }

      AvailabilitySlot? nextSlot;
      if (previousSlotId == null) {
        nextSlot = slots.isEmpty ? null : slots.first;
      } else {
        for (final slot in slots) {
          if (slot.id == previousSlotId) {
            nextSlot = slot;
            break;
          }
        }
        nextSlot ??= slots.isEmpty ? null : slots.first;
      }

      setState(() {
        _slots = slots;
        _selectedSlot = nextSlot;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = _friendlyError(error);
      });
    } finally {
      if (mounted) {
        setState(() {
          _refreshingReferenceData = false;
        });
      }
    }
  }

  Future<void> _confirmBooking() async {
    final department = _selectedDepartment;
    final doctor = _selectedDoctor;
    final slot = _selectedSlot;
    if (department == null || doctor == null || slot == null) {
      return;
    }
    if (_slotHasElapsed(slot)) {
      setState(() {
        _errorMessage =
            'This time slot has already passed. Please choose a later time.';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final appointment = _isReschedule
          ? await widget.bookingService.rescheduleAppointment(
              appointmentId: widget.existingAppointment!.id,
              departmentId: department.id,
              doctorId: doctor.id,
              slotId: slot.id,
            )
          : await widget.bookingService.bookAppointment(
              departmentId: department.id,
              doctorId: doctor.id,
              slotId: slot.id,
            );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(appointment);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = _friendlyError(error);
      });
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      return error.detail;
    }
    return 'We could not load booking data right now.';
  }

  bool _slotHasElapsed(AvailabilitySlot slot) {
    final date = slot.date.trim();
    final endTime = slot.endTime.trim();
    if (date.isEmpty || endTime.isEmpty) {
      return false;
    }

    final slotEnd = DateTime.tryParse('${date}T$endTime');
    if (slotEnd == null) {
      return false;
    }

    return !slotEnd.isAfter(DateTime.now());
  }

  String _dateLabel(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  String _friendlyDateLabel(DateTime value) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(value.year, value.month, value.day);
    final difference = target.difference(today).inDays;

    if (difference == 0) {
      return 'Today';
    }
    if (difference == 1) {
      return 'Tomorrow';
    }
    return '${_monthName(value.month)} ${value.day}';
  }

  String _friendlyFullDateLabel(DateTime value) {
    return '${_monthName(value.month)} ${value.day}, ${value.year}';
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

  List<DateTime> _buildDateOptions() {
    final now = DateTime.now();
    return List<DateTime>.generate(
      5,
      (index) => DateTime(now.year, now.month, now.day + index),
    );
  }

  DateTime? _parseDate(String? value) {
    if (value == null || value.isEmpty) {
      return null;
    }
    return DateTime.tryParse(value);
  }

  Department? _firstDepartmentById(List<Department> departments, String departmentId) {
    for (final department in departments) {
      if (department.id == departmentId) {
        return department;
      }
    }
    return null;
  }

  Doctor? _firstDoctorById(List<Doctor> doctors, String doctorId) {
    for (final doctor in doctors) {
      if (doctor.id == doctorId) {
        return doctor;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final existingAppointment = widget.existingAppointment;
    return Scaffold(
      backgroundColor: AppTheme.surfacePage,
      appBar: AppBar(
        title: Text(_isReschedule ? 'Reschedule Appointment' : 'Book Appointment'),
      ),
      body: FutureBuilder<List<Department>>(
        future: _departmentsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const AppSkeletonList(itemCount: 4);
          }

          if (snapshot.hasError) {
            return AppErrorView(
              message: _friendlyError(snapshot.error!),
              onRetry: () {
                setState(() {
                  _departmentsFuture = _fetchDepartmentsWithOptionalPrefill();
                  _prefillAttempted = false;
                });
              },
            );
          }

          final departments = snapshot.data ?? const <Department>[];

          return ListView(
            padding: AppTheme.pagePadding,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      _isReschedule ? 'Reschedule Visit' : 'Choose Department',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.brandBlueDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Tooltip(
                    message: 'Refresh departments, doctors, and slots',
                    child: OutlinedButton.icon(
                      onPressed: _refreshingReferenceData ? null : _refreshReferenceData,
                      icon: _refreshingReferenceData
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(_refreshingReferenceData ? 'Refreshing' : 'Refresh'),
                    ),
                  ),
                ],
              ),
              if (_refreshingReferenceData) ...[
                const SizedBox(height: 10),
                const LinearProgressIndicator(minHeight: 3),
              ],
              const SizedBox(height: 8),
              Text(
                _isReschedule
                    ? 'Pick a new doctor, date, or slot for this appointment. Reschedules stay within the original department.'
                    : 'Start by picking the clinic you want, then we will show available doctors and time slots.',
                style: const TextStyle(color: AppTheme.textMuted),
              ),
              const SizedBox(height: 6),
              const Text(
                'Use Refresh to pull the latest departments, doctors, and slots.',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                ),
              ),
              if (existingAppointment != null) ...[
                const SizedBox(height: 18),
                AppSurfaceCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Current Appointment',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.brandBlueDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${existingAppointment.doctorName} - ${existingAppointment.departmentName}',
                        style: const TextStyle(color: AppTheme.textMuted),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${existingAppointment.appointmentDate} - ${existingAppointment.startTime} - ${existingAppointment.endTime}',
                        style: const TextStyle(
                          color: AppTheme.brandBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              AppSurfaceCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Selected Date',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.brandBlueDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _dateOptions
                          .map(
                            (option) => ChoiceChip(
                              label: Text(_friendlyDateLabel(option)),
                              selected: _dateLabel(option) == _dateLabel(_selectedDate),
                              selectedColor: const Color(0xFFDDEBFF),
                              backgroundColor: Colors.white,
                              side: BorderSide(
                                color: _dateLabel(option) == _dateLabel(_selectedDate)
                                    ? AppTheme.brandBlue
                                    : const Color(0xFFE4EBF5),
                              ),
                              labelStyle: TextStyle(
                                color: _dateLabel(option) == _dateLabel(_selectedDate)
                                    ? AppTheme.brandBlueDark
                                    : AppTheme.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                              checkmarkColor: AppTheme.brandBlueDark,
                              onSelected: (_) async {
                                setState(() {
                                  _selectedDate = option;
                                  _selectedSlot = null;
                                  _slots = const [];
                                });
                                if (_selectedDoctor != null) {
                                  await _loadSlots();
                                }
                              },
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 10),
                    Tooltip(
                      message: 'Choose another appointment date',
                      child: OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today_outlined, size: 18),
                        label: Text(_friendlyFullDateLabel(_selectedDate)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (departments.isEmpty)
                const _EmptySection(
                  title: 'No departments yet',
                  message: 'Seed or create department records in Firestore to start booking.',
                )
              else
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: departments
                      .map(
                        (department) => _SelectionCard(
                          title: department.name,
                          subtitle: department.description ?? 'Clinic department',
                          icon: _departmentIcon(department.icon),
                          iconAssetPath: _departmentIconAsset(department.name),
                          selected: _selectedDepartment?.id == department.id,
                          enabled: !_isReschedule || _lockedDepartmentId == department.id,
                          onTap: () => _selectDepartment(department),
                        ),
                      )
                      .toList(),
                ),
              const SizedBox(height: 24),
              _SectionHeader(
                title: 'Choose Doctor',
                action: _loadingDoctors
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : null,
              ),
              const SizedBox(height: 12),
              if (_selectedDepartment == null)
                const _EmptySection(
                  title: 'Pick a department first',
                  message: 'Doctors will appear here once you choose a department.',
                )
              else if (_doctors.isEmpty && !_loadingDoctors)
                const _EmptySection(
                  title: 'No doctors available',
                  message: 'There are no active doctors assigned to this department yet.',
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _doctors.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final doctor = _doctors[index];
                    return _DoctorCard(
                      doctor: doctor,
                      selected: _selectedDoctor?.id == doctor.id,
                      onTap: () => _selectDoctor(doctor),
                    );
                  },
                ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: _SectionHeader(title: 'Available Slots'),
                  ),
                  Text(
                    _friendlyDateLabel(_selectedDate),
                    style: const TextStyle(
                      color: AppTheme.brandBlue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_selectedDoctor == null)
                const _EmptySection(
                  title: 'Pick a doctor first',
                  message: 'Available appointment times will appear here after a doctor is selected.',
                )
              else if (_loadingSlots)
                const AppLoadingView(label: 'Loading available slots', showCard: false)
              else if (_slots.isEmpty)
                const _EmptySection(
                  title: 'No open slots',
                  message: 'Try another date or doctor to see more appointment times.',
                )
              else
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: _slots
                      .map(
                        (slot) => ChoiceChip(
                          label: Text('${slot.startTime} - ${slot.endTime}'),
                          selected: _selectedSlot?.id == slot.id,
                          selectedColor: const Color(0xFFDDEBFF),
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: _selectedSlot?.id == slot.id
                                ? AppTheme.brandBlue
                                : const Color(0xFFE4EBF5),
                          ),
                          labelStyle: TextStyle(
                            color: _selectedSlot?.id == slot.id
                                ? AppTheme.brandBlueDark
                                : AppTheme.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                          checkmarkColor: AppTheme.brandBlueDark,
                          onSelected: (_) {
                            setState(() {
                              _selectedSlot = slot;
                            });
                          },
                        ),
                      )
                      .toList(),
                ),
              if (_selectedDepartment != null &&
                  _selectedDoctor != null &&
                  _selectedSlot != null) ...[
                const SizedBox(height: 18),
                AppSurfaceCard(
                  padding: const EdgeInsets.all(14),
                  color: AppTheme.infoSoft,
                  boxShadow: const [],
                  borderRadius: BorderRadius.circular(AppTheme.radius18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isReschedule ? 'New Appointment Summary' : 'Appointment Summary',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.brandBlueDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${_selectedDepartment!.name} - ${_selectedDoctor!.fullName}',
                        style: const TextStyle(color: AppTheme.textMuted),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_friendlyFullDateLabel(_selectedDate)} - ${_selectedSlot!.startTime} - ${_selectedSlot!.endTime}',
                        style: const TextStyle(
                          color: AppTheme.brandBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 18),
                AppStatusBanner(
                  message: _errorMessage!,
                  isError: true,
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _selectedDepartment != null &&
                        _selectedDoctor != null &&
                        _selectedSlot != null &&
                        !_submitting
                    ? _confirmBooking
                    : null,
                child: Text(
                  _submitting
                      ? (_isReschedule ? 'Rescheduling...' : 'Confirming...')
                      : (_isReschedule ? 'Confirm Reschedule' : 'Confirm Appointment'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static IconData _departmentIcon(String? iconName) {
    switch (iconName) {
      case 'favorite':
        return Icons.favorite_rounded;
      case 'child_care':
        return Icons.child_care_rounded;
      case 'medical_services':
        return Icons.medical_services_rounded;
      default:
        return Icons.local_hospital_rounded;
    }
  }

  static String? _departmentIconAsset(String departmentName) {
    final normalized = departmentName.trim().toLowerCase();
    if (normalized.contains('general medicine')) {
      return 'assets/departments/general_medicine.png';
    }
    if (normalized.contains('cardiology')) {
      return 'assets/departments/cardiology.png';
    }
    if (normalized.contains('pediatrics')) {
      return 'assets/departments/pediatrics.png';
    }
    if (normalized.contains('gynaecology') ||
        normalized.contains('gynecology') ||
        normalized.contains('obgyn') ||
        normalized.contains('obstetrics')) {
      return 'assets/departments/gynaecology.png';
    }
    return null;
  }
}

class _SelectionCard extends StatelessWidget {
  const _SelectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.iconAssetPath,
    required this.selected,
    this.enabled = true,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String? iconAssetPath;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cardColor = !enabled
        ? const Color(0xFFF5F7FB)
        : selected
            ? const Color(0xFFDDEBFF)
            : Colors.white;
    final borderColor = !enabled
        ? const Color(0xFFE6EBF3)
        : selected
            ? AppTheme.brandBlue
            : const Color(0xFFE4EBF5);
    final iconBackground = enabled ? Colors.white : const Color(0xFFF0F3F8);
    final iconColor = enabled ? AppTheme.brandBlue : AppTheme.textMuted;
    final titleColor = enabled ? AppTheme.brandBlueDark : AppTheme.textMuted;
    final subtitleColor = enabled
        ? AppTheme.textMuted
        : AppTheme.textMuted.withValues(alpha: 0.8);

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(24),
      child: Ink(
        width: 160,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: borderColor,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: iconBackground,
              child: iconAssetPath != null
                  ? _DepartmentPngIcon(
                      assetPath: iconAssetPath!,
                      enabled: enabled,
                    )
                  : Icon(icon, color: iconColor, size: 32),
            ),
            const SizedBox(height: 14),
            if (!enabled) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9EEF6),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Wrap(
                  spacing: 4,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 12,
                      color: AppTheme.textMuted,
                    ),
                    Text(
                      'Same dept only',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: titleColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: subtitleColor,
                fontSize: 12,
                height: 1.35,
              ),
            ),
            if (!enabled) ...[
              const SizedBox(height: 10),
              const Text(
                'Locked for this reschedule',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DepartmentPngIcon extends StatelessWidget {
  const _DepartmentPngIcon({
    required this.assetPath,
    required this.enabled,
  });

  final String assetPath;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      assetPath,
      width: 36,
      height: 36,
      fit: BoxFit.contain,
    );

    if (enabled) {
      return image;
    }

    return Opacity(
      opacity: 0.55,
      child: image,
    );
  }
}

class _DoctorCard extends StatelessWidget {
  const _DoctorCard({
    required this.doctor,
    required this.selected,
    required this.onTap,
  });

  final Doctor doctor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? AppTheme.brandBlue : const Color(0xFFE4EBF5),
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            GenderPortrait(
              gender: doctor.gender,
              maleAssetPath: 'assets/profile/boy_3d.png',
              femaleAssetPath: 'assets/profile/girl_3d.png',
              width: 48,
              height: 48,
              fallbackBackgroundColor: const Color(0xFFE6F0FF),
              fallbackIconColor: AppTheme.brandBlue,
              fallbackIconSize: 24,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctor.fullName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.brandBlueDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    doctor.specialty ?? 'Specialist',
                    style: const TextStyle(color: AppTheme.textMuted),
                  ),
                  if ((doctor.bio ?? '').isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      doctor.bio!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle_rounded, color: AppTheme.brandBlue),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.action,
  });

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppTheme.brandBlueDark,
          ),
        ),
        const Spacer(),
        ...(action != null ? <Widget>[action!] : const <Widget>[]),
      ],
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return AppEmptyView(
      title: title,
      message: message,
      icon: Icons.calendar_month_outlined,
    );
  }
}
