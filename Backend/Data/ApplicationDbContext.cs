using Backend.Models;
using Microsoft.EntityFrameworkCore;

namespace Backend.Data;

public class ApplicationDbContext : DbContext
{
    public ApplicationDbContext(DbContextOptions<ApplicationDbContext> options)
        : base(options)
    {
    }

    public DbSet<HocKy> HocKies => Set<HocKy>();
    public DbSet<GiangVien> GiangViens => Set<GiangVien>();
    public DbSet<LopHocPhan> LopHocPhans => Set<LopHocPhan>();
    public DbSet<SinhVien> SinhViens => Set<SinhVien>();
    public DbSet<SinhVien_LopHocPhan> SinhVien_LopHocPhans => Set<SinhVien_LopHocPhan>();
    public DbSet<LichSuDiemDanh> LichSuDiemDanhs => Set<LichSuDiemDanh>();
    public DbSet<ChiTietDiemDanh> ChiTietDiemDanhs => Set<ChiTietDiemDanh>();
    public DbSet<DonXinNghi> DonXinNghis => Set<DonXinNghi>();
    public DbSet<ThongBao> ThongBaos => Set<ThongBao>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        // 1. HocKy Entity Configuration
        modelBuilder.Entity<HocKy>(entity =>
        {
            entity.HasKey(h => h.Id);
            entity.Property(h => h.TenHocKy).IsRequired().HasMaxLength(50);
            entity.Property(h => h.NamHoc).IsRequired().HasMaxLength(20);
            entity.Property(h => h.IsActive).HasDefaultValue(true);
        });

        // 2. GiangVien Entity Configuration
        modelBuilder.Entity<GiangVien>(entity =>
        {
            entity.HasKey(g => g.Id);
            entity.HasIndex(g => g.MaGV).IsUnique();
            entity.Property(g => g.MaGV).IsRequired().HasMaxLength(20);
            entity.Property(g => g.HoTen).IsRequired().HasMaxLength(100);
            entity.Property(g => g.Email).IsRequired().HasMaxLength(100);
            entity.Property(g => g.PasswordHash).IsRequired();
            entity.Property(g => g.Role).IsRequired().HasMaxLength(20).HasDefaultValue("Lecturer");
            entity.Property(g => g.CreatedAt).HasDefaultValueSql("GETUTCDATE()");
        });

        // 3. SinhVien Entity Configuration
        modelBuilder.Entity<SinhVien>(entity =>
        {
            entity.HasKey(s => s.Id);
            entity.HasIndex(s => s.MaSV).IsUnique();
            entity.Property(s => s.MaSV).IsRequired().HasMaxLength(20);
            entity.Property(s => s.HoTen).IsRequired().HasMaxLength(100);
            entity.Property(s => s.Email).IsRequired().HasMaxLength(100);
            entity.Property(s => s.PasswordHash).IsRequired();
            entity.Property(s => s.Role).IsRequired().HasMaxLength(20).HasDefaultValue("Student");
            entity.Property(s => s.CreatedAt).HasDefaultValueSql("GETUTCDATE()");
        });

