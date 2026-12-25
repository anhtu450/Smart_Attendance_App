using Backend.DTOs;
using Backend.Models;

namespace Backend.Services;

public interface ILopHocPhanService
{
    Task<LopHocPhanDto> CreateLopHocPhanAsync(CreateLopHocPhanDto dto);
    Task<IEnumerable<LopHocPhanDto>> GetByGiangVienAsync(Guid giangVienId);
    Task<LopHocPhanDto?> GetByIdAsync(Guid id);
}
