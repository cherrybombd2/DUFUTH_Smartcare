import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/models/admin_user_lookup.dart';
import '../../../core/models/department.dart';
import '../../../core/models/doctor.dart';
import '../../../core/services/admin_service.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_theme.dart';
import 'admin_form_dialog.dart';
import 'admin_page_header.dart';

class AdminDoctorsScreen extends StatefulWidget {
  const AdminDoctorsScreen({
    super.key,
    required this.adminService,
  });

  final AdminService adminService;

  @override
  State<AdminDoctorsScreen> createState() => _AdminDoctorsScreenState();
}

class _AdminDoctorsScreenState extends State<AdminDoctorsScreen> {
  late Future<_AdminDoctorsData> _screenFuture;
  _AdminDoctorsData? _cachedData;
  String? _message;
  bool _messageIsError = false;

  @override
  void initState() {
    super.initState();
    _screenFuture = _loadData();
  }

  Future<_AdminDoctorsData> _loadData() async {
    final results = await Future.wait<Object>([
      widget.adminService.fetchDepartments(),
      widget.adminService.fetchDoctors(),
    ]);
    final departments = results[0] as List<Department>;
    final doctors = results[1] as List<Doctor>;
    final data = _AdminDoctorsData(
      departments: departments,
      doctors: doctors,
    );
    if (mounted) {
      setState(() {
        _cachedData = data;
      });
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
    return 'We could not load doctors right now.';
  }

  Future<void> _openDoctorForm({
    required List<Department> departments,
    Doctor? doctor,
  }) async {
    final activeDepartments =
        departments.where((item) => item.isActive).toList(growable: false);
    final result = await showDialog<_DoctorFormResult>(
      context: context,
      builder: (context) => _DoctorDialog(
        adminService: widget.adminService,
        departments: activeDepartments,
        initialDoctor: doctor,
      ),
    );

    if (result == null) {
      return;
    }

    try {
      if (doctor == null) {
        await widget.adminService.createDoctor(
          departmentId: result.departmentId,
          fullName: result.fullName,
          userId: result.userId,
          gender: result.gender,
          specialty: result.specialty,
          bio: result.bio,
          consultationMode: result.consultationMode,
          yearsOfExperience: result.yearsOfExperience,
          isActive: result.isActive,
        );
      } else {
        await widget.adminService.updateDoctor(
          doctorId: doctor.id,
          departmentId: result.departmentId,
          fullName: result.fullName,
          userId: result.userId,
          gender: result.gender,
          specialty: result.specialty,
          bio: result.bio,
          consultationMode: result.consultationMode,
          yearsOfExperience: result.yearsOfExperience,
          isActive: result.isActive,
        );
      }
      await _refresh();
      if (!mounted) {
        return;
      }
      setState(() {
        _message = doctor == null
            ? 'Doctor created successfully.'
            : 'Doctor updated successfully.';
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

  void _handleAddDoctorPressed() {
    final data = _cachedData;
    if (data == null) {
      return;
    }

    final activeDepartments =
        data.departments.where((item) => item.isActive).toList(growable: false);
    if (activeDepartments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Create or reactivate at least one department before adding a doctor.',
          ),
        ),
      );
      return;
    }

    _openDoctorForm(departments: data.departments);
  }

  Future<void> _toggleDoctor(Doctor doctor) async {
    try {
      await widget.adminService.updateDoctor(
        doctorId: doctor.id,
        isActive: !doctor.isActive,
      );
      await _refresh();
      if (!mounted) {
        return;
      }
      setState(() {
        _message = doctor.isActive ? 'Doctor deactivated.' : 'Doctor activated.';
        _messageIsError = false;
      });
    } catch (error) {
      if (error is ApiException &&
          error.statusCode == 409 &&
          doctor.isActive &&
          mounted) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Deactivate Doctor With Future Appointments?'),
            content: Text(
              '${error.detail}\n\nIf you continue, patients may still have bookings attached to this doctor, so the hospital team should have an alternate plan already in place.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Keep Active'),
              ),
              FilledButton(
                style: AdminActionButtonStyles.cautionFilled(),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Deactivate Anyway'),
              ),
            ],
          ),
        );

