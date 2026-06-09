class AdminUser {
  const AdminUser({
    required this.uid,
    required this.role,
    this.fullName,
    this.email,
    this.phone,
    this.status,
  });

  final String uid;
  final String role;
  final String? fullName;
  final String? email;
  final String? phone;
  final String? status;

  String get displayName {
    final name = fullName?.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }
    final mail = email?.trim();
    if (mail != null && mail.isNotEmpty) {
      return mail;
    }
    return uid;
  }

  bool get isActive => (status ?? '').toLowerCase() == 'active';

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    return AdminUser(
      uid: json['uid'] as String? ?? '',
      role: json['role'] as String? ?? 'user',
      fullName: json['fullName'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      status: json['status'] as String?,
    );
  }
}
