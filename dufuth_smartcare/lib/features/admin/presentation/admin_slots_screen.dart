import 'package:flutter/material.dart';

import '../../../core/models/admin_availability_slot_summary.dart';
import '../../../core/models/admin_expired_slot_cleanup_request.dart';
import '../../../core/models/admin_expired_slot_cleanup_result.dart';
import '../../../core/models/department.dart';
import '../../../core/models/doctor.dart';
import '../../../core/services/admin_service.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_theme.dart';
import 'admin_form_dialog.dart';
import 'admin_page_header.dart';

enum _SlotViewFilter {
  upcoming,
  past,
  all,
}

class AdminSlotsScreen extends StatefulWidget {
  const AdminSlotsScreen({
    super.key,
    required this.adminService,
  });

  final AdminService adminService;

  @override
  State<AdminSlotsScreen> createState() => _AdminSlotsScreenState();
}

class _AdminSlotsScreenState extends State<AdminSlotsScreen> {
  late Future<_AdminSlotsData> _screenFuture;
  _AdminSlotsData? _cachedData;
  String? _message;
  bool _messageIsError = false;

  String? _selectedDepartmentId;
  String? _selectedDoctorId;
  DateTime? _selectedDate;
  _SlotViewFilter _selectedViewFilter = _SlotViewFilter.upcoming;
  bool _isRunningCleanup = false;

  @override
  void initState() {
    super.initState();
    _screenFuture = _loadData();
  }

  Future<_AdminSlotsData> _loadData() async {
    final results = await Future.wait<Object>([
      widget.adminService.fetchDepartments(),
      widget.adminService.fetchDoctors(),
      widget.adminService.fetchAvailabilitySlotSummaries(
        departmentId: _selectedDepartmentId,
        doctorId: _selectedDoctorId,
        date: _selectedDate == null ? null : _formatDate(_selectedDate!),
      ),
    ]);
    final departments = results[0] as List<Department>;
    final doctors = results[1] as List<Doctor>;
    final slots = results[2] as List<AdminAvailabilitySlotSummary>;
    final data = _AdminSlotsData(
      departments: departments,
      doctors: doctors,
      slots: slots,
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

  String _friendlyError(Object error) {
    if (error is ApiException) {
      return error.detail;
    }
    return 'We could not load availability slots right now.';
  }

  String _cleanupSuccessMessage(AdminExpiredSlotCleanupResult result) {
    if (result.deleted == 0) {
      return 'No expired non-booked slots needed cleanup.';
    }
    return '${result.deleted} expired non-booked slot(s) removed. ${result.matched} matched after checking ${result.checked} slot(s).';
  }

  Future<void> _pickFilterDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: today,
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


  Future<void> _runExpiredSlotCleanup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clean Up Old Slots?'),
        content: Text(
          'This will permanently remove expired available or blocked slots that ended more than 24 hours ago${_selectedDepartmentId != null || _selectedDoctorId != null ? ' for the current filters' : ''}. Booked slots will be kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep Slots'),
          ),
          FilledButton(
            style: AdminActionButtonStyles.cautionFilled(),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete Expired Slots'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _isRunningCleanup = true;
      _message = null;
    });

