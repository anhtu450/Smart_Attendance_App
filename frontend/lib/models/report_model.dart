// ============================================================
// Models cho man hinh Bao cao diem danh
// ============================================================

class AttendanceStudentModel {
  final String id; // MSV
  final String name;
  final String className;
  final String time; // "07:55 AM" or "-- : --"
  final String? avatarUrl;

  const AttendanceStudentModel({
    required this.id,
    required this.name,
    required this.className,
    required this.time,
    this.avatarUrl,
  });
}

class ReportScreenModel {
  final String selectedDate;
  final String asOfDateText;
  
  // Tong quan chuyen can
  final double presentPercentage; // e.g. 0.85 cho 85%
  final String bestClass; // "Lớp K21-IT01"
  final String weeklyTrend; // "+4.2%"
  
  // So lieu chi tiet
  final int totalPresent;
  final int totalLate;
  final int totalAbsent;

  // Danh sach chi tiet
  final List<AttendanceStudentModel> studentList;
  final int totalRecords;
  final int currentPage;

  const ReportScreenModel({
    required this.selectedDate,
    required this.asOfDateText,
    required this.presentPercentage,
    required this.bestClass,
    required this.weeklyTrend,
    required this.totalPresent,
    required this.totalLate,
    required this.totalAbsent,
    required this.studentList,
    required this.totalRecords,
    required this.currentPage,
  });
}
