class PublicFaq {
  const PublicFaq({
    required this.id,
    required this.question,
    required this.answer,
    required this.category,
  });

  factory PublicFaq.fromJson(Map<String, dynamic> json) => PublicFaq(
    id: (json['id'] ?? json['Id'])?.toString() ?? '',
    question: (json['question'] ?? json['Question'])?.toString().trim() ?? '',
    answer: (json['answer'] ?? json['Answer'])?.toString().trim() ?? '',
    category:
        (json['category'] ?? json['Category'])?.toString().trim() ?? 'General',
  );

  final String id;
  final String question;
  final String answer;
  final String category;
}
