import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io';
import 'dart:typed_data';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:universal_html/html.dart' as html;
import '../services/course_service.dart';
import '../services/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app_theme.dart';
import '../models/course_detail_model.dart';
import '../models/ai_attendance_model.dart';
import '../widgets/course_detail/course_detail_widgets.dart';
import '../widgets/excel_upload_dialog.dart';
import 'ai_attendance_screen.dart';
import '../widgets/course_detail/attendance_history_tab.dart';

class CourseDetailScreen extends StatefulWidget {
  final CourseDetailScreenModel? screenData;
  final String? courseId;

  const CourseDetailScreen({super.key, this.screenData, this.courseId});

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  bool _isLoading = true;
  CourseDetailScreenModel? _fetchedData;
  String _searchQuery = '';

  // Biến quản lý phân trang
  int _currentPage = 1;
  final int _itemsPerPage = 5;

  // Biến quản lý đơn xin nghỉ
  List<PendingLeaveModel> _pendingLeaves = [];
  bool _isLoadingLeaves = false;
  String _leaveFilter = 'ChoDuyet'; // 'ChoDuyet' | 'DaDuyet' | 'TuChoi'

  // Biến quản lý xử lý ngầm AI
  bool _isAiProcessingBackground = false;

  // ── EMPTY DATA (Fallback khi không có dữ liệu thật) ───────────────────────
  static CourseDetailScreenModel get _emptyData =>
      const CourseDetailScreenModel(
        courseId: '',
        courseCode: '',
        className: '',
        courseName: 'Chưa có dữ liệu',
        faculty: '',
        schedule: '',
        teacherName: '',
        totalStudents: 0,
        students: [],
      );

  CourseDetailScreenModel get _data =>
      _fetchedData ?? widget.screenData ?? _emptyData;

  @override
  void initState() {
    super.initState();
    _loadCourseDetails();
    _loadPendingLeaves();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..forward();
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
  }

