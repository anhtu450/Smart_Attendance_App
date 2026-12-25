import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'api_client.dart';
import 'push_notification_service.dart';

/// Service xử lý toàn bộ luồng xác thực bằng Google Sign-In + Firebase ID Token.
///
/// Luồng hoàn chỉnh:
///   [1] GoogleSignIn.signIn()            → Chọn tài khoản Google
///   [2] googleUser.authentication        → Lấy GoogleSignInAuthentication
///   [3] GoogleAuthProvider.credential() → Tạo OAuthCredential
///   [4] FirebaseAuth.signInWithCredential() → Đăng nhập Firebase, nhận UserCredential
///   [5] user.getIdToken()               → Lấy Firebase ID Token (có chữ ký crypto)
///   [6] POST /auth/google-login {idToken} → Backend verify + cấp JWT hệ thống
///   [7] Lưu JWT + thông tin user vào SharedPreferences
class AuthService {
  final ApiClient _apiClient = ApiClient();

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    // serverClientId bắt buộc phải là Web Client ID, nhưng trên Web thì tham số này không được hỗ trợ (cần set null)
    serverClientId: kIsWeb
        ? null
        : '230260881423-qeg9scf48q9ko0ubadt5vtdftt4l279c.apps.googleusercontent.com',
    clientId: kIsWeb
        ? '230260881423-qeg9scf48q9ko0ubadt5vtdftt4l279c.apps.googleusercontent.com'
        : null,
    scopes: ['email', 'profile'],
  );

  // ─────────────────────────────────────────────────────────────────────────
  // PUBLIC: loginWithGoogle
  // ─────────────────────────────────────────────────────────────────────────

  /// Thực hiện đầy đủ luồng đăng nhập Google → Firebase → Backend.
  ///
  /// Returns: `true` nếu đăng nhập thành công, `false` nếu người dùng hủy.
  /// Throws: [AuthException] với message tiếng Việt rõ ràng cho các lỗi cụ thể.
  Future<bool> loginWithGoogle() async {
    // ── BƯỚC 1: Google Sign-In ──────────────────────────────────────────
    final GoogleSignInAccount? googleUser = await _stepGoogleSignIn();
    if (googleUser == null) {
      // Người dùng tự hủy chọn tài khoản — không phải lỗi
      debugPrint('[AuthService] 🔕 Người dùng hủy chọn tài khoản Google.');
      return false;
    }

    // ── BƯỚC 2 & 3: Lấy credentials ─────────────────────────────────────
    final OAuthCredential credential = await _stepGetCredential(googleUser);

    // ── BƯỚC 4: Đăng nhập Firebase Auth ─────────────────────────────────
    final UserCredential userCredential = await _stepFirebaseSignIn(credential);

    // ── BƯỚC 5: Lấy Firebase ID Token ───────────────────────────────────
    final String firebaseIdToken = await _stepGetFirebaseIdToken(
      userCredential.user,
    );

    // ── BƯỚC 6: Gửi lên Backend, nhận JWT hệ thống ──────────────────────
    await _stepCallBackend(firebaseIdToken);

    debugPrint('[AuthService] ✅ Đăng nhập thành công.');
    return true;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PRIVATE STEPS — mỗi bước được bọc try-catch riêng
  // ─────────────────────────────────────────────────────────────────────────

  /// Bước 1: Hiển thị popup Google Sign-In.
  Future<GoogleSignInAccount?> _stepGoogleSignIn() async {
    try {
      // Đăng xuất phiên cũ để force chọn lại tài khoản
      await _googleSignIn.signOut();
      return await _googleSignIn.signIn();
    } catch (e) {
      debugPrint('[AuthService] ❌ Bước 1 - Google Sign-In lỗi: $e');
      throw AuthException(
        'Không thể mở màn hình đăng nhập Google. Vui lòng thử lại.',
      );
    }
  }

  /// Bước 2 & 3: Lấy GoogleSignInAuthentication và tạo OAuthCredential.
  Future<OAuthCredential> _stepGetCredential(
    GoogleSignInAccount googleUser,
  ) async {
    try {
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      if (googleAuth.accessToken == null && googleAuth.idToken == null) {
        throw const AuthException(
          'Không lấy được token từ Google. Kiểm tra kết nối mạng.',
        );
      }

      debugPrint('[AuthService] 🔑 Bước 2 - Đã lấy Google Auth tokens.');

      return GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
    } on AuthException {
      rethrow;
    } catch (e) {
      debugPrint('[AuthService] ❌ Bước 2/3 - Lấy credential lỗi: $e');
      throw AuthException('Lỗi xác thực với Google: ${_cleanError(e)}');
    }
  }

  /// Bước 4: Đăng nhập Firebase Auth bằng Google credential.
  Future<UserCredential> _stepFirebaseSignIn(OAuthCredential credential) async {
    try {
      debugPrint('[AuthService] 🔥 Bước 4 - Đăng nhập Firebase Auth...');
      return await FirebaseAuth.instance.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      debugPrint(
        '[AuthService] ❌ Bước 4 - Firebase Auth lỗi: [${e.code}] ${e.message}',
      );
      throw AuthException(_mapFirebaseError(e));
    } catch (e) {
      debugPrint(
        '[AuthService] ❌ Bước 4 - Firebase chưa khởi tạo hoặc lỗi ngoài dự kiến: $e',
      );
      throw AuthException(
        'Firebase chưa được khởi tạo hoặc xảy ra lỗi không xác định. Chi tiết: ${_cleanError(e)}',
      );
    }
  }

  /// Bước 5: Lấy Firebase ID Token từ user đã đăng nhập.
  /// Token này do Firebase Server ký — Backend dùng để verify.
  Future<String> _stepGetFirebaseIdToken(User? user) async {
    try {
      if (user == null) {
        throw const AuthException(
          'Đăng nhập Firebase thành công nhưng không có thông tin người dùng.',
        );
      }

      debugPrint('[AuthService] 🪪 Bước 5 - Đang lấy Firebase ID Token...');

      // forceRefresh: false vì token vừa được tạo, chưa thể hết hạn
      final String? idToken = await user.getIdToken(false);

      if (idToken == null || idToken.isEmpty) {
        throw const AuthException('Firebase ID Token rỗng. Thử đăng nhập lại.');
      }

      debugPrint(
        '[AuthService] ✔ Bước 5 - Đã lấy Firebase ID Token (${idToken.length} chars).',
      );
      return idToken;
    } on AuthException {
      rethrow;
    } catch (e) {
      debugPrint('[AuthService] ❌ Bước 5 - Lấy ID Token lỗi: $e');
      throw AuthException(
        'Không lấy được Firebase ID Token: ${_cleanError(e)}',
      );
    }
  }

  /// Bước 6: POST Firebase ID Token lên Backend, nhận JWT hệ thống.
  Future<void> _stepCallBackend(String firebaseIdToken) async {
    try {
      debugPrint('[AuthService] 🌐 Bước 6 - Gửi ID Token lên Backend...');

      final response = await _apiClient.dio.post(
        '/auth/google-login',
        data: {'idToken': firebaseIdToken},
      );

      if (response.statusCode == 200) {
        final data = response.data['data'];
        final prefs = await SharedPreferences.getInstance();

        // Lưu JWT, Refresh Token và thông tin user vào SharedPreferences
        await prefs.setString('jwt_token', data['token'] ?? '');
        await prefs.setString('refresh_token', data['refreshToken'] ?? '');
        await prefs.setString('user_id', data['thongTinUser']['id'] ?? '');
        await prefs.setString('user_name', data['thongTinUser']['hoTen'] ?? '');
        await prefs.setString(
          'user_email',
          data['thongTinUser']['email'] ?? '',
        );
        await prefs.setString('user_code', data['thongTinUser']['code'] ?? '');
        await prefs.setString('user_role', data['thongTinUser']['role'] ?? '');

        debugPrint(
          '[AuthService] 💾 Bước 6 - Đã lưu JWT + Refresh Token vào SharedPreferences.',
        );

        // Bước 7: Sync FCM Token lên backend
        try {
          final fcmToken = await PushNotificationService().getToken();
          if (fcmToken != null && fcmToken.isNotEmpty) {
            await _apiClient.dio.post(
              '/auth/update-fcm-token',
              data: {'fcmToken': fcmToken},
            );
            debugPrint('[AuthService] 🔔 Đã đồng bộ FCM Token lên backend.');
          }
        } catch (e) {
          debugPrint('[AuthService] ⚠️ Lỗi đồng bộ FCM Token: $e');
        }
      }
    } on DioException catch (e) {
      debugPrint(
        '[AuthService] ❌ Bước 6 - Lỗi HTTP: [${e.response?.statusCode}] ${e.response?.data}',
      );
      throw AuthException(_mapDioError(e));
    } catch (e) {
      debugPrint('[AuthService] ❌ Bước 6 - Lỗi gọi backend: $e');
      throw AuthException('Lỗi kết nối đến máy chủ: ${_cleanError(e)}');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // HELPER METHODS
  // ─────────────────────────────────────────────────────────────────────────

  /// Ánh xạ FirebaseAuthException code sang thông báo tiếng Việt.
  String _mapFirebaseError(FirebaseAuthException e) {
    switch (e.code) {
      case 'network-request-failed':
        return 'Không có kết nối mạng. Kiểm tra Wi-Fi hoặc 3G/4G và thử lại.';
      case 'invalid-credential':
        return 'Thông tin xác thực Google không hợp lệ. Vui lòng thử lại.';
      case 'user-disabled':
        return 'Tài khoản Google này đã bị vô hiệu hóa trên Firebase.';
      case 'operation-not-allowed':
        return 'Phương thức đăng nhập Google chưa được bật. Liên hệ quản trị viên.';
      case 'token-expired':
        return 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
      default:
        return 'Lỗi Firebase [${e.code}]: ${e.message ?? 'Không xác định.'}';
    }
  }

  /// Ánh xạ DioException sang thông báo tiếng Việt.
  String _mapDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return 'Máy chủ không phản hồi. Kiểm tra kết nối mạng hoặc thử lại sau.';
    }
    if (e.type == DioExceptionType.connectionError) {
      return 'Không thể kết nối đến máy chủ. Kiểm tra địa chỉ server hoặc kết nối mạng.';
    }

    final statusCode = e.response?.statusCode;
    final serverMessage = e.response?.data?['message'] as String?;

    switch (statusCode) {
      case 401:
        return serverMessage ??
            'Firebase ID Token không hợp lệ hoặc đã hết hạn.';
      case 403:
        return serverMessage ??
            'Tài khoản này chưa được cấp quyền truy cập. Liên hệ quản trị viên.';
      case 404:
        return 'Email chưa được đăng ký trong hệ thống.';
      case 500:
        return 'Lỗi máy chủ nội bộ. Vui lòng thử lại sau.';
      default:
        return serverMessage ??
            'Lỗi HTTP ${statusCode ?? '?'}: Không xác định.';
    }
  }

  /// Làm sạch chuỗi lỗi để hiển thị thân thiện hơn.
  String _cleanError(dynamic e) =>
      e.toString().replaceAll('Exception: ', '').trim();

  // ─────────────────────────────────────────────────────────────────────────
  // PUBLIC HELPERS
  // ─────────────────────────────────────────────────────────────────────────

  /// Đăng xuất khỏi Firebase Auth, Google Sign-In và xóa toàn bộ dữ liệu lưu trữ.
  Future<void> logout() async {
    try {
      await FirebaseAuth.instance.signOut();
      await _googleSignIn.signOut();
      debugPrint('[AuthService] 👋 Đã đăng xuất Firebase và Google.');
    } catch (e) {
      debugPrint('[AuthService] ⚠ Lỗi khi đăng xuất Firebase: $e');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    await prefs.remove('user_id');
    await prefs.remove('user_name');
    await prefs.remove('user_email');
    await prefs.remove('user_code');
    await prefs.remove('user_role');
    debugPrint('[AuthService] 🗑 Đã xóa dữ liệu user khỏi SharedPreferences.');
  }

  /// Kiểm tra trạng thái đăng nhập dựa trên JWT token trong SharedPreferences.
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    return token != null && token.isNotEmpty;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Custom Exception — truyền thông báo lỗi tiếng Việt rõ ràng lên UI
// ─────────────────────────────────────────────────────────────────────────────

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}
