using Backend.DTOs;
using Backend.Models;
using Backend.Repositories;
using ClosedXML.Excel; // ← Thư viện đọc Excel

namespace Backend.Services;

/// <summary>
/// Triển khai ISinhVienService. Chứa toàn bộ business logic cho Sinh viên:
/// - Validate dữ liệu nghiệp vụ (duplicate MaSV, Email)
/// - BCrypt hash mật khẩu trước khi lưu
/// - Map qua lại giữa Entity (SinhVien) và DTO (SinhVienDto)
/// - Gọi Python AI (IFaceRecognitionService) để lấy 128d face encoding khi có ảnh
/// </summary>
public class SinhVienService : ISinhVienService
{
    private readonly ISinhVienRepository _repository;
    private readonly IFaceRecognitionService _faceRecognitionService;
    private readonly ILogger<SinhVienService> _logger;

    public SinhVienService(
        ISinhVienRepository repository,
        IFaceRecognitionService faceRecognitionService,
        ILogger<SinhVienService> logger)
    {
        _repository = repository;
        _faceRecognitionService = faceRecognitionService;
        _logger = logger;
    }

    // =========================================================
    // READ OPERATIONS
    // =========================================================

    /// <inheritdoc />
    public async Task<SinhVienDto> GetByIdAsync(Guid id)
    {
        var sinhVien = await _repository.GetByIdAsync(id)
            ?? throw new KeyNotFoundException($"Không tìm thấy sinh viên với Id: {id}");

        return MapToDto(sinhVien);
    }

    /// <inheritdoc />
    public async Task<SinhVienDto> GetByMaSVAsync(string maSV)
    {
        var sinhVien = await _repository.GetByMaSVAsync(maSV)
            ?? throw new KeyNotFoundException($"Không tìm thấy sinh viên với MaSV: {maSV}");

        return MapToDto(sinhVien);
    }

    /// <inheritdoc />
    public async Task<IEnumerable<SinhVienDto>> GetAllAsync()
    {
        var sinhViens = await _repository.GetAllAsync();
        return sinhViens.Select(MapToDto);
    }

    /// <inheritdoc />
    public async Task<IEnumerable<SinhVienDto>> GetByLopHocPhanAsync(Guid lopHocPhanId)
    {
        // Validate: lớp học phần phải tồn tại
        var lopHocPhanExists = await _repository.LopHocPhanExistsAsync(lopHocPhanId);
        if (!lopHocPhanExists)
        {
            throw new KeyNotFoundException($"Không tìm thấy lớp học phần với Id: {lopHocPhanId}");
        }

        var sinhViens = await _repository.GetByLopHocPhanAsync(lopHocPhanId);
        return sinhViens.Select(MapToDto);
    }

    // =========================================================
    // WRITE OPERATIONS
    // =========================================================

    /// <inheritdoc />
    public async Task<SinhVienDto> CreateAsync(CreateSinhVienDto dto)
    {
        // Business Rule 1: MaSV phải duy nhất
        if (await _repository.ExistsByMaSVAsync(dto.MaSV))
        {
            throw new InvalidOperationException($"Mã sinh viên '{dto.MaSV}' đã tồn tại trong hệ thống.");
        }

        // Business Rule 2: Email phải duy nhất
        if (await _repository.ExistsByEmailAsync(dto.Email))
        {
            throw new InvalidOperationException($"Email '{dto.Email}' đã được đăng ký trong hệ thống.");
        }

        // Map DTO → Entity và hash password bằng BCrypt
        var sinhVien = new SinhVien
        {
            Id = Guid.NewGuid(),
            MaSV = dto.MaSV.Trim(),
            HoTen = dto.HoTen.Trim(),
            Email = dto.Email.Trim().ToLower(),
            PasswordHash = BCrypt.Net.BCrypt.HashPassword(dto.Password),
            Role = "Student",
            FaceEncodings = dto.FaceEncodings,
            CreatedAt = DateTime.UtcNow
        };

        await _repository.AddAsync(sinhVien);
        await _repository.SaveChangesAsync();

        return MapToDto(sinhVien);
    }

