import 'package:flutter/material.dart';

import '../../../core/models/hospital_info.dart';
import '../../../core/services/admin_service.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_theme.dart';
import 'admin_page_header.dart';

class AdminHospitalInfoScreen extends StatefulWidget {
  const AdminHospitalInfoScreen({
    super.key,
    required this.adminService,
  });

  final AdminService adminService;

  @override
  State<AdminHospitalInfoScreen> createState() => _AdminHospitalInfoScreenState();
}

class _AdminHospitalInfoScreenState extends State<AdminHospitalInfoScreen> {
  late Future<HospitalInfo> _hospitalInfoFuture;
  HospitalInfo? _cachedInfo;
  bool _isSaving = false;
  String? _message;
  bool _messageIsError = false;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _hospitalNameController;
  late final TextEditingController _taglineController;
  late final TextEditingController _addressController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _emergencyPhoneController;
  late final TextEditingController _workingHoursController;
  late final TextEditingController _visitingHoursController;
  late final TextEditingController _websiteController;
  late final TextEditingController _directionsController;
  late final TextEditingController _aboutController;
  late final TextEditingController _noticeController;

  @override
  void initState() {
    super.initState();
    _hospitalNameController = TextEditingController();
    _taglineController = TextEditingController();
    _addressController = TextEditingController();
    _phoneController = TextEditingController();
    _emailController = TextEditingController();
    _emergencyPhoneController = TextEditingController();
    _workingHoursController = TextEditingController();
    _visitingHoursController = TextEditingController();
    _websiteController = TextEditingController();
    _directionsController = TextEditingController();
    _aboutController = TextEditingController();
    _noticeController = TextEditingController();
    _hospitalInfoFuture = _fetchHospitalInfo();
  }

  @override
  void dispose() {
    _hospitalNameController.dispose();
    _taglineController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _emergencyPhoneController.dispose();
    _workingHoursController.dispose();
    _visitingHoursController.dispose();
    _websiteController.dispose();
    _directionsController.dispose();
    _aboutController.dispose();
    _noticeController.dispose();
    super.dispose();
  }

  Future<HospitalInfo> _fetchHospitalInfo() async {
    final info = await widget.adminService.fetchHospitalInfo();
    if (mounted) {
      _cachedInfo = info;
      _applyInfo(info);
    }
    return info;
  }

  Future<void> _refresh() async {
    final nextFuture = _fetchHospitalInfo();
    setState(() {
      _hospitalInfoFuture = nextFuture;
    });
    await nextFuture;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
      _message = null;
    });

    try {
      final updated = await widget.adminService.upsertHospitalInfo(
        hospitalName: _hospitalNameController.text.trim(),
        tagline: _nullable(_taglineController.text),
        address: _nullable(_addressController.text),
        phone: _nullable(_phoneController.text),
        email: _nullable(_emailController.text),
        emergencyPhone: _nullable(_emergencyPhoneController.text),
        workingHours: _nullable(_workingHoursController.text),
        visitingHours: _nullable(_visitingHoursController.text),
        website: _nullable(_websiteController.text),
        directions: _nullable(_directionsController.text),
        about: _nullable(_aboutController.text),
        notice: _nullable(_noticeController.text),
      );
      if (!mounted) {
        return;
      }
      _cachedInfo = updated;
      setState(() {
        _hospitalInfoFuture = Future.value(updated);
        _message = 'Hospital information updated successfully.';
        _messageIsError = false;
        _isSaving = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _message = _friendlyError(error);
        _messageIsError = true;
        _isSaving = false;
      });
    }
  }

  void _applyInfo(HospitalInfo info) {
    _hospitalNameController.text = info.hospitalName;
    _taglineController.text = info.tagline ?? '';
    _addressController.text = info.address ?? '';
    _phoneController.text = info.phone ?? '';
    _emailController.text = info.email ?? '';
    _emergencyPhoneController.text = info.emergencyPhone ?? '';
    _workingHoursController.text = info.workingHours ?? '';
    _visitingHoursController.text = info.visitingHours ?? '';
    _websiteController.text = info.website ?? '';
    _directionsController.text = info.directions ?? '';
    _aboutController.text = info.about ?? '';
    _noticeController.text = info.notice ?? '';
  }

  String? _nullable(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      return error.detail;
    }
    return 'We could not save hospital information right now.';
  }

  @override
  Widget build(BuildContext context) {
    final fieldSpecs = [
      _HospitalFieldSpec(
        controller: _hospitalNameController,
        label: 'Hospital Name',
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Enter the hospital name.';
          }
          return null;
        },
      ),
      _HospitalFieldSpec(controller: _taglineController, label: 'Tagline'),
      _HospitalFieldSpec(
        controller: _addressController,
        label: 'Address',
        maxLines: 2,
      ),
      _HospitalFieldSpec(controller: _phoneController, label: 'Phone'),
      _HospitalFieldSpec(controller: _emailController, label: 'Email'),
      _HospitalFieldSpec(
        controller: _emergencyPhoneController,
        label: 'Emergency Phone',
      ),
      _HospitalFieldSpec(
        controller: _workingHoursController,
        label: 'Working Hours',
      ),
      _HospitalFieldSpec(
        controller: _visitingHoursController,
        label: 'Visiting Hours',
      ),
      _HospitalFieldSpec(controller: _websiteController, label: 'Website'),
      _HospitalFieldSpec(
        controller: _directionsController,
        label: 'Directions',
        maxLines: 3,
      ),
      _HospitalFieldSpec(
        controller: _aboutController,
        label: 'About',
        maxLines: 4,
      ),
      _HospitalFieldSpec(
        controller: _noticeController,
        label: 'Patient Notice',
        maxLines: 3,
      ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FF),
      appBar: AppBar(title: const Text('Manage Hospital Info')),
      body: FutureBuilder<HospitalInfo>(
        future: _hospitalInfoFuture,
        builder: (context, snapshot) {
          final hasVisibleData = _cachedInfo != null || snapshot.data != null;
          final isRefreshing =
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

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
              children: [
                if (isRefreshing) ...[
                  const LinearProgressIndicator(
                    minHeight: 3,
                    color: AppTheme.brandBlue,
                    backgroundColor: Color(0xFFDCE8FF),
                  ),
                  const SizedBox(height: 14),
                ],
                const AdminPageHeader(
                  title: 'Hospital Information',
                  description:
                      'Control the public-facing hospital details shown to patients in the app.',
                  assetPath: 'assets/nav/file_icon.png',
                  iconTint: Color(0xFFEAF4FF),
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
                  padding: const EdgeInsets.all(20),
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
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: fieldSpecs.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            final spec = fieldSpecs[index];
                            return _HospitalInfoField(
                              controller: spec.controller,
                              label: spec.label,
                              validator: spec.validator,
                              maxLines: spec.maxLines,
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _isSaving ? null : _save,
                            child: Text(
                              _isSaving ? 'Saving...' : 'Save Hospital Info',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HospitalFieldSpec {
  const _HospitalFieldSpec({
    required this.controller,
    required this.label,
    this.validator,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final int maxLines;
}

class _HospitalInfoField extends StatelessWidget {
  const _HospitalInfoField({
    required this.controller,
    required this.label,
    this.validator,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label),
    );
  }
}
