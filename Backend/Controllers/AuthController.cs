using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using System.Security.Cryptography;
using System.Text;
using Backend.Data;
using Backend.DTOs;
using Backend.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;

namespace Backend.Controllers;

[ApiController]
[Route("api/[controller]")]
public class AuthController : ControllerBase
{
    private readonly ApplicationDbContext _context;
    private readonly IConfiguration _configuration;

    public AuthController(ApplicationDbContext context, IConfiguration configuration)
    {
        _context = context;
        _configuration = configuration;
    }

    /// <summary>
    /// POST: api/auth/google-login
    /// Xác thực đăng nhập bằng Google thông qua Firebase ID Token.
    ///
    /// Luồng hoạt động bảo mật:
    ///   1. Client (Flutter) → Google Sign-In → Firebase Auth → lấy Firebase ID Token
    ///   2. Client gửi Firebase ID Token lên endpoint này
    ///   3. Backend dùng Firebase Admin SDK để xác minh token
    ///      (kiểm tra chữ ký, hạn sử dụng, issuer — không thể giả mạo)
    ///   4. Lấy email từ token đã xác minh → tra DB
    ///   5. Nếu email tồn tại → cấp JWT hệ thống. Nếu không → 403 Forbidden.
    /// </summary>
    [HttpPost("google-login")]
    public async Task<IActionResult> GoogleLogin([FromBody] GoogleLoginRequestDto request)
    {
        if (!ModelState.IsValid)
        {
            return BadRequest(ModelState);
        }

        try
        {
            // ── BƯỚC 1: XÁC MINH FIREBASE ID TOKEN ──────────────────────────
            // Dùng Firebase Admin SDK (đã khởi tạo trong Program.cs) để verify.
            // Nếu token giả mạo, hết hạn, hoặc sai issuer → exception được ném ra.
            FirebaseAdmin.Auth.FirebaseToken decodedToken;
            try
            {
                decodedToken = await FirebaseAdmin.Auth.FirebaseAuth.DefaultInstance
                    .VerifyIdTokenAsync(request.IdToken);
            }
            catch (FirebaseAdmin.Auth.FirebaseAuthException ex)
            {
                return StatusCode(401, new
                {
                    message = "Firebase ID Token không hợp lệ hoặc đã hết hạn.",
                    detail = ex.Message
                });
            }

            // ── BƯỚC 2: LẤY EMAIL TỪ TOKEN ĐÃ XÁC MINH ────────────────────
            // Email lấy từ decoded token — đã được Google/Firebase ký, không thể giả mạo.
            var email = decodedToken.Claims.TryGetValue("email", out var emailClaim)
                ? emailClaim?.ToString()
                : null;

            if (string.IsNullOrEmpty(email))
            {
                return BadRequest(new
                {
                    message = "Không tìm thấy thông tin email trong Firebase Token."
                });
            }

            // ── BƯỚC 3: TRA CỨU TÀI KHOẢN TRONG CSDL ──────────────────────
            // Chỉ cho phép tài khoản đã được quản trị viên tạo sẵn đăng nhập.
            // Hệ thống KHÔNG tự động tạo tài khoản mới từ Google Sign-In.

            // Kiểm tra Giảng viên
            var giangVien = await _context.GiangViens
                .FirstOrDefaultAsync(g => g.Email.ToLower() == email.ToLower());

            if (giangVien != null)
            {
                var jwtToken = GenerateJwtToken(
                    giangVien.Id, giangVien.MaGV, giangVien.HoTen, giangVien.Email, giangVien.Role);

                // Tạo và lưu Refresh Token (hạn 7 ngày)
                var refreshToken = GenerateRefreshToken();
                giangVien.RefreshToken = refreshToken;
                giangVien.RefreshTokenExpiryTime = DateTime.UtcNow.AddDays(7);
                await _context.SaveChangesAsync();

                return Ok(new
                {
                    message = "Đăng nhập Google thành công.",
                    data = new LoginResponseDto
                    {
                        Token = jwtToken,
                        RefreshToken = refreshToken,
                        ThongTinUser = new UserInfoDto
                        {
                            Id = giangVien.Id,
                            Code = giangVien.MaGV,
                            HoTen = giangVien.HoTen,
                            Email = giangVien.Email,
                            Role = giangVien.Role
                        }
                    }
                });
            }

            // Kiểm tra Sinh viên
            var sinhVien = await _context.SinhViens
                .FirstOrDefaultAsync(s => s.Email.ToLower() == email.ToLower());

            if (sinhVien != null)
            {
                var jwtToken = GenerateJwtToken(
                    sinhVien.Id, sinhVien.MaSV, sinhVien.HoTen, sinhVien.Email, sinhVien.Role);

                // Tạo và lưu Refresh Token (hạn 7 ngày)
                var refreshToken = GenerateRefreshToken();
                sinhVien.RefreshToken = refreshToken;
                sinhVien.RefreshTokenExpiryTime = DateTime.UtcNow.AddDays(7);
                await _context.SaveChangesAsync();

                return Ok(new
                {
                    message = "Đăng nhập Google thành công.",
                    data = new LoginResponseDto
                    {
                        Token = jwtToken,
                        RefreshToken = refreshToken,
                        ThongTinUser = new UserInfoDto
                        {
                            Id = sinhVien.Id,
                            Code = sinhVien.MaSV,
                            HoTen = sinhVien.HoTen,
                            Email = sinhVien.Email,
                            Role = sinhVien.Role
                        }
                    }
                });
            }

            // ── BƯỚC 4: TÀI KHOẢN CHƯA ĐƯỢC CẤP PHÉP ──────────────────────
            // Firebase Token hợp lệ, nhưng email chưa có trong hệ thống → từ chối.
            return StatusCode(403, new
            {
                message = $"Tài khoản '{email}' chưa được cấp quyền truy cập hệ thống. Vui lòng liên hệ quản trị viên.",
                email
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                message = "Lỗi hệ thống trong quá trình xác thực.",
                detail = ex.Message
            });
        }
    }

