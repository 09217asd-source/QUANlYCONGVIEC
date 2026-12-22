/* ============================================================================
   hieutc có quyền như admin (12/12/2026 tối) — chủ dự án: «hieutc cho quyền admin luôn»
   Cách làm theo mô hình phân quyền (không viết cứng tên): thêm vai trò «Quản trị» (vai trò chính của admin, 178 chức năng Xem)
   làm NHÓM QUYỀN CỘNG DỒN của hieutc qua sp_HT_NhomQuyen_Luu (chế độ THEM — giữ mọi nhóm / quyền riêng đang có, nhật ký lô).
   admin bỏ / thêm lại ở /VaiTro/Index › Phân quyền từng người.
   Kiểm: sp_HT_Quyen_ChupAnh trước – sp_HT_Quyen_SoSanh sau: chỉ hieutc có dòng «Them», không ai mất.
   KHÔNG gồm: các đặc quyền viết cứng theo tên «admin» trong code (Common.LaToanQuyen: toàn quyền mọi màn kể cả chức năng mới,
   ghi phân quyền từng người / nhóm ở /VaiTro, SP 52130/52140/52160 chỉ 'admin') — cần sửa code nếu muốn.
   Idempotent. ĐÃ CHẠY: DEV ✓ 12/12 (hieutc +53 chức năng, 0 người khác đổi / 50 TK) · PROD ✓ 12/12 (hieutc +50 chức năng, 0 người khác đổi / 72 TK; sau đó admin không còn chức năng SYS_MENU nào hieutc thiếu)
   PHỤC HỒI: cuối tệp.
   ============================================================================ */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_HT_TAIKHOAN_NHOMQUYEN_hieutcqt_20261212') IS NULL
    SELECT * INTO dbo._bk_HT_TAIKHOAN_NHOMQUYEN_hieutcqt_20261212 FROM dbo.HT_TAIKHOAN_NHOMQUYEN;

DECLARE @Tk uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE LOWER(UserName) = 'hieutc' AND ISNULL(IsDeleted, 0) = 0);
DECLARE @QT uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Quản trị' AND ISNULL(IsDeleted, 0) = 0);
IF @Tk IS NULL OR @QT IS NULL THROW 50001, N'Không thấy tài khoản hieutc hoặc vai trò «Quản trị».', 1;

IF NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN WHERE TaiKhoanId = @Tk AND VaiTroId = @QT)
BEGIN
    DECLARE @TkJson nvarchar(max) = N'["' + CAST(@Tk AS nvarchar(36)) + N'"]', @NhomJson nvarchar(max) = N'["' + CAST(@QT AS nvarchar(36)) + N'"]';
    EXEC dbo.sp_HT_NhomQuyen_Luu @iNguoi = 'admin', @iTaiKhoanJson = @TkJson, @iVaiTroChinhId = NULL, @iCheDo = 'THEM', @iNhomJson = @NhomJson,
         @iLyDo = N'12/12/2026 chủ dự án «hieutc cho quyền admin luôn» — thêm vai trò Quản trị làm nhóm cộng dồn';
END
SELECT Nhom = (SELECT STRING_AGG(v.TenGoi, ' | ') FROM dbo.HT_TAIKHOAN_NHOMQUYEN n JOIN dbo.VAITRO v ON v.Id = n.VaiTroId WHERE n.TaiKhoanId = @Tk);
GO

/* ===== PHỤC HỒI =====
DELETE n FROM dbo.HT_TAIKHOAN_NHOMQUYEN n JOIN dbo.TAIKHOAN t ON t.Id = n.TaiKhoanId JOIN dbo.VAITRO v ON v.Id = n.VaiTroId
WHERE LOWER(t.UserName) = 'hieutc' AND v.TenGoi = N'Quản trị'
  AND NOT EXISTS (SELECT 1 FROM dbo._bk_HT_TAIKHOAN_NHOMQUYEN_hieutcqt_20261212 b WHERE b.TaiKhoanId = n.TaiKhoanId AND b.VaiTroId = n.VaiTroId);
*/
