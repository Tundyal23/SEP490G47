class FaqItem {
  const FaqItem({
    required this.id,
    required this.question,
    required this.answer,
    required this.category,
    required this.sortOrder,
    required this.isActive,
    required this.viewCount,
    required this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String question;
  final String answer;
  final String category;
  final int sortOrder;
  final bool isActive;
  final int viewCount;
  final DateTime createdAt;
  final DateTime? updatedAt;

  factory FaqItem.fromJson(Map<String, dynamic> json) => FaqItem(
    id: json['id']?.toString() ?? '',
    question: json['question'] as String? ?? '',
    answer: json['answer'] as String? ?? '',
    category: json['category'] as String? ?? '',
    sortOrder: _asInt(json['sortOrder']),
    isActive: json['isActive'] == true,
    viewCount: _asInt(json['viewCount']),
    createdAt: _asDate(json['createdAt']),
    updatedAt: _asNullableDate(json['updatedAt']),
  );
}

class FaqPageResult {
  const FaqPageResult({
    required this.items,
    required this.totalCount,
    required this.page,
    required this.pageSize,
  });

  final List<FaqItem> items;
  final int totalCount;
  final int page;
  final int pageSize;

  int get totalPages {
    if (totalCount == 0) return 1;
    return (totalCount / (pageSize <= 0 ? 10 : pageSize)).ceil();
  }

  factory FaqPageResult.fromJson(Map<String, dynamic> json) => FaqPageResult(
    items: _mapList(json['items'], FaqItem.fromJson),
    totalCount: _asInt(json['totalCount']),
    page: _asInt(json['page'], fallback: 1),
    pageSize: _asInt(json['pageSize'], fallback: 10),
  );
}

class BlogItem {
  const BlogItem({
    required this.id,
    required this.title,
    required this.slug,
    required this.summary,
    required this.content,
    required this.thumbnailUrl,
    required this.authorName,
    required this.categoryId,
    required this.categoryName,
    required this.status,
    required this.viewCount,
    required this.createdAt,
    required this.isDeleted,
    this.publishedAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String slug;
  final String summary;
  final String content;
  final String thumbnailUrl;
  final String authorName;
  final String? categoryId;
  final String categoryName;
  final int status;
  final int viewCount;
  final DateTime? publishedAt;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isDeleted;

  factory BlogItem.fromJson(Map<String, dynamic> json) => BlogItem(
    id: json['id']?.toString() ?? '',
    title: json['title'] as String? ?? '',
    slug: json['slug'] as String? ?? '',
    summary: json['summary'] as String? ?? '',
    content: json['content'] as String? ?? '',
    thumbnailUrl: json['thumbnailUrl'] as String? ?? '',
    authorName: json['authorName'] as String? ?? '',
    categoryId: json['categoryId']?.toString(),
    categoryName: json['categoryName'] as String? ?? '',
    status: _asInt(json['status']),
    viewCount: _asInt(json['viewCount']),
    publishedAt: _asNullableDate(json['publishedAt']),
    createdAt: _asDate(json['createdAt']),
    updatedAt: _asNullableDate(json['updatedAt']),
    isDeleted: json['isDeleted'] == true,
  );
}

class BlogPageResult {
  const BlogPageResult({
    required this.items,
    required this.totalCount,
    required this.page,
    required this.pageSize,
  });

  final List<BlogItem> items;
  final int totalCount;
  final int page;
  final int pageSize;

  int get totalPages {
    if (totalCount == 0) return 1;
    return (totalCount / (pageSize <= 0 ? 10 : pageSize)).ceil();
  }

  factory BlogPageResult.fromJson(Map<String, dynamic> json) => BlogPageResult(
    items: _mapList(json['items'], BlogItem.fromJson),
    totalCount: _asInt(json['totalCount']),
    page: _asInt(json['page'], fallback: 1),
    pageSize: _asInt(json['pageSize'], fallback: 10),
  );
}

class BlogCategoryItem {
  const BlogCategoryItem({
    required this.id,
    required this.name,
    required this.slug,
    required this.sortOrder,
    required this.createdAt,
    required this.isDeleted,
    required this.blogCount,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String slug;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isDeleted;
  final int blogCount;

  factory BlogCategoryItem.fromJson(Map<String, dynamic> json) =>
      BlogCategoryItem(
        id: json['id']?.toString() ?? '',
        name: json['name'] as String? ?? '',
        slug: json['slug'] as String? ?? '',
        sortOrder: _asInt(json['sortOrder']),
        createdAt: _asDate(json['createdAt']),
        updatedAt: _asNullableDate(json['updatedAt']),
        isDeleted: json['isDeleted'] == true,
        blogCount: _asInt(json['blogCount']),
      );
}

class BlogCategoryPageResult {
  const BlogCategoryPageResult({
    required this.items,
    required this.totalCount,
    required this.page,
    required this.pageSize,
  });

  final List<BlogCategoryItem> items;
  final int totalCount;
  final int page;
  final int pageSize;

  int get totalPages {
    if (totalCount == 0) return 1;
    return (totalCount / (pageSize <= 0 ? 10 : pageSize)).ceil();
  }

  factory BlogCategoryPageResult.fromJson(Map<String, dynamic> json) =>
      BlogCategoryPageResult(
        items: _mapList(json['items'], BlogCategoryItem.fromJson),
        totalCount: _asInt(json['totalCount']),
        page: _asInt(json['page'], fallback: 1),
        pageSize: _asInt(json['pageSize'], fallback: 10),
      );
}

class BlogCategoryOption {
  const BlogCategoryOption({
    required this.id,
    required this.name,
    required this.slug,
  });

  final String id;
  final String name;
  final String slug;

  factory BlogCategoryOption.fromJson(Map<String, dynamic> json) =>
      BlogCategoryOption(
        id: json['id']?.toString() ?? '',
        name: json['name'] as String? ?? '',
        slug: json['slug'] as String? ?? '',
      );
}

class ApiActionResult {
  const ApiActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}

int _asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

DateTime _asDate(dynamic value) =>
    DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now();

DateTime? _asNullableDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}

List<T> _mapList<T>(dynamic source, T Function(Map<String, dynamic>) mapper) {
  if (source is! List) return <T>[];
  return source
      .whereType<Map>()
      .map((item) => mapper(Map<String, dynamic>.from(item)))
      .toList();
}
