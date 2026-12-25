using System.Text.Json;
using Backend.Data;
using Backend.DTOs;
using Backend.Models;
using Backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;

namespace Backend.Controllers;

[Authorize]
[ApiController]
[Route("api/[controller]")]
public class DiemDanhController : ControllerBase
{
    private readonly ApplicationDbContext _context;
    private readonly IFaceRecognitionService _faceRecognitionService;
    private readonly ILogger<DiemDanhController> _logger;
    private readonly IMemoryCache _cache;

    public DiemDanhController(
        ApplicationDbContext context,
        IFaceRecognitionService faceRecognitionService,
        ILogger<DiemDanhController> logger,
        IMemoryCache cache)
    {
        _context = context;
        _faceRecognitionService = faceRecognitionService;
        _logger = logger;
        _cache = cache;
    }

    /// <summary>
    /// GET: api/diemdanh/generate-qr-token/{courseId}
    /// Tạo token ngắn hạn cho mã QR
    /// </summary>
    [HttpGet("generate-qr-token/{courseId}")]
    public IActionResult GenerateQrToken(string courseId)
    {
        var token = Guid.NewGuid().ToString("N");
        var key = $"qr_token_{courseId}";

        _cache.Set(key, token, TimeSpan.FromMinutes(5));

        return Ok(new { success = true, token });
    }

