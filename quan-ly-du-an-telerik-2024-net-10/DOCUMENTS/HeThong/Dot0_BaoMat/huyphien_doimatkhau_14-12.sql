-- =============================================
-- Đợt 0 (14/12/2026) — Đổi mật khẩu / admin đặt lại mật khẩu → mọi phiên (JWT) cũ của tài khoản hết hiệu lực.
-- Dùng lại dấu phiên HT_TAIKHOAN_PHIEN.MocHuy của «chặn phiên khi khoá / nghỉ việc» (12/12): middleware KiemPhienTaiKhoan
-- từ chối JWT phát trước MocHuy (khi công tắc ChanPhienKhoa bật — mặc định bật).
-- Gọi từ CORE TAIKHOANService (đổi mật khẩu, sửa tài khoản có mật khẩu mới, ResetMatKhauAdmin). Thiếu thủ tục → C# bỏ qua (không lỗi).
-- CREATE OR ALTER, idempotent. ĐÃ CHẠY: DEV 14/12 ✓ · PROD 14/12 ✓ (md5 khớp)
-- =============================================
CREATE OR ALTER PROCEDURE dbo.sp_HT_TaiKhoan_HuyPhien
    @iTaiKhoanId UNIQUEIDENTIFIER,
    @iLyDo       NVARCHAR(200) = N'DOIMATKHAU'
AS
BEGIN
    SET NOCOUNT ON;
    IF @iTaiKhoanId IS NULL RETURN;
    IF OBJECT_ID('dbo.HT_TAIKHOAN_PHIEN') IS NULL RETURN;
    UPDATE dbo.HT_TAIKHOAN_PHIEN SET MocHuy = SYSDATETIME(), LyDo = @iLyDo WHERE TaiKhoanId = @iTaiKhoanId;
    IF @@ROWCOUNT = 0
        INSERT dbo.HT_TAIKHOAN_PHIEN (TaiKhoanId, MocHuy, LyDo) VALUES (@iTaiKhoanId, SYSDATETIME(), @iLyDo);
    SELECT @iTaiKhoanId AS Id;
END
GO
