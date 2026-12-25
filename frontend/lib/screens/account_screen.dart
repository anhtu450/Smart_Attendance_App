import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../app_state.dart';
import '../app_theme.dart';
import '../services/api_client.dart';
import '../services/course_service.dart';
import '../widgets/notification_bell.dart';
import 'login_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Màu accent chính từ design system
  static Color get _orange => AppColors.primaryContainer; // #FF6D00

  bool get _isDark => themeNotifier.value == ThemeMode.dark;

  String _userName = 'Đang tải...';
  String _userRole = 'Giảng viên';
  String _userCode = '...';
  String _userId = '';
  String _totalClasses = '00';
  String _totalStudents = '00';

  // Avatar lưu local
  String? _localAvatarPath;

  // AI Settings State
  double _aiConfidenceThreshold = 60.0;

  final Dio _dio = ApiClient().dio;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadAiThreshold();
    _loadLocalAvatar();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _fadeController.forward();
  }

  Future<void> _loadAiThreshold() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _aiConfidenceThreshold =
            prefs.getDouble('ai_confidence_threshold') ?? 60.0;
      });
    }
  }

  Future<void> _loadLocalAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('local_avatar_path');
    if (path != null && File(path).existsSync()) {
      if (mounted) setState(() => _localAvatarPath = path);
    }
  }

  void _showEditAvatarSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: _isDark ? const Color(0xFF1C1C1E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey[400], borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              const Text('Cập nhật ảnh đại diện',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              // Chẹn từ thư viện
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.photo_library_outlined, color: AppColors.primaryContainer),
                ),
                title: const Text('Chọn từ thư viện', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Chọn ảnh từ bộ sưu tập của bạn'),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _pickAvatar(ImageSource.gallery);
                },
              ),
              const SizedBox(height: 8),
              // Chụp ảnh
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.camera_alt_outlined, color: Colors.blue),
                ),
                title: const Text('Chụp ảnh mới', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Dùng camera để chụp ảnh mới'),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _pickAvatar(ImageSource.camera);
                },
              ),
              if (_localAvatarPath != null) ...[
                const SizedBox(height: 8),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.delete_outline, color: Colors.red),
                  ),
                  title: const Text('Xóa ảnh hiện tại', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.red)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  onTap: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.remove('local_avatar_path');
                    if (mounted) setState(() => _localAvatarPath = null);
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickAvatar(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (image != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('local_avatar_path', image.path);
        if (mounted) setState(() => _localAvatarPath = image.path);
      }
    } catch (e) {
      debugPrint('Error picking avatar: $e');
    }
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();

    if (mounted) {
      setState(() {
        _userName = prefs.getString('user_name') ?? 'Chưa xác định';
        _userRole = prefs.getString('user_role') ?? 'Giảng viên';
        _userCode = prefs.getString('user_code') ?? 'N/A';
        _userId = prefs.getString('user_id') ?? '';
      });

      // Fetch total classes if we have user_id
      if (_userId.isNotEmpty) {
        _fetchTotalClasses();
      }
    }
  }

  Future<void> _fetchTotalClasses() async {
    try {
      final response = await _dio.get('/diemdanh/dashboard/$_userId');
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] ?? response.data;
        final tongSoLop = data['tongSoLop'] as int? ?? 0;
        final tongSoSinhVien = data['tongSoSinhVien'] as int? ?? 0;
        if (mounted) {
          setState(() {
            _totalClasses = tongSoLop.toString().padLeft(2, '0');
            _totalStudents = tongSoSinhVien.toString().padLeft(2, '0');
          });
        }
      }
    } catch (e) {
      debugPrint('Lỗi tải số liệu Dashboard: $e');
    }
  }

  void _showAISettings() {
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark
                  ? AppColors.surfaceContainerDark
                  : AppColors.surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                'Cài đặt Nhận diện AI',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Độ nhạy AI (Confidence Score): ${_aiConfidenceThreshold.toInt()}%',
                    style: TextStyle(
                      color: isDark ? AppColors.outlineDark : AppColors.outline,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Slider(
                    value: _aiConfidenceThreshold,
                    min: 50,
                    max: 100,
                    divisions: 10,
                    activeColor: _orange,
                    onChanged: (val) async {
                      setDialogState(() {
                        _aiConfidenceThreshold = val;
                      });
                      setState(() {
                        _aiConfidenceThreshold = val;
                      });
                      // Lưu vào SharedPreferences ngay khi kéo
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setDouble('ai_confidence_threshold', val);
                    },
                  ),
                  Text(
                    'Lưu ý: Ngưỡng càng cao, AI càng yêu cầu khuôn mặt phải chính xác để điểm danh.',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white54 : Colors.black54,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('Đóng', style: TextStyle(color: _orange)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _cleanData() async {
    final prefs = await SharedPreferences.getInstance();
    // Xóa toàn bộ cache dữ liệu offline bắt đầu bằng 'offline_'
    final keys = prefs.getKeys().where((k) => k.startsWith('offline_')).toList();
    for (final k in keys) {
      await prefs.remove(k);
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã dọn dẹp bộ nhớ đệm ngoại tuyến thành công.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _downloadOfflineData() async {
    if (!mounted) return;
    // Hiện dialog loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Text('Đang đồng bộ dữ liệu ngoại tuyến...'),
          ],
        ),
      ),
    );

    try {
      final courseService = CourseService();

      // 1. Tải và lưu cache danh sách lớp học
      final courses = await courseService.getCoursesByTeacher(_userId);

      // 2. Tải và lưu cache chi tiết từng lớp (danh sách sinh viên và trạng thái khuôn mặt)
      for (final c in courses) {
        if (c.id.isNotEmpty) {
          await courseService.getCourseDetails(c.id);
        }
      }

      // 3. Tải và lưu cache lịch học tuần
      await courseService.getWeeklySchedule(_userId);

      if (mounted) {
        Navigator.of(context).pop(); // Đóng dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã tải offline thành công ${courses.length} lớp học và lịch dạy!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        final isNetworkError =
            e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.sendTimeout;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isNetworkError
                  ? 'Không có kết nối mạng. Vui lòng kiểm tra lại Wi-Fi/3G.'
                  : 'Đã xảy ra lỗi khi tải dữ liệu offline.',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã xảy ra lỗi khi tải dữ liệu: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showProfile() {
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark
              ? AppColors.surfaceContainerDark
              : AppColors.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Hồ sơ cá nhân',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 20,
              color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _orange.withValues(alpha: 0.2),
                ),
                child: const Icon(
                  Icons.person,
                  size: 40,
                  color: Color(0xFFE8703A),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _userName,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'ID: $_userCode\nVai trò: $_userRole',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? AppColors.outlineDark : AppColors.outline,
                ),
              ),
              const SizedBox(height: 16),
              // Thông tin được đồng bộ từ Google — không cho phép sửa thủ công
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryFixed.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Thông tin được đồng bộ từ tài khoản Google',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  void _handleLogout(BuildContext context) {
    final isDark = _isDark;
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark
            ? AppColors.surfaceContainerDark
            : AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Đăng xuất',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
          ),
        ),
        content: Text(
          'Bạn có chắc chắn muốn đăng xuất khỏi hệ thống không?',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: isDark ? AppColors.outlineDark : AppColors.outline,
            height: 1.5,
          ),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: isDark
                            ? AppColors.outlineVariantDark
                            : AppColors.outlineVariant,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: Text(
                      'Huỷ',
                      style: TextStyle(
                        color: isDark
                            ? AppColors.onSurfaceDark.withValues(alpha: 0.7)
                            : AppColors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      // Đăng xuất → về LoginScreen, xoá toàn bộ stack
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (_) => false,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _orange,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text(
                      'Đăng xuất',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = _isDark;
    final bgColor = isDark ? AppColors.surfaceDark : AppColors.surface;

    return Scaffold(
      backgroundColor: bgColor,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── APP BAR ──────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 0,
              floating: true,
              snap: true,
              backgroundColor: bgColor,
              elevation: 0,
              surfaceTintColor: Colors.transparent,
              centerTitle: false,
              automaticallyImplyLeading: false,
              title: Row(
                children: [
                  // Logo Đại Nam
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/images/logo_dainam.png',
                      width: 36,
                      height: 36,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: _orange,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.school,
                            color: Colors.white,
                            size: 20,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Đại học Đại Nam',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFE8703A),
                    ),
                  ),
                ],
              ),
              actions: [
                NotificationBell(isDark: isDark),
                const SizedBox(width: 4),
              ],
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Column(
                  children: [
                    // ── PROFILE HEADER ─────────────────────────────
                    _ProfileHeader(
                      isDark: isDark,
                      userName: _userName,
                      userRole: _userRole,
                      userCode: _userCode,
                      localAvatarPath: _localAvatarPath,
                      onEditAvatar: _showEditAvatarSheet,
                    ),
                    const SizedBox(height: 20),

                    // ── STATS ROW ──────────────────────────────────
                    _StatsRow(
                      isDark: isDark,
                      totalClasses: _totalClasses,
                      totalStudents: _totalStudents,
                    ),
                    const SizedBox(height: 24),

                    // ── SECTION LABEL ──────────────────────────────
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'CÀI ĐẶT HỆ THỐNG',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppColors.outlineDark
                              : AppColors.outline,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // ── SETTINGS CARD ──────────────────────────────
                    _SettingsCard(
                      isDark: isDark,
                      onProfileTapped: _showProfile,
                      onAISettingsTapped: _showAISettings,
                      onCleanDataTapped: _cleanData,
                      onDownloadOfflineTapped: _downloadOfflineData,
                    ),
                    const SizedBox(height: 24),

                    // ── LOGOUT BUTTON ──────────────────────────────
                    _LogoutButton(
                      isDark: isDark,
                      onTap: () => _handleLogout(context),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── PROFILE HEADER ──────────────────────────────────────────────────────────

class _ProfileHeader extends StatelessWidget {
  final bool isDark;
  final String userName;
  final String userRole;
  final String userCode;
  final String? localAvatarPath;
  final VoidCallback onEditAvatar;

  const _ProfileHeader({
    required this.isDark,
    required this.userName,
    required this.userRole,
    required this.userCode,
    required this.onEditAvatar,
    this.localAvatarPath,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final subColor = isDark ? const Color(0xFF98989D) : const Color(0xFF8E8E93);

    return Column(
      children: [
        // ── Avatar (dùng icon, không cần ảnh) ──
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE8703A), width: 3),
                color: isDark
                    ? AppColors.surfaceContainerHighDark
                    : AppColors.primaryFixed.withValues(alpha: 0.4),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryContainer.withValues(alpha: 0.22),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: localAvatarPath != null
                  ? ClipOval(
                      child: Image.file(
                        File(localAvatarPath!),
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.person,
                          size: 52,
                          color: Color(0xFFE8703A),
                        ),
                      ),
                    )
                  : const Icon(
                      Icons.person,
                      size: 52,
                      color: Color(0xFFE8703A),
                    ),
            ),
            // Edit badge
            Positioned(
              bottom: 0,
              right: 0,
              child: GestureDetector(
                onTap: onEditAvatar,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8703A),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark
                          ? AppColors.surfaceDark
                          : AppColors.surfaceContainerLowest,
                      width: 2,
                    ),
                  ),
                  child: const Icon(Icons.edit, size: 14, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        Text(
          userName,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: textColor,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Text(userRole, style: TextStyle(fontSize: 13, color: subColor)),
        const SizedBox(height: 12),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // ID chip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.surfaceContainerHighDark
                    : AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadius.full),
                border: Border.all(
                  color: isDark
                      ? AppColors.outlineVariantDark
                      : AppColors.outlineVariant,
                ),
              ),
              child: Text(
                'ID: $userCode',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Status badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.success.withValues(alpha: 0.2)
                    : AppColors.successContainer,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFF34C759),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Đang làm việc',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? const Color(0xFF4CD964)
                          : AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ── STATS ROW ───────────────────────────────────────────────────────────────

class _StatsRow extends StatelessWidget {
  final bool isDark;
  final String totalClasses;
  final String totalStudents;
  const _StatsRow({
    required this.isDark,
    required this.totalClasses,
    required this.totalStudents,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            isDark: isDark,
            icon: Icons.calendar_month_outlined,
            label: 'SỐ LỚP DẠY',
            value: totalClasses,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _StatCard(
            isDark: isDark,
            icon: Icons.groups_outlined,
            label: 'TỔNG SINH VIÊN',
            value: totalStudents,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final String label;
  final String value;

  const _StatCard({
    required this.isDark,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor = isDark
        ? AppColors.surfaceContainerDark
        : AppColors.surfaceContainerLowest;
    final textColor = isDark ? AppColors.onSurfaceDark : AppColors.onSurface;
    final subColor = isDark ? AppColors.outlineDark : AppColors.outline;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.3)
                : Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: const Color(0xFFE8703A)),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: subColor,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: textColor,
              letterSpacing: -1,
            ),
          ),
        ],
      ),
    );
  }
}

// ── SETTINGS CARD ────────────────────────────────────────────────────────────

class _SettingsCard extends StatelessWidget {
  final bool isDark;
  final VoidCallback onProfileTapped;
  final VoidCallback onAISettingsTapped;
  final VoidCallback onCleanDataTapped;
  final VoidCallback onDownloadOfflineTapped;

  const _SettingsCard({
    required this.isDark,
    required this.onProfileTapped,
    required this.onAISettingsTapped,
    required this.onCleanDataTapped,
    required this.onDownloadOfflineTapped,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor = isDark
        ? AppColors.surfaceContainerDark
        : AppColors.surfaceContainerLowest;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: isDark
              ? AppColors.outlineVariantDark.withValues(alpha: 0.5)
              : AppColors.outlineVariant.withValues(alpha: 0.5),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.35)
                : AppColors.primaryContainer.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _SettingsTile(
            isDark: isDark,
            icon: Icons.person_outline,
            label: 'Hồ sơ cá nhân',
            onTap: onProfileTapped,
            showDivider: true,
          ),
          _SettingsTile(
            isDark: isDark,
            icon: Icons.cloud_download_outlined,
            label: 'Tải dữ liệu Offline',
            onTap: onDownloadOfflineTapped,
            showDivider: true,
          ),
          _SettingsTile(
            isDark: isDark,
            icon: Icons.smart_toy_outlined,
            label: 'Cài đặt nhận diện AI',
            onTap: onAISettingsTapped,
            showDivider: true,
          ),
          _SettingsTile(
            isDark: isDark,
            icon: Icons.cleaning_services_outlined,
            label: 'Dọn dẹp bộ nhớ đệm',
            onTap: onCleanDataTapped,
            showDivider: false,
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool showDivider;

  const _SettingsTile({
    required this.isDark,
    required this.icon,
    required this.label,
    required this.onTap,
    this.showDivider = false,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? AppColors.onSurfaceDark : AppColors.onSurface;
    final iconBg = isDark
        ? AppColors.surfaceContainerHighDark
        : AppColors.primaryFixed.withValues(alpha: 0.4);
    final divColor = isDark
        ? AppColors.outlineVariantDark
        : AppColors.outlineVariant;

    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md + 2,
              vertical: 15,
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(AppRadius.md + 2),
                  ),
                  child: Icon(icon, size: 20, color: const Color(0xFFE8703A)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: textColor,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: isDark ? AppColors.outlineDark : AppColors.outline,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Padding(
            padding: const EdgeInsets.only(left: 70),
            child: Divider(height: 1, color: divColor),
          ),
      ],
    );
  }
}

// ── LOGOUT BUTTON ────────────────────────────────────────────────────────────

class _LogoutButton extends StatefulWidget {
  final bool isDark;
  final VoidCallback onTap;
  const _LogoutButton({required this.isDark, required this.onTap});

  @override
  State<_LogoutButton> createState() => _LogoutButtonState();
}

class _LogoutButtonState extends State<_LogoutButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.isDark
        ? (_isPressed
              ? AppColors.primary.withValues(alpha: 0.25)
              : AppColors.primary.withValues(alpha: 0.15))
        : (_isPressed
              ? AppColors.primaryFixed.withValues(alpha: 0.7)
              : AppColors.primaryFixed.withValues(alpha: 0.5));

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(
            color: AppColors.primaryContainer.withValues(alpha: 0.4),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout_rounded, color: Color(0xFFE8703A), size: 20),
            SizedBox(width: 10),
            Text(
              'Đăng xuất',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFFE8703A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
