using System.ComponentModel.DataAnnotations;

namespace Backend.DTOs;

/// <summary>
/// DTO gửi lên khi người dùng thực hiện đăng nhập.
/// </summary>
public class LoginRequestDto
{
    [Required(ErrorMessage = "Email không được để trống.")]
    [EmailAddress(ErrorMessage = "Email không đúng định dạng.")]
    [StringLength(100, ErrorMessage = "Email tối đa 100 ký tự.")]
    public string Email { get; set; } = string.Empty;

    [Required(ErrorMessage = "Mật khẩu không được để trống.")]
    [DataType(DataType.Password)]
    public string Password { get; set; } = string.Empty;
}

/// <summary>
/// Thông tin người dùng trả về sau khi đăng nhập thành công.
/// </summary>
public class UserInfoDto
{
    public Guid Id { get; set; }
    public string Code { get; set; } = string.Empty; // MaGV hoặc MaSV
    public string HoTen { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string Role { get; set; } = string.Empty; // "Lecturer" hoặc "Student"
}

/// <summary>
/// DTO trả về kết quả đăng nhập gồm JWT Token và thông tin người dùng.
/// </summary>
public class LoginResponseDto
{
    public string Token { get; set; } = string.Empty;
    /// <summary>Refresh Token hạn 7 ngày, dùng để lấy Access Token mới khi hết hạn.</summary>
    public string? RefreshToken { get; set; }
    public UserInfoDto ThongTinUser { get; set; } = new UserInfoDto();
}
