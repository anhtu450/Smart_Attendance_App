using System.ComponentModel.DataAnnotations;

namespace Backend.Models;

public class SinhVien
{
    [Key]
    public Guid Id { get; set; } = Guid.NewGuid();

    [Required]
    [StringLength(20)]
    public string MaSV { get; set; } = string.Empty;

    [Required]
    [StringLength(100)]
    public string HoTen { get; set; } = string.Empty;

    [Required]
    [StringLength(100)]
    [EmailAddress]
    public string Email { get; set; } = string.Empty;

    [Required]
    public string PasswordHash { get; set; } = string.Empty;

    [Required]
    [StringLength(20)]
    public string Role { get; set; } = "Student";

    /// <summary>
    /// Stores 128d vector JSON string from Python AI
    /// </summary>
    public string? FaceEncodings { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    /// <summary>Refresh Token dùng để cấp lại Access Token mới khi hết hạn.</summary>
    public string? RefreshToken { get; set; }

    /// <summary>Thời điểm hết hạn của Refresh Token hiện tại.</summary>
    public DateTime? RefreshTokenExpiryTime { get; set; }

    /// <summary>Token Firebase Cloud Messaging dùng để nhận Push Notification.</summary>
    public string? FcmToken { get; set; }

    // Navigation Properties
    public ICollection<SinhVien_LopHocPhan> SinhVien_LopHocPhans { get; set; } = new List<SinhVien_LopHocPhan>();
    public ICollection<ChiTietDiemDanh> ChiTietDiemDanhs { get; set; } = new List<ChiTietDiemDanh>();
    public ICollection<DonXinNghi> DonXinNghis { get; set; } = new List<DonXinNghi>();
}
