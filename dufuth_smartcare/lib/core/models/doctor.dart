class Doctor {
  const Doctor({
    required this.id,
    required this.departmentId,
    required this.fullName,
    required this.isActive,
    this.userId,
    this.linkedAccountName,
    this.linkedAccountEmail,
    this.gender,
    this.specialty,
    this.bio,
    this.consultationMode,
    this.yearsOfExperience,
  });

  final String id;
  final String departmentId;
  final String fullName;
  final bool isActive;
  final String? userId;
  final String? linkedAccountName;
  final String? linkedAccountEmail;
  final String? gender;
  final String? specialty;
  final String? bio;
  final String? consultationMode;
  final int? yearsOfExperience;

  factory Doctor.fromJson(Map<String, dynamic> json) {
    return Doctor(
      id: json['id'] as String? ?? '',
      departmentId: json['departmentId'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      isActive: json['isActive'] as bool? ?? false,
      userId: json['userId'] as String?,
      linkedAccountName: json['linkedAccountName'] as String?,
      linkedAccountEmail: json['linkedAccountEmail'] as String?,
      gender: json['gender'] as String?,
      specialty: json['specialty'] as String?,
      bio: json['bio'] as String?,
      consultationMode: json['consultationMode'] as String?,
      yearsOfExperience: json['yearsOfExperience'] as int?,
    );
  }
}
