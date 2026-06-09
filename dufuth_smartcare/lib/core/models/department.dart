class Department {
  const Department({
    required this.id,
    required this.name,
    required this.isActive,
    this.description,
    this.icon,
  });

  final String id;
  final String name;
  final bool isActive;
  final String? description;
  final String? icon;

  factory Department.fromJson(Map<String, dynamic> json) {
    return Department(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      isActive: json['isActive'] as bool? ?? false,
      description: json['description'] as String?,
      icon: json['icon'] as String?,
    );
  }
}
