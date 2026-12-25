using System.ComponentModel.DataAnnotations;

namespace Backend.DTOs;

/// <summary>
/// DTO thông tin sinh viên dùng để đọc/trả về dữ liệu (Read).
/// Không chứa PasswordHash để bảo mật.
/// </summary>
public class SinhVienDto
{
    public Guid Id { get; set; }

    public string MaSV { get; set; } = string.Empty;

    public string HoTen { get; set; } = string.Empty;

    public string Email { get; set; } = string.Empty;

    public string? FaceEncodings { get; set; }

    public DateTime CreatedAt { get; set; }
}

/// <summary>
/// DTO dùng để tạo mới một Sinh viên (Create).
/// Password sẽ được BCrypt hash trong Service trước khi lưu.
/// </summary>
public class CreateSinhVienDto
{
    [Required(ErrorMessage = "Mã sinh viên không được để trống.")]
    [StringLength(20, ErrorMessage = "Mã sinh viên tối đa 20 ký tự.")]
    public string MaSV { get; set; } = string.Empty;

    [Required(ErrorMessage = "Họ tên không được để trống.")]
    [StringLength(100, ErrorMessage = "Họ tên tối đa 100 ký tự.")]
    public string HoTen { get; set; } = string.Empty;

    [Required(ErrorMessage = "Email không được để trống.")]
    [EmailAddress(ErrorMessage = "Định dạng email không hợp lệ.")]
    [StringLength(100, ErrorMessage = "Email tối đa 100 ký tự.")]
    public string Email { get; set; } = string.Empty;

    [Required(ErrorMessage = "Mật khẩu không được để trống.")]
    [MinLength(6, ErrorMessage = "Mật khẩu phải có ít nhất 6 ký tự.")]
    public string Password { get; set; } = string.Empty;

    /// <summary>
    /// Chuỗi JSON chứa 128d face encoding vector từ Python AI (tùy chọn).
    /// Nếu FaceImage được truyền lên, Service sẽ tự gọi AI để lấy encoding.
    /// </summary>
    public string? FaceEncodings { get; set; }
}

/// <summary>
/// Request model dùng cho endpoint POST /api/sinhvien (multipart/form-data).
/// Hỗ trợ upload ảnh khuôn mặt trực tiếp — Service sẽ tự gọi Python AI để lấy encoding.
/// Sử dụng [FromForm] thay vì [FromBody] để nhận cả text fields và file cùng lúc.
/// </summary>
public class CreateSinhVienRequest
{
    [Required(ErrorMessage = "Mã sinh viên không được để trống.")]
    [StringLength(20, ErrorMessage = "Mã sinh viên tối đa 20 ký tự.")]
    public string MaSV { get; set; } = string.Empty;

    [Required(ErrorMessage = "Họ tên không được để trống.")]
    [StringLength(100, ErrorMessage = "Họ tên tối đa 100 ký tự.")]
    public string HoTen { get; set; } = string.Empty;

    [Required(ErrorMessage = "Email không được để trống.")]
    [EmailAddress(ErrorMessage = "Định dạng email không hợp lệ.")]
    [StringLength(100, ErrorMessage = "Email tối đa 100 ký tự.")]
    public string Email { get; set; } = string.Empty;

    [Required(ErrorMessage = "Mật khẩu không được để trống.")]
    [MinLength(6, ErrorMessage = "Mật khẩu phải có ít nhất 6 ký tự.")]
    public string Password { get; set; } = string.Empty;

    /// <summary>
    /// File ảnh khuôn mặt sinh viên (JPEG/PNG). Tùy chọn.
    /// Nếu có, SinhVienService sẽ gọi IFaceRecognitionService.GetFaceEncodingAsync()
    /// để lấy 128d encoding từ Python AI và lưu vào trường FaceEncodings.
    /// </summary>
    public IFormFile? FaceImage { get; set; }
}

/// <summary>
/// DTO trả về kết quả thống kê sau khi import sinh viên từ Excel.
/// </summary>
public class ImportExcelResultDto
{
    /// <summary>Tổng số dòng dữ liệu đọc được từ Excel (không tính tiêu đề).</summary>
    public int TotalRows { get; set; }

    /// <summary>Số sinh viên được thêm thành công vào CSDL.</summary>
    public int ImportedCount { get; set; }

    /// <summary>Số sinh viên bị bỏ qua (MaSV hoặc Email đã tồn tại, hoặc dòng trống).</summary>
    public int SkippedCount { get; set; }

    /// <summary>Danh sách chi tiết các dòng bị bỏ qua kèm lý do.</summary>
    public List<string> SkippedReasons { get; set; } = new();
}
/// <summary>
/// DTO dùng để cập nhật thông tin Sinh viên (Update).
/// Password là tùy chọn: nếu không truyền thì giữ nguyên password cũ.
/// MaSV không được phép thay đổi qua endpoint này.
/// </summary>
public class UpdateSinhVienDto
{
    [Required(ErrorMessage = "Họ tên không được để trống.")]
    [StringLength(100, ErrorMessage = "Họ tên tối đa 100 ký tự.")]
    public string HoTen { get; set; } = string.Empty;

