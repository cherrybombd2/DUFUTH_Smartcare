import '../config/app_config.dart';
import '../models/availability_slot.dart';
import '../models/doctor_appointment.dart';
import '../models/doctor_appointment_summary.dart';
import '../models/doctor_portal_profile.dart';
import '../models/reminder.dart';
import '../models/reminder_summary.dart';
import 'api_service.dart';
import 'auth_service.dart';

class DoctorService {
  DoctorService({
    required AuthService authService,
    ApiService? apiService,
  })  : _authService = authService,
        _apiService = apiService ?? ApiService(baseUrl: AppConfig.apiBaseUrl);

  final AuthService _authService;
  final ApiService _apiService;

  Future<DoctorPortalProfile> fetchProfile() async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.getWithToken(
      path: '/doctor/profile',
      idToken: idToken,
    );
    return DoctorPortalProfile.fromJson(response);
  }

  Future<List<DoctorAppointmentSummary>> fetchAppointmentSummaries({
    String? date,
    String? statusFilter,
  }) async {
    final idToken = await _authService.getIdToken();
    final query = <String>[
      if (date != null && date.isNotEmpty) 'date=${Uri.encodeQueryComponent(date)}',
      if (statusFilter != null && statusFilter.isNotEmpty)
        'status_filter=${Uri.encodeQueryComponent(statusFilter)}',
    ].join('&');
    final response = await _apiService.getListWithToken(
      path: query.isEmpty ? '/doctor/appointments' : '/doctor/appointments?$query',
      idToken: idToken,
    );
    return response
        .map(
          (item) => DoctorAppointmentSummary.fromJson(
            item as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  Future<DoctorAppointment> fetchAppointmentDetail(String appointmentId) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.getWithToken(
      path: '/doctor/appointments/$appointmentId',
      idToken: idToken,
    );
    return DoctorAppointment.fromJson(response);
  }

  Future<List<AvailabilitySlot>> fetchScheduleSlots({
    String? date,
  }) async {
    final idToken = await _authService.getIdToken();
    final query = <String>[
      if (date != null && date.isNotEmpty) 'date=${Uri.encodeQueryComponent(date)}',
    ].join('&');
    final response = await _apiService.getListWithToken(
      path: query.isEmpty ? '/doctor/schedule' : '/doctor/schedule?$query',
      idToken: idToken,
    );
    return response
        .map((item) => AvailabilitySlot.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<ReminderSummary>> fetchAlertSummaries() async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.getListWithToken(
      path: '/doctor/alerts',
      idToken: idToken,
    );
    return response
        .map(
          (item) => ReminderSummary.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<Reminder> updateAlert({
    required String alertId,
    required String status,
  }) async {
    final idToken = await _authService.getIdToken();
    final response = await _apiService.patchWithToken(
      path: '/doctor/alerts/$alertId',
      idToken: idToken,
      body: {
        'status': status,
      },
    );
    return Reminder.fromJson(response);
  }
}
