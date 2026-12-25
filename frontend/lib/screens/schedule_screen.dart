import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import '../app_theme.dart';
import '../models/schedule_model.dart';
import '../services/course_service.dart';
import 'course_detail_screen.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  final CourseService _courseService = CourseService();
  bool _isLoading = true;
  bool _isImporting = false;
  List<ScheduleModel> _schedules = [];

  // Nhóm lịch học theo thứ
  final Map<int, List<ScheduleModel>> _groupedSchedules = {};

  final List<String> _daysOfWeek = [
    '', // Dành cho nút chọn ngày
    'T2',
    'T3',
    'T4',
    'T5',
    'T6',
    'T7',
    'CN',
  ];

  // Tuần đang xem — luôn trỏ về thứ 2 đầu tuần
  late DateTime _currentWeekStart;
  int _selectedDayIndex = DateTime.now().weekday; // 1=T2..7=CN

  @override
  void initState() {
    super.initState();
    // Tính thứ 2 của tuần hiện tại
    final now = DateTime.now();
    _currentWeekStart = now.subtract(Duration(days: now.weekday - 1));
    _selectedDayIndex = now.weekday; // weekday: 1=Mon..7=Sun
    _loadSchedule();
  }

  // Ngày đang được chọn (trong tuần đang xem)
  DateTime get _selectedDate {
    // _selectedDayIndex: 1=T2, 2=T3, ..., 7=CN
    return _currentWeekStart.add(Duration(days: _selectedDayIndex - 1));
  }

  DateTime get _currentWeekEnd => _currentWeekStart.add(const Duration(days: 6));

  bool get _isCurrentWeek {
    final now = DateTime.now();
    final thisWeekStart = now.subtract(Duration(days: now.weekday - 1));
    return _currentWeekStart.year == thisWeekStart.year &&
        _currentWeekStart.month == thisWeekStart.month &&
        _currentWeekStart.day == thisWeekStart.day;
  }

  void _goToPreviousWeek() {
    setState(() {
      _currentWeekStart = _currentWeekStart.subtract(const Duration(days: 7));
    });
  }

  void _goToNextWeek() {
    setState(() {
      _currentWeekStart = _currentWeekStart.add(const Duration(days: 7));
    });
  }

  void _goToCurrentWeek() {
    final now = DateTime.now();
    setState(() {
      _currentWeekStart = now.subtract(Duration(days: now.weekday - 1));
      _selectedDayIndex = now.weekday;
    });
  }

  Future<void> _loadSchedule() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');
      if (userId != null && userId.isNotEmpty) {
        final data = await _courseService.getWeeklySchedule(userId);
        setState(() {
          _schedules = data;
          _groupSchedules();
        });

        if (_courseService.isUsingOfflineData && data.isNotEmpty && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.wifi_off, color: Colors.white, size: 18),
                  SizedBox(width: 8),
                  Text('Đang hiển thị lịch dạy từ bộ nhớ Offline'),
                ],
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error loading schedule: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _groupSchedules() {
    _groupedSchedules.clear();
    for (var s in _schedules) {
      if (!_groupedSchedules.containsKey(s.dayOfWeek)) {
        _groupedSchedules[s.dayOfWeek] = [];
      }
      _groupedSchedules[s.dayOfWeek]!.add(s);
    }
  }

  String _getDayName(int dayOfWeek) {
    if (dayOfWeek >= 2 && dayOfWeek <= 7) {
      return 'Thứ $dayOfWeek';
    } else if (dayOfWeek == 8) {
      return 'Chủ nhật';
    }
    return 'Không xác định';
  }

  String _formatDateShort(DateTime date) {
    return '${date.day}/${date.month}';
  }

  String _formatWeekRange() {
    return '${_formatDateShort(_currentWeekStart)} – ${_formatDateShort(_currentWeekEnd)}/${_currentWeekEnd.year}';
  }

  Future<void> _handleImportExcel() async {
    try {
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
        withData: true,
      );

      if (result != null && result.files.single.bytes != null) {
        setState(() => _isImporting = true);

        final fileBytes = result.files.single.bytes!;
        final fileName = result.files.single.name;

        final response = await _courseService.importScheduleExcel(
          fileBytes,
          fileName,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response['message']),
              backgroundColor: response['success']
                  ? AppColors.success
                  : AppColors.error,
            ),
          );
        }

        if (response['success']) {
          _loadSchedule(); // Reload danh sách lịch học sau khi import thành công
        }
      }
    } catch (e) {
      debugPrint("Error picking file: $e");
    } finally {
      if (mounted) {
        setState(() => _isImporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.surfaceDark : AppColors.surface;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        // Nút tuần trước
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, size: 28),
          color: AppColors.primaryContainer,
          tooltip: 'Tuần trước',
          onPressed: _goToPreviousWeek,
        ),
        title: GestureDetector(
          onTap: !_isCurrentWeek ? _goToCurrentWeek : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isCurrentWeek ? 'Tuần này' : 'Lịch dạy',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: _isCurrentWeek
                      ? AppColors.primaryContainer
                      : (isDark ? AppColors.onSurfaceDark : AppColors.onSurface),
                ),
              ),
              Text(
                _formatWeekRange(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.normal,
                  color: isDark ? AppColors.outlineDark : AppColors.outline,
                ),
              ),
            ],
          ),
        ),
        // Nút tuần sau + import
        actions: [
          IconButton(
            icon: const Icon(Icons.chevron_right, size: 28),
            color: AppColors.primaryContainer,
            tooltip: 'Tuần sau',
            onPressed: _goToNextWeek,
          ),
          if (_schedules.isNotEmpty)
            IconButton(
              icon: _isImporting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_file),
              tooltip: 'Nhập từ Excel',
              onPressed: _isImporting ? null : _handleImportExcel,
            ),
        ],
      ),
      body: Column(
        children: [
          // Nút "Về hôm nay" khi đang xem tuần khác
          if (!_isCurrentWeek)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 2),
              child: TextButton.icon(
                onPressed: _goToCurrentWeek,
                icon: const Icon(Icons.today, size: 16),
                label: const Text('Về tuần hiện tại'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryContainer,
                ),
              ),
            ),
          // Filter Tabs
          _buildDayFilters(isDark),
          const SizedBox(height: 6),
          // Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _schedules.isEmpty
                ? _buildEmptyState(isDark)
                : _buildScheduleList(isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildDayFilters(bool isDark) {
    return SizedBox(
      height: 60,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _daysOfWeek.length,
        itemBuilder: (context, index) {
          if (index == 0) {
            // Nút lịch chọn ngày cụ thể
            return GestureDetector(
              onTap: () async {
                final DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime.now().subtract(const Duration(days: 365)),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                  builder: (context, child) => Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: Theme.of(context).brightness == Brightness.dark
                          ? const ColorScheme.dark(primary: AppColors.primaryContainer)
                          : const ColorScheme.light(primary: AppColors.primaryContainer),
                    ),
                    child: child!,
                  ),
                );
                if (picked != null) {
                  // Tính thứ 2 của tuần chứa ngày được chọn
                  final newWeekStart = picked.subtract(Duration(days: picked.weekday - 1));
                  setState(() {
                    _currentWeekStart = newWeekStart;
                    _selectedDayIndex = picked.weekday;
                  });
                }
              },
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.surfaceContainerHighDark
                      : AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(20),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.calendar_month,
                  color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                  size: 20,
                ),
              ),
            );
          }

          // index 1..7 → T2..CN
          final isSelected = _selectedDayIndex == index;
          // Ngày thực tế của tab này trong tuần đang xem
          final tabDate = _currentWeekStart.add(Duration(days: index - 1));
          final isToday = tabDate.year == DateTime.now().year &&
              tabDate.month == DateTime.now().month &&
              tabDate.day == DateTime.now().day;

          // dayOfWeek trong API: T2=2..T7=7, CN=8
          int apiDay = index == 7 ? 8 : index + 1;
          final hasClass = _groupedSchedules.containsKey(apiDay) &&
              _groupedSchedules[apiDay]!.isNotEmpty;

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedDayIndex = index;
              });
            },
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary
                    : (isDark
                          ? AppColors.surfaceContainerHighDark
                          : AppColors.surfaceContainerHigh),
                borderRadius: BorderRadius.circular(20),
                border: isToday && !isSelected
                    ? Border.all(color: AppColors.primaryContainer, width: 1.5)
                    : null,
              ),
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _daysOfWeek[index],
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : (isDark
                                ? AppColors.onSurfaceDark
                                : AppColors.onSurface),
                      fontWeight: isSelected || isToday
                          ? FontWeight.bold
                          : FontWeight.normal,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '${tabDate.day}',
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : (isToday
                              ? AppColors.primaryContainer
                              : (isDark ? AppColors.outlineDark : AppColors.outline)),
                      fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal,
                      fontSize: 13,
                    ),
                  ),
                  if (hasClass)
                    Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.only(top: 2),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.white : AppColors.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.upload_file_outlined,
              size: 80,
              color: isDark ? AppColors.primaryContainer : AppColors.primary,
            ),
            const SizedBox(height: 24),
            Text(
              'Chưa có dữ liệu lịch dạy',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Vui lòng tải lên file Excel lịch dạy của bạn để hệ thống cập nhật danh sách môn học.',
              style: TextStyle(
                fontSize: 16,
                color: isDark
                    ? AppColors.onSurfaceDark
                    : AppColors.onSurfaceVariant,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            SizedBox(
              height: 56,
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isImporting ? null : _handleImportExcel,
                icon: _isImporting
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.file_upload_outlined, size: 24),
                label: Text(
                  _isImporting ? 'Đang tải lên...' : 'Tải lên file Excel',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleList(bool isDark) {
    // _selectedDayIndex: 1=T2..6=T7, 7=CN
    // API dayOfWeek: T2=2..T7=7, CN=8
    int targetDay = _selectedDayIndex == 7 ? 8 : _selectedDayIndex + 1;
    List<ScheduleModel> displayList = _groupedSchedules[targetDay] ?? [];

    final selDate = _selectedDate;
    final dayLabel = _getDayName(targetDay);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '$dayLabel, ${selDate.day}/${selDate.month}/${selDate.year}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                  ),
                ),
              ),
              if (displayList.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${displayList.length} môn',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryContainer,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: const Color(0xFFFF6D00), // Màu cam "Academic Vitality"
            backgroundColor: Colors.white,
            onRefresh: _loadSchedule, // Hàm trả về Future<void>
            child: displayList.isEmpty
                ? Stack(
                    children: [
                      ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                      ), // ListView rỗng để RefreshIndicator hoạt động được
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.event_busy_outlined,
                              size: 56,
                              color: isDark ? Colors.grey[600] : Colors.grey[400],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Không có môn học nào vào ngày này',
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.onSurfaceDark
                                    : AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: displayList.length,
                    itemBuilder: (context, index) {
                      return _buildScheduleCard(displayList[index], isDark);
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleCard(ScheduleModel model, bool isDark) {
    final outlineColor = isDark
        ? AppColors.outlineDark.withValues(alpha: 0.2)
        : AppColors.outline.withValues(alpha: 0.2);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.surfaceContainerDark
            : AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: outlineColor),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Dải màu dọc bên trái
              Container(
                width: 6,
                color: AppColors.primary,
              ),
              // Nội dung chính
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Hàng 1: Tên môn học & Badge
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              model.courseName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                height: 1.3,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: model.isAttendanceTaken 
                                  ? Colors.green.withValues(alpha: 0.15)
                                  : Colors.orange.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              model.isAttendanceTaken ? 'Đã điểm danh' : 'Chưa điểm danh',
                              style: TextStyle(
                                color: model.isAttendanceTaken ? Colors.green : Colors.deepOrange,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      
                      // Hàng 2: Thời gian, Phòng học, Text phụ
                      Row(
                        children: [
                          Icon(Icons.schedule, size: 18, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Text(
                            '${model.startTime} - ${model.endTime}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: isDark ? AppColors.onSurfaceDark : AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Icon(Icons.room_outlined, size: 18, color: AppColors.error),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              model.room,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: isDark ? AppColors.onSurfaceDark : AppColors.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Mã HP: ${model.courseCode} • Lớp: ${model.className.isNotEmpty ? model.className : model.courseCode}',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Hàng 3: Nút bấm điểm danh và Thông báo đơn xin nghỉ
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Thông báo đơn xin nghỉ
                          if (model.pendingLeaveCount > 0)
                            Expanded(
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.shade50,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.mark_email_unread_outlined, 
                                      size: 16, 
                                      color: Colors.orange.shade800,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${model.pendingLeaveCount} đơn xin phép mới',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.orange.shade800,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            const SizedBox(), // Empty space if no pending leaves
                          
                          // Nút bấm
                          ElevatedButton(
                            onPressed: () {
                              if (model.courseId.isNotEmpty) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => CourseDetailScreen(
                                      courseId: model.courseId,
                                    ),
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Không tìm thấy thông tin môn học')),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Điểm danh',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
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
