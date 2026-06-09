class DoctorAppointmentSummary {
  const DoctorAppointmentSummary({
    required this.id,
    required this.patientName,
    required this.departmentName,
    required this.doctorId,
    required this.doctorName,
    required this.appointmentDate,
    required this.startTime,
    required this.endTime,
    required this.status,
    this.patientGender,
  });

  final String id;
  final String patientName;
  final String? patientGender;
  final String departmentName;
  final String doctorId;
  final String doctorName;
  final String appointmentDate;
  final String startTime;
  final String endTime;
  final String status;

  DoctorAppointmentSummary copyWith({
    String? id,
    String? patientName,
    String? patientGender,
    String? departmentName,
    String? doctorId,
    String? doctorName,
    String? appointmentDate,
    String? startTime,
    String? endTime,
    String? status,
  }) {
    return DoctorAppointmentSummary(
      id: id ?? this.id,
      patientName: patientName ?? this.patientName,
      patientGender: patientGender ?? this.patientGender,
      departmentName: departmentName ?? this.departmentName,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      appointmentDate: appointmentDate ?? this.appointmentDate,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      status: status ?? this.status,
    );
  }

  factory DoctorAppointmentSummary.fromJson(Map<String, dynamic> json) {
    return DoctorAppointmentSummary(
      id: json['id'] as String? ?? '',
      patientName: json['patientName'] as String? ?? '',
      patientGender: json['patientGender'] as String?,
      departmentName: json['departmentName'] as String? ?? '',
      doctorId: json['doctorId'] as String? ?? '',
      doctorName: json['doctorName'] as String? ?? '',
      appointmentDate: json['appointmentDate'] as String? ?? '',
      startTime: json['startTime'] as String? ?? '',
      endTime: json['endTime'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }
}
