using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Backend.Models;

public class SinhVien_LopHocPhan
{
    [Required]
    public Guid SinhVienId { get; set; }

    [Required]
    public Guid LopHocPhanId { get; set; }

    public int TongSoBuoiVang { get; set; } = 0;

    [Required]
    [StringLength(50)]
    public string TrangThai { get; set; } = "Eligible";

    // Navigation Properties
    [ForeignKey(nameof(SinhVienId))]
    public SinhVien? SinhVien { get; set; }

    [ForeignKey(nameof(LopHocPhanId))]
    public LopHocPhan? LopHocPhan { get; set; }
}
