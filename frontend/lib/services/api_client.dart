import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_html/html.dart' as html;
import 'dart:typed_data';

class ApiClient {
  /// Base URL của Backend API (ngrok hoặc server thật).
  /// Đây là nơi DUY NHẤT cần sửa khi đổi link Ngrok.
  static const String baseUrl = 'https://theology-pushup-voter.ngrok-free.dev';

  /// Base URL của Web App frontend (trang enroll khuôn mặt, xin nghỉ phép).
  /// Thường trùng với baseUrl nếu host chung, hoặc khác nếu tách riêng.
  /// KHÔNG có dấu / ở cuối.
  static const String baseWebAppUrl = baseUrl;

  late final Dio dio;

  // Dio riêng để gọi /auth/refresh (không qua interceptor tránh vòng lặp vô tận)
  static final Dio _refreshDio = Dio(
    BaseOptions(
      baseUrl: '$baseUrl/api',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'ngrok-skip-browser-warning': 'true'},
    ),
  );

  // Cờ tránh gọi refresh đồng thời nhiều lần
  static bool _isRefreshing = false;

  ApiClient() {
    dio = Dio(
      BaseOptions(
        baseUrl: '$baseUrl/api',
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {'ngrok-skip-browser-warning': 'true'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('jwt_token');
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) async {
          if (e.response?.statusCode == 401 && !_isRefreshing) {
            _isRefreshing = true;
            try {
              final prefs = await SharedPreferences.getInstance();
              final refreshToken = prefs.getString('refresh_token');
              final accessToken = prefs.getString('jwt_token');

              // Nếu có refresh token → thử làm mới
              if (refreshToken != null &&
                  refreshToken.isNotEmpty &&
                  accessToken != null) {
                final refreshResp = await _refreshDio.post(
                  '/auth/refresh',
                  data: {
                    'accessToken': accessToken,
                    'refreshToken': refreshToken,
                  },
                );

                if (refreshResp.statusCode == 200) {
                  // Lưu token mới
                  final newToken = refreshResp.data['token'] as String;
                  final newRefreshToken =
                      refreshResp.data['refreshToken'] as String;
                  await prefs.setString('jwt_token', newToken);
                  await prefs.setString('refresh_token', newRefreshToken);

                  // Gọi lại request gốc với token mới
                  final retryOptions = e.requestOptions;
                  retryOptions.headers['Authorization'] = 'Bearer $newToken';
                  final retryResp = await dio.fetch(retryOptions);
                  return handler.resolve(retryResp);
                }
              }
            } catch (_) {
              // Refresh thất bại → đăng xuất
            } finally {
              _isRefreshing = false;
            }

            // Xóa token và reload về trang Login
            final prefs = await SharedPreferences.getInstance();
            await prefs.remove('jwt_token');
            await prefs.remove('refresh_token');
            await prefs.remove('user_id');
            await prefs.remove('user_name');
            await prefs.remove('user_email');
            await prefs.remove('user_code');
            await prefs.remove('user_role');
            html.window.location.reload();
          }
          return handler.next(e);
        },
      ),
    );
  }

  static void downloadFileWeb(List<int> bytes, String fileName) {
    final blob = html.Blob([Uint8List.fromList(bytes)]);
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute('download', fileName)
      ..click();
    html.Url.revokeObjectUrl(url);
  }
}
