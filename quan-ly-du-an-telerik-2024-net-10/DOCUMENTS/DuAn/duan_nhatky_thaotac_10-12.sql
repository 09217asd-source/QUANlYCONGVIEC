/* ============================================================================
   10/12/2026 — Nhật ký thao tác nhạy cảm màn Quản lý dự án (THEM / XOA / SUA_HOPDONG / DONG / DOI_TRANGTHAI).
   Sửa lỗi: quyen_phamvi_quanlyduan_09-12.sql tạo bảng tên DUAN_QUANLYDUAN_NHATKY bằng «IF OBJECT_ID IS NULL»,
   nhưng tên đó ĐÃ là bảng nhật ký thi công (QLDA 360: Ngay, ThoiTiet, SoNhanLuc…) → lệnh tạo bị bỏ qua,
   BE ghi cột HanhDong/NoiDung/Nguoi lỗi ngầm → chưa từng ghi được dòng nào. Nay dùng bảng riêng tên khác.
   BE: QuanLyDuAnController.PhamVi.cs GhiNhatKyDuAn ghi vào bảng này; route nhatky-thaotac đọc.
   Chỉ thêm, không sửa / xoá. Không đụng bảng nhật ký thi công.
   Đã chạy: DEV 10/12/2026 + PROD 10/12/2026 (chủ dự án «Chạy PROD») — cấu trúc bảng + chỉ mục khớp hai bên.
   Phục hồi: DROP TABLE dbo.DUAN_QUANLYDUAN_THAOTAC_LOG (bảng mới, chưa ai dùng).
   ============================================================================ */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_THAOTAC_LOG') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_THAOTAC_LOG (
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DUAN_QUANLYDUAN_THAOTAC_LOG PRIMARY KEY,
    DuAnId UNIQUEIDENTIFIER NULL,
    HanhDong VARCHAR(30) NOT NULL,
    NoiDung NVARCHAR(MAX) NULL,
    Nguoi NVARCHAR(100) NULL,
    NguoiThat NVARCHAR(200) NULL,
    IP VARCHAR(64) NULL,
    NgayTao DATETIME NOT NULL CONSTRAINT DF_DUAN_QUANLYDUAN_THAOTAC_LOG_NgayTao DEFAULT (GETDATE())
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_QUANLYDUAN_THAOTAC_LOG_DuAn' AND object_id = OBJECT_ID('dbo.DUAN_QUANLYDUAN_THAOTAC_LOG'))
CREATE INDEX IX_DUAN_QUANLYDUAN_THAOTAC_LOG_DuAn ON dbo.DUAN_QUANLYDUAN_THAOTAC_LOG (DuAnId, NgayTao DESC);
GO
