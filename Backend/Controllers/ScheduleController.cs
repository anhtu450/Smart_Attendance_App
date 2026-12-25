using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Backend.Data;
using Backend.DTOs;
using Backend.Helpers;
using Backend.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using ClosedXML.Excel;

namespace Backend.Controllers;

[Authorize]
[ApiController]
[Route("api/schedules")]
public class ScheduleController : ControllerBase
{
    private readonly ApplicationDbContext _context;

    public ScheduleController(ApplicationDbContext context)
    {
        _context = context;
    }

    /// <summary>
    /// GET: api/schedules/giangvien/{id}/week
    /// Lấy danh sách lịch học của giảng viên trong tuần hiện tại
    /// </summary>
    [HttpGet("giangvien/{id:guid}/week")]
    public async Task<IActionResult> GetTeacherScheduleForCurrentWeek(Guid id)
    {
        try
        {
            var classes = await _context.LopHocPhans
                .Where(l => l.GiangVienId == id && l.IsActive)
                .ToListAsync();

            var result = new List<ScheduleResponseDto>();
            
            foreach (var c in classes)
            {
                var parsedList = ScheduleHelper.ParseSchedule(c.ThoiGianHoc);
                if (parsedList.Any())
                {
                    // Lấy số lượng đơn xin nghỉ đang chờ duyệt của lớp học phần này
                    var pendingCount = await _context.DonXinNghis
                        .Where(d => d.LopHocPhanId == c.Id && d.TrangThaiDuyet == "ChoDuyet")
                        .CountAsync();

                    foreach (var parsed in parsedList)
                    {
                        bool isAttendanceTaken = false;
                        if (DateTime.TryParseExact(parsed.Date, "yyyy-MM-dd", null, System.Globalization.DateTimeStyles.None, out var targetDate))
                        {
                            isAttendanceTaken = await _context.LichSuDiemDanhs
                                .AnyAsync(ls => ls.LopHocPhanId == c.Id && ls.NgayDiemDanh.Date == targetDate.Date && ls.TrangThai == "DaChot");
                        }

                        result.Add(new ScheduleResponseDto
                        {
                            CourseId = c.Id,
                            CourseCode = c.MaLop,
                            ClassName = string.IsNullOrEmpty(c.TenLop) ? c.MaLop : c.TenLop,
                            DayOfWeek = parsed.DayOfWeek,
                            Date = parsed.Date,
                            CourseName = c.TenMonHoc,
                            StartTime = parsed.StartTime,
                            EndTime = parsed.EndTime,
                            Room = c.PhongHoc,
                            PendingLeaveCount = pendingCount,
                            IsAttendanceTaken = isAttendanceTaken
                        });
                    }
                }
            }
            
            // Sắp xếp theo ngày trong tuần và giờ bắt đầu
            var sortedResult = result
                .OrderBy(r => r.DayOfWeek)
                .ThenBy(r => r.StartTime)
                .ToList();

            return Ok(sortedResult);
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống khi lấy lịch học.", detail = ex.Message });
        }
    }

