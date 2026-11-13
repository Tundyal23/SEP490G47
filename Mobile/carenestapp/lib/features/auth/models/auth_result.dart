class AuthResult {
  const AuthResult({
    required this.success,
    required this.message,
    this.needsVerification = false,
    this.data,
  });

  final bool success;
  final String message;
  final bool needsVerification;
  final Map<String, dynamic>? data;
}
