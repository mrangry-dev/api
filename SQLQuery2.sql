-- Tạo Database
CREATE DATABASE QuanLyDuLich;
GO

USE QuanLyDuLich;
GO

-- 1. Bảng VaiTro
CREATE TABLE VaiTro (
    MaVaiTro INT IDENTITY(1,1) PRIMARY KEY,
    TenVaiTro NVARCHAR(50) NOT NULL
);
GO

-- 2. Bảng NguoiDung
CREATE TABLE NguoiDung (
    MaNguoiDung INT IDENTITY(1,1) PRIMARY KEY,
    MaVaiTro INT NOT NULL,
    HoTen NVARCHAR(100) NOT NULL,
    Email VARCHAR(100) UNIQUE NOT NULL,
    SoDienThoai VARCHAR(20),
    MatKhau VARCHAR(255) NOT NULL,
    TrangThai BIT DEFAULT 1, -- 1: Hoạt động, 0: Khóa
    CONSTRAINT FK_NguoiDung_VaiTro FOREIGN KEY (MaVaiTro) REFERENCES VaiTro(MaVaiTro)
);
GO

-- 3. Bảng DiaDiem
CREATE TABLE DiaDiem (
    MaDiaDiem INT IDENTITY(1,1) PRIMARY KEY,
    TenDiaDiem NVARCHAR(100) NOT NULL
);
GO

-- 4. Bảng Tour
CREATE TABLE Tour (
    MaTour INT IDENTITY(1,1) PRIMARY KEY,
    TenTour NVARCHAR(255) NOT NULL,
    MoTa NVARCHAR(MAX),
    MaDiaDiem INT NOT NULL,
    GiaCoBan DECIMAL(18,2) NOT NULL,
    ThoiLuong NVARCHAR(50), -- Ví dụ: '3 ngày 2 đêm'
    CONSTRAINT FK_Tour_DiaDiem FOREIGN KEY (MaDiaDiem) REFERENCES DiaDiem(MaDiaDiem)
);
GO

-- 5. Bảng LichTrinh
CREATE TABLE LichTrinh (
    MaLichTrinh INT IDENTITY(1,1) PRIMARY KEY,
    MaTour INT NOT NULL,
    NgayThu INT NOT NULL,
    TieuDe NVARCHAR(255) NOT NULL,
    HoatDong NVARCHAR(MAX),
    CONSTRAINT FK_LichTrinh_Tour FOREIGN KEY (MaTour) REFERENCES Tour(MaTour)
);
GO

-- 6. Bảng LichKhoiHanh
CREATE TABLE LichKhoiHanh (
    MaLichKhoiHanh INT IDENTITY(1,1) PRIMARY KEY,
    MaTour INT NOT NULL,
    NgayDi DATETIME NOT NULL,
    NgayVe DATETIME NOT NULL,
    SoChoToiDa INT NOT NULL,
    SoChoDaDat INT DEFAULT 0,
    GiaThucTe DECIMAL(18,2) NOT NULL,
    CONSTRAINT FK_LichKhoiHanh_Tour FOREIGN KEY (MaTour) REFERENCES Tour(MaTour)
);
GO

-- 7. Bảng PhieuDatTour (Bookings)
CREATE TABLE PhieuDatTour (
    MaPhieuDat INT IDENTITY(1,1) PRIMARY KEY,
    MaKhachHang INT NOT NULL,
    MaLichKhoiHanh INT NOT NULL,
    NgayDat DATETIME DEFAULT GETDATE(),
    SoLuongKhach INT NOT NULL,
    TongTien DECIMAL(18,2) NOT NULL,
    TrangThai VARCHAR(50) DEFAULT 'ChoDuyet', -- ChoDuyet, DaXacNhan, DaHuy, DaHoanTien
    CONSTRAINT FK_PhieuDatTour_NguoiDung FOREIGN KEY (MaKhachHang) REFERENCES NguoiDung(MaNguoiDung),
    CONSTRAINT FK_PhieuDatTour_LichKhoiHanh FOREIGN KEY (MaLichKhoiHanh) REFERENCES LichKhoiHanh(MaLichKhoiHanh)
);
GO

-- 8. Bảng HoaDon (Invoices)
CREATE TABLE HoaDon (
    MaHoaDon INT IDENTITY(1,1) PRIMARY KEY,
    MaPhieuDat INT NOT NULL,
    SoTien DECIMAL(18,2) NOT NULL,
    PhuongThucThanhToan VARCHAR(50), -- VNPay, Momo, TienMat...
    NgayThanhToan DATETIME DEFAULT GETDATE(),
    TrangThai VARCHAR(50), -- ThanhCong, ThatBai
    CONSTRAINT FK_HoaDon_PhieuDatTour FOREIGN KEY (MaPhieuDat) REFERENCES PhieuDatTour(MaPhieuDat)
);
GO

-- 9. Bảng DanhGia (Reviews)
CREATE TABLE DanhGia (
    MaDanhGia INT IDENTITY(1,1) PRIMARY KEY,
    MaTour INT NOT NULL,
    MaKhachHang INT NOT NULL,
    DiemSo INT CHECK (DiemSo >= 1 AND DiemSo <= 5),
    BinhLuan NVARCHAR(MAX),
    NgayTao DATETIME DEFAULT GETDATE(),
    DaAn BIT DEFAULT 0, -- 0: Hiện, 1: Ẩn
    CONSTRAINT FK_DanhGia_Tour FOREIGN KEY (MaTour) REFERENCES Tour(MaTour),
    CONSTRAINT FK_DanhGia_NguoiDung FOREIGN KEY (MaKhachHang) REFERENCES NguoiDung(MaNguoiDung)
);
GO
USE QuanLyDuLich;
GO

