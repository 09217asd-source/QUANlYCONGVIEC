/* =====================================================================================================================
   06/12/2026 — SƠ ĐỒ PHÂN QUYỀN (Cấu hình hệ thống › tab «Sơ đồ phân quyền»): THÊM / BỎ NGƯỜI KHỎI MỘT QUYỀN
   Quyền SmartBee gắn theo VAI TRÒ (TAIKHOAN.VaiTroId → PHANQUYEN), mỗi tài khoản MỘT vai trò. Vì vậy:
     • «Thêm người vào quyền / vai trò R»  = gán vai trò R cho người đó (rời vai trò cũ, mất quyền riêng của vai trò cũ).
     • «Bỏ người khỏi quyền / vai trò R»   = chuyển người đó sang vai trò đích do người thao tác chọn (bắt buộc, không để trống vai trò).
   Kiểm soát: dùng chung nhật ký chép quyền HT_CHEPQUYEN_LS (mỗi lần = một «lô», TuTaiKhoanId = NULL, GhiChu «[Sơ đồ] …»)
     → PHỤC HỒI theo lô bằng dbo.sp_HT_ChepQuyen_PhucHoi sẵn có; lịch sử hiện ở Vai trò › Tra cứu › Lịch sử chép quyền.
   Chặn (như chép quyền): không đổi ceo; admin và chính mình chỉ ceo / admin được đổi; vai trò đích phải đang dùng; đã cùng vai trò thì bỏ qua.
   Quyền gọi: BE api/vaitro/tracuu-ganvaitro — Cập nhật trang Vai trò (dùng chung, không tạo quyền mới).
   Idempotent (ALTER cột chỉ khi còn NOT NULL; CREATE OR ALTER). DEV trước → kiểm → PROD chỉ khi chủ dự án nói rõ.
   Đã chạy: DEV 06/12/2026 (thử thêm/bỏ/phục hồi TK anlv, đã trả về)  ·  PROD 06/12/2026 (chủ dự án «Chạy PROD»; md5 SP 376C3900AFAC804D6C26B4AD19A15D97 = DEV; TuTaiKhoanId NULL; không ghi thử)
   ===================================================================================================================== */
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('dbo.HT_CHEPQUYEN_LS') AND name = 'TuTaiKhoanId' AND is_nullable = 0)
    ALTER TABLE dbo.HT_CHEPQUYEN_LS ALTER COLUMN TuTaiKhoanId UNIQUEIDENTIFIER NULL;
GO

