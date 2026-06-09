import '../config/app_config.dart';
import '../models/availability_slot.dart';
import '../models/admin_availability_slot_summary.dart';
import '../models/admin_expired_slot_cleanup_request.dart';
import '../models/admin_expired_slot_cleanup_result.dart';
import '../models/admin_appointment_summary.dart';
import '../models/admin_user.dart';
import '../models/admin_user_lookup.dart';
import '../models/department.dart';
import '../models/doctor.dart';
import '../models/faq_item.dart';
import '../models/hospital_info.dart';
import 'api_service.dart';
import 'auth_service.dart';

class _CachedValue<T> {
  const _CachedValue({
    required this.value,
    required this.expiresAt,
  });

  final T value;
  final DateTime expiresAt;

  bool get isValid => DateTime.now().isBefore(expiresAt);
}

class AdminService {
  AdminService({
    required AuthService authService,
    ApiService? apiService,
  })  : _authService = authService,
        _apiService = apiService ?? ApiService(baseUrl: AppConfig.apiBaseUrl);

  final AuthService _authService;
  final ApiService _apiService;
  static const Duration _cacheTtl = Duration(minutes: 10);
  _CachedValue<List<Department>>? _departmentsCache;
  _CachedValue<List<Doctor>>? _doctorsCache;
  final Map<String, _CachedValue<List<AdminUser>>> _usersCache = {};
  final Map<String, _CachedValue<List<AdminAvailabilitySlotSummary>>>
      _availabilityCache = {};
  final Map<String, _CachedValue<List<AdminAppointmentSummary>>>
      _appointmentsCache = {};
  _CachedValue<HospitalInfo>? _hospitalInfoCache;
  _CachedValue<List<FaqItem>>? _faqCache;

  void _clearDepartmentsCache() {
    _departmentsCache = null;
  }

  void _clearDoctorsCache() {
    _doctorsCache = null;
  }

  void _clearUsersCache() {
    _usersCache.clear();
  }

  void _clearAvailabilityCache() {
    _availabilityCache.clear();
  }

  void _clearHospitalInfoCache() {
    _hospitalInfoCache = null;
  }

  void _clearFaqCache() {
    _faqCache = null;
  }

  Future<List<Department>> fetchDepartments() async {
    final cached = _departmentsCache;
    if (cached != null && cached.isValid) {
      return cached.value;
    }

    final idToken = await _authService.getIdToken();
    final response = await _apiService.getListWithToken(
      path: '/admin/departments',
      idToken: idToken,
    );
    final departments = response
        .map((item) => Department.fromJson(item as Map<String, dynamic>))
        .toList();
    _departmentsCache = _CachedValue(
      value: departments,
      expiresAt: DateTime.now().add(_cacheTtl),
    );
    return departments;
  }

