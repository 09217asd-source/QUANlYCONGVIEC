/* 01/12/2026 — NHÂN SỰ LƯƠNG LINH HOẠT: không áp mức sàn (mức Thang bảng lương / Lmin) khi rà soát Sổ lương.
   Người dùng xác nhận: «Riêng Hồ Hữu Hiếu thì linh hoạt» (Tổng Giám đốc — Lương CB theo quyết định, có tháng 0).
   Sổ lương đọc cờ LinhHoat qua sp_HR_SOLUONG_DonVi (danh sách nhân sự). PROD + DEV. Chạy lại được. */
IF OBJECT_ID('dbo.HR_LUONG_LINHHOAT') IS NULL
CREATE TABLE dbo.HR_LUONG_LINHHOAT (
    NhanSuId UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_LUONG_LINHHOAT PRIMARY KEY,
    GhiChu NVARCHAR(500) NULL, NguoiTao NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL DEFAULT GETDATE());
GO
INSERT dbo.HR_LUONG_LINHHOAT (NhanSuId, GhiChu, NguoiTao)
SELECT n.Id, N'Lương linh hoạt theo quyết định (Tổng Giám đốc) — không áp mức sàn thang / Lmin', N'ceo'
FROM dbo.THONGTINNHANSU n
WHERE n.HoTen = N'Hồ Hữu Hiếu' AND ISNULL(n.IsDeleted, 0) = 0
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_LINHHOAT x WHERE x.NhanSuId = n.Id);
SELECT n.HoTen, x.GhiChu FROM dbo.HR_LUONG_LINHHOAT x JOIN dbo.THONGTINNHANSU n ON n.Id = x.NhanSuId;
GO
