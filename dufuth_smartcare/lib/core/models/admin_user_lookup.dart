class AdminUserLookup {
  const AdminUserLookup({
    required this.uid,
    this.fullName,
    this.email,
    this.role,
    this.status,
    this.gender,
  });

  final String uid;
  final String? fullName;
  final String? email;
  final String? role;
  final String? status;
  final String? gender;

  factory AdminUserLookup.fromJson(Map<String, dynamic> json) {
    return AdminUserLookup(
      uid: json['uid'] as String? ?? '',
      fullName: json['fullName'] as String?,
      email: json['email'] as String?,
      role: json['role'] as String?,
      status: json['status'] as String?,
      gender: json['gender'] as String?,
    );
  }
}
