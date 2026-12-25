using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

#pragma warning disable CA1814 // Prefer jagged arrays over multidimensional

namespace Backend.Migrations
{
    /// <inheritdoc />
    public partial class AddSeedData : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.InsertData(
                table: "GiangViens",
                columns: new[] { "Id", "CreatedAt", "Email", "HoTen", "MaGV", "PasswordHash", "Role" },
                values: new object[,]
                {
                    { new Guid("22222222-2222-2222-2222-222222222221"), new DateTime(2026, 1, 1, 0, 0, 0, 0, DateTimeKind.Utc), "nguyenvana@fe.edu.vn", "Nguyễn Văn A", "GV001", "$2a$11$e0MYzXyjpJS7Pd0RVvHwHe1mZ7gV5qXlZ6VzX8L7bK3gW9K1uM2vG", "Lecturer" },
                    { new Guid("22222222-2222-2222-2222-222222222222"), new DateTime(2026, 1, 1, 0, 0, 0, 0, DateTimeKind.Utc), "tranthib@fe.edu.vn", "Trần Thị B", "GV002", "$2a$11$e0MYzXyjpJS7Pd0RVvHwHe1mZ7gV5qXlZ6VzX8L7bK3gW9K1uM2vG", "Lecturer" }
                });

            migrationBuilder.InsertData(
                table: "HocKies",
                columns: new[] { "Id", "IsActive", "NamHoc", "TenHocKy" },
                values: new object[] { new Guid("11111111-1111-1111-1111-111111111111"), true, "2026-2027", "Học kỳ 1" });

            migrationBuilder.InsertData(
                table: "SinhViens",
                columns: new[] { "Id", "CreatedAt", "Email", "FaceEncodings", "HoTen", "MaSV", "PasswordHash", "Role" },
                values: new object[,]
                {
                    { new Guid("33333333-3333-3333-3333-333333333331"), new DateTime(2026, 1, 1, 0, 0, 0, 0, DateTimeKind.Utc), "levanc@student.edu.vn", null, "Lê Văn C", "SV001", "$2a$11$e0MYzXyjpJS7Pd0RVvHwHe1mZ7gV5qXlZ6VzX8L7bK3gW9K1uM2vG", "Student" },
                    { new Guid("33333333-3333-3333-3333-333333333332"), new DateTime(2026, 1, 1, 0, 0, 0, 0, DateTimeKind.Utc), "phamthid@student.edu.vn", null, "Phạm Thị D", "SV002", "$2a$11$e0MYzXyjpJS7Pd0RVvHwHe1mZ7gV5qXlZ6VzX8L7bK3gW9K1uM2vG", "Student" },
                    { new Guid("33333333-3333-3333-3333-333333333333"), new DateTime(2026, 1, 1, 0, 0, 0, 0, DateTimeKind.Utc), "hoangvane@student.edu.vn", null, "Hoàng Văn E", "SV003", "$2a$11$e0MYzXyjpJS7Pd0RVvHwHe1mZ7gV5qXlZ6VzX8L7bK3gW9K1uM2vG", "Student" },
                    { new Guid("33333333-3333-3333-3333-333333333334"), new DateTime(2026, 1, 1, 0, 0, 0, 0, DateTimeKind.Utc), "vuthif@student.edu.vn", null, "Vũ Thị F", "SV004", "$2a$11$e0MYzXyjpJS7Pd0RVvHwHe1mZ7gV5qXlZ6VzX8L7bK3gW9K1uM2vG", "Student" },
                    { new Guid("33333333-3333-3333-3333-333333333335"), new DateTime(2026, 1, 1, 0, 0, 0, 0, DateTimeKind.Utc), "dangvang@student.edu.vn", null, "Đặng Văn G", "SV005", "$2a$11$e0MYzXyjpJS7Pd0RVvHwHe1mZ7gV5qXlZ6VzX8L7bK3gW9K1uM2vG", "Student" }
                });

            migrationBuilder.InsertData(
                table: "LopHocPhans",
                columns: new[] { "Id", "GiangVienId", "HocKyId", "IsActive", "MaLop", "PhongHoc", "TenMonHoc", "ThoiGianHoc" },
                values: new object[] { new Guid("44444444-4444-4444-4444-444444444441"), new Guid("22222222-2222-2222-2222-222222222221"), new Guid("11111111-1111-1111-1111-111111111111"), true, "LHP001", "A101", "Lập trình Web nâng cao (.NET Core)", "Thứ 2 (Ca 1-3)" });

