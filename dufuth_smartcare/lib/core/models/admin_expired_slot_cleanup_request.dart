class AdminExpiredSlotCleanupRequest {
  const AdminExpiredSlotCleanupRequest({
    this.graceHours = 24,
    this.departmentId,
    this.doctorId,
  });

  final int graceHours;
  final String? departmentId;
  final String? doctorId;

  Map<String, dynamic> toJson() {
    return {
      'graceHours': graceHours,
      if (departmentId != null && departmentId!.isNotEmpty)
        'department_id': departmentId,
      if (doctorId != null && doctorId!.isNotEmpty) 'doctor_id': doctorId,
    };
  }
}
