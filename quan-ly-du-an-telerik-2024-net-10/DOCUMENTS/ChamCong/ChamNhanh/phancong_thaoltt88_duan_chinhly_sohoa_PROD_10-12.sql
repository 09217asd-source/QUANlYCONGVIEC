/* =====================================================================================================================
   Giao thaoltt88 (Lê Thị Thanh Thảo — hồ sơ 6F80ED24…) QUẢN LÝ CHẤM CÔNG mọi dự án CHỈNH LÝ – SỐ HOÁ đang chạy (10/12/2026) — DỮ LIỆU PROD
   Chủ dự án: «phân cho thaoltt88 quản lý chấm công tất cả dự án chỉnh lý số hoá đang có trên PROD»
   → chọn phạm vi «14 dự án đang chạy» (có người lao động / chấm công hoặc mã 26.*) + mức «Toàn quyền» (Quyen 30 = 2 chấm hộ · 4 duyệt · 8 duyệt cuối · 16 chi phí).
   5 dự án đã giao sáng 10/12 (phancong_thaoltt88_theo_sontc_PROD_10-12.sql, NguoiCap claude:pq-thaoltt88-1012, Quyen 30) → GIỮ NGUYÊN, không ghi đè.
   Tệp này chỉ THÊM dòng cho dự án chưa có (NguoiCap claude:pq-thaoltt88-clsh-1012); dự án đã có dòng còn hiệu lực mà Quyen < 30 thì nâng lên 30.
   Cùng logic lệnh 'pq-cap' sp_CL_CHAMNHANH. DEV: các mã dự án không có ở DEV → không chạy.
   Đã chạy: PROD 10/12 (chủ dự án yêu cầu trực tiếp trên PROD).
   Phục hồi: UPDATE dbo.CL_CHAMNHANH_QUANLY SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = 'phuchoi'
             WHERE NguoiCap = 'claude:pq-thaoltt88-clsh-1012' AND TrangThai = 1;
             (dòng được NÂNG quyền ghi ở _bk_CL_CHAMNHANH_QUANLY_thaoltt88_20261210 → UPDATE Quyen theo Id từ bảng sao lưu)
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @ns UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = 'thaoltt88' AND ISNULL(IsDeleted, 0) = 0);
IF @ns IS NULL THROW 50001, N'thaoltt88 chưa nối hồ sơ nhân sự (TAIKHOAN.NhanSuId).', 1;
DECLARE @u NVARCHAR(50) = N'claude:pq-thaoltt88-clsh-1012', @gc NVARCHAR(300) = N'10/12 chủ dự án: quản lý chấm công mọi dự án chỉnh lý – số hoá đang chạy';
DECLARE @ma TABLE (Ma NVARCHAR(100) PRIMARY KEY);
INSERT @ma VALUES (N'26.clsh.bhh'), (N'26.clsh.hoahoi'), (N'26.clshdutg'), (N'26.clshlonghai'), (N'26.clshubtg'), (N'26.cly.dhdn'), (N'26.cly.thongnhat'),
                  (N'26.clynhontrach'), (N'26.clyshubvtau'), (N'26.shtudn'), (N'26.shtuvl'), (N'CM_CL_SL'), (N'IB2600446273'), (N'sh_CM');
DECLARE @da TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
INSERT @da SELECT P.Id FROM dbo.DUAN_QUANLYDUAN P JOIN @ma m ON m.Ma = P.MaDuAn WHERE ISNULL(P.IsDeleted, 0) = 0 AND P.IsActived = 1;
IF (SELECT COUNT(*) FROM @da) <> 14 THROW 50003, N'Không đủ 14 dự án (mã đổi / trùng / đã đóng) — kiểm lại danh sách.', 1;

IF OBJECT_ID('dbo._bk_CL_CHAMNHANH_QUANLY_thaoltt88_20261210') IS NULL
    SELECT * INTO dbo._bk_CL_CHAMNHANH_QUANLY_thaoltt88_20261210 FROM dbo.CL_CHAMNHANH_QUANLY WHERE NhanSuId = @ns;

BEGIN TRAN;
    UPDATE q SET Quyen = 30, NgayCap = GETDATE(), NguoiCap = @u, GhiChu = @gc
    FROM dbo.CL_CHAMNHANH_QUANLY q JOIN @da d ON d.Id = q.DuAnId WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND q.Quyen < 30;
    INSERT dbo.CL_CHAMNHANH_QUANLY (NhanSuId, DuAnId, Quyen, GhiChu, NguoiCap)
    SELECT @ns, d.Id, 30, @gc, @u FROM @da d
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.DuAnId = d.Id AND q.TrangThai = 1);
COMMIT;

SELECT P.MaDuAn, q.Quyen, q.NguoiCap, dbo.fn_CL_CHAMNHANH_Quyen(N'thaoltt88', P.Id) AS QuyenHieuLuc
FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.DUAN_QUANLYDUAN P ON P.Id = q.DuAnId
WHERE q.NhanSuId = @ns AND q.TrangThai = 1 ORDER BY P.MaDuAn;