  Future<Department> createDepartment({
    required String name,
    String? description,
    String? icon,
    bool isActive = true,
  }) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.postWithToken(
      path: '/admin/departments',
      idToken: idToken,
      body: {
        'name': name,
        'description': description,
        'icon': icon,
        'is_active': isActive,
      },
    );
    _clearDepartmentsCache();
    return Department.fromJson(response);
  }

  Future<Department> updateDepartment({
    required String departmentId,
    String? name,
    String? description,
    String? icon,
    bool? isActive,
  }) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.patchWithToken(
      path: '/admin/departments/$departmentId',
      idToken: idToken,
      body: {
        'name': name,
        'description': description,
        'icon': icon,
        'is_active': isActive,
      },
    );
    _clearDepartmentsCache();
    return Department.fromJson(response);
  }

  Future<void> deleteDepartment({
    required String departmentId,
  }) async {
    final idToken = await _authService.getIdToken();
    await _apiService.deleteWithToken(
      path: '/admin/departments/$departmentId',
      idToken: idToken,
    );
    _clearDepartmentsCache();
  }

  Future<List<Doctor>> fetchDoctors() async {
    final cached = _doctorsCache;
    if (cached != null && cached.isValid) {
      return cached.value;
    }

    final idToken = await _authService.getIdToken();
    final response = await _apiService.getListWithToken(
      path: '/admin/doctors',
      idToken: idToken,
    );
    final doctors = response
        .map((item) => Doctor.fromJson(item as Map<String, dynamic>))
        .toList();
    _doctorsCache = _CachedValue(
      value: doctors,
      expiresAt: DateTime.now().add(_cacheTtl),
    );
    return doctors;
  }

  Future<List<AdminUser>> fetchUsers({
    String? role,
    String? statusFilter,
    String? query,
  }) async {
    final cacheKey = [role ?? '', statusFilter ?? '', query ?? ''].join('|');
    final cached = _usersCache[cacheKey];
    if (cached != null && cached.isValid) {
      return cached.value;
    }

    final idToken = await _authService.getIdToken();
    final params = <String>[
      if (role != null && role.isNotEmpty) 'role=${Uri.encodeQueryComponent(role)}',
      if (statusFilter != null && statusFilter.isNotEmpty)
        'status_filter=${Uri.encodeQueryComponent(statusFilter)}',
      if (query != null && query.isNotEmpty)
        'query=${Uri.encodeQueryComponent(query)}',
    ].join('&');
    final response = await _apiService.getListWithToken(
      path: params.isEmpty ? '/admin/users' : '/admin/users?$params',
      idToken: idToken,
    );
    final users = response
        .map((item) => AdminUser.fromJson(item as Map<String, dynamic>))
        .toList();
    _usersCache[cacheKey] = _CachedValue(
      value: users,
      expiresAt: DateTime.now().add(_cacheTtl),
    );
    return users;
  }

  Future<AdminUser> updateUserStatus({
    required String userId,
    required String status,
  }) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.patchWithToken(
      path: '/admin/users/$userId',
      idToken: idToken,
      body: {
        'status': status,
      },
    );
    _clearUsersCache();
    return AdminUser.fromJson(response);
  }

  Future<List<AdminUserLookup>> searchUsersByEmail({
    required String emailQuery,
    String? excludeDoctorId,
  }) async {
    final idToken = await _authService.getIdToken();
    final query = <String>[
      'email=${Uri.encodeQueryComponent(emailQuery)}',
      if (excludeDoctorId != null && excludeDoctorId.isNotEmpty)
        'exclude_doctor_id=${Uri.encodeQueryComponent(excludeDoctorId)}',
    ].join('&');
    final response = await _apiService.getListWithToken(
      path: '/admin/users/search?$query',
      idToken: idToken,
    );
    return response
        .map((item) => AdminUserLookup.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Doctor> createDoctor({
    required String departmentId,
    required String fullName,
    String? userId,
    String? gender,
    String? specialty,
    String? bio,
    String? consultationMode,
    int? yearsOfExperience,
    bool isActive = true,
  }) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.postWithToken(
      path: '/admin/doctors',
      idToken: idToken,
      body: {
        'department_id': departmentId,
        'full_name': fullName,
        'user_id': userId,
        'gender': gender,
        'specialty': specialty,
        'bio': bio,
        'consultation_mode': consultationMode,
        'years_of_experience': yearsOfExperience,
        'is_active': isActive,
      },
    );
    _clearDoctorsCache();
    _clearUsersCache();
    return Doctor.fromJson(response);
  }

  Future<Doctor> updateDoctor({
    required String doctorId,
    String? departmentId,
    String? fullName,
    String? userId,
    String? gender,
    String? specialty,
    String? bio,
    String? consultationMode,
    int? yearsOfExperience,
    bool? isActive,
    bool forceDeactivate = false,
  }) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.patchWithToken(
      path: '/admin/doctors/$doctorId',
      idToken: idToken,
      body: {
        'department_id': departmentId,
        'full_name': fullName,
        'user_id': userId,
        'gender': gender,
        'specialty': specialty,
        'bio': bio,
        'consultation_mode': consultationMode,
        'years_of_experience': yearsOfExperience,
        'is_active': isActive,
        'force_deactivate': forceDeactivate,
      },
    );
    _clearDoctorsCache();
    _clearUsersCache();
    return Doctor.fromJson(response);
  }

  Future<List<AdminAvailabilitySlotSummary>> fetchAvailabilitySlotSummaries({
    String? departmentId,
    String? doctorId,
    String? date,
  }) async {
    final cacheKey = [departmentId ?? '', doctorId ?? '', date ?? ''].join('|');
    final cached = _availabilityCache[cacheKey];
    if (cached != null && cached.isValid) {
      return cached.value;
    }

    final idToken = await _authService.getIdToken();
    final query = <String>[
      if (departmentId != null && departmentId.isNotEmpty)
        'department_id=${Uri.encodeQueryComponent(departmentId)}',
      if (doctorId != null && doctorId.isNotEmpty)
        'doctor_id=${Uri.encodeQueryComponent(doctorId)}',
      if (date != null && date.isNotEmpty) 'date=${Uri.encodeQueryComponent(date)}',
    ].join('&');
    final response = await _apiService.getListWithToken(
      path: query.isEmpty
          ? '/admin/availability-slots'
          : '/admin/availability-slots?$query',
      idToken: idToken,
    );
    final slots = response
        .map(
          (item) => AdminAvailabilitySlotSummary.fromJson(
            item as Map<String, dynamic>,
          ),
        )
        .toList();
    _availabilityCache[cacheKey] = _CachedValue(
      value: slots,
      expiresAt: DateTime.now().add(_cacheTtl),
    );
    return slots;
  }

  Future<AvailabilitySlot> createAvailabilitySlot({
    required String departmentId,
    required String doctorId,
    required String date,
    required String startTime,
    required String endTime,
    String status = 'available',
  }) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.postWithToken(
      path: '/admin/availability-slots',
      idToken: idToken,
      body: {
        'department_id': departmentId,
        'doctor_id': doctorId,
        'date': date,
        'start_time': startTime,
        'end_time': endTime,
        'status': status,
      },
    );
    _clearAvailabilityCache();
    return AvailabilitySlot.fromJson(response);
  }

  Future<List<AvailabilitySlot>> bulkCreateAvailabilitySlots({
    required String departmentId,
    required String doctorId,
    required String date,
    required List<Map<String, String>> slots,
    String status = 'available',
  }) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.postListWithToken(
      path: '/admin/availability-slots/bulk',
      idToken: idToken,
      body: {
        'department_id': departmentId,
        'doctor_id': doctorId,
        'date': date,
        'status': status,
        'slots': slots,
      },
    );
    _clearAvailabilityCache();
    return response
        .map((item) => AvailabilitySlot.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<AvailabilitySlot> updateAvailabilitySlot({
    required String slotId,
    String? departmentId,
    String? doctorId,
    String? date,
    String? startTime,
    String? endTime,
    String? status,
  }) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.patchWithToken(
      path: '/admin/availability-slots/$slotId',
      idToken: idToken,
      body: {
        'department_id': departmentId,
        'doctor_id': doctorId,
        'date': date,
        'start_time': startTime,
        'end_time': endTime,
        'status': status,
      },
    );
    _clearAvailabilityCache();
    return AvailabilitySlot.fromJson(response);
  }


  Future<AdminExpiredSlotCleanupResult> cleanupExpiredNonBookedSlots({
    AdminExpiredSlotCleanupRequest payload =
        const AdminExpiredSlotCleanupRequest(),
  }) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.postWithToken(
      path: '/admin/maintenance/cleanup-expired-slots',
      idToken: idToken,
      body: payload.toJson(),
    );
    _clearAvailabilityCache();
    return AdminExpiredSlotCleanupResult.fromJson(response);
  }

  Future<List<AdminAppointmentSummary>> fetchAppointmentSummaries({
    String? departmentId,
    String? doctorId,
    String? date,
    String? statusFilter,
  }) async {
    final cacheKey = [
      departmentId ?? '',
      doctorId ?? '',
      date ?? '',
      statusFilter ?? '',
    ].join('|');
    final cached = _appointmentsCache[cacheKey];
    if (cached != null && cached.isValid) {
      return cached.value;
    }

    final idToken = await _authService.getIdToken();
    final query = <String>[
      if (departmentId != null && departmentId.isNotEmpty)
        'department_id=${Uri.encodeQueryComponent(departmentId)}',
      if (doctorId != null && doctorId.isNotEmpty)
        'doctor_id=${Uri.encodeQueryComponent(doctorId)}',
      if (date != null && date.isNotEmpty) 'date=${Uri.encodeQueryComponent(date)}',
      if (statusFilter != null && statusFilter.isNotEmpty)
        'status_filter=${Uri.encodeQueryComponent(statusFilter)}',
    ].join('&');
    final response = await _apiService.getListWithToken(
      path: query.isEmpty ? '/admin/appointments' : '/admin/appointments?$query',
      idToken: idToken,
    );
    final appointments = response
        .map(
          (item) => AdminAppointmentSummary.fromJson(
            item as Map<String, dynamic>,
          ),
        )
        .toList();
    _appointmentsCache[cacheKey] = _CachedValue(
      value: appointments,
      expiresAt: DateTime.now().add(_cacheTtl),
    );
    return appointments;
  }

  Future<HospitalInfo> fetchHospitalInfo() async {
    final cached = _hospitalInfoCache;
    if (cached != null && cached.isValid) {
      return cached.value;
    }

    final idToken = await _authService.getIdToken();
    final response = await _apiService.getWithToken(
      path: '/admin/hospital-info',
      idToken: idToken,
    );
    final hospitalInfo = HospitalInfo.fromJson(response);
    _hospitalInfoCache = _CachedValue(
      value: hospitalInfo,
      expiresAt: DateTime.now().add(_cacheTtl),
    );
    return hospitalInfo;
  }

  Future<HospitalInfo> upsertHospitalInfo({
    required String hospitalName,
    String? tagline,
    String? address,
    String? phone,
    String? email,
    String? emergencyPhone,
    String? workingHours,
    String? visitingHours,
    String? website,
    String? directions,
    String? about,
    String? notice,
  }) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.putWithToken(
      path: '/admin/hospital-info',
      idToken: idToken,
      body: {
        'hospital_name': hospitalName,
        'tagline': tagline,
        'address': address,
        'phone': phone,
        'email': email,
        'emergency_phone': emergencyPhone,
        'working_hours': workingHours,
        'visiting_hours': visitingHours,
        'website': website,
        'directions': directions,
        'about': about,
        'notice': notice,
      },
    );
    _clearHospitalInfoCache();
    return HospitalInfo.fromJson(response);
  }

  Future<List<FaqItem>> fetchFaqItems() async {
    final cached = _faqCache;
    if (cached != null && cached.isValid) {
      return cached.value;
    }

    final idToken = await _authService.getIdToken();
    final response = await _apiService.getListWithToken(
      path: '/admin/faq',
      idToken: idToken,
    );
    final faqItems = response
        .map((item) => FaqItem.fromJson(item as Map<String, dynamic>))
        .toList();
    _faqCache = _CachedValue(
      value: faqItems,
      expiresAt: DateTime.now().add(_cacheTtl),
    );
    return faqItems;
  }

  Future<FaqItem> createFaqItem({
    required String question,
    required String answer,
    String? category,
    int sortOrder = 0,
    bool isActive = true,
  }) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.postWithToken(
      path: '/admin/faq',
      idToken: idToken,
      body: {
        'question': question,
        'answer': answer,
        'category': category,
        'sort_order': sortOrder,
        'is_active': isActive,
      },
    );
    _clearFaqCache();
    return FaqItem.fromJson(response);
  }

  Future<FaqItem> updateFaqItem({
    required String faqId,
    String? question,
    String? answer,
    String? category,
    int? sortOrder,
    bool? isActive,
  }) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.patchWithToken(
      path: '/admin/faq/$faqId',
      idToken: idToken,
      body: {
        'question': question,
        'answer': answer,
        'category': category,
        'sort_order': sortOrder,
        'is_active': isActive,
      },
    );
    _clearFaqCache();
    return FaqItem.fromJson(response);
  }
}
