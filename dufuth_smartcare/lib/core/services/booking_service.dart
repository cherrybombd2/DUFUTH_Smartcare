import '../models/appointment.dart';
import '../models/availability_slot.dart';
import '../config/app_config.dart';
import '../models/department.dart';
import '../models/doctor.dart';
import '../models/reminder.dart';
import '../models/patient_appointment_summary.dart';
import '../models/reminder_summary.dart';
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

class BookingService {
  BookingService({
    required AuthService authService,
    ApiService? apiService,
  })  : _authService = authService,
        _apiService = apiService ?? ApiService(baseUrl: AppConfig.apiBaseUrl);

  final AuthService _authService;
  final ApiService _apiService;
  static const Duration _referenceCacheTtl = Duration(minutes: 10);
  _CachedValue<List<Department>>? _departmentsCache;
  final Map<String, _CachedValue<List<Doctor>>> _doctorsCache = {};

  void clearReferenceCache() {
    _departmentsCache = null;
    _doctorsCache.clear();
  }

  Future<List<Department>> fetchDepartments() async {
    final cached = _departmentsCache;
    if (cached != null && cached.isValid) {
      return cached.value;
    }

    final idToken = await _authService.getIdToken();
    final response = await _apiService.getListWithToken(
      path: '/departments',
      idToken: idToken,
    );

    final departments = response
        .map((item) => Department.fromJson(item as Map<String, dynamic>))
        .toList();
    _departmentsCache = _CachedValue(
      value: departments,
      expiresAt: DateTime.now().add(_referenceCacheTtl),
    );
    return departments;
  }

  Future<List<Doctor>> fetchDoctors({String? departmentId}) async {
    final cacheKey = departmentId ?? '';
    final cached = _doctorsCache[cacheKey];
    if (cached != null && cached.isValid) {
      return cached.value;
    }

    final idToken = await _authService.getIdToken();
    final query = departmentId == null || departmentId.isEmpty
        ? ''
        : Uri(queryParameters: {'department_id': departmentId}).query;
    final response = await _apiService.getListWithToken(
      path: query.isEmpty ? '/doctors' : '/doctors?$query',
      idToken: idToken,
    );

    final doctors = response
        .map((item) => Doctor.fromJson(item as Map<String, dynamic>))
        .toList();
    _doctorsCache[cacheKey] = _CachedValue(
      value: doctors,
      expiresAt: DateTime.now().add(_referenceCacheTtl),
    );
    return doctors;
  }

  Future<List<AvailabilitySlot>> fetchAvailableSlots({
    String? departmentId,
    String? doctorId,
    String? date,
  }) async {
    final idToken = await _authService.getIdToken();
    final parameters = <String, String>{};
    if (departmentId != null && departmentId.isNotEmpty) {
      parameters['department_id'] = departmentId;
    }
    if (doctorId != null && doctorId.isNotEmpty) {
      parameters['doctor_id'] = doctorId;
    }
    if (date != null && date.isNotEmpty) {
      parameters['date'] = date;
    }
    final query = parameters.isEmpty ? '' : Uri(queryParameters: parameters).query;
    final path = query.isEmpty ? '/availability-slots' : '/availability-slots?$query';
    final response = await _apiService.getListWithToken(
      path: path,
      idToken: idToken,
    );

    return response
        .map((item) => AvailabilitySlot.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Appointment> bookAppointment({
    required String departmentId,
    required String doctorId,
    required String slotId,
  }) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.postWithToken(
      path: '/appointments',
      idToken: idToken,
      body: {
        'department_id': departmentId,
        'doctor_id': doctorId,
        'slot_id': slotId,
      },
    );
    return Appointment.fromJson(response);
  }

  Future<List<PatientAppointmentSummary>> fetchMyAppointmentSummaries() async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.getListWithToken(
      path: '/appointments/me',
      idToken: idToken,
    );

    return response
        .map(
          (item) => PatientAppointmentSummary.fromJson(
            item as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  Future<Appointment> cancelAppointment(String appointmentId) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.postWithToken(
      path: '/appointments/$appointmentId/cancel',
      idToken: idToken,
    );
    return Appointment.fromJson(response);
  }

  Future<Appointment> rescheduleAppointment({
    required String appointmentId,
    required String departmentId,
    required String doctorId,
    required String slotId,
  }) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.postWithToken(
      path: '/appointments/$appointmentId/reschedule',
      idToken: idToken,
      body: {
        'department_id': departmentId,
        'doctor_id': doctorId,
        'slot_id': slotId,
      },
    );
    return Appointment.fromJson(response);
  }

  Future<List<ReminderSummary>> fetchMyReminderSummaries() async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.getListWithToken(
      path: '/reminders/me',
      idToken: idToken,
    );

    return response
        .map(
          (item) => ReminderSummary.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<Reminder> updateReminder({
    required String reminderId,
    required String status,
  }) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.patchWithToken(
      path: '/reminders/$reminderId',
      idToken: idToken,
      body: {
        'status': status,
      },
    );
    return Reminder.fromJson(response);
  }
}
