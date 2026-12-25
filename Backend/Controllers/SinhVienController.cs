using Backend.DTOs;
using Backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Caching.Memory;

namespace Backend.Controllers;

/// <summary>
/// Controller quản lý CRUD cho thực thể Sinh viên.
/// Tất cả logic nghiệp vụ được ủy quyền cho ISinhVienService.
/// </summary>
[Authorize]
[ApiController]
[Route("api/[controller]")]
[Produces("application/json")]
public class SinhVienController : ControllerBase
{
    private readonly ISinhVienService _sinhVienService;
    private readonly IMemoryCache _cache;

    public SinhVienController(ISinhVienService sinhVienService, IMemoryCache cache)
    {
        _sinhVienService = sinhVienService;
        _cache = cache;
    }

    // =========================================================
    // GET api/sinhvien
    // =========================================================

    /// <summary>
    /// Lấy toàn bộ danh sách sinh viên trong hệ thống.
    /// </summary>
    /// <returns>Danh sách SinhVienDto, sắp xếp theo MaSV.</returns>
    [HttpGet]
    public async Task<IActionResult> GetAll()
    {
        try
        {
            var result = await _sinhVienService.GetAllAsync();
            var list = result.ToList();

            return Ok(new
            {
                message = "Lấy danh sách sinh viên thành công.",
                tongSoSinhVien = list.Count,
                data = list
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                message = "Lỗi hệ thống khi lấy danh sách sinh viên.",
                detail = ex.Message
            });
        }
    }

    // =========================================================
    // GET api/sinhvien/{id}
    // =========================================================

