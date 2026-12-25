using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Backend.Models;

public class LichSuDiemDanh
{
    [Key]
    public Guid Id { get; set; } = Guid.NewGuid();

    [Required]
    public Guid LopHocPhanId { get; set; }

    public DateTime NgayDiemDanh { get; set; } = DateTime.UtcNow;

    public int CaHoc { get; set; }

    public string? HinhAnhChungMinhUrl { get; set; }

    [StringLength(50)]
    public string TrangThai { get; set; } = "DaKetThuc"; // "DangMo", "DaKetThuc"

    // Navigation Properties
    [ForeignKey(nameof(LopHocPhanId))]
    public LopHocPhan? LopHocPhan { get; set; }

    public ICollection<ChiTietDiemDanh> ChiTietDiemDanhs { get; set; } = new List<ChiTietDiemDanh>();
}
