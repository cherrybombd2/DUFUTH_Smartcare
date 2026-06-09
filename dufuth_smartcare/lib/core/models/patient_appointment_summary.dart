class PatientAppointmentSummary {
  const PatientAppointmentSummary({
    required this.id,
    required this.departmentId,
    required this.departmentName,
    required this.doctorId,
    required this.doctorName,
    this.doctorGender,
    required this.slotId,
    required this.appointmentDate,
    required this.startTime,
    required this.endTime,
    required this.status,
  });

  final String id;
  final String departmentId;
  final String departmentName;
  final String doctorId;
  final String doctorName;
  final String? doctorGender;
  final String slotId;
  final String appointmentDate;
  final String startTime;
  final String endTime;
  final String status;

  PatientAppointmentSummary copyWith({
    String? id,
    String? departmentId,
    String? departmentName,
    String? doctorId,
    String? doctorName,
    String? doctorGender,
    String? slotId,
    String? appointmentDate,
    String? startTime,
    String? endTime,
    String? status,
  }) {
    return PatientAppointmentSummary(
      id: id ?? this.id,
      departmentId: departmentId ?? this.departmentId,
      departmentName: departmentName ?? this.departmentName,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      doctorGender: doctorGender ?? this.doctorGender,
      slotId: slotId ?? this.slotId,
      appointmentDate: appointmentDate ?? this.appointmentDate,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      status: status ?? this.status,
    );
  }

  factory PatientAppointmentSummary.fromJson(Map<String, dynamic> json) {
    return PatientAppointmentSummary(
      id: json['id'] as String? ?? '',
      departmentId: json['departmentId'] as String? ?? '',
      departmentName: json['departmentName'] as String? ?? '',
      doctorId: json['doctorId'] as String? ?? '',
      doctorName: json['doctorName'] as String? ?? '',
      doctorGender: json['doctorGender'] as String?,
      slotId: json['slotId'] as String? ?? '',
      appointmentDate: json['appointmentDate'] as String? ?? '',
      startTime: json['startTime'] as String? ?? '',
      endTime: json['endTime'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }
}
