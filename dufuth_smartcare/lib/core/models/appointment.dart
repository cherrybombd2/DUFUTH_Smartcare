class Appointment {
  const Appointment({
    required this.id,
    required this.patientUid,
    required this.departmentId,
    required this.departmentName,
    required this.doctorId,
    required this.doctorName,
    required this.slotId,
    required this.appointmentDate,
    required this.startTime,
    required this.endTime,
    required this.status,
  });

  final String id;
  final String patientUid;
  final String departmentId;
  final String departmentName;
  final String doctorId;
  final String doctorName;
  final String slotId;
  final String appointmentDate;
  final String startTime;
  final String endTime;
  final String status;

  factory Appointment.fromJson(Map<String, dynamic> json) {
    return Appointment(
      id: json['id'] as String? ?? '',
      patientUid: json['patientUid'] as String? ?? '',
      departmentId: json['departmentId'] as String? ?? '',
      departmentName: json['departmentName'] as String? ?? '',
      doctorId: json['doctorId'] as String? ?? '',
      doctorName: json['doctorName'] as String? ?? '',
      slotId: json['slotId'] as String? ?? '',
      appointmentDate: json['appointmentDate'] as String? ?? '',
      startTime: json['startTime'] as String? ?? '',
      endTime: json['endTime'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }
}