/* @iVaiTroId = vai trò đích; @iDenJson = mảng JSON TAIKHOAN.Id; @iBo = 1 khi «bỏ khỏi» @iTuVaiTroId (chỉ đổi người đang ở @iTuVaiTroId).
   Trả 1) kết quả từng người (KetQua DA_GAN / BO_QUA + LyDo), 2) Lo (NULL khi không đổi ai) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhanQuyen_GanVaiTro
    @iNguoi VARCHAR(256), @iVaiTroId UNIQUEIDENTIFIER, @iDenJson NVARCHAR(MAX), @iTuVaiTroId UNIQUEIDENTIFIER = NULL, @iBo BIT = 0, @iGhiChu NVARCHAR(400) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @lo UNIQUEIDENTIFIER = NEWID();
    IF ISJSON(@iDenJson) = 0 THROW 52121, N'Danh sách người không hợp lệ.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.VAITRO WHERE Id = @iVaiTroId AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1)
        THROW 52122, N'Vai trò đích không tồn tại hoặc đang tắt.', 1;
    IF @iBo = 1 AND (@iTuVaiTroId IS NULL OR @iTuVaiTroId = @iVaiTroId) THROW 52123, N'Bỏ người khỏi vai trò: chọn vai trò khác để chuyển sang.', 1;
    DECLARE @laQt BIT = CASE WHEN @nguoi IN ('ceo', 'admin') THEN 1 ELSE 0 END;

    DECLARE @den TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @den (Id) SELECT DISTINCT TRY_CAST([value] AS UNIQUEIDENTIFIER) FROM OPENJSON(@iDenJson) WHERE TRY_CAST([value] AS UNIQUEIDENTIFIER) IS NOT NULL;
    IF NOT EXISTS (SELECT 1 FROM @den) THROW 52124, N'Chưa chọn người.', 1;

    DECLARE @kq TABLE (TaiKhoanId UNIQUEIDENTIFIER, UserName VARCHAR(256), HoTen NVARCHAR(300), VaiTroCu UNIQUEIDENTIFIER, KetQua VARCHAR(20), LyDo NVARCHAR(200));
    INSERT @kq
    SELECT D.Id, TK.UserName, LTRIM(CONCAT(TK.HoLot, N' ', TK.Ten)), TK.VaiTroId, X.KetQua, X.LyDo
    FROM @den D LEFT JOIN dbo.TAIKHOAN TK ON TK.Id = D.Id
    CROSS APPLY (SELECT CASE
            WHEN TK.Id IS NULL OR ISNULL(TK.IsDeleted, 0) = 1 THEN N'Không tìm thấy tài khoản'
            WHEN LOWER(TK.UserName) = 'ceo' THEN N'Không đổi quyền tài khoản ceo'
            WHEN LOWER(TK.UserName) = 'admin' AND @laQt = 0 THEN N'Chỉ ceo / admin được đổi quyền admin'
            WHEN LOWER(TK.UserName) = @nguoi AND @laQt = 0 THEN N'Không tự đổi quyền của chính mình'
            WHEN @iBo = 1 AND (TK.VaiTroId IS NULL OR TK.VaiTroId <> @iTuVaiTroId) THEN N'Không còn ở vai trò này'
            WHEN TK.VaiTroId = @iVaiTroId THEN N'Đã ở vai trò này'
            ELSE NULL END LyDo) L
    CROSS APPLY (SELECT CASE WHEN L.LyDo IS NULL THEN 'DA_GAN' ELSE 'BO_QUA' END KetQua, L.LyDo) X;

    BEGIN TRAN;
        INSERT dbo.HT_CHEPQUYEN_LS (Lo, TuTaiKhoanId, TaiKhoanId, VaiTroCu, VaiTroMoi, GhiChu, Nguoi)
        SELECT @lo, NULL, K.TaiKhoanId, K.VaiTroCu, @iVaiTroId,
               LEFT(N'[Sơ đồ] ' + CASE WHEN @iBo = 1 THEN N'Bỏ khỏi vai trò' ELSE N'Thêm vào vai trò' END + ISNULL(N' — ' + NULLIF(LTRIM(RTRIM(@iGhiChu)), N''), N''), 500), @nguoi
        FROM @kq K WHERE K.KetQua = 'DA_GAN';
        UPDATE TK SET VaiTroId = @iVaiTroId, NgaySua = GETDATE(), NguoiSua = @nguoi
        FROM dbo.TAIKHOAN TK JOIN @kq K ON K.TaiKhoanId = TK.Id AND K.KetQua = 'DA_GAN';
    COMMIT;

    SELECT CAST(K.TaiKhoanId AS VARCHAR(36)) TaiKhoanId, K.UserName, K.HoTen, VC.TenGoi VaiTroCu, VM.TenGoi VaiTroMoi, K.KetQua, K.LyDo
    FROM @kq K LEFT JOIN dbo.VAITRO VC ON VC.Id = K.VaiTroCu LEFT JOIN dbo.VAITRO VM ON VM.Id = @iVaiTroId
    ORDER BY CASE K.KetQua WHEN 'DA_GAN' THEN 0 ELSE 1 END, K.HoTen;
    SELECT CASE WHEN EXISTS (SELECT 1 FROM @kq WHERE KetQua = 'DA_GAN') THEN CAST(@lo AS VARCHAR(36)) END Lo;
END
GO
