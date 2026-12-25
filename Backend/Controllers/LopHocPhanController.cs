using Backend.DTOs;
using Backend.Services;
using Backend.Data;
using Backend.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using ClosedXML.Excel;

namespace Backend.Controllers;

/// <summary>
/// Controller quản lý các thao tác liên quan đến Lớp Học Phần.
/// Các truy vấn liên quan đến SinhVien được ủy quyền cho ISinhVienService.
/// </summary>
[Authorize]
[ApiController]
[Route("api/[controller]")]
[Produces("application/json")]
public class LopHocPhanController : ControllerBase
{
    private readonly ISinhVienService _sinhVienService;

    public LopHocPhanController(ISinhVienService sinhVienService)
    {
        _sinhVienService = sinhVienService;
    }

    /// <summary>
    /// GET: api/lophocphan/{id}
    /// Lấy thông tin chi tiết của một lớp học phần.
    /// </summary>
    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetLopHocPhanById(Guid id, [FromServices] ILopHocPhanService lopHocPhanService)
    {
        try
        {
            var result = await lopHocPhanService.GetByIdAsync(id);
            if (result == null) return NotFound(new { message = "Lớp học phần không tồn tại." });
            return Ok(new { message = "Lấy thông tin lớp học phần thành công.", data = result });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống khi lấy thông tin lớp học phần.", detail = ex.Message });
        }
    }

    /// <summary>
    /// GET: api/lophocphan/{id}/sinhvien
    /// Lấy danh sách sinh viên thuộc về lớp học phần chỉ định.
    /// Endpoint này phục vụ use case "xem danh sách lớp" từ góc nhìn LopHocPhan context.
    /// </summary>
    /// <param name="id">GUID của lớp học phần.</param>
    /// <returns>Danh sách SinhVienDto; 404 nếu lớp học phần không tồn tại.</returns>
    [HttpGet("{id:guid}/sinhvien")]
    public async Task<IActionResult> GetSinhVienByLopHocPhan(Guid id)
    {
        try
        {
            var sinhVienList = await _sinhVienService.GetByLopHocPhanAsync(id);
            var list = sinhVienList.ToList();

            return Ok(new
            {
                message = "Lấy danh sách sinh viên lớp học phần thành công.",
                lopHocPhanId = id,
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
                message = "Lỗi hệ thống khi lấy danh sách sinh viên lớp học phần.",
                detail = ex.Message
            });
        }
    }

