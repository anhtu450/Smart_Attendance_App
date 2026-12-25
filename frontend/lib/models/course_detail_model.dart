// ============================================================
// Models cho man hinh Chi tiet lop hoc
// ============================================================

enum AttendanceStatus { excellent, average, poor }

class CourseDetailStudentModel {
  final String id;
  final String name;
  final int attendancePercentage;
  final int soBuoiVang;
  final int soBuoiCoMat;
  final String? avatarUrl;
  /// true nếu sinh viên đã đăng ký khuôn mặt (FaceEncodings != null)
  final bool hasFaceEncoding;

  const CourseDetailStudentModel({
    required this.id,
    required this.name,
    required this.attendancePercentage,
    required this.soBuoiVang,
    required this.soBuoiCoMat,
    this.avatarUrl,
    this.hasFaceEncoding = false,
  });

  AttendanceStatus get status {
    if (attendancePercentage >= 80) return AttendanceStatus.excellent;
    if (attendancePercentage >= 60) return AttendanceStatus.average;
    return AttendanceStatus.poor;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'attendancePercentage': attendancePercentage,
    'soBuoiVang': soBuoiVang,
    'soBuoiCoMat': soBuoiCoMat,
    'avatarUrl': avatarUrl,
    'hasFaceEncoding': hasFaceEncoding,
  };

  factory CourseDetailStudentModel.fromJson(Map<String, dynamic> json) => CourseDetailStudentModel(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    attendancePercentage: (json['attendancePercentage'] as num?)?.toInt() ?? 100,
    soBuoiVang: (json['soBuoiVang'] as num?)?.toInt() ?? 0,
    soBuoiCoMat: (json['soBuoiCoMat'] as num?)?.toInt() ?? 0,
    avatarUrl: json['avatarUrl']?.toString(),
    hasFaceEncoding: json['hasFaceEncoding'] == true,
  );
}

class CourseDetailScreenModel {
  final String courseId;
  final String courseCode;
  final String className;
  final String courseName;
  final String faculty;
  final String schedule;
  final String teacherName;
  final int totalStudents;
  final List<CourseDetailStudentModel> students;

  const CourseDetailScreenModel({
    required this.courseId,
    required this.courseCode,
    required this.className,
    required this.courseName,
    required this.faculty,
    required this.schedule,
    required this.teacherName,
    required this.totalStudents,
    required this.students,
  });

  Map<String, dynamic> toJson() => {
    'courseId': courseId,
    'courseCode': courseCode,
    'className': className,
    'courseName': courseName,
    'faculty': faculty,
    'schedule': schedule,
    'teacherName': teacherName,
    'totalStudents': totalStudents,
    'students': students.map((s) => s.toJson()).toList(),
  };

  factory CourseDetailScreenModel.fromJson(Map<String, dynamic> json) => CourseDetailScreenModel(
    courseId: json['courseId']?.toString() ?? '',
    courseCode: json['courseCode']?.toString() ?? '',
    className: json['className']?.toString() ?? '',
    courseName: json['courseName']?.toString() ?? '',
    faculty: json['faculty']?.toString() ?? '',
    schedule: json['schedule']?.toString() ?? '',
    teacherName: json['teacherName']?.toString() ?? '',
    totalStudents: (json['totalStudents'] as num?)?.toInt() ?? 0,
    students: (json['students'] as List?)
        ?.map((s) => CourseDetailStudentModel.fromJson(s as Map<String, dynamic>))
        .toList() ?? [],
  );
}

class PendingLeaveModel {
  final String id;
  final String maSV;
  final String tenSinhVien;
  final String lyDo;
  final DateTime? ngayXinNghi;
  final String? minhChungUrl;
  final DateTime? createdAt;

  const PendingLeaveModel({
    required this.id,
    required this.maSV,
    required this.tenSinhVien,
    required this.lyDo,
    this.ngayXinNghi,
    this.minhChungUrl,
    this.createdAt,
  });

  factory PendingLeaveModel.fromJson(Map<String, dynamic> json) {
    return PendingLeaveModel(
      id: json['id']?.toString() ?? '',
      maSV: json['maSV']?.toString() ?? '',
      tenSinhVien: json['tenSinhVien']?.toString() ?? '',
      lyDo: json['lyDo']?.toString() ?? '',
      ngayXinNghi: json['ngayXinNghi'] != null ? DateTime.tryParse(json['ngayXinNghi']) : null,
      minhChungUrl: json['minhChungUrl']?.toString(),
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt']) : null,
    );
  }
}
