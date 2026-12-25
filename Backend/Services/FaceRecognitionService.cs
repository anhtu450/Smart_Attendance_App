using System.Net.Http.Headers;
using System.Text.Json;

namespace Backend.Services;

/// <summary>
/// Triển khai IFaceRecognitionService. Sử dụng IHttpClientFactory để gọi HTTP sang
/// Python FastAPI (http://localhost:8000) với cơ chế retry và timeout được quản lý bởi HttpClient.
/// </summary>
public class FaceRecognitionService : IFaceRecognitionService
{
    private readonly HttpClient _httpClient;
    private readonly ILogger<FaceRecognitionService> _logger;

    // Tên client được đặt trong Program.cs khi gọi AddHttpClient("FaceRecognitionAI", ...)
    public FaceRecognitionService(
        IHttpClientFactory httpClientFactory,
        ILogger<FaceRecognitionService> logger)
    {
        _httpClient = httpClientFactory.CreateClient("FaceRecognitionAI");
        _logger = logger;
    }

    /// <inheritdoc />
    public async Task<string?> GetFaceEncodingAsync(IFormFile image)
    {
        try
        {
            // ── 1. Đọc file ảnh vào bộ nhớ tạm (MemoryStream) ─────────────────
            await using var memoryStream = new MemoryStream();
            await image.CopyToAsync(memoryStream);
            memoryStream.Position = 0;

            // ── 2. Build MultipartFormDataContent để gửi file lên Python ───────
            using var content = new MultipartFormDataContent();
            var fileContent = new StreamContent(memoryStream);
            fileContent.Headers.ContentType = new MediaTypeHeaderValue(
                image.ContentType ?? "image/jpeg"
            );

            // Tên field "file" phải khớp với tên parameter trong Python FastAPI (/enroll)
            content.Add(fileContent, "file", image.FileName ?? "image.jpg");

            _logger.LogInformation(
                "[FaceRecognitionService] Đang gửi ảnh '{FileName}' ({Size} bytes) sang Python AI /enroll...",
                image.FileName, image.Length);

            // ── 3. POST sang Python AI ──────────────────────────────────────────
            var response = await _httpClient.PostAsync("/enroll", content);

            var responseBody = await response.Content.ReadAsStringAsync();

            // ── 4. Xử lý response ───────────────────────────────────────────────
            if (!response.IsSuccessStatusCode)
            {
                _logger.LogWarning(
                    "[FaceRecognitionService] Python AI trả về lỗi {StatusCode}: {Body}",
                    (int)response.StatusCode, responseBody);
                return null;
            }

            // ── 5. Parse JSON response để lấy mảng encoding ────────────────────
            using var jsonDoc = JsonDocument.Parse(responseBody);
            var root = jsonDoc.RootElement;

            if (!root.TryGetProperty("success", out var successProp) || !successProp.GetBoolean())
            {
                _logger.LogWarning("[FaceRecognitionService] Python AI báo không thành công: {Body}", responseBody);
                return null;
            }

            if (!root.TryGetProperty("encoding", out var encodingProp)
                || encodingProp.ValueKind != JsonValueKind.Array)
            {
                _logger.LogWarning("[FaceRecognitionService] Response thiếu trường 'encoding': {Body}", responseBody);
                return null;
            }

            // ── 6. Serialize mảng 128 số thành chuỗi JSON string để lưu DB ─────
            var encodingArray = encodingProp.EnumerateArray()
                .Select(e => e.GetDouble())
                .ToList();

            if (encodingArray.Count != 128)
            {
                _logger.LogWarning(
                    "[FaceRecognitionService] Encoding vector có {Count} chiều, cần 128.",
                    encodingArray.Count);
                return null;
            }

            var encodingJson = JsonSerializer.Serialize(encodingArray);

            _logger.LogInformation(
                "[FaceRecognitionService] Lấy face encoding thành công: vector 128 chiều từ '{FileName}'.",
                image.FileName);

            return encodingJson;
        }
        catch (HttpRequestException ex)
        {
            _logger.LogError(ex,
                "[FaceRecognitionService] Không thể kết nối đến Python AI. " +
                "Đảm bảo FastAPI đang chạy tại http://localhost:8000.");
            return null;
        }
        catch (TaskCanceledException ex)
        {
            _logger.LogError(ex,
                "[FaceRecognitionService] Request gọi Python AI bị timeout.");
            return null;
        }
        catch (JsonException ex)
        {
            _logger.LogError(ex,
                "[FaceRecognitionService] Lỗi parse JSON response từ Python AI.");
            return null;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex,
                "[FaceRecognitionService] Lỗi không xác định khi gọi Python AI.");
            return null;
        }
    }

    /// <inheritdoc />
    public async Task<List<FaceRecognitionResult>> RecognizeFacesAsync(
        IFormFile image,
        List<double[]> knownEncodings,
        float confidenceThreshold = 0.6f)
    {
        var result = new List<FaceRecognitionResult>();
        if (knownEncodings == null || knownEncodings.Count == 0)
        {
            _logger.LogWarning("[FaceRecognitionService] Danh sách knownEncodings trống.");
            return result;
        }

        try
        {
            // ── 1. Đọc file ảnh vào bộ nhớ tạm (MemoryStream) ─────────────────
            await using var memoryStream = new MemoryStream();
            await image.CopyToAsync(memoryStream);
            memoryStream.Position = 0;

            // ── 2. Build MultipartFormDataContent để gửi file lên Python ─────────
            using var content = new MultipartFormDataContent();
            var fileContent = new StreamContent(memoryStream);
            fileContent.Headers.ContentType = new MediaTypeHeaderValue(
                image.ContentType ?? "image/jpeg"
            );
            content.Add(fileContent, "file", image.FileName ?? "image.jpg");

            // ── 3. Định dạng known_encodings thành JSON string ────────────
            var knownList = knownEncodings.Select((enc, idx) => new
            {
                id = idx.ToString(),
                encoding = enc
            }).ToList();

            var knownEncodingsJson = JsonSerializer.Serialize(knownList);
            content.Add(new StringContent(knownEncodingsJson), "known_encodings");

            // Chuyển confidenceThreshold (0.0-1.0) sang tolerance của thư viện dlib (Python):
            // Trong dlib, distance (tolerance) thường dùng mức 0.6 là chuẩn. 
            // Nếu tolerance = 0.15 thì cực kỳ khắt khe (chỉ ảnh giống hệt mới nhận).
            // Ánh xạ: Confidence 1.0 -> Tolerance 0.4 (Rất khắt khe)
            //         Confidence 0.85 -> Tolerance 0.475 (Khắt khe)
            //         Confidence 0.5 -> Tolerance 0.65 (Lỏng)
            // Công thức: Tolerance = 0.9 - (Confidence * 0.5)
            var tolerance = Math.Round(0.9 - (confidenceThreshold * 0.5), 2);
            content.Add(new StringContent(tolerance.ToString("F2", System.Globalization.CultureInfo.InvariantCulture)), "tolerance");

            _logger.LogInformation(
                "[FaceRecognitionService] Gửi ảnh '{FileName}' ({Size} bytes), {Count} encodings và ngưỡng confidence={Threshold} (tolerance={Tolerance}) sang Python AI.",
                image.FileName, image.Length, knownEncodings.Count, confidenceThreshold, tolerance);

            // ── 4. POST sang Python AI ──────────────────────────────────────────
            var response = await _httpClient.PostAsync("/recognize", content);
            var responseBody = await response.Content.ReadAsStringAsync();

            if (!response.IsSuccessStatusCode)
            {
                _logger.LogWarning(
                    "[FaceRecognitionService] Python AI /recognize trả về lỗi {StatusCode}: {Body}",
                    (int)response.StatusCode, responseBody);
                return result;
            }

            // ── 5. Parse JSON response từ mảng "details" để lấy các kết quả khớp ──
            using var jsonDoc = JsonDocument.Parse(responseBody);
            var root = jsonDoc.RootElement;

            if (root.TryGetProperty("details", out var detailsProp) && detailsProp.ValueKind == JsonValueKind.Array)
            {
                foreach (var detail in detailsProp.EnumerateArray())
                {
                    var isMatched = detail.TryGetProperty("matched", out var matchedProp) && matchedProp.GetBoolean();
                    int index = -1;

                    if (isMatched)
                    {
                        if (detail.TryGetProperty("matched_id", out var matchedIdProp))
                        {
                            var idStr = matchedIdProp.GetString();
                            if (idStr != null)
                            {
                                int.TryParse(idStr, out index);
                            }
                        }
                    }

                    var distance = detail.TryGetProperty("distance", out var distProp)
                        ? distProp.GetDouble()
                        : 1.0;

                    // Parse location
                    var location = new FaceLocation();
                    if (detail.TryGetProperty("location", out var locProp))
                    {
                        location = new FaceLocation
                        {
                            Top = locProp.TryGetProperty("top", out var t) ? t.GetInt32() : 0,
                            Right = locProp.TryGetProperty("right", out var r) ? r.GetInt32() : 0,
                            Bottom = locProp.TryGetProperty("bottom", out var b) ? b.GetInt32() : 0,
                            Left = locProp.TryGetProperty("left", out var l) ? l.GetInt32() : 0,
                        };
                    }

                    result.Add(new FaceRecognitionResult
                    {
                        IsMatched = isMatched,
                        Index = index,
                        Distance = distance,
                        Location = location
                    });
                }
            }

            _logger.LogInformation(
                "[FaceRecognitionService] Nhận diện hoàn tất: Cấp {TotalFaces} khuôn mặt (Khớp {MatchedCount}/{TotalKnown}).",
                result.Count, result.Count(r => r.IsMatched), knownEncodings.Count);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "[FaceRecognitionService] Lỗi khi nhận diện khuôn mặt.");
        }

        return result;
    }
}
