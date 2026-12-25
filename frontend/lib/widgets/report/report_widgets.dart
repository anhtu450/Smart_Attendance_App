import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../../models/report_model.dart';
import 'package:intl/intl.dart';

// ── OVERALL ATTENDANCE CARD ──────────────────────────────────────────────────

class OverallAttendanceCard extends StatelessWidget {
  final String asOfDateText;
  final double presentPercentage;
  final String bestClass;
  final String weeklyTrend;

  const OverallAttendanceCard({
    super.key,
    required this.asOfDateText,
    required this.presentPercentage,
    required this.bestClass,
    required this.weeklyTrend,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.surfaceContainerDark : AppColors.surfaceContainerLowest;
    final int percent = (presentPercentage * 100).round();

    return Container(
      padding: const EdgeInsets.all(20),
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
      child: Column(
        children: [
          // Tiêu đề & Ngày
          Text(
            'Tổng quan chuyên cần',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            asOfDateText,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? AppColors.outlineDark : AppColors.outline,
            ),
          ),
          const SizedBox(height: 24),
          
          // Vòng tròn phần trăm
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 120,
                height: 120,
                child: CircularProgressIndicator(
                  value: presentPercentage,
                  strokeWidth: 10,
                  backgroundColor: AppColors.primaryContainer.withValues(alpha: 0.15),
                  color: AppColors.primaryContainer,
                  strokeCap: StrokeCap.round,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$percent%',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryContainer,
                      height: 1.1,
                    ),
                  ),
                  const Text(
                    'Có mặt',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primaryContainer,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 32),
          
          // Thống kê phụ (Tỷ lệ tốt nhất & Xu hướng)
          Row(
            children: [
              Expanded(
                child: _buildSubStat(
                  isDark: isDark,
                  label: 'Tỷ lệ tốt nhất',
                  value: bestClass,
                  valueColor: AppColors.primaryContainer,
                  bgColor: AppColors.primaryContainer.withValues(alpha: 0.06),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSubStat(
                  isDark: isDark,
                  label: 'Xu hướng tuần',
                  value: weeklyTrend,
                  valueColor: AppColors.success,
                  bgColor: AppColors.success.withValues(alpha: 0.06),
                  icon: Icons.trending_up,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSubStat({
    required bool isDark,
    required String label,
    required String value,
    required Color valueColor,
    required Color bgColor,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: valueColor),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: valueColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── STAT CARD (Có mặt, Đi muộn, Vắng mặt) ────────────────────────────────────

class ReportStatCard extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final IconData icon;

  const ReportStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.surfaceContainerDark : AppColors.surfaceContainerLowest;
    final numberFormat = NumberFormat('#,###');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    numberFormat.format(value),
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'sv',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.outlineDark : AppColors.outline,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── STUDENT LIST TABLE CARD ──────────────────────────────────────────────────

class StudentListCard extends StatefulWidget {
  final List<AttendanceStudentModel> students;
  final int totalRecords;
  final int currentPage;

  const StudentListCard({
    super.key,
    required this.students,
    required this.totalRecords,
    required this.currentPage,
  });

  @override
  State<StudentListCard> createState() => _StudentListCardState();
}

class _StudentListCardState extends State<StudentListCard> {
  int _currentPage = 1;
  final int _pageSize = 10;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.currentPage > 0 ? widget.currentPage : 1;
  }

  @override
  void didUpdateWidget(StudentListCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.students != oldWidget.students) {
      _currentPage = 1;
    }
  }

  void _goToPage(int page, int totalPages) {
    if (page < 1 || page > totalPages) return;
    setState(() {
      _currentPage = page;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.surfaceContainerDark : AppColors.surfaceContainerLowest;
    final dividerColor = isDark ? AppColors.outlineVariantDark : AppColors.outlineVariant;
    final numberFormat = NumberFormat('#,###');

    int totalPages = (widget.students.length / _pageSize).ceil();
    if (totalPages == 0) totalPages = 1;
    if (_currentPage > totalPages) _currentPage = totalPages;

    int startIndex = (_currentPage - 1) * _pageSize;
    int endIndex = startIndex + _pageSize;
    if (endIndex > widget.students.length) endIndex = widget.students.length;

    List<AttendanceStudentModel> displayedStudents = widget.students.sublist(startIndex, endIndex);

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
      child: Column(
        children: [
          // Header: Chi tiết danh sách
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 16, 16),
            child: Row(
              children: [
                Text(
                  'Chi tiết danh sách',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                  ),
                ),
                const Spacer(),
                Icon(Icons.filter_list, size: 22, color: isDark ? AppColors.outlineDark : AppColors.outline),
                const SizedBox(width: 16),
                Icon(Icons.search, size: 22, color: isDark ? AppColors.outlineDark : AppColors.outline),
              ],
            ),
          ),
          
          // Table Headers
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            color: isDark ? AppColors.surfaceContainerHighDark.withValues(alpha: 0.5) : const Color(0xFFF8F9FA),
            child: Row(
              children: [
                Expanded(flex: 3, child: _buildTableHeader('Sinh viên', isDark)),
                Expanded(flex: 2, child: _buildTableHeader('Lớp', isDark)),
                Expanded(flex: 2, child: _buildTableHeader('Thời gian', isDark)),
              ],
            ),
          ),
          
          // Table Rows
          ...displayedStudents.map((s) => _buildStudentRow(s, isDark, dividerColor)),

          // Pagination
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Hiển thị ${displayedStudents.length} trong tổng số ${numberFormat.format(widget.students.length)} bản ghi',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? AppColors.outlineDark : AppColors.outline,
                    ),
                  ),
                ),
                Row(
                  children: [
                    _buildPageButton('<', false, isDark, () => _goToPage(_currentPage - 1, totalPages)),
                    const SizedBox(width: 4),
                    
                    // Logic to show a few page numbers around the current page
                    if (totalPages <= 5)
                      for (int i = 1; i <= totalPages; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: _buildPageButton(i.toString(), _currentPage == i, isDark, () => _goToPage(i, totalPages)),
                        )
                    else ...[
                      if (_currentPage > 2)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: _buildPageButton('1', _currentPage == 1, isDark, () => _goToPage(1, totalPages)),
                        ),
                      if (_currentPage > 3)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: _buildPageButton('...', false, isDark, null),
                        ),
                      
                      for (int i = _currentPage - 1; i <= _currentPage + 1; i++)
                        if (i > 0 && i <= totalPages)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: _buildPageButton(i.toString(), _currentPage == i, isDark, () => _goToPage(i, totalPages)),
                          ),
                          
                      if (_currentPage < totalPages - 2)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: _buildPageButton('...', false, isDark, null),
                        ),
                      if (_currentPage < totalPages - 1)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: _buildPageButton(totalPages.toString(), _currentPage == totalPages, isDark, () => _goToPage(totalPages, totalPages)),
                        ),
                    ],

                    _buildPageButton('>', false, isDark, () => _goToPage(_currentPage + 1, totalPages)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader(String text, bool isDark) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
      ),
    );
  }

  Widget _buildStudentRow(AttendanceStudentModel student, bool isDark, Color dividerColor) {
    final double attendanceVal = double.tryParse(student.time.replaceAll('%', '')) ?? 100;
    final bool isWarning = attendanceVal < 80.0;
    final Color normalTextColor = isDark ? AppColors.onSurfaceDark : AppColors.onSurface;
    final Color attendanceTextColor = isWarning ? Colors.red : normalTextColor;
    final Color warningBgColor = isWarning ? Colors.red.withValues(alpha: 0.05) : Colors.transparent;

    return Container(
      decoration: BoxDecoration(
        color: warningBgColor,
        border: Border(bottom: BorderSide(color: dividerColor.withValues(alpha: 0.5))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          // Sinh viên
          Expanded(
            flex: 3,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundImage: student.avatarUrl != null ? NetworkImage(student.avatarUrl!) : null,
                  backgroundColor: AppColors.primaryFixed,
                  child: student.avatarUrl == null
                      ? Text(student.name[0], style: const TextStyle(fontSize: 12, color: AppColors.onPrimaryFixed))
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.name,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: normalTextColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'MSV: ${student.id}',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? AppColors.outlineDark : AppColors.outline,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Lớp / Vắng
          Expanded(
            flex: 2,
            child: Text(
              student.className,
              style: TextStyle(
                fontSize: 13,
                color: normalTextColor,
              ),
            ),
          ),
          // Thời gian / Tỷ lệ
          Expanded(
            flex: 2,
            child: Row(
              children: [
                if (isWarning) const Icon(Icons.warning_amber_rounded, size: 16, color: Colors.red),
                if (isWarning) const SizedBox(width: 4),
                Text(
                  student.time,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isWarning ? FontWeight.bold : FontWeight.normal,
                    color: attendanceTextColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageButton(String text, bool isActive, bool isDark, VoidCallback? onTap) {
    final bgColor = isActive ? AppColors.primary : Colors.transparent;
    final textColor = isActive ? Colors.white : (isDark ? AppColors.onSurfaceDark : AppColors.onSurface);
    final borderColor = isActive ? Colors.transparent : (isDark ? AppColors.outlineVariantDark : AppColors.outlineVariant);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: borderColor),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
            color: textColor,
          ),
        ),
      ),
    );
  }
}
