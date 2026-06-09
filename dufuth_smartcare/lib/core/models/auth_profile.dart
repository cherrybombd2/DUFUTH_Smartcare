class AuthProfile {
  const AuthProfile({
    required this.uid,
    required this.role,
    required this.profileComplete,
    this.email,
    this.firebaseDisplayName,
    this.status,
    this.fullName,
    this.phone,
    this.gender,
    this.dateOfBirth,
    this.address,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.medicalRecordNumber,
  });

  final String uid;
  final String role;
  final bool profileComplete;
  final String? email;
  final String? firebaseDisplayName;
  final String? status;
  final String? fullName;
  final String? phone;
  final String? gender;
  final String? dateOfBirth;
  final String? address;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final String? medicalRecordNumber;

  String get displayName {
    if (fullName != null && fullName!.trim().isNotEmpty) {
      return fullName!.trim();
    }
    if (firebaseDisplayName != null && firebaseDisplayName!.trim().isNotEmpty) {
      return firebaseDisplayName!.trim();
    }
    if (email != null && email!.contains('@')) {
      return email!.split('@').first;
    }
    return 'User';
  }

  factory AuthProfile.fromJson(Map<String, dynamic> json) {
    final user = (json['user'] as Map?)?.cast<String, dynamic>() ?? {};
    final patient =
        (json['patient_profile'] as Map?)?.cast<String, dynamic>() ?? {};

    return AuthProfile(
      uid: json['uid'] as String,
      role: (json['role'] as String?) ?? 'patient',
      profileComplete: json['profile_complete'] == true,
      email: json['email'] as String?,
      firebaseDisplayName: json['firebase_display_name'] as String?,
      status: json['status'] as String?,
      fullName: user['full_name'] as String?,
      phone: user['phone'] as String?,
      gender: patient['gender'] as String?,
      dateOfBirth: patient['date_of_birth'] as String?,
      address: patient['address'] as String?,
      emergencyContactName: patient['emergency_contact_name'] as String?,
      emergencyContactPhone: patient['emergency_contact_phone'] as String?,
      medicalRecordNumber: patient['medical_record_number'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'role': role,
      'profile_complete': profileComplete,
      'email': email,
      'firebase_display_name': firebaseDisplayName,
      'status': status,
      'user': {
        'full_name': fullName,
        'phone': phone,
      },
      'patient_profile': {
        'gender': gender,
        'date_of_birth': dateOfBirth,
        'address': address,
        'emergency_contact_name': emergencyContactName,
        'emergency_contact_phone': emergencyContactPhone,
        'medical_record_number': medicalRecordNumber,
      },
    };
  }
}