    /// <summary>
    /// POST: api/diemdanh/open-session
    /// Mở một phiên điểm danh mới cho lớp học phần trong ngày.
    /// </summary>
    [HttpPost("open-session")]
    public async Task<IActionResult> OpenSession([FromBody] OpenSessionRequestDto request)
    {
        if (!ModelState.IsValid)
        {
            return BadRequest(ModelState);
        }

        try
        {
            var lopHocPhan = await _context.LopHocPhans.FindAsync(request.LopHocPhanId);
            if (lopHocPhan == null)
            {
                return NotFound(new { message = $"Không tìm thấy lớp học phần với Id: {request.LopHocPhanId}" });
            }

            var lichSuDiemDanh = new LichSuDiemDanh
            {
                Id = Guid.NewGuid(),
                LopHocPhanId = request.LopHocPhanId,
                NgayDiemDanh = DateTime.UtcNow,
                CaHoc = request.CaHoc,
                HinhAnhChungMinhUrl = request.HinhAnhChungMinhUrl
            };

            _context.LichSuDiemDanhs.Add(lichSuDiemDanh);
            await _context.SaveChangesAsync();

            return StatusCode(201, new
            {
                message = "Mở phiên điểm danh thành công.",
                sessionId = lichSuDiemDanh.Id,
                lopHocPhanId = lichSuDiemDanh.LopHocPhanId,
                ngayDiemDanh = lichSuDiemDanh.NgayDiemDanh,
                caHoc = lichSuDiemDanh.CaHoc
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống khi mở phiên điểm danh.", detail = ex.Message });
        }
    }

    /// <summary>
    /// POST: api/diemdanh/recognize
    /// Test nhận diện khuôn mặt trong ảnh lớp học bằng cách đối sánh với dữ liệu sinh viên trong CSDL.
    /// </summary>
    [HttpPost("recognize")]
    public async Task<IActionResult> Recognize(IFormFile file)
    {
        if (file == null || file.Length == 0)
        {
            return BadRequest(new { message = "Vui lòng cung cấp file ảnh lớp học." });
        }

        try
        {
            // Lấy danh sách tất cả sinh viên đã đăng ký khuôn mặt
            var sinhViens = await _context.SinhViens
                .Where(s => s.FaceEncodings != null && s.FaceEncodings != "")
                .ToListAsync();

            if (sinhViens.Count == 0)
            {
                return BadRequest(new { message = "Chưa có sinh viên nào đăng ký khuôn mặt trong hệ thống." });
            }

            var knownEncodings = new List<double[]>();
            var activeSinhViens = new List<SinhVien>();

            foreach (var sv in sinhViens)
            {
                try
                {
                    var encoding = JsonSerializer.Deserialize<double[]>(sv.FaceEncodings!);
                    if (encoding != null && encoding.Length == 128)
                    {
                        knownEncodings.Add(encoding);
                        activeSinhViens.Add(sv);
                    }
                }
                catch (JsonException)
                {
                    // Bỏ qua nếu dữ liệu encoding trong CSDL lỗi định dạng
                }
            }

            if (knownEncodings.Count == 0)
            {
                return BadRequest(new { message = "Không tìm thấy dữ liệu encoding hợp lệ trong hệ thống." });
            }

            // Gọi service nhận diện — trả về FaceRecognitionResult kèm distance và location
            var faceResults = await _faceRecognitionService.RecognizeFacesAsync(file, knownEncodings);

            // 1. Map kết quả KHỚP về thông tin sinh viên
            var matchedStudents = faceResults
                .Where(r => r.IsMatched && r.Index >= 0 && r.Index < activeSinhViens.Count)
                .Select(r => new
                {
                    activeSinhViens[r.Index].Id,
                    activeSinhViens[r.Index].MaSV,
                    activeSinhViens[r.Index].HoTen,
                    activeSinhViens[r.Index].Email,
                    confidence = r.Confidence,
                    distance = r.Distance,
                    location = new
                    {
                        r.Location.Top,
                        r.Location.Right,
                        r.Location.Bottom,
                        r.Location.Left
                    }
                })
                .ToList();

            // 2. Map kết quả KHÔNG KHỚP
            var unmatchedFaces = faceResults
                .Where(r => !r.IsMatched)
                .Select(r => new
                {
                    distance = r.Distance,
                    location = new
                    {
                        r.Location.Top,
                        r.Location.Right,
                        r.Location.Bottom,
                        r.Location.Left
                    }
                })
                .ToList();

            return Ok(new
            {
                success = true,
                message = $"Đã thực hiện nhận diện. Khớp {matchedStudents.Count} sinh viên trong ảnh.",
                totalDetected = faceResults.Count,
                matchedCount = matchedStudents.Count,
                unmatchedCount = unmatchedFaces.Count,
                matchedStudents,
                unmatchedFaces
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống khi thực hiện nhận diện.", detail = ex.Message });
        }
    }

    // =========================================================
    // POST api/diemdanh/recognize-and-save
    // =========================================================

    /// <summary>
    /// Nhận diện khuôn mặt và lưu kết quả điểm danh vào CSDL.
    /// Không làm thay đổi API nhận diện gốc.
    /// </summary>
    [HttpPost("recognize-and-save")]
    [Consumes("multipart/form-data")]
    public async Task<IActionResult> RecognizeAndSave(
        IFormFile file,
        [FromQuery] Guid lopHocPhanId,
        [FromQuery] float confidenceThreshold = 0.6f)
    {
        _logger.LogInformation($"📸 [DEBUG API] Đã nhận request nhận diện.");
        _logger.LogInformation($"📸 [DEBUG API] Tên file: {file?.FileName}, Kích thước: {file?.Length} bytes");
        _logger.LogInformation($"📸 [DEBUG API] LopHocPhanId: {lopHocPhanId}");

        if (file == null || file.Length == 0)
        {
            _logger.LogWarning("⚠️ [DEBUG API] File ảnh rỗng hoặc không nhận được file!");
            return BadRequest(new { message = "Vui lòng cung cấp file ảnh lớp học." });
        }

        try
        {
            // Lấy danh sách sinh viên của lớp học phần này đã đăng ký khuôn mặt
            var sinhViens = await _context.SinhVien_LopHocPhans
                .Include(sl => sl.SinhVien)
                .Where(sl => sl.LopHocPhanId == lopHocPhanId && sl.SinhVien != null && sl.SinhVien.FaceEncodings != null && sl.SinhVien.FaceEncodings != "")
                .Select(sl => sl.SinhVien!)
                .ToListAsync();

            if (sinhViens.Count == 0)
            {
                return BadRequest(new { message = "Chưa có sinh viên nào đăng ký khuôn mặt trong hệ thống." });
            }

            var knownEncodings = new List<double[]>();
            var activeSinhViens = new List<SinhVien>();

            foreach (var sv in sinhViens)
            {
                try
                {
                    var encoding = JsonSerializer.Deserialize<double[]>(sv.FaceEncodings!);
                    if (encoding != null && encoding.Length == 128)
                    {
                        knownEncodings.Add(encoding);
                        activeSinhViens.Add(sv);
                    }
                }
                catch (JsonException)
                {
                    // Bỏ qua nếu dữ liệu encoding trong CSDL lỗi định dạng
                }
            }

            if (knownEncodings.Count == 0)
            {
                return BadRequest(new { message = "Không tìm thấy dữ liệu encoding hợp lệ trong hệ thống." });
            }

            // Gọi service nhận diện — truyền thêm ngưỡng confidence do giảng viên cài đặt
            var faceResults = await _faceRecognitionService.RecognizeFacesAsync(file, knownEncodings, confidenceThreshold);

            // 1. Map kết quả KHỚP về thông tin sinh viên
            var matchedStudents = faceResults
                .Where(r => r.IsMatched && r.Index >= 0 && r.Index < activeSinhViens.Count)
                .Select(r => new
                {
                    activeSinhViens[r.Index].Id,
                    activeSinhViens[r.Index].MaSV,
                    activeSinhViens[r.Index].HoTen,
                    activeSinhViens[r.Index].Email,
                    confidence = r.Confidence,
                    distance = r.Distance,
                    location = new
                    {
                        r.Location.Top,
                        r.Location.Right,
                        r.Location.Bottom,
                        r.Location.Left
                    }
                })
                .ToList();

            // 2. Map kết quả KHÔNG KHỚP
            var unmatchedFaces = faceResults
                .Where(r => !r.IsMatched)
                .Select(r => new
                {
                    distance = r.Distance,
                    location = new
                    {
                        r.Location.Top,
                        r.Location.Right,
                        r.Location.Bottom,
                        r.Location.Left
                    }
                })
                .ToList();

            // LƯU CƠ SỞ DỮ LIỆU ĐIỂM DANH
            var matchedMaSVs = matchedStudents.Select(s => s.MaSV).ToList();
            await SaveLichSuDiemDanhAsync(matchedMaSVs, lopHocPhanId.ToString());

            return Ok(new
            {
                success = true,
                message = $"Đã thực hiện nhận diện và LƯU điểm danh. Khớp {matchedStudents.Count} sinh viên trong ảnh.",
                totalDetected = faceResults.Count,
                matchedCount = matchedStudents.Count,
                unmatchedCount = unmatchedFaces.Count,
                matchedStudents,
                unmatchedFaces
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống khi thực hiện nhận diện và lưu điểm danh.", detail = ex.Message });
        }
    }

    /// <summary>
    /// Hàm Private xử lý lưu lịch sử điểm danh.
    /// Được nối thêm vào controller thay vì tạo service mới để không phá vỡ DI container hiện tại.
    /// </summary>
    private async Task SaveLichSuDiemDanhAsync(List<string> matchedMaSVs, string lopHocPhanIdStr)
    {
        if (!Guid.TryParse(lopHocPhanIdStr, out var lopHocPhanId))
            return;

        // 1. Kiểm tra xem hôm nay lớp này đã có phiên điểm danh nào chưa
        var today = DateTime.UtcNow.AddHours(7).Date;
        var lichSu = await _context.LichSuDiemDanhs
            .Include(ls => ls.ChiTietDiemDanhs)
            .ThenInclude(ct => ct.SinhVien)
            .FirstOrDefaultAsync(ls => ls.LopHocPhanId == lopHocPhanId && ls.NgayDiemDanh.Date == today);

        // Lấy danh sách các sinh viên có đơn xin nghỉ ĐÃ DUYỆT trong ngày hôm nay
        var approvedLeaveStudentIds = await _context.DonXinNghis
            .Where(d => d.LopHocPhanId == lopHocPhanId
                        && d.TrangThaiDuyet == "DaDuyet"
                        && d.NgayXinNghi.Date == today)
            .Select(d => d.SinhVienId)
            .ToListAsync();

        if (lichSu == null)
        {
            // 2. Nếu chưa có, tạo phiên điểm danh MỚI
            lichSu = new LichSuDiemDanh
            {
                Id = Guid.NewGuid(),
                LopHocPhanId = lopHocPhanId,
                NgayDiemDanh = DateTime.UtcNow,
                CaHoc = 1,
                TrangThai = "DaKetThuc" // Tạm gán trạng thái này để thống kê nhận diện được ngay
            };

            // Lấy tất cả sinh viên trong lớp
            var allStudentsInClass = await _context.SinhVien_LopHocPhans
                .Where(sl => sl.LopHocPhanId == lopHocPhanId)
                .Select(sl => sl.SinhVien)
                .ToListAsync();

            // Tạo chi tiết điểm danh cho tất cả sinh viên
            foreach (var sv in allStudentsInClass)
            {
                if (sv == null) continue;

                var isPresent = matchedMaSVs.Contains(sv.MaSV);
                var isExcused = !isPresent && approvedLeaveStudentIds.Contains(sv.Id);

                string status = isPresent ? "Có mặt" : (isExcused ? "Có phép" : "Vắng mặt");

                var chiTiet = new ChiTietDiemDanh
                {
                    Id = Guid.NewGuid(),
                    LichSuDiemDanhId = lichSu.Id,
                    SinhVienId = sv.Id,
                    TrangThai = status,
                    ThoiGianGhiNhan = DateTime.UtcNow,
                    SoTietVang = isPresent ? 0 : 4
                };
                lichSu.ChiTietDiemDanhs.Add(chiTiet);
            }

            _context.LichSuDiemDanhs.Add(lichSu);
        }
        else
        {
            // 3. Nếu ĐÃ CÓ phiên điểm danh hôm nay -> Chỉ CẬP NHẬT trạng thái của những sinh viên vừa nhận diện được
            var chiTietsToUpdate = lichSu.ChiTietDiemDanhs
                .Where(ct => ct.SinhVien != null && matchedMaSVs.Contains(ct.SinhVien.MaSV))
                .ToList();

            foreach (var ct in chiTietsToUpdate)
            {
                // Nếu trước đó đang vắng mặt, giờ nhận diện được thì đổi thành Có mặt
                if (ct.TrangThai != "Có mặt" && ct.TrangThai != "Present")
                {
                    ct.TrangThai = "Có mặt";
                    ct.SoTietVang = 0;
                    ct.ThoiGianGhiNhan = DateTime.UtcNow;
                }
            }

            // Đồng thời cập nhật sinh viên chưa được điểm danh có mặt nhưng có đơn xin nghỉ hợp lệ
            var excusedAbsences = lichSu.ChiTietDiemDanhs
                .Where(ct => ct.TrangThai == "Vắng mặt" && approvedLeaveStudentIds.Contains(ct.SinhVienId))
                .ToList();

            foreach (var ct in excusedAbsences)
            {
                ct.TrangThai = "Có phép";
                ct.ThoiGianGhiNhan = DateTime.UtcNow;
            }

            _context.LichSuDiemDanhs.Update(lichSu);
        }

        // 4. Lưu thay đổi vào DB
        await _context.SaveChangesAsync();
    }

    /// <summary>
    /// PUT: api/diemdanh/finalize-session/{lopHocPhanId}
    /// Chốt sổ điểm danh cho lớp học phần theo sessionId (nếu truyền) hoặc theo ngày hôm nay.
    /// </summary>
    [HttpPut("finalize-session/{lopHocPhanId}")]
    public async Task<IActionResult> FinalizeSession(Guid lopHocPhanId, [FromQuery] Guid? sessionId)
    {
        try
        {
            LichSuDiemDanh? lichSu = null;

            if (sessionId.HasValue && sessionId.Value != Guid.Empty)
            {
                lichSu = await _context.LichSuDiemDanhs
                    .Include(ls => ls.ChiTietDiemDanhs)
                    .FirstOrDefaultAsync(ls => ls.Id == sessionId.Value);
            }

            if (lichSu == null)
            {
                var today = DateTime.UtcNow.AddHours(7).Date;
                lichSu = await _context.LichSuDiemDanhs
                    .Include(ls => ls.ChiTietDiemDanhs)
                    .FirstOrDefaultAsync(ls => ls.LopHocPhanId == lopHocPhanId && ls.NgayDiemDanh.Date == today);
            }

            if (lichSu == null)
            {
                return NotFound(new { message = "Chưa có phiên điểm danh nào được tạo để chốt." });
            }

            var targetDate = lichSu.NgayDiemDanh.Date;

            // Lấy danh sách các sinh viên có đơn xin nghỉ ĐÃ DUYỆT trong ngày của phiên điểm danh
            var approvedLeaveStudentIds = await _context.DonXinNghis
                .Where(d => d.LopHocPhanId == lopHocPhanId
                            && d.TrangThaiDuyet == "DaDuyet"
                            && d.NgayXinNghi.Date == targetDate)
                .Select(d => d.SinhVienId)
                .ToListAsync();

            // Ghi đè trạng thái Vắng mặt -> Có phép nếu có đơn
            foreach (var ct in lichSu.ChiTietDiemDanhs)
            {
                if ((ct.TrangThai == "Vắng mặt" || ct.TrangThai == "Absent") && approvedLeaveStudentIds.Contains(ct.SinhVienId))
                {
                    ct.TrangThai = "Có phép";
                    ct.ThoiGianGhiNhan = DateTime.UtcNow;
                }
            }

            lichSu.TrangThai = "DaChot";
            _context.LichSuDiemDanhs.Update(lichSu);
            await _context.SaveChangesAsync();

            return Ok(new { success = true, message = "Chốt điểm danh thành công." });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống khi chốt điểm danh.", detail = ex.Message });
        }
    }

    /// <summary>
    /// GET: api/diemdanh/report
    /// Trả về thống kê điểm danh theo ngày.
    /// </summary>
    [HttpGet("report")]
    public async Task<IActionResult> GetDailyReport([FromQuery] DateTime? date)
    {
        try
        {
            var targetDate = date ?? DateTime.UtcNow.AddHours(7).Date;

            // Lấy tất cả lịch sử điểm danh trong ngày
            var lichSus = await _context.LichSuDiemDanhs
                .Include(ls => ls.ChiTietDiemDanhs)
                .ThenInclude(ct => ct.SinhVien)
                .Include(ls => ls.LopHocPhan)
                .Where(ls => ls.NgayDiemDanh.Date == targetDate.Date)
                .ToListAsync();

            if (!lichSus.Any())
            {
                return Ok(new
                {
                    selectedDate = targetDate.ToString("MM/dd/yyyy"),
                    asOfDateText = $"Dữ liệu tính đến ngày {targetDate:dd} tháng {targetDate:MM}, {targetDate:yyyy}",
                    presentPercentage = 0.0,
                    bestClass = "Chưa có dữ liệu",
                    weeklyTrend = "0%",
                    totalPresent = 0,
                    totalLate = 0,
                    totalAbsent = 0,
                    totalRecords = 0,
                    currentPage = 1,
                    studentList = new List<object>()
                });
            }

            // Gộp tất cả chi tiết
            var allDetails = lichSus.SelectMany(ls => ls.ChiTietDiemDanhs).ToList();

            var totalPresent = allDetails.Count(ct => ct.TrangThai == "Có mặt" || ct.TrangThai == "Present");
            var totalLate = allDetails.Count(ct => ct.TrangThai == "Đi muộn" || ct.TrangThai == "Late");
            var totalAbsent = allDetails.Count(ct => ct.TrangThai == "Vắng mặt" || ct.TrangThai == "Absent");
            var total = totalPresent + totalLate + totalAbsent;

            var presentPercentage = total > 0 ? (double)(totalPresent + totalLate) / total : 0;

            // Tìm lớp tốt nhất
            var bestClass = lichSus
                .GroupBy(ls => ls.LopHocPhan?.TenMonHoc ?? "Unknown")
                .OrderByDescending(g => g.SelectMany(x => x.ChiTietDiemDanhs).Count(ct => ct.TrangThai == "Có mặt" || ct.TrangThai == "Present"))
                .FirstOrDefault()?.Key ?? "Chưa có";

            var studentList = allDetails.Select(ct => new
            {
                id = ct.SinhVien?.MaSV ?? "",
                name = ct.SinhVien?.HoTen ?? "",
                className = ct.LichSuDiemDanh?.LopHocPhan?.TenMonHoc ?? "",
                time = ct.ThoiGianGhiNhan.ToLocalTime().ToString("hh:mm tt"),
                avatarUrl = "https://ui-avatars.com/api/?name=" + Uri.EscapeDataString(ct.SinhVien?.HoTen ?? "")
            }).ToList();

            // Tính xu hướng đi học tuần này so với tuần trước
            var weeklyTrend = await CalculateWeeklyTrendAsync(lopHocPhanIds: null, referenceDate: targetDate);

            return Ok(new
            {
                selectedDate = targetDate.ToString("MM/dd/yyyy"),
                asOfDateText = $"Dữ liệu tính đến ngày {targetDate:dd} tháng {targetDate:MM}, {targetDate:yyyy}",
                presentPercentage,
                bestClass,
                weeklyTrend,
                totalPresent,
                totalLate,
                totalAbsent,
                totalRecords = total,
                currentPage = 1,
                studentList
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi khi lấy báo cáo", detail = ex.Message });
        }
    }

    /// <summary>
    /// GET: api/diemdanh/dashboard/{giangVienId}
    /// API cung cấp dữ liệu tổng hợp cho Màn hình Trang chủ (Dashboard) của giảng viên.
    /// </summary>
    [HttpGet("dashboard/{giangVienId:guid}")]
    public async Task<IActionResult> GetDashboard(Guid giangVienId)
    {
        try
        {
            // 1. Tổng số lớp
            var lopHocPhans = await _context.LopHocPhans
                .Where(l => l.GiangVienId == giangVienId && l.IsActive)
                .Select(l => l.Id)
                .ToListAsync();
            var tongSoLop = lopHocPhans.Count;

            // 2. Tổng số sinh viên (Unique)
            var tongSoSinhVien = await _context.SinhVien_LopHocPhans
                .Where(sl => lopHocPhans.Contains(sl.LopHocPhanId))
                .Select(sl => sl.SinhVienId)
                .Distinct()
                .CountAsync();

            // 3. Biểu đồ điểm danh (5 ngày học gần nhất có dữ liệu)
            var lichSuGanNhat = await _context.LichSuDiemDanhs
                .Where(ls => lopHocPhans.Contains(ls.LopHocPhanId))
                .GroupBy(ls => ls.NgayDiemDanh.Date)
                .OrderByDescending(g => g.Key)
                .Take(5)
                .Select(g => g.Key)
                .ToListAsync();

            var bieuDoDiemDanh = new List<object>();

            // Xếp từ cũ đến mới (trái qua phải trên biểu đồ)
            lichSuGanNhat.Reverse();

            string[] dayNames = { "CN", "T2", "T3", "T4", "T5", "T6", "T7" };

            foreach (var date in lichSuGanNhat)
            {
                var lsIds = await _context.LichSuDiemDanhs
                    .Where(ls => lopHocPhans.Contains(ls.LopHocPhanId) && ls.NgayDiemDanh.Date == date)
                    .Select(ls => ls.Id)
                    .ToListAsync();

                var tongChiTiet = await _context.ChiTietDiemDanhs
                    .Where(ct => lsIds.Contains(ct.LichSuDiemDanhId))
                    .CountAsync();

                var tongCoMat = await _context.ChiTietDiemDanhs
                    .Where(ct => lsIds.Contains(ct.LichSuDiemDanhId) && (ct.TrangThai == "Có mặt" || ct.TrangThai == "Present" || ct.TrangThai == "Late"))
                    .CountAsync();

                var dayLabel = dayNames[(int)date.DayOfWeek];
                var presentRatio = tongChiTiet > 0 ? (double)tongCoMat / tongChiTiet : 0;

                bieuDoDiemDanh.Add(new
                {
                    dayLabel = dayLabel,
                    presentRatio = presentRatio,
                    date = date.ToString("dd/MM/yyyy"),
                    presentCount = tongCoMat,
                    totalCount = tongChiTiet
                });
            }

            // Nếu không đủ 5 ngày, thêm dữ liệu fake bù vào cho đẹp biểu đồ (optional)
            while (bieuDoDiemDanh.Count < 5)
            {
                bieuDoDiemDanh.Insert(0, new { dayLabel = "-", presentRatio = 0, date = "", presentCount = 0, totalCount = 0 });
            }

            // 4. Sinh viên cảnh báo (Top 3 vắng nhiều nhất >= 1 buổi để dễ test)
            var canhBaoSinhVienList = await _context.SinhVien_LopHocPhans
                .Where(sl => lopHocPhans.Contains(sl.LopHocPhanId))
                .Select(sl => new
                {
                    studentName = sl.SinhVien != null ? sl.SinhVien.HoTen : "Unknown",
                    studentId = sl.SinhVien != null ? sl.SinhVien.MaSV : "Unknown",
                    className = sl.LopHocPhan != null ? sl.LopHocPhan.MaLop : "Unknown",
                    absentSessions = sl.SinhVien!.ChiTietDiemDanhs.Count(ct => ct.LichSuDiemDanh!.LopHocPhanId == sl.LopHocPhanId && (ct.TrangThai == "Vắng mặt" || ct.TrangThai == "Absent"))
                })
                .Where(x => x.absentSessions >= 1)
                .OrderByDescending(x => x.absentSessions)
                .Take(5)
                .ToListAsync();

            // 5. Tính weeklyTrend: so sánh tỷ lệ đi học tuần này vs tuần trước
            var weeklyTrend = await CalculateWeeklyTrendAsync(lopHocPhanIds: lopHocPhans, referenceDate: null);

            return Ok(new
            {
                message = "Lấy dữ liệu Dashboard thành công",
                tongSoLop,
                tongSoSinhVien,
                bieuDoDiemDanh,
                weeklyTrend,
                canhBaoSinhVien = canhBaoSinhVienList
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi khi lấy dữ liệu Dashboard", detail = ex.Message });
        }
    }

    /// <summary>
    /// Hàm Private tính xu hướng đi học (weeklyTrend) bằng cách so sánh
    /// tỷ lệ có mặt trong 7 ngày gần nhất (tuần này) so với 7 ngày trước đó (tuần trước).
    /// </summary>
    /// <param name="lopHocPhanIds">Lọc theo danh sách lớp. Null = lấy tất cả.</param>
    /// <param name="referenceDate">Mốc ngày cần tính. Null = hôm nay.</param>
    private async Task<string> CalculateWeeklyTrendAsync(
        List<Guid>? lopHocPhanIds,
        DateTime? referenceDate)
    {
        try
        {
            var today = (referenceDate ?? DateTime.UtcNow.AddHours(7)).Date;
            var thisWeekStart = today.AddDays(-6);   // 7 ngày gần nhất (bao gồm hôm nay)
            var lastWeekStart = today.AddDays(-13);  // 7 ngày trước đó
            var lastWeekEnd = today.AddDays(-7);   // Kết thúc tuần trước

            // Truy vấn chi tiết điểm danh trong khoảng 2 tuần
            var query = _context.ChiTietDiemDanhs
                .Include(ct => ct.LichSuDiemDanh)
                .Where(ct => ct.LichSuDiemDanh != null &&
                             ct.LichSuDiemDanh.NgayDiemDanh.Date >= lastWeekStart &&
                             ct.LichSuDiemDanh.NgayDiemDanh.Date <= today);

            // Lọc theo lớt học phần nếu có yêu cầu
            if (lopHocPhanIds != null && lopHocPhanIds.Count > 0)
            {
                query = query.Where(ct =>
                    ct.LichSuDiemDanh != null &&
                    lopHocPhanIds.Contains(ct.LichSuDiemDanh.LopHocPhanId));
            }

            var allRecords = await query
                .Select(ct => new
                {
                    ngay = ct.LichSuDiemDanh!.NgayDiemDanh.Date,
                    coMat = ct.TrangThai == "Có mặt" || ct.TrangThai == "Present" || ct.TrangThai == "Late"
                })
                .ToListAsync();

            // Tính tỷ lệ có mặt tuần này
            var thisWeekRecords = allRecords
                .Where(r => r.ngay >= thisWeekStart && r.ngay <= today)
                .ToList();
            var thisWeekRate = thisWeekRecords.Count > 0
                ? (double)thisWeekRecords.Count(r => r.coMat) / thisWeekRecords.Count
                : -1; // -1 = không có dữ liệu

            // Tính tỷ lệ có mặt tuần trước
            var lastWeekRecords = allRecords
                .Where(r => r.ngay >= lastWeekStart && r.ngay <= lastWeekEnd)
                .ToList();
            var lastWeekRate = lastWeekRecords.Count > 0
                ? (double)lastWeekRecords.Count(r => r.coMat) / lastWeekRecords.Count
                : -1; // -1 = không có dữ liệu

            // Không có dữ liệu tuần trước → trả về mặc định
            if (lastWeekRate < 0 || thisWeekRate < 0)
                return "+0%";

            // Tính mức chênh lệch (theo điểm phần trăm tuyệt đối)
            var diffPct = (thisWeekRate - lastWeekRate) * 100.0;
            var sign = diffPct >= 0 ? "+" : "";

            return $"{sign}{diffPct:F1}%";
        }
        catch (Exception ex)
        {
            // Không crash app, trả về giá trị an toàn
            _logger.LogWarning("[DiemDanhController] Lỗi tính weeklyTrend: {Msg}", ex.Message);
            return "+0%";
        }
    }

    /// <summary>
    /// Lấy danh sách lịch sử điểm danh của 1 lớp học phần
    /// </summary>
    [HttpGet("lophocphan/{lopHocPhanId:guid}/lichsu")]
    public async Task<IActionResult> GetLichSuDiemDanh(Guid lopHocPhanId)
    {
        try
        {
            var lichSus = await _context.LichSuDiemDanhs
                .Where(ls => ls.LopHocPhanId == lopHocPhanId && (ls.TrangThai == "DaKetThuc" || ls.TrangThai == "DaChot"))
                .OrderByDescending(ls => ls.NgayDiemDanh)
                .Select(ls => new
                {
                    id = ls.Id,
                    ngayDiemDanh = ls.NgayDiemDanh.ToLocalTime().ToString("dd/MM/yyyy"),
                    caHoc = ls.CaHoc
                })
                .ToListAsync();

            return Ok(new { message = "Thành công", data = lichSus });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống", detail = ex.Message });
        }
    }

    /// <summary>
    /// Lấy chi tiết của 1 phiên điểm danh
    /// </summary>
    [HttpGet("lichsu/{id:guid}/chitiet")]
    public async Task<IActionResult> GetChiTietLichSu(Guid id)
    {
        try
        {
            var chiTiets = await _context.ChiTietDiemDanhs
                .Include(ct => ct.SinhVien)
                .Where(ct => ct.LichSuDiemDanhId == id)
                .Select(ct => new
                {
                    id = ct.Id,
                    maSV = ct.SinhVien!.MaSV,
                    hoTen = ct.SinhVien.HoTen,
                    trangThai = ct.TrangThai
                })
                .ToListAsync();

            return Ok(new { message = "Thành công", data = chiTiets });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống", detail = ex.Message });
        }
    }

    /// <summary>
    /// DELETE: api/diemdanh/lichsu/{id:guid}
    /// Xóa một phiên điểm danh cùng tất cả chi tiết điểm danh liên quan
    /// </summary>
    [HttpDelete("lichsu/{id:guid}")]
    public async Task<IActionResult> DeleteLichSuDiemDanh(Guid id)
    {
        try
        {
            var lichSu = await _context.LichSuDiemDanhs
                .Include(ls => ls.ChiTietDiemDanhs)
                .FirstOrDefaultAsync(ls => ls.Id == id);

            if (lichSu == null)
            {
                return NotFound(new { message = "Không tìm thấy phiên điểm danh" });
            }

            _context.ChiTietDiemDanhs.RemoveRange(lichSu.ChiTietDiemDanhs);
            _context.LichSuDiemDanhs.Remove(lichSu);
            await _context.SaveChangesAsync();

            return Ok(new { message = "Xóa phiên điểm danh thành công" });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Lỗi khi xóa phiên điểm danh {SessionId}", id);
            return StatusCode(500, new { message = "Lỗi hệ thống khi xóa phiên", detail = ex.Message });
        }
    }

    public class UpdateChiTietStatusRequest
    {
        public string TrangThai { get; set; } = string.Empty;
    }

    /// <summary>
    /// Cập nhật trạng thái điểm danh của 1 sinh viên trong 1 phiên
    /// </summary>
    [HttpPut("chitiet/{id:guid}")]
    public async Task<IActionResult> UpdateChiTietDiemDanh(Guid id, [FromBody] UpdateChiTietStatusRequest request)
    {
        try
        {
            var chiTiet = await _context.ChiTietDiemDanhs
                .Include(ct => ct.LichSuDiemDanh)
                .FirstOrDefaultAsync(ct => ct.Id == id);

            if (chiTiet == null) return NotFound(new { message = "Không tìm thấy chi tiết điểm danh" });

            // Cập nhật trạng thái và số tiết vắng
            chiTiet.TrangThai = request.TrangThai;
            var isPresentOrLate = request.TrangThai.Equals("Có mặt", StringComparison.OrdinalIgnoreCase)
                               || request.TrangThai.Equals("Present", StringComparison.OrdinalIgnoreCase)
                               || request.TrangThai.Equals("Đi muộn", StringComparison.OrdinalIgnoreCase)
                               || request.TrangThai.Equals("Late", StringComparison.OrdinalIgnoreCase);

            chiTiet.SoTietVang = isPresentOrLate ? 0 : 4;
            chiTiet.ThoiGianGhiNhan = DateTime.UtcNow;

            await _context.SaveChangesAsync();

            return Ok(new { message = "Cập nhật thành công", newStatus = chiTiet.TrangThai, soTietVang = chiTiet.SoTietVang });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống", detail = ex.Message });
        }
    }

    public class ManualUpdateStatusRequest
    {
        public Guid LopHocPhanId { get; set; }
        public string MaSV { get; set; } = string.Empty;
        public string Status { get; set; } = string.Empty;
    }

    /// <summary>
    /// POST: api/diemdanh/manual-update
    /// Cập nhật điểm danh thủ công 1 chạm cho 1 sinh viên trong ngày hôm nay.
    /// </summary>
    [HttpPost("manual-update")]
    public async Task<IActionResult> ManualUpdateStatus([FromBody] ManualUpdateStatusRequest request)
    {
        try
        {
            var today = DateTime.UtcNow.AddHours(7).Date;
            var lichSu = await _context.LichSuDiemDanhs
                .Include(ls => ls.ChiTietDiemDanhs)
                .ThenInclude(ct => ct.SinhVien)
                .FirstOrDefaultAsync(ls => ls.LopHocPhanId == request.LopHocPhanId && ls.NgayDiemDanh.Date == today);

            // Nếu chưa có phiên điểm danh nào hôm nay, gọi SaveLichSuDiemDanhAsync để tạo mới với danh sách rỗng
            if (lichSu == null)
            {
                await SaveLichSuDiemDanhAsync(new List<string>(), request.LopHocPhanId.ToString());
                lichSu = await _context.LichSuDiemDanhs
                    .Include(ls => ls.ChiTietDiemDanhs)
                    .ThenInclude(ct => ct.SinhVien)
                    .FirstOrDefaultAsync(ls => ls.LopHocPhanId == request.LopHocPhanId && ls.NgayDiemDanh.Date == today);
            }

            if (lichSu == null) return StatusCode(500, new { message = "Không thể tạo phiên điểm danh" });

            var chiTiet = lichSu.ChiTietDiemDanhs.FirstOrDefault(ct => ct.SinhVien != null && ct.SinhVien.MaSV == request.MaSV);
            if (chiTiet == null) return NotFound(new { message = "Không tìm thấy sinh viên trong danh sách điểm danh" });

            chiTiet.TrangThai = request.Status == "Present" ? "Có mặt" : (request.Status == "Late" ? "Đi muộn" : "Vắng mặt");
            chiTiet.SoTietVang = request.Status == "Present" ? 0 : 4;
            chiTiet.ThoiGianGhiNhan = DateTime.UtcNow;

            await _context.SaveChangesAsync();
            return Ok(new { message = "Cập nhật thành công", newStatus = chiTiet.TrangThai });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống", detail = ex.Message });
        }
    }

    /// <summary>
    /// GET: api/diemdanh/{classCode}/thong-ke
    /// Thống kê chuyên cần của lớp học phần
    /// </summary>
    [HttpGet("{classCode}/thong-ke")]
    public async Task<IActionResult> GetThongKeChuyenCan(string classCode, [FromQuery] DateTime? date)
    {
        try
        {
            if (!Guid.TryParse(classCode, out Guid lopHocPhanId))
            {
                return BadRequest(new { message = "Mã lớp không hợp lệ." });
            }

            var lopHocPhan = await _context.LopHocPhans.FindAsync(lopHocPhanId);
            if (lopHocPhan == null) return NotFound(new { message = "Không tìm thấy lớp học phần." });

            var sessionQuery = _context.LichSuDiemDanhs
                .Where(ls => ls.LopHocPhanId == lopHocPhanId && ls.TrangThai == "DaKetThuc");

            if (date.HasValue)
            {
                sessionQuery = sessionQuery.Where(ls => ls.NgayDiemDanh.Date == date.Value.Date);
            }

            var totalSessions = await sessionQuery.CountAsync();
            var sessionIds = await sessionQuery.Select(ls => ls.Id).ToListAsync();

            var stats = await _context.SinhVien_LopHocPhans
                .Where(sl => sl.LopHocPhanId == lopHocPhanId)
                .Select(sl => new
                {
                    maSV = sl.SinhVien!.MaSV,
                    hoTen = sl.SinhVien.HoTen,
                    soBuoiCoMat = sl.SinhVien.ChiTietDiemDanhs.Count(ct =>
                        sessionIds.Contains(ct.LichSuDiemDanhId) &&
                        (ct.TrangThai == "Có mặt" || ct.TrangThai == "Present")),
                    soBuoiVang = sl.SinhVien.ChiTietDiemDanhs.Count(ct =>
                        sessionIds.Contains(ct.LichSuDiemDanhId) &&
                        (ct.TrangThai == "Vắng mặt" || ct.TrangThai == "Absent")),
                    soBuoiDiMuon = sl.SinhVien.ChiTietDiemDanhs.Count(ct =>
                        sessionIds.Contains(ct.LichSuDiemDanhId) &&
                        (ct.TrangThai == "Đi muộn" || ct.TrangThai == "Late")),
                    soBuoiCoPhep = sl.SinhVien.ChiTietDiemDanhs.Count(ct =>
                        sessionIds.Contains(ct.LichSuDiemDanhId) &&
                        (ct.TrangThai == "Có phép" || ct.TrangThai == "Excused"))
                })
                .ToListAsync();

            var result = stats.Select(s => new
            {
                s.maSV,
                s.hoTen,
                s.soBuoiCoMat,
                s.soBuoiVang,
                s.soBuoiDiMuon,
                s.soBuoiCoPhep,
                // Tỉ lệ chuyên cần = CoMat / (CoMat + Vang + DiMuon + CoPhep)
                tileChuyenCan = totalSessions > 0
                    ? Math.Round((double)s.soBuoiCoMat / totalSessions * 100, 1)
                    : 100.0
            }).ToList();

            return Ok(new
            {
                message = "Thành công",
                data = new
                {
                    totalSessions,
                    students = result
                }
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống", detail = ex.Message });
        }
    }

    [HttpGet("canh-bao/{userId:guid}")]
    public async Task<IActionResult> GetWarningListPaginated(Guid userId, [FromQuery] int page = 1, [FromQuery] int pageSize = 10)
    {
        try
        {
            var lopHocPhans = await _context.LopHocPhans
                .Where(l => l.GiangVienId == userId && l.IsActive)
                .Select(l => l.Id)
                .ToListAsync();

            if (!lopHocPhans.Any())
            {
                return Ok(new
                {
                    message = "Thành công",
                    data = new List<object>(),
                    totalPages = 0,
                    totalCount = 0
                });
            }

            var query = _context.SinhVien_LopHocPhans
                .Where(sl => lopHocPhans.Contains(sl.LopHocPhanId))
                .Select(sl => new
                {
                    studentName = sl.SinhVien != null ? sl.SinhVien.HoTen : "Unknown",
                    studentId = sl.SinhVien != null ? sl.SinhVien.MaSV : "Unknown",
                    className = sl.LopHocPhan != null ? sl.LopHocPhan.MaLop : "Unknown",
                    absentSessions = sl.SinhVien!.ChiTietDiemDanhs.Count(ct => ct.LichSuDiemDanh!.LopHocPhanId == sl.LopHocPhanId && (ct.TrangThai == "Vắng mặt" || ct.TrangThai == "Absent"))
                })
                .Where(x => x.absentSessions >= 1)
                .OrderByDescending(x => x.absentSessions);

            var totalCount = await query.CountAsync();
            var totalPages = (int)Math.Ceiling(totalCount / (double)pageSize);

            var items = await query
                .Skip((page - 1) * pageSize)
                .Take(pageSize)
                .ToListAsync();

            return Ok(new
            {
                message = "Lấy danh sách cảnh báo thành công",
                data = items,
                totalPages,
                totalCount
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi khi lấy danh sách cảnh báo", detail = ex.Message });
        }
    }
}

