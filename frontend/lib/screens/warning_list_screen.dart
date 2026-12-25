import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app_theme.dart';
import '../models/teacher_dashboard_model.dart';
import '../services/api_client.dart';
import '../widgets/home/home_widgets.dart'; // Sử dụng lại WarningStudentCard

class WarningListScreen extends StatefulWidget {
  const WarningListScreen({super.key});

  @override
  State<WarningListScreen> createState() => _WarningListScreenState();
}

class _WarningListScreenState extends State<WarningListScreen> {
  final Dio _dio = ApiClient().dio;
  final ScrollController _scrollController = ScrollController();
  
  final List<WarningStudentModel> _students = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 1;
  final int _pageSize = 10;
  int _totalCount = 0;

  @override
  void initState() {
    super.initState();
    _fetchWarningList();
    
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200 && 
          !_isLoading && 
          _hasMore) {
        _fetchWarningList();
      }
    });
  }

  Future<void> _fetchWarningList() async {
    if (_isLoading || !_hasMore) return;
    
    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');
      
      if (userId == null || userId.isEmpty) return;

      final response = await _dio.get('/diemdanh/canh-bao/$userId', queryParameters: {
        'page': _currentPage,
        'pageSize': _pageSize,
      });

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        final items = (data['data'] as List<dynamic>)
            .map((e) => WarningStudentModel.fromJson(e as Map<String, dynamic>))
            .toList();
        
        final totalPages = data['totalPages'] as int? ?? 0;
        final totalCount = data['totalCount'] as int? ?? 0;

        setState(() {
          _currentPage++;
          _students.addAll(items);
          _totalCount = totalCount;
          if (_currentPage > totalPages) {
            _hasMore = false;
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Lỗi tải danh sách cảnh báo: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.surfaceDark : AppColors.surface;
    
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Danh sách cảnh báo',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (_totalCount > 0)
              Text(
                'Tổng cộng: $_totalCount sinh viên',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.normal,
                ),
              ),
          ],
        ),
        backgroundColor: bgColor,
        elevation: 0,
        centerTitle: false,
      ),
      body: _students.isEmpty && _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _students.isEmpty
              ? const Center(
                  child: Text('Không có sinh viên nào bị cảnh báo.'),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _students.length + (_hasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _students.length) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16.0),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }
                    
                    final student = _students[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GestureDetector(
                        onTap: () => _showStudentDetail(student),
                        child: WarningStudentCard(student: student),
                      ),
                    );
                  },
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
              // Handle bar
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),

              // Avatar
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

              // Tên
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

              // Thông tin chi tiết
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
                              : Colors.amber,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Gợi ý hành động
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 16, color: Colors.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Vào Chi tiết lớp học → Tab Đơn xin nghỉ để xem và xử lý đơn của sinh viên này.',
                        style: const TextStyle(fontSize: 12, color: Colors.blue),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6D00),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Đóng',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _infoRow(
    IconData icon,
    String label,
    String value,
    bool isDark, {
    Color? valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFFFF6D00)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? (isDark ? Colors.white : Colors.black87),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
