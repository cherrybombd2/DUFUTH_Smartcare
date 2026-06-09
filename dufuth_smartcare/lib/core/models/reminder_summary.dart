class ReminderSummary {
  const ReminderSummary({
    required this.id,
    required this.departmentName,
    required this.doctorName,
    this.doctorGender,
    required this.appointmentDate,
    required this.startTime,
    required this.remindAt,
    required this.title,
    required this.message,
    required this.reminderType,
    required this.status,
    this.patientName,
    this.patientGender,
  });

  final String id;
  final String? patientName;
  final String? patientGender;
  final String departmentName;
  final String doctorName;
  final String? doctorGender;
  final String appointmentDate;
  final String startTime;
  final String remindAt;
  final String title;
  final String message;
  final String reminderType;
  final String status;

  ReminderSummary copyWith({
    String? id,
    String? patientName,
    String? patientGender,
    String? departmentName,
    String? doctorName,
    String? doctorGender,
    String? appointmentDate,
    String? startTime,
    String? remindAt,
    String? title,
    String? message,
    String? reminderType,
    String? status,
  }) {
    return ReminderSummary(
      id: id ?? this.id,
      patientName: patientName ?? this.patientName,
      patientGender: patientGender ?? this.patientGender,
      departmentName: departmentName ?? this.departmentName,
      doctorName: doctorName ?? this.doctorName,
      doctorGender: doctorGender ?? this.doctorGender,
      appointmentDate: appointmentDate ?? this.appointmentDate,
      startTime: startTime ?? this.startTime,
      remindAt: remindAt ?? this.remindAt,
      title: title ?? this.title,
      message: message ?? this.message,
      reminderType: reminderType ?? this.reminderType,
      status: status ?? this.status,
    );
  }

  factory ReminderSummary.fromJson(Map<String, dynamic> json) {
    return ReminderSummary(
      id: json['id'] as String? ?? '',
      patientName: json['patientName'] as String?,
      patientGender: json['patientGender'] as String?,
      departmentName: json['departmentName'] as String? ?? '',
      doctorName: json['doctorName'] as String? ?? '',
      doctorGender: json['doctorGender'] as String?,
      appointmentDate: json['appointmentDate'] as String? ?? '',
      startTime: json['startTime'] as String? ?? '',
      remindAt: json['remindAt'] as String? ?? '',
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
      reminderType: json['type'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }
}