        if (confirmed == true) {
          try {
            await widget.adminService.updateDoctor(
              doctorId: doctor.id,
              isActive: false,
              forceDeactivate: true,
            );
            await _refresh();
            if (!mounted) {
              return;
            }
            setState(() {
              _message = 'Doctor deactivated after confirmation.';
              _messageIsError = false;
            });
            return;
          } catch (forcedError) {
            if (!mounted) {
              return;
            }
            setState(() {
              _message = _friendlyError(forcedError);
              _messageIsError = true;
            });
            return;
          }
        }
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _message = _friendlyError(error);
        _messageIsError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FF),
      appBar: AppBar(
        title: const Text('Manage Doctors'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _cachedData == null ? null : _handleAddDoctorPressed,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Doctor'),
      ),
      body: FutureBuilder<_AdminDoctorsData>(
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
          final departmentNames = {
            for (final department in dataResolved.departments)
              department.id: department.name,
          };
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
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
                  title: 'Doctors',
                  description:
                      'Create, edit, activate, and deactivate doctors. Doctors can only belong to active departments.',
                  assetPath: 'assets/admin/doctor_icon.png',
                  iconTint: Color(0xFFFFF3E7),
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
                const SizedBox(height: 20),
                if (dataResolved.doctors.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.medical_services_rounded,
                          size: 42,
                          color: AppTheme.brandBlue,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No doctors yet',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.brandBlueDark,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Create doctor records after your departments are ready.',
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
                    itemCount: dataResolved.doctors.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final doctor = dataResolved.doctors[index];
                      return _AdminDoctorCard(
                        doctor: doctor,
                        departmentName:
                            departmentNames[doctor.departmentId] ?? doctor.departmentId,
                        onEdit: () => _openDoctorForm(
                          departments: dataResolved.departments,
                          doctor: doctor,
                        ),
                        onToggleStatus: () => _toggleDoctor(doctor),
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

class _AdminDoctorsData {
  const _AdminDoctorsData({
    required this.departments,
    required this.doctors,
  });

  final List<Department> departments;
  final List<Doctor> doctors;
}

class _AdminDoctorCard extends StatelessWidget {
  const _AdminDoctorCard({
    required this.doctor,
    required this.departmentName,
    required this.onEdit,
    required this.onToggleStatus,
  });

  final Doctor doctor;
  final String departmentName;
  final VoidCallback onEdit;
  final VoidCallback onToggleStatus;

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
                  doctor.fullName,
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
                  color: doctor.isActive
                      ? const Color(0xFFE8FBF4)
                      : const Color(0xFFFEE4E2),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  doctor.isActive ? 'ACTIVE' : 'INACTIVE',
                  style: TextStyle(
                    color: doctor.isActive
                        ? const Color(0xFF067647)
                        : const Color(0xFFB42318),
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            doctor.specialty?.trim().isNotEmpty == true
                ? doctor.specialty!
                : 'No specialty added yet.',
            style: const TextStyle(color: AppTheme.textMuted),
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
            'Mode: ${doctor.consultationMode ?? 'not set'}',
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 12,
            ),
          ),
          Text(
            'Experience: ${doctor.yearsOfExperience?.toString() ?? 'not set'} years',
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 12,
            ),
          ),
          if (doctor.userId != null && doctor.userId!.trim().isNotEmpty)
            Text(
              'Linked account: ${doctor.linkedAccountEmail ?? doctor.userId}',
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
              ),
            ),
          if (doctor.bio?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Text(
              doctor.bio!,
              style: const TextStyle(color: AppTheme.textMuted),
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
                  style: doctor.isActive
                      ? AdminActionButtonStyles.caution()
                      : AdminActionButtonStyles.positive(),
                  onPressed: onToggleStatus,
                  child: Text(
                    doctor.isActive ? 'Deactivate' : 'Activate',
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

class _DoctorDialog extends StatefulWidget {
  const _DoctorDialog({
    required this.adminService,
    required this.departments,
    this.initialDoctor,
  });

  final AdminService adminService;
  final List<Department> departments;
  final Doctor? initialDoctor;

  @override
  State<_DoctorDialog> createState() => _DoctorDialogState();
}

class _DoctorDialogState extends State<_DoctorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullNameController;
  late final TextEditingController _linkedEmailController;
  late final TextEditingController _specialtyController;
  late final TextEditingController _bioController;
  late final TextEditingController _consultationModeController;
  late final TextEditingController _yearsController;
  late String _selectedDepartmentId;
  String? _selectedGender;
  List<AdminUserLookup> _matchedUsers = const [];
  AdminUserLookup? _selectedLinkedUser;
  String? _selectedLinkedUserId;
  String? _lookupMessage;
  bool _isSearchingUsers = false;
  Timer? _lookupDebounce;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController(
      text: widget.initialDoctor?.fullName ?? '',
    );
    _linkedEmailController = TextEditingController(
      text: widget.initialDoctor?.linkedAccountEmail ?? '',
    );
    _specialtyController = TextEditingController(
      text: widget.initialDoctor?.specialty ?? '',
    );
    _bioController = TextEditingController(
      text: widget.initialDoctor?.bio ?? '',
    );
    _consultationModeController = TextEditingController(
      text: widget.initialDoctor?.consultationMode ?? '',
    );
    _yearsController = TextEditingController(
      text: widget.initialDoctor?.yearsOfExperience?.toString() ?? '',
    );
    _selectedDepartmentId = widget.initialDoctor?.departmentId ??
        (widget.departments.isNotEmpty ? widget.departments.first.id : '');
    _selectedGender = widget.initialDoctor?.gender;
    _selectedLinkedUserId = widget.initialDoctor?.userId;
    _isActive = widget.initialDoctor?.isActive ?? true;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _linkedEmailController.dispose();
    _specialtyController.dispose();
    _bioController.dispose();
    _consultationModeController.dispose();
    _yearsController.dispose();
    _lookupDebounce?.cancel();
    super.dispose();
  }

  void _scheduleLookup(String value) {
    _lookupDebounce?.cancel();
    final trimmed = value.trim();
    if ((_selectedLinkedUser?.email ?? widget.initialDoctor?.linkedAccountEmail) !=
        trimmed) {
      _selectedLinkedUser = null;
      _selectedLinkedUserId = null;
    }
    if (trimmed.length < 3) {
      setState(() {
        _matchedUsers = const [];
        _lookupMessage = trimmed.isEmpty
            ? null
            : 'Type at least 3 characters to search for an account.';
        _isSearchingUsers = false;
      });
      return;
    }

    setState(() {
      _isSearchingUsers = true;
      _lookupMessage = null;
    });

    _lookupDebounce = Timer(
      const Duration(milliseconds: 350),
      () => _searchUsers(trimmed),
    );
  }

  Future<void> _searchUsers(String query) async {
    try {
      final matches = await widget.adminService.searchUsersByEmail(
        emailQuery: query,
        excludeDoctorId: widget.initialDoctor?.id,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _matchedUsers = matches;
        _lookupMessage = matches.isEmpty
            ? 'No matching app account was found for that email yet.'
            : null;
        _isSearchingUsers = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _matchedUsers = const [];
        _lookupMessage = 'We could not search user accounts right now.';
        _isSearchingUsers = false;
      });
    }
  }

  void _selectLinkedUser(AdminUserLookup user) {
    setState(() {
      _selectedLinkedUser = user;
      _selectedLinkedUserId = user.uid;
      _linkedEmailController.text = user.email ?? '';
      _matchedUsers = const [];
      _lookupMessage = 'Linked account selected.';
      if (user.fullName?.trim().isNotEmpty == true) {
        _fullNameController.text = user.fullName!.trim();
      }
      if (user.gender?.trim().isNotEmpty == true) {
        _selectedGender = user.gender!.trim().toLowerCase();
      }
    });
  }

  void _clearLinkedUserSelection() {
    setState(() {
      _selectedLinkedUser = null;
      _selectedLinkedUserId = null;
      _linkedEmailController.clear();
      _matchedUsers = const [];
      _lookupMessage = 'Doctor profile will stay unlinked until you select an app account.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialDoctor != null;
    return AdminFormDialog(
      title: isEditing ? 'Edit Doctor' : 'Create Doctor',
      subtitle: 'Set up the doctor profile and link an app account if needed.',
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
            Navigator.of(context).pop(
              _DoctorFormResult(
                departmentId: _selectedDepartmentId,
                fullName: _fullNameController.text.trim(),
                userId: _selectedLinkedUserId,
                gender: _selectedGender!,
                specialty: _nullable(_specialtyController.text),
                bio: _nullable(_bioController.text),
                consultationMode: _nullable(_consultationModeController.text),
                yearsOfExperience: _nullableInt(_yearsController.text),
                isActive: _isActive,
              ),
            );
          },
          child: Text(isEditing ? 'Save Changes' : 'Create Doctor'),
        ),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminFormSection(
              title: 'Professional Details',
              description: 'Identify the doctor and assign the right department.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue:
                        _selectedDepartmentId.isEmpty ? null : _selectedDepartmentId,
                    items: widget.departments
                        .map(
                          (department) => DropdownMenuItem(
                            value: department.id,
                            child: Text(department.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      setState(() {
                        _selectedDepartmentId = value;
                      });
                    },
                    decoration: const InputDecoration(
                      labelText: 'Department',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Select a department.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _fullNameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter the doctor name.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _specialtyController,
                    decoration: const InputDecoration(
                      labelText: 'Specialty',
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String?>(
                    initialValue: _selectedGender,
                    items: const [
                      DropdownMenuItem(
                        value: null,
                        child: Text('Select gender'),
                      ),
                      DropdownMenuItem(
                        value: 'female',
                        child: Text('Female'),
                      ),
                      DropdownMenuItem(
                        value: 'male',
                        child: Text('Male'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) {
                        setState(() {
                          _selectedGender = null;
                        });
                        return;
                      }
                      setState(() {
                        _selectedGender = value;
                      });
                    },
                    decoration: const InputDecoration(
                      labelText: 'Gender',
                      helperText:
                          'Used for the doctor portal profile icon and other profile displays.',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Select a gender.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            if (_selectedLinkedUser != null || _selectedLinkedUserId != null) ...[
              const SizedBox(height: 18),
            ],
            AdminFormSection(
              title: 'Account Linking',
              description:
                  'Link the doctor to an existing app account by searching with email.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _linkedEmailController,
                    keyboardType: TextInputType.emailAddress,
                    onChanged: _scheduleLookup,
                    decoration: InputDecoration(
                      labelText: 'Find doctor app account by email (optional)',
                      helperText:
                          'Start typing the doctor account email and tap a matching profile to link it.',
                      suffixIcon: _isSearchingUsers
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : (_linkedEmailController.text.trim().isNotEmpty
                              ? IconButton(
                                  onPressed: _clearLinkedUserSelection,
                                  icon: const Icon(Icons.close_rounded),
                                )
                              : null),
                    ),
                  ),
                  if (_selectedLinkedUser != null || _selectedLinkedUserId != null) ...[
                    const SizedBox(height: 10),
                    _LinkedDoctorAccountCard(
                      fullName: _selectedLinkedUser?.fullName ??
                          widget.initialDoctor?.linkedAccountName ??
                          widget.initialDoctor?.fullName,
                      email: _selectedLinkedUser?.email ??
                          widget.initialDoctor?.linkedAccountEmail,
                      role: _selectedLinkedUser?.role ?? 'doctor',
                      status: _selectedLinkedUser?.status ?? 'active',
                      onClear: _clearLinkedUserSelection,
                    ),
                  ],
                  if (_matchedUsers.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _matchedUsers.length,
                        separatorBuilder: (_, index) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final user = _matchedUsers[index];
                          return Material(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => _selectLinkedUser(user),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    const CircleAvatar(
                                      radius: 18,
                                      backgroundColor: Color(0xFFE8F0FF),
                                      child: Icon(
                                        Icons.person_rounded,
                                        color: AppTheme.brandBlue,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            user.fullName?.trim().isNotEmpty == true
                                                ? user.fullName!
                                                : user.email ?? user.uid,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.brandBlueDark,
                                            ),
                                          ),
                                          if (user.email?.trim().isNotEmpty == true)
                                            Text(
                                              user.email!,
                                              style: const TextStyle(
                                                color: AppTheme.textMuted,
                                                fontSize: 12,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      (user.role ?? 'user').toUpperCase(),
                                      style: const TextStyle(
                                        color: AppTheme.textMuted,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  if (_lookupMessage != null) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _lookupMessage!,
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            AdminFormSection(
              title: 'Additional Details',
              description: 'Optional profile information for the doctor record.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _bioController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Bio',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _consultationModeController,
                    decoration: const InputDecoration(
                      labelText: 'Consultation Mode',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _yearsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Years of Experience',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            AdminFormSection(
              title: 'Visibility',
              description: 'Control whether patients can book this doctor.',
              child: SwitchListTile.adaptive(
                value: _isActive,
                onChanged: (value) {
                  setState(() {
                    _isActive = value;
                  });
                },
                contentPadding: EdgeInsets.zero,
                title: const Text('Active'),
                subtitle:
                    const Text('Inactive doctors will not appear in patient booking.'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _nullable(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  int? _nullableInt(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    return int.tryParse(trimmed);
  }
}

class _LinkedDoctorAccountCard extends StatelessWidget {
  const _LinkedDoctorAccountCard({
    required this.fullName,
    required this.email,
    required this.role,
    required this.status,
    required this.onClear,
  });

  final String? fullName;
  final String? email;
  final String? role;
  final String? status;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F9FF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD7E5FF)),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 18,
            backgroundColor: Color(0xFFE8F0FF),
            child: Icon(
              Icons.check_circle_rounded,
              color: AppTheme.brandBlue,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fullName?.trim().isNotEmpty == true
                      ? fullName!
                      : 'Linked account selected',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.brandBlueDark,
                  ),
                ),
                if (email?.trim().isNotEmpty == true)
                  Text(
                    email!,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                    ),
                  ),
                Text(
                  '${(role ?? 'user').toUpperCase()} • ${(status ?? 'unknown').toUpperCase()}',
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Selecting this account will fill the doctor name and gender automatically.',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onClear,
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Clear linked account',
          ),
        ],
      ),
    );
  }
}

class _DoctorFormResult {
  const _DoctorFormResult({
    required this.departmentId,
    required this.fullName,
    required this.userId,
    required this.gender,
    required this.specialty,
    required this.bio,
    required this.consultationMode,
    required this.yearsOfExperience,
    required this.isActive,
  });

  final String departmentId;
  final String fullName;
  final String? userId;
  final String gender;
  final String? specialty;
  final String? bio;
  final String? consultationMode;
  final int? yearsOfExperience;
  final bool isActive;
}
