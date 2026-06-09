class DoctorPortalProfile {
  const DoctorPortalProfile({
    required this.id,
    required this.departmentId,
    required this.departmentName,
    required this.fullName,
    required this.isActive,
    this.userId,
    this.specialty,
    this.bio,
    this.consultationMode,
    this.yearsOfExperience,
    this.email,
    this.gender,
    this.phone,
    this.status,
  });

  final String id;
  final String departmentId;
  final String departmentName;
  final String fullName;
  final bool isActive;
  final String? userId;
  final String? specialty;
  final String? bio;
  final String? consultationMode;
  final int? yearsOfExperience;
  final String? email;
  final String? gender;
  final String? phone;
  final String? status;

  factory DoctorPortalProfile.fromJson(Map<String, dynamic> json) {
    return DoctorPortalProfile(
      id: json['id'] as String? ?? '',
      departmentId: json['departmentId'] as String? ?? '',
      departmentName: json['departmentName'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      isActive: json['isActive'] as bool? ?? false,
      userId: json['userId'] as String?,
      specialty: json['specialty'] as String?,
      bio: json['bio'] as String?,
      consultationMode: json['consultationMode'] as String?,
      yearsOfExperience: json['yearsOfExperience'] as int?,
      email: json['email'] as String?,
      gender: json['gender'] as String?,
      phone: json['phone'] as String?,
      status: json['status'] as String?,
    );
  }
}
