class AdminExpiredSlotCleanupResult {
  const AdminExpiredSlotCleanupResult({
    required this.checked,
    required this.matched,
    required this.deleted,
    required this.graceHours,
    required this.applied,
  });

  final int checked;
  final int matched;
  final int deleted;
  final int graceHours;
  final bool applied;

  factory AdminExpiredSlotCleanupResult.fromJson(Map<String, dynamic> json) {
    return AdminExpiredSlotCleanupResult(
      checked: (json['checked'] as num?)?.toInt() ?? 0,
      matched: (json['matched'] as num?)?.toInt() ?? 0,
      deleted: (json['deleted'] as num?)?.toInt() ?? 0,
      graceHours: (json['graceHours'] as num?)?.toInt() ?? 24,
      applied: json['applied'] as bool? ?? false,
    );
  }
}
