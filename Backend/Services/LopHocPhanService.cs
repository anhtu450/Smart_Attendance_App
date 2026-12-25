using Backend.Data;
using Backend.DTOs;
using Backend.Models;
using Microsoft.EntityFrameworkCore;

namespace Backend.Services;

public class LopHocPhanService : ILopHocPhanService
{
    private readonly ApplicationDbContext _context;

    public LopHocPhanService(ApplicationDbContext context)
    {
        _context = context;
    }

    public async Task<LopHocPhanDto> CreateLopHocPhanAsync(CreateLopHocPhanDto dto)
    {
        // Kiểm tra Học kỳ có tồn tại không
        var hocKyExists = await _context.HocKies.AnyAsync(h => h.Id == dto.HocKyId);
        if (!hocKyExists)
        {
            throw new ArgumentException($"Không tìm thấy Học kỳ với ID: {dto.HocKyId}");
        }

        // Kiểm tra Giảng viên có tồn tại không
        var giangVienExists = await _context.GiangViens.AnyAsync(g => g.Id == dto.GiangVienId);
        if (!giangVienExists)
        {
            throw new ArgumentException($"Không tìm thấy Giảng viên với ID: {dto.GiangVienId}");
        }

        var entity = new LopHocPhan
        {
            Id = Guid.NewGuid(),
            HocKyId = dto.HocKyId,
            MaLop = dto.MaLop,
            TenMonHoc = dto.TenMonHoc,
            PhongHoc = dto.PhongHoc ?? string.Empty,
            ThoiGianHoc = dto.ThoiGianHoc ?? string.Empty,
            GiangVienId = dto.GiangVienId,
            IsActive = true
        };

        _context.LopHocPhans.Add(entity);
        await _context.SaveChangesAsync();

        return new LopHocPhanDto
        {
            Id = entity.Id,
            HocKyId = entity.HocKyId,
            MaLop = entity.MaLop,
            TenMonHoc = entity.TenMonHoc,
            PhongHoc = entity.PhongHoc,
            ThoiGianHoc = entity.ThoiGianHoc,
            GiangVienId = entity.GiangVienId,
            IsActive = entity.IsActive,
            TongSoSinhVien = 0 // Giá trị mặc định khi vừa tạo lớp
        };
    }

    public async Task<IEnumerable<LopHocPhanDto>> GetByGiangVienAsync(Guid giangVienId)
    {
        var list = await _context.LopHocPhans
            .Where(l => l.GiangVienId == giangVienId && l.IsActive)
            .Include(l => l.SinhVien_LopHocPhans)
            .Select(entity => new LopHocPhanDto
            {
                Id = entity.Id,
                HocKyId = entity.HocKyId,
                MaLop = entity.MaLop,
                TenMonHoc = entity.TenMonHoc,
                TenLop = entity.TenLop,
                PhongHoc = entity.PhongHoc,
                ThoiGianHoc = entity.ThoiGianHoc,
                GiangVienId = entity.GiangVienId,
                IsActive = entity.IsActive,
                TongSoSinhVien = entity.SinhVien_LopHocPhans != null ? entity.SinhVien_LopHocPhans.Count : 0
            })
            .ToListAsync();
            
        return list;
    }
    public async Task<LopHocPhanDto?> GetByIdAsync(Guid id)
    {
        var entity = await _context.LopHocPhans
            .Include(l => l.SinhVien_LopHocPhans)
            .FirstOrDefaultAsync(l => l.Id == id && l.IsActive);

        if (entity == null) return null;

        return new LopHocPhanDto
        {
            Id = entity.Id,
            HocKyId = entity.HocKyId,
            MaLop = entity.MaLop,
            TenMonHoc = entity.TenMonHoc,
            TenLop = entity.TenLop,
            PhongHoc = entity.PhongHoc,
            ThoiGianHoc = entity.ThoiGianHoc,
            GiangVienId = entity.GiangVienId,
            IsActive = entity.IsActive,
            TongSoSinhVien = entity.SinhVien_LopHocPhans != null ? entity.SinhVien_LopHocPhans.Count : 0
        };
    }
}
