class DoctorAppointment {
  const DoctorAppointment({
    required this.id,
    required this.patientUid,
    required this.patientName,
    required this.departmentId,
    required this.departmentName,
    required this.doctorId,
    required this.doctorName,
    required this.slotId,
    required this.appointmentDate,
    required this.startTime,
    required this.endTime,
    required this.status,
    this.patientGender,
    this.patientEmail,
    this.patientPhone,
  });

  final String id;
  final String patientUid;
  final String patientName;
  final String? patientGender;
  final String? patientEmail;
  final String? patientPhone;
  final String departmentId;
  final String departmentName;
  final String doctorId;
  final String doctorName;
  final String slotId;
  final String appointmentDate;
  final String startTime;
  final String endTime;
  final String status;

  DoctorAppointment copyWith({
    String? id,
    String? patientUid,
    String? patientName,
    String? patientGender,
    String? patientEmail,
    String? patientPhone,
    String? departmentId,
    String? departmentName,
    String? doctorId,
    String? doctorName,
    String? slotId,
    String? appointmentDate,
    String? startTime,
    String? endTime,
    String? status,
  }) {
    return DoctorAppointment(
      id: id ?? this.id,
      patientUid: patientUid ?? this.patientUid,
      patientName: patientName ?? this.patientName,
      patientGender: patientGender ?? this.patientGender,
      patientEmail: patientEmail ?? this.patientEmail,
      patientPhone: patientPhone ?? this.patientPhone,
      departmentId: departmentId ?? this.departmentId,
      departmentName: departmentName ?? this.departmentName,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      slotId: slotId ?? this.slotId,
      appointmentDate: appointmentDate ?? this.appointmentDate,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      status: status ?? this.status,
    );
  }

  factory DoctorAppointment.fromJson(Map<String, dynamic> json) {
    return DoctorAppointment(
      id: json['id'] as String? ?? '',
      patientUid: json['patientUid'] as String? ?? '',
      patientName: json['patientName'] as String? ?? '',
      patientGender: json['patientGender'] as String?,
      patientEmail: json['patientEmail'] as String?,
      patientPhone: json['patientPhone'] as String?,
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
