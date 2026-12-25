using System.ComponentModel.DataAnnotations;

namespace Backend.Models;

public class HocKy
{
    [Key]
    public Guid Id { get; set; } = Guid.NewGuid();

    [Required]
    [StringLength(50)]
    public string TenHocKy { get; set; } = string.Empty;

    [Required]
    [StringLength(20)]
    public string NamHoc { get; set; } = string.Empty;

    public bool IsActive { get; set; } = true;

    // Navigation Properties
    public ICollection<LopHocPhan> LopHocPhans { get; set; } = new List<LopHocPhan>();
}