    /// <inheritdoc />
    public async Task<SinhVienDto> CreateWithImageAsync(CreateSinhVienRequest request)
    {
        // Business Rule 1: MaSV phải duy nhất
        if (await _repository.ExistsByMaSVAsync(request.MaSV))
        {
            throw new InvalidOperationException($"Mã sinh viên '{request.MaSV}' đã tồn tại trong hệ thống.");
        }

        // Business Rule 2: Email phải duy nhất
        if (await _repository.ExistsByEmailAsync(request.Email))
        {
            throw new InvalidOperationException($"Email '{request.Email}' đã được đăng ký trong hệ thống.");
        }

        // ── Gọi Python AI để lấy face encoding (nếu có ảnh) ────────────────
        string? faceEncodings = null;
        if (request.FaceImage != null && request.FaceImage.Length > 0)
        {
            _logger.LogInformation(
                "[SinhVienService] Sinh viên '{MaSV}' có ảnh khuôn mặt — đang gọi Python AI...",
                request.MaSV);

            faceEncodings = await _faceRecognitionService.GetFaceEncodingAsync(request.FaceImage);

            if (faceEncodings == null)
            {
                // AI không tìm thấy khuôn mặt hoặc lỗi kết nối → ghi log nhưng KHÔNG block việc tạo tài khoản
                _logger.LogWarning(
                    "[SinhVienService] Không lấy được face encoding cho '{MaSV}'. " +
                    "Sinh viên sẽ được tạo nhưng chưa có face data.",
                    request.MaSV);
            }
            else
            {
                _logger.LogInformation(
                    "[SinhVienService] Lưu face encoding thành công cho sinh viên '{MaSV}'.",
                    request.MaSV);
            }
        }

        // Map Request → Entity, hash password BCrypt, gán encoding từ AI
        var sinhVien = new SinhVien
        {
            Id = Guid.NewGuid(),
            MaSV = request.MaSV.Trim(),
            HoTen = request.HoTen.Trim(),
            Email = request.Email.Trim().ToLower(),
            PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.Password),
            Role = "Student",
            FaceEncodings = faceEncodings,  // Chuỗi JSON 128d từ Python AI
            CreatedAt = DateTime.UtcNow
        };

        await _repository.AddAsync(sinhVien);
        await _repository.SaveChangesAsync();

