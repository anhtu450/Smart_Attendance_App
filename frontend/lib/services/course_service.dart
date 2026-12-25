import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import '../models/course_list_model.dart';
import '../models/course_detail_model.dart';
import '../models/schedule_model.dart';
import '../models/ai_attendance_model.dart';
import 'api_client.dart';
import 'package:flutter/foundation.dart';

class CourseService {
  final ApiClient _apiClient = ApiClient();
  bool isUsingOfflineData = false;

  Future<Map<String, dynamic>> importScheduleExcel(List<int> fileBytes, String fileName) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(fileBytes, filename: fileName),
      });

      final response = await _apiClient.dio.post(
        '/schedules/import-excel',
        data: formData,
      );

      return {
        'success': response.statusCode == 200,
        'message': response.data['message'] ?? 'Import thành công',
        'count': response.data['count'] ?? 0,
      };
    } catch (e) {
      debugPrint('Error importing excel: $e');
      if (e is DioException && e.response != null) {
        return {
          'success': false,
          'message': e.response?.data['message'] ?? 'Lỗi khi import file Excel',
        };
      }
      return {
        'success': false,
        'message': 'Lỗi kết nối hoặc hệ thống.',
      };
    }
  }

  Future<List<ScheduleModel>> getWeeklySchedule(String teacherId) async {
    try {
      final response = await _apiClient.dio.get('/schedules/giangvien/$teacherId/week');
      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        isUsingOfflineData = false;
        // Lưu cache Offline tự động
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('offline_schedules', jsonEncode(data));
        } catch (_) {}

        return data.map((json) => ScheduleModel.fromJson(json)).toList();
      }
    } catch (e) {
      debugPrint('Error fetching weekly schedule online: $e');
    }

    // Dự phòng khi mất mạng: đọc từ bộ nhớ Offline
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('offline_schedules');
      if (cached != null && cached.isNotEmpty) {
        debugPrint('📦 [CourseService] Phục hồi lịch dạy từ bộ nhớ Offline');
        isUsingOfflineData = true;
        final List<dynamic> data = jsonDecode(cached);
        return data.map((json) => ScheduleModel.fromJson(json)).toList();
      }
    } catch (e) {
      debugPrint('Error reading cached schedule: $e');
    }

    return [];
  }

  Future<List<CourseModel>> getCoursesByTeacher(String teacherId) async {
    final prefs = await SharedPreferences.getInstance();
    final teacherName = prefs.getString('user_name') ?? 'Giảng viên';

    try {
      final response = await _apiClient.dio.get('/lophocphan/giangvien/$teacherId');
      if (response.statusCode == 200) {
        final List<dynamic> data = response.data['data'];
        isUsingOfflineData = false;
        final courses = data.map((json) => CourseModel(
          id: json['id']?.toString() ?? '',
          name: json['tenMonHoc']?.toString() ?? '',
          teacherName: teacherName,
          schedule: json['thoiGianHoc']?.toString() ?? '',
          room: json['phongHoc']?.toString() ?? '',
          imageUrl: 'https://images.unsplash.com/photo-1517694712202-14dd9538aa97?q=80&w=600&auto=format&fit=crop',
          courseCode: json['maLop']?.toString() ?? '',
          className: json['tenLop']?.toString() ?? '',
          hocKy: json['hocKy']?.toString() ?? json['namHoc']?.toString() ?? '',
        )).toList();

        // Lưu cache Offline tự động
        try {
          await prefs.setString(
            'offline_courses',
            jsonEncode(courses.map((c) => c.toJson()).toList()),
          );
        } catch (_) {}

        return courses;
      }
    } catch (e) {
      debugPrint('Error fetching courses online: $e');
    }

    // Dự phòng khi mất mạng: đọc từ bộ nhớ Offline
    try {
      final cached = prefs.getString('offline_courses');
      if (cached != null && cached.isNotEmpty) {
        debugPrint('📦 [CourseService] Phục hồi danh sách lớp từ bộ nhớ Offline');
        isUsingOfflineData = true;
        final List<dynamic> data = jsonDecode(cached);
        return data.map((json) => CourseModel.fromJson(json as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      debugPrint('Error reading cached courses: $e');
    }

    return [];
  }

  Future<Map<String, dynamic>?> getAttendanceReport(String classCode, {DateTime? date}) async {
    try {
      String url = '/diemdanh/$classCode/thong-ke';
      if (date != null) {
        url += '?date=${date.toIso8601String()}';
      }
      final response = await _apiClient.dio.get(url);
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching attendance report: $e');
      return null;
    }
  }

  /// Lấy xu hướng tỷ lệ điểm danh theo từng phiên (buổi học gần nhất)
  /// Trả về danh sách FlSpot-ready: [{x: buổi, y: tỷ lệ %}]
  Future<List<Map<String, double>>> getAttendanceTrendBySession(String classCode) async {
    try {
      final history = await getAttendanceHistory(classCode);
      if (history == null || history.isEmpty) return [];

      // Mỗi phần tử trong history là 1 phiên điểm danh
      // Lấy tối đa 8 phiên gần nhất, tính tỷ lệ có mặt
      final sessions = history.take(8).toList().reversed.toList();
      final List<Map<String, double>> spots = [];
      for (int i = 0; i < sessions.length; i++) {
        final s = sessions[i];
        final int coMat = (s['soCoMat'] as num?)?.toInt() ??
            (s['soSinhVienCoMat'] as num?)?.toInt() ?? 0;
        final int total = (s['tongSoSinhVien'] as num?)?.toInt() ??
            (s['soSinhVien'] as num?)?.toInt() ?? 0;
        final double tilePercent = total > 0 ? (coMat / total) * 100 : 0.0;
        spots.add({'x': (i + 1).toDouble(), 'y': tilePercent});
      }
      return spots;
    } catch (e) {
      debugPrint('Error fetching attendance trend: $e');
      return [];
    }
  }

  Future<CourseDetailScreenModel?> getCourseDetails(String courseId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final teacherName = prefs.getString('user_name') ?? 'Giảng viên';

      // 1. Fetch course details
      final courseResponse = await _apiClient.dio.get('/lophocphan/$courseId');
      if (courseResponse.statusCode != 200) return null;
      
      final courseData = courseResponse.data['data'];

      // 2. Fetch danh sách sinh viên có thông tin FaceEncodings
      List<CourseDetailStudentModel> students = [];
      try {
        final svResponse = await _apiClient.dio.get('/lophocphan/$courseId/sinhvien');
        if (svResponse.statusCode == 200 && svResponse.data['data'] != null) {
          final List<dynamic> svList = svResponse.data['data'];

          // 3. Fetch thống kê chưyên cần để lấy số buổi
          final reportData = await getAttendanceReport(courseId);
          final Map<String, dynamic> statsMap = {};
          if (reportData != null && reportData['data']?['students'] != null) {
            for (var s in reportData['data']['students'] as List) {
              statsMap[s['maSV']?.toString() ?? ''] = s;
            }
          }

          students = svList.map((s) {
            final maSV = s['maSV']?.toString() ?? '';
            final stats = statsMap[maSV];
            final coMat = (stats?['soBuoiCoMat'] as num?)?.toInt() ?? 0;
            final vang = (stats?['soBuoiVang'] as num?)?.toInt() ?? 0;
            final total = coMat + vang;
            final pct = total > 0 ? ((coMat / total) * 100).round() : 100;

            return CourseDetailStudentModel(
              id: maSV,
              name: s['hoTen']?.toString() ?? '',
              attendancePercentage: (stats?['tileChuyenCan'] as num?)?.toInt() ?? pct,
              soBuoiVang: vang,
              soBuoiCoMat: coMat,
              hasFaceEncoding: s['faceEncodings'] != null &&
                  (s['faceEncodings'] as String).isNotEmpty,
            );
          }).toList();
        }
      } catch (e) {
        debugPrint('Error fetching students with face data: $e');
      }

      final detailModel = CourseDetailScreenModel(
        courseId: courseData['id']?.toString() ?? courseId,
        courseCode: courseData['maLop']?.toString() ?? courseId,
        className: courseData['tenLop']?.toString() ?? '',
        courseName: courseData['tenMonHoc']?.toString() ?? 'Lớp Học Phần',
        faculty: 'Đại học Đại Nam',
        schedule: courseData['thoiGianHoc']?.toString() ?? 'Đang cập nhật',
        teacherName: teacherName,
        totalStudents: students.length,
        students: students,
      );

      isUsingOfflineData = false;
      // Lưu cache chi tiết lớp học
      try {
        await prefs.setString(
          'offline_course_detail_$courseId',
          jsonEncode(detailModel.toJson()),
        );
      } catch (_) {}

      return detailModel;
    } catch (e) {
      debugPrint('Error fetching course details online: $e');
    }

    // Dự phòng khi mất mạng: đọc từ bộ nhớ Offline
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('offline_course_detail_$courseId');
      if (cached != null && cached.isNotEmpty) {
        debugPrint('📦 [CourseService] Phục hồi chi tiết lớp từ bộ nhớ Offline: $courseId');
        isUsingOfflineData = true;
        return CourseDetailScreenModel.fromJson(jsonDecode(cached));
      }
    } catch (e) {
      debugPrint('Error reading cached course detail: $e');
    }

    return null;
  }

  Future<bool> updateCourse(String id, String name, String room) async {
    try {
      final response = await _apiClient.dio.put('/lophocphan/$id', data: {
        'tenLopHocPhan': name,
        'phongHoc': room,
      });
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error updating course: $e');
      return false;
    }
  }

  Future<bool> deleteCourse(String id) async {
    try {
      final response = await _apiClient.dio.delete('/lophocphan/$id');
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error deleting course: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> getStudentProfile(String maSV) async {
    try {
      final response = await _apiClient.dio.get('/sinhvien/masv/$maSV');
      if (response.statusCode == 200) {
        return response.data['data'];
      }
    } catch (e) {
      debugPrint('Error fetching student profile: $e');
    }
    return null;
  }

  Future<bool> updateAttendance(String courseId, String maSV, int tongSoBuoiVang) async {
    try {
      final response = await _apiClient.dio.put('/lophocphan/update-attendance', data: {
        'lopHocPhanId': courseId,
        'maSV': maSV,
        'tongSoBuoiVang': tongSoBuoiVang
      });
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error updating attendance: $e');
      return false;
    }
  }

  Future<List<dynamic>?> getAttendanceHistory(String courseId) async {
    try {
      final response = await _apiClient.dio.get('/diemdanh/lophocphan/$courseId/lichsu');
      if (response.statusCode == 200) {
        return response.data['data'];
      }
    } catch (e) {
      debugPrint('Error fetching attendance history: $e');
    }
    return null;
  }

  Future<bool> deleteAttendanceSession(String sessionId) async {
    try {
      final response = await _apiClient.dio.delete('/diemdanh/lichsu/$sessionId');
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error deleting attendance session: $e');
      return false;
    }
  }

  Future<List<dynamic>?> getSessionDetails(String sessionId) async {
    try {
      final response = await _apiClient.dio.get('/diemdanh/lichsu/$sessionId/chitiet');
      if (response.statusCode == 200) {
        return response.data['data'];
      }
    } catch (e) {
      debugPrint('Error fetching session details: $e');
    }
    return null;
  }

  Future<bool> updateSessionDetailStatus(String detailId, String status) async {
    try {
      final response = await _apiClient.dio.put('/diemdanh/chitiet/$detailId', data: {
        'trangThai': status
      });
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error updating session detail status: $e');
      return false;
    }
  }

  Future<bool> manualUpdateAttendance(String courseId, String maSV, String status) async {
    try {
      final response = await _apiClient.dio.post('/diemdanh/manual-update', data: {
        'lopHocPhanId': courseId,
        'maSV': maSV,
        'status': status
      });
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error manual update attendance: $e');
      return false;
    }
  }

  Future<FaceRecognitionResponse> recognizeFaceAttendance(String courseId, double confidenceThreshold, FormData formData) async {
    final String endpoint = '/diemdanh/recognize-and-save'
        '?lopHocPhanId=$courseId'
        '&confidenceThreshold=$confidenceThreshold';
    
    final response = await _apiClient.dio.post(
      endpoint,
      data: formData,
      options: Options(
        headers: {
          'Content-Type': 'multipart/form-data',
        },
      ),
    );
    
    if (response.statusCode == 200 && response.data != null) {
      return FaceRecognitionResponse.fromJson(response.data);
    } else {
      throw Exception('API trả về mã lỗi: ${response.statusCode}');
    }
  }

  Future<bool> finalizeAttendance(String courseId, {String? sessionId}) async {
    try {
      String url = '/diemdanh/finalize-session/$courseId';
      if (sessionId != null && sessionId.isNotEmpty) {
        url += '?sessionId=$sessionId';
      }
      final response = await _apiClient.dio.put(url);
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error finalizing attendance: $e');
      return false;
    }
  }

  Future<List<PendingLeaveModel>> getPendingLeaves(String courseId) async {
    try {
      final response = await _apiClient.dio.get('/DonXinNghi/lop-hoc-phan/$courseId/pending');
      if (response.statusCode == 200 && response.data['success'] == true) {
        final List<dynamic> data = response.data['data'];
        return data.map((json) => PendingLeaveModel.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching pending leaves: $e');
      return [];
    }
  }

  Future<bool> updateLeaveStatus(String leaveId, String newStatus) async {
    try {
      final response = await _apiClient.dio.put('/DonXinNghi/approve/$leaveId', data: {
        'trangThaiMoi': newStatus
      });
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error updating leave status: $e');
      return false;
    }
  }

  /// Lấy tất cả đơn xin nghỉ của lớp với filter theo trạng thái
  /// [status]: null = tất cả, 'ChoDuyet', 'DaDuyet', 'TuChoi'
  Future<List<PendingLeaveModel>> getAllLeaves(String courseId, {String? status}) async {
    try {
      String url = '/DonXinNghi/lop-hoc-phan/$courseId';
      if (status != null && status.isNotEmpty) {
        url += '?trangThai=$status';
      }
      final response = await _apiClient.dio.get(url);
      if (response.statusCode == 200 && response.data['success'] == true) {
        final List<dynamic> data = response.data['data'];
        return data.map((json) => PendingLeaveModel.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching all leaves: $e');
      // Fallback: nếu endpoint không tồn tại, dùng endpoint pending
      try {
        if (status == null || status == 'ChoDuyet') {
          return await getPendingLeaves(courseId);
        }
      } catch (_) {}
      return [];
    }
  }

  /// Gửi thông báo push FCM đến tất cả sinh viên trong lớp
  Future<bool> sendNotificationToClass(String courseId, String title, String body) async {
    try {
      final response = await _apiClient.dio.post('/ThongBao/gui-cho-lop', data: {
        'lopHocPhanId': courseId,
        'tieuDe': title,
        'noiDung': body,
      });
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error sending notification to class: $e');
      return false;
    }
  }
}
