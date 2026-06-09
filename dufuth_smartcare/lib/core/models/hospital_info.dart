class HospitalInfo {
  const HospitalInfo({
    required this.id,
    required this.hospitalName,
    this.tagline,
    this.address,
    this.phone,
    this.email,
    this.emergencyPhone,
    this.workingHours,
    this.visitingHours,
    this.website,
    this.directions,
    this.about,
    this.notice,
  });

  final String id;
  final String hospitalName;
  final String? tagline;
  final String? address;
  final String? phone;
  final String? email;
  final String? emergencyPhone;
  final String? workingHours;
  final String? visitingHours;
  final String? website;
  final String? directions;
  final String? about;
  final String? notice;

  factory HospitalInfo.fromJson(Map<String, dynamic> json) {
    return HospitalInfo(
      id: json['id'] as String? ?? '',
      hospitalName: json['hospitalName'] as String? ?? '',
      tagline: json['tagline'] as String?,
      address: json['address'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      emergencyPhone: json['emergencyPhone'] as String?,
      workingHours: json['workingHours'] as String?,
      visitingHours: json['visitingHours'] as String?,
      website: json['website'] as String?,
      directions: json['directions'] as String?,
      about: json['about'] as String?,
      notice: json['notice'] as String?,
    );
  }
}