  Future<void> _loadCourseDetails({bool showLoading = true}) async {
    if (showLoading && mounted) setState(() => _isLoading = true);
    try {
      final cId = widget.courseId ?? widget.screenData?.courseId;
      if (cId != null) {
        final courseService = CourseService();
        final data = await courseService.getCourseDetails(cId);
        if (mounted) {
          setState(() {
            _fetchedData = data;
            if (showLoading) _isLoading = false;
          });

          if (courseService.isUsingOfflineData && data != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.wifi_off, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text('Đang hiển thị thông tin lớp từ bộ nhớ Offline'),
                  ],
                ),
                backgroundColor: Colors.orange,
                duration: Duration(seconds: 3),
              ),
            );
          }
        }
      } else {
        if (showLoading && mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (showLoading && mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPendingLeaves() async {
    final cId = widget.courseId ?? widget.screenData?.courseId;
    if (cId == null) return;

    if (mounted) setState(() => _isLoadingLeaves = true);
    try {
      final leaves = await CourseService().getAllLeaves(cId, status: _leaveFilter);
      if (mounted) {
        setState(() {
          _pendingLeaves = leaves;
          _isLoadingLeaves = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingLeaves = false);
    }
  }

  Future<void> _handleApproveReject(String leaveId, String status) async {
    final success = await CourseService().updateLeaveStatus(leaveId, status);
    if (success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == 'DaDuyet'
                  ? 'Đã duyệt đơn xin nghỉ'
                  : 'Đã từ chối đơn xin nghỉ',
            ),
            backgroundColor: status == 'DaDuyet' ? Colors.green : Colors.red,
          ),
        );
        _loadPendingLeaves(); // Reload danh sách
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Có lỗi xảy ra, vui lòng thử lại')),
        );
      }
    }
  }

  // ── GỌi thông báo cho cả lớp ────────────────────────────────────────────

  void _showSendNotificationDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    bool isSending = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: isDark ? AppColors.surfaceContainerHighDark : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.campaign_outlined, color: AppColors.primaryContainer, size: 22),
              ),
              const SizedBox(width: 12),
              const Expanded(child: Text('Gửi thông báo', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: 'Tiêu đề',
                  hintText: 'Nhập tiêu đề thông báo...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.primaryContainer),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bodyCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Nội dung',
                  hintText: 'Nhập nội dung thông báo...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.primaryContainer),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSending ? null : () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            ElevatedButton.icon(
              onPressed: isSending
                  ? null
                  : () async {
                      final title = titleCtrl.text.trim();
                      final body = bodyCtrl.text.trim();
                      if (title.isEmpty || body.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Vui lòng nhập tiêu đề và nội dung')),
                        );
                        return;
                      }
                      setDialogState(() => isSending = true);
                      final ok = await CourseService().sendNotificationToClass(
                        _data.courseId, title, body,
                      );
                      if (mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(ok
                                ? 'Đã gửi thông báo đến toàn bộ lớp!'
                                : 'Gửi thất bại, vui lòng thử lại'),
                            backgroundColor: ok ? Colors.green : Colors.red,
                          ),
                        );
                      }
                    },
              icon: isSending
                  ? const SizedBox(width: 16, height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send, size: 16),
              label: Text(isSending ? 'Đang gửi...' : 'Gửi'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryContainer,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Điểm danh thủ công nhanh ────────────────────────────────────────────────

  void _showManualAttendanceDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Map MSSV -> trạng thái (mặc định: CoMat)
    final Map<String, String> statusMap = {
      for (final s in _data.students) s.id: 'CoMat',
    };
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return DraggableScrollableSheet(
            initialChildSize: 0.85,
            maxChildSize: 0.95,
            minChildSize: 0.5,
            builder: (ctx, scrollCtrl) {
              return Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  children: [
                    // Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Column(
                        children: [
                          Container(
                            width: 40, height: 4,
                            decoration: BoxDecoration(
                              color: Colors.grey[400],
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Điểm danh thủ công',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () {
                                  setSheetState(() {
                                    for (final k in statusMap.keys.toList()) {
                                      statusMap[k] = 'CoMat';
                                    }
                                  });
                                },
                                icon: const Icon(Icons.check_circle_outline, size: 16),
                                label: const Text('Tất cả có mặt'),
                                style: TextButton.styleFrom(foregroundColor: AppColors.primaryContainer),
                              ),
                            ],
                          ),
                          const Divider(),
                        ],
                      ),
                    ),
                    // Danh sách SV
                    Expanded(
                      child: ListView.builder(
                        controller: scrollCtrl,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _data.students.length,
                        itemBuilder: (ctx, i) {
                          final sv = _data.students[i];
                          final curStatus = statusMap[sv.id] ?? 'CoMat';
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF2C2C2E) : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _statusColor(curStatus).withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: _statusColor(curStatus).withValues(alpha: 0.15),
                                  child: Text(
                                    sv.name.isNotEmpty ? sv.name[0] : '?',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: _statusColor(curStatus),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(sv.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                      Text(sv.id, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                                    ],
                                  ),
                                ),
                                // Dropdown trạng thái
                                DropdownButton<String>(
                                  value: curStatus,
                                  underline: const SizedBox(),
                                  isDense: true,
                                  items: const [
                                    DropdownMenuItem(value: 'CoMat', child: Text('✅ Có mặt', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem(value: 'Vang', child: Text('❌ Vắng', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem(value: 'DiMuon', child: Text('⏰ Muộn', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem(value: 'CoPhep', child: Text('🗒️ Có phép', style: TextStyle(fontSize: 12))),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) setSheetState(() => statusMap[sv.id] = val);
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    // Nút lưu
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  setSheetState(() => isSaving = true);
                                  int success = 0;
                                  for (final entry in statusMap.entries) {
                                    final ok = await CourseService().manualUpdateAttendance(
                                      _data.courseId, entry.key, entry.value,
                                    );
                                    if (ok) success++;
                                  }
                                  if (mounted) {
                                    Navigator.pop(ctx);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Đã lưu điểm danh cho $success/${statusMap.length} sinh viên'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                    _loadCourseDetails(showLoading: false);
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryContainer,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            elevation: 0,
                          ),
                          child: isSaving
                              ? const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                  SizedBox(width: 18, height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                                  SizedBox(width: 10),
                                  Text('Đang lưu...', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                ])
                              : const Text('Lưu điểm danh', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'CoMat': return Colors.green;
      case 'Vang': return Colors.red;
      case 'DiMuon': return Colors.orange;
      case 'CoPhep': return Colors.blue;
      default: return Colors.grey;
    }
  }

  Widget _leaveFilterChip(String label, String value, bool isDark) {
    final isSelected = _leaveFilter == value;
    return GestureDetector(
      onTap: () {
        if (_leaveFilter != value) {
          setState(() => _leaveFilter = value);
          _loadPendingLeaves();
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryContainer
              : (isDark ? AppColors.surfaceContainerDark : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryContainer
                : (isDark ? AppColors.outlineDark : Colors.grey.shade300),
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

  /// Kiểm tra SV chưa enroll trước khi vào điểm danh,
  /// nếu có sẽ hiển thị dialog cảnh báo, GV có thể vẫn tiếp tục hoặc huỷ.
  Future<void> _navigateToAttendanceWithCheck() async {
    final unenrolledStudents = _data.students
        .where((s) => !s.hasFaceEncoding)
        .toList();

    if (unenrolledStudents.isNotEmpty && mounted) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: isDark
              ? AppColors.surfaceContainerHighDark
              : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.face_retouching_off,
                  color: Colors.orange,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Cảnh báo',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Có ${unenrolledStudents.length} sinh viên chưa đăng ký khuôn mặt:',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              // Danh sách SV chưa enroll (tối đa 5, còn lại đếm)
              ...unenrolledStudents
                  .take(5)
                  .map(
                    (s) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.circle,
                            size: 6,
                            color: Colors.orange,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${s.name} • ${s.id}',
                              style: const TextStyle(fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              if (unenrolledStudents.length > 5)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '... và ${unenrolledStudents.length - 5} sinh viên khác',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Colors.blue),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Những sinh viên này sẽ không được AI nhận diện. Hãy yêu cầu họ quét QR đăng ký khuôn mặt trước.',
                        style: TextStyle(fontSize: 12, color: Colors.blue),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Huỷ'),
            ),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(ctx, true),
              icon: const Icon(Icons.play_arrow, size: 18),
              label: const Text('Điểm danh tiếp tục'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryContainer,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      );

      if (confirmed != true || !mounted) return;
    }

    // Navigate sang màn hình điểm danh
    if (mounted) {
      final result = await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AiAttendanceScreen(
            courseId: _data.courseId,
            courseCode: _data.courseCode,
            className: _data.className,
          ),
        ),
      );

      if (result != null && mounted) {
        _processAiAttendanceBackground(result);
      }
    }
  }

  Future<void> _processAiAttendanceBackground(dynamic fileResult) async {
    setState(() {
      _isAiProcessingBackground = true;
    });

    try {
      FormData formData;
      if (fileResult is XFile) {
        String fileName = fileResult.name;
        if (fileName.isEmpty) fileName = 'capture.jpg';

        // LOG: Thêm debug đường dẫn ảnh ở chế độ Quét Toàn cảnh
        debugPrint(
          '📸 [DEBUG - Chế độ Toàn Cảnh] Đường dẫn ảnh: ${fileResult.path}',
        );
        debugPrint('🚀 [DEBUG - Chế độ Toàn Cảnh] Tên file: $fileName');

        MultipartFile multipartFile;
        if (kIsWeb) {
          final bytes = await fileResult.readAsBytes();
          multipartFile = MultipartFile.fromBytes(bytes, filename: fileName);
        } else {
          multipartFile = await MultipartFile.fromFile(
            fileResult.path,
            filename: fileName,
          );
        }

        formData = FormData.fromMap({'file': multipartFile});
      } else if (fileResult is PlatformFile) {
        String fileName = fileResult.name;
        if (fileName.isEmpty) fileName = 'gallery_image.jpg';

        if (fileResult.bytes != null) {
          formData = FormData.fromMap({
            'file': MultipartFile.fromBytes(
              fileResult.bytes!,
              filename: fileName,
            ),
          });
        } else if (fileResult.path != null) {
          formData = FormData.fromMap({
            'file': await MultipartFile.fromFile(
              fileResult.path!,
              filename: fileName,
            ),
          });
        } else {
          throw Exception("File rỗng hoặc không thể đọc");
        }
      } else {
        throw Exception("Định dạng file không được hỗ trợ");
      }

      // Lấy ngưỡng tin cậy AI cấu hình (mặc định 60% = 0.6)
      final prefs = await SharedPreferences.getInstance();
      final double savedPercent = prefs.getDouble('ai_confidence_threshold') ?? 60.0;
      final double threshold = savedPercent / 100.0;

      final faceResult = await CourseService().recognizeFaceAttendance(
        _data.courseId,
        threshold,
        formData,
      );

      if (mounted) {
        _showManualResultBottomSheet(faceResult);
        _loadCourseDetails(showLoading: false); // Làm mới danh sách ngầm
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Lỗi phân tích AI: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAiProcessingBackground = false;
        });
      }
    }
  }

  void _showManualResultBottomSheet(FaceRecognitionResponse result) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  result.success
                      ? '✅ Quét Toàn cảnh Hoàn tất'
                      : '❌ Quét thất bại',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: result.success ? AppColors.success : AppColors.error,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Tổng khuôn mặt phát hiện: ${result.totalDetected}\nKhớp: ${result.matchedCount} sinh viên',
                  style: TextStyle(
                    fontSize: 16,
                    color: isDark
                        ? AppColors.onSurfaceDark
                        : AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                if (result.matchedStudents.isNotEmpty) ...[
                  Text(
                    'Sinh viên đã điểm danh:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.outlineDark : AppColors.outline,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 150,
                    child: ListView.builder(
                      itemCount: result.matchedStudents.length,
                      itemBuilder: (context, index) {
                        final sv = result.matchedStudents[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.primaryContainer,
                            child: Icon(
                              Icons.person,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            sv.hoTen,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            'MSSV: ${sv.maSV} - Tin cậy: ${sv.confidence.toStringAsFixed(1)}%',
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryContainer,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Đóng'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showQrOptionsBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Lựa chọn loại mã QR',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(
                  Icons.face,
                  color: AppColors.primaryContainer,
                ),
                title: const Text('QR Thu thập khuôn mặt'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showQrDialog('register_face');
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.event_busy,
                  color: AppColors.primaryContainer,
                ),
                title: const Text('QR Xin nghỉ phép'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showQrDialog('leave_request');
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Future<void> _shareQrCode(
    ScreenshotController controller,
    String fileName,
    String text,
  ) async {
    try {
      final Uint8List? capturedImage = await controller.capture();
      if (capturedImage == null) return;

      if (kIsWeb) {
        final blob = html.Blob([capturedImage]);
        final url = html.Url.createObjectUrlFromBlob(blob);
        html.AnchorElement(href: url)
          ..setAttribute('download', '$fileName.png')
          ..click();
        html.Url.revokeObjectUrl(url);
      } else {
        final directory = await getTemporaryDirectory();
        final imagePath = await File(
          '${directory.path}/$fileName.png',
        ).create();
        await imagePath.writeAsBytes(capturedImage);

        await Share.shareXFiles([XFile(imagePath.path)], text: text);
      }
    } catch (e) {
      debugPrint('Lỗi khi chia sẻ QR: $e');
    }
  }

  Future<void> _showQrDialog(String action) async {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );

    String? token;
    try {
      final dio = ApiClient().dio;
      final response = await dio.get(
        '/diemdanh/generate-qr-token/${_data.courseId}',
      );
      if (response.statusCode == 200 && response.data['success'] == true) {
        token = response.data['token'];
      }
    } catch (e) {
      debugPrint("Lỗi lấy token QR: $e");
    }

    // Close loading dialog
    if (mounted) {
      Navigator.of(context).pop();
    }

    if (token == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lỗi khi tạo mã QR. Vui lòng thử lại.')),
        );
      }
      return;
    }

    final String page = action == 'register_face'
        ? 'enroll.html'
        : 'leave.html';
    final String courseNameParam = Uri.encodeComponent(_data.courseName);

    final String title = action == 'register_face'
        ? 'Thu thập khuôn mặt'
        : 'Xin nghỉ phép';

    final String subtitle = action == 'register_face'
        ? 'Đưa mã này cho sinh viên quét bằng điện thoại để cập nhật dữ liệu khuôn mặt.'
        : 'Đưa mã này cho sinh viên quét bằng điện thoại để làm đơn xin nghỉ phép.';

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) {
        String currentToken = token!;
        bool isRefreshing = false;

        return StatefulBuilder(
          builder: (context, setState) {
            final String qrData =
                '${ApiClient.baseWebAppUrl}/$page?classId=${_data.courseId}&courseName=$courseNameParam&action=$action&token=$currentToken';
            // Controller riêng cho mỗi lần mở dialog, nằm trong StatefulBuilder closure
            final screenshotCtrl = ScreenshotController();

            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              elevation: 0,
              backgroundColor: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.surfaceDark
                      : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryContainer,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Lớp ${_data.courseCode}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Vùng QR được bọc bởi Screenshot để chụp thành ảnh
                      Screenshot(
                        controller: screenshotCtrl,
                        child: Container(
                          color: Colors
                              .white, // Nền trắng bắt buộc để QR không bị lỗi nền đen
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.grey.shade200,
                                    width: 2,
                                  ),
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    QrImageView(
                                      data: qrData,
                                      version: QrVersions.auto,
                                      size: 200.0,
                                      backgroundColor: Colors.white,
                                      eyeStyle: const QrEyeStyle(
                                        eyeShape: QrEyeShape.square,
                                        color: Colors.black,
                                      ),
                                      dataModuleStyle: const QrDataModuleStyle(
                                        dataModuleShape:
                                            QrDataModuleShape.square,
                                        color: Colors.black,
                                      ),
                                    ),
                                    if (isRefreshing)
                                      Container(
                                        width: 232,
                                        height: 232,
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.8),
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                        child: const Center(
                                          child: CircularProgressIndicator(),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: isRefreshing
                            ? null
                            : () async {
                                setState(() => isRefreshing = true);
                                try {
                                  final dio = ApiClient().dio;
                                  final response = await dio.get(
                                    '/diemdanh/generate-qr-token/${_data.courseId}',
                                  );
                                  if (response.statusCode == 200 &&
                                      response.data['success'] == true) {
                                    setState(() {
                                      currentToken = response.data['token'];
                                      isRefreshing = false;
                                    });
                                  } else {
                                    setState(() => isRefreshing = false);
                                  }
                                } catch (e) {
                                  setState(() => isRefreshing = false);
                                }
                              },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Làm mới mã QR'),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _shareQrCode(
                            screenshotCtrl,
                            'QR_${action == "register_face" ? "DiemDanh" : "XinNghi"}_${_data.courseCode}',
                            title,
                          ),
                          icon: const Icon(Icons.share),
                          label: const Text('Chia sẻ mã QR'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryContainer,
                            side: const BorderSide(
                              color: AppColors.primaryContainer,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Đóng'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.surfaceDark : AppColors.surface;

    final filteredStudents = _data.students.where((s) {
      final query = _searchQuery.toLowerCase();
      final dynamic nameDyn = s.name;
      final dynamic idDyn = s.id;
      final String nameStr = nameDyn ?? '';
      final String idStr = idDyn ?? '';
      return nameStr.toLowerCase().contains(query) ||
          idStr.toLowerCase().contains(query);
    }).toList();

    // Logic phân trang
    final totalFiltered = filteredStudents.length;
    final totalPages = (totalFiltered / _itemsPerPage).ceil();
    if (_currentPage > totalPages && totalPages > 0) {
      _currentPage = totalPages;
    } else if (totalPages == 0) {
      _currentPage = 1;
    }

    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = (startIndex + _itemsPerPage > totalFiltered)
        ? totalFiltered
        : startIndex + _itemsPerPage;
    final paginatedStudents = totalFiltered > 0
        ? filteredStudents.sublist(startIndex, endIndex)
        : [];

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          backgroundColor: bgColor,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back,
              color: AppColors.primaryContainer,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            'Lớp ${_data.courseCode}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryContainer,
            ),
          ),
          actions: [
            // Nút gửi thông báo
            IconButton(
              icon: const Icon(Icons.campaign_outlined, color: AppColors.primaryContainer),
              tooltip: 'Gửi thông báo cho lớp',
              onPressed: _showSendNotificationDialog,
            ),
            // Nút QR
            IconButton(
              icon: const Icon(
                Icons.qr_code_scanner,
                color: AppColors.primaryContainer,
              ),
              tooltip: 'Hiển thị mã QR',
              onPressed: () {
                if (_data.courseId.isNotEmpty &&
                    _data.courseId != '00000000-0000-0000-0000-000000000000') {
                  _showQrOptionsBottomSheet(context);
                }
              },
            ),
            Container(
              margin: const EdgeInsets.only(right: 16),
              width: 36,
              height: 36,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/images/logo_dainam.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Danh sách sinh viên'),
              Tab(text: 'Lịch sử điểm danh'),
            ],
            indicatorColor: AppColors.primaryContainer,
            labelColor: AppColors.primaryContainer,
            unselectedLabelColor: Colors.grey,
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  if (_isAiProcessingBackground)
                    Container(
                      color: AppColors.primaryContainer.withValues(alpha: 0.1),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Row(
                        children: const [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primaryContainer,
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Hệ thống đang phân tích ảnh bằng AI ngầm...',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        // Tab 1: Danh sách sinh viên
                        FadeTransition(
                          opacity: _fadeAnim,
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Header Tags
                                CourseHeaderTags(
                                  faculty: _data.faculty,
                                  schedule: _data.schedule,
                                ),
                                const SizedBox(height: 16),

                                // Course Title
                                Text(
                                  _data.courseName,
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: isDark
                                        ? AppColors.onSurfaceDark
                                        : AppColors.onSurface,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 8),

                                // Teacher and Students info
                                Text(
                                  'Giảng viên: ${_data.teacherName} • ${_data.totalStudents} Sinh viên',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: isDark
                                        ? AppColors.outlineDark
                                        : AppColors.outline,
                                  ),
                                ),
                                const SizedBox(height: 24),

                                // Excel Import Button
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      showDialog(
                                        context: context,
                                        barrierDismissible: false,
                                        builder: (ctx) => ExcelUploadDialog(
                                          classCode: _data.courseId,
                                          isUpdate: true,
                                          onSuccess: () {
                                            _loadCourseDetails();
                                          },
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.file_upload_outlined,
                                      size: 20,
                                    ),
                                    label: const Text(
                                      'Nhập danh sách từ Excel',
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor:
                                          AppColors.primaryContainer,
                                      side: const BorderSide(
                                        color: AppColors.primaryContainer,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Take Attendance Button
                                TakeAttendanceButton(
                                  onTap: _navigateToAttendanceWithCheck,
                                ),
                                const SizedBox(height: 12),

                                // Nút điểm danh thủ công nhanh
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: _showManualAttendanceDialog,
                                    icon: const Icon(Icons.edit_note_outlined, size: 20),
                                    label: const Text('Điểm danh thủ công nhanh'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.primaryContainer,
                                      side: const BorderSide(color: AppColors.primaryContainer),
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),

                                // 1. Khu vực Đơn xin nghỉ
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Đơn xin nghỉ (${_pendingLeaves.length})',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: isDark ? AppColors.onSurfaceDark : Colors.black87,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                // Filter chips
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      _leaveFilterChip('⏳ Chờ duyệt', 'ChoDuyet', isDark),
                                      const SizedBox(width: 8),
                                      _leaveFilterChip('✅ Đã duyệt', 'DaDuyet', isDark),
                                      const SizedBox(width: 8),
                                      _leaveFilterChip('❌ Từ chối', 'TuChoi', isDark),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                if (_isLoadingLeaves)
                                  const Center(child: CircularProgressIndicator())
                                else if (_pendingLeaves.isNotEmpty) ...[
                                  SizedBox(
                                    height: 160,
                                    child: ListView.builder(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: _pendingLeaves.length,
                                      itemBuilder: (context, index) {
                                        final leave = _pendingLeaves[index];
                                        return Container(
                                          width: 260,
                                          margin: const EdgeInsets.only(
                                            right: 16,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isDark
                                                ? AppColors.surfaceContainerDark
                                                : Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: AppColors.primaryContainer
                                                  .withValues(alpha: 0.3),
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: AppColors
                                                    .primaryContainer
                                                    .withValues(alpha: 0.05),
                                                blurRadius: 10,
                                                offset: const Offset(0, 4),
                                              ),
                                            ],
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                // Thành phần 1: Hàng thông tin
                                                Row(
                                                  children: [
                                                    CircleAvatar(
                                                      radius: 16,
                                                      backgroundColor: Colors
                                                          .orange
                                                          .shade100,
                                                      child: const Icon(
                                                        Icons.person,
                                                        size: 16,
                                                        color: Colors.orange,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            leave.tenSinhVien,
                                                            style:
                                                                const TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  fontSize: 14,
                                                                ),
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                          Text(
                                                            leave.maSV,
                                                            style:
                                                                const TextStyle(
                                                                  color: Colors
                                                                      .grey,
                                                                  fontSize: 12,
                                                                ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                // Thành phần 2: Lý do
                                                const SizedBox(height: 12),
                                                Expanded(
                                                  child: Text(
                                                    'Lý do: ${leave.lyDo}',
                                                    style: const TextStyle(
                                                      color: Colors.grey,
                                                      fontSize: 13,
                                                    ),
                                                    maxLines: 4,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                // Thành phần 3: Nút bấm
                                                const SizedBox(height: 8),
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.end,
                                                  children: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          _handleApproveReject(
                                                            leave.id,
                                                            'TuChoi',
                                                          ),
                                                      style: TextButton.styleFrom(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 8,
                                                              vertical: 4,
                                                            ),
                                                        minimumSize: Size.zero,
                                                        tapTargetSize:
                                                            MaterialTapTargetSize
                                                                .shrinkWrap,
                                                      ),
                                                      child: const Text(
                                                        'Từ chối',
                                                        style: TextStyle(
                                                          color: Colors.red,
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    ElevatedButton(
                                                      onPressed: () =>
                                                          _handleApproveReject(
                                                            leave.id,
                                                            'DaDuyet',
                                                          ),
                                                      style: ElevatedButton.styleFrom(
                                                        backgroundColor:
                                                            Colors.green,
                                                        foregroundColor:
                                                            Colors.white,
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 12,
                                                              vertical: 4,
                                                            ),
                                                        minimumSize: Size.zero,
                                                        tapTargetSize:
                                                            MaterialTapTargetSize
                                                                .shrinkWrap,
                                                        elevation: 0,
                                                      ),
                                                      child: const Text(
                                                        'Duyệt',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                ],

                                // 2. Search Bar
                                CourseSearchBar(
                                  onChanged: (value) {
                                    setState(() {
                                      _searchQuery = value;
                                      _currentPage =
                                          1; // Reset về trang 1 khi tìm kiếm
                                    });
                                  },
                                ),
                                const SizedBox(height: 24),

                                // 3. Student List (Phân trang)
                                ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: paginatedStudents.length,
                                  itemBuilder: (context, index) {
                                    return Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 16,
                                      ),
                                      child: StudentDetailCard(
                                        student: paginatedStudents[index],
                                        courseId: _data.courseId,
                                        onAttendanceChanged: () =>
                                            _loadCourseDetails(
                                              showLoading: false,
                                            ),
                                      ),
                                    );
                                  },
                                ),

                                // Thanh điều hướng phân trang
                                if (totalPages > 1)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.arrow_back_ios,
                                            size: 16,
                                          ),
                                          color: _currentPage > 1
                                              ? AppColors.primaryContainer
                                              : Colors.grey,
                                          onPressed: _currentPage > 1
                                              ? () => setState(
                                                  () => _currentPage--,
                                                )
                                              : null,
                                        ),
                                        const SizedBox(width: 16),
                                        Text(
                                          'Trang $_currentPage/$totalPages',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.arrow_forward_ios,
                                            size: 16,
                                          ),
                                          color: _currentPage < totalPages
                                              ? AppColors.primaryContainer
                                              : Colors.grey,
                                          onPressed: _currentPage < totalPages
                                              ? () => setState(
                                                  () => _currentPage++,
                                                )
                                              : null,
                                        ),
                                      ],
                                    ),
                                  ),

                                const SizedBox(height: 32),
                              ],
                            ),
                          ),
                        ),

                        // Tab 2: Lịch sử điểm danh
                        AttendanceHistoryTab(
                          courseId: _data.courseId,
                          onDataChanged: _loadCourseDetails,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
