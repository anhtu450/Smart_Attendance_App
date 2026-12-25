using System.ComponentModel.DataAnnotations;

namespace Backend.DTOs;

/// <summary>
/// DTO nhận Firebase ID Token từ client để xác thực đăng nhập bằng Google.
/// Client phải gửi token này sau khi đã sign-in thành công với Firebase Auth.
/// Backend sẽ dùng Firebase Admin SDK để verify token trước khi cấp JWT hệ thống.
/// </summary>
public class GoogleLoginRequestDto
{
    [Required(ErrorMessage = "Firebase ID Token không được để trống.")]
    public string IdToken { get; set; } = string.Empty;
}
