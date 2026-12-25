import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../../models/course_list_model.dart';
import '../../services/course_service.dart';

// ── COURSE CARD ──────────────────────────────────────────────────────────────

class CourseCard extends StatelessWidget {
  final CourseModel course;
  final VoidCallback? onDetailTap;
  final VoidCallback? onRefresh;

  const CourseCard({super.key, required this.course, this.onDetailTap, this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.surfaceContainerDark : AppColors.surfaceContainerLowest;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Content
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        course.name,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                          height: 1.3,
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      icon: Icon(Icons.more_vert, color: isDark ? AppColors.outlineDark : AppColors.outline),
                      onSelected: (value) {
                        if (value == 'edit') {
                          _showEditDialog(context, isDark);
                        } else if (value == 'delete') {
                          _showDeleteDialog(context, isDark);
                        }
                      },
                      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                        const PopupMenuItem<String>(
                          value: 'edit',
                          child: Text('Chỉnh sửa thông tin'),
                        ),
                        const PopupMenuItem<String>(
                          value: 'delete',
                          child: Text('Xóa lớp học', style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  ],
                ),
                if (course.courseCode.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _InfoRow(icon: Icons.label_outline, text: 'Mã HP: ${course.courseCode}', isDark: isDark),
                ],
                if (course.className.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _InfoRow(icon: Icons.class_outlined, text: 'Lớp: ${course.className}', isDark: isDark),
                ],
                const SizedBox(height: 8),
                _InfoRow(icon: Icons.person_outline, text: course.teacherName, isDark: isDark),
                const SizedBox(height: 8),
                _InfoRow(icon: Icons.access_time, text: course.schedule, isDark: isDark),
                const SizedBox(height: 8),
                _InfoRow(icon: Icons.location_on_outlined, text: course.room, isDark: isDark),
                const SizedBox(height: 16),
                // Button
                ElevatedButton(
                  onPressed: onDetailTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Xem chi tiết',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context, bool isDark) {
    final tenLopCtrl = TextEditingController(text: course.name);
    final phongHocCtrl = TextEditingController(text: course.room);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppColors.surfaceContainerDark : AppColors.surfaceContainerLowest,
        title: const Text('Chỉnh sửa lớp học'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: tenLopCtrl,
              decoration: const InputDecoration(labelText: 'Tên Lớp Học Phần'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phongHocCtrl,
              decoration: const InputDecoration(labelText: 'Phòng Học'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              final service = CourseService();
              final success = await service.updateCourse(course.id, tenLopCtrl.text, phongHocCtrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              if (success && onRefresh != null) {
                onRefresh!();
              } else if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cập nhật thất bại')));
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, bool isDark) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppColors.surfaceContainerDark : AppColors.surfaceContainerLowest,
        title: const Text('Xóa lớp học'),
        content: const Text('Bạn có chắc chắn muốn xóa lớp học phần này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final service = CourseService();
              final success = await service.deleteCourse(course.id);
              if (ctx.mounted) Navigator.pop(ctx);
              if (success) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Xóa lớp học thành công')));
                if (onRefresh != null) onRefresh!();
              } else if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Xóa lớp học thất bại')));
              }
            },
            child: const Text('Xóa', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool isDark;

  const _InfoRow({required this.icon, required this.text, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: isDark ? AppColors.outlineDark : AppColors.outline,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? AppColors.outlineDark : AppColors.outline,
            ),
          ),
        ),
      ],
    );
  }
}

// ── ADD COURSE BUTTON ────────────────────────────────────────────────────────

class AddCourseButton extends StatelessWidget {
  final VoidCallback? onTap;

  const AddCourseButton({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.outlineVariantDark : AppColors.outlineVariant;
    final textColor = isDark ? AppColors.onSurfaceDark : AppColors.onSurface;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(
            color: borderColor,
            width: 1.5,
            style: BorderStyle.solid, // Custom dashed border needed for true fidelity, but solid is fallback
          ),
          color: isDark ? AppColors.surfaceContainerDark.withValues(alpha: 0.5) : AppColors.surfaceContainerLowest.withValues(alpha: 0.5),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.outline, width: 2),
              ),
              child: const Icon(Icons.add, color: AppColors.outline, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              'Đăng ký thêm lớp học phần mới',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: textColor.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── PROGRESS CARD ────────────────────────────────────────────────────────────

class CourseProgressCard extends StatelessWidget {
  final double progress; // 0.0 to 1.0

  const CourseProgressCard({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.surfaceContainerDark : AppColors.surfaceContainerLowest;
    final percentage = (progress * 100).toInt();

    return Container(
      padding: const EdgeInsets.all(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tiến độ học kỳ',
            style: TextStyle(
              fontSize: 13,
              color: isDark ? AppColors.outlineDark : AppColors.outline,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$percentage% Hoàn thành',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          // Progress Bar
          Container(
            height: 8,
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceContainerHighDark : AppColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(4),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: progress,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── NOTIFICATION CARD ────────────────────────────────────────────────────────

class CourseNotificationCard extends StatelessWidget {
  final String weekLabel;
  final String title;
  final String subtitle;

  const CourseNotificationCard({
    super.key,
    required this.weekLabel,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryContainer.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.calendar_today_outlined, color: Colors.white, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              weekLabel,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
