class FaqItem {
  const FaqItem({
    required this.id,
    required this.question,
    required this.answer,
    required this.sortOrder,
    required this.isActive,
    this.category,
  });

  final String id;
  final String question;
  final String answer;
  final String? category;
  final int sortOrder;
  final bool isActive;

  factory FaqItem.fromJson(Map<String, dynamic> json) {
    return FaqItem(
      id: json['id'] as String? ?? '',
      question: json['question'] as String? ?? '',
      answer: json['answer'] as String? ?? '',
      category: json['category'] as String?,
      sortOrder: json['sortOrder'] as int? ?? 0,
      isActive: json['isActive'] as bool? ?? false,
    );
  }
}
