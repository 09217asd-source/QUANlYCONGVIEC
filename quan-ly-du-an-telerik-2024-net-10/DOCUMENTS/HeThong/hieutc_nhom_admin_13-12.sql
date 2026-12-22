/* ============================================================================
   hieutc mặc định thuộc nhóm quyền admin (13/12/2026) — chủ dự án: «Hãy set cho tài khoản hieutc mặc định thuộc nhóm quyền admin»
   + «không sửa code, chỉ chỉnh trên PROD».
   «Nhóm quyền admin» = vai trò «Admin · Toàn quyền» (Ma ADMIN_TOANQUYEN, admin_toanquyen_nhom_13-12.sql): đủ 6 thao tác mọi
   chức năng SYS_MENU đang hoạt động. Gán làm NHÓM CỘNG DỒN của hieutc qua sp_HT_NhomQuyen_Luu chế độ THEM (giữ mọi nhóm /
   quyền riêng đang có, nhật ký lô). Dòng HT_TAIKHOAN_NHOMQUYEN bền vững — không job / mẫu vị trí nào xoá (mẫu vị trí chỉ THEM).
   Chức năng SYS_MENU mới: chạy lại admin_toanquyen_nhom_13-12.sql (cấp vào vai trò) → hieutc có theo.
   Không sửa code / SP, không viết cứng tên trong code. Không đổi quyền tài khoản khác.
   Idempotent. ĐÃ CHẠY: PROD ✓ 13/12 (chỉ PROD theo chủ dự án; DEV không chạy). Kết quả ghi ở ghi chú hieutc-nhom-admin-1312.md.
   PHỤC HỒI: cuối tệp.
   ============================================================================ */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_HT_TAIKHOAN_NHOMQUYEN_hieutcadmin_20261213') IS NULL
    SELECT * INTO dbo._bk_HT_TAIKHOAN_NHOMQUYEN_hieutcadmin_20261213 FROM dbo.HT_TAIKHOAN_NHOMQUYEN;

DECLARE @Tk uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE LOWER(UserName) = 'hieutc' AND ISNULL(IsDeleted, 0) = 0);
DECLARE @V  uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE Ma = 'ADMIN_TOANQUYEN' AND ISNULL(IsDeleted, 0) = 0);
IF @Tk IS NULL OR @V IS NULL THROW 50001, N'Không thấy tài khoản hieutc hoặc vai trò ADMIN_TOANQUYEN (chạy admin_toanquyen_nhom_13-12.sql trước).', 1;

IF NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN WHERE TaiKhoanId = @Tk AND VaiTroId = @V)
BEGIN
    DECLARE @TkJson nvarchar(max) = N'["' + CAST(@Tk AS nvarchar(36)) + N'"]', @NhomJson nvarchar(max) = N'["' + CAST(@V AS nvarchar(36)) + N'"]';
    EXEC dbo.sp_HT_NhomQuyen_Luu @iNguoi = 'admin', @iTaiKhoanJson = @TkJson, @iVaiTroChinhId = NULL, @iCheDo = 'THEM', @iNhomJson = @NhomJson,
         @iLyDo = N'13/12/2026 chủ dự án «hieutc mặc định thuộc nhóm quyền admin» — thêm vai trò Admin · Toàn quyền làm nhóm cộng dồn';
END
SELECT Nhom = (SELECT STRING_AGG(v.TenGoi, ' | ') FROM dbo.HT_TAIKHOAN_NHOMQUYEN n JOIN dbo.VAITRO v ON v.Id = n.VaiTroId WHERE n.TaiKhoanId = @Tk);
GO

/* ===== PHỤC HỒI (bỏ nhóm admin khỏi hieutc; hoặc admin bỏ tick ở /VaiTro/Index › Phân quyền từng người) =====
DELETE n FROM dbo.HT_TAIKHOAN_NHOMQUYEN n JOIN dbo.TAIKHOAN t ON t.Id = n.TaiKhoanId JOIN dbo.VAITRO v ON v.Id = n.VaiTroId
WHERE LOWER(t.UserName) = 'hieutc' AND v.Ma = 'ADMIN_TOANQUYEN'
  AND NOT EXISTS (SELECT 1 FROM dbo._bk_HT_TAIKHOAN_NHOMQUYEN_hieutcadmin_20261213 b WHERE b.TaiKhoanId = n.TaiKhoanId AND b.VaiTroId = n.VaiTroId);
*/
