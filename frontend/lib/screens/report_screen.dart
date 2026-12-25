import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/report_model.dart';
import '../models/course_list_model.dart';
import '../widgets/notification_bell.dart';
import '../widgets/report/report_widgets.dart';
import '../services/api_client.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/course_service.dart';

class ReportScreen extends StatefulWidget {
  final ReportScreenModel? screenData;

  const ReportScreen({super.key, this.screenData});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  // State variables
  late Future<ReportScreenModel> _reportFuture;
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Danh sách lớp học phần
  List<CourseModel> _courses = [];
  bool _isLoadingCourses = true;
  CourseModel? _selectedCourse;
  String? _currentClassId;

  // Biểu đồ xu hướng — lấy từ API
  List<FlSpot> _trendSpots = [];
  bool _isLoadingTrend = false;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..forward();
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);

    if (widget.screenData != null) {
      _isLoadingCourses = false;
      _reportFuture = Future.value(widget.screenData!);
    } else {
      _loadCourses();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  // Load toàn bộ lớp học phần của giảng viên
  Future<void> _loadCourses() async {
    setState(() => _isLoadingCourses = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final teacherId = prefs.getString('user_id');
      if (teacherId == null) return;

      final courses = await CourseService().getCoursesByTeacher(teacherId);
      if (!mounted) return;

      setState(() {
        _courses = courses;
        _isLoadingCourses = false;
        if (courses.isNotEmpty) {
          _selectedCourse = courses.first;
          _currentClassId = courses.first.id;
          _loadReportForSelectedCourse();
          _loadTrendChart(courses.first.id);
        }
      });
    } catch (e) {
      if (mounted) setState(() => _isLoadingCourses = false);
    }
  }

  // Tải báo cáo theo lớp đang được chọn
  void _loadReportForSelectedCourse() {
    setState(() {
      _reportFuture = _fetchReportDataFuture();
    });
  }

  Future<void> _loadTrendChart(String classId) async {
    if (mounted) setState(() => _isLoadingTrend = true);
    try {
      final raw = await CourseService().getAttendanceTrendBySession(classId);
      if (mounted) {
        setState(() {
          _trendSpots = raw.map((e) => FlSpot(e['x']!, e['y']!)).toList();
          _isLoadingTrend = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingTrend = false);
    }
  }

  Future<ReportScreenModel> _fetchReportDataFuture() async {
    final classIdToUse = _currentClassId;
    if (classIdToUse == null) {
      throw Exception('Vui lòng chọn lớp học phần để xem báo cáo.');
    }

    final reportData = await CourseService().getAttendanceReport(classIdToUse, date: _endDate);
    
    if (reportData == null || reportData['data'] == null || reportData['data']['students'] == null) {
      throw Exception('Không có dữ liệu báo cáo cho lớp này.');
    }

    final List<dynamic> dataList = reportData['data']['students'];
    final int totalSessions = reportData['data']['totalSessions'] ?? 0;
    
    int sumCoMat = 0;
    int sumVang = 0;
    int sumDiMuon = 0;
    int sumCoPhep = 0;
    
    final List<AttendanceStudentModel> studentList = dataList.map((s) {
      final coMat    = (s['soBuoiCoMat']  as num?)?.toInt() ?? 0;
      final vang     = (s['soBuoiVang']   as num?)?.toInt() ?? 0;
      final diMuon   = (s['soBuoiDiMuon'] as num?)?.toInt() ?? 0;
      final coPhep   = (s['soBuoiCoPhep'] as num?)?.toInt() ?? 0;
      final tile     = (s['tileChuyenCan'] as num?)?.toDouble() ?? 100.0;
      
      sumCoMat  += coMat;
      sumVang   += vang;
      sumDiMuon += diMuon;
      sumCoPhep += coPhep;

      // Hiển thị đầy đủ 4 loại trạng thái trong card sinh viên
      final detail = 'Có mặt: $coMat | Vắng: $vang'
          '${diMuon > 0 ? " | Muộn: $diMuon" : ""}'
          '${coPhep > 0 ? " | Phép: $coPhep" : ""}';

      return AttendanceStudentModel(
        id: s['maSV']?.toString() ?? '',
        name: s['hoTen']?.toString() ?? '',
        className: detail,
        time: '${tile.toStringAsFixed(1)}%', 
        avatarUrl: null,
      );
    }).toList();

    studentList.sort((a, b) {
      final aTile = double.tryParse(a.time.replaceAll('%', '')) ?? 100;
      final bTile = double.tryParse(b.time.replaceAll('%', '')) ?? 100;
      return aTile.compareTo(bTile);
    });

    // Mẫu số đúng = tổng TẤT CẢ buổi có ghi nhận (gồm cả muộn và có phép)
    final int totalTracked = sumCoMat + sumVang + sumDiMuon + sumCoPhep;
    double overallPercentage = 100.0;
    if (totalTracked > 0) {
      overallPercentage = (sumCoMat / totalTracked) * 100;
    }

    return ReportScreenModel(
      selectedDate: '${DateFormat('dd/MM').format(_startDate)} – ${DateFormat('dd/MM/yyyy').format(_endDate)}',
      asOfDateText: 'Thống kê trên $totalSessions phiên điểm danh',
      presentPercentage: overallPercentage / 100, 
      bestClass: 'Chuyên cần trung bình',
      weeklyTrend: '${overallPercentage.toStringAsFixed(1)}%',
      totalPresent: sumCoMat,
      totalLate: sumDiMuon,
      totalAbsent: sumVang,
      studentList: studentList,
      totalRecords: studentList.length,
      currentPage: 1,
    );
  }

  Future<void> _pickDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).brightness == Brightness.dark
                ? const ColorScheme.dark(primary: AppColors.primaryContainer)
                : const ColorScheme.light(primary: AppColors.primaryContainer),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
        _loadReportForSelectedCourse();
      });
    }
  }

  Future<void> _exportExcel() async {
    if (_currentClassId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chưa có thông tin lớp học phần để xuất!')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đang xuất dữ liệu ra file Excel...')),
    );

    try {
      final response = await ApiClient().dio.get(
        '/LopHocPhan/$_currentClassId/export-attendance-report',
        options: Options(responseType: ResponseType.bytes),
      );

      final contentDisposition = response.headers.value('content-disposition');
      String fileName = 'BaoCaoDiemDanh.xlsx';
      if (contentDisposition != null && contentDisposition.contains('filename=')) {
        final match = RegExp(r'filename="?([^"]+)"?').firstMatch(contentDisposition);
        if (match != null) {
          fileName = match.group(1) ?? fileName;
        }
      }

      final bytes = response.data as List<int>;
      
      if (kIsWeb) {
        ApiClient.downloadFileWeb(bytes, fileName);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Xuất file thành công!')),
          );
        }
      } else {
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/$fileName');
        await file.writeAsBytes(bytes);

        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar(); // Ẩn thông báo "Đang xuất..."
        }

        await Share.shareXFiles(
          [XFile(file.path)], 
          text: 'Báo cáo điểm danh môn ${_selectedCourse?.name ?? ""}',
        );
      }
    } catch (e) {
      debugPrint('Export error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi xuất file Excel: $e')),
        );
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.surfaceDark : AppColors.surface;

    return Scaffold(
      backgroundColor: bgColor,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── APP BAR ──────────────────────────────────────────────────────
            _buildAppBar(isDark),

            // ── CONTENT ──────────────────────────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: 8),

                  // Header title
                  _buildHeaderTitle(isDark),
                  const SizedBox(height: 16),

                  // ── Dropdown chọn lớp học phần ──
                  _buildCourseSelector(isDark),
                  const SizedBox(height: 12),

                  // ── Nội dung báo cáo ──
                  if (_isLoadingCourses)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 60),
                      child: Center(
                        child: CircularProgressIndicator(color: AppColors.primaryContainer),
                      ),
                    )
                  else if (_selectedCourse == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 60),
                      child: Center(
                        child: Text(
                          'Không có lớp học phần nào.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    FutureBuilder<ReportScreenModel>(
                      future: _reportFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 60),
                            child: Center(
                              child: CircularProgressIndicator(color: AppColors.primaryContainer),
                            ),
                          );
                        } else if (snapshot.hasError) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Center(
                              child: Text(
                                'Lỗi: ${snapshot.error}',
                                style: const TextStyle(color: Colors.red),
                              ),
                            ),
                          );
                        } else if (!snapshot.hasData) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Center(child: Text('Không có dữ liệu')),
                          );
                        }

                        final data = snapshot.data!;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Controls: Date Picker & Export Button
                            _buildControls(isDark, data.selectedDate),
                            const SizedBox(height: 24),

                            // Overall Attendance Card
                            OverallAttendanceCard(
                              asOfDateText: data.asOfDateText,
                              presentPercentage: data.presentPercentage,
                              bestClass: data.bestClass,
                              weeklyTrend: data.weeklyTrend,
                            ),
                            const SizedBox(height: 20),

                            // Stat Cards
                            ReportStatCard(
                              label: 'Có mặt',
                              value: data.totalPresent,
                              color: const Color(0xFF34C759),
                              icon: Icons.check_circle,
                            ),
                            const SizedBox(height: 12),
                            ReportStatCard(
                              label: 'Vắng mặt',
                              value: data.totalAbsent,
                              color: const Color(0xFFFF3B30),
                              icon: Icons.cancel,
                            ),
                            const SizedBox(height: 12),
                            ReportStatCard(
                              label: 'Đi muộn',
                              value: data.totalLate,
                              color: const Color(0xFFFF9500),
                              icon: Icons.watch_later_outlined,
                            ),
                            const SizedBox(height: 24),

                            // Biểu đồ xu hướng đi học
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Xu hướng đi học các buổi gần đây',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                if (_isLoadingTrend)
                                  const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primaryContainer,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _trendSpots.isEmpty && !_isLoadingTrend
                              ? Container(
                                  height: 120,
                                  decoration: BoxDecoration(
                                    color: isDark ? const Color(0xFF1C1C1E) : Colors.grey.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Center(
                                    child: Text(
                                      'Chưa có dữ liệu buổi học để vẽ biểu đồ',
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                  ),
                                )
                              : _buildTrendChart(
                                  _trendSpots.isNotEmpty
                                    ? _trendSpots
                                    : [const FlSpot(1, 0)],
                                ),
                            const SizedBox(height: 24),

                            // Thanh tìm kiếm sinh viên
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16.0),
                              child: TextField(
                                controller: _searchController,
                                decoration: InputDecoration(
                                  hintText: 'Tìm kiếm theo tên hoặc MSSV...',
                                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                                  suffixIcon: _searchQuery.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear, color: Colors.grey),
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() {
                                              _searchQuery = '';
                                            });
                                          },
                                        )
                                      : null,
                                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: Colors.grey),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: Color(0xFFFF6D00)),
                                  ),
                                ),
                                onChanged: (value) {
                                  setState(() {
                                    _searchQuery = value.toLowerCase();
                                  });
                                },
                              ),
                            ),

                            // Student List Table
                            Builder(
                              builder: (context) {
                                final filteredStudents = data.studentList.where((student) {
                                  final nameMatch = student.name.toLowerCase().contains(_searchQuery);
                                  final idMatch = student.id.toLowerCase().contains(_searchQuery);
                                  return nameMatch || idMatch;
                                }).toList();

                                return StudentListCard(
                                  students: filteredStudents,
                                  totalRecords: data.totalRecords, // Hiển thị tổng record gốc
                                  currentPage: data.currentPage,
                                );
                              }
                            ),
                            const SizedBox(height: 32),
                          ],
                        );
                      },
                    ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendChart(List<FlSpot> spots) {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 6)],
      ),
      child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          titlesData: const FlTitlesData(
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 22)),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 30)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: const Color(0xFFFF6D00),
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: const Color(0xFFFF6D00).withOpacity(0.15),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── APP BAR WIDGET ─────────────────────────────────────────────────────────

  Widget _buildAppBar(bool isDark) {
    final bgColor = isDark ? AppColors.surfaceDark : AppColors.surface;

    return SliverAppBar(
      floating: true,
      snap: true,
      expandedHeight: 0,
      backgroundColor: bgColor,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      title: Row(
        children: [
          // Logo
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              'assets/images/logo_dainam.png',
              width: 38,
              height: 38,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'Đại học Đại Nam',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryContainer,
            ),
          ),
        ],
      ),
      actions: [
        NotificationBell(isDark: isDark),
        const SizedBox(width: 4),
      ],
    );
  }

  // ── HEADER TITLE ───────────────────────────────────────────────────────────

  Widget _buildHeaderTitle(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'THỐNG KÊ HỌC TẬP',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryContainer,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Báo cáo điểm danh',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
          ),
        ),
      ],
    );
  }

  // ── COURSE SELECTOR ─────────────────────────────────────────────────────────

  Widget _buildCourseSelector(bool isDark) {
    if (_isLoadingCourses) {
      return const SizedBox(
        height: 52,
        child: Center(child: LinearProgressIndicator()),
      );
    }
    if (_courses.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceContainerDark : AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: AppColors.primaryContainer.withValues(alpha: 0.4),
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<CourseModel>(
          value: _selectedCourse,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.primaryContainer),
          dropdownColor: isDark ? AppColors.surfaceContainerDark : Colors.white,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
          ),
          hint: const Text('Chọn lớp học phần...'),
          items: _courses.map((course) {
            return DropdownMenuItem<CourseModel>(
              value: course,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    course.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4), // Thêm khoảng cách ở đây để đỡ xít
                  if (course.className.isNotEmpty)
                    Text(
                      'Mã: ${course.courseCode} • Lớp: ${course.className}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                        height: 1.2,
                      ),
                    ),
                ],
              ),
            );
          }).toList(),
          onChanged: (CourseModel? newCourse) {
            if (newCourse == null || newCourse.id == _selectedCourse?.id) return;
            setState(() {
              _selectedCourse = newCourse;
              _currentClassId = newCourse.id;
              _loadReportForSelectedCourse();
              _loadTrendChart(newCourse.id);
            });
          },
        ),
      ),
    );
  }

  // ── CONTROLS (Date Range Picker & Export) ──────────────────────────────────

  Widget _buildControls(bool isDark, String displayDate) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: GestureDetector(
            onTap: _pickDateRange,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceContainerDark : AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: AppColors.primaryContainer.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.date_range_outlined, size: 16,
                    color: AppColors.primaryContainer),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      displayDate,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(Icons.keyboard_arrow_down, size: 16,
                    color: isDark ? AppColors.outlineDark : AppColors.outline),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: ElevatedButton(
            onPressed: _exportExcel,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryContainer,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              elevation: 0,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.file_upload_outlined, size: 18),
                SizedBox(width: 6),
                Text(
                  'Xuất Excel',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
