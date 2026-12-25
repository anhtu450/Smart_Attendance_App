import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../../services/course_service.dart';

class AttendanceHistoryTab extends StatefulWidget {
  final String courseId;
  final VoidCallback onDataChanged;

  const AttendanceHistoryTab({
    super.key,
    required this.courseId,
    required this.onDataChanged,
  });

  @override
  State<AttendanceHistoryTab> createState() => _AttendanceHistoryTabState();
}

class _AttendanceHistoryTabState extends State<AttendanceHistoryTab> {
  List<dynamic> _history = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    final data = await CourseService().getAttendanceHistory(widget.courseId);
    if (mounted) {
      setState(() {
        _history = data ?? [];
        _isLoading = false;
      });
    }
  }

  Future<void> _confirmDeleteSession(dynamic session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
            SizedBox(width: 8),
            Text('Xóa phiên điểm danh'),
          ],
        ),
        content: Text(
          'Bạn có chắc chắn muốn xóa phiên điểm danh ngày ${session['ngayDiemDanh']} (${session['caHoc']}) không?\n\nToàn bộ dữ liệu điểm danh của buổi học này sẽ bị xóa vĩnh viễn.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final success = await CourseService().deleteAttendanceSession(session['id'].toString());
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đã xóa phiên điểm danh thành công'),
              backgroundColor: Colors.green,
            ),
          );
          _loadHistory();
          widget.onDataChanged();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Xóa phiên điểm danh thất bại. Vui lòng thử lại.'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_history.isEmpty) {
      return const Center(child: Text('Chưa có dữ liệu điểm danh.'));
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _history.length,
      itemBuilder: (context, index) {
        final session = _history[index];
        return Card(
          elevation: 0,
          color: isDark ? AppColors.surfaceContainerDark : AppColors.surfaceContainerLowest,
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppColors.primaryContainer,
              child: Icon(Icons.history, color: Colors.white),
            ),
            title: Text('Ngày: ${session['ngayDiemDanh']}', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Ca học: ${session['caHoc']}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                  tooltip: 'Xóa phiên',
                  onPressed: () => _confirmDeleteSession(session),
                ),
                const Icon(Icons.arrow_forward_ios, size: 16),
              ],
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AttendanceSessionDetailScreen(
                    sessionId: session['id'],
                    sessionDate: session['ngayDiemDanh'],
                    courseId: widget.courseId,
                    onStatusChanged: widget.onDataChanged,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class AttendanceSessionDetailScreen extends StatefulWidget {
  final String sessionId;
  final String sessionDate;
  final String courseId;
  final VoidCallback onStatusChanged;

  const AttendanceSessionDetailScreen({
    super.key,
    required this.sessionId,
    required this.sessionDate,
    required this.courseId,
    required this.onStatusChanged,
  });

  @override
  State<AttendanceSessionDetailScreen> createState() => _AttendanceSessionDetailScreenState();
}

class _AttendanceSessionDetailScreenState extends State<AttendanceSessionDetailScreen> {
  List<dynamic> _details = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() => _isLoading = true);
    final data = await CourseService().getSessionDetails(widget.sessionId);
    if (mounted) {
      setState(() {
        _details = data ?? [];
        _isLoading = false;
      });
    }
  }

  Color _getStatusColor(String status) {
    status = status.toLowerCase();
    if (status == 'present' || status == 'có mặt') return const Color(0xFF34C759);
    if (status == 'absent' || status == 'vắng mặt') return const Color(0xFFFF3B30);
    if (status == 'late' || status == 'đi muộn') return Colors.orange; // Trạng thái Đi muộn (màu cam)
    if (status == 'excused' || status == 'có phép') return const Color(0xFF5AC8FA);
    return Colors.grey;
  }

  String _getStatusText(String status) {
    status = status.toLowerCase();
    if (status == 'present' || status == 'có mặt') return 'Có mặt';
    if (status == 'absent' || status == 'vắng mặt') return 'Vắng mặt';
    if (status == 'late' || status == 'đi muộn') return 'Đi muộn';
    if (status == 'excused' || status == 'có phép') return 'Có phép';
    return status;
  }

  void _showUpdateStatusBottomSheet(dynamic detail) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Cập nhật trạng thái điểm danh',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.check_circle, color: Color(0xFF34C759)),
              title: const Text('Có mặt'),
              onTap: () {
                Navigator.pop(ctx);
                updateAttendanceStatus(detail, 'Present');
              },
            ),
            ListTile(
              leading: const Icon(Icons.cancel, color: Color(0xFFFF3B30)),
              title: const Text('Vắng mặt'),
              onTap: () {
                Navigator.pop(ctx);
                updateAttendanceStatus(detail, 'Absent');
              },
            ),
            ListTile(
              leading: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
              title: const Text('Đi muộn'),
              onTap: () {
                Navigator.pop(ctx);
                updateAttendanceStatus(detail, 'Late');
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline, color: Color(0xFF5AC8FA)),
              title: const Text('Có phép'),
              onTap: () {
                Navigator.pop(ctx);
                updateAttendanceStatus(detail, 'Excused');
              },
            ),
          ],
        ),
      ),
    );
  }

  void updateAttendanceStatus(dynamic detail, String newStatus) {
    // Cập nhật lại UI của Badge ngay lập tức bằng setState
    setState(() {
      detail['trangThai'] = newStatus;
    });

    // TODO: Viết logic gọi API cập nhật trạng thái tại đây
    CourseService().updateSessionDetailStatus(detail['id'], newStatus).then((success) {
      if (success) {
        widget.onStatusChanged();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cập nhật thất bại, vui lòng thử lại.')));
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      appBar: AppBar(
        title: Text('Điểm danh ngày ${widget.sessionDate}', style: const TextStyle(fontSize: 16)),
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surface,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _details.length,
              itemBuilder: (context, index) {
                final d = _details[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 0,
                  color: isDark ? AppColors.surfaceContainerDark : AppColors.surfaceContainerLowest,
                  child: ListTile(
                    title: Text(d['hoTen'], style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('MSSV: ${d['maSV']}'),
                    trailing: InkWell(
                      onTap: () => _showUpdateStatusBottomSheet(d),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _getStatusColor(d['trangThai']).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _getStatusColor(d['trangThai'])),
                        ),
                        child: Text(
                          _getStatusText(d['trangThai']),
                          style: TextStyle(
                            color: _getStatusColor(d['trangThai']),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
      bottomNavigationBar: _isLoading
          ? null
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: ElevatedButton(
                onPressed: () async {
                  final success = await CourseService().finalizeAttendance(
                    widget.courseId,
                    sessionId: widget.sessionId,
                  );
                  if (success) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Chốt điểm danh thành công!')),
                      );
                      widget.onStatusChanged();
                      Navigator.pop(context); // Trở về màn hình trước
                    }
                  } else {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Chốt điểm danh thất bại')),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryContainer,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text(
                  'Lưu & Chốt điểm danh',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
    );
  }
}
