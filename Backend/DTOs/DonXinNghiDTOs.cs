using System.ComponentModel.DataAnnotations;

namespace Backend.DTOs;

/// <summary>
/// DTO gửi đơn xin nghỉ của sinh viên.
/// </summary>
public class SubmitDonXinNghiDto
{
    [Required(ErrorMessage = "SinhVienId không được để trống.")]
    public Guid SinhVienId { get; set; }

    [Required(ErrorMessage = "LopHocPhanId không được để trống.")]
    public Guid LopHocPhanId { get; set; }

    public DateTime? NgayXinNghi { get; set; }

    [Required(ErrorMessage = "Lý do không được để trống.")]
    [StringLength(500, ErrorMessage = "Lý do tối đa 500 ký tự.")]
    public string LyDo { get; set; } = string.Empty;

    public string? MinhChungUrl { get; set; }
}

/// <summary>
/// DTO gửi đơn xin nghỉ của sinh viên qua MaSV (dùng cho web form).
/// </summary>
public class SubmitDonXinNghiByMaSVDto
{
    [Required(ErrorMessage = "Mã sinh viên không được để trống.")]
    public string MaSV { get; set; } = string.Empty;

    [Required(ErrorMessage = "LopHocPhanId không được để trống.")]
    public Guid LopHocPhanId { get; set; }

    public DateTime? NgayXinNghi { get; set; }

    [Required(ErrorMessage = "Lý do không được để trống.")]
    [StringLength(500, ErrorMessage = "Lý do tối đa 500 ký tự.")]
    public string LyDo { get; set; } = string.Empty;

    public string? MinhChungUrl { get; set; }

    public string Token { get; set; } = string.Empty;
}

/// <summary>
/// DTO duyệt hoặc từ chối đơn xin nghỉ của giảng viên.
/// </summary>
public class ApproveDonXinNghiDto
{
    [Required(ErrorMessage = "Trạng thái mới không được để trống.")]
    [RegularExpression("^(DaDuyet|TuChoi|ChoDuyet|Approved|Rejected|Pending)$", ErrorMessage = "Trạng thái không hợp lệ. Phải là: DaDuyet hoặc TuChoi.")]
    public string TrangThaiMoi { get; set; } = "DaDuyet";
}
