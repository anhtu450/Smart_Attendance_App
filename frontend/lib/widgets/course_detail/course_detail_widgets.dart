import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app_theme.dart';
import '../../models/course_detail_model.dart';
import '../../services/course_service.dart';

// ── HEADER TAGS ─────────────────────────────────────────────────────────────

class CourseHeaderTags extends StatelessWidget {
  final String faculty;
  final String schedule;

  const CourseHeaderTags({
    super.key,
    required this.faculty,
    required this.schedule,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.primaryContainer.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          child: Text(
            faculty,
            style: const TextStyle(
              color: AppColors.primaryContainer,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.surfaceContainerHighDark
                : AppColors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          child: Text(
            schedule,
            style: TextStyle(
              color: isDark ? AppColors.outlineDark : AppColors.outline,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

// ── TAKE ATTENDANCE BUTTON ───────────────────────────────────────────────────

class TakeAttendanceButton extends StatelessWidget {
  final VoidCallback onTap;

  const TakeAttendanceButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryContainer,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        elevation: 0,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.how_to_reg, size: 20),
          SizedBox(width: 8),
          Text(
            'Điểm danh lớp này',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

// ── SEARCH BAR ───────────────────────────────────────────────────────────────

class CourseSearchBar extends StatelessWidget {
  final ValueChanged<String>? onChanged;

  const CourseSearchBar({super.key, this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.surfaceContainerDark
            : AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: isDark
              ? AppColors.outlineVariantDark
              : AppColors.outlineVariant,
        ),
      ),
      child: TextField(
        onChanged: onChanged,
        style: TextStyle(
          color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
          fontSize: 14,
        ),
        decoration: InputDecoration(
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          hintText: 'Tìm kiếm sinh viên theo tên hoặc...',
          hintStyle: TextStyle(
            color: isDark ? AppColors.outlineDark : AppColors.outline,
            fontSize: 14,
          ),
          prefixIcon: Icon(
            Icons.search,
            color: isDark ? AppColors.outlineDark : AppColors.outline,
          ),
          suffixIcon: Icon(
            Icons.tune,
            color: isDark ? AppColors.outlineDark : AppColors.outline,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          filled: false,
        ),
      ),
    );
  }
}

// ── STUDENT DETAIL CARD ──────────────────────────────────────────────────────

class StudentDetailCard extends StatelessWidget {
  final CourseDetailStudentModel student;
  final String? courseId;
  final VoidCallback? onAttendanceChanged;

  const StudentDetailCard({
    super.key,
    required this.student,
    this.courseId,
    this.onAttendanceChanged,
  });

  Color _getStatusColor() {
    switch (student.status) {
      case AttendanceStatus.excellent:
        return const Color(0xFF34C759); // Green
      case AttendanceStatus.average:
        return const Color(0xFFFFCC00); // Yellow
      case AttendanceStatus.poor:
        return const Color(0xFFFF3B30); // Red
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark
        ? AppColors.surfaceContainerDark
        : AppColors.surfaceContainerLowest;
    final statusColor = _getStatusColor();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top section
          Row(
            children: [
              // Avatar with status dot
              Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundImage: student.avatarUrl != null
                        ? NetworkImage(student.avatarUrl!)
                        : null,
                    backgroundColor: AppColors.primaryFixed,
                    child: student.avatarUrl == null
                        ? Text(
                            student.name.isNotEmpty
                                ? student.name[0].toUpperCase()
                                : '?',
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.onPrimaryFixed,
                            ),
                          )
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: cardColor, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              // Name and ID
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            student.name,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? AppColors.onSurfaceDark
                                  : AppColors.onSurface,
                            ),
                          ),
                        ),
                        // Badge trạng thái enroll khuôn mặt
                        Tooltip(
                          message: student.hasFaceEncoding
                              ? 'Đã đăng ký khuôn mặt'
                              : 'Chưa đăng ký khuôn mặt',
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: student.hasFaceEncoding
                                  ? Colors.green.withOpacity(0.12)
                                  : Colors.orange.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  student.hasFaceEncoding
                                      ? Icons.face_retouching_natural
                                      : Icons.face_retouching_off,
                                  size: 13,
                                  color: student.hasFaceEncoding
                                      ? Colors.green.shade700
                                      : Colors.orange.shade800,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  student.hasFaceEncoding ? 'AI' : '!',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: student.hasFaceEncoding
                                        ? Colors.green.shade700
                                        : Colors.orange.shade800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'MSSV: ${student.id}',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.outlineDark
                            : AppColors.outline,
                      ),
                    ),
                  ],
                ),
              ),
              // Options
              IconButton(
                onPressed: () {
                  _showStudentOptions(context, isDark);
                },
                icon: Icon(
                  Icons.more_vert,
                  color: isDark ? AppColors.outlineDark : AppColors.outline,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Progress bar section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Chuyên cần',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? AppColors.outlineDark : AppColors.outline,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '${student.attendancePercentage}%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryContainer,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Progress Bar Line
          Container(
            height: 6,
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.surfaceContainerHighDark
                  : AppColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(3),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: student.attendancePercentage / 100,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showStudentProfile(BuildContext context, bool isDark) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Center(child: const CircularProgressIndicator()),
    );
    final profile = await CourseService().getStudentProfile(student.id);
    if (context.mounted) Navigator.pop(context); // Close loading

    if (profile == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không thể lấy thông tin sinh viên')),
        );
      }
      return;
    }

    if (!context.mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark
            ? AppColors.surfaceContainerHighDark
            : AppColors.surfaceContainerLowest,
        title: const Text('Hồ sơ sinh viên'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Họ tên: ${profile['hoTen'] ?? student.name}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Mã SV: ${profile['maSV'] ?? student.id}'),
            const SizedBox(height: 8),
            Text('Email: ${profile['email'] ?? 'Đang cập nhật'}'),
            const SizedBox(height: 8),
            Text('Chuyên cần: ${student.attendancePercentage}%'),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  student.hasFaceEncoding
                      ? Icons.face_retouching_natural
                      : Icons.face_retouching_off,
                  size: 16,
                  color: student.hasFaceEncoding ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 6),
                Text(
                  student.hasFaceEncoding
                      ? 'Khuôn mặt: Đã đăng ký'
                      : 'Khuôn mặt: Chưa đăng ký',
                  style: TextStyle(
                    color: student.hasFaceEncoding
                        ? Colors.green
                        : Colors.orange,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  Future<void> _sendEmail(BuildContext context) async {
    final profile = await CourseService().getStudentProfile(student.id);
    final email =
        profile?['email']?.toString() ?? '${student.id}@st.dainam.edu.vn';

    String? encodeQueryParameters(Map<String, String> params) {
      return params.entries
          .map(
            (e) =>
                '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}',
          )
          .join('&');
    }

    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: email,
      query: encodeQueryParameters(<String, String>{
        'subject': 'Cảnh báo điểm danh - Lớp học phần',
        'body':
            'Chào ${student.name},\n\nHệ thống ghi nhận bạn đã vắng ${student.soBuoiVang} buổi học. Vui lòng đi học đầy đủ để đảm bảo điều kiện dự thi.\n\nTrân trọng,\nGiảng viên phụ trách.',
      }),
    );

    if (await canLaunchUrl(emailLaunchUri)) {
      await launchUrl(emailLaunchUri);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể mở ứng dụng gửi Email trên thiết bị này'),
          ),
        );
      }
    }
  }

  void _showStudentOptions(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark
          ? AppColors.surfaceContainerHighDark
          : AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.outlineVariantDark
                        : AppColors.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(
                  student.name,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? AppColors.onSurfaceDark
                        : AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Xem hồ sơ chi tiết'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showStudentProfile(context, isDark);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.error,
                  ),
                  title: const Text(
                    'Gửi email cảnh báo',
                    style: TextStyle(color: AppColors.error),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _sendEmail(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
