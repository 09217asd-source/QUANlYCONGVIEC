/* =====================================================================================================================
   TẠO TÀI KHOẢN «thaoltt88» — Lê Thị Thanh Thảo (quản lý chấm công dự án) — 08/12/2026
   Chủ dự án duyệt ghi PROD (phiên 08/12): tạo MỚI tài khoản thaoltt88 + hồ sơ nhân sự mới cùng tên (2 hồ sơ cùng tên
   sẵn có đều KHÔNG phải người này); gán nhóm quyền sẵn có «Nhóm · Quản lý chấm công dự án» (xem/tiến độ + chấm công NS
   các điểm). CCCD/SĐT để trống (chủ dự án bổ sung sau → sẽ bị màn cảnh báo «thiếu thông tin» nhắc). KHÔNG bịa số.

   Mật khẩu tạm (6 ký tự, chữ+số dễ nhập) báo chủ dự án 1 lần, KHÔNG lưu tài liệu/commit. Băm theo
   Encrypt_Decrypt.EncodePassword = Base64(MD5(UTF8(pass+salt))). IsFirstLogin=1 → admin xem lại mật khẩu tạm trong
   TaiKhoan/Index cho tới khi người dùng đổi.

   PHỤ THUỘC: chạy taikhoan_quantri_schema_08-12.sql TRƯỚC (cần 3 cột MatKhauTam*).
   Vai trò / nhóm tra theo TÊN (DEV/PROD khác Id). Idempotent (bỏ qua nếu đã có). Chạy: DEV ✓ (08/12) · PROD ✓ (08/12)
   Phục hồi: khối cuối tệp.
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
DECLARE @vaitro UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Nhân viên (cơ bản)' AND ISNULL(IsDeleted,0)=0);
DECLARE @nhom   UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Nhóm · Quản lý chấm công dự án' AND ISNULL(IsDeleted,0)=0);
IF @vaitro IS NULL BEGIN RAISERROR(N'Thiếu vai trò «Nhân viên (cơ bản)»', 16, 1); RETURN; END
IF @nhom   IS NULL BEGIN RAISERROR(N'Thiếu nhóm «Quản lý chấm công dự án»', 16, 1); RETURN; END

DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'thaoltt88' AND IsDeleted = 0);

BEGIN TRAN;
IF @tk IS NULL
BEGIN
    DECLARE @ns UNIQUEIDENTIFIER = NEWID();
    -- Hồ sơ nhân sự tối thiểu (CCCD/SĐT trống — bổ sung sau)
    INSERT dbo.THONGTINNHANSU (Id, HoTen, NgayTao, NguoiTao, IsActived, IsDeleted)
    VALUES (@ns, N'Lê Thị Thanh Thảo', GETDATE(), 'claude:tk-thaoltt88-0812', 1, 0);

    SET @tk = NEWID();
    INSERT dbo.TAIKHOAN
        (Id, UserName, VaiTroId, HoLot, Ten, GioiTinh,
         MatKhau, MatKhauSalt, MatKhauTamThoi, MatKhauTamNgay, MatKhauTamNguoi,
         IsFirstLogin, TimeChangePassword, NgayTao, NguoiTao, NgaySua, NguoiSua,
         IsActived, IsDeleted, CountLoginFail, Level, IsTaiKhoanKeToan, NhanSuId)
    VALUES
        (@tk, 'thaoltt88', @vaitro, N'Lê Thị Thanh', N'Thảo', 1,
         N'J+Yn2yWu81wpVNNV8AOIKA==', N'vR78N5qFMw7GAT6R3q0eCA==', N'zk8yUk', GETDATE(), 'claude:tk-thaoltt88-0812',
         1, GETDATE(), GETDATE(), 'claude:tk-thaoltt88-0812', GETDATE(), 'claude:tk-thaoltt88-0812',
         1, 0, 0, 1, 0, @ns);
END

-- Gán nhóm «Quản lý chấm công dự án» (cộng dồn; không đụng nhóm khác)
IF NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN WHERE TaiKhoanId = @tk AND VaiTroId = @nhom)
    INSERT dbo.HT_TAIKHOAN_NHOMQUYEN (TaiKhoanId, VaiTroId, NguoiSua, NgaySua)
    VALUES (@tk, @nhom, 'claude:tk-thaoltt88-0812', GETDATE());
COMMIT;

SELECT TK.UserName, LTRIM(ISNULL(TK.HoLot,'')+' '+TK.Ten) HoTen, CAST(TK.Id AS VARCHAR(36)) TaiKhoanId,
       CAST(TK.NhanSuId AS VARCHAR(36)) NhanSuId, TK.IsActived, TK.IsFirstLogin,
       (SELECT COUNT(*) FROM dbo.HT_TAIKHOAN_NHOMQUYEN NQ WHERE NQ.TaiKhoanId=TK.Id) SoNhom
FROM dbo.TAIKHOAN TK WHERE TK.UserName='thaoltt88' AND TK.IsDeleted=0;
GO
/* =====================================================================================================================
   PHỤC HỒI (chạy tay nếu cần gỡ tài khoản vừa tạo):
   DECLARE @tk UNIQUEIDENTIFIER=(SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName='thaoltt88' AND IsDeleted=0);
   DECLARE @ns UNIQUEIDENTIFIER=(SELECT NhanSuId FROM dbo.TAIKHOAN WHERE Id=@tk);
   DELETE dbo.HT_TAIKHOAN_NHOMQUYEN WHERE TaiKhoanId=@tk;
   UPDATE dbo.TAIKHOAN SET IsDeleted=1, NgayXoa=GETDATE(), NguoiXoa='claude:phuchoi' WHERE Id=@tk;   -- xoá mềm
   UPDATE dbo.THONGTINNHANSU SET IsDeleted=1 WHERE Id=@ns AND NguoiTao='claude:tk-thaoltt88-0812';   -- hồ sơ vừa tạo
   ===================================================================================================================== */
