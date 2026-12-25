import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import '../services/api_client.dart';
import '../services/push_notification_service.dart';
import '../app_theme.dart';
import '../models/teacher_dashboard_model.dart';
import '../widgets/home/home_widgets.dart';
import '../widgets/notification_bell.dart';
import 'warning_list_screen.dart';

// ============================================================
// HomeScreen — Man hinh Trang chu giang vien
// Du lieu truyen vao qua TeacherDashboardModel (san sang API)
// ============================================================

class HomeScreen extends StatefulWidget {
  /// Truyen model tu ngoai vao de ket noi API de dang
  final TeacherDashboardModel? dashboardData;
  final Function(int)? onSwitchTab;

  const HomeScreen({super.key, this.dashboardData, this.onSwitchTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  bool _isLoading = true;
  TeacherDashboardModel? _fetchedData;
  final Dio _dio = ApiClient().dio;

  TeacherDashboardModel? get _data => _fetchedData;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    )..forward();
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _loadDashboardData();
    
    // Đăng ký sự kiện: Cứ mỗi khi có thông báo mới (globalUnreadCount thay đổi), sẽ tải lại Dashboard
    globalUnreadCount.addListener(_onNotificationReceived);
  }

  void _onNotificationReceived() {
    if (mounted) {
      _loadDashboardData();
    }
  }

  Future<void> _syncFcmToken() async {
    try {
      final fcmToken = await PushNotificationService().getToken();
      if (fcmToken != null && fcmToken.isNotEmpty) {
        await _dio.post('/auth/update-fcm-token', data: {'fcmToken': fcmToken});
        debugPrint('Auto synced FCM token from HomeScreen: $fcmToken');
      }
    } catch (e) {
      debugPrint('Error syncing FCM token from HomeScreen: $e');
    }
  }

