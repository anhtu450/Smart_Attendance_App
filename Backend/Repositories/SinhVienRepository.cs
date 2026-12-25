using Backend.Data;
using Backend.Models;
using Microsoft.EntityFrameworkCore;

namespace Backend.Repositories;

/// <summary>
/// Triển khai ISinhVienRepository sử dụng Entity Framework Core và ApplicationDbContext.
/// Chứa toàn bộ logic truy cập dữ liệu, không chứa business logic.
/// </summary>
public class SinhVienRepository : ISinhVienRepository
{
    private readonly ApplicationDbContext _context;

    public SinhVienRepository(ApplicationDbContext context)
    {
        _context = context;
    }

    /// <inheritdoc />
    public async Task<SinhVien?> GetByIdAsync(Guid id)
    {
        return await _context.SinhViens
            .FirstOrDefaultAsync(s => s.Id == id);
    }

    /// <inheritdoc />
    public async Task<SinhVien?> GetByMaSVAsync(string maSV)
    {
        return await _context.SinhViens
            .FirstOrDefaultAsync(s => s.MaSV == maSV);
    }

    /// <inheritdoc />
    public async Task<IEnumerable<SinhVien>> GetAllAsync()
    {
        return await _context.SinhViens
            .OrderBy(s => s.MaSV)
            .ToListAsync();
    }

    /// <inheritdoc />
    public async Task<IEnumerable<SinhVien>> GetByLopHocPhanAsync(Guid lopHocPhanId)
    {
        return await _context.SinhVien_LopHocPhans
            .Where(sl => sl.LopHocPhanId == lopHocPhanId)
            .Include(sl => sl.SinhVien)
            .Where(sl => sl.SinhVien != null)
            .Select(sl => sl.SinhVien!)
            .OrderBy(s => s.MaSV)
            .ToListAsync();
    }

    /// <inheritdoc />
    public async Task<bool> ExistsByMaSVAsync(string maSV, Guid? excludeId = null)
    {
        var query = _context.SinhViens.Where(s => s.MaSV == maSV);

        if (excludeId.HasValue)
        {
            query = query.Where(s => s.Id != excludeId.Value);
        }

        return await query.AnyAsync();
    }

    /// <inheritdoc />
    public async Task<bool> ExistsByEmailAsync(string email, Guid? excludeId = null)
    {
        var query = _context.SinhViens.Where(s => s.Email == email);

        if (excludeId.HasValue)
        {
            query = query.Where(s => s.Id != excludeId.Value);
        }

        return await query.AnyAsync();
    }

    /// <inheritdoc />
    public async Task<bool> LopHocPhanExistsAsync(Guid lopHocPhanId)
    {
        return await _context.LopHocPhans.AnyAsync(l => l.Id == lopHocPhanId);
    }

    /// <inheritdoc />
    public async Task AddAsync(SinhVien sinhVien)
    {
        await _context.SinhViens.AddAsync(sinhVien);
    }

    /// <inheritdoc />
    public void Update(SinhVien sinhVien)
    {
        _context.SinhViens.Update(sinhVien);
    }

    /// <inheritdoc />
    public void Delete(SinhVien sinhVien)
    {
        _context.SinhViens.Remove(sinhVien);
    }

    /// <inheritdoc />
    public async Task<bool> SaveChangesAsync()
    {
        return await _context.SaveChangesAsync() > 0;
    }
}
