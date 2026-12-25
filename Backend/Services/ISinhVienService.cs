using Backend.DTOs;

namespace Backend.Services;

/// <summary>
/// Định nghĩa contract cho business logic của thực thể SinhVien.
/// Controller chỉ tương tác qua interface này, không biết về EF Core hay Repository.
/// </summary>
public interface ISinhVienService
{
    /// <summary>
    /// Lấy thông tin một sinh viên theo Id. Ném KeyNotFoundException nếu không tìm thấy.
    /// </summary>
    Task<SinhVienDto> GetByIdAsync(Guid id);

    /// <summary>
    /// Lấy thông tin một sinh viên theo MaSV. Ném KeyNotFoundException nếu không tìm thấy.
    /// </summary>
    Task<SinhVienDto> GetByMaSVAsync(string maSV);

    /// <summary>
    /// Lấy toàn bộ danh sách sinh viên trong hệ thống.
    /// </summary>
    Task<IEnumerable<SinhVienDto>> GetAllAsync();

    /// <summary>
    /// Lấy danh sách sinh viên thuộc một lớp học phần.
    /// Ném KeyNotFoundException nếu LopHocPhan không tồn tại.
    /// </summary>
    Task<IEnumerable<SinhVienDto>> GetByLopHocPhanAsync(Guid lopHocPhanId);

    /// <summary>
    /// Tạo mới một sinh viên. Mật khẩu sẽ được BCrypt hash tự động.
    /// Ném InvalidOperationException nếu MaSV hoặc Email đã tồn tại.
    /// </summary>
    Task<SinhVienDto> CreateAsync(CreateSinhVienDto dto);

    /// <summary>
    /// Tạo mới một sinh viên từ multipart/form-data request (có thể kèm ảnh khuôn mặt).
    /// Nếu FaceImage được truyền lên, tự động gọi Python AI để lấy 128d face encoding.
    /// Mật khẩu sẽ được BCrypt hash tự động.
    /// Ném InvalidOperationException nếu MaSV hoặc Email đã tồn tại.
    /// </summary>
    Task<SinhVienDto> CreateWithImageAsync(CreateSinhVienRequest request);

    /// <summary>
    /// Cập nhật thông tin sinh viên. Mật khẩu mới (nếu có) sẽ được BCrypt hash tự động.
    /// Ném KeyNotFoundException nếu không tìm thấy sinh viên.
    /// Ném InvalidOperationException nếu Email mới đã thuộc sinh viên khác.
    /// </summary>
    Task<SinhVienDto> UpdateAsync(Guid id, UpdateSinhVienDto dto);

    /// <summary>
    /// Xóa một sinh viên theo Id. Ném KeyNotFoundException nếu không tìm thấy.
    /// </summary>
    Task DeleteAsync(Guid id);

    /// <summary>
    /// Cập nhật thông tin sinh viên từ multipart/form-data request (có thể kèm ảnh khuôn mặt mới).
    /// Nếu FaceImage được truyền lên, tự động gọi Python AI để lấy 128d face encoding mới và cập nhật.
    /// Mật khẩu mới (nếu có) sẽ được BCrypt hash tự động.
    /// Ném KeyNotFoundException nếu không tìm thấy sinh viên.
    /// Ném InvalidOperationException nếu Email mới đã thuộc sinh viên khác.
    /// </summary>
    Task<SinhVienDto> UpdateWithImageAsync(Guid id, UpdateSinhVienRequest request);

    /// <summary>
    /// Nhập danh sách sinh viên từ file Excel (*.xlsx).
    /// Cột A = MaSV, Cột B = HoTen, Cột C = Email. Dòng 1 là tiêu đề, bỏ qua.
    /// Mỗi sinh viên sẽ được tạo với mật khẩu mặc định = MaSV và FaceEncodings = null.
    /// Sinh viên đã tồn tại (trùng MaSV hoặc Email) sẽ bị bỏ qua.
    /// </summary>
    /// <param name="excelFile">File .xlsx được upload lên từ multipart/form-data.</param>
    /// <returns>Thống kê kết quả: số sinh viên đã thêm thành công và số bị bỏ qua.</returns>
    Task<ImportExcelResultDto> ImportFromExcelAsync(IFormFile excelFile);

    /// <summary>
    /// Thu thập khuôn mặt qua QR code cho một sinh viên thuộc lớp học phần cụ thể.
    /// Ném KeyNotFoundException nếu sinh viên hoặc lớp không tồn tại, hoặc sinh viên không thuộc lớp.
    /// Ném InvalidOperationException nếu AI không nhận diện được khuôn mặt.
    /// </summary>
    Task<bool> UploadFaceByMaSVAsync(string maSV, Guid classId, IFormFile image);
}