    /// <summary>
    /// Tạo JWT Token hệ thống với HMAC-SHA256 signature và các Claims cần thiết.
    /// SecretKey phải được cấu hình trong appsettings.json hoặc biến môi trường.
    /// </summary>
    private string GenerateJwtToken(Guid id, string code, string hoTen, string email, string role)
    {
        var jwtSettings = _configuration.GetSection("JwtSettings");
        var secretKey = jwtSettings["SecretKey"]
            ?? throw new InvalidOperationException("JWT SecretKey chưa được cấu hình trong appsettings.");
        var issuer = jwtSettings["Issuer"];
        var audience = jwtSettings["Audience"];
        // Access Token hạn 1 giờ (ngắn) — Refresh Token sẽ giải quyết việc re-auth
        var expiryInHours = double.TryParse(jwtSettings["ExpiryInDays"], out double days) ? days * 24 : 24;

        var claims = new[]
        {
            new Claim(ClaimTypes.NameIdentifier, id.ToString()),
            new Claim(ClaimTypes.Name, hoTen),
            new Claim(ClaimTypes.Email, email),
            new Claim(ClaimTypes.Role, role),
            new Claim("Code", code)
        };

        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(secretKey));
        var creds = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);

        var token = new JwtSecurityToken(
            issuer: issuer,
            audience: audience,
            claims: claims,
            expires: DateTime.UtcNow.AddHours(expiryInHours),
            signingCredentials: creds
        );

        return new JwtSecurityTokenHandler().WriteToken(token);
    }

    /// <summary>
    /// Sinh Refresh Token ngẫu nhiên dùng RandomNumberGenerator (an toàn hơn Guid).
    /// </summary>
    private static string GenerateRefreshToken()
    {
        var randomBytes = new byte[64];
        using var rng = RandomNumberGenerator.Create();
        rng.GetBytes(randomBytes);
        return Convert.ToBase64String(randomBytes);
    }

    /// <summary>
    /// POST: api/auth/refresh
    /// Nhận cặp (AccessToken, RefreshToken) từ client.
    /// Nếu RefreshToken hợp lệ và chưa hết hạn, cấp cặp token mới và lưu lại DB.
    /// </summary>
    [HttpPost("refresh")]
    public async Task<IActionResult> Refresh([FromBody] RefreshTokenRequestDto request)
    {
        if (string.IsNullOrWhiteSpace(request.AccessToken) || string.IsNullOrWhiteSpace(request.RefreshToken))
            return BadRequest(new { message = "AccessToken và RefreshToken không được để trống." });

        try
        {
            // Kiểm tra Giảng viên trước
            var giangVien = await _context.GiangViens
                .FirstOrDefaultAsync(g => g.RefreshToken == request.RefreshToken);

            if (giangVien != null)
            {
                if (giangVien.RefreshTokenExpiryTime == null || giangVien.RefreshTokenExpiryTime <= DateTime.UtcNow)
                    return StatusCode(401, new { message = "Refresh Token đã hết hạn. Vui lòng đăng nhập lại." });

                var newAccessToken = GenerateJwtToken(
                    giangVien.Id, giangVien.MaGV, giangVien.HoTen, giangVien.Email, giangVien.Role);
                var newRefreshToken = GenerateRefreshToken();

                giangVien.RefreshToken = newRefreshToken;
                giangVien.RefreshTokenExpiryTime = DateTime.UtcNow.AddDays(7);
                await _context.SaveChangesAsync();

                return Ok(new { token = newAccessToken, refreshToken = newRefreshToken });
            }

            // Kiểm tra Sinh viên
            var sinhVien = await _context.SinhViens
                .FirstOrDefaultAsync(s => s.RefreshToken == request.RefreshToken);

            if (sinhVien != null)
            {
                if (sinhVien.RefreshTokenExpiryTime == null || sinhVien.RefreshTokenExpiryTime <= DateTime.UtcNow)
                    return StatusCode(401, new { message = "Refresh Token đã hết hạn. Vui lòng đăng nhập lại." });

                var newAccessToken = GenerateJwtToken(
                    sinhVien.Id, sinhVien.MaSV, sinhVien.HoTen, sinhVien.Email, sinhVien.Role);
                var newRefreshToken = GenerateRefreshToken();

                sinhVien.RefreshToken = newRefreshToken;
                sinhVien.RefreshTokenExpiryTime = DateTime.UtcNow.AddDays(7);
                await _context.SaveChangesAsync();

                return Ok(new { token = newAccessToken, refreshToken = newRefreshToken });
            }

            return StatusCode(401, new { message = "Refresh Token không hợp lệ." });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { message = "Lỗi hệ thống khi làm mới token.", detail = ex.Message });
        }
    }

    /// <summary>
    /// Cập nhật FCM Token cho người dùng (Giảng viên hoặc Sinh viên) đang đăng nhập.
    /// Yêu cầu có JWT Access Token hợp lệ (Authorize).
    /// </summary>
    [Authorize]
    [HttpPost("update-fcm-token")]
    public async Task<IActionResult> UpdateFcmToken([FromBody] FcmTokenRequestDto request)
    {
        var userIdString = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (string.IsNullOrEmpty(userIdString) || !Guid.TryParse(userIdString, out Guid userId))
        {
            return Unauthorized(new { message = "Không xác định được người dùng." });
        }

        if (string.IsNullOrWhiteSpace(request.FcmToken))
        {
            return Ok(new { message = "Không có FCM token để cập nhật" });
        }

        // Tìm trực tiếp trong bảng Giảng viên trước
        var giangVien = await _context.GiangViens.FindAsync(userId);
        if (giangVien != null)
        {
            giangVien.FcmToken = request.FcmToken;
            await _context.SaveChangesAsync();
            return Ok(new { message = "Cập nhật FCM Token cho Giảng viên thành công." });
        }

        // Nếu không có thì tìm trong bảng Sinh viên
        var sinhVien = await _context.SinhViens.FindAsync(userId);
        if (sinhVien != null)
        {
            sinhVien.FcmToken = request.FcmToken;
            await _context.SaveChangesAsync();
            return Ok(new { message = "Cập nhật FCM Token cho Sinh viên thành công." });
        }

        return NotFound(new { message = "Không tìm thấy thông tin người dùng." });
    }
}
