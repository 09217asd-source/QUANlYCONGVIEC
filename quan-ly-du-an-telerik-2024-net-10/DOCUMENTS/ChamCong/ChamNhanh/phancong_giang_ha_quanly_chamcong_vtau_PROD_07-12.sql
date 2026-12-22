/* =====================================================================================================================
   Giao Mr Giang + Ms Hà (trưởng nhóm thời vụ, quản lý chấm công BÊN NGOÀI) QUẢN LÝ CHẤM CÔNG dự án 26.clyshubvtau (07/12/2026)
   — CHỈ DỮ LIỆU PROD. Chủ dự án 07/12: «hai người này là quản lý chấm công bên ngoài, lao động thời vụ, chỉ phân quyền quản lý chấm công thôi».
   - KHÔNG tạo tài khoản, KHÔNG gán nhóm quyền / vai trò: dùng thẻ QR cá nhân (người `ns:`), phạm vi chỉ dự án này.
   - Quyen = 6 = 2 chấm hộ / điểm danh + 4 duyệt chấm công. KHÔNG 8 (duyệt cuối tháng — ns: cũng bị chặn) và KHÔNG 16 (theo dõi chi phí).
   - Giữ nguyên LoaiNhanVienId 9 (thời vụ) của hai người.
   - Ms Hà: CHƯA có hồ sơ trên PROD (sheet chỉ ghi «Nhóm Ms Hà») → điền @HaNsId khi đã có hồ sơ (họ tên + CCCD + SĐT), để NULL thì chỉ giao Giang.
   Idempotent (như lệnh 'pq-cap' của sp_CL_CHAMNHANH). Trước khi chạy: dự án không có dòng CL_CHAMNHANH_QUANLY nào (kiểm 07/12).
   Đã chạy: PROD 07/12 18:27 ✓ (chủ dự án «Chạy PROD») — chỉ Giang: 1 dòng Quyen 6, fn_CL_CHAMNHANH_Quyen(ns:) = 7; thẻ QR cá nhân cấp sau qua the-cap (ceo) ✓. Hà chưa chạy (chưa hồ sơ). DEV: không chạy (dữ liệu).
   Phục hồi: UPDATE dbo.CL_CHAMNHANH_QUANLY SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = 'phuchoi'
             WHERE NguoiCap = 'claude:pq-vtau-0712' AND TrangThai = 1;
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @DuAnId UNIQUEIDENTIFIER = (SELECT Id FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn = '26.clyshubvtau' AND ISNULL(IsDeleted, 0) = 0);
DECLARE @GiangNsId UNIQUEIDENTIFIER = 'F8F93235-944B-4E45-A09B-48216DB34A3E';   -- Lưu Văn Giang, CTV-036085009550
DECLARE @HaNsId    UNIQUEIDENTIFIER = NULL;                                      -- Ms Hà: điền khi có hồ sơ
IF @DuAnId IS NULL THROW 50001, N'Không thấy dự án 26.clyshubvtau.', 1;
DECLARE @ns TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
INSERT @ns SELECT Id FROM (VALUES (@GiangNsId), (@HaNsId)) v(Id) WHERE Id IS NOT NULL;
IF EXISTS (SELECT 1 FROM @ns n WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN d WHERE d.NhanSuId = n.Id AND d.DuAnId = @DuAnId))
    THROW 50002, N'Có người chưa thuộc nhân lực dự án.', 1;
IF EXISTS (SELECT 1 FROM @ns n WHERE dbo.fn_CL_CHAMNHANH_ThieuTTNS(n.Id) <> N'') THROW 50003, N'Hồ sơ chưa đủ thông tin.', 1;
DECLARE @Q TINYINT = 6, @u NVARCHAR(50) = N'claude:pq-vtau-0712', @gc NVARCHAR(200) = N'07/12 chủ dự án: quản lý chấm công bên ngoài (thời vụ) — chỉ chấm công';

BEGIN TRAN;
    UPDATE q SET Quyen = @Q, NgayCap = GETDATE(), NguoiCap = @u, UyQuyenTuId = NULL, Cap = 0, HieuLucTu = NULL, HetHan = NULL, Kenh = NULL, GhiChu = @gc
    FROM dbo.CL_CHAMNHANH_QUANLY q JOIN @ns n ON n.Id = q.NhanSuId WHERE q.DuAnId = @DuAnId AND q.TrangThai = 1;
    INSERT dbo.CL_CHAMNHANH_QUANLY (NhanSuId, DuAnId, Quyen, GhiChu, NguoiCap)
    SELECT n.Id, @DuAnId, @Q, @gc, @u FROM @ns n
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = n.Id AND q.DuAnId = @DuAnId AND q.TrangThai = 1);
COMMIT;

SELECT t.MaNhanSu, t.HoTen, q.Quyen, q.NguoiCap,
       dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(t.Id AS VARCHAR(36)), @DuAnId) AS QuyenNs,
       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE x WHERE x.NhanSuId = t.Id AND x.Loai = 'CANHAN' AND x.TrangThai = 1) AS TheQR
FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
WHERE q.DuAnId = @DuAnId AND q.TrangThai = 1;