    /// <summary>
    /// Lấy thông tin chi tiết một sinh viên theo Id.
    /// </summary>
    /// <param name="id">GUID định danh sinh viên.</param>
    /// <returns>SinhVienDto nếu tìm thấy; 404 nếu không có.</returns>
    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetById(Guid id)
    {
        try
        {
            var result = await _sinhVienService.GetByIdAsync(id);
            return Ok(new
            {
                message = "Lấy thông tin sinh viên thành công.",
                data = result
            });
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                message = "Lỗi hệ thống khi lấy thông tin sinh viên.",
                detail = ex.Message
            });
        }
    }

    /// <summary>
    /// Lấy thông tin chi tiết một sinh viên theo MaSV.
    /// </summary>
    [HttpGet("masv/{maSV}")]
    public async Task<IActionResult> GetByMaSV(string maSV)
    {
        try
        {
            var result = await _sinhVienService.GetByMaSVAsync(maSV);
            return Ok(new
            {
                message = "Lấy thông tin sinh viên thành công.",
                data = result
            });
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                message = "Lỗi hệ thống khi lấy thông tin sinh viên.",
                detail = ex.Message
            });
        }
    }

    // =========================================================
    // GET api/sinhvien/lophocphan/{lopHocPhanId}
    // =========================================================

    /// <summary>
    /// Lấy danh sách sinh viên thuộc một lớp học phần cụ thể.
    /// </summary>
    /// <param name="lopHocPhanId">GUID của lớp học phần.</param>
    /// <returns>Danh sách SinhVienDto; 404 nếu lớp học phần không tồn tại.</returns>
    [HttpGet("lophocphan/{lopHocPhanId:guid}")]
    public async Task<IActionResult> GetByLopHocPhan(Guid lopHocPhanId)
    {
        try
        {
            var result = await _sinhVienService.GetByLopHocPhanAsync(lopHocPhanId);
            var list = result.ToList();

            return Ok(new
            {
                message = "Lấy danh sách sinh viên theo lớp học phần thành công.",
                lopHocPhanId,
                tongSoSinhVien = list.Count,
                data = list
            });
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                message = "Lỗi hệ thống khi lấy danh sách sinh viên theo lớp học phần.",
                detail = ex.Message
            });
        }
    }

    // =========================================================
    // POST api/sinhvien
    // =========================================================

    /// <summary>
    /// Tạo mới một sinh viên bằng JSON body (không kèm ảnh).
    /// Mật khẩu sẽ được BCrypt hash tự động.
    /// </summary>
    /// <param name="dto">Thông tin sinh viên cần tạo (CreateSinhVienDto) — JSON body.</param>
    /// <returns>201 Created với SinhVienDto; 409 nếu MaSV/Email đã tồn tại.</returns>
    [HttpPost]
    public async Task<IActionResult> Create([FromBody] CreateSinhVienDto dto)
    {
        if (!ModelState.IsValid)
        {
            return BadRequest(ModelState);
        }

        try
        {
            var result = await _sinhVienService.CreateAsync(dto);

            return CreatedAtAction(
                nameof(GetById),
                new { id = result.Id },
                new
                {
                    message = $"Tạo sinh viên '{result.HoTen}' thành công.",
                    data = result
                }
            );
        }
        catch (InvalidOperationException ex)
        {
            return Conflict(new { message = ex.Message });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                message = "Lỗi hệ thống khi tạo sinh viên.",
                detail = ex.Message
            });
        }
    }

    // =========================================================
    // POST api/sinhvien/enroll  (multipart/form-data + ảnh khuôn mặt)
    // =========================================================

    /// <summary>
    /// Tạo mới sinh viên kèm upload ảnh khuôn mặt (multipart/form-data).
    /// Service tự động gọi Python AI để trích xuất 128d face encoding và lưu vào DB.
    /// Nếu AI không nhận diện được khuôn mặt, sinh viên vẫn được tạo (chưa có face data).
    /// </summary>
    /// <param name="request">Form data gồm: MaSV, HoTen, Email, Password, FaceImage (tùy chọn).</param>
    /// <returns>201 Created với SinhVienDto (có FaceEncodings nếu AI thành công); 409 nếu duplicate.</returns>
    [HttpPost("enroll")]
    [Consumes("multipart/form-data")]
    public async Task<IActionResult> CreateWithEnroll([FromForm] CreateSinhVienRequest request)
    {
        if (!ModelState.IsValid)
        {
            return BadRequest(ModelState);
        }

        try
        {
            var result = await _sinhVienService.CreateWithImageAsync(request);

            return CreatedAtAction(
                nameof(GetById),
                new { id = result.Id },
                new
                {
                    message = $"Tạo sinh viên '{result.HoTen}' thành công.",
                    faceEncodingStatus = result.FaceEncodings != null
                        ? "Đã lưu face encoding từ Python AI ✓"
                        : "Chưa có face encoding (không truyền ảnh hoặc AI không tìm thấy khuôn mặt)",
                    data = result
                }
            );
        }
        catch (InvalidOperationException ex)
        {
            // 409 Conflict: MaSV hoặc Email đã tồn tại
            return Conflict(new { message = ex.Message });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                message = "Lỗi hệ thống khi tạo sinh viên kèm ảnh.",
                detail = ex.Message
            });
        }
    }


    // =========================================================
    // PUT api/sinhvien/{id}
    // =========================================================

    /// <summary>
    /// Cập nhật thông tin sinh viên (HoTen, Email, FaceEncodings, NewPassword tùy chọn).
    /// MaSV không thể thay đổi qua endpoint này.
    /// </summary>
    /// <param name="id">GUID sinh viên cần cập nhật.</param>
    /// <param name="dto">Thông tin cần cập nhật (UpdateSinhVienDto).</param>
    /// <returns>200 OK với SinhVienDto đã cập nhật; 404 nếu không tìm thấy; 409 nếu Email trùng.</returns>
    [HttpPut("{id:guid}")]
    public async Task<IActionResult> Update(Guid id, [FromBody] UpdateSinhVienDto dto)
    {
        if (!ModelState.IsValid)
        {
            return BadRequest(ModelState);
        }

        try
        {
            var result = await _sinhVienService.UpdateAsync(id, dto);
            return Ok(new
            {
                message = $"Cập nhật thông tin sinh viên '{result.HoTen}' thành công.",
                data = result
            });
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (InvalidOperationException ex)
        {
            // 409 Conflict: Email đã thuộc sinh viên khác
            return Conflict(new { message = ex.Message });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                message = "Lỗi hệ thống khi cập nhật thông tin sinh viên.",
                detail = ex.Message
            });
        }
    }

    // =========================================================
    // DELETE api/sinhvien/{id}
    // =========================================================

    /// <summary>
    /// Xóa một sinh viên theo Id. Dữ liệu liên quan (ChiTietDiemDanh, DonXinNghi) sẽ bị xóa theo cascade.
    /// </summary>
    /// <param name="id">GUID sinh viên cần xóa.</param>
    /// <returns>200 OK nếu xóa thành công; 404 nếu không tìm thấy.</returns>
    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id)
    {
        try
        {
            await _sinhVienService.DeleteAsync(id);
            return Ok(new { message = $"Đã xóa sinh viên với Id '{id}' thành công." });
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                message = "Lỗi hệ thống khi xóa sinh viên.",
                detail = ex.Message
            });
        }
    }
    // =========================================================
    // PUT api/sinhvien/{id}/enroll (multipart/form-data + ảnh)
    // =========================================================

    /// <summary>
    /// Cập nhật thông tin sinh viên kèm upload ảnh khuôn mặt mới (multipart/form-data).
    /// Service tự động gọi Python AI để trích xuất 128d face encoding mới và lưu đè vào DB.
    /// Nếu không truyền ảnh, sẽ giữ nguyên encoding cũ.
    /// </summary>
    /// <param name="id">GUID sinh viên cần cập nhật.</param>
    /// <param name="request">Form data gồm: HoTen, Email, NewPassword (tùy chọn), FaceImage (tùy chọn).</param>
    /// <returns>200 OK với SinhVienDto; 404 nếu không tìm thấy; 409 nếu Email trùng.</returns>
    [HttpPut("{id:guid}/enroll")]
    [Consumes("multipart/form-data")]
    public async Task<IActionResult> UpdateWithEnroll(Guid id, [FromForm] UpdateSinhVienRequest request)
    {
        if (!ModelState.IsValid)
        {
            return BadRequest(ModelState);
        }

        try
        {
            var result = await _sinhVienService.UpdateWithImageAsync(id, request);
            return Ok(new
            {
                message = $"Cập nhật thông tin sinh viên '{result.HoTen}' thành công.",
                faceEncodingStatus = request.FaceImage != null
                    ? "Đã gọi Python AI để cập nhật ảnh mới."
                    : "Không có ảnh mới, giữ nguyên face data cũ.",
                data = result
            });
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (InvalidOperationException ex)
        {
            // 409 Conflict: Email đã thuộc sinh viên khác
            return Conflict(new { message = ex.Message });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                message = "Lỗi hệ thống khi cập nhật sinh viên kèm ảnh.",
                detail = ex.Message
            });
        }
    }

    // =========================================================
    // POST api/sinhvien/import-excel
    // =========================================================

    /// <summary>
    /// Nhập danh sách sinh viên hàng loạt từ file Excel (.xlsx).
    /// Cấu trúc file: Cột A = MaSV | Cột B = HoTen | Cột C = Email. Dòng 1 là tiêu đề.
    /// Mỗi sinh viên được tạo với mật khẩu mặc định = MaSV. FaceEncodings = null.
    /// Sinh viên đã tồn tại (trùng MaSV hoặc Email) sẽ tự động bị bỏ qua.
    /// </summary>
    /// <param name="excelFile">File .xlsx được upload (multipart/form-data).</param>
    /// <returns>200 OK kèm thống kê: số sinh viên đã thêm, số bị bỏ qua, và lý do.</returns>
    [HttpPost("import-excel")]
    [Consumes("multipart/form-data")]
    public async Task<IActionResult> ImportFromExcel(IFormFile excelFile)
    {
        if (excelFile == null || excelFile.Length == 0)
        {
            return BadRequest(new { message = "Vui lòng cung cấp file Excel (.xlsx)." });
        }

        var extension = Path.GetExtension(excelFile.FileName).ToLower();
        if (extension != ".xlsx")
        {
            return BadRequest(new { message = "Chỉ hỗ trợ file định dạng .xlsx (Excel 2007 trở lên)." });
        }

        try
        {
            var result = await _sinhVienService.ImportFromExcelAsync(excelFile);
            return Ok(new
            {
                message = $"Import hoàn tất. Đã thêm {result.ImportedCount}/{result.TotalRows} sinh viên.",
                totalRows = result.TotalRows,
                importedCount = result.ImportedCount,
                skippedCount = result.SkippedCount,
                skippedReasons = result.SkippedReasons
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                message = "Lỗi hệ thống khi đọc file Excel hoặc lưu dữ liệu.",
                detail = ex.Message
            });
        }
    }

    // =========================================================
    // POST api/sinhvien/upload-face
    // =========================================================

    /// <summary>
    /// API công khai cho sinh viên tự upload ảnh khuôn mặt qua mã QR.
    /// Cho phép truy cập không cần token (AllowAnonymous).
    /// </summary>
    [AllowAnonymous]
    [HttpPost("upload-face")]
    [Consumes("multipart/form-data")]
    public async Task<IActionResult> UploadFace([FromForm] string maSV, [FromForm] string classId, [FromForm] string token, IFormFile image)
    {
        if (string.IsNullOrWhiteSpace(token))
        {
            return StatusCode(403, new { message = "Mã QR không hợp lệ hoặc đã hết hạn. Vui lòng xin mã mới từ giảng viên." });
        }

        var cacheKey = $"qr_token_{classId}";
        if (!_cache.TryGetValue(cacheKey, out string? cachedToken) || cachedToken != token)
        {
            return StatusCode(403, new { message = "Mã QR đã hết hạn, vui lòng xin mã mới." });
        }

        if (string.IsNullOrWhiteSpace(maSV) || string.IsNullOrWhiteSpace(classId))
        {
            return BadRequest(new { message = "Vui lòng cung cấp mã sinh viên và ID lớp học." });
        }

        if (!Guid.TryParse(classId, out Guid classGuid))
        {
            return BadRequest(new { message = "ID lớp học không hợp lệ." });
        }

        try
        {
            await _sinhVienService.UploadFaceByMaSVAsync(maSV, classGuid, image);
            return Ok(new { message = "Tải lên khuôn mặt thành công." });
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                message = "Lỗi hệ thống khi tải lên ảnh khuôn mặt.",
                detail = ex.Message
            });
        }
    }
}
