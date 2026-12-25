using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Backend.Models;

public class ThongBao
{
    [Key]
    public Guid Id { get; set; } = Guid.NewGuid();

    [Required]
    public Guid GiangVienId { get; set; }

    [ForeignKey("GiangVienId")]
    public GiangVien? GiangVien { get; set; }

    [Required]
    [StringLength(200)]
    public string TieuDe { get; set; } = string.Empty;

    [Required]
    [StringLength(1000)]
    public string NoiDung { get; set; } = string.Empty;

    public bool DaDoc { get; set; } = false;

    public DateTime NgayTao { get; set; } = DateTime.UtcNow;
}
