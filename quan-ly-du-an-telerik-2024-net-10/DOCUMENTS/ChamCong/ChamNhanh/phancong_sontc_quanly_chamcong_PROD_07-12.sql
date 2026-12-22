/* =====================================================================================================================
   Giao sontc (Trịnh Cao Sơn) QUẢN LÝ CHẤM CÔNG 5 dự án có người lao động (07/12/2026) — CHỈ DỮ LIỆU PROD
   Chủ dự án: «Phân công sontc quản lý chấm công dự án trên PROD» → chọn «Cả 5 dự án» + quyền «Đủ» (30 = 2 chấm hộ/điểm danh
   · 4 duyệt · 8 duyệt cuối · 16 theo dõi chi phí).
   Dự án: IB2600446273 (ĐU Lái Thiêu), 26.clshdutg (ĐU Thuận Giao), 26.clsh.bhh (ĐU Bình Hưng Hòa), 26.clshubtg (UBND Thuận Giao), CM_CL_SL (Cà Mau).
   Cùng logic lệnh 'pq-cap' của sp_CL_CHAMNHANH (đã có dòng còn hiệu lực thì cập nhật quyền, chưa có thì thêm) — idempotent.
   Trước khi chạy: sontc KHÔNG có dòng nào trong CL_CHAMNHANH_QUANLY (kiểm 07/12) → không cần bảng sao lưu.
   Đã chạy: PROD 07/12 ✓ — 5 dòng Quyen 30, fn_CL_CHAMNHANH_Quyen(sontc) = 15 ở cả 5 dự án. DEV: không chạy (dữ liệu, không phải đối tượng).
   Phục hồi: UPDATE dbo.CL_CHAMNHANH_QUANLY SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = 'phuchoi'
             WHERE NguoiCap = 'claude:pq-sontc-0712' AND TrangThai = 1;
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @ns UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = 'sontc' AND ISNULL(IsDeleted, 0) = 0);
IF @ns IS NULL THROW 50001, N'sontc chưa nối hồ sơ nhân sự (TAIKHOAN.NhanSuId).', 1;
IF dbo.fn_CL_CHAMNHANH_ThieuTTNS(@ns) <> N'' THROW 50002, N'Hồ sơ sontc chưa đủ thông tin.', 1;
DECLARE @Q TINYINT = 30, @u NVARCHAR(50) = N'claude:pq-sontc-0712';
DECLARE @da TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
INSERT @da SELECT Id FROM dbo.DUAN_QUANLYDUAN WHERE ISNULL(IsDeleted, 0) = 0
       AND MaDuAn IN ('IB2600446273', '26.clshdutg', '26.clsh.bhh', '26.clshubtg', 'CM_CL_SL');
IF (SELECT COUNT(*) FROM @da) <> 5 THROW 50003, N'Không đủ 5 dự án.', 1;

BEGIN TRAN;
    UPDATE q SET Quyen = @Q, NgayCap = GETDATE(), NguoiCap = @u, UyQuyenTuId = NULL, Cap = 0, HieuLucTu = NULL, HetHan = NULL, Kenh = NULL,
           GhiChu = N'07/12 chủ dự án: giao quản lý chấm công dự án'
    FROM dbo.CL_CHAMNHANH_QUANLY q JOIN @da d ON d.Id = q.DuAnId WHERE q.NhanSuId = @ns AND q.TrangThai = 1;
    INSERT dbo.CL_CHAMNHANH_QUANLY (NhanSuId, DuAnId, Quyen, GhiChu, NguoiCap)
    SELECT @ns, d.Id, @Q, N'07/12 chủ dự án: giao quản lý chấm công dự án', @u FROM @da d
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.DuAnId = d.Id AND q.TrangThai = 1);
COMMIT;

SELECT P.MaDuAn, q.Quyen, q.Cap, q.NguoiCap FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.DUAN_QUANLYDUAN P ON P.Id = q.DuAnId
WHERE q.NhanSuId = @ns AND q.TrangThai = 1 ORDER BY P.MaDuAn;
