using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Backend.Models;

public class LopHocPhan
{
    [Key]
    public Guid Id { get; set; } = Guid.NewGuid();

    [Required]
    public Guid HocKyId { get; set; }

    [Required]
    public Guid GiangVienId { get; set; }

    [Required]
    [StringLength(20)]
    public string MaLop { get; set; } = string.Empty;

    [Required]
    [StringLength(150)]
    public string TenMonHoc { get; set; } = string.Empty;

    [StringLength(50)]
    public string TenLop { get; set; } = string.Empty;

    [Required]
    [StringLength(50)]
    public string PhongHoc { get; set; } = string.Empty;

    [Required]
    [StringLength(100)]
    public string ThoiGianHoc { get; set; } = string.Empty;

    public bool IsActive { get; set; } = true;

    // Navigation Properties
    [ForeignKey(nameof(HocKyId))]
    public HocKy? HocKy { get; set; }

    [ForeignKey(nameof(GiangVienId))]
    public GiangVien? GiangVien { get; set; }

    public ICollection<SinhVien_LopHocPhan> SinhVien_LopHocPhans { get; set; } = new List<SinhVien_LopHocPhan>();
    public ICollection<LichSuDiemDanh> LichSuDiemDanhs { get; set; } = new List<LichSuDiemDanh>();
    public ICollection<DonXinNghi> DonXinNghis { get; set; } = new List<DonXinNghi>();
}
