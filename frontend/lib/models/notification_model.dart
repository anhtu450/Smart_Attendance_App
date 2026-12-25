class NotificationModel {
  final String id;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    String dateStr = json['ngayTao'] ?? '';
    if (dateStr.isNotEmpty && !dateStr.endsWith('Z')) {
      dateStr += 'Z'; // Ép kiểu về UTC để Flutter parse đúng múi giờ
    }

    return NotificationModel(
      id: json['id'] ?? '',
      title: json['tieuDe'] ?? '',
      body: json['noiDung'] ?? '',
      isRead: json['daDoc'] ?? false,
      createdAt: DateTime.tryParse(dateStr)?.toLocal() ?? DateTime.now(),
    );
  }
}
