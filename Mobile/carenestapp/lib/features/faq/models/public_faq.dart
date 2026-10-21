class PublicFaq {
  const PublicFaq({
    required this.id,
    required this.question,
    required this.answer,
    required this.category,
  });

  factory PublicFaq.fromJson(Map<String, dynamic> json) => PublicFaq(
    id: json['id']?.toString() ?? '',
    question: json['question']?.toString().trim() ?? '',
    answer: json['answer']?.toString().trim() ?? '',
    category: json['category']?.toString().trim() ?? 'General',
  );

  final String id;
  final String question;
  final String answer;
  final String category;
}
