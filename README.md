<div align="center">

# HỆ THỐNG ĐIỂM DANH THÔNG MINH BẰNG AI
**Khóa luận / Đồ án Tốt nghiệp Đại học — Ngành Công nghệ Thông tin**  
*Trường Đại học Đại Nam (DNU)*

[![.NET](https://img.shields.io/badge/.NET-10.0-purple.svg)](https://dotnet.microsoft.com/)
[![Python](https://img.shields.io/badge/Python-3.10+-blue.svg)](https://www.python.org/)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.100+-green.svg)](https://fastapi.tiangolo.com/)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B.svg)](https://flutter.dev/)
[![Firebase](https://img.shields.io/badge/Firebase-FCM%20Integrated-FFCA28.svg)](https://firebase.google.com/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

</div>

<br/>

## 📋 THÔNG TIN ĐỀ TÀI
- **Tên đề tài:** Phát triển ứng dụng điểm danh thông minh tích hợp công nghệ AI nhận diện khuôn mặt.
- **Giảng viên hướng dẫn:** TS. Trần Quý Nam
- **Sinh viên thực hiện:** Trần Anh Tú (MSSV: `1771020706`)
- **Mã nguồn dự án:** [GitHub - anhtu450/Smart_Attendance_App](https://github.com/anhtu450/Smart_Attendance_App)

---

## 🚀 GIỚI THIỆU DỰ ÁN
**Smart Attendance App** là một hệ sinh thái điểm danh và quản lý chuyên cần thông minh toàn diện dành cho Giảng viên và Nhà trường. Hệ thống kết hợp sức mạnh của Trí tuệ Nhân tạo (Computer Vision & Deep Learning), kiến trúc phân tán Microservices hiệu năng cao và ứng dụng di động đa nền tảng hiện đại.

Thay vì phương pháp gọi tên truyền thống tốn thời gian và dễ sai sót, Giảng viên chỉ cần chụp ảnh lớp học hoặc bật chế độ quét tự động. Hệ thống sẽ tự động phân tích không gian lớp học, nhận diện khuôn mặt từng sinh viên theo vector đặc trưng 128 chiều, tự động gán kết quả điểm danh và hỗ trợ cảnh báo học tập theo thời gian thực.

---

## ✨ CÁC TÍNH NĂNG NỔI BẬT

### 1. 👤 Điểm danh AI Đa chế độ (AI Attendance)
- **Điểm danh Chụp ảnh One-click:** Nhận diện khuôn mặt sinh viên qua một bức ảnh tập thể hoặc góc chụp toàn cảnh lớp học.
- **Chế độ Quét liên tục (Auto-Scan):** Chu kỳ quét tự động mỗi 4 giây, giúp nhận diện sinh viên ngay khi bước vào phòng học mà không cần thao tác bấm chụp lặp lại.
- **Bộ lọc ảnh mờ (Laplacian Blur Filter):** Ứng dụng biến thiên Laplace (`laplace.var() < 5.0`) tự động phát hiện và loại bỏ các khuôn mặt bị mờ/nhòe do chuyển động trước khi tính toán đặc trưng, hạn chế tối đa nhận diện nhầm.
- **Chuẩn hóa góc ảnh (EXIF Orientation Transpose):** Tự động phân tích metadata và xoay ảnh chụp từ điện thoại (iOS / Android) về đúng chiều chuẩn.
- **Tùy biến ngưỡng tin cậy (Confidence Threshold):** Cho phép Giảng viên điều chỉnh độ nhạy AI linh hoạt ngay trên ứng dụng tùy theo điều kiện ánh sáng phòng học.

### 2. 📱 Mã QR Đăng ký Khuôn mặt & Gửi Đơn xin nghỉ
- **Cơ chế QR động ngắn hạn:** Tạo mã QR kèm token ngẫu nhiên lưu trong bộ nhớ đệm `IMemoryCache` (tự động hết hạn sau 5 phút).
- **Sinh viên dùng bằng điện thoại:** Quét mã để mở trang web đăng ký khuôn mặt (`enroll.html`) hoặc gửi đơn xin nghỉ (`leave.html`), không cần cài thêm ứng dụng.
- **Phương án dự phòng điểm danh:** Khi AI nhận diện sót hoặc sai, Giảng viên hiệu chỉnh thủ công (xem mục 3).

### 3. ✏️ Hiệu chỉnh Điểm danh & Chốt buổi học
- **Cập nhật trạng thái linh hoạt:** Giảng viên có thể điều chỉnh trạng thái từng sinh viên (*Có mặt / Vắng / Đi muộn / Có phép*) ngay sau khi AI quét hoặc trong lịch sử buổi học.
- **Quy trình đóng/mở phiên:** Hỗ trợ mở phiên (`/open-session`) và chốt phiên (`/finalize-session`) lưu trữ minh chứng ảnh chụp vào CSDL.

### 4. 📝 Quản lý & Duyệt Đơn xin nghỉ học trực tuyến
- **Nộp đơn có minh chứng:** Sinh viên gửi đơn xin nghỉ trực tuyến kèm hình ảnh giấy tờ/lý do.
- **Phê duyệt 1 chạm:** Giảng viên tiếp nhận, xem xét và bấm Duyệt/Từ chối trực tiếp trên app.
- **Tự động liên thông:** Khi đơn được duyệt, hệ thống tự động cập nhật trạng thái điểm danh buổi học đó thành **"Có phép"**.

### 5. 🔔 Thông báo đẩy Thời gian thực (Firebase Cloud Messaging)
- **Tích hợp Firebase Admin SDK & FCM:** Tự động gửi thông báo đẩy (Push Notification) đến điện thoại Giảng viên khi có sinh viên nộp đơn xin nghỉ học.
- **Điều hướng thông minh:** Giảng viên chạm vào thông báo để mở trực tiếp màn hình chi tiết lớp học phần cần xử lý.

### 6. 📅 Quản lý Thời khóa biểu tuần (Weekly Schedule)
- **Lịch giảng dạy trực quan:** Tổ chức lịch dạy từ Thứ 2 đến Chủ nhật, hiển thị rõ ca học, tên môn học và phòng học.
- **Liên kết điểm danh nhanh:** Nhấn trực tiếp vào ca học trong ngày để bắt đầu phiên điểm danh ngay lập tức.

### 7. ⚠️ Thống kê, Báo cáo & Cảnh báo Học tập
- **Cảnh báo nguy cơ cấm thi (Warning List):** Tự động phát hiện và hiển thị danh sách sinh viên vắng quá số buổi quy định với cơ chế phân trang cuộn vô tận (*Infinite Scrolling*).
- **Trực quan hóa số liệu (FL Chart):** Biểu đồ tròn tỷ lệ chuyên cần và biểu đồ cột xu hướng tham gia lớp học.

### 8. 📊 Nhập / Xuất dữ liệu Excel Hàng loạt
- **Xuất Báo cáo Excel chuẩn:** Tích hợp thư viện `ClosedXML` xuất file `.xlsx` đầy đủ thống kê điểm danh từng buổi, tổng số tiết vắng của từng sinh viên.
- **Import Sinh viên & Thời khóa biểu từ Excel:** Cho phép nhập danh sách lớp học phần và thời khóa biểu học kỳ từ file bảng tính Excel.

### 9. 🔐 Xác thực & Đa phương thức Đăng nhập
- **Google OAuth 2.0:** Hỗ trợ đăng nhập nhanh bằng tài khoản Google.
- **Cơ chế xác thực:** Mật khẩu được băm bằng thư viện `BCrypt.Net-Next`. Cấp phát cặp `Access Token` (JWT Bearer) và `Refresh Token` cho phiên làm việc. Phân quyền theo vai trò và theo lớp đang được hoàn thiện.

### 10. 🎨 Giao diện Chuẩn mực (Design System) & Dark Mode
- **Academic Vitality Design System:** Xây dựng theo tài liệu chuẩn nhận diện thương hiệu Đại học Đại Nam (`DESIGN.md`, tone màu cam chủ đạo `#FF6D00`, typography `Be Vietnam Pro`).
- **Hỗ trợ Dark Mode:** Chuyển đổi linh hoạt giữa giao diện Sáng / Tối (Light & Dark Theme).

---

## 🛠️ CÔNG NGHỆ SỬ DỤNG (TECH STACK)

### 1. Frontend (Mobile & Web App)
- **Framework:** `Flutter SDK ^3.11.1` (Dart) - Ứng dụng di động đa nền tảng (Android / iOS) và Web.
- **Quản lý trạng thái & Mạng:** `provider`, `dio`.
- **Thị giác & Phần cứng:** `camera`, `file_picker`.
- **Thông báo & Dịch vụ đám mây:** `firebase_core`, `firebase_messaging`, `flutter_local_notifications`, `firebase_auth`, `google_sign_in`.
- **Tiện ích & Báo cáo:** `qr_flutter` (Mã QR), `fl_chart` (Biểu đồ), `share_plus`, `screenshot`, `path_provider`, `google_fonts`.

### 2. Core Backend API
- **Nền tảng:** `ASP.NET Core Web API` (Chạy trên **.NET 10.0**).
- **ORM & Database:** `Entity Framework Core 10.0` (Code-First Migrations) kết nối `Microsoft SQL Server`.
- **Dịch vụ Đám mây & Push:** `FirebaseAdmin SDK v3.6.0` (Gửi thông báo đẩy FCM qua Service Account).
- **Báo cáo & Xử lý File:** `ClosedXML v0.105.1` (Tạo và đọc file Excel định dạng cao cấp).
- **Bảo mật:** `Microsoft.AspNetCore.Authentication.JwtBearer`, `BCrypt.Net-Next`, Token Caching (`IMemoryCache`).
- **API Documentation:** `Swashbuckle.AspNetCore` (Swagger UI tự động).

### 3. AI Microservice
- **Framework:** `FastAPI` (Python 3.10+) máy chủ ASGI hiệu năng cao `uvicorn`.
- **AI Core:** `face_recognition` (dựa trên thư viện C++ `dlib`) - Bóc tách 128 đặc trưng (face encodings) và so khớp khoảng cách Euclidean.
- **Computer Vision & Xử lý số:** `OpenCV`, `Pillow (PIL)`, `NumPy`, `SciPy` (Laplacian variance filter lọc ảnh mờ).

---

## 📁 CẤU TRÚC THƯ MỤC DỰ ÁN

```text
Smart_Attendance_App/
│
├── Backend/                         # Core Backend API (ASP.NET Core 10.0 C#)
│   ├── Controllers/                 # API Controllers (Auth, DiemDanh, DonXinNghi, LopHocPhan, Schedule, SinhVien, ThongBao)
│   ├── Models/                      # Database Entities & DTOs (ChiTietDiemDanh, DonXinNghi, LichSuDiemDanh...)
│   ├── Services/                    # Firebase Notification, AI Client, Data Repositories
│   ├── Data/ & Migrations/          # EF Core Code-First Migrations cho SQL Server
│   ├── Backend.csproj               # Cấu hình dependencies .NET 10
│   └── appsettings.example.json     # Mẫu cấu hình Connection String SQL Server & JWT (sao chép thành appsettings.json)
│
├── Backend_AI/                      # AI Microservice (Python FastAPI)
│   ├── main.py                      # Máy chủ FastAPI Server (/enroll, /recognize, Laplace blur filter)
│   ├── api.py                       # Lõi nhận diện khuôn mặt bóc tách vector dlib
│   ├── webcam_test.py               # Script test nhận diện qua Webcam thời gian thực
│   └── requirements.txt             # Danh sách thư viện Python (dlib, fastapi, opencv, scipy...)
│
├── frontend/                        # Ứng dụng di động & Web (Flutter)
│   ├── lib/
│   │   ├── screens/                 # 11 Màn hình (AI Attendance, Course Detail, Schedule, Warning, Report, Login, Account...)
│   │   ├── services/                # ApiClient (Dio), AuthService, PushNotificationService, CourseService
│   │   ├── models/                  # DTOs & Screen Models
│   │   ├── widgets/                 # Reusable UI Widgets theo Design System
│   │   ├── app_theme.dart           # Chủ đề thiết kế Academic Vitality (Light & Dark Mode)
│   │   └── firebase_options.dart    # Cấu hình Firebase đa nền tảng
│   └── pubspec.yaml                 # Cấu hình dependencies Flutter
│
├── DESIGN.md                        # Quy chuẩn thiết kế giao diện (Academic Vitality)
├── BAO_CAO_TIEN_DO_DU_AN.md         # Báo cáo đánh giá hiện trạng & tiến độ dự án
└── README.md                        # Tài liệu hướng dẫn & tổng quan dự án
```

---

## ⚙️ HƯỚNG DẪN CÀI ĐẶT & CHẠY DỰ ÁN

### 1. Yêu cầu hệ thống
- **Python 3.10+** (kèm Visual Studio C++ Build Tools trên Windows để biên dịch `dlib`).
- **.NET SDK 10.0+** (hoặc .NET SDK 8.0+ tương thích).
- **Flutter SDK 3.x**.
- **Microsoft SQL Server** (LocalDB hoặc SQL Server Express/Standard).

---

### 2. Khởi chạy AI Microservice (Python)
```bash
# 1. Di chuyển vào thư mục AI Service
cd Backend_AI

# 2. Tạo & Kích hoạt môi trường ảo
python -m venv venv
venv\Scripts\activate      # Trên Windows
# source venv/bin/activate # Trên MacOS/Linux

# 3. Cài đặt các thư viện phụ thuộc
pip install -r requirements.txt

# 4. Khởi chạy FastAPI Server (Mặc định chạy tại http://localhost:8000)
python main.py
# hoặc: uvicorn main:app --reload --port 8000
```
> *Tài liệu API Swagger tự động: [http://localhost:8000/docs](http://localhost:8000/docs)*

---

### 3. Khởi chạy Core Backend API (C#)
```bash
# 1. Di chuyển vào thư mục Backend
cd Backend

# 2. Sao chép appsettings.example.json thành appsettings.json, rồi điền ConnectionStrings (SQL Server của bạn) và JwtSettings:SecretKey (chuỗi ngẫu nhiên, tối thiểu 64 ký tự)

# 3. Áp dụng Database Migration
dotnet ef database update

# 4. Khởi chạy Backend Server (Mặc định chạy tại http://localhost:5275 hoặc https://localhost:7275)
dotnet run
```
> *Tài liệu API Swagger tự động: [http://localhost:5275/swagger](http://localhost:5275/swagger)*

---

### 4. Khởi chạy Mobile App (Flutter)
```bash
# 1. Di chuyển vào thư mục Frontend
cd frontend

# 2. Tải các gói phụ thuộc
flutter pub get

# 3. Khởi chạy ứng dụng (trên thiết bị thật, máy ảo Android/iOS hoặc trình duyệt Web)
flutter run
```

---

## 📚 TÀI LIỆU THAM KHẢO & CREDIT
- Thư viện nhận diện khuôn mặt mã nguồn mở [face_recognition](https://github.com/ageitgey/face_recognition) của tác giả **Adam Geitgey**.
- Thuật toán trích xuất đặc trưng và HOG/ResNet từ thư viện [dlib](http://dlib.net/) của tác giả **Davis King**.
- Firebase Cloud Messaging và các công nghệ nền tảng từ Microsoft, Google.
- Xin gửi lời cảm ơn sâu sắc đến **TS. Trần Quý Nam** đã tận tình hướng dẫn và định hướng để hoàn thiện đồ án này.
