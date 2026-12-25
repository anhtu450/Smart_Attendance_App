using Backend.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;

namespace Backend.Controllers;

[Authorize]
[ApiController]
[Route("api/[controller]")]
public class ThongBaoController : ControllerBase
{
    private readonly ApplicationDbContext _context;

    public ThongBaoController(ApplicationDbContext context)
    {
        _context = context;
    }

    /// <summary>
    /// GET: api/ThongBao
    /// Lấy danh sách thông báo của giảng viên đang đăng nhập.
    /// </summary>
    [HttpGet]
    public async Task<IActionResult> GetNotifications()
    {
        var userIdString = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (string.IsNullOrEmpty(userIdString) || !Guid.TryParse(userIdString, out Guid userId))
        {
            return Unauthorized(new { message = "Không xác định được người dùng." });
        }

        try
        {
            var notifications = await _context.ThongBaos
                .Where(t => t.GiangVienId == userId)
                .OrderByDescending(t => t.NgayTao)
                .Select(t => new
                {
                    t.Id,
                    t.TieuDe,
                    t.NoiDung,
                    t.DaDoc,
                    t.NgayTao
                })
                .ToListAsync();

            return Ok(new { success = true, data = notifications });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống.", error = ex.Message });
        }
    }

    /// <summary>
    /// GET: api/ThongBao/unread-count
    /// Lấy số lượng thông báo chưa đọc của giảng viên (siêu nhẹ cho polling).
    /// </summary>
    [HttpGet("unread-count")]
    public async Task<IActionResult> GetUnreadCount()
    {
        var userIdString = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (string.IsNullOrEmpty(userIdString) || !Guid.TryParse(userIdString, out Guid userId))
        {
            return Unauthorized(new { message = "Không xác định được người dùng." });
        }

        try
        {
            var count = await _context.ThongBaos
                .Where(t => t.GiangVienId == userId && !t.DaDoc)
                .CountAsync();

            return Ok(new { success = true, unreadCount = count });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống.", error = ex.Message });
        }
    }

    /// <summary>
    /// PUT: api/ThongBao/{id}/read
    /// Đánh dấu một thông báo là đã đọc.
    /// </summary>
    [HttpPut("{id:guid}/read")]
    public async Task<IActionResult> MarkAsRead(Guid id)
    {
        var userIdString = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (string.IsNullOrEmpty(userIdString) || !Guid.TryParse(userIdString, out Guid userId))
        {
            return Unauthorized(new { message = "Không xác định được người dùng." });
        }

        try
        {
            var thongBao = await _context.ThongBaos.FirstOrDefaultAsync(t => t.Id == id && t.GiangVienId == userId);
            if (thongBao == null)
            {
                return NotFound(new { message = "Không tìm thấy thông báo." });
            }

            thongBao.DaDoc = true;
            await _context.SaveChangesAsync();

            return Ok(new { success = true, message = "Đã đánh dấu đọc." });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống.", error = ex.Message });
        }
    }

    /// <summary>
    /// PUT: api/ThongBao/read-all
    /// Đánh dấu tất cả thông báo là đã đọc.
    /// </summary>
    [HttpPut("read-all")]
    public async Task<IActionResult> MarkAllAsRead()
    {
        var userIdString = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (string.IsNullOrEmpty(userIdString) || !Guid.TryParse(userIdString, out Guid userId))
        {
            return Unauthorized(new { message = "Không xác định được người dùng." });
        }

        try
        {
            var unreadNotifications = await _context.ThongBaos
                .Where(t => t.GiangVienId == userId && !t.DaDoc)
                .ToListAsync();

            if (unreadNotifications.Any())
            {
                foreach (var tb in unreadNotifications)
                {
                    tb.DaDoc = true;
                }
                await _context.SaveChangesAsync();
            }

            return Ok(new { success = true, message = "Đã đánh dấu đọc tất cả." });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống.", error = ex.Message });
        }
    }
}
