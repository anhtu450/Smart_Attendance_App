using System.ComponentModel.DataAnnotations;

namespace Backend.DTOs;

/// <summary>
/// DTO gửi lên để mở 1 phiên điểm danh mới cho lớp học phần.
/// </summary>
public class OpenSessionRequestDto
{
    [Required(ErrorMessage = "Lớp học phần không được để trống.")]
    public Guid LopHocPhanId { get; set; }

    [Range(1, 12, ErrorMessage = "Ca học phải từ 1 đến 12.")]
    public int CaHoc { get; set; } = 1;

    public string? HinhAnhChungMinhUrl { get; set; }
}

public class UpdateAttendanceRequestDto
{
    [Required]
    public Guid LopHocPhanId { get; set; }
    
    [Required]
    public string MaSV { get; set; } = string.Empty;
    
    [Required]
    public int TongSoBuoiVang { get; set; }
}

/// <summary>
/// Chi tiết trạng thái điểm danh từng sinh viên khi gửi Yêu cầu điểm danh.
/// </summary>
public class ChiTietDiemDanhItemDto
{
    [Required(ErrorMessage = "Mã sinh viên hoặc Id sinh viên không được để trống.")]
    public string MaSV { get; set; } = string.Empty;

    public Guid SinhVienId { get; set; }

    [Required(ErrorMessage = "Trạng thái điểm danh không được để trống.")]
    [RegularExpression("^(Present|Absent|Excused|Late)$", ErrorMessage = "Trạng thái phải là: Present, Absent, Excused, hoặc Late.")]
    public string TrangThai { get; set; } = "Present";
}

/// <summary>
/// DTO gửi từ Client/AI Server lên để lưu thông tin buổi điểm danh.
/// </summary>
public class DiemDanhRequestDto
{
    [Required(ErrorMessage = "Lớp học phần không được để trống.")]
    public Guid LopHocPhanId { get; set; }

    [Range(1, 12, ErrorMessage = "Ca học phải từ 1 đến 12.")]
    public int CaHoc { get; set; }

    public DateTime NgayDiemDanh { get; set; } = DateTime.UtcNow;

    public string? HinhAnhChungMinhUrl { get; set; }

    [Required(ErrorMessage = "Danh sách điểm danh không được để trống.")]
    [MinLength(1, ErrorMessage = "Danh sách điểm danh phải có ít nhất 1 sinh viên.")]
    public List<ChiTietDiemDanhItemDto> DanhSachDiemDanh { get; set; } = new List<ChiTietDiemDanhItemDto>();
}

/// <summary>
/// Chi tiết trạng thái điểm danh của từng sinh viên trong kết quả trả về.
/// </summary>
public class ChiTietDiemDanhResponseDto
{
    public Guid Id { get; set; }
    public Guid SinhVienId { get; set; }
    public string MaSV { get; set; } = string.Empty;
    public string HoTen { get; set; } = string.Empty;
    public string TrangThai { get; set; } = string.Empty; // Present, Absent, Excused, Late
    public DateTime ThoiGianGhiNhan { get; set; }
}

/// <summary>
/// DTO trả về lịch sử buổi điểm danh kèm thống kê tổng số vắng / có mặt / phép / trễ.
/// </summary>
public class LichSuDiemDanhResponseDto
{
    public Guid Id { get; set; }
    public Guid LopHocPhanId { get; set; }
    public string MaLop { get; set; } = string.Empty;
    public string TenMonHoc { get; set; } = string.Empty;
    public DateTime NgayDiemDanh { get; set; }
    public int CaHoc { get; set; }
    public string? HinhAnhChungMinhUrl { get; set; }

    // Thống kê số lượng
    public int TongSoSinhVien { get; set; }
    public int TongSoCoMat { get; set; } // Present
    public int TongSoVang { get; set; }  // Absent
    public int TongSoPhep { get; set; }  // Excused
    public int TongSoTre { get; set; }   // Late

    public List<ChiTietDiemDanhResponseDto> ChiTietDiemDanhs { get; set; } = new List<ChiTietDiemDanhResponseDto>();
}