    [Required(ErrorMessage = "Email không được để trống.")]
    [EmailAddress(ErrorMessage = "Định dạng email không hợp lệ.")]
    [StringLength(100, ErrorMessage = "Email tối đa 100 ký tự.")]
    public string Email { get; set; } = string.Empty;

    /// <summary>
    /// Mật khẩu mới (tùy chọn). Nếu null hoặc rỗng thì giữ nguyên password cũ.
    /// Nếu có giá trị, Service sẽ BCrypt hash trước khi lưu.
    /// </summary>
    [MinLength(6, ErrorMessage = "Mật khẩu mới phải có ít nhất 6 ký tự.")]
    public string? NewPassword { get; set; }

    /// <summary>
    /// Chuỗi JSON chứa 128d face encoding vector từ Python AI (tùy chọn).
    /// </summary>
    public string? FaceEncodings { get; set; }
}

/// <summary>
/// DTO thông tin lớp học phần chứa tên lớp và tên giảng viên phụ trách.
/// </summary>
public class LopHocPhanDto
{
    public Guid Id { get; set; }
    public Guid HocKyId { get; set; }
    public string TenHocKy { get; set; } = string.Empty;

    [Required(ErrorMessage = "Mã lớp không được để trống.")]
    [StringLength(20)]
    public string MaLop { get; set; } = string.Empty;

    [Required(ErrorMessage = "Tên môn học không được để trống.")]
    [StringLength(150)]
    public string TenMonHoc { get; set; } = string.Empty;

    public string TenLop { get; set; } = string.Empty;

    public string PhongHoc { get; set; } = string.Empty;
    public string ThoiGianHoc { get; set; } = string.Empty;

    public Guid GiangVienId { get; set; }
    public string TenGiangVien { get; set; } = string.Empty;

    public bool IsActive { get; set; } = true;
    public int TongSoSinhVien { get; set; }
}

/// <summary>
/// Request model dùng cho endpoint PUT /api/sinhvien/{id}/enroll (multipart/form-data).
/// Hỗ trợ cập nhật thông tin sinh viên kèm theo upload ảnh khuôn mặt mới.
/// Service sẽ tự gọi Python AI để lấy encoding mới và cập nhật vào DB.
/// </summary>
public class UpdateSinhVienRequest
{
    [Required(ErrorMessage = "Họ tên không được để trống.")]
    [StringLength(100, ErrorMessage = "Họ tên tối đa 100 ký tự.")]
    public string HoTen { get; set; } = string.Empty;

    [Required(ErrorMessage = "Email không được để trống.")]
    [EmailAddress(ErrorMessage = "Định dạng email không hợp lệ.")]
    [StringLength(100, ErrorMessage = "Email tối đa 100 ký tự.")]
    public string Email { get; set; } = string.Empty;

    /// <summary>
    /// Mật khẩu mới (tùy chọn). Nếu null hoặc rỗng thì giữ nguyên password cũ.
    /// Nếu có giá trị, Service sẽ BCrypt hash trước khi lưu.
    /// </summary>
    [MinLength(6, ErrorMessage = "Mật khẩu mới phải có ít nhất 6 ký tự.")]
    public string? NewPassword { get; set; }

    /// <summary>
    /// File ảnh khuôn mặt sinh viên (JPEG/PNG) mới. Tùy chọn.
    /// Nếu có, SinhVienService sẽ gọi IFaceRecognitionService.GetFaceEncodingAsync()
    /// để lấy 128d encoding từ Python AI và lưu đè vào trường FaceEncodings.
    /// Nếu không truyền, giữ nguyên encoding cũ.
    /// </summary>
    public IFormFile? FaceImage { get; set; }
}

/// <summary>
/// DTO dùng để tạo mới một Lớp Học Phần.
/// </summary>
public class CreateLopHocPhanDto
{
    [Required(ErrorMessage = "Học kỳ không được để trống.")]
    public Guid HocKyId { get; set; }

    [Required(ErrorMessage = "Mã lớp không được để trống.")]
    [StringLength(20, ErrorMessage = "Mã lớp tối đa 20 ký tự.")]
    public string MaLop { get; set; } = string.Empty;

    [Required(ErrorMessage = "Tên môn học không được để trống.")]
    [StringLength(150, ErrorMessage = "Tên môn học tối đa 150 ký tự.")]
    public string TenMonHoc { get; set; } = string.Empty;

    public string? PhongHoc { get; set; }
    public string? ThoiGianHoc { get; set; }

    [Required(ErrorMessage = "Giảng viên không được để trống.")]
    public Guid GiangVienId { get; set; }

    public int TongSoSinhVien { get; set; } = 0;
}