  Future<void> _loadDashboardData() async {
    _syncFcmToken(); // Tự động đồng bộ FCM token khi tải dữ liệu
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');
      final userName = prefs.getString('user_name') ?? 'Giảng viên';

      if (userId != null && userId.isNotEmpty) {
        final response = await _dio.get('/diemdanh/dashboard/$userId');

        if (response.statusCode == 200 && response.data != null) {
          if (mounted) {
            setState(() {
              _fetchedData = TeacherDashboardModel.fromJson(
                response.data,
                userName,
              );
              _isLoading = false;
            });
          }
        } else {
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
          }
        }
      } else {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      debugPrint('Lỗi tải dữ liệu Dashboard: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    globalUnreadCount.removeListener(_onNotificationReceived);
    _fadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.surfaceDark : AppColors.surface;

    return Scaffold(
      backgroundColor: bgColor,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _data == null
          ? const Center(child: Text('Không có dữ liệu hoặc đã xảy ra lỗi.'))
          : FadeTransition(
              opacity: _fadeAnim,
              child: RefreshIndicator(
                onRefresh: _loadDashboardData,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                  // ── APP BAR ────────────────────────────────────────────
                  _buildAppBar(isDark),

                  // ── CONTENT ────────────────────────────────────────────
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        const SizedBox(height: 8),

                        // Greeting
                        _buildGreeting(isDark),
                        const SizedBox(height: 20),

                        // Stats row
                        _buildStatsRow(),
                        const SizedBox(height: 16),

                        // Attendance banner CTA
                        AttendanceBanner(
                          onTap: () {
                            if (widget.onSwitchTab != null) {
                              widget.onSwitchTab!(1); // Go to Course List
                            }
                          },
                        ),
                        const SizedBox(height: 24),

                        // Attendance chart
                        AttendanceBarChart(
                          data: _data!.attendanceChart,
                          periodLabel: _data!.chartPeriodLabel,
                          trendLabel: _data!.weeklyTrend,
                          onPeriodTap: () {
                            if (widget.onSwitchTab != null) {
                              widget.onSwitchTab!(3); // Switch to Report tab
                            }
                          },
                        ),
                        const SizedBox(height: 24),

                        // Warning list header
                        _buildWarningHeader(isDark),
                        const SizedBox(height: 12),

                        // Warning student cards
                        ..._data!.warningStudents.map(
                          (s) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: GestureDetector(
                              onTap: () => _showStudentDetail(s),
                              child: WarningStudentCard(student: s),
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // "Xem tat ca" button
                        _buildViewAllButton(isDark),
                        const SizedBox(height: 24),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  // ── APP BAR ──────────────────────────────────────────────────────────────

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
        NotificationBell(
          isDark: isDark,
          onReturn: _loadDashboardData,
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  // ── GREETING ─────────────────────────────────────────────────────────────

  Widget _buildGreeting(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _data!.greeting,
          style: TextStyle(
            fontSize: 14,
            color: AppColors.primaryContainer,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          _data!.teacherFullName,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }

  // ── STATS ROW ────────────────────────────────────────────────────────────

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          child: HomeStatCard(
            label: 'Lớp học',
            value: _data!.totalClasses.toString().padLeft(2, '0'),
            icon: Icons.class_outlined,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: HomeStatCard(
            label: 'Sinh viên',
            value: _data!.totalStudents.toString(),
            icon: Icons.people_outline,
          ),
        ),
      ],
    );
  }

  // ── WARNING HEADER ───────────────────────────────────────────────────────

  Widget _buildWarningHeader(bool isDark) {
    final totalWarning = _data!.warningStudents.length;
    return Row(
      children: [
        Text(
          'Danh sách cảnh báo',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primaryContainer,
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          child: Text(
            '$totalWarning Sinh viên',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  // ── VIEW ALL BUTTON ──────────────────────────────────────────────────────

  Widget _buildViewAllButton(bool isDark) {
    return OutlinedButton(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const WarningListScreen(),
          ),
        );
      },
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: AppColors.primaryContainer, width: 1.5),
        foregroundColor: AppColors.primaryContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        minimumSize: const Size(double.infinity, 48),
      ),
      child: const Text(
        'Xem tất cả danh sách',
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    );
  }

  void _showStudentDetail(WarningStudentModel student) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              CircleAvatar(
                radius: 36,
                backgroundColor: Colors.orange.shade100,
                child: Text(
                  student.studentName.isNotEmpty
                      ? student.studentName[0].toUpperCase()
                      : 'S',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                student.studentName,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'MSSV: ${student.studentId}',
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2C2C2E) : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _infoRow(Icons.class_outlined, 'Lớp học phần', student.className, isDark),
                    const Divider(height: 20),
                    _infoRow(
                      Icons.event_busy,
                      'Số buổi vắng',
                      '${student.absentSessions} buổi',
                      isDark,
                      valueColor: student.absentSessions >= 3 ? Colors.red : Colors.orange,
                    ),
                    const Divider(height: 20),
                    _infoRow(
                      Icons.warning_amber_rounded,
                      'Trạng thái',
                      student.absentSessions >= 5
                          ? 'Nguy hiểm — Có thể bị cấm thi'
                          : student.absentSessions >= 3
                              ? 'Cảnh báo — Cần chú ý'
                              : 'Theo dõi',
                      isDark,
                      valueColor: student.absentSessions >= 5
                          ? Colors.red
                          : student.absentSessions >= 3
                              ? Colors.orange
                              : Colors.green,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const WarningListScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Xem trong danh sách cảnh báo'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _infoRow(IconData icon, String label, String value, bool isDark, {Color? valueColor}) {
    return Row(
      children: [
        Icon(icon, size: 20, color: isDark ? Colors.grey[400] : Colors.grey[600]),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: isDark ? Colors.grey[400] : Colors.grey[600],
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: valueColor ?? (isDark ? Colors.white : Colors.black87),
          ),
        ),
      ],
    );
  }
}
