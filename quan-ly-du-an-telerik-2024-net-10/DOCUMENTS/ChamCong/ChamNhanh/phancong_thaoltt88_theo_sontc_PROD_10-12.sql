/* =====================================================================================================================
   Giao thaoltt88 (Lê Thị Thanh Thảo — hồ sơ 6F80ED24…, tạo 08/12) QUẢN LÝ CHẤM CÔNG mọi dự án sontc đang quản lý (10/12/2026) — DỮ LIỆU PROD
   Chủ dự án: «test thêm thaoltt88 vào người chấm công tất cả dự án do sontc quản lý».
   «Dự án sontc quản lý» = dòng CL_CHAMNHANH_QUANLY còn hiệu lực của sontc CÓ DuAnId (không lấy dòng «mọi dự án» DuAnId NULL —
   dòng đó do nhóm «Dự án – Điều phối» tự cấp, NguoiCap he-thong:dieuphoi; thaoltt88 không thuộc nhóm đó).
   PROD 10/12: 5 dự án IB2600446273, 26.clshdutg, 26.clsh.bhh, 26.clshubtg, CM_CL_SL — Quyen 30 (2 chấm hộ/điểm danh · 4 duyệt · 8 duyệt cuối · 16 chi phí).
   thaoltt88 nhận CÙNG quyền với dòng của sontc ở từng dự án. Cùng logic lệnh 'pq-cap' sp_CL_CHAMNHANH (thiếu CCCD/SĐT không chặn từ 09/12).
   Idempotent: đã có dòng còn hiệu lực → cập nhật quyền; chưa có → thêm. Trước khi chạy thaoltt88 KHÔNG có dòng nào (kiểm 10/12) → không cần bảng sao lưu.
   DEV: sontc không có dòng theo dự án (5 dự án không tồn tại ở DEV) → chạy ra 0 dòng, không cần chạy.
   Đã chạy: thử PROD trong giao dịch ROLLBACK 10/12 ✓ (chưa ghi). Ghi thật PROD 10/12 ✓ (chủ dự án «Chạy PROD») — 5 dòng, kiểm kết nối mới 5.
   Phục hồi: UPDATE dbo.CL_CHAMNHANH_QUANLY SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = 'phuchoi'
             WHERE NguoiCap = 'claude:pq-thaoltt88-1012' AND TrangThai = 1;
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @ns UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = 'thaoltt88' AND ISNULL(IsDeleted, 0) = 0);
DECLARE @son UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = 'sontc' AND ISNULL(IsDeleted, 0) = 0);
IF @ns IS NULL THROW 50001, N'thaoltt88 chưa nối hồ sơ nhân sự (TAIKHOAN.NhanSuId).', 1;
IF @son IS NULL THROW 50002, N'sontc chưa nối hồ sơ nhân sự.', 1;
DECLARE @u NVARCHAR(50) = N'claude:pq-thaoltt88-1012', @gc NVARCHAR(300) = N'10/12 chủ dự án: quản lý chấm công như sontc';
DECLARE @da TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Quyen TINYINT);
INSERT @da SELECT q.DuAnId, MAX(q.Quyen) FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.DUAN_QUANLYDUAN P ON P.Id = q.DuAnId AND ISNULL(P.IsDeleted, 0) = 0
WHERE q.NhanSuId = @son AND q.TrangThai = 1 AND q.DuAnId IS NOT NULL
  AND (q.HieuLucTu IS NULL OR q.HieuLucTu <= GETDATE()) AND (q.HetHan IS NULL OR q.HetHan >= GETDATE())
GROUP BY q.DuAnId;

BEGIN TRAN;
    UPDATE q SET Quyen = d.Quyen, NgayCap = GETDATE(), NguoiCap = @u, UyQuyenTuId = NULL, Cap = 0, HieuLucTu = NULL, HetHan = NULL, Kenh = NULL, GhiChu = @gc
    FROM dbo.CL_CHAMNHANH_QUANLY q JOIN @da d ON d.Id = q.DuAnId WHERE q.NhanSuId = @ns AND q.TrangThai = 1;
    INSERT dbo.CL_CHAMNHANH_QUANLY (NhanSuId, DuAnId, Quyen, GhiChu, NguoiCap)
    SELECT @ns, d.Id, d.Quyen, @gc, @u FROM @da d
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.DuAnId = d.Id AND q.TrangThai = 1);
COMMIT;

SELECT P.MaDuAn, q.Quyen, q.Cap, q.NguoiCap, dbo.fn_CL_CHAMNHANH_Quyen(N'thaoltt88', P.Id) AS QuyenHieuLuc
FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.DUAN_QUANLYDUAN P ON P.Id = q.DuAnId
WHERE q.NhanSuId = @ns AND q.TrangThai = 1 ORDER BY P.MaDuAn;
