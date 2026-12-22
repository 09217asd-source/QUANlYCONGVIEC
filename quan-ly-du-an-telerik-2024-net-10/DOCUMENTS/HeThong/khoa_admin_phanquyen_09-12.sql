/* 09/12/2026 — KHOÁ TÀI KHOẢN admin: không đường nào sửa/thu hẹp được quyền chức năng của tài khoản admin.
   Chủ dự án (09/12): «quyền admin không được phép chỉnh sửa quyền chức năng từng tài khoản» → khoá chính tài khoản admin.
   Trước đây admin được khoá ở: sp_HT_QuyenRieng_Luu (52132 qua fn_HT_QuyenRieng_MienTru), sp_HT_NhomQuyen_Luu (52166).
   CÒN HỞ: sp_HT_ChepQuyen & sp_HT_PhanQuyen_GanVaiTro — người gọi ceo/admin (@laQt=1) VẪN chép đè / đổi vai trò admin được.
   Sửa: cho admin LUÔN BO_QUA như ceo (bỏ điều kiện @laQt cho nhánh admin). ceo giữ nguyên.
   Idempotent (CREATE OR ALTER).
   ĐÃ CHẠY DEV 09/12 (sp_HT_ChepQuyen md5 2df103821fce9dd3378f013da3e408cb; sp_HT_PhanQuyen_GanVaiTro md5 4c79a31aa29c8afd2e8bdbb4ab996773).
   ĐÃ CHẠY PROD 09/12 (chủ dự án «Chạy PROD») — md5 KHỚP DEV cả 2 SP; sao lưu bản cũ: _saoluu_phanquyen_SP_PROD_truoc_09-12.sql.
   Test hành vi thật trên DEV: admin đích → BO_QUA (chép quyền / gán vai trò) + THROW 52132/52166 (phân quyền riêng / nhóm quyền), vai trò admin không đổi.
   PROD định nghĩa giống hệt DEV (md5 khớp) nên không chạy lại SP ghi trên PROD (tránh thao tác ghi thừa). */

CREATE OR ALTER PROCEDURE dbo.sp_HT_ChepQuyen
    @iNguoi VARCHAR(256), @iTuTaiKhoanId UNIQUEIDENTIFIER, @iDenJson NVARCHAR(MAX), @iGhiChu NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @vt UNIQUEIDENTIFIER, @lo UNIQUEIDENTIFIER = NEWID();
    IF ISJSON(@iDenJson) = 0 THROW 52101, N'Danh sách người nhận không hợp lệ.', 1;
    SELECT @vt = TK.VaiTroId FROM dbo.TAIKHOAN TK JOIN dbo.VAITRO VT ON VT.Id = TK.VaiTroId AND VT.IsDeleted = 0 AND VT.IsActived = 1
    WHERE TK.Id = @iTuTaiKhoanId AND TK.IsDeleted = 0 AND TK.IsActived = 1;
    IF @vt IS NULL THROW 52102, N'Người được chép quyền phải đang hoạt động và có vai trò đang dùng.', 1;
    DECLARE @laQt BIT = CASE WHEN @nguoi IN ('ceo', 'admin') THEN 1 ELSE 0 END;

    DECLARE @den TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @den (Id) SELECT DISTINCT TRY_CAST([value] AS UNIQUEIDENTIFIER) FROM OPENJSON(@iDenJson) WHERE TRY_CAST([value] AS UNIQUEIDENTIFIER) IS NOT NULL;
    IF NOT EXISTS (SELECT 1 FROM @den) THROW 52103, N'Chưa chọn người nhận quyền.', 1;

    DECLARE @kq TABLE (TaiKhoanId UNIQUEIDENTIFIER, UserName VARCHAR(256), HoTen NVARCHAR(300), VaiTroCu UNIQUEIDENTIFIER, KetQua VARCHAR(20), LyDo NVARCHAR(200));
    INSERT @kq
    SELECT D.Id, TK.UserName, LTRIM(CONCAT(TK.HoLot, N' ', TK.Ten)), TK.VaiTroId,
           CASE WHEN TK.Id IS NULL OR TK.IsDeleted = 1 THEN 'BO_QUA'
                WHEN D.Id = @iTuTaiKhoanId THEN 'BO_QUA'
                WHEN LOWER(TK.UserName) = 'ceo' THEN 'BO_QUA'
                WHEN LOWER(TK.UserName) = 'admin' THEN 'BO_QUA'                         -- 09/12: admin LUÔN khoá (bỏ @laQt)
                WHEN LOWER(TK.UserName) = @nguoi AND @laQt = 0 THEN 'BO_QUA'
                WHEN TK.VaiTroId = @vt THEN 'BO_QUA'
                ELSE 'DA_CHEP' END,
           CASE WHEN TK.Id IS NULL OR TK.IsDeleted = 1 THEN N'Không tìm thấy tài khoản'
                WHEN D.Id = @iTuTaiKhoanId THEN N'Là người nguồn'
                WHEN LOWER(TK.UserName) = 'ceo' THEN N'Không đổi quyền tài khoản ceo'
                WHEN LOWER(TK.UserName) = 'admin' THEN N'Tài khoản admin luôn toàn quyền — không đổi quyền'  -- 09/12
                WHEN LOWER(TK.UserName) = @nguoi AND @laQt = 0 THEN N'Không tự chép quyền cho chính mình'
                WHEN TK.VaiTroId = @vt THEN N'Đã cùng vai trò'
                ELSE NULL END
    FROM @den D LEFT JOIN dbo.TAIKHOAN TK ON TK.Id = D.Id;

    BEGIN TRAN;
        INSERT dbo.HT_CHEPQUYEN_LS (Lo, TuTaiKhoanId, TaiKhoanId, VaiTroCu, VaiTroMoi, GhiChu, Nguoi)
        SELECT @lo, @iTuTaiKhoanId, K.TaiKhoanId, K.VaiTroCu, @vt, LEFT(@iGhiChu, 500), @nguoi FROM @kq K WHERE K.KetQua = 'DA_CHEP';
        UPDATE TK SET VaiTroId = @vt, NgaySua = GETDATE(), NguoiSua = @nguoi
        FROM dbo.TAIKHOAN TK JOIN @kq K ON K.TaiKhoanId = TK.Id AND K.KetQua = 'DA_CHEP';
    COMMIT;

    SELECT CAST(K.TaiKhoanId AS VARCHAR(36)) TaiKhoanId, K.UserName, K.HoTen, VC.TenGoi VaiTroCu, VM.TenGoi VaiTroMoi, K.KetQua, K.LyDo
    FROM @kq K LEFT JOIN dbo.VAITRO VC ON VC.Id = K.VaiTroCu LEFT JOIN dbo.VAITRO VM ON VM.Id = @vt
    ORDER BY CASE K.KetQua WHEN 'DA_CHEP' THEN 0 ELSE 1 END, K.HoTen;
    SELECT CASE WHEN EXISTS (SELECT 1 FROM @kq WHERE KetQua = 'DA_CHEP') THEN CAST(@lo AS VARCHAR(36)) END Lo;
END
GO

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
            WHEN LOWER(TK.UserName) = 'admin' THEN N'Tài khoản admin luôn toàn quyền — không đổi vai trò'  -- 09/12: admin LUÔN khoá (bỏ @laQt)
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