            migrationBuilder.InsertData(
                table: "SinhVien_LopHocPhans",
                columns: new[] { "LopHocPhanId", "SinhVienId", "TrangThai" },
                values: new object[,]
                {
                    { new Guid("44444444-4444-4444-4444-444444444441"), new Guid("33333333-3333-3333-3333-333333333331"), "Eligible" },
                    { new Guid("44444444-4444-4444-4444-444444444441"), new Guid("33333333-3333-3333-3333-333333333332"), "Eligible" },
                    { new Guid("44444444-4444-4444-4444-444444444441"), new Guid("33333333-3333-3333-3333-333333333333"), "Eligible" },
                    { new Guid("44444444-4444-4444-4444-444444444441"), new Guid("33333333-3333-3333-3333-333333333334"), "Eligible" },
                    { new Guid("44444444-4444-4444-4444-444444444441"), new Guid("33333333-3333-3333-3333-333333333335"), "Eligible" }
                });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DeleteData(
                table: "GiangViens",
                keyColumn: "Id",
                keyValue: new Guid("22222222-2222-2222-2222-222222222222"));

            migrationBuilder.DeleteData(
                table: "SinhVien_LopHocPhans",
                keyColumns: new[] { "LopHocPhanId", "SinhVienId" },
                keyValues: new object[] { new Guid("44444444-4444-4444-4444-444444444441"), new Guid("33333333-3333-3333-3333-333333333331") });

            migrationBuilder.DeleteData(
                table: "SinhVien_LopHocPhans",
                keyColumns: new[] { "LopHocPhanId", "SinhVienId" },
                keyValues: new object[] { new Guid("44444444-4444-4444-4444-444444444441"), new Guid("33333333-3333-3333-3333-333333333332") });

            migrationBuilder.DeleteData(
                table: "SinhVien_LopHocPhans",
                keyColumns: new[] { "LopHocPhanId", "SinhVienId" },
                keyValues: new object[] { new Guid("44444444-4444-4444-4444-444444444441"), new Guid("33333333-3333-3333-3333-333333333333") });

            migrationBuilder.DeleteData(
                table: "SinhVien_LopHocPhans",
                keyColumns: new[] { "LopHocPhanId", "SinhVienId" },
                keyValues: new object[] { new Guid("44444444-4444-4444-4444-444444444441"), new Guid("33333333-3333-3333-3333-333333333334") });

            migrationBuilder.DeleteData(
                table: "SinhVien_LopHocPhans",
                keyColumns: new[] { "LopHocPhanId", "SinhVienId" },
                keyValues: new object[] { new Guid("44444444-4444-4444-4444-444444444441"), new Guid("33333333-3333-3333-3333-333333333335") });

            migrationBuilder.DeleteData(
                table: "LopHocPhans",
                keyColumn: "Id",
                keyValue: new Guid("44444444-4444-4444-4444-444444444441"));

            migrationBuilder.DeleteData(
                table: "SinhViens",
                keyColumn: "Id",
                keyValue: new Guid("33333333-3333-3333-3333-333333333331"));

            migrationBuilder.DeleteData(
                table: "SinhViens",
                keyColumn: "Id",
                keyValue: new Guid("33333333-3333-3333-3333-333333333332"));

            migrationBuilder.DeleteData(
                table: "SinhViens",
                keyColumn: "Id",
                keyValue: new Guid("33333333-3333-3333-3333-333333333333"));

            migrationBuilder.DeleteData(
                table: "SinhViens",
                keyColumn: "Id",
                keyValue: new Guid("33333333-3333-3333-3333-333333333334"));

            migrationBuilder.DeleteData(
                table: "SinhViens",
                keyColumn: "Id",
                keyValue: new Guid("33333333-3333-3333-3333-333333333335"));

            migrationBuilder.DeleteData(
                table: "GiangViens",
                keyColumn: "Id",
                keyValue: new Guid("22222222-2222-2222-2222-222222222221"));

            migrationBuilder.DeleteData(
                table: "HocKies",
                keyColumn: "Id",
                keyValue: new Guid("11111111-1111-1111-1111-111111111111"));
        }
    }
}
