class PublicBlogPageResult {
  const PublicBlogPageResult({
    required this.items,
    required this.totalCount,
    required this.page,
    required this.pageSize,
  });

  factory PublicBlogPageResult.fromJson(Map<String, dynamic> json) =>
      PublicBlogPageResult(
        items: _mapList(json['items'], PublicBlog.fromJson),
        totalCount: _asInt(json['totalCount']),
        page: _asInt(json['page'], fallback: 1),
        pageSize: _asInt(json['pageSize'], fallback: 9),
      );

  final List<PublicBlog> items;
  final int totalCount;
  final int page;
  final int pageSize;

  int get totalPages => totalCount == 0 ? 1 : (totalCount / pageSize).ceil();
}

class PublicBlog {
  const PublicBlog({
    required this.id,
    required this.title,
    required this.slug,
    required this.content,
    required this.viewCount,
    required this.createdAt,
    this.summary,
    this.thumbnailUrl,
    this.authorName,
    this.categoryId,
    this.categoryName,
    this.publishedAt,
  });

  factory PublicBlog.fromJson(Map<String, dynamic> json) => PublicBlog(
    id: json['id']?.toString() ?? '',
    title: json['title']?.toString() ?? '',
    slug: json['slug']?.toString() ?? '',
    summary: _optionalText(json['summary']),
    content: json['content']?.toString() ?? '',
    thumbnailUrl: _optionalText(json['thumbnailUrl']),
    authorName: _optionalText(json['authorName']),
    categoryId: _optionalText(json['categoryId']),
    categoryName: _optionalText(json['categoryName']),
    viewCount: _asInt(json['viewCount']),
    publishedAt: _asNullableDate(json['publishedAt']),
    createdAt: _asNullableDate(json['createdAt']) ?? DateTime.now(),
  );

  final String id;
  final String title;
  final String slug;
  final String? summary;
  final String content;
  final String? thumbnailUrl;
  final String? authorName;
  final String? categoryId;
  final String? categoryName;
  final int viewCount;
  final DateTime? publishedAt;
  final DateTime createdAt;

  DateTime get displayDate => publishedAt ?? createdAt;
}

class PublicBlogCategory {
  const PublicBlogCategory({
    required this.id,
    required this.name,
    required this.slug,
  });

  factory PublicBlogCategory.fromJson(Map<String, dynamic> json) =>
      PublicBlogCategory(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        slug: json['slug']?.toString() ?? '',
      );

  final String id;
  final String name;
  final String slug;
}

List<T> _mapList<T>(dynamic value, T Function(Map<String, dynamic>) mapper) {
  if (value is! List) return <T>[];
  return value
      .whereType<Map>()
      .map((item) => mapper(Map<String, dynamic>.from(item)))
      .toList(growable: false);
}

String? _optionalText(dynamic value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

int _asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

DateTime? _asNullableDate(dynamic value) =>
    value == null ? null : DateTime.tryParse(value.toString());
