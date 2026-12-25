using Backend.Data;
using Backend.DTOs;
using Backend.Models;
using Backend.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;

namespace Backend.Controllers;

[ApiController]
[Route("api/[controller]")]
public class DonXinNghiController : ControllerBase
{
    private readonly ApplicationDbContext _context;
    private readonly IFirebaseNotificationService _notificationService;
    private readonly IMemoryCache _cache;

    public DonXinNghiController(ApplicationDbContext context, IFirebaseNotificationService notificationService, IMemoryCache cache)
    {
        _context = context;
        _notificationService = notificationService;
        _cache = cache;
    }

    /// <summary>
    /// POST: api/DonXinNghi/submit
    /// Sinh viên nộp đơn xin nghỉ học.
    /// </summary>
    [HttpPost("submit")]
    public async Task<IActionResult> SubmitDonXinNghi([FromBody] SubmitDonXinNghiDto request)
    {
        if (!ModelState.IsValid)
        {
            return BadRequest(ModelState);
        }

        try
        {
            // Kiểm tra sinh viên có tồn tại hay không
            var sinhVienExists = await _context.SinhViens.AnyAsync(s => s.Id == request.SinhVienId);
            if (!sinhVienExists)
            {
                return NotFound(new { message = $"Không tìm thấy sinh viên với Id: {request.SinhVienId}" });
            }

            // Kiểm tra lớp học phần có tồn tại hay không
            var lopHocPhanExists = await _context.LopHocPhans.AnyAsync(l => l.Id == request.LopHocPhanId);
            if (!lopHocPhanExists)
            {
                return NotFound(new { message = $"Không tìm thấy lớp học phần với Id: {request.LopHocPhanId}" });
            }

            // Tính ngày xin nghỉ theo giờ Việt Nam (UTC+7)
            var vnNow = DateTime.UtcNow.AddHours(7);
            var ngayXinNghi = (request.NgayXinNghi.HasValue && request.NgayXinNghi.Value != default)
                ? request.NgayXinNghi.Value.Date
                : vnNow.Date;

            var donXinNghi = new DonXinNghi
            {
                Id = Guid.NewGuid(),
                SinhVienId = request.SinhVienId,
                LopHocPhanId = request.LopHocPhanId,
                NgayXinNghi = ngayXinNghi,
                LyDo = request.LyDo,
                MinhChungUrl = request.MinhChungUrl,
                TrangThaiDuyet = "ChoDuyet", // Trạng thái mặc định khi mới nộp đơn
                CreatedAt = DateTime.UtcNow
            };

            _context.DonXinNghis.Add(donXinNghi);
            await _context.SaveChangesAsync();

            // Lấy thông tin môn học và sinh viên để gửi thông báo
            var tenLop = await _context.LopHocPhans.Where(l => l.Id == request.LopHocPhanId).Select(l => l.TenMonHoc).FirstOrDefaultAsync();
            var tenSV = await _context.SinhViens.Where(s => s.Id == request.SinhVienId).Select(s => s.HoTen).FirstOrDefaultAsync();
            var giangVienFcm = await _context.LopHocPhans
                .Where(l => l.Id == request.LopHocPhanId)
                .Select(l => l.GiangVien!.FcmToken)
                .FirstOrDefaultAsync();

            if (!string.IsNullOrEmpty(giangVienFcm))
            {
                // Bắn notification background không await chặn luồng
                _ = _notificationService.SendNotificationAsync(
                    giangVienFcm,
                    "Có đơn xin nghỉ phép mới!",
                    $"{tenSV} vừa nộp đơn xin nghỉ môn {tenLop}",
                    new Dictionary<string, string>
                    {
                        { "type", "LEAVE_REQUEST" },
                        { "courseId", request.LopHocPhanId.ToString() }
                    }
                );
            }

            return Ok(new { success = true, message = "Nộp đơn xin nghỉ thành công.", data = donXinNghi });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống.", error = ex.Message });
        }
    }

