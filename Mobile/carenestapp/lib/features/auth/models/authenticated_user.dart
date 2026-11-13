class AuthenticatedUser {
  const AuthenticatedUser({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.roles,
    this.avatarUrl,
    this.authProvider = 'email',
  });

  factory AuthenticatedUser.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    return AuthenticatedUser(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      firstName: json['firstName']?.toString().trim() ?? '',
      lastName: json['lastName']?.toString().trim() ?? '',
      avatarUrl: _optionalText(json['avatarUrl']),
      authProvider: json['authProvider']?.toString().toLowerCase() ?? 'email',
      roles: rawRoles is List
          ? rawRoles
                .map((role) => role.toString().trim().toLowerCase())
                .where((role) => role.isNotEmpty)
                .toSet()
          : const <String>{},
    );
  }

  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String? avatarUrl;
  final String authProvider;
  final Set<String> roles;

  String get displayName {
    final fullName = [
      firstName,
      lastName,
    ].where((part) => part.isNotEmpty).join(' ');
    return fullName.isNotEmpty ? fullName : email;
  }

  String get initial {
    final source = displayName.trim();
    return source.isEmpty ? 'U' : source.substring(0, 1).toUpperCase();
  }

  bool hasRole(String role) => roles.contains(role.toLowerCase());

  bool get isGoogleAccount => authProvider == 'google';

  String get roleLabel {
    if (hasRole('family')) return 'Gia đình';
    if (hasRole('caregiver')) return 'Người chăm sóc';
    if (hasRole('moderator')) return 'Kiểm duyệt viên';
    if (hasRole('manager')) return 'Quản lý';
    if (hasRole('admin')) return 'Quản trị viên';
    if (hasRole('financestaff')) return 'Nhân viên tài chính';
    return 'Chưa chọn vai trò';
  }

  static String? _optionalText(dynamic value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }
}
