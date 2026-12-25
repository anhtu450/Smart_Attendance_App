class ScheduleModel {
  final String courseId;
  final String courseCode;
  final String className;
  final int dayOfWeek;
  final String date;
  final String courseName;
  final String startTime;
  final String endTime;
  final String room;
  final int pendingLeaveCount;
  final bool isAttendanceTaken;

  ScheduleModel({
    required this.courseId,
    required this.courseCode,
    required this.className,
    required this.dayOfWeek,
    required this.date,
    required this.courseName,
    required this.startTime,
    required this.endTime,
    required this.room,
    this.pendingLeaveCount = 0,
    this.isAttendanceTaken = false,
  });

  factory ScheduleModel.fromJson(Map<String, dynamic> json) {
    return ScheduleModel(
      courseId: json['courseId'] ?? '',
      courseCode: json['courseCode'] ?? '',
      className: json['className'] ?? '',
      dayOfWeek: json['dayOfWeek'] ?? 0,
      date: json['date'] ?? '',
      courseName: json['courseName'] ?? '',
      startTime: json['startTime'] ?? '',
      endTime: json['endTime'] ?? '',
      room: json['room'] ?? '',
      pendingLeaveCount: json['pendingLeaveCount'] ?? 0,
      isAttendanceTaken: json['isAttendanceTaken'] ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'courseId': courseId,
    'courseCode': courseCode,
    'className': className,
    'dayOfWeek': dayOfWeek,
    'date': date,
    'courseName': courseName,
    'startTime': startTime,
    'endTime': endTime,
    'room': room,
    'pendingLeaveCount': pendingLeaveCount,
    'isAttendanceTaken': isAttendanceTaken,
  };
}