    try {
      final result = await widget.adminService.cleanupExpiredNonBookedSlots(
        payload: AdminExpiredSlotCleanupRequest(
          graceHours: 24,
          departmentId: _selectedDepartmentId,
          doctorId: _selectedDoctorId,
        ),
      );
      await _refresh();
      if (!mounted) {
        return;
      }
      setState(() {
        _message = _cleanupSuccessMessage(result);
        _messageIsError = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _message = _friendlyError(error);
        _messageIsError = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isRunningCleanup = false;
        });
      }
    }
  }

  Future<void> _openSlotForm({
    required List<Department> departments,
    required List<Doctor> doctors,
    AdminAvailabilitySlotSummary? slot,
  }) async {
    final result = await showDialog<_SlotFormResult>(
      context: context,
      builder: (context) => _SlotDialog(
        departments: departments.where((item) => item.isActive).toList(),
        doctors: doctors.where((item) => item.isActive).toList(),
        initialSlot: slot,
      ),
    );

    if (result == null) {
      return;
    }

    try {
      if (slot == null) {
        await widget.adminService.createAvailabilitySlot(
          departmentId: result.departmentId,
          doctorId: result.doctorId,
          date: result.date,
          startTime: result.startTime,
          endTime: result.endTime,
          status: result.status,
        );
      } else {
        await widget.adminService.updateAvailabilitySlot(
          slotId: slot.id,
          departmentId: result.departmentId,
          doctorId: result.doctorId,
          date: result.date,
          startTime: result.startTime,
          endTime: result.endTime,
          status: result.status,
        );
      }
      await _refresh();
      if (!mounted) {
        return;
      }
      setState(() {
        _message = slot == null
            ? 'Availability slot created successfully.'
            : 'Availability slot updated successfully.';
        _messageIsError = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _message = _friendlyError(error);
        _messageIsError = true;
      });
    }
  }

  Future<void> _openBulkCreateForm({
    required List<Department> departments,
    required List<Doctor> doctors,
  }) async {
    final result = await showDialog<_BulkSlotFormResult>(
      context: context,
      builder: (context) => _BulkSlotDialog(
        departments: departments.where((item) => item.isActive).toList(),
        doctors: doctors.where((item) => item.isActive).toList(),
      ),
    );

    if (result == null) {
      return;
    }

    try {
      final created = await widget.adminService.bulkCreateAvailabilitySlots(
        departmentId: result.departmentId,
        doctorId: result.doctorId,
        date: result.date,
        status: result.status,
        slots: result.slots
            .map(
              (slot) => {
                'start_time': slot.startTime,
                'end_time': slot.endTime,
              },
            )
            .toList(),
      );
      await _refresh();
      if (!mounted) {
        return;
      }
      setState(() {
        _message = '${created.length} slot(s) created successfully.';
        _messageIsError = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _message = _friendlyError(error);
        _messageIsError = true;
      });
    }
  }

  Future<void> _toggleSlotStatus(AdminAvailabilitySlotSummary slot) async {
    if (slot.status == 'booked') {
      return;
    }

    final nextStatus = slot.status == 'blocked' ? 'available' : 'blocked';
    if (nextStatus == 'blocked' && _isNearTermSlot(slot)) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Block Near-Term Slot?'),
          content: Text(
            'This slot is scheduled for ${_friendlyDate(slot.date)} at ${slot.startTime}. Blocking a near-term slot can affect current hospital operations if staff are already expecting it.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep Available'),
            ),
            FilledButton(
              style: AdminActionButtonStyles.cautionFilled(),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Block Slot'),
            ),
          ],
        ),
      );
      if (confirmed != true) {
        return;
      }
    }
    try {
      await widget.adminService.updateAvailabilitySlot(
        slotId: slot.id,
        status: nextStatus,
      );
      await _refresh();
      if (!mounted) {
        return;
      }
      setState(() {
        _message = nextStatus == 'available'
            ? 'Slot activated for booking.'
            : 'Slot blocked from patient booking.';
        _messageIsError = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _message = _friendlyError(error);
        _messageIsError = true;
      });
    }
  }

  List<Doctor> _filterDoctorsForDepartment(List<Doctor> doctors, String? departmentId) {
    if (departmentId == null || departmentId.isEmpty) {
      return doctors;
    }
    return doctors.where((item) => item.departmentId == departmentId).toList();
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

  bool _isNearTermSlot(AdminAvailabilitySlotSummary slot) {
    final parsed = DateTime.tryParse(slot.date);
    if (parsed == null) {
      return false;
    }
    final today = DateTime.now();
    final slotDate = DateTime(parsed.year, parsed.month, parsed.day);
    final baseDate = DateTime(today.year, today.month, today.day);
    final dayDifference = slotDate.difference(baseDate).inDays;
    return dayDifference >= 0 && dayDifference <= 1;
  }

  bool _isPastSlot(AdminAvailabilitySlotSummary slot) {
    final slotEnd = DateTime.tryParse('${slot.date}T${slot.endTime}');
    if (slotEnd != null) {
      return !slotEnd.isAfter(DateTime.now());
    }

    final slotDate = DateTime.tryParse(slot.date);
    if (slotDate == null) {
      return false;
    }

    final today = DateTime.now();
    final normalizedSlotDate = DateTime(slotDate.year, slotDate.month, slotDate.day);
    final normalizedToday = DateTime(today.year, today.month, today.day);
    return normalizedSlotDate.isBefore(normalizedToday);
  }

  List<AdminAvailabilitySlotSummary> _applyViewFilter(
    List<AdminAvailabilitySlotSummary> slots,
  ) {
    final filtered = slots.where((slot) {
      switch (_selectedViewFilter) {
        case _SlotViewFilter.upcoming:
          return !_isPastSlot(slot);
        case _SlotViewFilter.past:
          return _isPastSlot(slot);
        case _SlotViewFilter.all:
          return true;
      }
    }).toList();

    filtered.sort((left, right) {
      final leftDateTime =
          DateTime.tryParse('${left.date}T${left.startTime}') ?? DateTime(2100);
      final rightDateTime =
          DateTime.tryParse('${right.date}T${right.startTime}') ?? DateTime(2100);

      if (_selectedViewFilter == _SlotViewFilter.past) {
        return rightDateTime.compareTo(leftDateTime);
      }

      return leftDateTime.compareTo(rightDateTime);
    });

    return filtered;
  }

  int _viewCount(
    List<AdminAvailabilitySlotSummary> slots,
    _SlotViewFilter filter,
  ) {
    return slots.where((slot) {
      switch (filter) {
        case _SlotViewFilter.upcoming:
          return !_isPastSlot(slot);
        case _SlotViewFilter.past:
          return _isPastSlot(slot);
        case _SlotViewFilter.all:
          return true;
      }
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FF),
      appBar: AppBar(
        title: const Text('Manage Availability Slots'),
      ),
      body: FutureBuilder<_AdminSlotsData>(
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
          final doctorsForFilter =
              _filterDoctorsForDepartment(dataResolved.doctors, _selectedDepartmentId);
          final activeDepartments =
              dataResolved.departments.where((item) => item.isActive).toList();
          final activeDoctors =
              dataResolved.doctors.where((item) => item.isActive).toList();
          final visibleSlots = _applyViewFilter(dataResolved.slots);
          final departmentNames = {
            for (final department in dataResolved.departments)
              department.id: department.name,
          };
          final doctorNames = {
            for (final doctor in dataResolved.doctors) doctor.id: doctor.fullName,
          };
          final upcomingCount = _viewCount(
            dataResolved.slots,
            _SlotViewFilter.upcoming,
          );
          final pastCount = _viewCount(
            dataResolved.slots,
            _SlotViewFilter.past,
          );
          final allCount = _viewCount(
            dataResolved.slots,
            _SlotViewFilter.all,
          );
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
                  title: 'Availability Slots',
                  description:
                      'Filter, create, bulk-create, edit, activate, and block time slots for patient booking.',
                  assetPath: 'assets/admin/availability_icon.png',
                  iconTint: Color(0xFFE9F9F1),
                ),
                const SizedBox(height: 14),
                if (_message != null) ...[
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
                        'Data Cleanup',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: AppTheme.brandBlueDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Remove expired available or blocked slots that are more than 24 hours old. Booked slots are kept for history.',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          style: AdminActionButtonStyles.neutral(),
                          onPressed: _isRunningCleanup ? null : _runExpiredSlotCleanup,
                          icon: _isRunningCleanup
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.cleaning_services_rounded),
                          label: Text(
                            _isRunningCleanup
                                ? 'Cleaning Up...'
                                : 'Delete Expired Slots',
                          ),
                        ),
                      ),
                    ],
                  ),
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
                        decoration: const InputDecoration(
                          labelText: 'Department',
                        ),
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
                        decoration: const InputDecoration(
                          labelText: 'Doctor',
                        ),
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
                              child: _SlotFilterChip(
                                label: 'Upcoming',
                                count: upcomingCount,
                                isSelected:
                                    _selectedViewFilter == _SlotViewFilter.upcoming,
                                onTap: () {
                                  setState(() {
                                    _selectedViewFilter = _SlotViewFilter.upcoming;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _SlotFilterChip(
                                label: 'Past',
                                count: pastCount,
                                isSelected:
                                    _selectedViewFilter == _SlotViewFilter.past,
                                onTap: () {
                                  setState(() {
                                    _selectedViewFilter = _SlotViewFilter.past;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _SlotFilterChip(
                                label: 'All',
                                count: allCount,
                                isSelected:
                                    _selectedViewFilter == _SlotViewFilter.all,
                                onTap: () {
                                  setState(() {
                                    _selectedViewFilter = _SlotViewFilter.all;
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
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: activeDepartments.isEmpty || activeDoctors.isEmpty
                                  ? null
                                  : () => _openSlotForm(
                                        departments: dataResolved.departments,
                                        doctors: dataResolved.doctors,
                                      ),
                              icon: const Icon(Icons.add_alarm_rounded),
                              label: const Text('Add Slot'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: activeDepartments.isEmpty || activeDoctors.isEmpty
                                  ? null
                                  : () => _openBulkCreateForm(
                                        departments: dataResolved.departments,
                                        doctors: dataResolved.doctors,
                                      ),
                              icon: const Icon(Icons.grid_view_rounded),
                              label: const Text('Bulk Create'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (visibleSlots.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 42,
                          color: AppTheme.brandBlue,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No slots found',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.brandBlueDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _selectedViewFilter == _SlotViewFilter.upcoming
                              ? 'There are no upcoming slots matching the current filters.'
                              : _selectedViewFilter == _SlotViewFilter.past
                                  ? 'There are no past slots matching the current filters.'
                                  : 'Create new availability slots or relax the current filters.',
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
                    itemCount: visibleSlots.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final slot = visibleSlots[index];
                      final isPast = _isPastSlot(slot);
                      return _AdminSlotCard(
                        slot: slot,
                        friendlyDate: _friendlyDate(slot.date),
                        departmentName:
                            departmentNames[slot.departmentId] ?? slot.departmentId,
                        doctorName: doctorNames[slot.doctorId] ?? slot.doctorId,
                        isPast: isPast,
                        onEdit: slot.status == 'booked' || isPast
                            ? null
                            : () => _openSlotForm(
                                  departments: dataResolved.departments,
                                  doctors: dataResolved.doctors,
                                  slot: slot,
                                ),
                        onToggleStatus: slot.status == 'booked' || isPast
                            ? null
                            : () => _toggleSlotStatus(slot),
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

class _SlotFilterChip extends StatelessWidget {
  const _SlotFilterChip({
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
            '$label ($count)',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: isSelected ? AppTheme.brandBlueDark : AppTheme.textMuted,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminSlotCard extends StatelessWidget {
  const _AdminSlotCard({
    required this.slot,
    required this.friendlyDate,
    required this.departmentName,
    required this.doctorName,
    required this.isPast,
    required this.onEdit,
    required this.onToggleStatus,
  });

  final AdminAvailabilitySlotSummary slot;
  final String friendlyDate;
  final String departmentName;
  final String doctorName;
  final bool isPast;
  final VoidCallback? onEdit;
  final VoidCallback? onToggleStatus;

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
              Expanded(
                child: Text(
                  '${slot.startTime} - ${slot.endTime}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: AppTheme.brandBlueDark,
                  ),
                ),
              ),
              _StatusBadge(status: slot.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            friendlyDate,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Department: $departmentName',
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 12,
            ),
          ),
          Text(
            'Doctor: $doctorName',
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 12,
            ),
          ),
          if (slot.status == 'booked') ...[
            const SizedBox(height: 8),
            const Text(
              'Booked slots are locked to protect existing appointments.',
              style: TextStyle(
                color: Color(0xFFB54708),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (isPast && slot.status != 'booked') ...[
            const SizedBox(height: 8),
            const Text(
              'This slot is in the past and is shown for reference only.',
              style: TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: AdminActionButtonStyles.neutral(),
                  onPressed: onEdit,
                  child: const Text('Edit'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  style: slot.status == 'blocked'
                      ? AdminActionButtonStyles.positive()
                      : AdminActionButtonStyles.caution(),
                  onPressed: onToggleStatus,
                  child: Text(
                    slot.status == 'blocked' ? 'Activate' : 'Block',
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

class _AdminSlotsData {
  const _AdminSlotsData({
    required this.departments,
    required this.doctors,
    required this.slots,
  });

  final List<Department> departments;
  final List<Doctor> doctors;
  final List<AdminAvailabilitySlotSummary> slots;
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.status,
  });

  final String status;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = switch (status) {
      'available' => const Color(0xFFE8FBF4),
      'blocked' => const Color(0xFFFEE4E2),
      'booked' => const Color(0xFFFFF4E5),
      _ => const Color(0xFFE8EEF8),
    };
    final textColor = switch (status) {
      'available' => const Color(0xFF067647),
      'blocked' => const Color(0xFFB42318),
      'booked' => const Color(0xFFB54708),
      _ => AppTheme.brandBlueDark,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _SlotDialog extends StatefulWidget {
  const _SlotDialog({
    required this.departments,
    required this.doctors,
    this.initialSlot,
  });

  final List<Department> departments;
  final List<Doctor> doctors;
  final AdminAvailabilitySlotSummary? initialSlot;

  @override
  State<_SlotDialog> createState() => _SlotDialogState();
}

class _SlotDialogState extends State<_SlotDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _dateController;
  late final TextEditingController _startTimeController;
  late final TextEditingController _endTimeController;
  late String _selectedDepartmentId;
  late String _selectedDoctorId;
  late String _status;

  @override
  void initState() {
    super.initState();
    _dateController = TextEditingController(text: widget.initialSlot?.date ?? '');
    _startTimeController =
        TextEditingController(text: widget.initialSlot?.startTime ?? '');
    _endTimeController = TextEditingController(text: widget.initialSlot?.endTime ?? '');
    _selectedDepartmentId = widget.initialSlot?.departmentId ??
        (widget.departments.isNotEmpty ? widget.departments.first.id : '');
    final doctorsForDepartment = _doctorsForDepartment(_selectedDepartmentId);
    _selectedDoctorId = widget.initialSlot?.doctorId ??
        (doctorsForDepartment.isNotEmpty ? doctorsForDepartment.first.id : '');
    _status = widget.initialSlot?.status == 'blocked' ? 'blocked' : 'available';
  }

  @override
  void dispose() {
    _dateController.dispose();
    _startTimeController.dispose();
    _endTimeController.dispose();
    super.dispose();
  }

  List<Doctor> _doctorsForDepartment(String departmentId) {
    return widget.doctors
        .where((item) => item.departmentId == departmentId)
        .toList(growable: false);
  }

  DateTime _todayDate() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime? _selectedSlotDate() {
    final parsed = DateTime.tryParse(_dateController.text.trim());
    if (parsed == null) {
      return null;
    }
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  bool _isTodaySelected() {
    final selectedDate = _selectedSlotDate();
    if (selectedDate == null) {
      return false;
    }
    final today = _todayDate();
    return selectedDate.year == today.year &&
        selectedDate.month == today.month &&
        selectedDate.day == today.day;
  }

  int _timeToMinutes(String value) {
    final parts = value.split(':');
    if (parts.length != 2) {
      return -1;
    }
    final hour = int.tryParse(parts.first) ?? -1;
    final minute = int.tryParse(parts.last) ?? -1;
    return hour < 0 || minute < 0 ? -1 : (hour * 60) + minute;
  }

  int _minimumMinutesForToday() {
    final now = DateTime.now();
    final currentMinutes = (now.hour * 60) + now.minute;
    return ((currentMinutes + 29) ~/ 30) * 30;
  }

  bool _isPastTimeForSelectedDate(String value) {
    if (!_isTodaySelected()) {
      return false;
    }
    final minutes = _timeToMinutes(value);
    return minutes >= 0 && minutes < _minimumMinutesForToday();
  }

  void _clearInvalidTimesForDate() {
    if (!_isTodaySelected()) {
      return;
    }
    if (_startTimeController.text.trim().isNotEmpty &&
        _isPastTimeForSelectedDate(_startTimeController.text.trim())) {
      _startTimeController.clear();
    }
    if (_endTimeController.text.trim().isNotEmpty &&
        _isPastTimeForSelectedDate(_endTimeController.text.trim())) {
      _endTimeController.clear();
    }
  }

  void _showPastTimeMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Past times cannot be used for today. Please choose a future time.',
        ),
      ),
    );
  }

  List<String> _buildTimeOptions() {
    final values = <String>[];
    for (var hour = 0; hour < 24; hour++) {
      for (var minute = 0; minute < 60; minute += 30) {
        final hourText = hour.toString().padLeft(2, '0');
        final minuteText = minute.toString().padLeft(2, '0');
        values.add('$hourText:$minuteText');
      }
    }
    return values;
  }

  List<String> _startTimeOptions() {
    final values = _buildTimeOptions();
    if (!_isTodaySelected()) {
      return values;
    }
    final minimumMinutes = _minimumMinutesForToday();
    return values
        .where((time) => _timeToMinutes(time) >= minimumMinutes)
        .toList(growable: false);
  }

  List<String> _endTimeOptions(String? startTime) {
    if (startTime == null || startTime.isEmpty) {
      return _startTimeOptions();
    }
    final startMinutes = _timeToMinutes(startTime);
    return _buildTimeOptions()
        .where((time) => _timeToMinutes(time) > startMinutes)
        .toList(growable: false);
  }

  void _updateStartTime(String? value) {
    if (value == null) {
      return;
    }
    final currentEnd = _endTimeController.text.trim();
    var nextEnd = currentEnd;
    if (nextEnd.isNotEmpty && _timeToMinutes(nextEnd) <= _timeToMinutes(value)) {
      nextEnd = '';
    }
    setState(() {
      _startTimeController.text = value;
      _endTimeController.text = nextEnd;
    });
  }

  void _updateEndTime(String? value) {
    if (value == null) {
      return;
    }
    setState(() {
      _endTimeController.text = value;
    });
  }

  Future<void> _pickDate() async {
    final today = _todayDate();
    final existingDate = DateTime.tryParse(_dateController.text);
    final initialDate = existingDate != null && existingDate.isAfter(today)
        ? existingDate
        : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: DateTime(2100),
    );
    if (picked == null) {
      return;
    }
    final month = picked.month.toString().padLeft(2, '0');
    final day = picked.day.toString().padLeft(2, '0');
    setState(() {
      _dateController.text = '${picked.year}-$month-$day';
      _clearInvalidTimesForDate();
    });
  }

  @override
  Widget build(BuildContext context) {
    final doctors = _doctorsForDepartment(_selectedDepartmentId);
    final isEditing = widget.initialSlot != null;
    final selectedStartValue = _startTimeController.text.trim();
    final startOptions = _startTimeOptions();
    final effectiveStartValue =
        startOptions.contains(selectedStartValue) ? selectedStartValue : null;
    final selectedEndValue = _endTimeController.text.trim();
    final endOptions = _endTimeOptions(selectedStartValue);
    final effectiveEndValue =
        endOptions.contains(selectedEndValue) ? selectedEndValue : null;
    return AdminFormDialog(
      title: isEditing ? 'Edit Slot' : 'Create Slot',
      subtitle: 'Choose the department, doctor, date, time range, and slot status.',
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }
            final startTime = _startTimeController.text.trim();
            final endTime = _endTimeController.text.trim();
            if (_isPastTimeForSelectedDate(startTime) ||
                _isPastTimeForSelectedDate(endTime)) {
              _showPastTimeMessage();
              return;
            }
            if (_timeToMinutes(endTime) <= _timeToMinutes(startTime)) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('End time must be later than start time.'),
                ),
              );
              return;
            }
            Navigator.of(context).pop(
              _SlotFormResult(
                departmentId: _selectedDepartmentId,
                doctorId: _selectedDoctorId,
                date: _dateController.text.trim(),
                startTime: startTime,
                endTime: endTime,
                status: _status,
              ),
            );
          },
          child: Text(isEditing ? 'Save Changes' : 'Create Slot'),
        ),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminFormSection(
              title: 'Assignment',
              description: 'Choose which department and doctor this slot belongs to.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue:
                        _selectedDepartmentId.isEmpty ? null : _selectedDepartmentId,
                    decoration: const InputDecoration(
                      labelText: 'Department',
                    ),
                    items: widget.departments
                        .map(
                          (department) => DropdownMenuItem<String>(
                            value: department.id,
                            child: Text(department.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      final nextDoctors = _doctorsForDepartment(value);
                      setState(() {
                        _selectedDepartmentId = value;
                        _selectedDoctorId =
                            nextDoctors.isNotEmpty ? nextDoctors.first.id : '';
                      });
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Select a department.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedDoctorId.isEmpty ? null : _selectedDoctorId,
                    decoration: const InputDecoration(
                      labelText: 'Doctor',
                    ),
                    items: doctors
                        .map(
                          (doctor) => DropdownMenuItem<String>(
                            value: doctor.id,
                            child: Text(doctor.fullName),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      setState(() {
                        _selectedDoctorId = value;
                      });
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Select a doctor.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            AdminFormSection(
              title: 'Schedule',
              description: 'Pick the date and exact time range for this slot.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _dateController,
                    readOnly: true,
                    onTap: _pickDate,
                    decoration: const InputDecoration(
                      labelText: 'Date',
                      suffixIcon: Icon(Icons.calendar_month_rounded),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Select a date.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: effectiveStartValue,
                    decoration: const InputDecoration(
                      labelText: 'Start Time',
                    ),
                    items: startOptions
                        .map(
                          (time) => DropdownMenuItem<String>(
                            value: time,
                            child: Text(time),
                          ),
                        )
                        .toList(),
                    onChanged: _updateStartTime,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Select a start time.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: effectiveEndValue,
                    decoration: const InputDecoration(
                      labelText: 'End Time',
                    ),
                    items: endOptions
                        .map(
                          (time) => DropdownMenuItem<String>(
                            value: time,
                            child: Text(time),
                          ),
                        )
                        .toList(),
                    onChanged: _updateEndTime,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Select an end time.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            AdminFormSection(
              title: 'Availability Status',
              description: 'Choose whether patients can book this slot immediately.',
              child: DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(
                  labelText: 'Status',
                ),
                items: const [
                  DropdownMenuItem<String>(
                    value: 'available',
                    child: Text('Available'),
                  ),
                  DropdownMenuItem<String>(
                    value: 'blocked',
                    child: Text('Blocked'),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }
                  setState(() {
                    _status = value;
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BulkSlotDialog extends StatefulWidget {
  const _BulkSlotDialog({
    required this.departments,
    required this.doctors,
  });

  final List<Department> departments;
  final List<Doctor> doctors;

  @override
  State<_BulkSlotDialog> createState() => _BulkSlotDialogState();
}

class _BulkSlotDialogState extends State<_BulkSlotDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _dateController;
  late String _selectedDepartmentId;
  late String _selectedDoctorId;
  late String _status;
  late final List<String> _timeOptions;
  final List<_BulkTimeRangeDraft> _timeRanges = [];
  String? _timeRangeError;

  @override
  void initState() {
    super.initState();
    _dateController = TextEditingController();
    _timeOptions = _buildTimeOptions();
    _timeRanges.addAll([
      const _BulkTimeRangeDraft(startTime: '09:00', endTime: '10:00'),
      const _BulkTimeRangeDraft(startTime: '10:00', endTime: '11:00'),
      const _BulkTimeRangeDraft(startTime: '13:00', endTime: '14:00'),
    ]);
    _selectedDepartmentId =
        widget.departments.isNotEmpty ? widget.departments.first.id : '';
    final doctorsForDepartment = _doctorsForDepartment(_selectedDepartmentId);
    _selectedDoctorId =
        doctorsForDepartment.isNotEmpty ? doctorsForDepartment.first.id : '';
    _status = 'available';
  }

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  List<Doctor> _doctorsForDepartment(String departmentId) {
    return widget.doctors
        .where((item) => item.departmentId == departmentId)
        .toList(growable: false);
  }

  DateTime _todayDate() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime? _selectedBulkDate() {
    final parsed = DateTime.tryParse(_dateController.text.trim());
    if (parsed == null) {
      return null;
    }
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  bool _isTodaySelected() {
    final selectedDate = _selectedBulkDate();
    if (selectedDate == null) {
      return false;
    }
    final today = _todayDate();
    return selectedDate.year == today.year &&
        selectedDate.month == today.month &&
        selectedDate.day == today.day;
  }

  int _minimumMinutesForToday() {
    final now = DateTime.now();
    final currentMinutes = (now.hour * 60) + now.minute;
    return ((currentMinutes + 29) ~/ 30) * 30;
  }

  List<String> _startTimeOptionsForSelectedDate() {
    if (!_isTodaySelected()) {
      return _timeOptions;
    }
    final minimumMinutes = _minimumMinutesForToday();
    return _timeOptions
        .where((time) => _timeToMinutes(time) >= minimumMinutes)
        .toList(growable: false);
  }

  List<String> _endOptionsForStart(String? startTime) {
    if (startTime == null) {
      return _startTimeOptionsForSelectedDate();
    }
    final startMinutes = _timeToMinutes(startTime);
    return _timeOptions
        .where((time) => _timeToMinutes(time) > startMinutes)
        .toList(growable: false);
  }

  void _normalizeTimeRangesForSelectedDate() {
    final allowedStarts = _startTimeOptionsForSelectedDate().toSet();
    for (var index = 0; index < _timeRanges.length; index++) {
      final current = _timeRanges[index];
      final nextStart =
          allowedStarts.contains(current.startTime) ? current.startTime : null;
      final allowedEnds = _endOptionsForStart(nextStart).toSet();
      final nextEnd =
          allowedEnds.contains(current.endTime) ? current.endTime : null;
      _timeRanges[index] = _BulkTimeRangeDraft(
        startTime: nextStart,
        endTime: nextEnd,
      );
    }
  }

  Future<void> _pickDate() async {
    final today = _todayDate();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedBulkDate() ?? today,
      firstDate: today,
      lastDate: DateTime(2100),
    );
    if (picked == null) {
      return;
    }
    final month = picked.month.toString().padLeft(2, '0');
    final day = picked.day.toString().padLeft(2, '0');
    setState(() {
      _dateController.text = '${picked.year}-$month-$day';
      _normalizeTimeRangesForSelectedDate();
      _timeRangeError = null;
    });
  }

  List<String> _buildTimeOptions() {
    final values = <String>[];
    for (var hour = 0; hour < 24; hour++) {
      for (var minute = 0; minute < 60; minute += 30) {
        final hourText = hour.toString().padLeft(2, '0');
        final minuteText = minute.toString().padLeft(2, '0');
        values.add('$hourText:$minuteText');
      }
    }
    return values;
  }

  int _timeToMinutes(String value) {
    final parts = value.split(':');
    if (parts.length != 2) {
      return -1;
    }
    final hour = int.tryParse(parts.first) ?? -1;
    final minute = int.tryParse(parts.last) ?? -1;
    return hour < 0 || minute < 0 ? -1 : (hour * 60) + minute;
  }

  _BulkTimeRangeDraft _suggestNextRange() {
    final availableStarts = _startTimeOptionsForSelectedDate();
    if (_timeRanges.isEmpty) {
      if (availableStarts.isEmpty) {
        return const _BulkTimeRangeDraft();
      }
      final firstStart = availableStarts.first;
      final firstEndOptions = _endOptionsForStart(firstStart);
      return _BulkTimeRangeDraft(
        startTime: firstStart,
        endTime: firstEndOptions.isNotEmpty ? firstEndOptions.first : null,
      );
    }

    final last = _timeRanges.last;
    final lastEnd = last.endTime;
    if (lastEnd == null) {
      return const _BulkTimeRangeDraft();
    }

    final startIndex = _timeOptions.indexOf(lastEnd);
    if (startIndex == -1 || startIndex >= _timeOptions.length - 1) {
      return _BulkTimeRangeDraft(
        startTime: availableStarts.contains(lastEnd) ? lastEnd : null,
      );
    }

    final suggestedStart = _timeOptions[startIndex];
    if (!availableStarts.contains(suggestedStart)) {
      if (availableStarts.isEmpty) {
        return const _BulkTimeRangeDraft();
      }
      final nextStart = availableStarts.first;
      final nextEndOptions = _endOptionsForStart(nextStart);
      return _BulkTimeRangeDraft(
        startTime: nextStart,
        endTime: nextEndOptions.isNotEmpty ? nextEndOptions.first : null,
      );
    }

    return _BulkTimeRangeDraft(
      startTime: suggestedStart,
      endTime: _timeOptions[startIndex + 1],
    );
  }

  List<String> _endTimeOptionsFor(String? startTime) {
    if (startTime == null) {
      return _startTimeOptionsForSelectedDate();
    }
    final startMinutes = _timeToMinutes(startTime);
    return _timeOptions
        .where((time) => _timeToMinutes(time) > startMinutes)
        .toList(growable: false);
  }

  void _addTimeRange() {
    setState(() {
      _timeRanges.add(_suggestNextRange());
      _timeRangeError = null;
    });
  }

  void _removeTimeRange(int index) {
    if (_timeRanges.length == 1) {
      return;
    }
    setState(() {
      _timeRanges.removeAt(index);
      _timeRangeError = null;
    });
  }

  void _updateTimeRange(
    int index, {
    String? startTime,
    String? endTime,
  }) {
    final current = _timeRanges[index];
    final nextStart = startTime ?? current.startTime;
    var nextEnd = endTime ?? current.endTime;
    if (nextEnd != null &&
        nextStart != null &&
        _timeToMinutes(nextEnd) <= _timeToMinutes(nextStart)) {
      nextEnd = null;
    }
    setState(() {
      _timeRanges[index] = _BulkTimeRangeDraft(
        startTime: nextStart,
        endTime: nextEnd,
      );
      _timeRangeError = null;
    });
  }

  List<_TimeRangeInput>? _validateAndBuildTimeRanges() {
    if (_timeRanges.isEmpty) {
      setState(() {
        _timeRangeError = 'Add at least one time range.';
      });
      return null;
    }

    final built = <_TimeRangeInput>[];
    final seen = <String>{};

    for (final range in _timeRanges) {
      final startTime = range.startTime;
      final endTime = range.endTime;
      if (startTime == null || endTime == null) {
        setState(() {
          _timeRangeError = 'Select both start and end time for every row.';
        });
        return null;
      }

      if (_timeToMinutes(endTime) <= _timeToMinutes(startTime)) {
        setState(() {
          _timeRangeError = 'Each end time must be later than its start time.';
        });
        return null;
      }

      final signature = '$startTime-$endTime';
      if (!seen.add(signature)) {
        setState(() {
          _timeRangeError = 'Remove duplicate time ranges before continuing.';
        });
        return null;
      }

      if (_isTodaySelected() &&
          _timeToMinutes(startTime) < _minimumMinutesForToday()) {
        setState(() {
          _timeRangeError =
              'Past time ranges cannot be created for today. Choose future times only.';
        });
        return null;
      }

      built.add(
        _TimeRangeInput(
          startTime: startTime,
          endTime: endTime,
        ),
      );
    }

    return built;
  }

  @override
  Widget build(BuildContext context) {
    final doctors = _doctorsForDepartment(_selectedDepartmentId);
    return AdminFormDialog(
      title: 'Bulk Create Slots',
      subtitle: 'Add multiple time ranges at once, using one line per slot.',
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }
            final slots = _validateAndBuildTimeRanges();
            if (slots == null) {
              return;
            }
            Navigator.of(context).pop(
              _BulkSlotFormResult(
                departmentId: _selectedDepartmentId,
                doctorId: _selectedDoctorId,
                date: _dateController.text.trim(),
                status: _status,
                slots: slots,
              ),
            );
          },
          child: const Text('Create Slots'),
        ),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminFormSection(
              title: 'Assignment',
              description: 'Choose where these slots belong before generating them.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue:
                        _selectedDepartmentId.isEmpty ? null : _selectedDepartmentId,
                    decoration: const InputDecoration(
                      labelText: 'Department',
                    ),
                    items: widget.departments
                        .map(
                          (department) => DropdownMenuItem<String>(
                            value: department.id,
                            child: Text(department.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      final nextDoctors = _doctorsForDepartment(value);
                      setState(() {
                        _selectedDepartmentId = value;
                        _selectedDoctorId =
                            nextDoctors.isNotEmpty ? nextDoctors.first.id : '';
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedDoctorId.isEmpty ? null : _selectedDoctorId,
                    decoration: const InputDecoration(
                      labelText: 'Doctor',
                    ),
                    items: doctors
                        .map(
                          (doctor) => DropdownMenuItem<String>(
                            value: doctor.id,
                            child: Text(doctor.fullName),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      setState(() {
                        _selectedDoctorId = value;
                      });
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            AdminFormSection(
              title: 'Bulk Slot Setup',
              description:
                  'Choose the date, default status, and slot times to create.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _dateController,
                    readOnly: true,
                    onTap: _pickDate,
                    decoration: const InputDecoration(
                      labelText: 'Date',
                      suffixIcon: Icon(Icons.calendar_month_rounded),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Select a date.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _status,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                    ),
                    items: const [
                      DropdownMenuItem<String>(
                        value: 'available',
                        child: Text('Available'),
                      ),
                      DropdownMenuItem<String>(
                        value: 'blocked',
                        child: Text('Blocked'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      setState(() {
                        _status = value;
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Time Ranges',
                    style: TextStyle(
                      color: AppTheme.brandBlueDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...List.generate(_timeRanges.length, (index) {
                    final range = _timeRanges[index];
                    final endOptions = _endTimeOptionsFor(range.startTime);
                    final startOptions = _startTimeOptionsForSelectedDate();
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: index == _timeRanges.length - 1 ? 0 : 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: range.startTime,
                              decoration: const InputDecoration(
                                labelText: 'Start',
                              ),
                              items: startOptions
                                  .map(
                                    (time) => DropdownMenuItem<String>(
                                      value: time,
                                      child: Text(time),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) =>
                                  _updateTimeRange(index, startTime: value),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: range.endTime,
                              decoration: const InputDecoration(
                                labelText: 'End',
                              ),
                              items: endOptions
                                  .map(
                                    (time) => DropdownMenuItem<String>(
                                      value: time,
                                      child: Text(time),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) =>
                                  _updateTimeRange(index, endTime: value),
                            ),
                          ),
                          const SizedBox(width: 10),
                          IconButton.filledTonal(
                            onPressed: _timeRanges.length == 1
                                ? null
                                : () => _removeTimeRange(index),
                            icon: const Icon(Icons.delete_outline_rounded),
                            tooltip: 'Remove time range',
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: _addTimeRange,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Another Time Range'),
                    ),
                  ),
                  if (_timeRangeError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _timeRangeError!,
                      style: const TextStyle(
                        color: Color(0xFFD92D20),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Pick the start and end time for each slot you want to create.',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotFormResult {
  const _SlotFormResult({
    required this.departmentId,
    required this.doctorId,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.status,
  });

  final String departmentId;
  final String doctorId;
  final String date;
  final String startTime;
  final String endTime;
  final String status;
}

class _BulkSlotFormResult {
  const _BulkSlotFormResult({
    required this.departmentId,
    required this.doctorId,
    required this.date,
    required this.status,
    required this.slots,
  });

  final String departmentId;
  final String doctorId;
  final String date;
  final String status;
  final List<_TimeRangeInput> slots;
}

class _TimeRangeInput {
  const _TimeRangeInput({
    required this.startTime,
    required this.endTime,
  });

  final String startTime;
  final String endTime;
}

class _BulkTimeRangeDraft {
  const _BulkTimeRangeDraft({
    this.startTime,
    this.endTime,
  });

  final String? startTime;
  final String? endTime;
}
