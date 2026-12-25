import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../../models/teacher_dashboard_model.dart';

// ── STATS CARD ──────────────────────────────────────────────────────────────

/// Thẻ hiển thị số liệu tổng quan (Lớp học / Sinh viên)
class HomeStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const HomeStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.surfaceContainerDark : AppColors.surfaceContainerLowest;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? AppColors.outlineDark : AppColors.outline,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                    letterSpacing: -1,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            icon,
            size: 40,
            color: (isDark ? AppColors.onSurfaceDark : AppColors.onSurface).withValues(alpha: 0.12),
          ),
        ],
      ),
    );
  }
}

// ── ATTENDANCE BANNER ────────────────────────────────────────────────────────

/// Banner CTA để bắt đầu điểm danh ngay
class AttendanceBanner extends StatelessWidget {
  final VoidCallback? onTap;

  const AttendanceBanner({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.primaryContainer,
              AppColors.primaryContainer.withRed(220),
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(AppRadius.xl),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryContainer.withValues(alpha: 0.4),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon hộp thư
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.mark_email_unread_outlined,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ĐIỂM DANH AI NGAY',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      letterSpacing: 0.5,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Nhận diện khuôn mặt tự động',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward, color: Colors.white, size: 22),
          ],
        ),
      ),
    );
  }
}

// ── ATTENDANCE CHART ─────────────────────────────────────────────────────────

/// Biểu đồ chuyên cần theo ngày trong tuần
class AttendanceBarChart extends StatelessWidget {
  final List<AttendanceBarData> data;
  final String periodLabel;
  final String? trendLabel;
  final VoidCallback? onPeriodTap;

  const AttendanceBarChart({
    super.key,
    required this.data,
    required this.periodLabel,
    this.trendLabel,
    this.onPeriodTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.surfaceContainerDark : AppColors.surfaceContainerLowest;

    return Column(
      children: [
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  'Biểu đồ chuyên cần',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                  ),
                ),
                if (trendLabel != null && trendLabel!.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: (trendLabel!.startsWith('+')
                              ? Colors.green
                              : (trendLabel!.startsWith('-') ? Colors.red : Colors.blue))
                          .withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          trendLabel!.startsWith('+')
                              ? Icons.trending_up
                              : (trendLabel!.startsWith('-') ? Icons.trending_down : Icons.trending_flat),
                          size: 14,
                          color: trendLabel!.startsWith('+')
                              ? Colors.green
                              : (trendLabel!.startsWith('-') ? Colors.red : Colors.blue),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          trendLabel!,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: trendLabel!.startsWith('+')
                                ? Colors.green
                                : (trendLabel!.startsWith('-') ? Colors.red : Colors.blue),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            GestureDetector(
              onTap: onPeriodTap,
              child: Text(
                periodLabel,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryContainer,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        // Chart container
        Container(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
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
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: data
                .map(
                  (item) => Expanded(
                    child: _BarColumn(
                      data: item,
                      isDark: isDark,
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _BarColumn extends StatelessWidget {
  final AttendanceBarData data;
  final bool isDark;

  const _BarColumn({required this.data, required this.isDark});

  @override
  Widget build(BuildContext context) {
    const double maxHeight = 120.0;

    final Color presentColor = const Color(0xFF6D2B00);
    final Color absentColor = isDark
        ? const Color(0xFFE8C4B0).withValues(alpha: 0.25)
        : const Color(0xFFE8C4B0);

    final double totalBarHeight = maxHeight;
    final double presentHeight = totalBarHeight * data.presentRatio.clamp(0.0, 1.0);
    final double absentHeight = totalBarHeight * (1 - data.presentRatio).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Tooltip(
        message: data.date.isNotEmpty
            ? 'Ngày: ${data.date}\nĐi học: ${data.presentCount}/${data.totalCount}'
            : 'Chưa có dữ liệu',
        decoration: BoxDecoration(
          color: isDark ? Colors.white : Colors.black87,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: TextStyle(
          color: isDark ? Colors.black : Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        triggerMode: TooltipTriggerMode.tap,
        child: Column(
          children: [
            SizedBox(
              height: maxHeight,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Absent (top, lighter)
                  if (absentHeight > 0)
                    Container(
                      height: absentHeight,
                      decoration: BoxDecoration(
                        color: absentColor,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(6),
                          topRight: Radius.circular(6),
                        ),
                      ),
                    ),
                  // Present (bottom, darker)
                  if (presentHeight > 0)
                    Container(
                      height: presentHeight,
                      decoration: BoxDecoration(
                        color: presentColor,
                        borderRadius: absentHeight > 0
                            ? BorderRadius.zero
                            : const BorderRadius.all(Radius.circular(6)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              data.dayLabel,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.outlineDark : AppColors.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── WARNING STUDENT CARD ─────────────────────────────────────────────────────

/// Thẻ hiển thị một sinh viên trong danh sách cảnh báo
class WarningStudentCard extends StatelessWidget {
  final WarningStudentModel student;

  const WarningStudentCard({super.key, required this.student});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.surfaceContainerDark : AppColors.surfaceContainerLowest;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar
          _StudentAvatar(avatarUrl: student.avatarUrl, name: student.studentName),
          const SizedBox(width: 12),
          // Name + ID
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.studentName,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'MSSV: ${student.studentId}',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.outlineDark : AppColors.outline,
                  ),
                ),
              ],
            ),
          ),
          // Absent info
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Nghỉ ${student.absentSessions} buổi',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.error,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Lớp: ${student.className}',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? AppColors.outlineDark : AppColors.outline,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StudentAvatar extends StatelessWidget {
  final String? avatarUrl;
  final String name;

  const _StudentAvatar({this.avatarUrl, required this.name});

  @override
  Widget build(BuildContext context) {
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: 24,
        backgroundImage: NetworkImage(avatarUrl!),
        backgroundColor: AppColors.primaryFixed,
      );
    }
    // Fallback: initials avatar
    final initials = name.trim().split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join().toUpperCase();
    return CircleAvatar(
      radius: 24,
      backgroundColor: AppColors.primaryFixed,
      child: Text(
        initials,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: AppColors.onPrimaryFixed,
        ),
      ),
    );
  }
}
