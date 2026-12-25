using Backend.Models;

namespace Backend.Repositories;

/// <summary>
/// Định nghĩa contract cho các thao tác dữ liệu của thực thể SinhVien.
/// Áp dụng Repository Pattern để tách biệt logic truy cập dữ liệu khỏi business logic.
/// </summary>
public interface ISinhVienRepository
{
    /// <summary>
    /// Lấy một sinh viên theo Id duy nhất.
    /// </summary>
    Task<SinhVien?> GetByIdAsync(Guid id);

    /// <summary>
    /// Lấy một sinh viên theo MaSV.
    /// </summary>
    Task<SinhVien?> GetByMaSVAsync(string maSV);

    /// <summary>
    /// Lấy toàn bộ danh sách sinh viên (không bao gồm navigation properties phức tạp).
    /// </summary>
    Task<IEnumerable<SinhVien>> GetAllAsync();

    /// <summary>
    /// Lấy danh sách sinh viên thuộc một lớp học phần cụ thể qua bảng junction SinhVien_LopHocPhan.
    /// </summary>
    Task<IEnumerable<SinhVien>> GetByLopHocPhanAsync(Guid lopHocPhanId);

    /// <summary>
    /// Kiểm tra xem mã sinh viên (MaSV) đã tồn tại trong hệ thống chưa.
    /// Có tùy chọn loại trừ một sinh viên theo Id (dùng khi Update).
    /// </summary>
    Task<bool> ExistsByMaSVAsync(string maSV, Guid? excludeId = null);

    /// <summary>
    /// Kiểm tra xem email đã tồn tại trong hệ thống chưa.
    /// Có tùy chọn loại trừ một sinh viên theo Id (dùng khi Update).
    /// </summary>
    Task<bool> ExistsByEmailAsync(string email, Guid? excludeId = null);

    /// <summary>
    /// Kiểm tra lớp học phần có tồn tại không (dùng để validate trước khi query danh sách).
    /// </summary>
    Task<bool> LopHocPhanExistsAsync(Guid lopHocPhanId);

    /// <summary>
    /// Thêm một sinh viên mới vào context (chưa lưu vào DB, cần gọi SaveChangesAsync).
    /// </summary>
    Task AddAsync(SinhVien sinhVien);

    /// <summary>
    /// Đánh dấu entity là đã thay đổi trong context (chưa lưu vào DB).
    /// </summary>
    void Update(SinhVien sinhVien);

    /// <summary>
    /// Đánh dấu entity để xóa trong context (chưa lưu vào DB).
    /// </summary>
    void Delete(SinhVien sinhVien);

    /// <summary>
    /// Lưu tất cả thay đổi trong context xuống Database. Trả về true nếu có ít nhất 1 bản ghi bị ảnh hưởng.
    /// </summary>
    Task<bool> SaveChangesAsync();
}
