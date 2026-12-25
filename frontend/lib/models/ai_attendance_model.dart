class MatchedStudent {
  final String id;
  final String maSV;
  final String hoTen;
  final double confidence;

  MatchedStudent({
    required this.id,
    required this.maSV,
    required this.hoTen,
    required this.confidence,
  });

  factory MatchedStudent.fromJson(Map<String, dynamic> json) {
    return MatchedStudent(
      id: json['id'] ?? '',
      maSV: json['maSV'] ?? '',
      hoTen: json['hoTen'] ?? '',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class FaceRecognitionResponse {
  final bool success;
  final String message;
  final int totalDetected;
  final int matchedCount;
  final int unmatchedCount;
  final List<MatchedStudent> matchedStudents;

  FaceRecognitionResponse({
    required this.success,
    required this.message,
    required this.totalDetected,
    required this.matchedCount,
    required this.unmatchedCount,
    required this.matchedStudents,
  });

  factory FaceRecognitionResponse.fromJson(Map<String, dynamic> json) {
    var matchedList = json['matchedStudents'] as List? ?? [];
    return FaceRecognitionResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      totalDetected: json['totalDetected'] ?? 0,
      matchedCount: json['matchedCount'] ?? 0,
      unmatchedCount: json['unmatchedCount'] ?? 0,
      matchedStudents: matchedList.map((e) => MatchedStudent.fromJson(e)).toList(),
    );
  }
}
