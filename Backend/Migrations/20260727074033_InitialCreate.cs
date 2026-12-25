using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Backend.Migrations
{
    /// <inheritdoc />
    public partial class InitialCreate : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "GiangViens",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    MaGV = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    HoTen = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    Email = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    PasswordHash = table.Column<string>(type: "nvarchar(max)", nullable: false),
                    Role = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false, defaultValue: "Lecturer"),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false, defaultValueSql: "GETUTCDATE()")
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_GiangViens", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "HocKies",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    TenHocKy = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    NamHoc = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    IsActive = table.Column<bool>(type: "bit", nullable: false, defaultValue: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_HocKies", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "SinhViens",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    MaSV = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    HoTen = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    Email = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    PasswordHash = table.Column<string>(type: "nvarchar(max)", nullable: false),
                    Role = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false, defaultValue: "Student"),
                    FaceEncodings = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false, defaultValueSql: "GETUTCDATE()")
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_SinhViens", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "LopHocPhans",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    HocKyId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    GiangVienId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    MaLop = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    TenMonHoc = table.Column<string>(type: "nvarchar(150)", maxLength: 150, nullable: false),
                    PhongHoc = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    ThoiGianHoc = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    IsActive = table.Column<bool>(type: "bit", nullable: false, defaultValue: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_LopHocPhans", x => x.Id);
                    table.ForeignKey(
                        name: "FK_LopHocPhans_GiangViens_GiangVienId",
                        column: x => x.GiangVienId,
                        principalTable: "GiangViens",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_LopHocPhans_HocKies_HocKyId",
                        column: x => x.HocKyId,
                        principalTable: "HocKies",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "DonXinNghis",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    SinhVienId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    LopHocPhanId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    NgayXinNghi = table.Column<DateTime>(type: "datetime2", nullable: false),
                    LyDo = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: false),
                    MinhChungUrl = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    TrangThaiDuyet = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false, defaultValue: "Pending"),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false, defaultValueSql: "GETUTCDATE()")
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_DonXinNghis", x => x.Id);
                    table.ForeignKey(
                        name: "FK_DonXinNghis_LopHocPhans_LopHocPhanId",
                        column: x => x.LopHocPhanId,
                        principalTable: "LopHocPhans",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_DonXinNghis_SinhViens_SinhVienId",
                        column: x => x.SinhVienId,
                        principalTable: "SinhViens",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "LichSuDiemDanhs",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    LopHocPhanId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    NgayDiemDanh = table.Column<DateTime>(type: "datetime2", nullable: false, defaultValueSql: "GETUTCDATE()"),
                    CaHoc = table.Column<int>(type: "int", nullable: false),
                    HinhAnhChungMinhUrl = table.Column<string>(type: "nvarchar(max)", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_LichSuDiemDanhs", x => x.Id);
                    table.ForeignKey(
                        name: "FK_LichSuDiemDanhs_LopHocPhans_LopHocPhanId",
                        column: x => x.LopHocPhanId,
                        principalTable: "LopHocPhans",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "SinhVien_LopHocPhans",
                columns: table => new
                {
                    SinhVienId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    LopHocPhanId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    TongSoBuoiVang = table.Column<int>(type: "int", nullable: false, defaultValue: 0),
                    TrangThai = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false, defaultValue: "Eligible")
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_SinhVien_LopHocPhans", x => new { x.SinhVienId, x.LopHocPhanId });
                    table.ForeignKey(
                        name: "FK_SinhVien_LopHocPhans_LopHocPhans_LopHocPhanId",
                        column: x => x.LopHocPhanId,
                        principalTable: "LopHocPhans",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_SinhVien_LopHocPhans_SinhViens_SinhVienId",
                        column: x => x.SinhVienId,
                        principalTable: "SinhViens",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "ChiTietDiemDanhs",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    LichSuDiemDanhId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    SinhVienId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    TrangThai = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false, defaultValue: "Present"),
                    ThoiGianGhiNhan = table.Column<DateTime>(type: "datetime2", nullable: false, defaultValueSql: "GETUTCDATE()")
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_ChiTietDiemDanhs", x => x.Id);
                    table.ForeignKey(
                        name: "FK_ChiTietDiemDanhs_LichSuDiemDanhs_LichSuDiemDanhId",
                        column: x => x.LichSuDiemDanhId,
                        principalTable: "LichSuDiemDanhs",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_ChiTietDiemDanhs_SinhViens_SinhVienId",
                        column: x => x.SinhVienId,
                        principalTable: "SinhViens",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_ChiTietDiemDanhs_LichSuDiemDanhId",
                table: "ChiTietDiemDanhs",
                column: "LichSuDiemDanhId");

            migrationBuilder.CreateIndex(
                name: "IX_ChiTietDiemDanhs_SinhVienId",
                table: "ChiTietDiemDanhs",
                column: "SinhVienId");

            migrationBuilder.CreateIndex(
                name: "IX_DonXinNghis_LopHocPhanId",
                table: "DonXinNghis",
                column: "LopHocPhanId");

            migrationBuilder.CreateIndex(
                name: "IX_DonXinNghis_SinhVienId",
                table: "DonXinNghis",
                column: "SinhVienId");

            migrationBuilder.CreateIndex(
                name: "IX_GiangViens_MaGV",
                table: "GiangViens",
                column: "MaGV",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_LichSuDiemDanhs_LopHocPhanId",
                table: "LichSuDiemDanhs",
                column: "LopHocPhanId");

            migrationBuilder.CreateIndex(
                name: "IX_LopHocPhans_GiangVienId",
                table: "LopHocPhans",
                column: "GiangVienId");

            migrationBuilder.CreateIndex(
                name: "IX_LopHocPhans_HocKyId",
                table: "LopHocPhans",
                column: "HocKyId");

            migrationBuilder.CreateIndex(
                name: "IX_LopHocPhans_MaLop",
                table: "LopHocPhans",
                column: "MaLop",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_SinhVien_LopHocPhans_LopHocPhanId",
                table: "SinhVien_LopHocPhans",
                column: "LopHocPhanId");

            migrationBuilder.CreateIndex(
                name: "IX_SinhViens_MaSV",
                table: "SinhViens",
                column: "MaSV",
                unique: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "ChiTietDiemDanhs");

            migrationBuilder.DropTable(
                name: "DonXinNghis");

            migrationBuilder.DropTable(
                name: "SinhVien_LopHocPhans");

            migrationBuilder.DropTable(
                name: "LichSuDiemDanhs");

            migrationBuilder.DropTable(
                name: "SinhViens");

            migrationBuilder.DropTable(
                name: "LopHocPhans");

            migrationBuilder.DropTable(
                name: "GiangViens");

            migrationBuilder.DropTable(
                name: "HocKies");
        }
    }
}