    /// <summary>
    /// POST: api/DonXinNghi/submit-by-masv
    /// Sinh viên nộp đơn xin nghỉ học qua form web (sử dụng MaSV).
    /// </summary>
    [HttpPost("submit-by-masv")]
    public async Task<IActionResult> SubmitDonXinNghiByMaSV([FromBody] SubmitDonXinNghiByMaSVDto request)
    {
        if (!ModelState.IsValid)
        {
            return BadRequest(ModelState);
        }

        if (string.IsNullOrWhiteSpace(request.Token))
        {
            return StatusCode(403, new { message = "Mã QR không hợp lệ hoặc đã hết hạn. Vui lòng xin mã mới từ giảng viên." });
        }

        var cacheKey = $"qr_token_{request.LopHocPhanId}";
        if (!_cache.TryGetValue(cacheKey, out string? cachedToken) || cachedToken != request.Token)
        {
            return StatusCode(403, new { message = "Mã QR đã hết hạn, vui lòng xin mã mới." });
        }

        try
        {
            // Kiểm tra sinh viên có tồn tại hay không
            var sinhVien = await _context.SinhViens.FirstOrDefaultAsync(s => s.MaSV == request.MaSV);
            if (sinhVien == null)
            {
                return NotFound(new { message = $"Không tìm thấy sinh viên với mã: {request.MaSV}" });
            }

            // Kiểm tra lớp học phần có tồn tại hay không
            var lopHocPhanExists = await _context.LopHocPhans.AnyAsync(l => l.Id == request.LopHocPhanId);
            if (!lopHocPhanExists)
            {
                return NotFound(new { message = $"Không tìm thấy lớp học phần với Id: {request.LopHocPhanId}" });
            }
            
            // Kiểm tra sinh viên có trong lớp học phần không
            var isInClass = await _context.SinhVien_LopHocPhans.AnyAsync(sl => sl.SinhVienId == sinhVien.Id && sl.LopHocPhanId == request.LopHocPhanId);
            if (!isInClass)
            {
                return BadRequest(new { message = "Sinh viên không có trong danh sách của lớp học phần này." });
            }

            // Tính ngày xin nghỉ theo giờ Việt Nam (UTC+7)
            var vnNow = DateTime.UtcNow.AddHours(7);
            var ngayXinNghi = (request.NgayXinNghi.HasValue && request.NgayXinNghi.Value != default)
                ? request.NgayXinNghi.Value.Date
                : vnNow.Date;

            var donXinNghi = new DonXinNghi
            {
                Id = Guid.NewGuid(),
                SinhVienId = sinhVien.Id,
                LopHocPhanId = request.LopHocPhanId,
                NgayXinNghi = ngayXinNghi,
                LyDo = request.LyDo,
                MinhChungUrl = request.MinhChungUrl,
                TrangThaiDuyet = "ChoDuyet", // Trạng thái mặc định khi mới nộp đơn
                CreatedAt = DateTime.UtcNow
            };

            _context.DonXinNghis.Add(donXinNghi);
            await _context.SaveChangesAsync();
            // Lấy thông tin môn học và giảng viên để gửi thông báo
            var lopHocPhan = await _context.LopHocPhans.Include(l => l.GiangVien).FirstOrDefaultAsync(l => l.Id == request.LopHocPhanId);
            var tenLop = lopHocPhan?.TenMonHoc;
            var tenSV = sinhVien.HoTen;
            var giangVienId = lopHocPhan?.GiangVienId;
            var giangVienFcm = lopHocPhan?.GiangVien?.FcmToken;

            if (giangVienId.HasValue)
            {
                var thongBao = new ThongBao
                {
                    GiangVienId = giangVienId.Value,
                    TieuDe = "Có đơn xin nghỉ phép mới!",
                    NoiDung = $"{tenSV} vừa nộp đơn xin nghỉ môn {tenLop}",
                    DaDoc = false,
                    NgayTao = DateTime.UtcNow
                };
                _context.ThongBaos.Add(thongBao);
                await _context.SaveChangesAsync();
            }

            if (!string.IsNullOrEmpty(giangVienFcm))
            {
                // Bắn notification background không await chặn luồng
                _ = _notificationService.SendNotificationAsync(
                    giangVienFcm,
                    "Có đơn xin nghỉ phép mới!",
                    $"{tenSV} vừa nộp đơn xin nghỉ môn {tenLop}",
                    new Dictionary<string, string>
                    {
                        { "type", "LEAVE_REQUEST" },
                        { "courseId", request.LopHocPhanId.ToString() }
                    }
                );
            }

            return Ok(new 
            { 
                success = true, 
                message = "Nộp đơn xin nghỉ thành công.", 
                data = new {
                    donXinNghi.Id,
                    donXinNghi.SinhVienId,
                    TenSinhVien = sinhVien.HoTen,
                    donXinNghi.LopHocPhanId,
                    donXinNghi.LyDo,
                    donXinNghi.TrangThaiDuyet
                }
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống.", error = ex.Message });
        }
    }

    /// <summary>
    /// PUT: api/DonXinNghi/approve/{id}
    /// Giảng viên duyệt hoặc từ chối đơn xin nghỉ.
    /// </summary>
    [HttpPut("approve/{id:guid}")]
    public async Task<IActionResult> ApproveDonXinNghi(Guid id, [FromBody] ApproveDonXinNghiDto request)
    {
        if (!ModelState.IsValid)
        {
            return BadRequest(ModelState);
        }

        try
        {
            var donXinNghi = await _context.DonXinNghis
                .Include(d => d.SinhVien)
                .Include(d => d.LopHocPhan)
                .FirstOrDefaultAsync(d => d.Id == id);

            if (donXinNghi == null)
            {
                return NotFound(new { message = $"Không tìm thấy đơn xin nghỉ với Id: {id}" });
            }

            // Cập nhật trạng thái duyệt mới ("DaDuyet" hoặc "TuChoi")
            donXinNghi.TrangThaiDuyet = request.TrangThaiMoi;

            // Đồng bộ sang chi tiết điểm danh nếu phiên điểm danh của ngày đó đã tồn tại
            var targetDate = donXinNghi.NgayXinNghi.Date;
            var lichSu = await _context.LichSuDiemDanhs
                .Include(ls => ls.ChiTietDiemDanhs)
                .FirstOrDefaultAsync(ls => ls.LopHocPhanId == donXinNghi.LopHocPhanId && ls.NgayDiemDanh.Date == targetDate);

            if (lichSu != null)
            {
                var chiTiet = lichSu.ChiTietDiemDanhs.FirstOrDefault(ct => ct.SinhVienId == donXinNghi.SinhVienId);
                if (chiTiet != null)
                {
                    if (request.TrangThaiMoi == "DaDuyet")
                    {
                        // Nếu đang vắng mặt thì chuyển thành Có phép
                        if (chiTiet.TrangThai == "Vắng mặt" || chiTiet.TrangThai == "Absent")
                        {
                            chiTiet.TrangThai = "Có phép";
                            chiTiet.ThoiGianGhiNhan = DateTime.UtcNow;
                        }
                    }
                    else if (request.TrangThaiMoi == "TuChoi")
                    {
                        // Nếu trước đó là Có phép mà giờ từ chối thì chuyển lại Vắng mặt
                        if (chiTiet.TrangThai == "Có phép" || chiTiet.TrangThai == "Excused")
                        {
                            chiTiet.TrangThai = "Vắng mặt";
                            chiTiet.SoTietVang = 4;
                            chiTiet.ThoiGianGhiNhan = DateTime.UtcNow;
                        }
                    }
                }
            }

            _context.DonXinNghis.Update(donXinNghi);
            await _context.SaveChangesAsync();

            return Ok(new
            {
                message = $"Cập nhật trạng thái đơn xin nghỉ thành công: {request.TrangThaiMoi}",
                data = new
                {
                    donXinNghi.Id,
                    donXinNghi.SinhVienId,
                    TenSinhVien = donXinNghi.SinhVien?.HoTen,
                    donXinNghi.LopHocPhanId,
                    TenMonHoc = donXinNghi.LopHocPhan?.TenMonHoc,
                    donXinNghi.NgayXinNghi,
                    donXinNghi.LyDo,
                    donXinNghi.MinhChungUrl,
                    donXinNghi.TrangThaiDuyet,
                    donXinNghi.CreatedAt
                }
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống khi duyệt đơn xin nghỉ.", detail = ex.Message });
        }
    }

    /// <summary>
    /// GET: api/DonXinNghi/lop-hoc-phan/{lopHocPhanId}/pending
    /// Lấy danh sách các đơn xin nghỉ đang chờ duyệt của lớp học phần.
    /// </summary>
    [HttpGet("lop-hoc-phan/{lopHocPhanId:guid}/pending")]
    public async Task<IActionResult> GetPendingLeaves(Guid lopHocPhanId)
    {
        try
        {
            var pendingLeaves = await _context.DonXinNghis
                .Include(d => d.SinhVien)
                .Where(d => d.LopHocPhanId == lopHocPhanId && d.TrangThaiDuyet == "ChoDuyet")
                .OrderByDescending(d => d.CreatedAt)
                .Select(d => new
                {
                    id = d.Id,
                    maSV = d.SinhVien != null ? d.SinhVien.MaSV : "Unknown",
                    tenSinhVien = d.SinhVien != null ? d.SinhVien.HoTen : "Unknown",
                    lyDo = d.LyDo,
                    ngayXinNghi = d.NgayXinNghi,
                    minhChungUrl = d.MinhChungUrl,
                    createdAt = d.CreatedAt
                })
                .ToListAsync();

            return Ok(new
            {
                success = true,
                message = "Lấy danh sách đơn chờ duyệt thành công",
                data = pendingLeaves
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống khi lấy danh sách đơn chờ duyệt.", detail = ex.Message });
        }
    }
    [HttpGet("lop-hoc-phan/{lopHocPhanId:guid}")]
    public async Task<IActionResult> GetLeavesByCourse(Guid lopHocPhanId, [FromQuery] string? trangThai)
    {
        try
        {
            var query = _context.DonXinNghis
                .Include(d => d.SinhVien)
                .Where(d => d.LopHocPhanId == lopHocPhanId);

            if (!string.IsNullOrEmpty(trangThai))
            {
                query = query.Where(d => d.TrangThaiDuyet == trangThai);
            }

            var leaves = await query
                .OrderByDescending(d => d.CreatedAt)
                .Select(d => new
                {
                    id = d.Id,
                    maSV = d.SinhVien != null ? d.SinhVien.MaSV : "Unknown",
                    tenSinhVien = d.SinhVien != null ? d.SinhVien.HoTen : "Unknown",
                    lyDo = d.LyDo,
                    ngayXinNghi = d.NgayXinNghi,
                    minhChungUrl = d.MinhChungUrl,
                    createdAt = d.CreatedAt,
                    trangThaiDuyet = d.TrangThaiDuyet
                })
                .ToListAsync();

            return Ok(new
            {
                success = true,
                message = "Lấy danh sách đơn xin nghỉ thành công",
                data = leaves
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống khi lấy danh sách đơn xin nghỉ.", detail = ex.Message });
        }
    }
}