        return MapToDto(sinhVien);
    }

    /// <inheritdoc />
    public async Task<SinhVienDto> UpdateAsync(Guid id, UpdateSinhVienDto dto)
    {
        // Validate: sinh viên phải tồn tại
        var sinhVien = await _repository.GetByIdAsync(id)
            ?? throw new KeyNotFoundException($"Không tìm thấy sinh viên với Id: {id}");

        // Business Rule: Email mới không được trùng với sinh viên khác
        if (await _repository.ExistsByEmailAsync(dto.Email.Trim().ToLower(), excludeId: id))
        {
            throw new InvalidOperationException($"Email '{dto.Email}' đã được đăng ký bởi một sinh viên khác.");
        }

        // Cập nhật các trường được phép thay đổi
        sinhVien.HoTen = dto.HoTen.Trim();
        sinhVien.Email = dto.Email.Trim().ToLower();
        sinhVien.FaceEncodings = dto.FaceEncodings;

        // Chỉ hash và cập nhật password nếu client có gửi password mới
        if (!string.IsNullOrWhiteSpace(dto.NewPassword))
        {
            sinhVien.PasswordHash = BCrypt.Net.BCrypt.HashPassword(dto.NewPassword);
        }

        _repository.Update(sinhVien);
        await _repository.SaveChangesAsync();

        return MapToDto(sinhVien);
    }

    /// <inheritdoc />
    public async Task<SinhVienDto> UpdateWithImageAsync(Guid id, UpdateSinhVienRequest request)
    {
        // Validate: sinh viên phải tồn tại
        var sinhVien = await _repository.GetByIdAsync(id)
            ?? throw new KeyNotFoundException($"Không tìm thấy sinh viên với Id: {id}");

        // Business Rule: Email mới không được trùng với sinh viên khác
        if (await _repository.ExistsByEmailAsync(request.Email.Trim().ToLower(), excludeId: id))
        {
            throw new InvalidOperationException($"Email '{request.Email}' đã được đăng ký bởi một sinh viên khác.");
        }

        // ── Gọi Python AI để lấy face encoding mới (nếu có ảnh) ────────────────
        if (request.FaceImage != null && request.FaceImage.Length > 0)
        {
            _logger.LogInformation(
                "[SinhVienService] Sinh viên '{MaSV}' cập nhật ảnh khuôn mặt — đang gọi Python AI...",
                sinhVien.MaSV);

            var faceEncodings = await _faceRecognitionService.GetFaceEncodingAsync(request.FaceImage);

            if (faceEncodings == null)
            {
                _logger.LogWarning(
                    "[SinhVienService] Không lấy được face encoding mới cho '{MaSV}'. Giữ nguyên encoding cũ.",
                    sinhVien.MaSV);
            }
            else
            {
                _logger.LogInformation(
                    "[SinhVienService] Cập nhật face encoding thành công cho sinh viên '{MaSV}'.",
                    sinhVien.MaSV);
                sinhVien.FaceEncodings = faceEncodings; // Chỉ đè khi AI trả về kết quả hợp lệ
            }
        }

        // Cập nhật các trường thông tin cơ bản
        sinhVien.HoTen = request.HoTen.Trim();
        sinhVien.Email = request.Email.Trim().ToLower();

        // Chỉ hash và cập nhật password nếu client có gửi password mới
        if (!string.IsNullOrWhiteSpace(request.NewPassword))
        {
            sinhVien.PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.NewPassword);
        }

        _repository.Update(sinhVien);
        await _repository.SaveChangesAsync();

        return MapToDto(sinhVien);
    }

    /// <inheritdoc />
    public async Task DeleteAsync(Guid id)
    {
        var sinhVien = await _repository.GetByIdAsync(id)
            ?? throw new KeyNotFoundException($"Không tìm thấy sinh viên với Id: {id}");

        _repository.Delete(sinhVien);
        await _repository.SaveChangesAsync();
    }

    // =========================================================
    // PRIVATE HELPER — Entity → DTO Mapping
    // =========================================================

    /// <summary>
    /// Map một SinhVien entity sang SinhVienDto (read-only, không expose PasswordHash).
    /// </summary>
    private static SinhVienDto MapToDto(SinhVien entity) => new()
    {
        Id = entity.Id,
        MaSV = entity.MaSV,
        HoTen = entity.HoTen,
        Email = entity.Email,
        FaceEncodings = entity.FaceEncodings,
        CreatedAt = entity.CreatedAt
    };

    // =========================================================
    // IMPORT FROM EXCEL
    // =========================================================

    /// <inheritdoc />
    public async Task<ImportExcelResultDto> ImportFromExcelAsync(IFormFile excelFile)
    {
        var result = new ImportExcelResultDto();

        // ── 1. Đọc file Excel từ IFormFile vào MemoryStream ──────────────────
        await using var stream = new MemoryStream();
        await excelFile.CopyToAsync(stream);
        stream.Position = 0;

        using var workbook = new XLWorkbook(stream);
        var worksheet = workbook.Worksheets.First(); // Lấy sheet đầu tiên

        // ── 2. Xác định phạm vi dữ liệu (bỏ qua dòng 1 là tiêu đề) ─────────
        var rows = worksheet.RowsUsed().Skip(1).ToList(); // Skip header row
        result.TotalRows = rows.Count;

        var toAdd = new List<SinhVien>();

        // ── 3. Duyệt từng dòng và validate ──────────────────────────────────
        foreach (var row in rows)
        {
            var maSV   = row.Cell(1).GetString().Trim();
            var hoTen  = row.Cell(2).GetString().Trim();
            var email  = row.Cell(3).GetString().Trim().ToLower();

            // Bỏ qua dòng trống
            if (string.IsNullOrWhiteSpace(maSV) || string.IsNullOrWhiteSpace(hoTen) || string.IsNullOrWhiteSpace(email))
            {
                result.SkippedCount++;
                result.SkippedReasons.Add($"Dòng {row.RowNumber()}: Bỏ qua do thiếu MaSV, HoTen hoặc Email.");
                continue;
            }

            // Bỏ qua nếu MaSV đã tồn tại
            if (await _repository.ExistsByMaSVAsync(maSV))
            {
                result.SkippedCount++;
                result.SkippedReasons.Add($"Dòng {row.RowNumber()} ('{maSV}'): Đã tồn tại MaSV trong hệ thống.");
                continue;
            }

            // Bỏ qua nếu Email đã tồn tại
            if (await _repository.ExistsByEmailAsync(email))
            {
                result.SkippedCount++;
                result.SkippedReasons.Add($"Dòng {row.RowNumber()} ('{maSV}'): Email '{email}' đã được đăng ký.");
                continue;
            }

            // Tạo entity mới: password mặc định = MaSV, FaceEncodings = null
            toAdd.Add(new SinhVien
            {
                Id           = Guid.NewGuid(),
                MaSV         = maSV,
                HoTen        = hoTen,
                Email        = email,
                PasswordHash = BCrypt.Net.BCrypt.HashPassword(maSV),
                Role         = "Student",
                FaceEncodings = null,
                CreatedAt    = DateTime.UtcNow
            });
        }

        // ── 4. Lưu hàng loạt vào CSDL ──────────────────────────────────────
        foreach (var sv in toAdd)
        {
            await _repository.AddAsync(sv);
        }

        if (toAdd.Count > 0)
        {
            await _repository.SaveChangesAsync();
        }

        result.ImportedCount = toAdd.Count;

        _logger.LogInformation(
            "[SinhVienService] Import Excel hoàn tất: {Imported}/{Total} sinh viên được thêm, {Skipped} bị bỏ qua.",
            result.ImportedCount, result.TotalRows, result.SkippedCount);

        return result;
    }

    /// <inheritdoc />
    public async Task<bool> UploadFaceByMaSVAsync(string maSV, Guid classId, IFormFile image)
    {
        var sinhVien = await _repository.GetByMaSVAsync(maSV.Trim());
        if (sinhVien == null)
        {
            throw new KeyNotFoundException($"Không tìm thấy sinh viên có mã '{maSV}'.");
        }

        var lopHocPhanExists = await _repository.LopHocPhanExistsAsync(classId);
        if (!lopHocPhanExists)
        {
            throw new KeyNotFoundException("Lớp học phần không tồn tại.");
        }

        var sinhViensInClass = await _repository.GetByLopHocPhanAsync(classId);
        if (!sinhViensInClass.Any(s => s.Id == sinhVien.Id))
        {
            throw new KeyNotFoundException($"Sinh viên '{maSV}' không có trong danh sách của lớp học phần này.");
        }

        if (image == null || image.Length == 0)
        {
            throw new InvalidOperationException("Vui lòng tải lên ảnh hợp lệ.");
        }

        _logger.LogInformation("[SinhVienService] Bắt đầu trích xuất khuôn mặt cho sinh viên '{MaSV}' qua QR...", maSV);
        
        var faceEncodings = await _faceRecognitionService.GetFaceEncodingAsync(image);

        if (string.IsNullOrEmpty(faceEncodings))
        {
            throw new InvalidOperationException("Không nhận diện được khuôn mặt hoặc ảnh quá mờ, vui lòng chụp lại");
        }

        sinhVien.FaceEncodings = faceEncodings;
        _repository.Update(sinhVien);
        await _repository.SaveChangesAsync();

        _logger.LogInformation("[SinhVienService] Đã cập nhật khuôn mặt thành công cho sinh viên '{MaSV}'.", maSV);

        return true;
    }
}