    /// <summary>
    /// POST: api/lophocphan
    /// Tạo mới một Lớp Học Phần.
    /// Hàm này lấy ILopHocPhanService thông qua [FromServices] để không thay đổi constructor hiện tại.
    /// (Lưu ý: Service này cần được đăng ký trong Program.cs: builder.Services.AddScoped&lt;ILopHocPhanService, LopHocPhanService&gt;();)
    /// </summary>
    [HttpPost]
    public async Task<IActionResult> CreateLopHocPhan([FromBody] CreateLopHocPhanDto dto, [FromServices] ILopHocPhanService lopHocPhanService)
    {
        if (!ModelState.IsValid)
        {
            return BadRequest(ModelState);
        }

        try
        {
            var result = await lopHocPhanService.CreateLopHocPhanAsync(dto);
            return StatusCode(201, new
            {
                message = "Tạo lớp học phần thành công.",
                data = result
            });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                message = "Lỗi hệ thống khi tạo lớp học phần.",
                detail = ex.Message
            });
        }
    }

    /// <summary>
    /// GET: api/lophocphan/giangvien/{giangVienId}
    /// Lấy danh sách các lớp học phần do một giảng viên phụ trách.
    /// </summary>
    [HttpGet("giangvien/{giangVienId:guid}")]
    public async Task<IActionResult> GetLopHocPhanByGiangVien(Guid giangVienId, [FromServices] ILopHocPhanService lopHocPhanService)
    {
        try
        {
            var result = await lopHocPhanService.GetByGiangVienAsync(giangVienId);
            var list = result.ToList();
            return Ok(new
            {
                message = "Lấy danh sách lớp học phần của giảng viên thành công.",
                tongSoLop = list.Count,
                data = list
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                message = "Lỗi hệ thống khi lấy danh sách lớp học phần.",
                detail = ex.Message
            });
        }
    }

    /// <summary>
    /// POST: api/lophocphan/import-students
    /// Import danh sách sinh viên vào lớp học phần mới bằng file Excel (.xls, .xlsx).
    /// </summary>
    [HttpPost("import-students")]
    public async Task<IActionResult> ImportStudentsFromExcel(IFormFile file, [FromServices] ApplicationDbContext _context)
    {
        if (file == null || file.Length == 0) return BadRequest(new { message = "Vui lòng tải lên file Excel." });
        var extension = Path.GetExtension(file.FileName).ToLower();
        if (extension != ".xlsx" && extension != ".xls") return BadRequest(new { message = "Chỉ chấp nhận định dạng .xlsx hoặc .xls." });

        var teacherIdStr = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
        if (!Guid.TryParse(teacherIdStr, out Guid teacherId))
        {
            return Unauthorized(new { message = "Không xác định được giảng viên." });
        }

        try
        {
            using var stream = new MemoryStream();
            await file.CopyToAsync(stream);

            using var workbook = new XLWorkbook(stream);
            var worksheet = workbook.Worksheet(1);
            var rangeUsed = worksheet.RangeUsed();
            if (rangeUsed == null) return BadRequest(new { message = "File Excel không có dữ liệu hợp lệ." });

            // Quét 10 dòng đầu để tìm Mã Lớp và Tên Môn Học
            string maLopHeader = "";
            string tenMonHeader = "";
            for (int i = 1; i <= Math.Min(10, worksheet.LastRowUsed().RowNumber()); i++)
            {
                var rowText = worksheet.Row(i).Cell(1).GetString();
                if (string.IsNullOrEmpty(rowText)) rowText = worksheet.Row(i).Cell(2).GetString(); // Fallback sang cột 2 nếu cột 1 trống

                if (rowText.StartsWith("Lớp học phần:", StringComparison.OrdinalIgnoreCase))
                {
                    maLopHeader = rowText.Replace("Lớp học phần:", "").Trim();
                }
                else if (rowText.StartsWith("Học phần:", StringComparison.OrdinalIgnoreCase))
                {
                    var parts = rowText.Replace("Học phần:", "").Split('-');
                    tenMonHeader = parts[0].Trim();
                }
            }

            if (string.IsNullOrEmpty(maLopHeader) || string.IsNullOrEmpty(tenMonHeader))
            {
                return BadRequest(new { message = "Không tìm thấy Mã lớp hoặc Tên môn trong file Excel. Đảm bảo file đúng định dạng chuẩn." });
            }

            var hocKy = await _context.HocKies.FirstOrDefaultAsync(h => h.IsActive);
            if (hocKy == null)
            {
                return BadRequest(new { message = "Không có học kỳ nào đang hoạt động trong hệ thống để tạo lớp." });
            }

            // Tìm Lớp học phần đã được tạo từ tab Lịch học
            var targetClass = await _context.LopHocPhans
                .FirstOrDefaultAsync(l => l.MaLop == maLopHeader && l.GiangVienId == teacherId && l.HocKyId == hocKy.Id);

            if (targetClass == null)
            {
                // Tạo mới nếu chưa tồn tại
                targetClass = new LopHocPhan
                {
                    Id = Guid.NewGuid(),
                    TenMonHoc = tenMonHeader,
                    MaLop = maLopHeader,
                    GiangVienId = teacherId,
                    HocKyId = hocKy.Id,
                    PhongHoc = "", // Để trống vì file SV ko có
                    ThoiGianHoc = "Đang cập nhật",
                    IsActive = true
                };
                _context.LopHocPhans.Add(targetClass);
            }

            int maSVCol = -1, hoLotCol = -1, tenCol = -1;
            int studentHeaderRowNumber = 7; // Default skip if not found

            // Quét tối đa 20 dòng để tìm Header của danh sách sinh viên
            for (int i = 1; i <= Math.Min(20, worksheet.LastRowUsed().RowNumber()); i++)
            {
                var row = worksheet.Row(i);
                bool foundHeader = false;

                foreach (var cell in row.CellsUsed())
                {
                    var text = cell.GetString().ToLower().Trim();
                    int colIdx = cell.Address.ColumnNumber;

                    if (text.Contains("mã sv") || text.Contains("ma sv") || text.Contains("mã sinh viên") || text.Contains("masv")) { maSVCol = colIdx; foundHeader = true; }
                    else if (text.Contains("họ và tên lót") || text.Contains("ho va ten lot") || text.Contains("họ đệm") || text.Contains("họ tên") || text.Contains("ho ten")) { hoLotCol = colIdx; foundHeader = true; }
                    else if (text.Contains("tên") || text.Contains("ten") && !text.Contains("họ") && !text.Contains("môn")) tenCol = colIdx;
                }

                if (foundHeader && maSVCol != -1)
                {
                    studentHeaderRowNumber = i;
                    break;
                }
            }

            // Fallback nếu không tìm thấy (giữ tương thích định dạng cũ)
            if (maSVCol == -1) maSVCol = 4;
            if (hoLotCol == -1) hoLotCol = 2;
            // tenCol có thể giữ -1

            var rows = worksheet.RowsUsed().Where(r => r.RowNumber() > studentHeaderRowNumber);

            var incomingMaSVs = new HashSet<string>();
            var parsedRows = new List<(string MaSV, string HoTen, string TenLop)>();
            var newStudents = new List<SinhVien>();
            var studentClassLinks = new List<SinhVien_LopHocPhan>();

            foreach (var row in rows)
            {
                var maSV = row.Cell(maSVCol).GetString().Trim();

                // Dừng đọc nếu gặp dòng footer (tổng số, thống kê)
                var lowerMaSV = maSV.ToLower();
                if (lowerMaSV.Contains("tổng") || lowerMaSV.Contains("thống kê") || lowerMaSV.Contains("ghi chú")) break;

                // Tránh lấy nhầm dòng trống hoặc dòng rác
                if (string.IsNullOrEmpty(maSV) || maSV.Length < 4 || lowerMaSV.Contains("danh sách")) continue;

                var hoLot = row.Cell(hoLotCol).GetString().Trim();
                var ten = tenCol != -1 ? row.Cell(tenCol).GetString().Trim() : "";
                var hoTen = string.IsNullOrEmpty(ten) ? hoLot : $"{hoLot} {ten}".Trim();

                incomingMaSVs.Add(maSV);
                parsedRows.Add((maSV, hoTen, targetClass.TenMonHoc));
            }

            if (!incomingMaSVs.Any()) return BadRequest(new { message = "Không tìm thấy dữ liệu sinh viên hợp lệ từ cột Mã SV." });

            var existingStudentsList = await _context.SinhViens
                .Where(s => incomingMaSVs.Contains(s.MaSV))
                .ToListAsync();

            var existingStudentsDict = existingStudentsList.ToDictionary(s => s.MaSV, s => s);
            var addedInLoop = new HashSet<string>(); // to prevent duplicates in the same excel file

            foreach (var item in parsedRows)
            {
                if (!addedInLoop.Contains(item.MaSV))
                {
                    if (!existingStudentsDict.TryGetValue(item.MaSV, out var student))
                    {
                        student = new SinhVien
                        {
                            Id = Guid.NewGuid(),
                            MaSV = item.MaSV,
                            HoTen = item.HoTen,
                            Email = $"{item.MaSV.ToLower()}@hv.dainam.edu.vn",
                            PasswordHash = BCrypt.Net.BCrypt.HashPassword("Dainam@123"),
                            Role = "Student"
                        };
                        newStudents.Add(student);
                        existingStudentsDict[item.MaSV] = student;
                    }

                    studentClassLinks.Add(new SinhVien_LopHocPhan
                    {
                        LopHocPhanId = targetClass.Id,
                        SinhVienId = student.Id,
                        TrangThai = "Eligible",
                        TongSoBuoiVang = 0
                    });

                    addedInLoop.Add(item.MaSV);
                }
            }

            if (newStudents.Any()) await _context.SinhViens.AddRangeAsync(newStudents);

            // Xóa danh sách sinh viên cũ của lớp này trước khi ghi đè danh sách mới
            var oldLinks = await _context.SinhVien_LopHocPhans.Where(sl => sl.LopHocPhanId == targetClass.Id).ToListAsync();
            if (oldLinks.Any()) _context.SinhVien_LopHocPhans.RemoveRange(oldLinks);

            await _context.SinhVien_LopHocPhans.AddRangeAsync(studentClassLinks);

            // Execute a single save for all inserts
            await _context.SaveChangesAsync();

            return Ok(new { success = true, classId = targetClass.Id, message = $"Đã nhập thành công {addedInLoop.Count} sinh viên." });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                success = false,
                message = "Lỗi hệ thống khi import file Excel.",
                detail = ex.Message
            });
        }
    }

    /// <summary>
    /// POST: api/lophocphan/{id}/sync-students
    /// Đồng bộ danh sách sinh viên của lớp học phần hiện có bằng file Excel (.xls, .xlsx).
    /// </summary>
    [HttpPost("{id:guid}/sync-students")]
    public async Task<IActionResult> SyncStudentsFromExcel(Guid id, IFormFile file, [FromServices] ApplicationDbContext _context)
    {
        if (file == null || file.Length == 0) return BadRequest(new { message = "Vui lòng tải lên file Excel." });
        var extension = Path.GetExtension(file.FileName).ToLower();
        if (extension != ".xlsx" && extension != ".xls") return BadRequest(new { message = "Chỉ chấp nhận định dạng .xlsx hoặc .xls." });

        try
        {
            var lopHocPhan = await _context.LopHocPhans.FindAsync(id);
            if (lopHocPhan == null) return NotFound(new { message = "Không tìm thấy lớp học phần." });

            using var stream = new MemoryStream();
            await file.CopyToAsync(stream);

            using var workbook = new XLWorkbook(stream);
            var worksheet = workbook.Worksheet(1);
            var rangeUsed2 = worksheet.RangeUsed();
            if (rangeUsed2 == null) return BadRequest(new { message = "File Excel không có dữ liệu hợp lệ." });
            int maSVCol = -1, hoLotCol = -1, tenCol = -1;
            int studentHeaderRowNumber = 7; // Default skip if not found

            for (int i = 1; i <= Math.Min(20, worksheet.LastRowUsed().RowNumber()); i++)
            {
                var row = worksheet.Row(i);
                bool foundHeader = false;

                foreach (var cell in row.CellsUsed())
                {
                    var text = cell.GetString().ToLower().Trim();
                    int colIdx = cell.Address.ColumnNumber;

                    if (text.Contains("mã sv") || text.Contains("ma sv") || text.Contains("mã sinh viên") || text.Contains("masv")) { maSVCol = colIdx; foundHeader = true; }
                    else if (text.Contains("họ và tên lót") || text.Contains("ho va ten lot") || text.Contains("họ đệm") || text.Contains("họ tên") || text.Contains("ho ten")) { hoLotCol = colIdx; foundHeader = true; }
                    else if (text.Contains("tên") || text.Contains("ten") && !text.Contains("họ") && !text.Contains("môn")) tenCol = colIdx;
                }

                if (foundHeader && maSVCol != -1)
                {
                    studentHeaderRowNumber = i;
                    break;
                }
            }

            if (maSVCol == -1) maSVCol = 4;
            if (hoLotCol == -1) hoLotCol = 2;

            var rows = worksheet.RowsUsed().Where(r => r.RowNumber() > studentHeaderRowNumber);

            var incomingMaSVs = new HashSet<string>();
            var parsedRows = new List<(string MaSV, string HoTen)>();

            foreach (var row in rows)
            {
                var maSV = row.Cell(maSVCol).GetString().Trim();

                // Dừng đọc nếu gặp dòng footer (tổng số, thống kê)
                var lowerMaSV = maSV.ToLower();
                if (lowerMaSV.Contains("tổng") || lowerMaSV.Contains("thống kê") || lowerMaSV.Contains("ghi chú")) break;

                // Tránh lấy nhầm dòng trống hoặc dòng rác
                if (string.IsNullOrEmpty(maSV) || maSV.Length < 4 || lowerMaSV.Contains("danh sách")) continue;

                var hoLot = row.Cell(hoLotCol).GetString().Trim();
                var ten = tenCol != -1 ? row.Cell(tenCol).GetString().Trim() : "";
                var hoTen = string.IsNullOrEmpty(ten) ? hoLot : $"{hoLot} {ten}".Trim();

                incomingMaSVs.Add(maSV);
                parsedRows.Add((maSV, hoTen));
            }

            if (!incomingMaSVs.Any()) return BadRequest(new { message = "Không tìm thấy dữ liệu sinh viên trong file." });

            // 1. Lấy thông tin các sinh viên có trong DB tương ứng danh sách Excel
            var existingStudentsInDb = await _context.SinhViens
                .Where(s => incomingMaSVs.Contains(s.MaSV))
                .ToDictionaryAsync(s => s.MaSV, s => s);

            var newStudents = new List<SinhVien>();
            foreach (var item in parsedRows.DistinctBy(r => r.MaSV))
            {
                if (!existingStudentsInDb.ContainsKey(item.MaSV))
                {
                    var newStudent = new SinhVien
                    {
                        Id = Guid.NewGuid(),
                        MaSV = item.MaSV,
                        HoTen = item.HoTen,
                        Email = $"{item.MaSV.ToLower()}@hv.dainam.edu.vn",
                        PasswordHash = BCrypt.Net.BCrypt.HashPassword("Dainam@123"),
                        Role = "Student"
                    };
                    newStudents.Add(newStudent);
                    existingStudentsInDb[item.MaSV] = newStudent;
                }
            }
            if (newStudents.Any()) await _context.SinhViens.AddRangeAsync(newStudents);

            // 2. Lấy danh sách liên kết sinh viên hiện tại trong lớp
            var currentLinks = await _context.SinhVien_LopHocPhans
                .Include(sl => sl.SinhVien)
                .Where(sl => sl.LopHocPhanId == id)
                .ToListAsync();

            var currentMaSVs = currentLinks.Where(sl => sl.SinhVien != null).Select(sl => sl.SinhVien!.MaSV).ToHashSet();

            // 3. Thêm sinh viên mới vào lớp
            var newLinks = new List<SinhVien_LopHocPhan>();
            foreach (var incomingMaSV in incomingMaSVs)
            {
                if (!currentMaSVs.Contains(incomingMaSV))
                {
                    newLinks.Add(new SinhVien_LopHocPhan
                    {
                        LopHocPhanId = id,
                        SinhVienId = existingStudentsInDb[incomingMaSV].Id,
                        TrangThai = "Eligible",
                        TongSoBuoiVang = 0
                    });
                }
            }
            if (newLinks.Any()) await _context.SinhVien_LopHocPhans.AddRangeAsync(newLinks);

            // 4. Xóa những sinh viên không còn trong danh sách Excel
            var linksToRemove = currentLinks.Where(sl => sl.SinhVien != null && !incomingMaSVs.Contains(sl.SinhVien.MaSV)).ToList();
            if (linksToRemove.Any()) _context.SinhVien_LopHocPhans.RemoveRange(linksToRemove);

            await _context.SaveChangesAsync();

            return Ok(new
            {
                success = true,
                message = $"Đã đồng bộ thành công! Đã thêm {newLinks.Count} SV, xóa {linksToRemove.Count} SV."
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { success = false, message = "Lỗi khi đồng bộ danh sách", detail = ex.Message });
        }
    }

    /// <summary>
    /// GET: api/lophocphan/{classCode}/thong-ke-chuyen-can
    /// Lấy danh sách thống kê chuyên cần của toàn bộ sinh viên trong lớp học phần.
    /// </summary>
    [HttpGet("{classCode}/thong-ke-chuyen-can")]
    public async Task<IActionResult> GetThongKeChuyenCan(string classCode, [FromServices] ApplicationDbContext _context)
    {
        try
        {
            var isGuid = Guid.TryParse(classCode, out Guid guidId);
            var lopHocPhan = await _context.LopHocPhans
                .FirstOrDefaultAsync(l => (isGuid ? l.Id == guidId : l.MaLop == classCode) && l.IsActive);

            if (lopHocPhan == null)
            {
                return NotFound(new { message = $"Không tìm thấy lớp học phần với mã/Id: {classCode}" });
            }

            // Đếm tổng số phiên điểm danh đã kết thúc của lớp này
            var tongSoBuoi = await _context.LichSuDiemDanhs
                .Where(ls => ls.LopHocPhanId == lopHocPhan.Id && ls.TrangThai == "DaKetThuc")
                .CountAsync();

            // Lấy danh sách sinh viên thuộc lớp học phần kèm chi tiết điểm danh
            // Chỉ đếm các ChiTietDiemDanh nằm trong các phiên điểm danh "DaKetThuc"
            var danhSachThongKe = await _context.SinhVien_LopHocPhans
                .Where(sl => sl.LopHocPhanId == lopHocPhan.Id)
                .Select(sl => new
                {
                    sl.SinhVienId,
                    MaSV = sl.SinhVien!.MaSV,
                    HoTen = sl.SinhVien.HoTen,
                    SoBuoiCoMat = _context.ChiTietDiemDanhs
                        .Count(ct => ct.SinhVienId == sl.SinhVienId
                                  && ct.LichSuDiemDanh!.LopHocPhanId == lopHocPhan.Id
                                  && ct.LichSuDiemDanh.TrangThai == "DaKetThuc"
                                  && ct.TrangThai == "Present"),
                    SoBuoiVangMat = _context.ChiTietDiemDanhs
                        .Count(ct => ct.SinhVienId == sl.SinhVienId
                                  && ct.LichSuDiemDanh!.LopHocPhanId == lopHocPhan.Id
                                  && ct.LichSuDiemDanh.TrangThai == "DaKetThuc"
                                  && ct.TrangThai == "Absent")
                })
                .ToListAsync();

            // Tính toán tỷ lệ sau khi pull dữ liệu về memory
            var resultData = danhSachThongKe.Select(x => new
            {
                sinhVienId = x.SinhVienId,
                maSV = x.MaSV,
                hoTen = x.HoTen,
                soBuoiCoMat = x.SoBuoiCoMat,
                soBuoiVang = x.SoBuoiVangMat,
                tileChuyenCan = tongSoBuoi == 0 ? 100.0 : Math.Round((double)x.SoBuoiCoMat / tongSoBuoi * 100, 1)
            }).ToList();

            return Ok(new
            {
                totalSessions = tongSoBuoi,
                data = resultData
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                message = "Lỗi hệ thống khi thống kê chuyên cần.",
                detail = ex.Message
            });
        }
    }

    /// <summary>
    /// PUT: api/lophocphan/update-attendance
    /// Cập nhật chuyên cần thủ công cho sinh viên (thêm/bớt số buổi vắng).
    /// </summary>
    [HttpPut("update-attendance")]
    public async Task<IActionResult> UpdateAttendance([FromBody] UpdateAttendanceRequestDto request, [FromServices] ApplicationDbContext _context)
    {
        if (!ModelState.IsValid) return BadRequest(ModelState);

        try
        {
            var sinhVien = await _context.SinhViens.FirstOrDefaultAsync(s => s.MaSV == request.MaSV);
            if (sinhVien == null) return NotFound(new { message = "Không tìm thấy sinh viên." });

            // Tìm tất cả chi tiết điểm danh của sinh viên này trong lớp học phần
            var records = await _context.ChiTietDiemDanhs
                .Include(ct => ct.LichSuDiemDanh)
                .Where(ct => ct.SinhVienId == sinhVien.Id
                          && ct.LichSuDiemDanh!.LopHocPhanId == request.LopHocPhanId
                          && ct.LichSuDiemDanh.TrangThai == "DaKetThuc")
                .OrderByDescending(ct => ct.LichSuDiemDanh!.NgayDiemDanh)
                .ToListAsync();

            int currentAbsent = records.Count(r => r.TrangThai == "Absent");
            int diff = request.TongSoBuoiVang - currentAbsent;

            if (diff > 0)
            {
                // Tăng số buổi vắng => Đổi Present thành Absent
                var presentRecords = records.Where(r => r.TrangThai == "Present").Take(diff).ToList();
                foreach (var r in presentRecords) r.TrangThai = "Absent";
            }
            else if (diff < 0)
            {
                // Giảm số buổi vắng => Đổi Absent thành Present
                var absentRecords = records.Where(r => r.TrangThai == "Absent").Take(Math.Abs(diff)).ToList();
                foreach (var r in absentRecords) r.TrangThai = "Present";
            }

            await _context.SaveChangesAsync();

            return Ok(new { message = "Cập nhật chuyên cần thành công." });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống.", detail = ex.Message });
        }
    }

    /// <summary>
    /// PUT: api/lophocphan/{id}
    /// Cập nhật thông tin Lớp Học Phần.
    /// </summary>
    [HttpPut("{id:guid}")]
    public async Task<IActionResult> UpdateLopHocPhan(Guid id, [FromBody] UpdateLopHocPhanDto dto, [FromServices] ApplicationDbContext _context)
    {
        try
        {
            var lopHocPhan = await _context.LopHocPhans.FindAsync(id);
            if (lopHocPhan == null)
            {
                return NotFound(new { message = "Không tìm thấy lớp học phần." });
            }

            if (!string.IsNullOrEmpty(dto.TenLopHocPhan))
            {
                lopHocPhan.TenMonHoc = dto.TenLopHocPhan;
            }
            if (dto.PhongHoc != null)
            {
                lopHocPhan.PhongHoc = dto.PhongHoc;
            }

            _context.LopHocPhans.Update(lopHocPhan);
            await _context.SaveChangesAsync();

            return Ok(new { message = "Cập nhật lớp học phần thành công." });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống khi cập nhật lớp học phần.", detail = ex.Message });
        }
    }

    /// <summary>
    /// DELETE: api/lophocphan/{id}
    /// Xóa Lớp Học Phần và các liên kết với sinh viên.
    /// </summary>
    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> DeleteLopHocPhan(Guid id, [FromServices] ApplicationDbContext _context)
    {
        using var transaction = await _context.Database.BeginTransactionAsync();
        try
        {
            var lopHocPhan = await _context.LopHocPhans.FindAsync(id);
            if (lopHocPhan == null)
            {
                return NotFound(new { message = "Không tìm thấy lớp học phần." });
            }

            // Xóa các liên kết trong SinhVien_LopHocPhan
            var links = await _context.SinhVien_LopHocPhans.Where(sl => sl.LopHocPhanId == id).ToListAsync();
            _context.SinhVien_LopHocPhans.RemoveRange(links);

            // Xóa lớp học phần
            _context.LopHocPhans.Remove(lopHocPhan);

            await _context.SaveChangesAsync();
            await transaction.CommitAsync();

            return Ok(new { message = "Xóa lớp học phần thành công." });
        }
        catch (Exception ex)
        {
            await transaction.RollbackAsync();
            return StatusCode(500, new { message = "Lỗi hệ thống khi xóa lớp học phần.", detail = ex.Message });
        }
    }

    /// <summary>
    /// GET: api/lophocphan/{id}/export-attendance-report
    /// Xuất báo cáo điểm danh ra file Excel
    /// </summary>
    [HttpGet("{id:guid}/export-attendance-report")]
    public async Task<IActionResult> ExportAttendanceReport(Guid id, [FromServices] ApplicationDbContext _context)
    {
        try
        {
            var lopHocPhan = await _context.LopHocPhans.FindAsync(id);
            if (lopHocPhan == null)
            {
                return NotFound(new { message = "Lớp học phần không tồn tại." });
            }

            var dsSinhVien = await _context.SinhVien_LopHocPhans
                .Include(sl => sl.SinhVien)
                .Where(sl => sl.LopHocPhanId == id && sl.SinhVien != null)
                .Select(sl => sl.SinhVien)
                .OrderBy(sv => sv!.MaSV)
                .ToListAsync();

            var danhSachLichSu = await _context.LichSuDiemDanhs
                .Include(ls => ls.ChiTietDiemDanhs)
                .Where(ls => ls.LopHocPhanId == id)
                .OrderBy(ls => ls.NgayDiemDanh)
                .ToListAsync();

            using var workbook = new XLWorkbook();
            var worksheet = workbook.Worksheets.Add("BaoCaoDiemDanh");

            // Tạo Header
            worksheet.Cell(1, 1).Value = "STT";
            worksheet.Cell(1, 2).Value = "Mã Sinh Viên";
            worksheet.Cell(1, 3).Value = "Họ Tên";

            int colIndex = 4;
            foreach (var ls in danhSachLichSu)
            {
                worksheet.Cell(1, colIndex).Value = $"Ngày {ls.NgayDiemDanh:dd/MM}";
                colIndex++;
            }
            int totalColIndex = colIndex;
            worksheet.Cell(1, totalColIndex).Value = "Tổng số tiết vắng";

            // Style header
            var headerRange = worksheet.Range(1, 1, 1, totalColIndex);
            headerRange.Style.Font.Bold = true;
            headerRange.Style.Fill.BackgroundColor = XLColor.LightGray;
            headerRange.Style.Border.SetOutsideBorder(XLBorderStyleValues.Thin);
            headerRange.Style.Border.SetInsideBorder(XLBorderStyleValues.Thin);

            // Điền dữ liệu sinh viên
            int rowIndex = 2;
            foreach (var sv in dsSinhVien)
            {
                worksheet.Cell(rowIndex, 1).Value = rowIndex - 1;
                worksheet.Cell(rowIndex, 2).Value = sv!.MaSV;
                worksheet.Cell(rowIndex, 3).Value = sv.HoTen;

                int currentTotalVang = 0;
                int currentCol = 4;

                foreach (var ls in danhSachLichSu)
                {
                    var chiTiet = ls.ChiTietDiemDanhs.FirstOrDefault(ct => ct.SinhVienId == sv.Id);
                    if (chiTiet != null)
                    {
                        if (chiTiet.SoTietVang == 0)
                        {
                            worksheet.Cell(rowIndex, currentCol).Value = "x";
                            worksheet.Cell(rowIndex, currentCol).Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Center;
                        }
                        else
                        {
                            worksheet.Cell(rowIndex, currentCol).Value = chiTiet.SoTietVang;
                            worksheet.Cell(rowIndex, currentCol).Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Center;
                            worksheet.Cell(rowIndex, currentCol).Style.Font.FontColor = XLColor.Red;
                            currentTotalVang += chiTiet.SoTietVang;
                        }
                    }
                    else
                    {
                        // Nếu không có chi tiết điểm danh, coi như vắng (4 tiết)
                        worksheet.Cell(rowIndex, currentCol).Value = 4;
                        worksheet.Cell(rowIndex, currentCol).Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Center;
                        worksheet.Cell(rowIndex, currentCol).Style.Font.FontColor = XLColor.Red;
                        currentTotalVang += 4;
                    }
                    currentCol++;
                }

                worksheet.Cell(rowIndex, totalColIndex).Value = currentTotalVang;
                worksheet.Cell(rowIndex, totalColIndex).Style.Font.Bold = true;
                if (currentTotalVang > 0)
                {
                    worksheet.Cell(rowIndex, totalColIndex).Style.Font.FontColor = XLColor.Red;
                }

                rowIndex++;
            }

            // Style Data
            if (dsSinhVien.Count > 0)
            {
                var dataRange = worksheet.Range(2, 1, rowIndex - 1, totalColIndex);
                dataRange.Style.Border.SetOutsideBorder(XLBorderStyleValues.Thin);
                dataRange.Style.Border.SetInsideBorder(XLBorderStyleValues.Thin);
            }

            worksheet.Columns().AdjustToContents();

            using var stream = new MemoryStream();
            workbook.SaveAs(stream);
            var content = stream.ToArray();

            return File(
                content,
                "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                $"BaoCaoDiemDanh_{lopHocPhan.MaLop}.xlsx"
            );
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống khi xuất báo cáo.", detail = ex.Message });
        }
    }
}

public class UpdateLopHocPhanDto
{
    public string? TenLopHocPhan { get; set; }
    public string? PhongHoc { get; set; }
}
