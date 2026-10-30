import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/network/api_config.dart';
import '../models/auth_result.dart';
import 'auth_service.dart';

class GoogleAuthService {
  GoogleAuthService({AuthService? authService, GoogleSignIn? googleSignIn})
    : _authService = authService ?? AuthService(),
      _googleSignIn = googleSignIn ?? _createGoogleSignIn();

  final AuthService _authService;
  final GoogleSignIn _googleSignIn;

  Stream<GoogleSignInAccount?> get userChanges =>
      _googleSignIn.onCurrentUserChanged;

  static GoogleSignIn _createGoogleSignIn() {
    final clientId = ApiConfig.googleWebClientId.trim();
    return GoogleSignIn(
      scopes: const ['email', 'profile'],
      clientId: kIsWeb && clientId.isNotEmpty ? clientId : null,
      serverClientId: !kIsWeb && clientId.isNotEmpty ? clientId : null,
    );
  }

  Future<AuthResult> signIn() async {
    if (ApiConfig.googleWebClientId.trim().isEmpty) {
      return const AuthResult(
        success: false,
        message:
            'Google Login chưa có Client ID. Hãy chạy Flutter với '
            '--dart-define=GOOGLE_WEB_CLIENT_ID=<client-id>.',
      );
    }

    try {
      final account = await _googleSignIn.signIn();
      if (account == null) {
        return const AuthResult(
          success: false,
          message: 'Bạn đã hủy đăng nhập bằng Google.',
        );
      }
      return await completeSignIn(account);
    } on PlatformException catch (error) {
      return AuthResult(success: false, message: _platformErrorMessage(error));
    } catch (error, stackTrace) {
      debugPrint('Google Sign-In failed: $error\n$stackTrace');
      return AuthResult(
        success: false,
        message: kDebugMode
            ? 'Google Sign-In: $error'
            : 'Không thể đăng nhập bằng Google. Vui lòng thử lại.',
      );
    }
  }

  Future<AuthResult> completeSignIn(GoogleSignInAccount account) async {
    try {
      final authentication = await account.authentication;
      final idToken = authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        await _googleSignIn.signOut();
        return const AuthResult(
          success: false,
          message: 'Google không trả về mã xác thực. Vui lòng thử lại.',
        );
      }

      final result = await _authService.googleLogin(idToken: idToken);
      if (!result.success) await _googleSignIn.signOut();
      return result;
    } catch (error, stackTrace) {
      debugPrint('Google token exchange failed: $error\n$stackTrace');
      await _googleSignIn.signOut();
      return AuthResult(
        success: false,
        message: kDebugMode
            ? 'Google Sign-In: $error'
            : 'Không thể đăng nhập bằng Google. Vui lòng thử lại.',
      );
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _authService.logout();
  }

  String _platformErrorMessage(PlatformException error) {
    switch (error.code) {
      case 'sign_in_canceled':
        return 'Bạn đã hủy đăng nhập bằng Google.';
      case 'network_error':
        return 'Không thể kết nối tới Google. Vui lòng kiểm tra mạng.';
      case 'sign_in_failed':
        return 'Google Sign-In chưa được cấu hình đúng cho ứng dụng.';
      default:
        return error.message?.trim().isNotEmpty == true
            ? error.message!.trim()
            : 'Không thể đăng nhập bằng Google. Vui lòng thử lại.';
    }
  }
}
