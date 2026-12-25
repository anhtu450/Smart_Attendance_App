using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Backend.Models;

public class ChiTietDiemDanh
{
    [Key]
    public Guid Id { get; set; } = Guid.NewGuid();

    [Required]
    public Guid LichSuDiemDanhId { get; set; }

    [Required]
    public Guid SinhVienId { get; set; }

    [Required]
    [StringLength(20)]
    public string TrangThai { get; set; } = "Present"; // "Present", "Absent", "Excused", "Late"

    public int SoTietVang { get; set; } = 0;

    public DateTime ThoiGianGhiNhan { get; set; } = DateTime.UtcNow;

    // Navigation Properties
    [ForeignKey(nameof(LichSuDiemDanhId))]
    public LichSuDiemDanh? LichSuDiemDanh { get; set; }

    [ForeignKey(nameof(SinhVienId))]
    public SinhVien? SinhVien { get; set; }
}
