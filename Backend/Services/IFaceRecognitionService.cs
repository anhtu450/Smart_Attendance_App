namespace Backend.Services;

/// <summary>
/// Kết quả nhận diện một khuôn mặt được khớp với một sinh viên.
/// </summary>
public record FaceRecognitionResult
{
    /// <summary>Xác định xem khuôn mặt có khớp với sinh viên nào không.</summary>
    public bool IsMatched { get; init; } = true;

    /// <summary>Index của sinh viên trong danh sách knownEncodings được truyền vào. -1 nếu không khớp.</summary>
    public int Index { get; init; } = -1;

    /// <summary>Khoảng cách Euclid giữa khuôn mặt phát hiện và encoding đã biết (0 = giống hệt, 1 = rất khác).</summary>
    public double Distance { get; init; }

    /// <summary>Độ tin cậy: Tính toán theo công thức mapping chuẩn của face_recognition (Adam Geitgey)</summary>
    public double Confidence 
    {
        get
        {
            double threshold = 0.55; // Match with Python FACE_MATCH_TOLERANCE
            if (Distance > threshold)
            {
                double range = (1.0 - threshold);
                double linearVal = (1.0 - Distance) / (range * 2.0);
                return Math.Round(Math.Max(0.0, linearVal) * 100, 1);
            }
            else
            {
                double range = threshold;
                double linearVal = 1.0 - (Distance / (range * 2.0));
                double result = linearVal + ((1.0 - linearVal) * Math.Pow((linearVal - 0.5) * 2.0, 0.2));
                return Math.Round(Math.Min(1.0, result) * 100, 1);
            }
        }
    }

    /// <summary>Tọa độ bounding box khuôn mặt trong ảnh gốc.</summary>
    public FaceLocation Location { get; init; } = new();
}

/// <summary>Tọa độ bounding box khuôn mặt trong ảnh (pixel).</summary>
public record FaceLocation
{
    public int Top { get; init; }
    public int Right { get; init; }
    public int Bottom { get; init; }
    public int Left { get; init; }
}

/// <summary>
/// Contract cho dịch vụ giao tiếp với Python AI (Face Recognition).
/// ASP.NET Core gọi sang FastAPI tại http://localhost:8000.
/// </summary>
public interface IFaceRecognitionService
{
    /// <summary>
    /// Gửi file ảnh sang Python AI /enroll, nhận lại chuỗi JSON chứa 128d face encoding vector.
    /// </summary>
    /// <param name="image">File ảnh khuôn mặt sinh viên từ multipart form.</param>
    /// <returns>
    /// Chuỗi JSON encoding nếu thành công (dạng "[0.123, -0.456, ...]").
    /// Null nếu Python AI trả về lỗi hoặc không tìm thấy khuôn mặt.
    /// </returns>
    Task<string?> GetFaceEncodingAsync(IFormFile image);

    /// <summary>
    /// Gửi ảnh tập thể lớp sang Python AI /recognize cùng với danh sách encodings đã biết.
    /// </summary>
    /// <param name="image">Ảnh tập thể lớp.</param>
    /// <param name="knownEncodings">Danh sách các vector face encoding (mảng 128 số double) của sinh viên cần so khớp.</param>
    /// <param name="confidenceThreshold">Ngưỡng tin cậy AI (0.0 - 1.0). Mặc định là 0.6 nếu không truyền.</param>
    /// <returns>Danh sách FaceRecognitionResult cho các khuôn mặt được khớp (kèm index, distance, location).</returns>
    Task<List<FaceRecognitionResult>> RecognizeFacesAsync(IFormFile image, List<double[]> knownEncodings, float confidenceThreshold = 0.6f);
}