-- 1. Thêm dữ liệu bảng VaiTro
INSERT INTO VaiTro (TenVaiTro)
VALUES 
(N'Admin'),
(N'Nhân viên'),
(N'Khách hàng');
GO

-- 2. Thêm dữ liệu bảng NguoiDung (Giả sử mật khẩu đã được băm)
INSERT INTO NguoiDung (MaVaiTro, HoTen, Email, SoDienThoai, MatKhau, TrangThai)
VALUES 
(1, N'Quản Trị Viên', 'admin@tour.com', '0901234567', 'hashed_pwd_admin', 1),
(2, N'Nguyễn Văn Staff', 'staff1@tour.com', '0912345678', 'hashed_pwd_staff', 1),
(3, N'Trần Khách Hàng', 'khachhang1@gmail.com', '0923456789', 'hashed_pwd_kh1', 1),
(3, N'Lê Thị Khách', 'khachhang2@gmail.com', '0934567890', 'hashed_pwd_kh2', 1);
GO

-- 3. Thêm dữ liệu bảng DiaDiem
INSERT INTO DiaDiem (TenDiaDiem)
VALUES 
(N'Đà Nẵng - Hội An'),
(N'Phú Quốc'),
(N'Sapa - Lào Cai');
GO

-- 4. Thêm dữ liệu bảng Tour
INSERT INTO Tour (TenTour, MoTa, MaDiaDiem, GiaCoBan, ThoiLuong)
VALUES 
(N'Khám Phá Đà Nẵng - Hội An Trọn Gói', N'Trải nghiệm phố cổ và Bà Nà Hills tuyệt đẹp.', 1, 3500000.00, N'3 ngày 2 đêm'),
(N'Nghỉ Dưỡng Đảo Ngọc Phú Quốc', N'Tận hưởng biển xanh cát trắng và hải sản tươi sống.', 2, 5200000.00, N'4 ngày 3 đêm');
GO

-- 5. Thêm dữ liệu bảng LichTrinh (Chi tiết từng ngày cho Tour Đà Nẵng)
INSERT INTO LichTrinh (MaTour, NgayThu, TieuDe, HoatDong)
VALUES 
(1, 1, N'Đón khách - Khám phá Sơn Trà - Hội An', N'Sáng: Đón sân bay. Chiều: Viếng chùa Linh Ứng. Tối: Dạo phố cổ Hội An.'),
(1, 2, N'Bà Nà Hills - Cầu Vàng', N'Sáng: Lên cáp treo đi Bà Nà. Chiều: Tham gia các trò chơi tại Fantasy Park.'),
(1, 3, N'Mua sắm đặc sản - Tiễn khách', N'Sáng: Mua sắm tại chợ Hàn. Trưa: Tiễn khách ra sân bay.');
GO

-- 6. Thêm dữ liệu bảng LichKhoiHanh (Các đợt mở bán)
INSERT INTO LichKhoiHanh (MaTour, NgayDi, NgayVe, SoChoToiDa, SoChoDaDat, GiaThucTe)
VALUES 
(1, '2026-11-15 08:00:00', '2026-11-17 17:00:00', 25, 2, 3500000.00), -- Tour Đà Nẵng đợt 1
(1, '2026-12-24 08:00:00', '2026-12-26 17:00:00', 30, 0, 4000000.00), -- Tour Đà Nẵng dịp Noel (giá cao hơn)
(2, '2026-11-20 07:00:00', '2026-11-23 18:00:00', 20, 0, 5200000.00); -- Tour Phú Quốc
GO

-- 7. Thêm dữ liệu bảng PhieuDatTour 
-- (Khách hàng ID = 3 đặt Tour Đà Nẵng đợt 1 (Mã lịch = 1) cho 2 người)
INSERT INTO PhieuDatTour (MaKhachHang, MaLichKhoiHanh, NgayDat, SoLuongKhach, TongTien, TrangThai)
VALUES 
(3, 1, GETDATE(), 2, 7000000.00, 'DaXacNhan');
GO

-- 8. Thêm dữ liệu bảng HoaDon (Thanh toán cho phiếu đặt tour ID = 1)
INSERT INTO HoaDon (MaPhieuDat, SoTien, PhuongThucThanhToan, NgayThanhToan, TrangThai)
VALUES 
(1, 7000000.00, 'VNPay', GETDATE(), 'ThanhCong');
GO

-- 9. Thêm dữ liệu bảng DanhGia 
-- (Khách hàng ID = 3 đánh giá Tour Đà Nẵng sau khi đi về)
INSERT INTO DanhGia (MaTour, MaKhachHang, DiemSo, BinhLuan, NgayTao, DaAn)
VALUES 
(1, 3, 5, N'Hướng dẫn viên nhiệt tình, lịch trình hợp lý. Rất đáng tiền!', GETDATE(), 0);
GO
select * from nguoidung
select * from hoadon
SELECT * FROM PhieuDatTour;
select * from LichKhoiHanh
 select * from hoadon
select * from vaitro
 select * from tour
  select * from diadiem 
   select * from lichtrinh
 
   