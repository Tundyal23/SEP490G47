class AdminAccountPage {
  const AdminAccountPage({
    required this.items,
    required this.totalCount,
    required this.page,
    required this.pageSize,
  });

  final List<AdminAccount> items;
  final int totalCount;
  final int page;
  final int pageSize;

  int get totalPages => totalCount == 0 ? 1 : (totalCount / pageSize).ceil();

  factory AdminAccountPage.fromJson(Map<String, dynamic> json) =>
      AdminAccountPage(
        items: (json['items'] as List? ?? const [])
            .whereType<Map>()
            .map(
              (item) => AdminAccount.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList(),
        totalCount: _int(json['totalCount']),
        page: _int(json['page'], fallback: 1),
        pageSize: _int(json['pageSize'], fallback: 20),
      );
}

class AdminAccount {
  const AdminAccount({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.phoneNumber,
    required this.status,
    required this.emailConfirmed,
    required this.isDeleted,
    required this.createdAt,
    required this.lastLoginAt,
    required this.roles,
  });

  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String? phoneNumber;
  final int status;
  final bool emailConfirmed;
  final bool isDeleted;
  final DateTime? createdAt;
  final DateTime? lastLoginAt;
  final List<String> roles;

  String get fullName => '$firstName $lastName'.trim().isEmpty
      ? email
      : '$firstName $lastName'.trim();
  String get role => roles.isEmpty ? 'Chưa gán role' : roles.first;

  factory AdminAccount.fromJson(Map<String, dynamic> json) => AdminAccount(
    id: json['id']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    firstName: json['firstName']?.toString() ?? '',
    lastName: json['lastName']?.toString() ?? '',
    phoneNumber: _text(json['phoneNumber']),
    status: _int(json['status']),
    emailConfirmed: json['emailConfirmed'] == true,
    isDeleted: json['isDeleted'] == true,
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    lastLoginAt: DateTime.tryParse(json['lastLoginAt']?.toString() ?? ''),
    roles: (json['roles'] as List? ?? const [])
        .map((role) => role.toString())
        .where((role) => role.isNotEmpty)
        .toList(),
  );
}

String? _text(dynamic value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

int _int(dynamic value, {int fallback = 0}) =>
    value is num ? value.toInt() : fallback;
