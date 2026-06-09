class AdminAppointmentSummary {
  const AdminAppointmentSummary({
    required this.id,
    required this.patientUid,
    required this.departmentName,
    required this.doctorName,
    required this.appointmentDate,
    required this.startTime,
    required this.endTime,
    required this.status,
  });

  final String id;
  final String patientUid;
  final String departmentName;
  final String doctorName;
  final String appointmentDate;
  final String startTime;
  final String endTime;
  final String status;

  factory AdminAppointmentSummary.fromJson(Map<String, dynamic> json) {
    return AdminAppointmentSummary(
      id: json['id'] as String? ?? '',
      patientUid: json['patientUid'] as String? ?? '',
      departmentName: json['departmentName'] as String? ?? '',
      doctorName: json['doctorName'] as String? ?? '',
      appointmentDate: json['appointmentDate'] as String? ?? '',
      startTime: json['startTime'] as String? ?? '',
      endTime: json['endTime'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }
}