    /// <summary>
    /// POST: api/schedules/import-excel
    /// Import lịch học (LopHocPhan) từ file Excel
    /// </summary>
    [HttpPost("import-excel")]
    public async Task<IActionResult> ImportScheduleExcel(IFormFile file)
    {
        if (file == null || file.Length == 0)
            return BadRequest(new { message = "Vui lòng chọn file Excel." });

        try
        {
            // Lấy ID Giảng Viên từ JWT Token
            var userIdClaim = User.Claims.FirstOrDefault(c => c.Type == "id" || c.Type == System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
            if (string.IsNullOrEmpty(userIdClaim) || !Guid.TryParse(userIdClaim, out var giangVienId))
            {
                return Unauthorized(new { message = "Không xác định được danh tính giảng viên." });
            }

            // Tìm học kỳ đang Active
            var currentHocKy = await _context.HocKies.FirstOrDefaultAsync(h => h.IsActive);
            if (currentHocKy == null)
            {
                currentHocKy = await _context.HocKies.FirstOrDefaultAsync();
                if (currentHocKy == null) return BadRequest(new { message = "Chưa có học kỳ nào trong hệ thống." });
            }

            var importedClasses = new List<LopHocPhan>();
            int count = 0;
            int updatedCount = 0;

            using (var stream = new System.IO.MemoryStream())
            {
                await file.CopyToAsync(stream);
                using (var workbook = new XLWorkbook(stream))
                {
                    var worksheet = workbook.Worksheets.FirstOrDefault();
                    if (worksheet == null) return BadRequest(new { message = "File Excel không có dữ liệu." });

                    var rangeUsed = worksheet.RangeUsed();
                    if (rangeUsed == null) return BadRequest(new { message = "File Excel trống." });

                    int maLopCol = -1, tenMonCol = -1, phongHocCol = -1, thoiGianCol = -1;
                    int thuCol = -1, caCol = -1, tenLopCol = -1;
                    int headerRowNumber = 1;

                    // Quét tối đa 20 dòng đầu tiên để xác định dòng tiêu đề thực sự
                    for (int i = 1; i <= Math.Min(20, worksheet.LastRowUsed().RowNumber()); i++)
                    {
                        var row = worksheet.Row(i);
                        bool foundHeader = false;

                        foreach (var cell in row.CellsUsed())
                        {
                            var text = cell.GetString().ToLower().Trim();
                            int colIdx = cell.Address.ColumnNumber;
                            if (text.Contains("mã lớp") || text.Contains("ma lop") || text.Contains("mã học phần") || text.Contains("ma hp") || text.Contains("mã lhp") || text == "mã") { maLopCol = colIdx; foundHeader = true; }
                            else if (text.Contains("tên môn") || text.Contains("tên học phần") || text.Contains("ten mon") || text.Contains("môn") || text.Contains("môn học") || text == "tên" || text == "ten") { tenMonCol = colIdx; foundHeader = true; }
                            else if (text.Contains("phòng") || text.Contains("phong") || text.Contains("địa điểm") || text.Contains("dia diem")) phongHocCol = colIdx;
                            else if (text.Contains("thời gian") || text.Contains("thoi gian")) thoiGianCol = colIdx;
                            else if (text == "thứ" || text.Contains("thứ ") || text == "thu" || text.Contains("ngày")) thuCol = colIdx;
                            else if (text.Contains("ca") || text.Contains("tiết") || text.Contains("tiet") || text.Contains("buổi")) caCol = colIdx;
                            else if (text == "lớp" || text == "lop" || text.Contains("lớp sinh viên") || text.Contains("lớp học") || text.Contains("tên lớp") || text.Contains("ten lop")) tenLopCol = colIdx;
                        }

                        if (foundHeader && maLopCol != -1 && tenMonCol != -1)
                        {
                            headerRowNumber = i;
                            break;
                        }
                    }

                    // Fallback nếu không tìm thấy header (giữ tương thích cũ)
                    if (maLopCol == -1) maLopCol = 1;
                    if (tenMonCol == -1) tenMonCol = 2;
                    if (phongHocCol == -1) phongHocCol = 3;
                    if (thoiGianCol == -1 && thuCol == -1) thoiGianCol = 4;

                    var rows = worksheet.RowsUsed().Where(r => r.RowNumber() > headerRowNumber); // Lấy các dòng dưới Header

                    foreach (var row in rows)
                    {
                        var maLop = row.Cell(maLopCol).GetString().Trim();
                        var tenMonHoc = row.Cell(tenMonCol).GetString().Trim();
                        var phongHoc = phongHocCol != -1 ? row.Cell(phongHocCol).GetString().Trim() : "";
                        var tenLop = tenLopCol != -1 ? row.Cell(tenLopCol).GetString().Trim() : "";
                        var thoiGianHoc = "";

                        var thuStr = thuCol != -1 ? row.Cell(thuCol).GetString().Trim() : "";
                        var caStr = caCol != -1 ? row.Cell(caCol).GetString().Trim() : "";
                        var tGianStr = thoiGianCol != -1 ? row.Cell(thoiGianCol).GetString().Trim() : "";

                        if (!string.IsNullOrEmpty(thuStr) && !string.IsNullOrEmpty(caStr))
                        {
                            thoiGianHoc = $"{thuStr} (Ca {caStr})";
                            // Thêm thời gian cụ thể nếu có
                            if (!string.IsNullOrEmpty(tGianStr) && tGianStr.Contains("-")) 
                            {
                                thoiGianHoc += $" {tGianStr}";
                            }
                        }
                        else if (!string.IsNullOrEmpty(tGianStr))
                        {
                            thoiGianHoc = tGianStr;
                        }

                        if (string.IsNullOrEmpty(maLop) || string.IsNullOrEmpty(tenMonHoc)) continue;

                        // Kiểm tra lớp học đã tồn tại chưa (trong DB)
                        var existingClass = await _context.LopHocPhans
                            .FirstOrDefaultAsync(l => l.MaLop == maLop && l.HocKyId == currentHocKy.Id && l.GiangVienId == giangVienId);

                        // Kiểm tra xem đã thêm vào list chuẩn bị save chưa (để tránh lỗi trùng lặp khi 1 lớp học có 2 buổi/tuần)
                        var existingInList = importedClasses.FirstOrDefault(l => l.MaLop == maLop);

                        if (existingClass == null && existingInList == null)
                        {
                            var newClass = new LopHocPhan
                            {
                                Id = Guid.NewGuid(),
                                HocKyId = currentHocKy.Id,
                                GiangVienId = giangVienId,
                                MaLop = maLop,
                                TenMonHoc = tenMonHoc,
                                TenLop = tenLop,
                                PhongHoc = phongHoc,
                                ThoiGianHoc = thoiGianHoc,
                                IsActive = true
                            };
                            _context.LopHocPhans.Add(newClass);
                            importedClasses.Add(newClass);
                            count++;
                        }
                        else
                        {
                            // Cập nhật ghép thêm thời gian / phòng học nếu 1 môn học nhiều buổi
                            var target = existingClass ?? existingInList;
                            bool isUpdated = false;
                            
                            if (target != null)
                            {
                                if (!string.IsNullOrEmpty(tenLop) && target.TenLop != tenLop)
                                {
                                    target.TenLop = tenLop;
                                    isUpdated = true;
                                }

                                if (!string.IsNullOrEmpty(thoiGianHoc))
                                {
                                    if (string.IsNullOrEmpty(target.ThoiGianHoc))
                                    {
                                        target.ThoiGianHoc = thoiGianHoc;
                                        isUpdated = true;
                                    }
                                    else if (!target.ThoiGianHoc.Contains(thoiGianHoc))
                                    {
                                        target.ThoiGianHoc += $" & {thoiGianHoc}";
                                        isUpdated = true;
                                    }
                                }
                                
                                if (isUpdated) updatedCount++;
                            }
                        }
                    }
                }
            }

            if (count > 0 || updatedCount > 0)
            {
                await _context.SaveChangesAsync();
                return Ok(new { message = $"Đã thêm mới {count} lớp học, cập nhật thông tin {updatedCount} lớp học.", count = count + updatedCount });
            }
            
            return Ok(new { message = "Không có dữ liệu mới nào được thêm hoặc cập nhật. Các môn học có thể đã tồn tại.", count = 0 });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi khi xử lý file Excel.", detail = ex.Message });
        }
    }
}
