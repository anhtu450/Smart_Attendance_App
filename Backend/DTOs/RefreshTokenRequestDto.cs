namespace Backend.DTOs;

/// <summary>
/// DTO nhận yêu cầu làm mới Access Token từ client.
/// </summary>
public class RefreshTokenRequestDto
{
    /// <summary>Access Token đã hết hạn (hoặc sắp hết hạn).</summary>
    public string AccessToken { get; set; } = string.Empty;

    /// <summary>Refresh Token còn hiệu lực, dùng để xác thực và cấp token mới.</summary>
    public string RefreshToken { get; set; } = string.Empty;
}
