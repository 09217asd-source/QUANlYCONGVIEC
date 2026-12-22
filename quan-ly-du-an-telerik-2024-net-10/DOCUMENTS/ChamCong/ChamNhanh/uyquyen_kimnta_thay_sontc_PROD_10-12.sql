/* =====================================================================================================================
   kimnta (Nguyễn Trần Anh Kim) THAY MẶT sontc quản lý chấm công 5 dự án sontc phụ trách — 10/12/2026
   Chủ dự án: «phân công cho kimnta thay mặt quản lý chấm công đối với những dự án sontc phụ trách trên PROD»
   → chọn «5 dự án sontc QL chấm công» + «Uỷ quyền từ sontc».
   - 5 dự án = dòng quản lý chấm công RIÊNG của sontc (NguoiCap claude:pq-sontc-0712, Quyen 30): 26.clsh.bhh, 26.clshdutg, 26.clshubtg, IB2600446273, CM_CL_SL.
   - Mỗi dự án 1 dòng UỶ QUYỀN cấp 1 trong CL_CHAMNHANH_QUANLY (cơ chế uq-cap 06/12): UyQuyenTuId = dòng RIÊNG của sontc ở dự án đó
     (KHÔNG dùng dòng «mọi dự án» he-thong:dieuphoi — để chuỗi không phụ thuộc nhóm Điều phối), Quyen 6 = chấm hộ + kiểm tra/duyệt
     (người được uỷ quyền không bao giờ có duyệt cuối 8 / chi phí 16), Kenh TK, vĩnh viễn (HetHan NULL), mất quyền ngay khi dòng của sontc bị thu hồi.
   - Gán thêm nhóm «Nhóm · Quản lý chấm công dự án» cho kimnta (sp_HT_NhomQuyen_Luu THEM, có lô phục hồi) để có màn.
   Đã chạy: PROD 10/12/2026 (chủ dự án yêu cầu trực tiếp).
   Phục hồi:
     UPDATE dbo.CL_CHAMNHANH_QUANLY SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = 'phuchoi', LyDoThuHoi = N'phục hồi'
      WHERE NguoiCap = 'claude:uq-kimnta-1012' AND TrangThai = 1;
     EXEC dbo.sp_HT_NhomQuyen_PhucHoi @iNguoi = 'admin', @iLo = '50E85488-3FB5-42E7-B98E-5FE87CB1DCFF';
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @nhan UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = 'kimnta' AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1);
DECLARE @nsSon UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = 'sontc' AND ISNULL(IsDeleted, 0) = 0);
DECLARE @tkSon UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'sontc' AND ISNULL(IsDeleted, 0) = 0);
IF @nhan IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @nhan AND ISNULL(IsDeleted, 0) = 0) THROW 50001, N'kimnta chưa gắn hồ sơ nhân sự.', 1;

DECLARE @g TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, GocId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(100));
INSERT @g SELECT z.DuAnId, z.Id, d.MaDuAn
FROM dbo.CL_CHAMNHANH_QUANLY z JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = z.DuAnId
WHERE z.TrangThai = 1 AND z.UyQuyenTuId IS NULL AND z.NguoiCap = 'claude:pq-sontc-0712' AND z.NhanSuId IN (@nsSon, @tkSon)
  AND d.MaDuAn IN ('26.clsh.bhh', '26.clshdutg', '26.clshubtg', 'IB2600446273', 'CM_CL_SL')
  AND dbo.fn_CL_CHAMNHANH_QL_HopLe(z.Id, CAST(GETDATE() AS DATE)) = 1;
IF (SELECT COUNT(*) FROM @g) <> 5 THROW 50002, N'Không đủ 5 dòng quản lý chấm công riêng của sontc — dừng.', 1;

BEGIN TRAN;
    INSERT dbo.CL_CHAMNHANH_QUANLY (Id, NhanSuId, DuAnId, Quyen, TrangThai, GhiChu, NgayCap, NguoiCap, UyQuyenTuId, Cap, HieuLucTu, HetHan, Kenh)
    SELECT NEWID(), @nhan, g.DuAnId, 6, 1, N'10/12 chủ dự án: kimnta thay mặt sontc quản lý chấm công', GETDATE(), 'claude:uq-kimnta-1012', g.GocId, 1,
           CAST(GETDATE() AS DATE), NULL, 'TK'
    FROM @g g
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @nhan AND q.TrangThai = 1 AND (q.DuAnId = g.DuAnId OR q.DuAnId IS NULL));
    SELECT @@ROWCOUNT AS SoDongUyQuyenMoi;
COMMIT;

DECLARE @tkKim NVARCHAR(100) = (SELECT CAST(Id AS NVARCHAR(36)) FROM dbo.TAIKHOAN WHERE UserName = 'kimnta' AND ISNULL(IsDeleted, 0) = 0);
DECLARE @nhom NVARCHAR(100) = (SELECT TOP 1 CAST(Id AS NVARCHAR(36)) FROM dbo.VAITRO WHERE TenGoi = N'Nhóm · Quản lý chấm công dự án' AND ISNULL(IsDeleted, 0) = 0);
DECLARE @jTk NVARCHAR(200) = N'["' + @tkKim + N'"]', @jNhom NVARCHAR(200) = N'["' + @nhom + N'"]';
EXEC dbo.sp_HT_NhomQuyen_Luu @iNguoi = 'admin', @iTaiKhoanJson = @jTk, @iCheDo = 'THEM', @iNhomJson = @jNhom,
     @iLyDo = N'10/12 chủ dự án: kimnta thay mặt sontc quản lý chấm công 5 dự án (claude:uq-kimnta-1012)';
