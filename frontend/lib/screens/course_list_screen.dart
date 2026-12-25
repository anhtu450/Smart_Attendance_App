import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/course_service.dart';
import '../app_theme.dart';
import '../models/course_list_model.dart';
import '../widgets/course/course_widgets.dart';
import '../widgets/notification_bell.dart';
import '../widgets/excel_upload_dialog.dart';
import 'course_detail_screen.dart';

class CourseListScreen extends StatefulWidget {
  final CourseListScreenModel? screenData;

  const CourseListScreen({super.key, this.screenData});

  @override
  State<CourseListScreen> createState() => _CourseListScreenState();
}

class _CourseListScreenState extends State<CourseListScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  bool _isLoading = true;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  // Filter học kỳ
  String? _selectedSemester; // null = tất cả
  List<String> _availableSemesters = [];
  List<CourseModel> _allCourses = [];

  List<CourseModel> get _filteredCourses {
    if (_selectedSemester == null || _selectedSemester == 'Tất cả') return _allCourses;
    return _allCourses.where((c) => c.hocKy == _selectedSemester).toList();
  }


  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadCourses();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..forward();
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
  }

  Future<void> _loadCourses() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');

      if (userId != null) {
        final courseService = CourseService();
        final courses = await courseService.getCoursesByTeacher(userId);

        if (mounted) {
          // Trích xuất học kỳ unique
          final semesters = courses
              .map((c) => c.hocKy)
              .where((hk) => hk.isNotEmpty)
              .toSet()
              .toList()
            ..sort();

          setState(() {
            _allCourses = courses;
            _availableSemesters = semesters;
            // Giữ filter hiện tại hoặc reset nếu không còn hợp lệ
            if (_selectedSemester != null &&
                _selectedSemester != 'Tất cả' &&
                !semesters.contains(_selectedSemester)) {
              _selectedSemester = null;
            }
            _isLoading = false;
          });

          if (courseService.isUsingOfflineData && courses.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.wifi_off, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text('Đang hiển thị danh sách lớp từ bộ nhớ Offline'),
                  ],
                ),
                backgroundColor: Colors.orange,
                duration: Duration(seconds: 3),
              ),
            );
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
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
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
          : SafeArea(
              child: FadeTransition(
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
                          const SizedBox(height: 12),

                          // Semester Filter Chips
                          if (_availableSemesters.isNotEmpty) ...[
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _semesterChip('Tất cả', isDark),
                                  ..._availableSemesters.map((hk) => Padding(
                                    padding: const EdgeInsets.only(left: 8),
                                    child: _semesterChip(hk, isDark),
                                  )),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Course List or Empty State
                          if (_filteredCourses.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 80),
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const _BreathingFolderIcon(color: AppColors.primaryContainer),
                                    const SizedBox(height: 24),
                                    Text(
                                      'Bạn chưa có lớp học nào',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 24),
                                      child: Text(
                                        'Hãy tải danh sách sinh viên lên để tự động tạo lớp học mới.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey,
                                          height: 1.5,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 32),
                                    Container(
                                      decoration: BoxDecoration(
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.primaryContainer.withValues(alpha: 0.4),
                                            blurRadius: 16,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      child: ElevatedButton.icon(
                                        onPressed: () {
                                          showDialog(
                                            context: context,
                                            barrierDismissible: false,
                                            builder: (ctx) => ExcelUploadDialog(
                                              onSuccess: _loadCourses,
                                            ),
                                          );
                                        },
                                        icon: const Icon(Icons.file_upload_outlined, size: 22),
                                        label: const Text(
                                          'Khởi tạo lớp từ file Excel',
                                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.primaryContainer,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(14),
                                          ),
                                          elevation: 0,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            ..._filteredCourses.map(
                              (course) => Padding(
                                padding: const EdgeInsets.only(bottom: 24),
                                child: CourseCard(
                                  course: course,
                                  onRefresh: _loadCourses,
                                  onDetailTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => CourseDetailScreen(
                                          courseId: course.id,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),

                          // Additional content only if not empty
                          if (_filteredCourses.isNotEmpty) ...[
                            // Add Course Button
                            AddCourseButton(
                              onTap: () {
                                showDialog(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (ctx) => ExcelUploadDialog(
                                    classCode: 'Mới',
                                    onSuccess: _loadCourses,
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 32),
                          ],
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _semesterChip(String label, bool isDark) {
    final isSelected = label == 'Tất cả'
        ? (_selectedSemester == null || _selectedSemester == 'Tất cả')
        : _selectedSemester == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedSemester = label == 'Tất cả' ? null : label;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryContainer
              : (isDark ? AppColors.surfaceContainerHighDark : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primaryContainer : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.white : (isDark ? AppColors.onSurfaceDark : Colors.black87),
          ),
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
          'HỌC TẬP',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryContainer,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Danh sách lớp học phần',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
          ),
        ),
      ],
    );
  }
}

// ── BREATHING ANIMATION WIDGET ────────────────────────────────────────────────

class _BreathingFolderIcon extends StatefulWidget {
  final Color color;
  const _BreathingFolderIcon({required this.color});

  @override
  State<_BreathingFolderIcon> createState() => _BreathingFolderIconState();
}

class _BreathingFolderIconState extends State<_BreathingFolderIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    
    _anim = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _anim,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: widget.color.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.folder_open,
          size: 84,
          color: widget.color,
        ),
      ),
    );
  }
}