        // 4. LopHocPhan Entity Configuration
        modelBuilder.Entity<LopHocPhan>(entity =>
        {
            entity.HasKey(l => l.Id);
            entity.HasIndex(l => l.MaLop).IsUnique();
            entity.Property(l => l.MaLop).IsRequired().HasMaxLength(20);
            entity.Property(l => l.TenMonHoc).IsRequired().HasMaxLength(150);
            entity.Property(l => l.PhongHoc).IsRequired().HasMaxLength(50);
            entity.Property(l => l.ThoiGianHoc).IsRequired().HasMaxLength(100);
            entity.Property(l => l.IsActive).HasDefaultValue(true);

            entity.HasOne(l => l.HocKy)
                .WithMany(h => h.LopHocPhans)
                .HasForeignKey(l => l.HocKyId)
                .OnDelete(DeleteBehavior.Restrict);

            entity.HasOne(l => l.GiangVien)
                .WithMany(g => g.LopHocPhans)
                .HasForeignKey(l => l.GiangVienId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        // 5. SinhVien_LopHocPhan (Junction Table) Configuration
        modelBuilder.Entity<SinhVien_LopHocPhan>(entity =>
        {
            entity.HasKey(sl => new { sl.SinhVienId, sl.LopHocPhanId });

            entity.Property(sl => sl.TongSoBuoiVang).HasDefaultValue(0);
            entity.Property(sl => sl.TrangThai).IsRequired().HasMaxLength(50).HasDefaultValue("Eligible");

            entity.HasOne(sl => sl.SinhVien)
                .WithMany(s => s.SinhVien_LopHocPhans)
                .HasForeignKey(sl => sl.SinhVienId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(sl => sl.LopHocPhan)
                .WithMany(l => l.SinhVien_LopHocPhans)
                .HasForeignKey(sl => sl.LopHocPhanId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        // 6. LichSuDiemDanh Entity Configuration
        modelBuilder.Entity<LichSuDiemDanh>(entity =>
        {
            entity.HasKey(l => l.Id);
            entity.Property(l => l.NgayDiemDanh).HasDefaultValueSql("GETUTCDATE()");

            entity.HasOne(l => l.LopHocPhan)
                .WithMany(lp => lp.LichSuDiemDanhs)
                .HasForeignKey(l => l.LopHocPhanId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        // 7. ChiTietDiemDanh Entity Configuration
        modelBuilder.Entity<ChiTietDiemDanh>(entity =>
        {
            entity.HasKey(c => c.Id);
            entity.Property(c => c.TrangThai).IsRequired().HasMaxLength(20).HasDefaultValue("Present");
            entity.Property(c => c.ThoiGianGhiNhan).HasDefaultValueSql("GETUTCDATE()");

            entity.HasOne(c => c.LichSuDiemDanh)
                .WithMany(l => l.ChiTietDiemDanhs)
                .HasForeignKey(c => c.LichSuDiemDanhId)
                .OnDelete(DeleteBehavior.Cascade);

            // Avoid multiple cascade paths in SQL Server
            entity.HasOne(c => c.SinhVien)
                .WithMany(s => s.ChiTietDiemDanhs)
                .HasForeignKey(c => c.SinhVienId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        // 8. DonXinNghi Entity Configuration
        modelBuilder.Entity<DonXinNghi>(entity =>
        {
            entity.HasKey(d => d.Id);
            entity.Property(d => d.LyDo).IsRequired().HasMaxLength(500);
            entity.Property(d => d.TrangThaiDuyet).IsRequired().HasMaxLength(20).HasDefaultValue("Pending");
            entity.Property(d => d.CreatedAt).HasDefaultValueSql("GETUTCDATE()");

            entity.HasOne(d => d.SinhVien)
                .WithMany(s => s.DonXinNghis)
                .HasForeignKey(d => d.SinhVienId)
                .OnDelete(DeleteBehavior.Restrict);

            entity.HasOne(d => d.LopHocPhan)
                .WithMany(l => l.DonXinNghis)
                .HasForeignKey(d => d.LopHocPhanId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        // Seed Data Initialization
        SeedData(modelBuilder);
    }

    private static void SeedData(ModelBuilder modelBuilder)
    {
        // Fixed GUIDs for Seed Data
        var hocKy1Id = Guid.Parse("11111111-1111-1111-1111-111111111111");

        var gv1Id = Guid.Parse("22222222-2222-2222-2222-222222222221");
        var gv2Id = Guid.Parse("22222222-2222-2222-2222-222222222222");

        var sv1Id = Guid.Parse("33333333-3333-3333-3333-333333333331");
        var sv2Id = Guid.Parse("33333333-3333-3333-3333-333333333332");
        var sv3Id = Guid.Parse("33333333-3333-3333-3333-333333333333");
        var sv4Id = Guid.Parse("33333333-3333-3333-3333-333333333334");
        var sv5Id = Guid.Parse("33333333-3333-3333-3333-333333333335");

        var lhp1Id = Guid.Parse("44444444-4444-4444-4444-444444444441");

        var createdDate = new DateTime(2026, 1, 1, 0, 0, 0, DateTimeKind.Utc);

        // 1. Seed HocKy
        modelBuilder.Entity<HocKy>().HasData(
            new HocKy
            {
                Id = hocKy1Id,
                TenHocKy = "Học kỳ 1",
                NamHoc = "2026-2027",
                IsActive = true
            }
        );

        // 2. Seed GiangVien
        modelBuilder.Entity<GiangVien>().HasData(
            new GiangVien
            {
                Id = gv1Id,
                MaGV = "GV001",
                HoTen = "Nguyễn Văn A",
                Email = "nguyenvana@fe.edu.vn",
                PasswordHash = "$2a$11$e0MYzXyjpJS7Pd0RVvHwHe1mZ7gV5qXlZ6VzX8L7bK3gW9K1uM2vG", // Fake Hash
                Role = "Lecturer",
                CreatedAt = createdDate
            },
            new GiangVien
            {
                Id = gv2Id,
                MaGV = "GV002",
                HoTen = "Trần Thị B",
                Email = "tranthib@fe.edu.vn",
                PasswordHash = "$2a$11$e0MYzXyjpJS7Pd0RVvHwHe1mZ7gV5qXlZ6VzX8L7bK3gW9K1uM2vG", // Fake Hash
                Role = "Lecturer",
                CreatedAt = createdDate
            }
        );

        // 3. Seed SinhVien
        modelBuilder.Entity<SinhVien>().HasData(
            new SinhVien
            {
                Id = sv1Id,
                MaSV = "SV001",
                HoTen = "Lê Văn C",
                Email = "levanc@student.edu.vn",
                PasswordHash = "$2a$11$e0MYzXyjpJS7Pd0RVvHwHe1mZ7gV5qXlZ6VzX8L7bK3gW9K1uM2vG", // Fake Hash
                Role = "Student",
                FaceEncodings = null,
                CreatedAt = createdDate
            },
            new SinhVien
            {
                Id = sv2Id,
                MaSV = "SV002",
                HoTen = "Phạm Thị D",
                Email = "phamthid@student.edu.vn",
                PasswordHash = "$2a$11$e0MYzXyjpJS7Pd0RVvHwHe1mZ7gV5qXlZ6VzX8L7bK3gW9K1uM2vG",
                Role = "Student",
                FaceEncodings = null,
                CreatedAt = createdDate
            },
            new SinhVien
            {
                Id = sv3Id,
                MaSV = "SV003",
                HoTen = "Hoàng Văn E",
                Email = "hoangvane@student.edu.vn",
                PasswordHash = "$2a$11$e0MYzXyjpJS7Pd0RVvHwHe1mZ7gV5qXlZ6VzX8L7bK3gW9K1uM2vG",
                Role = "Student",
                FaceEncodings = null,
                CreatedAt = createdDate
            },
            new SinhVien
            {
                Id = sv4Id,
                MaSV = "SV004",
                HoTen = "Vũ Thị F",
                Email = "vuthif@student.edu.vn",
                PasswordHash = "$2a$11$e0MYzXyjpJS7Pd0RVvHwHe1mZ7gV5qXlZ6VzX8L7bK3gW9K1uM2vG",
                Role = "Student",
                FaceEncodings = null,
                CreatedAt = createdDate
            },
            new SinhVien
            {
                Id = sv5Id,
                MaSV = "SV005",
                HoTen = "Đặng Văn G",
                Email = "dangvang@student.edu.vn",
                PasswordHash = "$2a$11$e0MYzXyjpJS7Pd0RVvHwHe1mZ7gV5qXlZ6VzX8L7bK3gW9K1uM2vG",
                Role = "Student",
                FaceEncodings = null,
                CreatedAt = createdDate
            }
        );

        // 4. Seed LopHocPhan
        modelBuilder.Entity<LopHocPhan>().HasData(
            new LopHocPhan
            {
                Id = lhp1Id,
                HocKyId = hocKy1Id,
                GiangVienId = gv1Id,
                MaLop = "LHP001",
                TenMonHoc = "Lập trình Web nâng cao (.NET Core)",
                PhongHoc = "A101",
                ThoiGianHoc = "Thứ 2 (Ca 1-3)",
                IsActive = true
            }
        );

        // 5. Seed SinhVien_LopHocPhan
        modelBuilder.Entity<SinhVien_LopHocPhan>().HasData(
            new SinhVien_LopHocPhan { SinhVienId = sv1Id, LopHocPhanId = lhp1Id, TongSoBuoiVang = 0, TrangThai = "Eligible" },
            new SinhVien_LopHocPhan { SinhVienId = sv2Id, LopHocPhanId = lhp1Id, TongSoBuoiVang = 0, TrangThai = "Eligible" },
            new SinhVien_LopHocPhan { SinhVienId = sv3Id, LopHocPhanId = lhp1Id, TongSoBuoiVang = 0, TrangThai = "Eligible" },
            new SinhVien_LopHocPhan { SinhVienId = sv4Id, LopHocPhanId = lhp1Id, TongSoBuoiVang = 0, TrangThai = "Eligible" },
            new SinhVien_LopHocPhan { SinhVienId = sv5Id, LopHocPhanId = lhp1Id, TongSoBuoiVang = 0, TrangThai = "Eligible" }
        );
    }
}
