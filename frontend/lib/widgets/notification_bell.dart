import 'dart:async';
import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../screens/notification_screen.dart';
import '../services/api_client.dart';

// Global variable to share unread count across screens
final ValueNotifier<int> globalUnreadCount = ValueNotifier<int>(0);

class NotificationBell extends StatefulWidget {
  final bool isDark;
  final VoidCallback? onReturn;

  const NotificationBell({
    super.key,
    required this.isDark,
    this.onReturn,
  });

  /// Phương thức tĩnh để bất kỳ màn hình hoặc service nào cũng có thể gọi làm mới số thông báo
  static Future<void> fetchUnreadCount() async {
    try {
      final response = await ApiClient().dio.get('/ThongBao/unread-count');
      if (response.statusCode == 200 && response.data['success'] == true) {
        globalUnreadCount.value = response.data['unreadCount'] ?? 0;
        return;
      }
    } catch (_) {
      // Fallback nếu endpoint unread-count gặp sự cố thì lấy danh sách đầy đủ
      try {
        final response = await ApiClient().dio.get('/ThongBao');
        if (response.statusCode == 200 && response.data['success'] == true) {
          final notifications = response.data['data'] as List;
          int unread = notifications.where((n) => n['daDoc'] == false).length;
          globalUnreadCount.value = unread;
        }
      } catch (e) {
        debugPrint('Error fetching unread count: $e');
      }
    }
  }

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    NotificationBell.fetchUnreadCount();
    // Polling định kỳ mỗi 8 giây để tự động nhảy số thông báo mới khi đang ở trong app
    _pollingTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) {
        NotificationBell.fetchUnreadCount();
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: globalUnreadCount,
      builder: (context, count, child) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => NotificationScreen(isDark: widget.isDark)),
                );
                // Sau khi quay lại từ màn hình thông báo, cập nhật lại số chưa đọc
                NotificationBell.fetchUnreadCount();
                if (widget.onReturn != null) {
                  widget.onReturn!();
                }
              },
              icon: Icon(
                Icons.notifications_outlined,
                color: widget.isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                size: 26,
              ),
            ),
            if (count > 0)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    count > 99 ? '99+' : count.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
