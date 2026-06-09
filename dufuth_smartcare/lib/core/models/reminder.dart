class Reminder {
  const Reminder({
    required this.id,
    required this.appointmentId,
    required this.patientUid,
    this.patientName,
    this.doctorUserUid,
    required this.departmentName,
    required this.doctorName,
    this.doctorGender,
    required this.appointmentDate,
    required this.startTime,
    required this.endTime,
    required this.remindAt,
    required this.title,
    required this.message,
    required this.reminderType,
    required this.status,
  });

  final String id;
  final String appointmentId;
  final String patientUid;
  final String? patientName;
  final String? doctorUserUid;
  final String departmentName;
  final String doctorName;
  final String? doctorGender;
  final String appointmentDate;
  final String startTime;
  final String endTime;
  final String remindAt;
  final String title;
  final String message;
  final String reminderType;
  final String status;

  Reminder copyWith({
    String? id,
    String? appointmentId,
    String? patientUid,
    String? patientName,
    String? doctorUserUid,
    String? departmentName,
    String? doctorName,
    String? doctorGender,
    String? appointmentDate,
    String? startTime,
    String? endTime,
    String? remindAt,
    String? title,
    String? message,
    String? reminderType,
    String? status,
  }) {
    return Reminder(
      id: id ?? this.id,
      appointmentId: appointmentId ?? this.appointmentId,
      patientUid: patientUid ?? this.patientUid,
      patientName: patientName ?? this.patientName,
      doctorUserUid: doctorUserUid ?? this.doctorUserUid,
      departmentName: departmentName ?? this.departmentName,
      doctorName: doctorName ?? this.doctorName,
      doctorGender: doctorGender ?? this.doctorGender,
      appointmentDate: appointmentDate ?? this.appointmentDate,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      remindAt: remindAt ?? this.remindAt,
      title: title ?? this.title,
      message: message ?? this.message,
      reminderType: reminderType ?? this.reminderType,
      status: status ?? this.status,
    );
  }

  factory Reminder.fromJson(Map<String, dynamic> json) {
    return Reminder(
      id: json['id'] as String? ?? '',
      appointmentId: json['appointmentId'] as String? ?? '',
      patientUid: json['patientUid'] as String? ?? '',
      patientName: json['patientName'] as String?,
      doctorUserUid: json['doctorUserUid'] as String?,
      departmentName: json['departmentName'] as String? ?? '',
      doctorName: json['doctorName'] as String? ?? '',
      doctorGender: json['doctorGender'] as String?,
      appointmentDate: json['appointmentDate'] as String? ?? '',
      startTime: json['startTime'] as String? ?? '',
      endTime: json['endTime'] as String? ?? '',
      remindAt: json['remindAt'] as String? ?? '',
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
      reminderType: json['type'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }
}
