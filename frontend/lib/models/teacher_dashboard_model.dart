// ============================================================
// Models cho man hinh Home (Teacher Dashboard)
// Tat ca du lieu deu dynamic — san sang ket noi API
// ============================================================

/// Thong tin tong quan cua giang vien tren trang chu
class TeacherDashboardModel {
  final String teacherFullName;
  final String greeting;
  final int totalClasses;
  final int totalStudents;
  final List<AttendanceBarData> attendanceChart;
  final String chartPeriodLabel;
  final String weeklyTrend;
  final List<WarningStudentModel> warningStudents;

  const TeacherDashboardModel({
    required this.teacherFullName,
    required this.greeting,
    required this.totalClasses,
    required this.totalStudents,
    required this.attendanceChart,
    required this.chartPeriodLabel,
    this.weeklyTrend = '',
    required this.warningStudents,
  });

  factory TeacherDashboardModel.fromJson(
    Map<String, dynamic> json,
    String teacherName,
  ) {
    return TeacherDashboardModel(
      teacherFullName: teacherName,
      greeting: _getGreeting(),
      totalClasses: json['tongSoLop'] as int? ?? 0,
      totalStudents: json['tongSoSinhVien'] as int? ?? 0,
      chartPeriodLabel: '5 ngày gần nhất',
      weeklyTrend: json['weeklyTrend'] as String? ?? '',
      attendanceChart:
          (json['bieuDoDiemDanh'] as List<dynamic>?)
              ?.map(
                (e) => AttendanceBarData.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      warningStudents:
          (json['canhBaoSinhVien'] as List<dynamic>?)
              ?.map(
                (e) => WarningStudentModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
    );
  }

  static String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Chào buổi sáng,';
    } else if (hour < 18) {
      return 'Chào buổi chiều,';
    } else {
      return 'Chào buổi tối,';
    }
  }
}

/// Du lieu mot cot trong bieu do chuyen can
class AttendanceBarData {
  final String dayLabel;

  /// Ti le co mat (0.0 - 1.0)
  final double presentRatio;
  
  final String date;
  final int presentCount;
  final int totalCount;

  const AttendanceBarData({
    required this.dayLabel, 
    required this.presentRatio,
    this.date = '',
    this.presentCount = 0,
    this.totalCount = 0,
  });

  factory AttendanceBarData.fromJson(Map<String, dynamic> json) {
    return AttendanceBarData(
      dayLabel: json['dayLabel'] as String? ?? '',
      presentRatio: (json['presentRatio'] as num?)?.toDouble() ?? 0.0,
      date: json['date'] as String? ?? '',
      presentCount: json['presentCount'] as int? ?? 0,
      totalCount: json['totalCount'] as int? ?? 0,
    );
  }
}

/// Thong tin mot sinh vien trong danh sach canh bao
class WarningStudentModel {
  final String studentName;
  final String studentId;
  final String className;
  final int absentSessions;
  final String? avatarUrl;

  const WarningStudentModel({
    required this.studentName,
    required this.studentId,
    required this.className,
    required this.absentSessions,
    this.avatarUrl,
  });

  factory WarningStudentModel.fromJson(Map<String, dynamic> json) {
    return WarningStudentModel(
      studentName: json['studentName'] as String? ?? 'Unknown',
      studentId: json['studentId'] as String? ?? '',
      className: json['className'] as String? ?? '',
      absentSessions: json['absentSessions'] as int? ?? 0,
      avatarUrl:
          "https://ui-avatars.com/api/?name=${Uri.encodeComponent(json['studentName'] as String? ?? 'SV')}",
    );
  }
}
