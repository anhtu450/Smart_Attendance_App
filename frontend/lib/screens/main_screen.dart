import 'package:flutter/material.dart';
import '../app_theme.dart';
import 'home_screen.dart';
import 'course_list_screen.dart';
import 'report_screen.dart';
import 'account_screen.dart';
import 'schedule_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceContainerLowest;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeScreen(
            onSwitchTab: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
          ),
          _currentIndex == 1 ? ScheduleScreen(key: UniqueKey()) : const SizedBox.shrink(),
          _currentIndex == 2 ? CourseListScreen(key: UniqueKey()) : const SizedBox.shrink(),
          // Load lại trang Báo cáo mỗi khi người dùng bấm vào tab Báo cáo
          _currentIndex == 3 ? ReportScreen(key: UniqueKey()) : const SizedBox.shrink(),
          const AccountScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: bgColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(0, Icons.home_filled, 'Trang chủ', isDark),
                _buildNavItem(1, Icons.calendar_month, 'Lịch học', isDark),
                _buildNavItem(2, Icons.school_outlined, 'Lớp học', isDark),
                _buildNavItem(3, Icons.bar_chart_outlined, 'Báo cáo', isDark),
                _buildNavItem(4, Icons.person_outline, 'Tài khoản', isDark),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label, bool isDark) {
    final isSelected = _currentIndex == index;
    final primary = AppColors.primaryContainer;
    final unselectedColor = isDark ? AppColors.outlineDark : AppColors.outline;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _currentIndex = index;
          });
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? primary.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? primary : unselectedColor, size: 24),
            const SizedBox(height: 4),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? primary : unselectedColor,
                  ),
                  maxLines: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
}
