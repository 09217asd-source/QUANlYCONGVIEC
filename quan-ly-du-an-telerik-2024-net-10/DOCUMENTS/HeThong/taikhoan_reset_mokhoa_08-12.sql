-- =============================================
-- 08/12/2026: Admin Reset mật khẩu => MỞ KHOÁ tài khoản bị khoá do đăng nhập sai
-- Chủ dự án: reset mật khẩu cho người dùng khi họ đăng nhập sai quá số lần bị khoá
--   -> Reset vừa cấp mật khẩu tạm mới, VỪA bật lại IsActived=1 + xoá CountLoginFail (mở khoá).
-- Chỉ bổ sung "IsActived = 1" vào UPDATE của sp_HT_TaiKhoan_ResetMatKhau (phần còn lại GIỮ NGUYÊN).
-- CREATE OR ALTER, idempotent. DEV trước -> kiểm -> PROD (khi chủ dự án duyệt) -> so md5 OBJECT_DEFINITION.
-- Đã chạy DEV: ______   | Đã chạy PROD: ______
-- =============================================
CREATE OR ALTER PROCEDURE dbo.sp_HT_TaiKhoan_ResetMatKhau
    @iNguoi      VARCHAR(255),
    @iTaiKhoanId UNIQUEIDENTIFIER,
    @iMatKhau    NVARCHAR(256),       -- mật khẩu tạm (rõ) để admin xem lại khi chưa đổi
    @iHash       NVARCHAR(256),       -- Encrypt_Decrypt.EncodePassword(matkhau, salt)
    @iSalt       NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId AND IsDeleted = 0)
    BEGIN RAISERROR(N'Không tìm thấy tài khoản', 16, 1); RETURN; END

    -- Có đang bị khoá do đăng nhập sai không (để ghi nhật ký cho rõ)
    DECLARE @BiKhoaSai BIT = 0, @SoSaiCu INT = 0;
    SELECT @SoSaiCu = ISNULL(CountLoginFail, 0),
           @BiKhoaSai = CASE WHEN ISNULL(IsActived,0) = 0 AND ISNULL(CountLoginFail,0) > 0 THEN 1 ELSE 0 END
    FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId;

    UPDATE dbo.TAIKHOAN
       SET MatKhau = @iHash, MatKhauSalt = @iSalt,
           MatKhauTamThoi = @iMatKhau, MatKhauTamNgay = GETDATE(), MatKhauTamNguoi = @iNguoi,
           IsFirstLogin = 1, TimeChangePassword = GETDATE(),
           IsActived = 1,                 -- 08/12/2026: MỞ KHOÁ khi reset
           CountLoginFail = 0, TimeLoginFail = NULL,
           NguoiSua = @iNguoi, NgaySua = GETDATE()
     WHERE Id = @iTaiKhoanId AND IsDeleted = 0;

    INSERT dbo.HT_TAIKHOAN_KHOA_LS(Id, TaiKhoanId, HanhDong, TuDong, NhanSuId, LyDo, NguoiLam)
    SELECT NEWID(), @iTaiKhoanId, 'RESETMK', 0, NhanSuId,
           CASE WHEN @BiKhoaSai = 1
                THEN N'Admin reset mật khẩu + MỞ KHOÁ (tài khoản bị khoá do đăng nhập sai ' + CAST(@SoSaiCu AS NVARCHAR(10)) + N' lần)'
                ELSE N'Admin reset mật khẩu theo yêu cầu người dùng' END,
           @iNguoi
    FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId;

    SELECT @iTaiKhoanId AS Id;
END
GO
