using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Backend.Models;

public class DonXinNghi
{
    [Key]
    public Guid Id { get; set; } = Guid.NewGuid();

    [Required]
    public Guid SinhVienId { get; set; }

    [Required]
    public Guid LopHocPhanId { get; set; }

    public DateTime NgayXinNghi { get; set; }

    [Required]
    [StringLength(500)]
    public string LyDo { get; set; } = string.Empty;

    public string? MinhChungUrl { get; set; }

    [Required]
    [StringLength(20)]
    public string TrangThaiDuyet { get; set; } = "Pending"; // "Pending", "Approved", "Rejected"

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    // Navigation Properties
    [ForeignKey(nameof(SinhVienId))]
    public SinhVien? SinhVien { get; set; }

    [ForeignKey(nameof(LopHocPhanId))]
    public LopHocPhan? LopHocPhan { get; set; }
}
