/* =====================================================================================================
   Phase 23 (30/11/2026) — Index cho Quản lý công việc (chỉ THÊM index, không đổi dữ liệu/cấu trúc cột).
   Đo trên PROD (bản sao tạm trong tempdb, 30/11/2026):
     - Chi tiết theo việc  DUAN_QUANLYCONGVIEC_CHITIET.CongViecId (12.422 dòng): 2.325 µs → 20 µs / lần tìm
     - Việc con           DUAN_QUANLYCONGVIEC.ParentId (5.083 dòng):           588 µs →  53 µs / lần tìm
   Dùng ở: mở popup công việc (GetByPost: chi tiết, tệp), hộp duyệt (fn_QCV_TinhTrangDuyet tính theo TỪNG việc,
   sp_QCV_DUYET_*), danh sách chi tiết, gợi ý vị trí hiện trường (CHAMCONG theo người + ngày).
   Chạy lại nhiều lần an toàn (IF NOT EXISTS). Bảng nhỏ (< 200 dòng) không thêm.
   ===================================================================================================== */
SET NOCOUNT ON;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.DUAN_QUANLYCONGVIEC_CHITIET') AND name = 'IX_DUAN_QUANLYCONGVIEC_CHITIET_CongViecId')
    CREATE NONCLUSTERED INDEX IX_DUAN_QUANLYCONGVIEC_CHITIET_CongViecId
        ON dbo.DUAN_QUANLYCONGVIEC_CHITIET (CongViecId) INCLUDE (TrangThaiId, SoGioCong, IsDeleted, DuyetGio, NgayHoanThanh);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.DUAN_QUANLYCONGVIEC_TEPDINHKEM') AND name = 'IX_DUAN_QUANLYCONGVIEC_TEPDINHKEM_LienKetId')
    CREATE NONCLUSTERED INDEX IX_DUAN_QUANLYCONGVIEC_TEPDINHKEM_LienKetId ON dbo.DUAN_QUANLYCONGVIEC_TEPDINHKEM (LienKetId);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.DUAN_QUANLYCONGVIEC') AND name = 'IX_DUAN_QUANLYCONGVIEC_ParentId')
    CREATE NONCLUSTERED INDEX IX_DUAN_QUANLYCONGVIEC_ParentId ON dbo.DUAN_QUANLYCONGVIEC (ParentId) WHERE ParentId IS NOT NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.DUAN_QUANLYCONGVIEC') AND name = 'IX_DUAN_QUANLYCONGVIEC_AssignTo')
    CREATE NONCLUSTERED INDEX IX_DUAN_QUANLYCONGVIEC_AssignTo
        ON dbo.DUAN_QUANLYCONGVIEC (AssignTo) INCLUDE (TrangThaiId, IsDeleted, IsXacNhan, NguoiThucHienId, ParentId);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.DUAN_QUANLYCONGVIEC') AND name = 'IX_DUAN_QUANLYCONGVIEC_NguoiThucHienId')
    CREATE NONCLUSTERED INDEX IX_DUAN_QUANLYCONGVIEC_NguoiThucHienId
        ON dbo.DUAN_QUANLYCONGVIEC (NguoiThucHienId) INCLUDE (TrangThaiId, IsDeleted, IsXacNhan, AssignTo, DuAnId);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.CHAMCONG') AND name = 'IX_CHAMCONG_NhanVienId_NgayThang')
    CREATE NONCLUSTERED INDEX IX_CHAMCONG_NhanVienId_NgayThang ON dbo.CHAMCONG (NhanVienId, NgayThang) INCLUDE (IsDeleted, IsChamCongTaiHienTruong);
GO
