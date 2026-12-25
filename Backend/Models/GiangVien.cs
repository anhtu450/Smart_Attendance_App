using System.ComponentModel.DataAnnotations;

namespace Backend.Models;

public class GiangVien
{
    [Key]
    public Guid Id { get; set; } = Guid.NewGuid();

    [Required]
    [StringLength(20)]
    public string MaGV { get; set; } = string.Empty;

    [Required]
    [StringLength(100)]
    public string HoTen { get; set; } = string.Empty;

    [Required]
    [StringLength(100)]
    [EmailAddress]
    public string Email { get; set; } = string.Empty;

    [Required]
    [StringLength(20)]
    public string Role { get; set; } = "Lecturer";

    [Required]
    public string PasswordHash { get; set; } = string.Empty;

    [Required]
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    /// <summary>Refresh Token dùng để cấp lại Access Token mới khi hết hạn.</summary>
    public string? RefreshToken { get; set; }

    /// <summary>Thời điểm hết hạn của Refresh Token hiện tại.</summary>
    public DateTime? RefreshTokenExpiryTime { get; set; }

    /// <summary>Token Firebase Cloud Messaging dùng để nhận Push Notification.</summary>
    public string? FcmToken { get; set; }

    // Navigation Properties
    public ICollection<LopHocPhan> LopHocPhans { get; set; } = new List<LopHocPhan>();
}
