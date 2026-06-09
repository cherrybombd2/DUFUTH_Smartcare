class AdminAvailabilitySlotSummary {
  const AdminAvailabilitySlotSummary({
    required this.id,
    required this.departmentId,
    required this.doctorId,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.status,
  });

  final String id;
  final String departmentId;
  final String doctorId;
  final String date;
  final String startTime;
  final String endTime;
  final String status;

  factory AdminAvailabilitySlotSummary.fromJson(Map<String, dynamic> json) {
    return AdminAvailabilitySlotSummary(
      id: json['id'] as String? ?? '',
      departmentId: json['departmentId'] as String? ?? '',
      doctorId: json['doctorId'] as String? ?? '',
      date: json['date'] as String? ?? '',
      startTime: json['startTime'] as String? ?? '',
      endTime: json['endTime'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }
}
