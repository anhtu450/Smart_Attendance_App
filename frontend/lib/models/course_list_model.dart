// ============================================================
// Models cho man hinh Danh sach lop hoc phan
// ============================================================

class CourseModel {
  final String id;
  final String name;
  final String teacherName;
  final String schedule;
  final String room;
  final String imageUrl;
  final String courseCode;
  final String className;
  final String hocKy; // Học kỳ từ API

  const CourseModel({
    required this.id,
    required this.name,
    required this.teacherName,
    required this.schedule,
    required this.room,
    required this.imageUrl,
    this.courseCode = '',
    this.className = '',
    this.hocKy = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'teacherName': teacherName,
    'schedule': schedule,
    'room': room,
    'imageUrl': imageUrl,
    'courseCode': courseCode,
    'className': className,
    'hocKy': hocKy,
  };

  factory CourseModel.fromJson(Map<String, dynamic> json) => CourseModel(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    teacherName: json['teacherName']?.toString() ?? '',
    schedule: json['schedule']?.toString() ?? '',
    room: json['room']?.toString() ?? '',
    imageUrl: json['imageUrl']?.toString() ?? '',
    courseCode: json['courseCode']?.toString() ?? '',
    className: json['className']?.toString() ?? '',
    hocKy: json['hocKy']?.toString() ?? '',
  );
}

class CourseListScreenModel {
  final String currentSemester;
  final List<String> availableSemesters;
  final List<CourseModel> courses;
  final double progressPercentage;
  final String notificationWeek;
  final String notificationTitle;
  final String notificationSubtitle;

  const CourseListScreenModel({
    required this.currentSemester,
    required this.availableSemesters,
    required this.courses,
    required this.progressPercentage,
    required this.notificationWeek,
    required this.notificationTitle,
    required this.notificationSubtitle,
  });

  CourseListScreenModel copyWith({
    String? currentSemester,
    List<String>? availableSemesters,
    List<CourseModel>? courses,
    double? progressPercentage,
    String? notificationWeek,
    String? notificationTitle,
    String? notificationSubtitle,
  }) {
    return CourseListScreenModel(
      currentSemester: currentSemester ?? this.currentSemester,
      availableSemesters: availableSemesters ?? this.availableSemesters,
      courses: courses ?? this.courses,
      progressPercentage: progressPercentage ?? this.progressPercentage,
      notificationWeek: notificationWeek ?? this.notificationWeek,
      notificationTitle: notificationTitle ?? this.notificationTitle,
      notificationSubtitle: notificationSubtitle ?? this.notificationSubtitle,
    );
  }
}
