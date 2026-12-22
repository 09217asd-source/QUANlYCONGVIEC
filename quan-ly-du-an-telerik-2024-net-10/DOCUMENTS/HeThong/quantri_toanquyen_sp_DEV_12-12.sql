/* «Toàn quyền như admin» (12/12/2026) — BẢN MỚI — sinh bằng quantri_toanquyen_sinh.py DEV từ định nghĩa sống QUANLYDUAN_2024_DEV.
   Kèm quantri_toanquyen_nhu_admin_12-12.sql (chạy trước). */
SET NOCOUNT ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_NhomTuNguoi
    @iNguoi      VARCHAR(50),
    @iTaiKhoanId UNIQUEIDENTIFIER,
    @iTenNhom    NVARCHAR(200),
    @iGhiChu     NVARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_LaQuanTriHeThong(@iNguoi) = 0 THROW 52185, N'Chỉ tài khoản admin được tạo nhóm quyền mẫu.', 1;
    IF @iTaiKhoanId IS NULL THROW 52186, N'Thiếu người nguồn để lấy quyền.', 1;
    SET @iTenNhom = LTRIM(RTRIM(ISNULL(@iTenNhom, N'')));
    IF @iTenNhom = N'' THROW 52187, N'Nhập tên nhóm quyền mẫu.', 1;

    DECLARE @ten NVARCHAR(210) = CASE WHEN @iTenNhom LIKE N'Nhóm · %' THEN @iTenNhom ELSE N'Nhóm · ' + @iTenNhom END;
    IF EXISTS (SELECT 1 FROM dbo.VAITRO WHERE TenGoi = @ten AND ISNULL(IsDeleted, 0) = 0)
        THROW 52188, N'Đã có nhóm quyền trùng tên — chọn tên khác.', 1;

    DECLARE @un VARCHAR(50) = (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId);
    IF @un IS NULL THROW 52186, N'Không tìm thấy người nguồn.', 1;
    DECLARE @mien BIT = dbo.fn_HT_QuyenRieng_MienTru(@un);   -- admin/ceo = toàn quyền mặc định

    -- quyền hiệu lực theo từng chức năng (mặt nạ 6 bit: Xem1 Thêm2 Sửa4 Xoá8 Duyệt16 TK32)
    ;WITH VT AS (SELECT ControllerName, MaChinh | MaNhom Ma FROM dbo.fn_HT_QuyenRieng_MaVaiTro(@iTaiKhoanId))
    SELECT S.ControllerName,
           CASE WHEN @mien = 1 THEN 63
                ELSE ((ISNULL(VT.Ma, 0) | ISNULL(R.MaThem, 0)) & ~ISNULL(R.MaBo, 0)) & 63 END AS Ma
    INTO #eff
    FROM (SELECT DISTINCT ControllerName FROM dbo.SYS_MENU WHERE ISNULL(IsActived, 1) = 1) S
    LEFT JOIN VT ON VT.ControllerName = S.ControllerName
    LEFT JOIN dbo.HT_QUYEN_RIENG R ON R.TaiKhoanId = @iTaiKhoanId AND R.ControllerName = S.ControllerName;
    DELETE #eff WHERE Ma = 0;

    DECLARE @soCn INT = (SELECT COUNT(*) FROM #eff);
    IF @soCn = 0 THROW 52189, N'Người này không có quyền nào để tạo nhóm mẫu.', 1;

    DECLARE @id UNIQUEIDENTIFIER = NEWID();
    INSERT dbo.VAITRO (Id, TenGoi, NgayTao, NguoiTao, IsActived, IsDeleted)
    VALUES (@id, @ten, GETDATE(), @iNguoi, 1, 0);

    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), @id, ControllerName,
           CAST(CASE WHEN Ma & 1  > 0 THEN 1 ELSE 0 END AS BIT),
           CAST(CASE WHEN Ma & 2  > 0 THEN 1 ELSE 0 END AS BIT),
           CAST(CASE WHEN Ma & 4  > 0 THEN 1 ELSE 0 END AS BIT),
           CAST(CASE WHEN Ma & 8  > 0 THEN 1 ELSE 0 END AS BIT),
           CAST(CASE WHEN Ma & 16 > 0 THEN 1 ELSE 0 END AS BIT),
           CAST(CASE WHEN Ma & 32 > 0 THEN 1 ELSE 0 END AS BIT)
    FROM #eff;

    DROP TABLE #eff;
    SELECT CAST(@id AS VARCHAR(36)) Id, @ten TenGoi, @soCn SoChucNang;
END
GO

/* Lưu quyền riêng: @iJson = [{"c":"<ControllerName>","b":<MaBo bỏ>,"t":<MaThem cấp thêm>}, …] — chỉ các chức năng gửi lên (thiếu "t" = giữ phần cấp thêm cũ);
   b = t = 0 → về đúng vai trò. Chuẩn hoá: bỏ Xem → b = 63, t = 0; t chỉ giữ bit vai trò KHÔNG có; có t mà không có Xem → thêm Xem.
   Lý do bắt buộc. Trả: SoThayDoi, Lo (NULL khi không đổi gì), UserName. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_QuyenRieng_Luu
    @iNguoi VARCHAR(256), @iTaiKhoanId UNIQUEIDENTIFIER, @iJson NVARCHAR(MAX), @iLyDo NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @lo UNIQUEIDENTIFIER = NEWID(), @ten VARCHAR(256), @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(@iLyDo)), N'');
    SELECT @ten = LOWER(UserName) FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId AND ISNULL(IsDeleted, 0) = 0;
    -- 07/12 lượt 4 chủ dự án: «admin thì được điều chỉnh lại toàn quyền hệ thống, bỏ quyền của ceo ra»
    IF dbo.fn_HT_LaQuanTriHeThong(@nguoi) = 0 THROW 52130, N'Chỉ tài khoản admin được phân quyền riêng từng người.', 1;
    IF @ten IS NULL THROW 52131, N'Không tìm thấy tài khoản.', 1;
    IF dbo.fn_HT_QuyenRieng_MienTru(@ten) = 1 THROW 52132, N'Tài khoản admin luôn toàn quyền — không thu hẹp.', 1;
    IF @lyDo IS NULL THROW 52135, N'Nhập lý do thay đổi quyền riêng.', 1;
    IF ISJSON(@iJson) = 0 THROW 52136, N'Dữ liệu không hợp lệ.', 1;

    DECLARE @vt TABLE (ControllerName VARCHAR(256) PRIMARY KEY, Ma INT);   -- vai trò chính + nhóm cộng dồn (lượt 4)
    INSERT @vt SELECT ControllerName, MaChinh | MaNhom FROM dbo.fn_HT_QuyenRieng_MaVaiTro(@iTaiKhoanId);

    DECLARE @moi TABLE (ControllerName VARCHAR(256) PRIMARY KEY, MaBo INT, MaThem INT);
    INSERT @moi (ControllerName, MaBo, MaThem)
    SELECT S.ControllerName, MAX(B.b), MAX(B.t)
    FROM OPENJSON(@iJson) WITH (c VARCHAR(256) '$.c', b INT '$.b', t INT '$.t') X
    JOIN dbo.SYS_MENU S ON S.ControllerName = X.c
    LEFT JOIN @vt V ON V.ControllerName = S.ControllerName
    LEFT JOIN dbo.HT_QUYEN_RIENG R0 ON R0.TaiKhoanId = @iTaiKhoanId AND R0.ControllerName = S.ControllerName   -- không gửi "t" → giữ phần cấp thêm đang có
    CROSS APPLY (SELECT CASE WHEN ISNULL(X.b, 0) & 1 = 1 THEN 63 ELSE ISNULL(X.b, 0) & 63 END b0, ISNULL(X.t, ISNULL(R0.MaThem, 0)) & 63 & ~ISNULL(V.Ma, 0) t0) N
    CROSS APPLY (SELECT N.b0 b, CASE WHEN N.b0 & 1 = 1 OR N.t0 = 0 THEN 0
                                     WHEN (ISNULL(V.Ma, 0) | N.t0) & 1 = 0 THEN N.t0 | 1 ELSE N.t0 END t) B
    WHERE NULLIF(LTRIM(RTRIM(X.c)), '') IS NOT NULL
    GROUP BY S.ControllerName;

    DECLARE @doi TABLE (ControllerName VARCHAR(256), Cu INT, Moi INT, ThemCu INT, ThemMoi INT);
    INSERT @doi SELECT M.ControllerName, ISNULL(R.MaBo, 0), M.MaBo, ISNULL(R.MaThem, 0), M.MaThem
    FROM @moi M LEFT JOIN dbo.HT_QUYEN_RIENG R ON R.TaiKhoanId = @iTaiKhoanId AND R.ControllerName = M.ControllerName
    WHERE ISNULL(R.MaBo, 0) <> M.MaBo OR ISNULL(R.MaThem, 0) <> M.MaThem;

    IF EXISTS (SELECT 1 FROM @doi)
    BEGIN
        BEGIN TRAN;
            INSERT dbo.HT_QUYEN_RIENG_LS (Lo, TaiKhoanId, ControllerName, MaBoCu, MaBoMoi, MaThemCu, MaThemMoi, LyDo, Nguoi)
            SELECT @lo, @iTaiKhoanId, ControllerName, Cu, Moi, ThemCu, ThemMoi, @lyDo, @nguoi FROM @doi;
            DELETE R FROM dbo.HT_QUYEN_RIENG R JOIN @doi D ON D.ControllerName = R.ControllerName WHERE R.TaiKhoanId = @iTaiKhoanId AND D.Moi = 0 AND D.ThemMoi = 0;
            UPDATE R SET MaBo = D.Moi, MaThem = D.ThemMoi, LyDo = @lyDo, NguoiSua = @nguoi, NgaySua = GETDATE()
            FROM dbo.HT_QUYEN_RIENG R JOIN @doi D ON D.ControllerName = R.ControllerName WHERE R.TaiKhoanId = @iTaiKhoanId AND (D.Moi <> 0 OR D.ThemMoi <> 0);
            INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, LyDo, NguoiSua)
            SELECT @iTaiKhoanId, D.ControllerName, D.Moi, D.ThemMoi, @lyDo, @nguoi FROM @doi D
            WHERE (D.Moi <> 0 OR D.ThemMoi <> 0) AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG R WHERE R.TaiKhoanId = @iTaiKhoanId AND R.ControllerName = D.ControllerName);
        COMMIT;
    END
    SELECT (SELECT COUNT(*) FROM @doi) SoThayDoi, CASE WHEN EXISTS (SELECT 1 FROM @doi) THEN CAST(@lo AS VARCHAR(36)) END Lo, @ten UserName;
END
GO

/* Phục hồi một lô: chỉ ô mà thu hẹp hiện vẫn đúng giá trị lô đã đặt (đã đổi tiếp thì bỏ qua) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_QuyenRieng_PhucHoi
    @iNguoi VARCHAR(256), @iLo UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @tk UNIQUEIDENTIFIER, @ten VARCHAR(256);
    SELECT TOP 1 @tk = TaiKhoanId FROM dbo.HT_QUYEN_RIENG_LS WHERE Lo = @iLo AND DaPhucHoi = 0;
    IF @tk IS NULL THROW 52141, N'Lần thay đổi này không còn gì để phục hồi.', 1;
    SELECT @ten = LOWER(UserName) FROM dbo.TAIKHOAN WHERE Id = @tk;
    IF dbo.fn_HT_LaQuanTriHeThong(@nguoi) = 0 THROW 52140, N'Chỉ tài khoản admin được phân quyền riêng từng người.', 1;
    IF @ten = @nguoi AND dbo.fn_HT_LaCeo(@nguoi) = 0 THROW 52142, N'Không tự phục hồi quyền riêng của chính mình.', 1;

    DECLARE @tra TABLE (LsId UNIQUEIDENTIFIER, ControllerName VARCHAR(256), Cu INT, ThemCu INT, Duoc BIT);
    INSERT @tra SELECT L.Id, L.ControllerName, L.MaBoCu, L.MaThemCu, CASE WHEN ISNULL(R.MaBo, 0) = L.MaBoMoi AND ISNULL(R.MaThem, 0) = L.MaThemMoi THEN 1 ELSE 0 END
    FROM dbo.HT_QUYEN_RIENG_LS L LEFT JOIN dbo.HT_QUYEN_RIENG R ON R.TaiKhoanId = L.TaiKhoanId AND R.ControllerName = L.ControllerName
    WHERE L.Lo = @iLo AND L.DaPhucHoi = 0;

    BEGIN TRAN;
        DELETE R FROM dbo.HT_QUYEN_RIENG R JOIN @tra T ON T.ControllerName = R.ControllerName WHERE R.TaiKhoanId = @tk AND T.Duoc = 1 AND T.Cu = 0 AND T.ThemCu = 0;
        UPDATE R SET MaBo = T.Cu, MaThem = T.ThemCu, LyDo = N'Phục hồi', NguoiSua = @nguoi, NgaySua = GETDATE()
        FROM dbo.HT_QUYEN_RIENG R JOIN @tra T ON T.ControllerName = R.ControllerName WHERE R.TaiKhoanId = @tk AND T.Duoc = 1 AND (T.Cu <> 0 OR T.ThemCu <> 0);
        INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, LyDo, NguoiSua)
        SELECT @tk, T.ControllerName, T.Cu, T.ThemCu, N'Phục hồi', @nguoi FROM @tra T
        WHERE T.Duoc = 1 AND (T.Cu <> 0 OR T.ThemCu <> 0) AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG R WHERE R.TaiKhoanId = @tk AND R.ControllerName = T.ControllerName);
        UPDATE L SET DaPhucHoi = 1, NguoiPhucHoi = @nguoi, LucPhucHoi = GETDATE() FROM dbo.HT_QUYEN_RIENG_LS L JOIN @tra T ON T.LsId = L.Id AND T.Duoc = 1;
    COMMIT;
    SELECT SUM(CASE WHEN Duoc = 1 THEN 1 ELSE 0 END) DaPhucHoi, SUM(CASE WHEN Duoc = 0 THEN 1 ELSE 0 END) BoQua, CAST(@tk AS VARCHAR(36)) TaiKhoanId, @ten UserName FROM @tra;
END
GO

-- 07/12: gán / bỏ nhóm ở Phân quyền từng người → đồng bộ phạm vi «mọi dự án» ngay (thêm 1 dòng gọi, phần còn lại y bản PROD md5 175F7581… / 0EFAAEA2…)
/* 07/12 lượt 4: gán vai trò chính / nhóm quyền cộng dồn cho MỘT HOẶC NHIỀU người (chỉ admin, lý do bắt buộc, lịch sử theo lô).
   @iTaiKhoanJson = ["<TaiKhoanId>",…]   @iVaiTroChinhId = NULL → giữ vai trò chính
   @iCheDo: DAT (nhóm = đúng @iNhomJson) · THEM (thêm các nhóm) · BO (bỏ các nhóm)     @iNhomJson = ["<VaiTroId>",…]
   Trả: 1) SoThayDoi, Lo   2) tài khoản bị đổi (Id, UserName) để FE/BE xoá bộ nhớ quyền */
CREATE OR ALTER PROCEDURE dbo.sp_HT_NhomQuyen_Luu
    @iNguoi VARCHAR(256), @iTaiKhoanJson NVARCHAR(MAX), @iVaiTroChinhId UNIQUEIDENTIFIER = NULL,
    @iCheDo VARCHAR(10) = 'DAT', @iNhomJson NVARCHAR(MAX) = N'[]', @iLyDo NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @lo UNIQUEIDENTIFIER = NEWID(),
            @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(@iLyDo)), N''), @cheDo VARCHAR(10) = UPPER(ISNULL(@iCheDo, 'DAT'));
    IF dbo.fn_HT_LaQuanTriHeThong(@nguoi) = 0 THROW 52160, N'Chỉ tài khoản admin được gán vai trò / nhóm quyền.', 1;
    IF @lyDo IS NULL THROW 52161, N'Nhập lý do thay đổi.', 1;
    IF @cheDo NOT IN ('DAT', 'THEM', 'BO') THROW 52162, N'Chế độ không hợp lệ.', 1;
    IF ISJSON(@iTaiKhoanJson) = 0 OR ISJSON(ISNULL(@iNhomJson, N'[]')) = 0 THROW 52163, N'Dữ liệu không hợp lệ.', 1;
    IF @iVaiTroChinhId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.VAITRO WHERE Id = @iVaiTroChinhId AND ISNULL(IsDeleted, 0) = 0)
        THROW 52164, N'Vai trò chính không tồn tại.', 1;

    DECLARE @tk TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, UserName VARCHAR(256), VaiTroCu UNIQUEIDENTIFIER);
    INSERT @tk SELECT DISTINCT T.Id, T.UserName, T.VaiTroId
    FROM OPENJSON(@iTaiKhoanJson) J JOIN dbo.TAIKHOAN T ON T.Id = TRY_CAST(J.value AS UNIQUEIDENTIFIER) AND ISNULL(T.IsDeleted, 0) = 0;
    IF NOT EXISTS (SELECT 1 FROM @tk) THROW 52165, N'Chưa chọn tài khoản.', 1;
    IF EXISTS (SELECT 1 FROM @tk WHERE LOWER(UserName) = 'admin') THROW 52166, N'Tài khoản admin luôn toàn quyền — không gán vai trò / nhóm.', 1;

    DECLARE @nhom TABLE (VaiTroId UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @nhom SELECT DISTINCT V.Id FROM OPENJSON(ISNULL(@iNhomJson, N'[]')) J JOIN dbo.VAITRO V ON V.Id = TRY_CAST(J.value AS UNIQUEIDENTIFIER) AND ISNULL(V.IsDeleted, 0) = 0;

    DECLARE @cu TABLE (TaiKhoanId UNIQUEIDENTIFIER, VaiTroId UNIQUEIDENTIFIER);
    INSERT @cu SELECT N.TaiKhoanId, N.VaiTroId FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN @tk K ON K.Id = N.TaiKhoanId;
    DECLARE @moi TABLE (TaiKhoanId UNIQUEIDENTIFIER, VaiTroId UNIQUEIDENTIFIER);
    INSERT @moi
    SELECT K.Id, X.VaiTroId FROM @tk K CROSS APPLY (
        SELECT VaiTroId FROM @nhom WHERE @cheDo = 'DAT'
        UNION SELECT VaiTroId FROM @cu C WHERE C.TaiKhoanId = K.Id AND @cheDo IN ('THEM', 'BO') AND (@cheDo = 'THEM' OR C.VaiTroId NOT IN (SELECT VaiTroId FROM @nhom))
        UNION SELECT VaiTroId FROM @nhom WHERE @cheDo = 'THEM') X
    WHERE X.VaiTroId <> ISNULL(ISNULL(@iVaiTroChinhId, K.VaiTroCu), '00000000-0000-0000-0000-000000000000');   -- nhóm trùng vai trò chính thì bỏ

    DECLARE @doi TABLE (TaiKhoanId UNIQUEIDENTIFIER PRIMARY KEY, VaiTroCu UNIQUEIDENTIFIER, VaiTroMoi UNIQUEIDENTIFIER, NhomCu NVARCHAR(MAX), NhomMoi NVARCHAR(MAX));
    INSERT @doi
    SELECT K.Id, K.VaiTroCu, ISNULL(@iVaiTroChinhId, K.VaiTroCu),
           (SELECT '[' + STRING_AGG('"' + CAST(C.VaiTroId AS VARCHAR(36)) + '"', ',') WITHIN GROUP (ORDER BY C.VaiTroId) + ']' FROM @cu C WHERE C.TaiKhoanId = K.Id),
           (SELECT '[' + STRING_AGG('"' + CAST(M.VaiTroId AS VARCHAR(36)) + '"', ',') WITHIN GROUP (ORDER BY M.VaiTroId) + ']' FROM @moi M WHERE M.TaiKhoanId = K.Id)
    FROM @tk K;
    DELETE FROM @doi WHERE ISNULL(CAST(VaiTroCu AS VARCHAR(36)), '') = ISNULL(CAST(VaiTroMoi AS VARCHAR(36)), '') AND ISNULL(NhomCu, '') = ISNULL(NhomMoi, '');

    IF EXISTS (SELECT 1 FROM @doi)
    BEGIN
        BEGIN TRAN;
            INSERT dbo.HT_TAIKHOAN_NHOMQUYEN_LS (Lo, TaiKhoanId, VaiTroCu, VaiTroMoi, NhomCu, NhomMoi, LyDo, Nguoi)
            SELECT @lo, TaiKhoanId, VaiTroCu, VaiTroMoi, NhomCu, NhomMoi, @lyDo, @nguoi FROM @doi;
            UPDATE T SET VaiTroId = D.VaiTroMoi, NgaySua = GETDATE(), NguoiSua = @nguoi
            FROM dbo.TAIKHOAN T JOIN @doi D ON D.TaiKhoanId = T.Id WHERE ISNULL(CAST(D.VaiTroCu AS VARCHAR(36)), '') <> ISNULL(CAST(D.VaiTroMoi AS VARCHAR(36)), '');
            DELETE N FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN @doi D ON D.TaiKhoanId = N.TaiKhoanId;
            INSERT dbo.HT_TAIKHOAN_NHOMQUYEN (TaiKhoanId, VaiTroId, NguoiSua) SELECT M.TaiKhoanId, M.VaiTroId, @nguoi FROM @moi M JOIN @doi D ON D.TaiKhoanId = M.TaiKhoanId;
        COMMIT;
    END
    IF EXISTS (SELECT 1 FROM @doi) BEGIN TRY IF OBJECT_ID('dbo.sp_CL_CHAMNHANH_DongBoDieuPhoi') IS NOT NULL EXEC dbo.sp_CL_CHAMNHANH_DongBoDieuPhoi; END TRY BEGIN CATCH END CATCH;   -- 07/12: phạm vi «mọi dự án» chấm công theo nhóm Dự án – Điều phối
    SELECT (SELECT COUNT(*) FROM @doi) SoThayDoi, CASE WHEN EXISTS (SELECT 1 FROM @doi) THEN CAST(@lo AS VARCHAR(36)) END Lo;
    SELECT CAST(K.Id AS VARCHAR(36)) Id, K.UserName FROM @tk K JOIN @doi D ON D.TaiKhoanId = K.Id;
END
GO

/* 07/12 lượt 4: phục hồi một lô gán vai trò / nhóm (chỉ dòng còn đúng trạng thái sau lô đó) — chỉ admin */
CREATE OR ALTER PROCEDURE dbo.sp_HT_NhomQuyen_PhucHoi
    @iNguoi VARCHAR(256), @iLo UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, ''))));
    IF dbo.fn_HT_LaQuanTriHeThong(@nguoi) = 0 THROW 52167, N'Chỉ tài khoản admin được phục hồi.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN_LS WHERE Lo = @iLo AND DaPhucHoi = 0) THROW 52168, N'Lô không tồn tại hoặc đã phục hồi.', 1;
    DECLARE @tra TABLE (LsId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, VaiTroCu UNIQUEIDENTIFIER, NhomCu NVARCHAR(MAX), Duoc BIT);
    INSERT @tra
    SELECT L.Id, L.TaiKhoanId, L.VaiTroCu, L.NhomCu,
           CASE WHEN ISNULL(CAST(T.VaiTroId AS VARCHAR(36)), '') = ISNULL(CAST(L.VaiTroMoi AS VARCHAR(36)), '')
                 AND ISNULL((SELECT '[' + STRING_AGG('"' + CAST(N.VaiTroId AS VARCHAR(36)) + '"', ',') WITHIN GROUP (ORDER BY N.VaiTroId) + ']'
                             FROM dbo.HT_TAIKHOAN_NHOMQUYEN N WHERE N.TaiKhoanId = L.TaiKhoanId), '') = ISNULL(L.NhomMoi, '') THEN 1 ELSE 0 END
    FROM dbo.HT_TAIKHOAN_NHOMQUYEN_LS L JOIN dbo.TAIKHOAN T ON T.Id = L.TaiKhoanId
    WHERE L.Lo = @iLo AND L.DaPhucHoi = 0;
    BEGIN TRAN;
        UPDATE T SET VaiTroId = R.VaiTroCu, NgaySua = GETDATE(), NguoiSua = @nguoi
        FROM dbo.TAIKHOAN T JOIN @tra R ON R.TaiKhoanId = T.Id WHERE R.Duoc = 1;
        DELETE N FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN @tra R ON R.TaiKhoanId = N.TaiKhoanId WHERE R.Duoc = 1;
        INSERT dbo.HT_TAIKHOAN_NHOMQUYEN (TaiKhoanId, VaiTroId, NguoiSua)
        SELECT R.TaiKhoanId, TRY_CAST(J.value AS UNIQUEIDENTIFIER), @nguoi FROM @tra R CROSS APPLY OPENJSON(ISNULL(R.NhomCu, N'[]')) J
        WHERE R.Duoc = 1 AND TRY_CAST(J.value AS UNIQUEIDENTIFIER) IS NOT NULL;
        UPDATE L SET DaPhucHoi = 1, NguoiPhucHoi = @nguoi, LucPhucHoi = GETDATE()
        FROM dbo.HT_TAIKHOAN_NHOMQUYEN_LS L JOIN @tra R ON R.LsId = L.Id WHERE R.Duoc = 1;
    COMMIT;
    BEGIN TRY IF OBJECT_ID('dbo.sp_CL_CHAMNHANH_DongBoDieuPhoi') IS NOT NULL EXEC dbo.sp_CL_CHAMNHANH_DongBoDieuPhoi; END TRY BEGIN CATCH END CATCH;   -- 07/12: phạm vi «mọi dự án» chấm công theo nhóm Dự án – Điều phối
    SELECT (SELECT COUNT(*) FROM @tra WHERE Duoc = 1) DaPhucHoi, (SELECT COUNT(*) FROM @tra WHERE Duoc = 0) BoQua;
    SELECT CAST(T.Id AS VARCHAR(36)) Id, T.UserName FROM dbo.TAIKHOAN T JOIN @tra R ON R.TaiKhoanId = T.Id WHERE R.Duoc = 1;
END
GO

-- 3) Di dời chức năng sang nhóm (JSON [{c, nhom}]); nhom rỗng = (ngoài nhóm)
CREATE OR ALTER PROCEDURE dbo.sp_HT_SapXepNhom_Luu
    @iNguoi VARCHAR(256), @iJson NVARCHAR(MAX), @iLyDo NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @lo UNIQUEIDENTIFIER = NEWID();
    IF dbo.fn_HT_LaQuanTriHeThong(@nguoi) = 0 THROW 52180, N'Chỉ tài khoản admin được sắp xếp chức năng vào nhóm quyền.', 1;
    IF ISJSON(@iJson) = 0 THROW 52181, N'Dữ liệu không hợp lệ.', 1;

    DECLARE @src TABLE (c VARCHAR(200), nhom UNIQUEIDENTIFIER NULL);
    INSERT @src (c, nhom)
        SELECT LOWER(LTRIM(RTRIM(j.c))), TRY_CONVERT(UNIQUEIDENTIFIER, NULLIF(LTRIM(RTRIM(j.nhom)), ''))
        FROM OPENJSON(@iJson) WITH (c VARCHAR(200) '$.c', nhom VARCHAR(50) '$.nhom') j
        WHERE j.c IS NOT NULL;

    -- nhóm đích phải tồn tại (nếu không rỗng)
    IF EXISTS (SELECT 1 FROM @src s WHERE s.nhom IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN nq WHERE nq.Id = s.nhom))
        THROW 52182, N'Nhóm quyền đích không tồn tại.', 1;

    DECLARE @chg TABLE (c VARCHAR(200), cu UNIQUEIDENTIFIER NULL, moi UNIQUEIDENTIFIER NULL);
    UPDATE m SET m.NhomQuyenId = s.nhom
    OUTPUT LOWER(LTRIM(RTRIM(inserted.ControllerName))), deleted.NhomQuyenId, inserted.NhomQuyenId INTO @chg(c, cu, moi)
    FROM dbo.SYS_MENU m JOIN @src s ON LOWER(LTRIM(RTRIM(m.ControllerName))) = s.c
    WHERE (m.NhomQuyenId IS NULL AND s.nhom IS NOT NULL)
       OR (m.NhomQuyenId IS NOT NULL AND s.nhom IS NULL)
       OR (m.NhomQuyenId <> s.nhom);

    INSERT dbo.HT_SYSMENU_NHOM_LS (Lo, Loai, ControllerName, NhomCu, NhomMoi, Nguoi, LyDo)
        SELECT @lo, 'DIDOI', c, cu, moi, @nguoi, NULLIF(LTRIM(RTRIM(@iLyDo)), '') FROM @chg;

    SELECT CAST(@lo AS VARCHAR(36)) Lo, (SELECT COUNT(*) FROM @chg) SoDoi;
END
GO

-- 4) Phục hồi lô di dời
CREATE OR ALTER PROCEDURE dbo.sp_HT_SapXepNhom_PhucHoi
    @iNguoi VARCHAR(256), @iLo UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, ''))));
    IF dbo.fn_HT_LaQuanTriHeThong(@nguoi) = 0 THROW 52183, N'Chỉ tài khoản admin được phục hồi.', 1;

    DECLARE @n INT = 0;
    UPDATE m SET m.NhomQuyenId = l.NhomCu
    FROM dbo.SYS_MENU m JOIN dbo.HT_SYSMENU_NHOM_LS l
         ON LOWER(LTRIM(RTRIM(m.ControllerName))) = l.ControllerName
    WHERE l.Lo = @iLo AND l.Loai = 'DIDOI' AND ISNULL(l.DaPhucHoi, 0) = 0;
    SET @n = @@ROWCOUNT;
    UPDATE dbo.HT_SYSMENU_NHOM_LS SET DaPhucHoi = 1, NguoiPhucHoi = @nguoi, LucPhucHoi = GETDATE()
    WHERE Lo = @iLo AND Loai = 'DIDOI' AND ISNULL(DaPhucHoi, 0) = 0;
    SELECT @n DaPhucHoi;
END
GO

-- 5) Tạo / sửa tên / đổi nhóm cha / sort nhóm quyền (không xoá)
CREATE OR ALTER PROCEDURE dbo.sp_HT_SapXepNhom_LuuNhom
    @iNguoi VARCHAR(256), @iId UNIQUEIDENTIFIER = NULL, @iTenGoi NVARCHAR(250),
    @iParentId UNIQUEIDENTIFIER = NULL, @iSort INT = NULL, @iIcon VARCHAR(250) = NULL, @iIsActived BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, ''))));
    IF dbo.fn_HT_LaQuanTriHeThong(@nguoi) = 0 THROW 52184, N'Chỉ tài khoản admin được sửa nhóm quyền.', 1;
    SET @iTenGoi = NULLIF(LTRIM(RTRIM(@iTenGoi)), '');
    IF @iTenGoi IS NULL THROW 52185, N'Nhập tên nhóm quyền.', 1;
    IF @iParentId IS NOT NULL AND @iParentId = @iId THROW 52186, N'Nhóm không thể là cha của chính nó.', 1;

    IF @iId IS NULL
    BEGIN
        SET @iId = NEWID();
        INSERT dbo.PHANQUYEN_NHOMQUYEN (Id, TenGoi, Sort, Icon, IsActived, ParentId)
            VALUES (@iId, @iTenGoi, ISNULL(@iSort, 9999), @iIcon, ISNULL(@iIsActived, 1), @iParentId);
        INSERT dbo.HT_SYSMENU_NHOM_LS (Lo, Loai, NhomMoi, MoTa, Nguoi)
            VALUES (NEWID(), 'NHOM', @iId, N'Tạo nhóm: ' + @iTenGoi, @nguoi);
    END
    ELSE
    BEGIN
        UPDATE dbo.PHANQUYEN_NHOMQUYEN
           SET TenGoi = @iTenGoi, ParentId = @iParentId,
               Sort = ISNULL(@iSort, Sort), Icon = ISNULL(@iIcon, Icon), IsActived = ISNULL(@iIsActived, IsActived)
         WHERE Id = @iId;
        INSERT dbo.HT_SYSMENU_NHOM_LS (Lo, Loai, NhomMoi, MoTa, Nguoi)
            VALUES (NEWID(), 'NHOM', @iId, N'Sửa nhóm: ' + @iTenGoi, @nguoi);
    END
    SELECT CAST(@iId AS VARCHAR(36)) Id, @iTenGoi TenGoi, CAST(@iParentId AS VARCHAR(36)) ParentId;
END
GO

/* Sửa: @iLoai GOPTRUNG | SUA; @iJson cho SUA = [{"v":"<VaiTroId>","c":"<controller>","m":<0..63>}]
   Trả 1) tóm tắt (SoThayDoi, Lo)  2) tài khoản bị ảnh hưởng (Id, UserName) để xoá bộ nhớ quyền */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhanQuyen_SuaChua
    @iNguoi VARCHAR(256), @iLoai VARCHAR(20), @iJson NVARCHAR(MAX) = NULL, @iLyDo NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @lo UNIQUEIDENTIFIER = NEWID(),
            @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(@iLyDo)), N''), @loai VARCHAR(20) = UPPER(LTRIM(RTRIM(ISNULL(@iLoai, ''))));
    IF @nguoi <> 'ceo' AND dbo.fn_HT_LaQuanTriHeThong(@nguoi) = 0 THROW 52150, N'Chỉ tài khoản ceo / admin được sửa nhóm quyền ở đây.', 1;
    IF @lyDo IS NULL THROW 52151, N'Nhập lý do sửa nhóm quyền.', 1;
    IF @loai NOT IN ('GOPTRUNG', 'SUA') THROW 52152, N'Loại sửa không hợp lệ.', 1;

    DECLARE @doi TABLE (VaiTroId UNIQUEIDENTIFIER, ControllerName VARCHAR(256), MaCu INT NULL, SoDongCu INT, MaMoi INT NULL, PRIMARY KEY (VaiTroId, ControllerName));
    IF @loai = 'GOPTRUNG'
        INSERT @doi SELECT P.VaiTroId, P.ControllerName, dbo.fn_HT_PhanQuyen_Ma(P.VaiTroId, P.ControllerName), COUNT(*), dbo.fn_HT_PhanQuyen_Ma(P.VaiTroId, P.ControllerName)
        FROM dbo.PHANQUYEN P JOIN dbo.VAITRO V ON V.Id = P.VaiTroId AND ISNULL(V.IsDeleted, 0) = 0
        GROUP BY P.VaiTroId, P.ControllerName HAVING COUNT(*) > 1;
    ELSE
    BEGIN
        IF ISJSON(@iJson) = 0 THROW 52153, N'Dữ liệu không hợp lệ.', 1;
        INSERT @doi
        SELECT J.v, J.c, dbo.fn_HT_PhanQuyen_Ma(J.v, J.c), (SELECT COUNT(*) FROM dbo.PHANQUYEN P WHERE P.VaiTroId = J.v AND P.ControllerName = J.c), NULLIF(J.m & 63, 0)
        FROM (SELECT DISTINCT TRY_CAST(JSON_VALUE([value], '$.v') AS UNIQUEIDENTIFIER) v, LTRIM(RTRIM(JSON_VALUE([value], '$.c'))) c,
                     TRY_CAST(JSON_VALUE([value], '$.m') AS INT) m FROM OPENJSON(@iJson)) J
        JOIN dbo.VAITRO V ON V.Id = J.v AND ISNULL(V.IsDeleted, 0) = 0
        WHERE J.c IS NOT NULL AND J.c <> '' AND J.m IS NOT NULL;
        IF EXISTS (SELECT 1 FROM @doi D WHERE D.MaMoi IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU S WHERE S.ControllerName = D.ControllerName))
            THROW 52154, N'Có chức năng không còn trong menu hệ thống.', 1;
        DELETE @doi WHERE ISNULL(MaCu, 0) = ISNULL(MaMoi, 0) AND SoDongCu <= 1;   -- không đổi gì
    END

    BEGIN TRAN;
        INSERT dbo.HT_PHANQUYEN_SUA_LS (Lo, Loai, VaiTroId, ControllerName, MaCu, SoDongCu, MaMoi, LyDo, Nguoi)
        SELECT @lo, @loai, VaiTroId, ControllerName, MaCu, SoDongCu, MaMoi, @lyDo, @nguoi FROM @doi;
        DECLARE @v UNIQUEIDENTIFIER, @c VARCHAR(256), @m INT;
        DECLARE cu CURSOR LOCAL FAST_FORWARD FOR SELECT VaiTroId, ControllerName, MaMoi FROM @doi;
        OPEN cu; FETCH NEXT FROM cu INTO @v, @c, @m;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_HT_PhanQuyen_DatMa @v, @c, @m; FETCH NEXT FROM cu INTO @v, @c, @m; END
        CLOSE cu; DEALLOCATE cu;
    COMMIT;

    SELECT (SELECT COUNT(*) FROM @doi) SoThayDoi, CASE WHEN EXISTS (SELECT 1 FROM @doi) THEN CAST(@lo AS VARCHAR(36)) END Lo;
    SELECT CAST(T.Id AS VARCHAR(36)) Id, T.UserName FROM dbo.TAIKHOAN T WHERE T.VaiTroId IN (SELECT DISTINCT VaiTroId FROM @doi) AND ISNULL(T.IsDeleted, 0) = 0;
END
GO

/* Phục hồi một lô: chỉ dòng mà mã hiện vẫn đúng mã lô đã đặt (MaMoi; NULL = vẫn không có dòng) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhanQuyen_SuaChua_PhucHoi
    @iNguoi VARCHAR(256), @iLo UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, ''))));
    IF @nguoi <> 'ceo' AND dbo.fn_HT_LaQuanTriHeThong(@nguoi) = 0 THROW 52155, N'Chỉ tài khoản ceo / admin được sửa nhóm quyền ở đây.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.HT_PHANQUYEN_SUA_LS WHERE Lo = @iLo AND DaPhucHoi = 0) THROW 52156, N'Lần sửa này không còn gì để phục hồi.', 1;

    DECLARE @tra TABLE (Id UNIQUEIDENTIFIER, VaiTroId UNIQUEIDENTIFIER, ControllerName VARCHAR(256), MaCu INT NULL, SoDongCu INT, Duoc BIT);
    INSERT @tra SELECT L.Id, L.VaiTroId, L.ControllerName, L.MaCu, L.SoDongCu,
                       CASE WHEN ISNULL(dbo.fn_HT_PhanQuyen_Ma(L.VaiTroId, L.ControllerName), -1) = ISNULL(L.MaMoi, -1)
                                 OR (L.MaMoi IS NULL AND dbo.fn_HT_PhanQuyen_Ma(L.VaiTroId, L.ControllerName) IS NULL) THEN 1 ELSE 0 END
    FROM dbo.HT_PHANQUYEN_SUA_LS L WHERE L.Lo = @iLo AND L.DaPhucHoi = 0;

    BEGIN TRAN;
        DECLARE @v UNIQUEIDENTIFIER, @c VARCHAR(256), @m INT, @n INT;
        DECLARE cu CURSOR LOCAL FAST_FORWARD FOR SELECT VaiTroId, ControllerName, MaCu, SoDongCu FROM @tra WHERE Duoc = 1;
        OPEN cu; FETCH NEXT FROM cu INTO @v, @c, @m, @n;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            EXEC dbo.sp_HT_PhanQuyen_DatMa @v, @c, @m;
            -- dòng trùng đã gộp: KHÔNG tạo lại dòng trùng (chỉ mục duy nhất UX_PHANQUYEN_VaiTro_Controller) — mã gộp = quyền hiệu lực như trước
            FETCH NEXT FROM cu INTO @v, @c, @m, @n;
        END
        CLOSE cu; DEALLOCATE cu;
        UPDATE L SET DaPhucHoi = 1, NguoiPhucHoi = @nguoi, LucPhucHoi = GETDATE() FROM dbo.HT_PHANQUYEN_SUA_LS L JOIN @tra T ON T.Id = L.Id AND T.Duoc = 1;
    COMMIT;

    SELECT (SELECT COUNT(*) FROM @tra WHERE Duoc = 1) DaPhucHoi, (SELECT COUNT(*) FROM @tra WHERE Duoc = 0) BoQua;
    SELECT CAST(T.Id AS VARCHAR(36)) Id, T.UserName FROM dbo.TAIKHOAN T WHERE T.VaiTroId IN (SELECT DISTINCT VaiTroId FROM @tra WHERE Duoc = 1) AND ISNULL(T.IsDeleted, 0) = 0;
END
GO

/* 09/12/2026 — KHOÁ TÀI KHOẢN admin: không đường nào sửa/thu hẹp được quyền chức năng của tài khoản admin.
   Chủ dự án (09/12): «quyền admin không được phép chỉnh sửa quyền chức năng từng tài khoản» → khoá chính tài khoản admin.
   Trước đây admin được khoá ở: sp_HT_QuyenRieng_Luu (52132 qua fn_HT_QuyenRieng_MienTru), sp_HT_NhomQuyen_Luu (52166).
   CÒN HỞ: sp_HT_ChepQuyen & sp_HT_PhanQuyen_GanVaiTro — người gọi ceo/admin (@laQt=1) VẪN chép đè / đổi vai trò admin được.
   Sửa: cho admin LUÔN BO_QUA như ceo (bỏ điều kiện @laQt cho nhánh admin). ceo giữ nguyên.
   Idempotent (CREATE OR ALTER). Đã chạy DEV 09/12 (md5 OBJECT_DEFINITION ghi khi chạy). PROD: chờ chủ dự án «chạy PROD». */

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
    DECLARE @laQt BIT = CASE WHEN @nguoi = 'ceo' OR dbo.fn_HT_LaQuanTriHeThong(@nguoi) = 1 THEN 1 ELSE 0 END;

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
    DECLARE @laQt BIT = CASE WHEN @nguoi = 'ceo' OR dbo.fn_HT_LaQuanTriHeThong(@nguoi) = 1 THEN 1 ELSE 0 END;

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

CREATE OR ALTER PROCEDURE dbo.sp_HT_VaiTro_MacDinh
    @iNguoi VARCHAR(256), @iLenh VARCHAR(20), @iVaiTroId UNIQUEIDENTIFIER = NULL, @iLo UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, 'DOC'));
    IF @lenh = 'PHUCHOI' AND @iVaiTroId IS NULL SELECT TOP 1 @iVaiTroId = VaiTroId FROM dbo.HT_VAITRO_MACDINH_LS WHERE Lo = @iLo;
    IF @iVaiTroId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.VAITRO WHERE Id = @iVaiTroId AND ISNULL(IsDeleted, 0) = 0) THROW 52401, N'Không tìm thấy vai trò.', 1;
    IF @lenh <> 'DOC' AND dbo.fn_HT_LaQuanTriHeThong(@nguoi) = 0 THROW 52402, N'Chỉ tài khoản admin được đặt lại / lưu bộ quyền mặc định.', 1;

    -- bộ quyền hiện tại (PHANQUYEN có thể có dòng trùng chức năng → gộp OR)
    SELECT ControllerName = LOWER(p.ControllerName), IsXem = CAST(MAX(CAST(ISNULL(p.IsXem, 0) AS INT)) AS BIT), IsThem = CAST(MAX(CAST(ISNULL(p.IsThem, 0) AS INT)) AS BIT),
           IsCapNhat = CAST(MAX(CAST(ISNULL(p.IsCapNhat, 0) AS INT)) AS BIT), IsXoa = CAST(MAX(CAST(ISNULL(p.IsXoa, 0) AS INT)) AS BIT),
           IsDuyet = CAST(MAX(CAST(ISNULL(p.IsDuyet, 0) AS INT)) AS BIT), IsThongKe = CAST(MAX(CAST(ISNULL(p.IsThongKe, 0) AS INT)) AS BIT)
    INTO #ht FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @iVaiTroId AND p.ControllerName IS NOT NULL GROUP BY LOWER(p.ControllerName);
    -- dòng toàn 0 coi như không có quyền
    DELETE #ht WHERE IsXem = 0 AND IsThem = 0 AND IsCapNhat = 0 AND IsXoa = 0 AND IsDuyet = 0 AND IsThongKe = 0;
    SELECT ControllerName = LOWER(ControllerName), IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe INTO #md FROM dbo.HT_VAITRO_MACDINH WHERE VaiTroId = @iVaiTroId
      AND (IsXem = 1 OR IsThem = 1 OR IsCapNhat = 1 OR IsXoa = 1 OR IsDuyet = 1 OR IsThongKe = 1);
    DECLARE @coMd BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.HT_VAITRO_MACDINH WHERE VaiTroId = @iVaiTroId) THEN 1 ELSE 0 END;

    SELECT ControllerName = ISNULL(m.ControllerName, h.ControllerName),
           Loai = CASE WHEN h.ControllerName IS NULL THEN 'THIEU' WHEN m.ControllerName IS NULL THEN 'THUA' ELSE 'KHAC' END,
           MdXem = m.IsXem, MdThem = m.IsThem, MdSua = m.IsCapNhat, MdXoa = m.IsXoa, MdDuyet = m.IsDuyet, MdTk = m.IsThongKe,
           HtXem = h.IsXem, HtThem = h.IsThem, HtSua = h.IsCapNhat, HtXoa = h.IsXoa, HtDuyet = h.IsDuyet, HtTk = h.IsThongKe
    INTO #khac
    FROM #md m FULL JOIN #ht h ON h.ControllerName = m.ControllerName
    WHERE @coMd = 1 AND (m.ControllerName IS NULL OR h.ControllerName IS NULL OR m.IsXem <> h.IsXem OR m.IsThem <> h.IsThem OR m.IsCapNhat <> h.IsCapNhat
                         OR m.IsXoa <> h.IsXoa OR m.IsDuyet <> h.IsDuyet OR m.IsThongKe <> h.IsThongKe);

    -- tài khoản bị ảnh hưởng (vai trò chính hoặc nhóm cộng dồn)
    SELECT Id = CAST(a.Id AS VARCHAR(36)), a.UserName INTO #tk FROM dbo.TAIKHOAN a
    WHERE ISNULL(a.IsDeleted, 0) = 0 AND (a.VaiTroId = @iVaiTroId OR EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN n WHERE n.TaiKhoanId = a.Id AND n.VaiTroId = @iVaiTroId));

    IF @lenh = 'DOC'
    BEGIN
        SELECT CoMacDinh = @coMd, SoMacDinh = (SELECT COUNT(*) FROM #md), SoHienTai = (SELECT COUNT(*) FROM #ht), SoKhac = (SELECT COUNT(*) FROM #khac),
               SoNguoi = (SELECT COUNT(*) FROM #tk),
               NgayMacDinh = (SELECT MAX(NgayLuu) FROM dbo.HT_VAITRO_MACDINH WHERE VaiTroId = @iVaiTroId),
               NguoiMacDinh = (SELECT TOP 1 NguoiLuu FROM dbo.HT_VAITRO_MACDINH WHERE VaiTroId = @iVaiTroId ORDER BY NgayLuu DESC);
        SELECT TOP 10 Lo = CAST(Lo AS VARCHAR(36)), Loai, Nguoi = MAX(Nguoi), Ngay = MAX(Ngay), SoDong = COUNT(*), DaPhucHoi = CAST(MAX(CAST(DaPhucHoi AS INT)) AS BIT)
        FROM dbo.HT_VAITRO_MACDINH_LS WHERE VaiTroId = @iVaiTroId GROUP BY Lo, Loai ORDER BY MAX(Ngay) DESC;
        SELECT TOP 300 k.*, TenChucNang = (SELECT TOP 1 m.TenGoi FROM dbo.SYS_MENU m WHERE LOWER(m.ControllerName) = k.ControllerName)
        FROM #khac k ORDER BY k.Loai, k.ControllerName;
        RETURN;
    END

    DECLARE @lo UNIQUEIDENTIFIER = NEWID();
    IF @lenh = 'DATLAI'
    BEGIN
        IF @coMd = 0 THROW 52403, N'Vai trò này chưa có bộ quyền mặc định.', 1;
        DECLARE @soKhac INT = (SELECT COUNT(*) FROM #khac);
        IF @soKhac > 0
        BEGIN
            BEGIN TRAN;
                INSERT dbo.HT_VAITRO_MACDINH_LS (Lo, Loai, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, Nguoi)
                SELECT @lo, 'DATLAI', @iVaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, @nguoi FROM #ht;
                IF NOT EXISTS (SELECT 1 FROM #ht)   -- bộ quyền trống: vẫn ghi một dòng đánh dấu để phục hồi được
                    INSERT dbo.HT_VAITRO_MACDINH_LS (Lo, Loai, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, Nguoi) VALUES (@lo, 'DATLAI', @iVaiTroId, '', 0, 0, 0, 0, 0, 0, @nguoi);
                DELETE dbo.PHANQUYEN WHERE VaiTroId = @iVaiTroId;
                INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
                SELECT NEWID(), @iVaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe FROM #md;
            COMMIT;
        END
        SELECT SoKhac = @soKhac, Lo = CASE WHEN @soKhac > 0 THEN CAST(@lo AS VARCHAR(36)) END;
        SELECT * FROM #tk;
        RETURN;
    END
    IF @lenh = 'PHUCHOI'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_VAITRO_MACDINH_LS WHERE Lo = @iLo AND VaiTroId = @iVaiTroId AND DaPhucHoi = 0) THROW 52404, N'Lần này không tồn tại hoặc đã phục hồi.', 1;
        DECLARE @loai VARCHAR(20) = (SELECT TOP 1 Loai FROM dbo.HT_VAITRO_MACDINH_LS WHERE Lo = @iLo);
        BEGIN TRAN;
            IF @loai = 'DATLAI'
            BEGIN
                DELETE dbo.PHANQUYEN WHERE VaiTroId = @iVaiTroId;
                INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
                SELECT NEWID(), @iVaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe FROM dbo.HT_VAITRO_MACDINH_LS WHERE Lo = @iLo AND ControllerName <> '';
            END
            ELSE
            BEGIN
                DELETE dbo.HT_VAITRO_MACDINH WHERE VaiTroId = @iVaiTroId;
                INSERT dbo.HT_VAITRO_MACDINH (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, NguoiLuu)
                SELECT @iVaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, @nguoi FROM dbo.HT_VAITRO_MACDINH_LS WHERE Lo = @iLo AND ControllerName <> '';
            END
            UPDATE dbo.HT_VAITRO_MACDINH_LS SET DaPhucHoi = 1 WHERE Lo = @iLo;
        COMMIT;
        SELECT DaPhucHoi = 1, Loai = @loai;
        SELECT * FROM #tk;
        RETURN;
    END
    IF @lenh = 'LUUMACDINH'
    BEGIN
        BEGIN TRAN;
            IF @coMd = 1
                INSERT dbo.HT_VAITRO_MACDINH_LS (Lo, Loai, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, Nguoi)
                SELECT @lo, 'MACDINH', @iVaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, @nguoi FROM dbo.HT_VAITRO_MACDINH WHERE VaiTroId = @iVaiTroId;
            DELETE dbo.HT_VAITRO_MACDINH WHERE VaiTroId = @iVaiTroId;
            INSERT dbo.HT_VAITRO_MACDINH (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, NguoiLuu)
            SELECT @iVaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, @nguoi FROM #ht;
        COMMIT;
        SELECT SoMacDinh = (SELECT COUNT(*) FROM #ht), Lo = CASE WHEN @coMd = 1 THEN CAST(@lo AS VARCHAR(36)) END;
        SELECT * FROM #tk WHERE 1 = 0;   -- lưu mặc định không đổi quyền ai
        RETURN;
    END;
    THROW 52405, N'Lệnh không hợp lệ.', 1;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HT_RaSoatQuyen
    @iLenh VARCHAR(30), @iJson NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @lenh VARCHAR(30) = LOWER(LTRIM(RTRIM(@iLenh))), @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, ''))));
    DECLARE @me UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE LOWER(UserName) = @nguoi AND IsDeleted = 0 AND IsActived = 1);
    IF @me IS NULL THROW 52800, N'Cần đăng nhập.', 1;
    DECLARE @laAdmin BIT = CASE WHEN dbo.fn_HT_LaQuanTriHeThong(@nguoi) = 1 THEN 1 ELSE 0 END, @laCeo BIT = dbo.fn_HT_LaCeo(@nguoi);
    SET @iJson = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @dot UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DotId') AS UNIQUEIDENTIFIER);

    IF @lenh = 'rsq-dot'
    BEGIN
        SELECT LaAdmin = @laAdmin, XemTatCa = CASE WHEN @laAdmin = 1 OR @laCeo = 1 THEN 1 ELSE 0 END,
               CauHinh = JSON_QUERY((SELECT GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'RASOAT_QUYEN')),
               Dot = (SELECT CAST(D.Id AS VARCHAR(36)) Id, D.Ky, D.TuNgay, D.HanXacNhan, D.NhatKyTu, D.DuDuLieu, D.TrangThai, D.NgayDong,
                             X.Tong, X.DaXN, X.ThuHoi, X.DaAp, X.ChoApDung, X.Nguoi,
                             CuaToi = (SELECT COUNT(*) FROM dbo.HT_RASOAT_QUYEN_DONG R WHERE R.DotId = D.Id AND R.NguoiXacNhanId = @me),
                             CuaToiCho = (SELECT COUNT(*) FROM dbo.HT_RASOAT_QUYEN_DONG R WHERE R.DotId = D.Id AND R.NguoiXacNhanId = @me AND R.QuyetDinh IS NULL)
                      FROM dbo.HT_RASOAT_QUYEN_DOT D
                      CROSS APPLY (SELECT COUNT(*) Tong, SUM(CASE WHEN R.QuyetDinh IS NOT NULL THEN 1 ELSE 0 END) DaXN,
                                          SUM(CASE WHEN R.QuyetDinh = 'THUHOI' THEN 1 ELSE 0 END) ThuHoi, SUM(CAST(R.DaApDung AS INT)) DaAp,
                                          SUM(CASE WHEN R.QuyetDinh = 'THUHOI' AND R.DaApDung = 0 THEN 1 ELSE 0 END) ChoApDung, COUNT(DISTINCT R.TaiKhoanId) Nguoi
                                   FROM dbo.HT_RASOAT_QUYEN_DONG R WHERE R.DotId = D.Id) X
                      WHERE @laAdmin = 1 OR @laCeo = 1 OR EXISTS (SELECT 1 FROM dbo.HT_RASOAT_QUYEN_DONG R WHERE R.DotId = D.Id AND R.NguoiXacNhanId = @me)
                      ORDER BY D.Ky DESC FOR JSON PATH)
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES;
        RETURN;
    END

    IF @lenh = 'rsq-ds'
    BEGIN
        IF @dot IS NULL SELECT TOP 1 @dot = Id FROM dbo.HT_RASOAT_QUYEN_DOT ORDER BY Ky DESC;
        DECLARE @tatCa BIT = CASE WHEN (@laAdmin = 1 OR @laCeo = 1) AND ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TatCa') AS BIT), 0) = 1 THEN 1 ELSE 0 END;
        SELECT DotId = CAST(@dot AS VARCHAR(36)), TatCa = @tatCa,
               Dong = (SELECT R.Id, CAST(R.TaiKhoanId AS VARCHAR(36)) TaiKhoanId, T.UserName, ISNULL(NS.HoTen, T.UserName) HoTen, PB.TenGoi PhongBan,
                              XN.UserName NguoiXacNhan, R.ControllerName, S.TenGoi TenChucNang, NQ.TenGoi NhomChucNang, R.Ma, R.SoLanMo, R.LanMoCuoi,
                              R.GoiY, R.QuyetDinh, R.GhiChu, R.NguoiQD, R.LucQD, R.DaApDung,
                              SuaDuoc = CASE WHEN D.TrangThai = 'MO' AND R.DaApDung = 0 AND (@laAdmin = 1 OR R.NguoiXacNhanId = @me) THEN 1 ELSE 0 END
                       FROM dbo.HT_RASOAT_QUYEN_DONG R
                       JOIN dbo.HT_RASOAT_QUYEN_DOT D ON D.Id = R.DotId
                       JOIN dbo.TAIKHOAN T ON T.Id = R.TaiKhoanId
                       LEFT JOIN dbo.TAIKHOAN XN ON XN.Id = R.NguoiXacNhanId
                       LEFT JOIN dbo.THONGTINNHANSU NS ON NS.Id = T.NhanSuId
                       LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = NS.PhongBanId
                       LEFT JOIN dbo.SYS_MENU S ON S.ControllerName = R.ControllerName
                       LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN NQ ON NQ.Id = S.NhomQuyenId
                       WHERE R.DotId = @dot AND (@tatCa = 1 OR R.NguoiXacNhanId = @me)
                       ORDER BY ISNULL(NS.HoTen, T.UserName), NQ.TenGoi, S.TenGoi FOR JSON PATH)
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER;
        RETURN;
    END

    IF @lenh = 'rsq-xn'
    BEGIN
        DECLARE @x TABLE (Id BIGINT PRIMARY KEY, QD VARCHAR(10), GhiChu NVARCHAR(300));
        INSERT @x SELECT DISTINCT J.Id, NULLIF(UPPER(J.QD), ''), NULLIF(LTRIM(RTRIM(J.GhiChu)), N'')
        FROM OPENJSON(@iJson, '$.Dong') WITH (Id BIGINT '$.Id', QD VARCHAR(10) '$.QuyetDinh', GhiChu NVARCHAR(300) '$.GhiChu') J WHERE J.Id IS NOT NULL;
        IF EXISTS (SELECT 1 FROM @x WHERE QD IS NOT NULL AND QD NOT IN ('GIU', 'THUHOI')) THROW 52802, N'Quyết định không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM @x X JOIN dbo.HT_RASOAT_QUYEN_DONG R ON R.Id = X.Id JOIN dbo.HT_RASOAT_QUYEN_DOT D ON D.Id = R.DotId
                   WHERE D.TrangThai <> 'MO' OR R.DaApDung = 1 OR (@laAdmin = 0 AND ISNULL(R.NguoiXacNhanId, '00000000-0000-0000-0000-000000000000') <> @me))
            THROW 52803, N'Có dòng không thuộc quyền xác nhận của bạn, đợt đã đóng hoặc đã áp dụng.', 1;
        UPDATE R SET QuyetDinh = X.QD, GhiChu = X.GhiChu, NguoiQD = CASE WHEN X.QD IS NULL THEN NULL ELSE @nguoi END, LucQD = CASE WHEN X.QD IS NULL THEN NULL ELSE GETDATE() END
        FROM dbo.HT_RASOAT_QUYEN_DONG R JOIN @x X ON X.Id = R.Id;
        SELECT SoDong = @@ROWCOUNT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER;
        RETURN;
    END

    IF @lenh IN ('rsq-tao', 'rsq-ap', 'rsq-dong') AND @laAdmin = 0
        THROW 52804, N'Chỉ tài khoản admin mở đợt, áp dụng thu hồi và đóng đợt rà soát quyền.', 1;

    IF @lenh = 'rsq-tao'
    BEGIN
        DECLARE @moi UNIQUEIDENTIFIER, @ky VARCHAR(7) = JSON_VALUE(@iJson, '$.Ky');
        EXEC dbo.sp_HT_RaSoatQuyen_MoDot @iKy = @ky, @iNguoi = @nguoi, @oDotId = @moi OUTPUT;
        IF @moi IS NULL THROW 52805, N'Kỳ này đã có đợt rà soát.', 1;
        SELECT DotId = CAST(@moi AS VARCHAR(36)), SoDong = (SELECT COUNT(*) FROM dbo.HT_RASOAT_QUYEN_DONG WHERE DotId = @moi) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER;
        RETURN;
    END

    IF @lenh = 'rsq-ap'
    BEGIN
        DECLARE @kyAp VARCHAR(7) = (SELECT Ky FROM dbo.HT_RASOAT_QUYEN_DOT WHERE Id = @dot);
        IF @kyAp IS NULL THROW 52806, N'Không tìm thấy đợt.', 1;
        DECLARE @tk UNIQUEIDENTIFIER, @js NVARCHAR(MAX), @ly NVARCHAR(500) = N'Rà soát quyền quý ' + @kyAp + N' — người quản lý xác nhận thu hồi (không dùng)';
        DECLARE @kq TABLE (SoThayDoi INT, Lo VARCHAR(36), UserName VARCHAR(256));
        DECLARE @tong INT = 0, @nguoiAp INT = 0;
        DECLARE c CURSOR LOCAL FAST_FORWARD FOR
            SELECT TaiKhoanId FROM dbo.HT_RASOAT_QUYEN_DONG WHERE DotId = @dot AND QuyetDinh = 'THUHOI' AND DaApDung = 0 GROUP BY TaiKhoanId;
        OPEN c; FETCH NEXT FROM c INTO @tk;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SELECT @js = '[' + STRING_AGG(CAST('{"c":"' + STRING_ESCAPE(ControllerName, 'json') + '","b":63}' AS NVARCHAR(MAX)), ',') + ']'
            FROM dbo.HT_RASOAT_QUYEN_DONG WHERE DotId = @dot AND TaiKhoanId = @tk AND QuyetDinh = 'THUHOI' AND DaApDung = 0;
            DELETE @kq;
            INSERT @kq EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @tk, @iJson = @js, @iLyDo = @ly;
            UPDATE dbo.HT_RASOAT_QUYEN_DONG SET DaApDung = 1, LoApDung = (SELECT TRY_CAST(Lo AS UNIQUEIDENTIFIER) FROM @kq), LucApDung = GETDATE()
            WHERE DotId = @dot AND TaiKhoanId = @tk AND QuyetDinh = 'THUHOI' AND DaApDung = 0;
            SET @tong += @@ROWCOUNT; SET @nguoiAp += 1;
            FETCH NEXT FROM c INTO @tk;
        END
        CLOSE c; DEALLOCATE c;
        SELECT SoDong = @tong, SoNguoi = @nguoiAp FOR JSON PATH, WITHOUT_ARRAY_WRAPPER;
        RETURN;
    END

    IF @lenh = 'rsq-dong'
    BEGIN
        UPDATE dbo.HT_RASOAT_QUYEN_DOT SET TrangThai = 'DONG', NguoiDong = @nguoi, NgayDong = GETDATE() WHERE Id = @dot AND TrangThai = 'MO';
        IF @@ROWCOUNT = 0 THROW 52807, N'Đợt không tồn tại hoặc đã đóng.', 1;
        SELECT ChuaXacNhan = (SELECT COUNT(*) FROM dbo.HT_RASOAT_QUYEN_DONG WHERE DotId = @dot AND QuyetDinh IS NULL),
               ChoApDung = (SELECT COUNT(*) FROM dbo.HT_RASOAT_QUYEN_DONG WHERE DotId = @dot AND QuyetDinh = 'THUHOI' AND DaApDung = 0)
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER;
        RETURN;
    END

    ;THROW 52809, N'Lệnh không hợp lệ.', 1;
END
GO

CREATE OR ALTER FUNCTION dbo.fn_HT_CauHinhDonVi_DuocSua (@u nvarchar(256), @DonVi uniqueidentifier)
RETURNS bit
AS
BEGIN
    /* ceo tập đoàn, admin, hoặc CEO còn hiệu lực của đơn vị @DonVi */
    IF dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_LaQuanTriHeThong(@u) = 1 RETURN 1;
    IF EXISTS (SELECT 1 FROM dbo.HT_DONVI_LANHDAO l JOIN dbo.TAIKHOAN t ON t.Id = l.TaiKhoanId
               WHERE t.UserName = LTRIM(RTRIM(@u)) AND l.DonViId = @DonVi AND l.VaiTro = 'CEO' AND l.IsActived = 1
                 AND l.TuNgay <= CAST(GETDATE() AS date) AND (l.DenNgay IS NULL OR l.DenNgay >= CAST(GETDATE() AS date)))
        RETURN 1;
    RETURN 0;
END
GO

CREATE OR ALTER FUNCTION dbo.fn_QCV_CoThamQuyenGiaoViec (@TaiKhoanId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    /* 11/12/2026 khuya — người có thẩm quyền giao việc cho người khác (lãnh đạo, quản lý). Dùng ẩn/hiện menu «Giao việc». */
    DECLARE @u NVARCHAR(256) = (SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE Id = @TaiKhoanId AND ISNULL(IsDeleted, 0) = 0);
    IF @u IS NULL RETURN 0;
    IF dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_LaQuanTriHeThong(@u) = 1 RETURN 1;
    IF dbo.fn_QCV_LaBanGiamDoc(@u) = 1 RETURN 1;
    IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE NguoiQuanLyId = @TaiKhoanId AND Id <> @TaiKhoanId AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1) RETURN 1;
    IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY Q JOIN dbo.TAIKHOAN T ON T.Id = Q.TaiKhoanId AND ISNULL(T.IsDeleted, 0) = 0 AND T.IsActived = 1
               WHERE Q.NguoiQuanLyId = @TaiKhoanId AND Q.TaiKhoanId <> @TaiKhoanId AND ISNULL(Q.IsDeleted, 0) = 0) RETURN 1;
    RETURN 0;
END
GO

/* menu «Chốt việc định kỳ»: có thẩm quyền ở ít nhất một dự án đang thực hiện hoặc đã có kế hoạch (dự trù công việc) */
CREATE OR ALTER FUNCTION dbo.fn_QCV_ChotKy_CoMenu (@TaiKhoanId uniqueidentifier)
RETURNS bit
AS
BEGIN
    DECLARE @u nvarchar(256) = (SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE Id = @TaiKhoanId AND ISNULL(IsDeleted, 0) = 0);
    IF @u IS NULL RETURN 0;
    IF dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_LaQuanTriHeThong(@u) = 1 RETURN 1;
    IF EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d
               WHERE ISNULL(d.IsDeleted, 0) = 0
                 AND ((ISNULL(d.TrangThaiDuAnId, 0) <> 6 AND (d.ThoiGianKetThuc IS NULL OR d.ThoiGianKetThuc >= CAST(GETDATE() AS date)))
                      OR EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = d.Id))
                 AND dbo.fn_QCV_ChotKy_CoQuyen(d.Id, @u) = 1)
        RETURN 1;
    RETURN 0;
END
GO

CREATE OR ALTER FUNCTION dbo.fn_QCV_GiaoViecMoi_CoQuyen (@UserName nvarchar(256), @DuAnId uniqueidentifier, @NguoiId uniqueidentifier)
RETURNS bit
AS
BEGIN
    /* 12/12/2026: thẩm quyền giao việc (popup «Giao việc mới»). @NguoiId NULL = chỉ hỏi có thẩm quyền chung / theo dự án. */
    IF @UserName IS NULL RETURN 0;
    IF dbo.fn_HT_LaCeoDonVi(@UserName) = 1 OR dbo.fn_HT_LaQuanTriHeThong(@UserName) = 1 OR dbo.fn_QCV_LaBanGiamDoc(@UserName) = 1 RETURN 1;
    IF dbo.fn_HT_QuyenHieuLuc_Ma(@UserName, 'quanlycongvieccontroller') & 16 = 16 RETURN 1;
    IF @DuAnId IS NOT NULL AND dbo.fn_QCV_ChotKy_CoQuyen(@DuAnId, @UserName) = 1 RETURN 1;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @UserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL OR @NguoiId IS NULL OR @NguoiId = @me RETURN 0;
    /* cây cấp dưới (trực tiếp + uỷ quyền quản lý, đệ quy, chặn vòng lặp) — như sp_CheckIsLanhDaoCongViec */
    IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN t WHERE t.Id = @NguoiId AND t.NguoiQuanLyId = @me AND ISNULL(t.IsDeleted, 0) = 0)
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.TaiKhoanId = @NguoiId AND q.NguoiQuanLyId = @me AND ISNULL(q.IsDeleted, 0) = 0)
        RETURN 1;
    DECLARE @ok bit = 0;
    ;WITH CAY AS (
        SELECT t.Id, CAST('/' + CAST(t.Id AS varchar(36)) + '/' AS varchar(max)) DuongDi, 0 Cap
        FROM dbo.TAIKHOAN t WHERE t.NguoiQuanLyId = @me AND ISNULL(t.IsDeleted, 0) = 0
        UNION ALL
        SELECT q.TaiKhoanId, CAST('/' + CAST(q.TaiKhoanId AS varchar(36)) + '/' AS varchar(max)), 0
        FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.NguoiQuanLyId = @me AND ISNULL(q.IsDeleted, 0) = 0
        UNION ALL
        SELECT t2.Id, c.DuongDi + CAST(t2.Id AS varchar(36)) + '/', c.Cap + 1
        FROM dbo.TAIKHOAN t2 JOIN CAY c ON t2.NguoiQuanLyId = c.Id
        WHERE ISNULL(t2.IsDeleted, 0) = 0 AND c.Cap < 40 AND CHARINDEX('/' + CAST(t2.Id AS varchar(36)) + '/', c.DuongDi) = 0)
    SELECT @ok = CASE WHEN EXISTS (SELECT 1 FROM CAY WHERE Id = @NguoiId) THEN 1 ELSE 0 END;
    RETURN @ok;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_QCV_GiaoViecMoi
    @iUserName varchar(256), @iLenh varchar(20), @iCongViecId uniqueidentifier = NULL, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    /* 12/12/2026 popup «Giao việc mới» — lệnh: gvm-khoitao · gvm-nhansu · gvm-quyen · gvm-sau
       (mục kế hoạch dùng lệnh «kh», khả năng tiếp nhận dùng lệnh «khanang» sẵn có của sp_QCV_KHOILUONG) */
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 50420, N'Không xác định được tài khoản đăng nhập.', 1;
    DECLARE @tatCa bit = CASE WHEN dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 OR dbo.fn_HT_LaQuanTriHeThong(@iUserName) = 1 OR dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1
                                   OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'quanlycongvieccontroller') & 16 = 16 THEN 1 ELSE 0 END,
            @quanLy bit = dbo.fn_QCV_CoThamQuyenGiaoViec(@me),
            @da uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DuAnId') AS uniqueidentifier),
            @nguoi uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.NguoiId') AS uniqueidentifier);

    /* gvm-khoitao: có thẩm quyền không + danh sách dự án được giao việc (đang thực hiện) */
    IF @iLenh = 'gvm-khoitao'
    BEGIN
        DECLARE @ds TABLE (Id uniqueidentifier PRIMARY KEY, PhuTrach bit);
        INSERT @ds
        SELECT d.Id, dbo.fn_QCV_ChotKy_CoQuyen(d.Id, @iUserName)
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) <> 6;
        IF @tatCa = 0 AND @quanLy = 0 DELETE @ds WHERE PhuTrach = 0;
        SELECT CAST(@me AS varchar(36)) TaiKhoanId,
               CAST(CASE WHEN @tatCa = 1 OR @quanLy = 1 OR EXISTS (SELECT 1 FROM @ds) THEN 1 ELSE 0 END AS bit) CoQuyen,
               @tatCa TatCa, @quanLy QuanLy;
        SELECT CAST(d.Id AS varchar(36)) Id, d.MaDuAn, d.TenDuAn, x.PhuTrach
        FROM @ds x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id
        ORDER BY x.PhuTrach DESC, d.TenDuAn;
        RETURN;
    END

    /* gvm-nhansu {DuAnId}: người được giao (tài khoản đang hoạt động trong thẩm quyền), người được phân công dự án lên đầu */
    IF @iLenh = 'gvm-nhansu'
    BEGIN
        DECLARE @mo bit = CASE WHEN @tatCa = 1 OR (@da IS NOT NULL AND dbo.fn_QCV_ChotKy_CoQuyen(@da, @iUserName) = 1) THEN 1 ELSE 0 END;
        DECLARE @cay TABLE (Id uniqueidentifier PRIMARY KEY);
        IF @mo = 0
        BEGIN
            ;WITH CAY AS (
                SELECT t.Id, CAST('/' + CAST(t.Id AS varchar(36)) + '/' AS varchar(max)) DuongDi, 0 Cap
                FROM dbo.TAIKHOAN t WHERE t.NguoiQuanLyId = @me AND ISNULL(t.IsDeleted, 0) = 0
                UNION ALL
                SELECT q.TaiKhoanId, CAST('/' + CAST(q.TaiKhoanId AS varchar(36)) + '/' AS varchar(max)), 0
                FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.NguoiQuanLyId = @me AND ISNULL(q.IsDeleted, 0) = 0
                UNION ALL
                SELECT t2.Id, c.DuongDi + CAST(t2.Id AS varchar(36)) + '/', c.Cap + 1
                FROM dbo.TAIKHOAN t2 JOIN CAY c ON t2.NguoiQuanLyId = c.Id
                WHERE ISNULL(t2.IsDeleted, 0) = 0 AND c.Cap < 40 AND CHARINDEX('/' + CAST(t2.Id AS varchar(36)) + '/', c.DuongDi) = 0)
            INSERT @cay SELECT DISTINCT Id FROM CAY WHERE Id <> @me OPTION (MAXRECURSION 200);
        END
        SELECT CAST(t.Id AS varchar(36)) Id, t.Ten, t.UserName, t.AnhDaiDien, p.TenGoi PhongBan,
               CAST(CASE WHEN pc.Co = 1 OR d.NguoiChuTriId = t.Id THEN 1 ELSE 0 END AS bit) TrongDuAn
        FROM dbo.TAIKHOAN t
        LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = t.PhongBanId
        LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = @da
        OUTER APPLY (SELECT TOP 1 1 Co FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU x WHERE x.DuAnId = @da AND x.NhanSuId = t.Id AND ISNULL(x.IsDeleted, 0) = 0) pc
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.IsActived = 1 AND t.Id <> @me
          AND (@mo = 1 OR t.Id IN (SELECT Id FROM @cay))
        ORDER BY CASE WHEN pc.Co = 1 OR d.NguoiChuTriId = t.Id THEN 0 ELSE 1 END, t.Ten;
        RETURN;
    END

    /* gvm-quyen {DuAnId, NguoiId}: chặn trước khi gọi API thêm công việc */
    IF @iLenh = 'gvm-quyen'
    BEGIN
        IF @nguoi IS NULL THROW 50421, N'Chọn nhân sự thực hiện.', 1;
        IF @nguoi = @me THROW 50422, N'«Giao việc mới» dùng để giao cho người khác — việc của mình dùng «Đăng ký việc mới».', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @nguoi AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1) THROW 50423, N'Nhân sự thực hiện không còn hoạt động.', 1;
        IF dbo.fn_QCV_GiaoViecMoi_CoQuyen(@iUserName, @da, @nguoi) = 0
            THROW 50424, N'Bạn không có thẩm quyền giao việc cho người này (cần là lãnh đạo / quản lý của người được giao, hoặc chủ trì / quản lý chấm công dự án).', 1;
        SELECT CAST(1 AS bit) CoQuyen;
        RETURN;
    END

    /* gvm-sau: việc VỪA tạo qua API thêm công việc → gắn khối lượng kế hoạch + mức ưu tiên + xác nhận ngay
       @iDuLieu {DuAnId, NguoiId, TenCongViec, DmCongViecId, KhoiLuong, GioMoiDonVi, DonVi, MucUuTien} */
    IF @iLenh = 'gvm-sau'
    BEGIN
        DECLARE @ten nvarchar(1000) = JSON_VALUE(@iDuLieu, '$.TenCongViec'),
                @dm uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DmCongViecId') AS uniqueidentifier),
                @kl decimal(18,3) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.KhoiLuong') AS decimal(18,3)),
                @gio decimal(18,4) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.GioMoiDonVi') AS decimal(18,4)),
                @dv nvarchar(50) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.DonVi'))), N''),
                @uu tinyint = TRY_CAST(JSON_VALUE(@iDuLieu, '$.MucUuTien') AS tinyint);
        IF @iCongViecId IS NULL
            SELECT TOP 1 @iCongViecId = c.Id FROM dbo.DUAN_QUANLYCONGVIEC c
            WHERE c.NguoiTao = @iUserName AND c.NgayTao >= DATEADD(MINUTE, -10, GETDATE()) AND ISNULL(c.IsDeleted, 0) = 0
              AND c.TenCongViec = @ten AND c.NguoiThucHienId = @nguoi
              AND (c.DuAnId = @da OR (c.DuAnId IS NULL AND @da IS NULL))
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_KHOILUONG k WHERE k.CongViecId = c.Id)
            ORDER BY c.NgayTao DESC;
        IF @iCongViecId IS NULL THROW 50425, N'Đã lưu công việc nhưng không tìm thấy việc vừa tạo để gắn kế hoạch — mở việc ở «Giao việc» để kiểm tra.', 1;
        DECLARE @nth uniqueidentifier, @tt int, @xn bit, @nkt uniqueidentifier, @daCv uniqueidentifier;
        SELECT @nth = NguoiThucHienId, @tt = TrangThaiId, @xn = ISNULL(IsXacNhan, 0), @nkt = NguoiKiemTraId, @daCv = DuAnId
        FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
        IF @nth IS NULL THROW 50426, N'Không tìm thấy công việc.', 1;
        IF dbo.fn_QCV_GiaoViecMoi_CoQuyen(@iUserName, @daCv, @nth) = 0 THROW 50424, N'Bạn không có thẩm quyền giao việc cho người này.', 1;
        IF @kl IS NOT NULL AND @kl < 0 THROW 50403, N'Số lượng giao không được âm.', 1;
        IF @gio IS NOT NULL AND @gio < 0 THROW 50404, N'Đơn giá công không được âm.', 1;
        IF @dm IS NOT NULL SELECT @dv = ISNULL(@dv, d.DinhMuc) FROM dbo.DM_CONGVIEC d WHERE d.Id = @dm;
        BEGIN TRAN;
            IF @dm IS NOT NULL OR @kl IS NOT NULL
                MERGE dbo.DUAN_CONGVIEC_KHOILUONG t USING (SELECT @iCongViecId CongViecId) s ON t.CongViecId = s.CongViecId
                WHEN MATCHED THEN UPDATE SET DmCongViecId = @dm, DonVi = @dv, KhoiLuongKH = @kl, GioMoiDonVi = @gio, NgaySua = GETDATE(), NguoiSua = @iUserName
                WHEN NOT MATCHED THEN INSERT (CongViecId, DmCongViecId, DonVi, KhoiLuongKH, GioMoiDonVi, NguoiTao) VALUES (@iCongViecId, @dm, @dv, @kl, @gio, @iUserName);
            UPDATE dbo.DUAN_QUANLYCONGVIEC
               SET IsXacNhan = 1, NguoiKiemTraId = ISNULL(NULLIF(NguoiKiemTraId, '00000000-0000-0000-0000-000000000000'), @me),
                   TrangThaiId = CASE WHEN ISNULL(TrangThaiId, 0) <= 1 THEN 2 ELSE TrangThaiId END,
                   MucUuTien = CASE WHEN @uu BETWEEN 1 AND 3 THEN @uu ELSE MucUuTien END,
                   NgaySua = GETDATE(), NguoiSua = @iUserName
             WHERE Id = @iCongViecId;
            IF @xn = 0
                INSERT dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NguoiKiemTraId, NoiDung, CreatedBy, CreatedDate)
                SELECT NEWID(), c.Id, @tt, c.TrangThaiId, c.NguoiThucHienId, c.NguoiKiemTraId,
                       N'[XACNHAN] Xác nhận công việc (Giao việc mới) bởi ' + @iUserName + N'.', @me, GETDATE()
                FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.Id = @iCongViecId;
        COMMIT;
        SELECT CAST(c.Id AS varchar(36)) CongViecId, c.IsXacNhan, c.TrangThaiId, c.MucUuTien, k.KhoiLuongKH, k.GioMoiDonVi
        FROM dbo.DUAN_QUANLYCONGVIEC c LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = c.Id WHERE c.Id = @iCongViecId;
        RETURN;
    END;
    THROW 50400, N'Lệnh không hợp lệ.', 1;
END
GO

CREATE OR ALTER FUNCTION dbo.fn_DUAN_CHIPHI_MoiDuAn (@u NVARCHAR(100))
RETURNS BIT
AS
BEGIN
    /* 1 = thấy mọi dự án (theo quyền màn): ceo / admin, có Xem chức năng 'chiphiduan_moiduancontroller',
       hoặc chức năng đó chưa có / đã tắt (phân cấp không áp dụng). */
    DECLARE @t NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@u, N'')));
    IF @t = N'' RETURN 1;
    IF dbo.fn_HT_LaQuanTriHeThong(@t) = 1 OR dbo.fn_HT_LaCeo(@t) = 1 RETURN 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'chiphiduan_moiduancontroller' AND IsActived = 1) RETURN 1;
    RETURN CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(@t, 'chiphiduan_moiduancontroller') & 1 = 1 THEN 1 ELSE 0 END;
END
GO

CREATE OR ALTER FUNCTION dbo.fn_DUAN_CHIPHI_CuaToi (@u NVARCHAR(100), @DuAnId UNIQUEIDENTIFIER)
RETURNS TINYINT
AS
BEGIN
    /* 0 không · 1 xem · 2 xem + lập / sửa — riêng phần «dự án của tôi» (không tính quyền màn). ceo / admin = 2. */
    IF @DuAnId IS NULL OR @DuAnId = '00000000-0000-0000-0000-000000000000' OR LTRIM(RTRIM(ISNULL(@u, N''))) = N'' RETURN 0;
    IF dbo.fn_HT_LaQuanTriHeThong(@u) = 1 OR dbo.fn_HT_LaCeo(@u) = 1 RETURN 2;
    RETURN ISNULL((SELECT MAX(Muc) FROM dbo.fn_DUAN_CHIPHI_DsCuaToi(@u) WHERE DuAnId = @DuAnId), 0);
END
GO

CREATE OR ALTER FUNCTION dbo.fn_DUAN_ChuTri_Ma (@u NVARCHAR(100))
RETURNS INT
AS
BEGIN
    /* Thao tác người chủ trì được thêm trên dự án mình chủ trì (bit 1 Xem · 2 Thêm · 4 Sửa · 8 Xoá · 16 Duyệt · 32 Thống kê) — do admin cấp. */
    IF dbo.fn_HT_LaQuanTriHeThong(@u) = 1 RETURN 63;   -- admin toàn quyền hệ thống
    IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'duan_chutricontroller' AND IsActived = 1) RETURN 63;
    RETURN ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(LTRIM(RTRIM(ISNULL(@u, N''))), 'duan_chutricontroller'), 0);
END
GO

/* CỔNG JSON (1 cột Json). @iNguoi = tài khoản đăng nhập; trống = trang quét mã của người lao động (chỉ lệnh cong-*).
   QUẢN LÝ:  tq (các dự án của tôi + số chờ duyệt / trả lại / đang làm / tin mới) · ds (danh sách người lao động 1 dự án)
             ls (dòng thời gian 1 người) · tim (tìm hồ sơ để bổ sung) · them · nghi · nhanlai · tn-ds · tn-gui
   CÔNG KHAI (Token thẻ QR cá nhân hoặc ThietBi điện thoại đã khoá): cong-xem · cong-gui */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_LAODONG
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL,
    @iIP    VARCHAR(64) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @kq NVARCHAR(MAX), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    DECLARE @NsId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
    DECLARE @DkId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DangKyId'));
    DECLARE @Rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';
    SET @iIP = LEFT(@iIP, 64);

    /* =============================== CÔNG KHAI: người lao động xem / gửi ý kiến =============================== */
    IF @iLenh LIKE 'cong-%'
    BEGIN
        DECLARE @tok VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Token'), '')))), @TheId UNIQUEIDENTIFIER, @NsQ UNIQUEIDENTIFIER, @DkQ UNIQUEIDENTIFIER, @DaQ UNIQUEIDENTIFIER;
        IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
            SELECT @TheId = Id, @NsQ = NhanSuId, @DaQ = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'CANHAN';
        IF @TheId IS NULL
        BEGIN
            SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.ThietBi'), ''))));
            IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
                SELECT @TheId = Id, @NsQ = NhanSuId, @DkQ = CASE WHEN NhanSuId IS NULL THEN DangKyId END, @DaQ = DuAnId
                FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'THIETBI';
        END
        -- thẻ điện thoại chung nhiều dự án (DuAnId trống): lấy dự án đang quét (mã điểm) hoặc dự án gần nhất đang làm
        DECLARE @DiemTok VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Diem'), ''))));
        IF @TheId IS NOT NULL AND LEN(@DiemTok) = 40 AND @DiemTok NOT LIKE '%[^0-9a-f]%'
            SELECT @DaQ = ISNULL((SELECT TOP 1 DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @DiemTok AND TrangThai = 1 AND Loai = 'DIEM'), @DaQ);
        IF @TheId IS NOT NULL AND @DaQ IS NULL AND @NsQ IS NOT NULL
            SELECT TOP 1 @DaQ = DuAnId FROM dbo.CL_CHAMNHANH_NGAY WHERE NhanSuId = @NsQ ORDER BY Ngay DESC;
        IF @TheId IS NULL OR @DaQ IS NULL OR (@NsQ IS NULL AND @DkQ IS NULL)
            THROW 51601, N'Chưa xác định được người lao động (thẻ QR đã thu hồi hoặc điện thoại chưa kích hoạt).', 1;

        IF @iLenh = 'cong-gui'
        BEGIN
            DECLARE @NdL NVARCHAR(1000) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.NoiDung'), N''), 1000)));
            IF LEN(@NdL) < 2 THROW 51602, N'Nhập nội dung ý kiến.', 1;
            IF (SELECT COUNT(*) FROM dbo.CL_DUAN_TINNHAN WHERE Chieu = 'LD' AND DuAnId = @DaQ AND ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@NsQ IS NULL AND DangKyId = @DkQ))
                  AND ThoiGian > DATEADD(HOUR, -1, GETDATE())) >= 10
                THROW 51603, N'Bạn đã gửi nhiều ý kiến trong 1 giờ qua. Vui lòng chờ người quản lý trả lời.', 1;
            DECLARE @TenL NVARCHAR(200) = COALESCE((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsQ), (SELECT HoTen FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkQ), N'Người lao động');
            INSERT dbo.CL_DUAN_TINNHAN (DuAnId, NhanSuId, DangKyId, Chieu, NoiDung, NguoiGui, IP) VALUES (@DaQ, @NsQ, @DkQ, 'LD', @NdL, @TenL, @iIP);
            -- báo người quản lý dự án: chủ trì + người được CEO phân công quản lý chấm công dự án (có tài khoản); không ai thì ceo
            BEGIN TRY
                DECLARE @Den TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
                INSERT @Den SELECT DISTINCT d.NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DaQ AND d.NguoiChuTriId IS NOT NULL;
                INSERT @Den SELECT DISTINCT a.Id FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
                WHERE q.TrangThai = 1 AND q.DuAnId = @DaQ AND NOT EXISTS (SELECT 1 FROM @Den x WHERE x.UserId = a.Id);
                IF NOT EXISTS (SELECT 1 FROM @Den) INSERT @Den SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0;
                DECLARE @MaL NVARCHAR(100) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DaQ);
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                SELECT NEWID(), @Rong, UserId, 'NHAC', LEFT(N'Ý kiến người lao động · ' + @TenL + N' · ' + ISNULL(@MaL, N''), 300),
                       (SELECT Nd = LEFT(@NdL, 500), Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                       N'/PhanCongDuAn/Index?ld=' + LOWER(CAST(@DaQ AS VARCHAR(36))), 'info', 0, 0, GETDATE(), N'laodong', GETDATE() FROM @Den;
            END TRY BEGIN CATCH END CATCH   -- lỗi thông báo không chặn việc gửi ý kiến
        END
        -- tin nhắn riêng của người quản lý gửi mình → đã xem
        UPDATE dbo.CL_DUAN_TINNHAN SET DaXem = 1, NgayXem = GETDATE()
        WHERE Chieu = 'QL' AND DaXem = 0 AND DuAnId = @DaQ AND ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@NsQ IS NULL AND DangKyId = @DkQ));
        SET @kq = (SELECT TOP 50 t.Id, t.Chieu, t.NoiDung, CASE WHEN t.Chieu = 'QL' THEN t.NguoiGui END AS NguoiGui, CONVERT(VARCHAR(16), t.ThoiGian, 120) AS ThoiGian,
                          CASE WHEN t.NhanSuId IS NULL AND t.DangKyId IS NULL THEN 1 ELSE 0 END AS CaDuAn, CAST(t.DaXem AS INT) AS DaXem
                   FROM dbo.CL_DUAN_TINNHAN t
                   WHERE t.DuAnId = @DaQ AND ((@NsQ IS NOT NULL AND t.NhanSuId = @NsQ) OR (@NsQ IS NULL AND t.DangKyId = @DkQ)
                                              OR (t.Chieu = 'QL' AND t.NhanSuId IS NULL AND t.DangKyId IS NULL))
                   ORDER BY t.ThoiGian DESC FOR JSON PATH);
        SELECT (SELECT d.MaDuAn, d.TenDuAn, JSON_QUERY(ISNULL(@kq, N'[]')) AS Tin FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DaQ FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* =============================== NGƯỜI QUẢN LÝ (đăng nhập) =============================== */
    IF @u IS NULL THROW 51610, N'Vui lòng đăng nhập.', 1;
    DECLARE @TkId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @LaCeo BIT = CASE WHEN LOWER(@u) = N'ceo' OR dbo.fn_HT_LaQuanTriHeThong(@u) = 1 THEN 1 ELSE 0 END;

    /* ---------- TỔNG QUAN các dự án của tôi ---------- */
    IF @iLenh = 'tq'
    BEGIN
        DECLARE @Da TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Q TINYINT, Vai VARCHAR(10));
        INSERT @Da (Id, Q, Vai)
        SELECT d.Id, dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) | CASE WHEN d.NguoiChuTriId = @TkId THEN 3 ELSE 0 END,
               CASE WHEN d.NguoiChuTriId = @TkId THEN 'CHUTRI' WHEN @LaCeo = 1 THEN 'CEO' ELSE 'CHAMCONG' END
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND (d.NguoiChuTriId = @TkId OR @LaCeo = 1 OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId WHERE a.Id = @TkId AND q.TrangThai = 1 AND (q.DuAnId IS NULL OR q.DuAnId = d.Id)))
          AND (EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = d.Id AND ISNULL(n.IsDeleted, 0) = 0)
               OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN n WHERE n.DuAnId = d.Id AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.DenNgay, '9999-12-31') >= @HomNay)
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id)
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE t WHERE t.DuAnId = d.Id AND t.Loai = 'DIEM' AND t.TrangThai = 1)
               OR d.NguoiChuTriId = @TkId);
        DELETE @Da WHERE Q = 0 AND Vai = 'CHAMCONG';
        -- 08/12 GỘP: thêm dự án mình PHỐI HỢP (Tester / Code PH / Test PH) nếu chưa có trong danh sách (DUAN_QUANLYDUAN_VAITRO)
        INSERT @Da (Id, Q, Vai)
        SELECT DISTINCT d.Id, dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) | CASE WHEN d.NguoiChuTriId = @TkId THEN 3 ELSE 0 END, 'PHOIHOP'
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_VAITRO v WHERE v.DuAnId = d.Id AND v.TaiKhoanId = @TkId)
          AND NOT EXISTS (SELECT 1 FROM @Da x WHERE x.Id = d.Id);
        SET @kq = (SELECT CAST(d.Id AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, x.Q AS Quyen, x.Vai AS Vai,
                          (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS ChoDuyet,
                          (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 3) AS TraLai,
                          (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) AS DangLam,
                          (SELECT COUNT(DISTINCT ISNULL(CAST(g.NhanSuId AS VARCHAR(36)), CAST(g.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.Ngay = @HomNay) AS ChamHomNay,
                          (SELECT COUNT(*) FROM dbo.CL_DUAN_TINNHAN t WHERE t.DuAnId = d.Id AND t.Chieu = 'LD' AND t.DaXem = 0) AS TinMoi,
                          CONVERT(VARCHAR(16), (SELECT MAX(k.NgayTao) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id), 120) AS DangKyGanNhat
                   FROM @Da x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id
                   ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai IN (0, 3))
                                   OR EXISTS (SELECT 1 FROM dbo.CL_DUAN_TINNHAN t WHERE t.DuAnId = d.Id AND t.Chieu = 'LD' AND t.DaXem = 0) THEN 0 ELSE 1 END, d.MaDuAn
                   FOR JSON PATH);
        -- dòng mới nhất mọi dự án (đăng ký / duyệt / trả lại / từ chối / thêm / cho nghỉ / ý kiến) — 30 ngày
        DECLARE @Moi NVARCHAR(MAX) = (
            SELECT TOP 40 e.Loai, e.HoTen, e.NoiDung, e.Nguoi, CONVERT(VARCHAR(16), e.ThoiGian, 120) AS ThoiGian, CAST(e.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn
            FROM (
                SELECT k.DuAnId, 'DANGKY' AS Loai, k.HoTen, CAST(NULL AS NVARCHAR(500)) AS NoiDung, CAST(NULL AS NVARCHAR(200)) AS Nguoi, k.NgayTao AS ThoiGian FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @Da x ON x.Id = k.DuAnId WHERE k.NgayTao > DATEADD(DAY, -30, GETDATE())
                UNION ALL
                SELECT k.DuAnId, CASE k.TrangThai WHEN 1 THEN 'DUYET' WHEN 3 THEN 'TRALAI' WHEN 9 THEN 'TUCHOI' END, k.HoTen, k.LyDo, dbo.fn_CL_CHAMNHANH_TenNguoi(k.NguoiDuyet), k.NgayDuyet
                FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @Da x ON x.Id = k.DuAnId WHERE k.NgayDuyet > DATEADD(DAY, -30, GETDATE()) AND k.TrangThai IN (1, 3, 9)
                UNION ALL
                SELECT l.DuAnId, l.Loai, t.HoTen, l.NoiDung, l.Nguoi, l.ThoiGian FROM dbo.CL_DUAN_LAODONG_LS l JOIN @Da x ON x.Id = l.DuAnId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId WHERE l.ThoiGian > DATEADD(DAY, -30, GETDATE())
                UNION ALL
                SELECT m.DuAnId, 'YKIEN', m.NguoiGui, LEFT(m.NoiDung, 200), NULL, m.ThoiGian FROM dbo.CL_DUAN_TINNHAN m JOIN @Da x ON x.Id = m.DuAnId WHERE m.Chieu = 'LD' AND m.ThoiGian > DATEADD(DAY, -30, GETDATE())
            ) e JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = e.DuAnId
            ORDER BY e.ThoiGian DESC FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn, JSON_QUERY(ISNULL(@Moi, N'[]')) AS MoiNhat FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId) THROW 51611, N'Chọn dự án.', 1;
    DECLARE @Q TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) | CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND NguoiChuTriId = @TkId) THEN 3 ELSE 0 END;
    IF @Q = 0 THROW 51612, N'Bạn chưa được phân công quản lý người lao động của dự án này (chủ trì dự án hoặc CEO phân công ở tab Chấm công).', 1;
    IF (@Q & 2) = 0 AND @iLenh IN ('them', 'nghi', 'nhanlai', 'tn-gui')
        THROW 51613, N'Bạn chỉ có quyền xem người lao động của dự án này.', 1;

    /* ---------- DANH SÁCH NGƯỜI LAO ĐỘNG (mọi trạng thái) ---------- */
    IF @iLenh = 'ds'
    BEGIN
        CREATE TABLE #r (Kieu CHAR(2), NhanSuId UNIQUEIDENTIFIER NULL, DangKyId UNIQUEIDENTIFIER NULL, TrangThai VARCHAR(10), NgayVao DATETIME NULL, DenNgay DATE NULL, VaiTro NVARCHAR(200) NULL, ToId UNIQUEIDENTIFIER NULL);
        INSERT #r (Kieu, NhanSuId, TrangThai, VaiTro, ToId)
        SELECT 'NS', nl.NhanSuId, 'DANGLAM', nl.VaiTro, TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl;
        -- sắp vào (đợt làm việc bắt đầu sau hôm nay)
        INSERT #r (Kieu, NhanSuId, TrangThai, NgayVao, DenNgay, VaiTro)
        SELECT 'NS', n.NhanSuId, 'SAPVAO', MIN(n.TuNgay), MAX(n.DenNgay), MAX(n.VaiTro) FROM dbo.HR_NHANSU_DUAN n
        WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND n.TuNgay > @HomNay AND NOT EXISTS (SELECT 1 FROM #r r WHERE r.NhanSuId = n.NhanSuId) GROUP BY n.NhanSuId;
        -- đã nghỉ / hết đợt trong 365 ngày
        INSERT #r (Kieu, NhanSuId, TrangThai)
        SELECT DISTINCT 'NS', x.NhanSuId, 'DANGHI' FROM (
            SELECT n.NhanSuId FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 1 AND n.NhanSuId IS NOT NULL AND ISNULL(n.NgayXoa, n.NgaySua) > DATEADD(DAY, -365, GETDATE())
            UNION SELECT n.NhanSuId FROM dbo.HR_NHANSU_DUAN n WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND n.DenNgay < @HomNay AND n.DenNgay > DATEADD(DAY, -365, @HomNay)
        ) x JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
        WHERE NOT EXISTS (SELECT 1 FROM #r r WHERE r.NhanSuId = x.NhanSuId);
        -- vừa CHO NGHỈ (làm đến hết hôm nay): hiện ngay là «Đã nghỉ» dù đợt còn hiệu lực trong ngày
        UPDATE r SET TrangThai = 'DANGHI' FROM #r r
        WHERE r.TrangThai <> 'DANGHI' AND 'NGHI' = (SELECT TOP 1 l.Loai FROM dbo.CL_DUAN_LAODONG_LS l WHERE l.DuAnId = @DuAnId AND l.NhanSuId = r.NhanSuId AND l.Loai IN ('THEM', 'NGHI', 'NHANLAI') ORDER BY l.ThoiGian DESC, l.Id DESC);
        -- đăng ký chưa thành hồ sơ: chờ duyệt / trả lại sửa / từ chối (90 ngày)
        INSERT #r (Kieu, DangKyId, TrangThai, NgayVao)
        SELECT 'DK', k.Id, CASE k.TrangThai WHEN 0 THEN 'CHO' WHEN 3 THEN 'TRALAI' ELSE 'TUCHOI' END, k.NgayTao
        FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND (k.TrangThai IN (0, 3) OR (k.TrangThai = 9 AND k.NgayDuyet > DATEADD(DAY, -90, GETDATE())));

        SET @kq = (
            SELECT r.Kieu, CAST(r.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(ISNULL(r.DangKyId, dk.Id) AS VARCHAR(36)) AS DangKyId, r.TrangThai,
                   ISNULL(t.HoTen, k0.HoTen) AS HoTen, t.MaNhanSu AS MaNV, ISNULL(t.SoDienThoai, k0.SDT) AS SDT,
                   CASE WHEN r.Kieu = 'NS' THEN dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) END AS Khoi, r.VaiTro,
                   ISNULL(pb.TenGoi, pt.HoTen) AS ToTen,
                   CONVERT(VARCHAR(16), COALESCE(r.NgayVao, nc.NgayTao, CAST(hd.TuNgay AS DATETIME)), 120) AS NgayVao,
                   CONVERT(VARCHAR(10), ISNULL(r.DenNgay, hd.DenNgay), 120) AS DenNgay,
                   CONVERT(VARCHAR(16), ISNULL(k0.NgayTao, dk.NgayTao), 120) AS NgayDangKy,
                   CONVERT(VARCHAR(16), ISNULL(k0.NgayDuyet, dk.NgayDuyet), 120) AS NgayDuyet,
                   dbo.fn_CL_CHAMNHANH_TenNguoi(ISNULL(k0.NguoiDuyet, dk.NguoiDuyet)) AS NguoiDuyet, ISNULL(k0.LyDo, ls.NoiDung) AS LyDo,
                   ls.Loai AS SuKien, CONVERT(VARCHAR(16), ls.ThoiGian, 120) AS SuKienLuc, ls.Nguoi AS SuKienNguoi,
                   CONVERT(VARCHAR(10), g.NgayCuoi, 120) AS NgayCuoi, ISNULL(g.So30, 0) AS SoNgay30,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.TrangThai = 1 AND x.Loai IN ('CANHAN', 'THIETBI')
                                     AND ((r.NhanSuId IS NOT NULL AND x.NhanSuId = r.NhanSuId) OR (r.DangKyId IS NOT NULL AND x.DangKyId = r.DangKyId))) THEN 1 ELSE 0 END AS CoThe,
                   (SELECT COUNT(*) FROM dbo.CL_DUAN_TINNHAN m WHERE m.DuAnId = @DuAnId AND m.Chieu = 'LD' AND m.DaXem = 0
                      AND ((r.NhanSuId IS NOT NULL AND m.NhanSuId = r.NhanSuId) OR (r.DangKyId IS NOT NULL AND m.DangKyId = r.DangKyId))) AS TinMoi
            FROM #r r
            LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = r.NhanSuId
            LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k0 ON k0.Id = r.DangKyId
            LEFT JOIN dbo.THONGTINNHANSU pt ON pt.Id = k0.ToTruongId
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = r.ToId
            OUTER APPLY (SELECT TOP 1 * FROM dbo.CL_CHAMNHANH_DANGKY k WHERE r.NhanSuId IS NOT NULL AND k.NhanSuId = r.NhanSuId AND k.DuAnId = @DuAnId ORDER BY k.NgayTao DESC) dk
            OUTER APPLY (SELECT TOP 1 n.NgayTao FROM dbo.NHANSUCHINHLY n WHERE r.NhanSuId IS NOT NULL AND n.NhanSuId = r.NhanSuId AND n.DuAnId = @DuAnId ORDER BY ISNULL(n.IsDeleted, 0), n.NgayTao) nc
            OUTER APPLY (SELECT TOP 1 n.TuNgay, n.DenNgay FROM dbo.HR_NHANSU_DUAN n WHERE r.NhanSuId IS NOT NULL AND n.NhanSuId = r.NhanSuId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 ORDER BY n.TuNgay DESC) hd
            OUTER APPLY (SELECT TOP 1 l.Loai, l.ThoiGian, l.Nguoi, l.NoiDung FROM dbo.CL_DUAN_LAODONG_LS l WHERE r.NhanSuId IS NOT NULL AND l.NhanSuId = r.NhanSuId AND l.DuAnId = @DuAnId ORDER BY l.ThoiGian DESC) ls
            OUTER APPLY (SELECT MAX(x.Ngay) AS NgayCuoi, SUM(CASE WHEN x.Ngay > DATEADD(DAY, -30, @HomNay) THEN 1 ELSE 0 END) AS So30 FROM dbo.CL_CHAMNHANH_NGAY x
                         WHERE x.DuAnId = @DuAnId AND ((r.NhanSuId IS NOT NULL AND x.NhanSuId = r.NhanSuId) OR (r.DangKyId IS NOT NULL AND x.DangKyId = r.DangKyId))) g
            ORDER BY CASE r.TrangThai WHEN 'CHO' THEN 0 WHEN 'TRALAI' THEN 1 WHEN 'DANGLAM' THEN 2 WHEN 'SAPVAO' THEN 3 WHEN 'DANGHI' THEN 4 ELSE 5 END,
                     ISNULL(k0.NgayTao, '19000101') DESC, ISNULL(t.HoTen, k0.HoTen)
            FOR JSON PATH);
        SELECT (SELECT d.MaDuAn, d.TenDuAn, @Q AS Quyen, JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                       (SELECT COUNT(*) FROM dbo.CL_DUAN_TINNHAN m WHERE m.DuAnId = @DuAnId AND m.Chieu = 'LD' AND m.DaXem = 0) AS TinMoi,
                       (SELECT TOP 1 Token FROM dbo.CL_CHAMNHANH_THE WHERE DuAnId = @DuAnId AND Loai = 'DIEM' AND TrangThai = 1 ORDER BY NgayCap DESC) AS MaDiem
                FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- DÒNG THỜI GIAN 1 người (hồ sơ hoặc đăng ký) ---------- */
    IF @iLenh = 'ls'
    BEGIN
        IF @NsId IS NULL AND @DkId IS NULL THROW 51614, N'Chọn người lao động.', 1;
        DECLARE @Dks TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @Dks SELECT Id FROM dbo.CL_CHAMNHANH_DANGKY WHERE DuAnId = @DuAnId AND ((@DkId IS NOT NULL AND Id = @DkId) OR (@NsId IS NOT NULL AND NhanSuId = @NsId));
        IF @NsId IS NULL SELECT @NsId = NhanSuId FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId;
        SET @kq = (
            SELECT e.Loai, e.NoiDung, e.Nguoi, CONVERT(VARCHAR(16), e.ThoiGian, 120) AS ThoiGian FROM (
                SELECT 'DANGKY' AS Loai, N'Tự đăng ký tham gia qua mã QR' + ISNULL(N' · SĐT ' + k.SDT, N'') + ISNULL(N' · tổ trưởng ' + tt.HoTen, N'') AS NoiDung, CAST(NULL AS NVARCHAR(200)) AS Nguoi, k.NgayTao AS ThoiGian
                FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @Dks x ON x.Id = k.Id LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
                UNION ALL
                SELECT CASE k.TrangThai WHEN 1 THEN 'DUYET' WHEN 3 THEN 'TRALAI' WHEN 9 THEN 'TUCHOI' END,
                       CASE k.TrangThai WHEN 1 THEN N'Duyệt — tạo hồ sơ, vào danh sách làm việc' WHEN 3 THEN N'Trả lại để sửa: ' + ISNULL(k.LyDo, N'') ELSE N'Không cho tham gia: ' + ISNULL(k.LyDo, N'') END,
                       dbo.fn_CL_CHAMNHANH_TenNguoi(k.NguoiDuyet), k.NgayDuyet
                FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @Dks x ON x.Id = k.Id WHERE k.NgayDuyet IS NOT NULL AND k.TrangThai IN (1, 3, 9)
                UNION ALL
                SELECT 'THEM', N'Vào danh sách nhân lực dự án', n.NguoiTao, n.NgayTao FROM dbo.NHANSUCHINHLY n WHERE @NsId IS NOT NULL AND n.NhanSuId = @NsId AND n.DuAnId = @DuAnId
                UNION ALL
                SELECT 'DOT', N'Đợt làm việc ' + CONVERT(VARCHAR(10), n.TuNgay, 103) + N' → ' + ISNULL(CONVERT(VARCHAR(10), n.DenNgay, 103), N'…') + ISNULL(N' · ' + n.VaiTro, N''), n.NguoiTao, ISNULL(CAST(n.TuNgay AS DATETIME), n.NgayTao)
                FROM dbo.HR_NHANSU_DUAN n WHERE @NsId IS NOT NULL AND n.NhanSuId = @NsId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0
                UNION ALL
                SELECT 'THE', CASE x.Loai WHEN 'CANHAN' THEN N'Cấp thẻ QR cá nhân' ELSE N'Kích hoạt điện thoại chấm công' END, x.NguoiCap, x.NgayCap
                FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai IN ('CANHAN', 'THIETBI') AND (x.DuAnId = @DuAnId OR x.DuAnId IS NULL)
                  AND ((@NsId IS NOT NULL AND x.NhanSuId = @NsId) OR x.DangKyId IN (SELECT Id FROM @Dks))
                UNION ALL
                SELECT 'THUHOI', N'Thu hồi ' + CASE x.Loai WHEN 'CANHAN' THEN N'thẻ QR' ELSE N'điện thoại' END + ISNULL(N': ' + x.LyDoThuHoi, N''), x.NguoiThuHoi, x.NgayThuHoi
                FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai IN ('CANHAN', 'THIETBI') AND x.NgayThuHoi IS NOT NULL AND (x.DuAnId = @DuAnId OR x.DuAnId IS NULL)
                  AND ((@NsId IS NOT NULL AND x.NhanSuId = @NsId) OR x.DangKyId IN (SELECT Id FROM @Dks))
                UNION ALL
                SELECT 'CHAM', N'Ngày công đầu tiên ' + CONVERT(VARCHAR(10), MIN(g.Ngay), 103) + N' · tổng ' + CAST(COUNT(*) AS NVARCHAR(10)) + N' ngày', NULL, CAST(MIN(g.Ngay) AS DATETIME)
                FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = @DuAnId AND ((@NsId IS NOT NULL AND g.NhanSuId = @NsId) OR g.DangKyId IN (SELECT Id FROM @Dks)) HAVING COUNT(*) > 0
                UNION ALL
                SELECT 'CHAM', N'Ngày công gần nhất ' + CONVERT(VARCHAR(10), MAX(g.Ngay), 103), NULL, DATEADD(HOUR, 23, CAST(MAX(g.Ngay) AS DATETIME))
                FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = @DuAnId AND ((@NsId IS NOT NULL AND g.NhanSuId = @NsId) OR g.DangKyId IN (SELECT Id FROM @Dks)) HAVING COUNT(*) > 1
                UNION ALL
                SELECT l.Loai, l.NoiDung, l.Nguoi, l.ThoiGian FROM dbo.CL_DUAN_LAODONG_LS l WHERE l.DuAnId = @DuAnId AND ((@NsId IS NOT NULL AND l.NhanSuId = @NsId) OR l.DangKyId IN (SELECT Id FROM @Dks))
                UNION ALL
                SELECT CASE m.Chieu WHEN 'LD' THEN 'YKIEN' ELSE 'TINQL' END, m.NoiDung, m.NguoiGui, m.ThoiGian FROM dbo.CL_DUAN_TINNHAN m
                WHERE m.DuAnId = @DuAnId AND ((@NsId IS NOT NULL AND m.NhanSuId = @NsId) OR m.DangKyId IN (SELECT Id FROM @Dks))
            ) e WHERE e.ThoiGian IS NOT NULL ORDER BY e.ThoiGian DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- TÌM HỒ SƠ để bổ sung (chưa đang làm trong dự án) ---------- */
    IF @iLenh = 'tim'
    BEGIN
        DECLARE @Tu NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Tu'), N'')));
        IF LEN(@Tu) < 2 BEGIN SELECT N'[]' AS Json; RETURN; END
        SET @kq = (SELECT TOP 30 CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu AS MaNV, t.SoDienThoai AS SDT, dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) AS Khoi, pb.TenGoi AS PhongBan /* 09/12 THANHPHAN: hồ sơ đã có tài khoản */, CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.NhanSuId = t.Id AND ISNULL(a.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS BIT) AS CoTK
                   FROM dbo.THONGTINNHANSU t LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
                   WHERE ISNULL(t.IsDeleted, 0) = 0
                     AND (t.HoTen LIKE (N'%' + @Tu + N'%') COLLATE Latin1_General_CI_AI OR t.MaNhanSu LIKE (@Tu + N'%') COLLATE Latin1_General_CI_AI OR dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) LIKE N'%' + ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(@Tu), N'#') + N'%')
                     AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl WHERE nl.NhanSuId = t.Id)
                   ORDER BY t.HoTen FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- BỔ SUNG người lao động vào dự án ----------
       thời vụ / CTV → NHANSUCHINHLY (nhân lực chỉnh lý: điểm danh, sổ SHSL); nhân viên chính thức → đợt làm việc HR_NHANSU_DUAN (từ ngày, vai trò) */
    IF @iLenh = 'them'
    BEGIN
        DECLARE @Ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @Ds SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, [value]) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, [value]) IS NOT NULL;
        IF @NsId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @Ds WHERE Id = @NsId) INSERT @Ds VALUES (@NsId);
        DELETE d FROM @Ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = d.Id AND ISNULL(t.IsDeleted, 0) = 0)
                              OR EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl WHERE nl.NhanSuId = d.Id);
        IF NOT EXISTS (SELECT 1 FROM @Ds) THROW 51615, N'Không có người mới để bổ sung (đã có trong dự án hoặc hồ sơ không hợp lệ).', 1;
        DECLARE @ToId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ToId'));
        DECLARE @TuNgay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @HomNay), @DenNgayT DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay'));
        DECLARE @VaiTro NVARCHAR(200) = NULLIF(LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.VaiTro'), N''), 200))), N'');
        IF @DenNgayT IS NOT NULL AND @DenNgayT < @TuNgay THROW 51616, N'Đến ngày phải sau từ ngày.', 1;
        IF @ToId IS NULL SELECT TOP 1 @ToId = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC;
        BEGIN TRAN;
        -- chính thức: đợt làm việc
        INSERT dbo.HR_NHANSU_DUAN (Id, NhanSuId, DuAnId, TuNgay, DenNgay, GhiChu, NguoiTao, NgayTao, IsDeleted, VaiTro)
        SELECT NEWID(), d.Id, @DuAnId, @TuNgay, @DenNgayT, N'Bổ sung từ Phân công dự án', LEFT(@u, 50), GETDATE(), 0, @VaiTro
        FROM @Ds d JOIN dbo.THONGTINNHANSU t ON t.Id = d.Id WHERE dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) = 'CHINHTHUC';
        -- thời vụ / CTV: khôi phục dòng cũ đã xoá, chưa có thì thêm
        UPDATE n SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50), PhongBanId = ISNULL(n.PhongBanId, @ToId)
        FROM dbo.NHANSUCHINHLY n JOIN @Ds d ON d.Id = n.NhanSuId JOIN dbo.THONGTINNHANSU t ON t.Id = d.Id
        WHERE n.DuAnId = @DuAnId AND dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) <> 'CHINHTHUC'
          AND n.Id = (SELECT TOP 1 z.Id FROM dbo.NHANSUCHINHLY z WHERE z.DuAnId = @DuAnId AND z.NhanSuId = d.Id ORDER BY z.NgayTao DESC);
        INSERT dbo.NHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        SELECT NEWID(), @DuAnId, @ToId, d.Id, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50), 0
        FROM @Ds d JOIN dbo.THONGTINNHANSU t ON t.Id = d.Id
        WHERE dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) <> 'CHINHTHUC' AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = d.Id);
        INSERT dbo.CL_DUAN_LAODONG_LS (DuAnId, NhanSuId, Loai, NoiDung, Nguoi)
        SELECT @DuAnId, d.Id, 'THEM', N'Người quản lý bổ sung vào dự án' + CASE WHEN dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) = 'CHINHTHUC' THEN N' (đợt từ ' + CONVERT(VARCHAR(10), @TuNgay, 103) + ISNULL(N' đến ' + CONVERT(VARCHAR(10), @DenNgayT, 103), N'') + N')' ELSE N'' END + ISNULL(N' · ' + @VaiTro, N''), @u
        FROM @Ds d JOIN dbo.THONGTINNHANSU t ON t.Id = d.Id;
        COMMIT;
        SELECT (SELECT (SELECT COUNT(*) FROM @Ds) AS SoNguoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- CHO NGHỈ (không cho làm nữa) — giữ toàn bộ lịch sử công; thu hồi thẻ QR / điện thoại của dự án ---------- */
    IF @iLenh = 'nghi'
    BEGIN
        IF @NsId IS NULL THROW 51614, N'Chọn người lao động.', 1;
        DECLARE @LyDo NVARCHAR(300) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 300)));
        IF LEN(@LyDo) < 3 THROW 51617, N'Nhập lý do cho nghỉ.', 1;
        DECLARE @LamDen DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.LamDen')), @HomNay);
        IF @LamDen > @HomNay OR @LamDen < DATEADD(DAY, -31, @HomNay) THROW 51618, N'«Làm đến hết ngày» phải trong 31 ngày qua đến hôm nay.', 1;
        DECLARE @SkCuoi VARCHAR(20) = (SELECT TOP 1 Loai FROM dbo.CL_DUAN_LAODONG_LS WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND Loai IN ('THEM', 'NGHI', 'NHANLAI') ORDER BY ThoiGian DESC, Id DESC);
        IF @SkCuoi = 'NGHI' AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0)
            THROW 51624, N'Người này đã được cho nghỉ.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) WHERE NhanSuId = @NsId)
           AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0 AND TuNgay > @HomNay)
            THROW 51619, N'Người này không còn trong danh sách làm việc của dự án.', 1;
        DECLARE @Tu0 DATE = (SELECT MIN(x) FROM (SELECT CAST(MIN(NgayTao) AS DATE) x FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0
                                                 UNION ALL SELECT MIN(Ngay) FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId) z);
        BEGIN TRAN;
        -- nhân lực chỉnh lý: giữ lịch sử «đã ở dự án đến ngày …» bằng 1 đợt đã khép (danh sách các ngày cũ vẫn đúng), rồi xoá mềm
        IF EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0)
        BEGIN
            IF @Tu0 IS NOT NULL AND @Tu0 <= @LamDen
                INSERT dbo.HR_NHANSU_DUAN (Id, NhanSuId, DuAnId, TuNgay, DenNgay, GhiChu, NguoiTao, NgayTao, IsDeleted)
                VALUES (NEWID(), @NsId, @DuAnId, @Tu0, @LamDen, N'Lịch sử khi cho nghỉ (Phân công dự án): ' + LEFT(@LyDo, 200), LEFT(@u, 50), GETDATE(), 0);
            UPDATE dbo.NHANSUCHINHLY SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 50), NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
            WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0;
        END
        -- đợt làm việc: khép lại; đợt chưa bắt đầu thì huỷ
        UPDATE dbo.HR_NHANSU_DUAN SET DenNgay = @LamDen
        WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(TuNgay, '19000101') <= @LamDen AND ISNULL(DenNgay, '99991231') > @LamDen;
        UPDATE dbo.HR_NHANSU_DUAN SET IsDeleted = 1, NguoiXoa = LEFT(@u, 50), NgayXoa = GETDATE()
        WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0 AND TuNgay > @LamDen;
        -- thu hồi thẻ QR cá nhân / điện thoại đã khoá của dự án này
        DECLARE @SoThe INT;
        UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = LEFT(N'Cho nghỉ: ' + @LyDo, 300)
        WHERE NhanSuId = @NsId AND DuAnId = @DuAnId AND Loai IN ('CANHAN', 'THIETBI') AND TrangThai = 1;
        SET @SoThe = @@ROWCOUNT;
        INSERT dbo.CL_DUAN_LAODONG_LS (DuAnId, NhanSuId, Loai, NoiDung, Nguoi)
        VALUES (@DuAnId, @NsId, 'NGHI', N'Cho nghỉ — làm đến hết ' + CONVERT(VARCHAR(10), @LamDen, 103) + N'. Lý do: ' + @LyDo + CASE WHEN @SoThe > 0 THEN N' · thu hồi ' + CAST(@SoThe AS NVARCHAR(5)) + N' thẻ/điện thoại' ELSE N'' END, @u);
        COMMIT;
        SELECT (SELECT 1 AS Ok, @SoThe AS SoThe FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- NHẬN LẠI người đã cho nghỉ / hết đợt ---------- */
    IF @iLenh = 'nhanlai'
    BEGIN
        IF @NsId IS NULL THROW 51614, N'Chọn người lao động.', 1;
        IF EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) WHERE NhanSuId = @NsId)
           AND ISNULL((SELECT TOP 1 Loai FROM dbo.CL_DUAN_LAODONG_LS WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND Loai IN ('THEM', 'NGHI', 'NHANLAI') ORDER BY ThoiGian DESC, Id DESC), '') <> 'NGHI'
            THROW 51620, N'Người này đang trong danh sách làm việc.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @NsId AND ISNULL(IsDeleted, 0) = 0) THROW 51621, N'Hồ sơ nhân sự không còn.', 1;
        BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId)
            UPDATE dbo.NHANSUCHINHLY SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
            WHERE Id = (SELECT TOP 1 Id FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId ORDER BY NgayTao DESC);
        ELSE
            INSERT dbo.HR_NHANSU_DUAN (Id, NhanSuId, DuAnId, TuNgay, GhiChu, NguoiTao, NgayTao, IsDeleted)
            VALUES (NEWID(), @NsId, @DuAnId, @HomNay, N'Nhận lại (Phân công dự án)', LEFT(@u, 50), GETDATE(), 0);
        INSERT dbo.CL_DUAN_LAODONG_LS (DuAnId, NhanSuId, Loai, NoiDung, Nguoi)
        VALUES (@DuAnId, @NsId, 'NHANLAI', N'Nhận lại vào dự án' + ISNULL(N' · ' + NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@j, '$.LyDo'), 200))), N''), N''), @u);
        COMMIT;
        SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- TIN NHẮN: người quản lý ↔ người lao động ---------- */
    IF @iLenh = 'tn-gui'
    BEGIN
        DECLARE @Nd NVARCHAR(1000) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.NoiDung'), N''), 1000)));
        IF LEN(@Nd) < 2 THROW 51622, N'Nhập nội dung thông báo.', 1;
        IF @DkId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId AND DuAnId = @DuAnId) THROW 51623, N'Không tìm thấy đăng ký.', 1;
        IF @DkId IS NOT NULL SELECT @NsId = ISNULL(@NsId, NhanSuId) FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId;
        IF @NsId IS NOT NULL SET @DkId = NULL;
        DECLARE @TenQ NVARCHAR(200) = ISNULL((SELECT TOP 1 t.HoTen FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId WHERE a.Id = @TkId), @u);
        INSERT dbo.CL_DUAN_TINNHAN (DuAnId, NhanSuId, DangKyId, Chieu, NoiDung, NguoiGui, IP) VALUES (@DuAnId, @NsId, @DkId, 'QL', @Nd, @TenQ, @iIP);
        -- trả lời người nào thì ý kiến của người đó coi như đã xem
        UPDATE dbo.CL_DUAN_TINNHAN SET DaXem = 1, NgayXem = GETDATE()
        WHERE DuAnId = @DuAnId AND Chieu = 'LD' AND DaXem = 0 AND ((@NsId IS NOT NULL AND NhanSuId = @NsId) OR (@DkId IS NOT NULL AND DangKyId = @DkId));
        SET @iLenh = 'tn-ds';
    END
    IF @iLenh = 'tn-ds'
    BEGIN
        IF @DkId IS NOT NULL SELECT @NsId = ISNULL(@NsId, NhanSuId) FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId;
        -- người quản lý mở hội thoại của 1 người → ý kiến của người đó đã xem
        IF @NsId IS NOT NULL OR @DkId IS NOT NULL
            UPDATE dbo.CL_DUAN_TINNHAN SET DaXem = 1, NgayXem = GETDATE()
            WHERE DuAnId = @DuAnId AND Chieu = 'LD' AND DaXem = 0 AND ((@NsId IS NOT NULL AND NhanSuId = @NsId) OR (@DkId IS NOT NULL AND DangKyId = @DkId));
        SET @kq = (SELECT TOP 300 m.Id, m.Chieu, m.NoiDung, m.NguoiGui, CONVERT(VARCHAR(16), m.ThoiGian, 120) AS ThoiGian, CAST(m.DaXem AS INT) AS DaXem,
                          CONVERT(VARCHAR(16), m.NgayXem, 120) AS NgayXem, CAST(m.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(m.DangKyId AS VARCHAR(36)) AS DangKyId,
                          CASE WHEN m.NhanSuId IS NULL AND m.DangKyId IS NULL THEN N'Cả dự án' ELSE ISNULL(t.HoTen, k.HoTen) END AS Nguoi
                   FROM dbo.CL_DUAN_TINNHAN m LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = m.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = m.DangKyId
                   WHERE m.DuAnId = @DuAnId AND (( @NsId IS NULL AND @DkId IS NULL)
                         OR (@NsId IS NOT NULL AND (m.NhanSuId = @NsId OR m.DangKyId IN (SELECT Id FROM dbo.CL_CHAMNHANH_DANGKY WHERE NhanSuId = @NsId AND DuAnId = @DuAnId)))
                         OR (@NsId IS NULL AND @DkId IS NOT NULL AND m.DangKyId = @DkId)
                         OR (m.NhanSuId IS NULL AND m.DangKyId IS NULL))
                   ORDER BY m.ThoiGian DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END;

    THROW 51699, N'Lệnh không hợp lệ.', 1;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_PHANCONG
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL,
    @iIP    VARCHAR(64) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' THROW 51801, N'Vui lòng đăng nhập.', 1;
    IF ISJSON(ISNULL(@iJson, N'{}')) = 0 SET @iJson = N'{}';
    DECLARE @LaCeo BIT = CASE WHEN LOWER(@u) = N'ceo' OR dbo.fn_HT_LaQuanTriHeThong(@u) = 1 THEN 1 ELSE 0 END;
    DECLARE @TkId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @BatBuoc BIT = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(GiaTri, '$.BatBuoc') AS BIT) FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'PHANCONG_QUYEN'), 0);
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER);
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);

    /* ---- kiemtra: BE gọi trước khi lưu phân công ---- */
    IF @iLenh = 'kiemtra'
    BEGIN
        SELECT (SELECT CAST(CASE WHEN @BatBuoc = 0 OR (dbo.fn_DUAN_PhanCong_Quyen(@u, @DuAnId) & 1) = 1 THEN 1 ELSE 0 END AS BIT) AS Duoc,
                       @BatBuoc AS BatBuoc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    /* ---- quyen: tình trạng quyền của người đang đăng nhập (để FE ẩn / hiện nút) ---- */
    /* 09/12 THANHPHAN: đếm đủ thành phần lao động của một dự án (chỉ đọc) */
    IF @iLenh = 'thanhphan'
    BEGIN
        IF @DuAnId IS NULL THROW 51811, N'Chọn dự án.', 1;
        SELECT (SELECT
            (SELECT TOP 1 LTRIM(RTRIM(ISNULL(tk.HoLot, N'') + N' ' + ISNULL(tk.Ten, N''))) FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.TAIKHOAN tk ON tk.Id = d.NguoiChuTriId WHERE d.Id = @DuAnId) AS ChuTri,
            (SELECT COUNT(DISTINCT p.NhanSuId) FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @DuAnId AND ISNULL(p.IsDeleted, 0) = 0) AS NhanSu,
            (SELECT COUNT(DISTINCT q.NhanSuId) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = @DuAnId AND q.TrangThai = 1 AND q.UyQuyenTuId IS NULL
                AND (q.HieuLucTu IS NULL OR q.HieuLucTu <= @HomNay) AND (q.HetHan IS NULL OR q.HetHan >= @HomNay)) AS QuanLy,
            (SELECT COUNT(DISTINCT q.NhanSuId) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId IS NULL AND q.TrangThai = 1 AND q.UyQuyenTuId IS NULL) AS QuanLyMoi,
            (SELECT COUNT(DISTINCT q.NhanSuId) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = @DuAnId AND q.TrangThai = 1 AND q.UyQuyenTuId IS NOT NULL
                AND dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1) AS UyQuyen,
            (SELECT COUNT(DISTINCT v.TaiKhoanId) FROM dbo.DUAN_QUANLYDUAN_VAITRO v WHERE v.DuAnId = @DuAnId) AS PhoiHop,
            (SELECT COUNT(*) FROM dbo.DUAN_DOITAC dt WHERE dt.DuAnId = @DuAnId AND dt.TrangThai = 1 AND (dt.HetHan IS NULL OR dt.HetHan >= @HomNay)) AS DoiTac,
            (SELECT COUNT(DISTINCT nl.NhanSuId) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl) AS LaoDong,
            (SELECT COUNT(DISTINCT nl.NhanSuId) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
                WHERE LEN(ISNULL(t.SoDienThoai, N'')) < 9 OR LEN(ISNULL(t.CCCD, N'')) < 9) AS LaoDongThieu
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    IF @iLenh = 'quyen'
    BEGIN
        SELECT (SELECT @LaCeo AS LaCeo, @BatBuoc AS BatBuoc,
                       /* 09/12 PC3NHOM: dự án mình QUẢN LÝ CHẤM CÔNG (đúng dự án, có quyền thao tác) → FE mở người phối hợp / chấm công hộ / thời vụ */
                       JSON_QUERY(ISNULL((SELECT '[' + STRING_AGG('"' + CAST(d.Id AS VARCHAR(36)) + '"', ',') + ']' FROM dbo.DUAN_QUANLYDUAN d
                            WHERE ISNULL(d.IsDeleted, 0) = 0
                              AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId
                                          WHERE a.Id = @TkId AND q.TrangThai = 1 AND q.DuAnId = d.Id)
                              AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 2) = 2), '[]')) AS ChamCong,
                       CAST(CASE WHEN @LaCeo = 1 OR EXISTS (SELECT 1 FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuAnId IS NULL AND (DenNgay IS NULL OR DenNgay >= @HomNay)) THEN 1 ELSE 0 END AS BIT) AS TatCa,
                       CAST(CASE WHEN @LaCeo = 1 OR EXISTS (SELECT 1 FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuocCapLai = 1 AND (DenNgay IS NULL OR DenNgay >= @HomNay)) THEN 1 ELSE 0 END AS BIT) AS CoCapLai,
                       JSON_QUERY(ISNULL((SELECT '[' + STRING_AGG('"' + CAST(x.DuAnId AS VARCHAR(36)) + '"', ',') + ']' FROM (
                            SELECT DuAnId FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuAnId IS NOT NULL AND (DenNgay IS NULL OR DenNgay >= @HomNay)
                            UNION SELECT Id FROM dbo.DUAN_QUANLYDUAN WHERE NguoiChuTriId = @TkId AND ISNULL(IsDeleted, 0) = 0) x), '[]')) AS DuAn,
                       JSON_QUERY(ISNULL((SELECT '[' + STRING_AGG('"' + CAST(DuAnId AS VARCHAR(36)) + '"', ',') + ']' FROM dbo.DUAN_PHANCONG_QUYEN
                            WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuocCapLai = 1 AND DuAnId IS NOT NULL AND (DenNgay IS NULL OR DenNgay >= @HomNay)), '[]')) AS CapLai
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    /* ---- ls: lịch sử ngày giờ phân công / cho nghỉ của một dự án + cấp / thu hồi quyền phân công ---- */
    IF @iLenh = 'ls'
    BEGIN
        IF @DuAnId IS NULL THROW 51802, N'Thiếu dự án.', 1;
        /* 10/12 PHAMVIDOC: chỉ xem lịch sử dự án mình được thấy ở danh sách Phân công dự án */
        IF dbo.fn_DUAN_PhanCong_XemDuAn(@u, @DuAnId) = 0 THROW 51812, N'Bạn không xem được lịch sử phân công của dự án này.', 1;
        -- 09/12: gộp đủ mọi phân công (lao động + phối hợp + quản lý chấm công + uỷ quyền + đối tác). ChiTiet = mô tả phụ (hạn / lý do).
        -- NhanSuId: lao động & phối hợp → TAIKHOAN.Id; quản lý/uỷ quyền (CL_CHAMNHANH_QUANLY) & đối tác → THONGTINNHANSU.Id (join tdn).
        ;WITH ev AS (
            SELECT p.NgayTao AS ThoiGian, 'THEM' AS Loai, p.NhanSuId AS TkId, p.NguoiTao AS Nguoi, CAST(NULL AS NVARCHAR(400)) AS ChiTiet FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @DuAnId AND p.NgayTao IS NOT NULL
            UNION ALL
            SELECT p.NgayXoa, 'NGHI', p.NhanSuId, p.NguoiXoa, NULL FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @DuAnId AND p.IsDeleted = 1 AND p.NgayXoa IS NOT NULL
            UNION ALL
            SELECT q.NgayCap, CASE WHEN q.DuocCapLai = 1 THEN 'CAPQ2' ELSE 'CAPQ' END, q.TaiKhoanId, q.NguoiCap, NULL FROM dbo.DUAN_PHANCONG_QUYEN q WHERE q.DuAnId = @DuAnId
            UNION ALL
            SELECT q.NgayThu, 'THUQ', q.TaiKhoanId, q.NguoiThu, NULL FROM dbo.DUAN_PHANCONG_QUYEN q WHERE q.DuAnId = @DuAnId AND q.TrangThai = 0 AND q.NgayThu IS NOT NULL
            UNION ALL
            SELECT m.NgayCap, CASE WHEN m.UyQuyenTuId IS NULL THEN 'QLTHEM' ELSE 'UQTHEM' END, m.NhanSuId, m.NguoiCap,
                   CASE WHEN m.HetHan IS NOT NULL THEN N'đến ' + CONVERT(NVARCHAR(10), m.HetHan, 103) ELSE N'vĩnh viễn' END
            FROM dbo.CL_CHAMNHANH_QUANLY m WHERE m.DuAnId = @DuAnId AND m.NgayCap IS NOT NULL
            UNION ALL
            SELECT m.NgayThuHoi, CASE WHEN m.UyQuyenTuId IS NULL THEN 'QLTHU' ELSE 'UQTHU' END, m.NhanSuId, m.NguoiThuHoi, NULLIF(m.LyDoThuHoi, N'')
            FROM dbo.CL_CHAMNHANH_QUANLY m WHERE m.DuAnId = @DuAnId AND m.TrangThai <> 1 AND m.NgayThuHoi IS NOT NULL
            UNION ALL
            SELECT CONVERT(DATETIME, g.ThoiDiem), 'DT' + g.HanhDong, g.NhanSuId, g.Nguoi, g.ChiTiet
            FROM dbo.DUAN_DOITAC_LOG g WHERE g.DuAnId = @DuAnId AND g.HanhDong IN ('GAN', 'HUY', 'CAPLAI', 'HAN', 'KHOA', 'MOKHOA', 'TUDONG')
        )
        SELECT ISNULL((SELECT TOP 1000 CONVERT(VARCHAR(19), ev.ThoiGian, 126) AS ThoiGian, ev.Loai,
                       COALESCE(t.HoTen, tdn.HoTen, a.UserName, CAST(ev.TkId AS VARCHAR(36))) AS HoTen, a.UserName AS MaNV,
                       COALESCE(tn.HoTen, ev.Nguoi) AS Nguoi, ev.ChiTiet AS ChiTiet
                FROM ev
                LEFT JOIN dbo.TAIKHOAN a ON a.Id = ev.TkId
                LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
                LEFT JOIN dbo.THONGTINNHANSU tdn ON tdn.Id = ev.TkId
                LEFT JOIN dbo.TAIKHOAN an ON an.UserName = ev.Nguoi
                LEFT JOIN dbo.THONGTINNHANSU tn ON tn.Id = an.NhanSuId
                WHERE ev.ThoiGian IS NOT NULL
                ORDER BY ev.ThoiGian DESC
                FOR JSON PATH), '[]');
        RETURN;
    END

    /* ---- q-ds: ai được phân công dự án (hoặc mọi dự án nếu không truyền DuAnId — chỉ ceo / người có quyền giao lại) ---- */
    IF @iLenh = 'q-ds'
    BEGIN
        IF @LaCeo = 0 AND (@DuAnId IS NULL OR (dbo.fn_DUAN_PhanCong_Quyen(@u, @DuAnId) & 2) = 0) AND NOT (@DuAnId IS NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuocCapLai = 1))
            THROW 51803, N'Bạn chưa được giao quyền phân quyền phân công dự án này.', 1;
        SELECT ISNULL((SELECT CAST(q.Id AS VARCHAR(36)) AS Id, CAST(q.TaiKhoanId AS VARCHAR(36)) AS TaiKhoanId, COALESCE(t.HoTen, a.UserName) AS HoTen, a.UserName AS MaNV,
                       CAST(q.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, q.DuocCapLai, CONVERT(VARCHAR(10), q.DenNgay, 126) AS DenNgay, q.GhiChu,
                       COALESCE(tc.HoTen, q.NguoiCap) AS NguoiCap, CONVERT(VARCHAR(19), q.NgayCap, 126) AS NgayCap,
                       CAST(CASE WHEN q.DenNgay IS NOT NULL AND q.DenNgay < @HomNay THEN 1 ELSE 0 END AS BIT) AS HetHan
                FROM dbo.DUAN_PHANCONG_QUYEN q
                LEFT JOIN dbo.TAIKHOAN a ON a.Id = q.TaiKhoanId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
                LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId
                LEFT JOIN dbo.TAIKHOAN ac ON ac.UserName = q.NguoiCap LEFT JOIN dbo.THONGTINNHANSU tc ON tc.Id = ac.NhanSuId
                WHERE q.TrangThai = 1
                  AND (@DuAnId IS NULL OR q.DuAnId = @DuAnId OR q.DuAnId IS NULL)
                  AND (@LaCeo = 1 OR @DuAnId IS NOT NULL OR q.DuAnId IN (SELECT DuAnId FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuocCapLai = 1))
                ORDER BY CASE WHEN q.DuAnId IS NULL THEN 0 ELSE 1 END, d.MaDuAn, t.HoTen
                FOR JSON PATH), '[]');
        RETURN;
    END

    /* ---- tk: tìm tài khoản để cấp quyền ---- */
    IF @iLenh = 'tk'
    BEGIN
        DECLARE @Q NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, '$.Q'), N'')));
        SELECT ISNULL((SELECT TOP 30 CAST(a.Id AS VARCHAR(36)) AS Id, COALESCE(t.HoTen, a.UserName) AS HoTen, a.UserName AS MaNV
                FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
                WHERE ISNULL(a.IsDeleted, 0) = 0 AND (@Q = N'' OR a.UserName LIKE (N'%' + @Q + N'%') COLLATE Latin1_General_CI_AI OR t.HoTen LIKE (N'%' + @Q + N'%') COLLATE Latin1_General_CI_AI)
                ORDER BY t.HoTen FOR JSON PATH), '[]');
        RETURN;
    END

    /* ---- q-cap: cấp quyền phân công {TaiKhoanIds:[], DuAnIds:[] | TatCa:1, DuocCapLai, DenNgay, GhiChu} ---- */
    IF @iLenh = 'q-cap'
    BEGIN
        DECLARE @TatCa BIT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TatCa') AS BIT), 0),
                @CapLai BIT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DuocCapLai') AS BIT), 0),
                @DenNgay DATE = TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS DATE),
                @GhiChu NVARCHAR(300) = LEFT(JSON_VALUE(@iJson, '$.GhiChu'), 300);
        DECLARE @Tk TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @Tk SELECT DISTINCT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson, '$.TaiKhoanIds') WHERE TRY_CAST(value AS UNIQUEIDENTIFIER) IS NOT NULL;
        DECLARE @Da TABLE (Id UNIQUEIDENTIFIER NULL);
        IF @TatCa = 1 INSERT @Da VALUES (NULL);
        ELSE INSERT @Da SELECT DISTINCT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson, '$.DuAnIds') WHERE TRY_CAST(value AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM @Tk) THROW 51804, N'Chưa chọn tài khoản.', 1;
        IF NOT EXISTS (SELECT 1 FROM @Da) THROW 51805, N'Chưa chọn dự án.', 1;
        -- chỉ ceo / admin: cấp «mọi dự án» và cấp quyền GIAO LẠI (không bắc cầu)
        IF @LaCeo = 0 AND (@TatCa = 1 OR @CapLai = 1) THROW 51806, N'Chỉ CEO cấp quyền cho mọi dự án hoặc quyền giao lại.', 1;
        IF @LaCeo = 0 AND EXISTS (SELECT 1 FROM @Da d WHERE (dbo.fn_DUAN_PhanCong_Quyen(@u, d.Id) & 2) = 0)
            THROW 51807, N'Bạn chưa được giao quyền phân quyền phân công ở một số dự án đã chọn.', 1;
        BEGIN TRAN;
            -- cấp lại cùng tài khoản × dự án: khép dòng cũ (giữ lịch sử), thêm dòng mới
            UPDATE q SET TrangThai = 0, NguoiThu = @u, NgayThu = GETDATE()
            FROM dbo.DUAN_PHANCONG_QUYEN q JOIN @Tk k ON k.Id = q.TaiKhoanId JOIN @Da d ON (d.Id = q.DuAnId OR (d.Id IS NULL AND q.DuAnId IS NULL))
            WHERE q.TrangThai = 1;
            INSERT dbo.DUAN_PHANCONG_QUYEN (TaiKhoanId, DuAnId, DuocCapLai, DenNgay, GhiChu, NguoiCap)
            SELECT k.Id, d.Id, @CapLai, @DenNgay, @GhiChu, @u FROM @Tk k CROSS JOIN @Da d;
            DECLARE @SoDong INT = @@ROWCOUNT;
        COMMIT;
        SELECT (SELECT @SoDong AS SoDong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    /* ---- q-thu: thu hồi {Id} ---- */
    IF @iLenh = 'q-thu'
    BEGIN
        DECLARE @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER), @DaThu UNIQUEIDENTIFIER, @CL BIT;
        SELECT @DaThu = DuAnId, @CL = DuocCapLai FROM dbo.DUAN_PHANCONG_QUYEN WHERE Id = @Id AND TrangThai = 1;
        IF @@ROWCOUNT = 0 THROW 51808, N'Không tìm thấy quyền đang hiệu lực.', 1;
        IF @LaCeo = 0 AND (@DaThu IS NULL OR @CL = 1 OR (dbo.fn_DUAN_PhanCong_Quyen(@u, @DaThu) & 2) = 0)
            THROW 51809, N'Bạn không thu hồi được quyền này.', 1;
        UPDATE dbo.DUAN_PHANCONG_QUYEN SET TrangThai = 0, NguoiThu = @u, NgayThu = GETDATE() WHERE Id = @Id;
        SELECT N'{"Ok":1}';
        RETURN;
    END

    /* ---- batbuoc: ceo bật / tắt kiểm soát {Bat:0|1} ---- */
    IF @iLenh = 'batbuoc'
    BEGIN
        IF @LaCeo = 0 THROW 51810, N'Chỉ CEO bật / tắt kiểm soát quyền phân công.', 1;
        DECLARE @Bat BIT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Bat') AS BIT), 0);
        UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = N'{"BatBuoc":' + CAST(@Bat AS NVARCHAR(1)) + N'}', NguoiSua = LEFT(@u, 50), NgaySua = GETDATE() WHERE Khoa = 'PHANCONG_QUYEN';
        IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('PHANCONG_QUYEN', N'{"BatBuoc":' + CAST(@Bat AS NVARCHAR(1)) + N'}', N'Phân công dự án: kiểm soát quyền phân công theo dự án', LEFT(@u, 50), GETDATE());
        SELECT (SELECT @Bat AS BatBuoc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    /* ---- bando (06/12): bản đồ người lao động trong ngày — ai, ở đâu, đang làm gì, dự án nào ----
       {Ngay:'yyyy-MM-dd', DuAnIds:[...]} (rỗng = mọi dự án). Nguồn vị trí: chấm công vào/ra (CHAMCONG LAT/LON, LAT_RA/LON_RA),
       chấm nhanh QR / chấm hộ (CL_CHAMNHANH_LOG, có dự án), cập nhật tiến độ công việc có GPS (DUAN_QUANLYCONGVIEC_CHITIET).
       Người: phân công dự án (TAIKHOAN.Id) + người có vị trí trong ngày (thời vụ không tài khoản: khoá 'ns:<THONGTINNHANSU.Id>').
       CHỈ ĐỌC. */
    IF @iLenh = 'bando'
    BEGIN
        DECLARE @Ngay DATE = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Ngay') AS DATE), @HomNay), @Sau DATETIME;
        SET @Sau = DATEADD(DAY, 1, CAST(@Ngay AS DATETIME));
        DECLARE @BdDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @BdDa SELECT DISTINCT TRY_CAST([value] AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson, '$.DuAnIds') WHERE TRY_CAST([value] AS UNIQUEIDENTIFIER) IS NOT NULL;
        DECLARE @MoiDa BIT = CASE WHEN EXISTS (SELECT 1 FROM @BdDa) THEN 0 ELSE 1 END;
        /* 10/12 PHAMVIDOC: người không xem tất cả → bản đồ chỉ gồm dự án mình được thấy (không có dự án nào → bản đồ rỗng) */
        IF dbo.fn_DUAN_PhanCong_XemDuAn(@u, NULL) = 0
        BEGIN
            IF @MoiDa = 1 INSERT @BdDa SELECT d.Id FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0 AND dbo.fn_DUAN_PhanCong_XemDuAn(@u, d.Id) = 1;
            ELSE DELETE b FROM @BdDa b WHERE dbo.fn_DUAN_PhanCong_XemDuAn(@u, b.Id) = 0;
            SET @MoiDa = 0;
        END

        CREATE TABLE #pc (TkId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER);
        INSERT #pc SELECT DISTINCT p.NhanSuId, p.DuAnId FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p
         WHERE ISNULL(p.IsDeleted, 0) = 0 AND p.NhanSuId IS NOT NULL AND (@MoiDa = 1 OR p.DuAnId IN (SELECT Id FROM @BdDa));

        /* Sự kiện vị trí trong ngày */
        CREATE TABLE #ev (TkId UNIQUEIDENTIFIER NULL, NsId UNIQUEIDENTIFIER NULL, Lat DECIMAL(12,8), Lon DECIMAL(12,8), TG DATETIME, Nguon VARCHAR(6),
                          DuAnId UNIQUEIDENTIFIER NULL, CongViecId UNIQUEIDENTIFIER NULL, NoiDung NVARCHAR(300) NULL, SaiSoM INT NULL);
        INSERT #ev (TkId, Lat, Lon, TG, Nguon)
        SELECT c.NhanVienId, c.LAT, c.LON, ISNULL(c.GioVao, c.NgayThang), 'VAO' FROM dbo.CHAMCONG c
         WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= @Ngay AND c.NgayThang < @Sau AND c.LAT IS NOT NULL AND c.LON IS NOT NULL;
        INSERT #ev (TkId, Lat, Lon, TG, Nguon)
        SELECT c.NhanVienId, c.LAT_RA, c.LON_RA, c.GioRa, 'RA' FROM dbo.CHAMCONG c
         WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= @Ngay AND c.NgayThang < @Sau AND c.GioRa IS NOT NULL AND c.LAT_RA IS NOT NULL AND c.LON_RA IS NOT NULL;
        INSERT #ev (TkId, NsId, Lat, Lon, TG, Nguon, DuAnId, NoiDung, SaiSoM)
        SELECT t.Id, l.NhanSuId, l.LAT, l.LON, l.ThoiGian, CASE WHEN l.Loai = 'RA' THEN 'RA' ELSE 'QR' END, l.DuAnId,
               CASE l.CachCham WHEN 'HO' THEN N'Chấm hộ' + ISNULL(N' bởi ' + l.NguoiCham, N'') WHEN 'DIEM' THEN N'Quét QR điểm chung' ELSE N'Quét thẻ QR' END, l.DoChinhXacM
          FROM dbo.CL_CHAMNHANH_LOG l
          OUTER APPLY (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE NhanSuId = l.NhanSuId AND ISNULL(IsDeleted, 0) = 0) t
         WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.LAT IS NOT NULL AND l.LON IS NOT NULL AND l.NhanSuId IS NOT NULL;
        INSERT #ev (TkId, Lat, Lon, TG, Nguon, DuAnId, CongViecId, NoiDung)
        SELECT t.Id, ct.LAT, ct.LON, ct.NgayTao, 'VIEC', cv.DuAnId, cv.Id, LEFT(ISNULL(ct.TenCongViecCon, cv.TenCongViec), 300)
          FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
          JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId
          JOIN dbo.TAIKHOAN t ON t.UserName = ct.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0
         WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.NgayTao >= @Ngay AND ct.NgayTao < @Sau AND ct.LAT IS NOT NULL AND ct.LON IS NOT NULL;
        UPDATE #ev SET NsId = t.NhanSuId FROM #ev JOIN dbo.TAIKHOAN t ON t.Id = #ev.TkId WHERE #ev.NsId IS NULL;

        /* Có lọc dự án: chỉ giữ người được phân công dự án đó hoặc có sự kiện gắn dự án đó */
        IF @MoiDa = 0
            DELETE e FROM #ev e WHERE NOT (e.DuAnId IN (SELECT Id FROM @BdDa) OR (e.DuAnId IS NULL AND e.TkId IN (SELECT TkId FROM #pc)));

        CREATE TABLE #ng (K NVARCHAR(40) PRIMARY KEY, TkId UNIQUEIDENTIFIER NULL, NsId UNIQUEIDENTIFIER NULL);
        INSERT #ng (K, TkId) SELECT DISTINCT LOWER(CAST(TkId AS VARCHAR(36))), TkId FROM #pc;
        INSERT #ng (K, TkId, NsId) SELECT k.K, MAX(e.TkId), MAX(e.NsId) FROM #ev e
          CROSS APPLY (SELECT CASE WHEN e.TkId IS NOT NULL THEN LOWER(CAST(e.TkId AS VARCHAR(36))) ELSE 'ns:' + LOWER(CAST(e.NsId AS VARCHAR(36))) END AS K) k
         WHERE NOT EXISTS (SELECT 1 FROM #ng n WHERE n.K = k.K) GROUP BY k.K;
        UPDATE n SET NsId = t.NhanSuId FROM #ng n JOIN dbo.TAIKHOAN t ON t.Id = n.TkId WHERE n.NsId IS NULL;
        ALTER TABLE #ev ADD K NVARCHAR(40) NULL;
        UPDATE #ev SET K = CASE WHEN TkId IS NOT NULL THEN LOWER(CAST(TkId AS VARCHAR(36))) ELSE 'ns:' + LOWER(CAST(NsId AS VARCHAR(36))) END;

        SELECT (
        SELECT
          (SELECT CONVERT(CHAR(10), @Ngay, 23)) AS Ngay,
          (SELECT n.K,
                  COALESCE(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), ns.HoTen, t.UserName) AS HoTen,
                  COALESCE(NULLIF(t.MaNV, N''), t.UserName, ns.MaNhanSu) AS MaNV,
                  COALESCE(NULLIF(t.AnhDaiDien, N''), ns.HinhAnh) AS Anh,
                  COALESCE(NULLIF(t.SoDienThoai, N''), ns.SoDienThoai) AS SDT,
                  CASE WHEN t.Id IS NULL THEN 1 ELSE 0 END AS ThoiVu,
                  cu.Lat, cu.Lon, cu.TG AS ThoiGian, cu.Nguon, cu.NoiDung, cu.SaiSoM,
                  (SELECT MIN(TG) FROM #ev WHERE K = n.K AND Nguon IN ('VAO', 'QR')) AS GioVao,
                  (SELECT MAX(TG) FROM #ev WHERE K = n.K AND Nguon = 'RA') AS GioRa,
                  CASE WHEN cu.Nguon IS NULL THEN 'CHUA' WHEN cu.Nguon = 'RA' THEN 'VE' ELSE 'DANG' END AS TrangThai,
                  /* dự án trong ngày: sự kiện gần nhất có dự án, không có thì dự án phân công (một) */
                  COALESCE((SELECT TOP 1 DuAnId FROM #ev WHERE K = n.K AND DuAnId IS NOT NULL ORDER BY TG DESC),
                           (SELECT TOP 1 DuAnId FROM #pc WHERE TkId = n.TkId GROUP BY DuAnId ORDER BY DuAnId)) AS DuAnId,
                  (SELECT COUNT(DISTINCT DuAnId) FROM #pc WHERE TkId = n.TkId) AS SoDuAnPC,
                  vi.Id AS ViecId, vi.TenCongViec AS Viec, vi.TienDo AS ViecTienDo, vi.DuAnId AS ViecDuAnId, vi.DuKienDenNgay AS ViecHan,
                  (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC w WHERE w.NguoiThucHienId = n.TkId AND ISNULL(w.IsDeleted, 0) = 0 AND w.NgayHoanThanh IS NULL
                      AND ISNULL(w.TienDo, 0) < 100 AND (w.DuKienTuNgay IS NULL OR w.DuKienTuNgay < @Sau)) AS SoViecMo,
                  cuoi.Lat AS CuLat, cuoi.Lon AS CuLon, cuoi.TG AS CuThoiGian,
                  (SELECT e.Lat, e.Lon, e.TG, e.Nguon, e.NoiDung FROM #ev e WHERE e.K = n.K ORDER BY e.TG FOR JSON PATH) AS Diem
             FROM #ng n
             LEFT JOIN dbo.TAIKHOAN t ON t.Id = n.TkId
             LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = n.NsId
             OUTER APPLY (SELECT TOP 1 e.Lat, e.Lon, e.TG, e.Nguon, e.NoiDung, e.SaiSoM FROM #ev e WHERE e.K = n.K ORDER BY e.TG DESC) cu
             /* đang làm gì: việc vừa cập nhật có GPS trong ngày, không có thì việc đang mở gần nhất */
             OUTER APPLY (SELECT TOP 1 w.Id, w.TenCongViec, w.TienDo, w.DuAnId, w.DuKienDenNgay FROM dbo.DUAN_QUANLYCONGVIEC w
                           WHERE ISNULL(w.IsDeleted, 0) = 0 AND (w.Id = (SELECT TOP 1 CongViecId FROM #ev WHERE K = n.K AND CongViecId IS NOT NULL ORDER BY TG DESC)
                              OR (w.NguoiThucHienId = n.TkId AND w.NgayHoanThanh IS NULL AND ISNULL(w.TienDo, 0) < 100 AND (w.DuKienTuNgay IS NULL OR w.DuKienTuNgay < @Sau)
                                  AND (@MoiDa = 1 OR w.DuAnId IN (SELECT Id FROM @BdDa))))
                           ORDER BY CASE WHEN w.Id = (SELECT TOP 1 CongViecId FROM #ev WHERE K = n.K AND CongViecId IS NOT NULL ORDER BY TG DESC) THEN 0 ELSE 1 END,
                                    ISNULL(w.NgaySua, w.NgayTao) DESC) vi
             /* chưa có vị trí trong ngày: vị trí chấm công gần nhất trong 30 ngày trước */
             OUTER APPLY (SELECT TOP 1 c.LAT AS Lat, c.LON AS Lon, ISNULL(c.GioRa, c.GioVao) AS TG FROM dbo.CHAMCONG c
                           WHERE cu.Nguon IS NULL AND c.NhanVienId = n.TkId AND ISNULL(c.IsDeleted, 0) = 0 AND c.LAT IS NOT NULL
                             AND c.NgayThang < @Ngay AND c.NgayThang >= DATEADD(DAY, -30, @Ngay) ORDER BY c.NgayThang DESC) cuoi
            FOR JSON PATH) AS Nguoi,
          (SELECT d.Id, d.MaDuAn AS Ma, d.TenDuAn AS Ten FROM dbo.DUAN_QUANLYDUAN d
            WHERE d.Id IN (SELECT DuAnId FROM #pc UNION SELECT DuAnId FROM #ev WHERE DuAnId IS NOT NULL
                           UNION SELECT w.DuAnId FROM dbo.DUAN_QUANLYCONGVIEC w JOIN #ng n ON n.TkId = w.NguoiThucHienId
                            WHERE ISNULL(w.IsDeleted, 0) = 0 AND w.NgayHoanThanh IS NULL AND ISNULL(w.TienDo, 0) < 100)
            FOR JSON PATH) AS DuAn
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    /* ---- nsinfo (06/12, chỉ đọc): dòng phụ dưới tên trong danh sách tick Phân công — phòng ban · SĐT · 4 số cuối CCCD · dự án KHÁC đang phân công {DuAnId} ---- */
    IF @iLenh = 'nsinfo'
    BEGIN
        /* 10/12 PHAMVIDOC: 4 số cuối CCCD (cũng là dữ liệu xác minh QR đối tác) chỉ cho người có việc phân công:
           CEO / xem tất cả, chủ trì, được cấp quyền phân công, quản lý chấm công còn hiệu lực */
        DECLARE @XemCC BIT = CASE WHEN @LaCeo = 1 OR dbo.fn_DUAN_PhanCong_XemDuAn(@u, NULL) = 1
            OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE NguoiChuTriId = @TkId AND ISNULL(IsDeleted, 0) = 0)
            OR EXISTS (SELECT 1 FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND (DenNgay IS NULL OR DenNgay >= @HomNay))
            OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId WHERE a.Id = @TkId AND q.TrangThai = 1
                         AND (q.HieuLucTu IS NULL OR q.HieuLucTu <= @HomNay) AND (q.HetHan IS NULL OR q.HetHan >= @HomNay)) THEN 1 ELSE 0 END;
        SELECT ISNULL((
            SELECT CAST(a.Id AS VARCHAR(36)) AS Id,
                   pb.TenGoi AS PB,
                   NULLIF(LTRIM(RTRIM(COALESCE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''), a.SoDienThoai))), N'') AS SDT,
                   CASE WHEN @XemCC = 1 AND LEN(LTRIM(RTRIM(t.CCCD))) >= 4 THEN RIGHT(LTRIM(RTRIM(t.CCCD)), 4) END AS CC,
                   x.DA, x.SoDA
              FROM dbo.TAIKHOAN a
              LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
              LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = COALESCE(t.PhongBanId, a.PhongBanId)
             OUTER APPLY (SELECT COUNT(*) AS SoDA,
                                 STUFF((SELECT TOP 3 N', ' + d2.MaDuAn
                                          FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p2 JOIN dbo.DUAN_QUANLYDUAN d2 ON d2.Id = p2.DuAnId AND ISNULL(d2.IsDeleted, 0) = 0
                                         WHERE p2.NhanSuId = a.Id AND ISNULL(p2.IsDeleted, 0) = 0 AND (@DuAnId IS NULL OR p2.DuAnId <> @DuAnId)
                                         GROUP BY d2.MaDuAn ORDER BY d2.MaDuAn FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(400)'), 1, 2, N'') AS DA
                            FROM (SELECT DISTINCT p.DuAnId FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
                                   WHERE p.NhanSuId = a.Id AND ISNULL(p.IsDeleted, 0) = 0 AND (@DuAnId IS NULL OR p.DuAnId <> @DuAnId)) z) x
             WHERE ISNULL(a.IsDeleted, 0) = 0
               FOR JSON PATH), '[]');
        RETURN;
    END

    ;THROW 51800, N'Chức năng không hợp lệ.', 1;
END
GO

/* ======================= 5. SP ràng buộc ======================= */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_MaRangBuoc
    @Lenh     VARCHAR(20),
    @Json     NVARCHAR(MAX) = NULL,
    @Nguoi    NVARCHAR(100) = NULL,
    @ThuKhong BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@Json, N''), N'{}'), @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(@Nguoi)), N'');
    IF @u IS NULL OR @u LIKE N'ns:%' THROW 51920, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @HeThong BIT = CASE WHEN @u LIKE N'he-thong:%' THEN 1 ELSE 0 END;
    DECLARE @LaQT BIT = CASE WHEN @HeThong = 1 OR dbo.fn_HT_LaQuanTriHeThong(@u) = 1 OR ISNULL(dbo.fn_HT_LaCeo(@u), 0) = 1 THEN 1 ELSE 0 END;
    DECLARE @Q INT = CASE WHEN @LaQT = 1 THEN 63 ELSE ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'thongtinnhansucontroller'), 0) END;
    DECLARE @QuyenMay BIT = CASE WHEN @LaQT = 1 OR ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller'), 0) & 20 <> 0 THEN 1 ELSE 0 END;
    DECLARE @Nay DATE = CAST(GETDATE() AS DATE), @Bay DATETIME = GETDATE(), @e NVARCHAR(500);
    DECLARE @Id UNIQUEIDENTIFIER, @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');

    /* ---------- khoitao: dựng sổ từ dữ liệu hiện có (chỉ thêm dòng còn thiếu; chạy lại không trùng) ---------- */
    IF @Lenh = 'khoitao'
    BEGIN
        IF @LaQT = 0 THROW 51921, N'Chỉ quản trị.', 1;
        -- 1. sổ sở hữu: hồ sơ chưa xoá > lịch sử đổi mã > hồ sơ đã xoá (mới nhất)
        ;WITH x AS (
            SELECT Ma = n.MaNhanSu, NhanSuId = n.Id, Uu = 1, Ngay = n.NgaySua FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 0 AND ISNULL(n.MaNhanSu, N'') <> N''
            UNION ALL SELECT h.MaMoi, h.NhanSuId, 2, h.Ngay FROM dbo.HR_NHANSU_MACU h WHERE ISNULL(h.MaMoi, N'') <> N''
            UNION ALL SELECT h.MaCu, h.NhanSuId, 2, h.Ngay FROM dbo.HR_NHANSU_MACU h WHERE ISNULL(h.MaCu, N'') <> N''
            UNION ALL SELECT n.MaNhanSu, n.Id, 3, n.NgaySua FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 1 AND ISNULL(n.MaNhanSu, N'') <> N''),
        y AS (SELECT *, r = ROW_NUMBER() OVER (PARTITION BY Ma ORDER BY Uu, Ngay DESC) FROM x)
        INSERT dbo.HR_NHANSU_MA_SOHUU (Ma, NhanSuId, Nguon)
        SELECT y.Ma, y.NhanSuId, 'khoitao' FROM y WHERE y.r = 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = y.Ma);
        -- 2. định danh: hồ sơ chưa xoá có mã đúng quy cách (đuôi chưa ai giữ)
        ;WITH c AS (SELECT n.Id, Nhom = dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu), Duoi = dbo.fn_HR_MaNhanSu_DuoiCuaMa(n.MaNhanSu),
                           r = ROW_NUMBER() OVER (PARTITION BY dbo.fn_HR_MaNhanSu_DuoiCuaMa(n.MaNhanSu) ORDER BY n.NgayTao)
                    FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 0 AND dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu) IS NOT NULL)
        INSERT dbo.HR_NHANSU_DINHDANH (NhanSuId, Nhom, Duoi, Nguoi)
        SELECT c.Id, c.Nhom, c.Duoi, @u FROM c
        WHERE c.r = 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH d WHERE d.NhanSuId = c.Id OR d.Duoi = c.Duoi);
        -- 3. dòng thời gian mã NS: theo lịch sử đổi mã (chưa phục hồi), mã đầu từ ngày vào công ty
        ;WITH ev AS (SELECT h.NhanSuId, h.MaCu, h.MaMoi, h.LanId, Ngay = CAST(h.Ngay AS DATE),
                            r = ROW_NUMBER() OVER (PARTITION BY h.NhanSuId ORDER BY h.Ngay, h.Id),
                            k = COUNT(*) OVER (PARTITION BY h.NhanSuId)
                     FROM dbo.HR_NHANSU_MACU h WHERE h.PhucHoiLuc IS NULL),
        seg AS (
            SELECT e.NhanSuId, Ma = e.MaCu, Tu = CAST(ISNULL(n.NgayVaoCty, n.NgayTao) AS DATE), Den = DATEADD(DAY, -1, e.Ngay), LanId = CAST(NULL AS UNIQUEIDENTIFIER)
            FROM ev e JOIN dbo.THONGTINNHANSU n ON n.Id = e.NhanSuId WHERE e.r = 1 AND ISNULL(e.MaCu, N'') <> N''
            UNION ALL
            SELECT e.NhanSuId, e.MaMoi, e.Ngay, (SELECT DATEADD(DAY, -1, e2.Ngay) FROM ev e2 WHERE e2.NhanSuId = e.NhanSuId AND e2.r = e.r + 1), e.LanId
            FROM ev e)
        INSERT dbo.HR_NHANSU_MA_HIEULUC (NhanSuId, Ma, TuNgay, DenNgay, LanId, Nguon)
        SELECT s.NhanSuId, s.Ma, s.Tu, s.Den, s.LanId, N'khởi tạo theo lịch sử đổi mã'
        FROM seg s
        WHERE (s.Den IS NULL OR s.Den >= s.Tu)
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = s.NhanSuId);
        -- hồ sơ chưa có dòng nào: mã hiện tại từ ngày vào công ty
        INSERT dbo.HR_NHANSU_MA_HIEULUC (NhanSuId, Ma, TuNgay, Nguon)
        SELECT n.Id, n.MaNhanSu, CAST(ISNULL(n.NgayVaoCty, n.NgayTao) AS DATE), N'khởi tạo (mã hiện tại)'
        FROM dbo.THONGTINNHANSU n
        WHERE n.IsDeleted = 0 AND ISNULL(n.MaNhanSu, N'') <> N''
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = n.Id AND h.HuyLuc IS NULL);
        -- 4. mã máy đang gán → khoảng từ đầu (chưa ai khác từng giữ mã đó)
        INSERT dbo.CC_MAY_MA_HIEULUC (MaMay, TaiKhoanId, TuLuc, Nguon, NgayTao)
        SELECT m.MaMay, m.TaiKhoanId, '1900-01-01', ISNULL(m.NguoiGan, N'') + N' (khởi tạo)', m.NgayGan
        FROM dbo.CC_MAY_MA m
        WHERE NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_MA_HIEULUC h WHERE h.MaMay = m.MaMay AND h.HuyLuc IS NULL);
        SELECT (SELECT SoHuu = (SELECT COUNT(*) FROM dbo.HR_NHANSU_MA_SOHUU), DinhDanh = (SELECT COUNT(*) FROM dbo.HR_NHANSU_DINHDANH),
                       HieuLuc = (SELECT COUNT(*) FROM dbo.HR_NHANSU_MA_HIEULUC WHERE HuyLuc IS NULL),
                       MayHieuLuc = (SELECT COUNT(*) FROM dbo.CC_MAY_MA_HIEULUC WHERE HuyLuc IS NULL)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Q & 1 = 0 AND @QuyenMay = 0 THROW 51922, N'Cần quyền Xem «Thông tin nhân sự».', 1;

    /* ---------- kiem: ràng buộc vi phạm (chỉ đọc) ---------- */
    IF @Lenh = 'kiem'
    BEGIN
        CREATE TABLE #k (Loai VARCHAR(30), NhanSuId UNIQUEIDENTIFIER NULL, HoTen NVARCHAR(300) NULL, Ma NVARCHAR(100) NULL, ChiTiet NVARCHAR(600) NULL);
        INSERT #k SELECT 'TRUNG_MA', n.Id, n.HoTen, n.MaNhanSu, N'Mã trùng hồ sơ khác' FROM dbo.THONGTINNHANSU n
            WHERE n.IsDeleted = 0 AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n2 WHERE n2.MaNhanSu = n.MaNhanSu AND n2.Id <> n.Id AND n2.IsDeleted = 0);
        INSERT #k SELECT 'MANV_LECH', n.Id, n.HoTen, n.MaNhanSu, N'Tài khoản ' + a.UserName + N' có MaNV «' + ISNULL(a.MaNV, N'') + N'»'
            FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId
            WHERE ISNULL(a.IsDeleted, 0) = 0 AND n.IsDeleted = 0 AND ISNULL(a.MaNV, N'') <> ISNULL(n.MaNhanSu, N'');
        INSERT #k SELECT 'SAI_QUYCACH', n.Id, n.HoTen, n.MaNhanSu, N'Mã không theo quy cách NS01_ / NS01_NS_ / NS02_CTV_ / NS04_'
            FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 0 AND dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu) IS NULL;
        INSERT #k SELECT 'CHUA_DINHDANH', n.Id, n.HoTen, n.MaNhanSu, N'Chưa ghi nhóm / đuôi cố định (job sẽ ghi nếu mã đúng quy cách và đuôi chưa ai giữ)'
            FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 0 AND dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu) IS NOT NULL
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH d WHERE d.NhanSuId = n.Id);
        INSERT #k SELECT 'LECH_NHOM', n.Id, n.HoTen, n.MaNhanSu,
                N'Nhóm cố định ' + d.Nhom + N' nhưng loại nhân viên / chức vụ hiện tại là nhóm ' + dbo.fn_HR_NhomNS_HoSo(n.LoaiNhanVienId, n.ChucVuId)
                + N' — quản trị xác nhận «Đổi nhóm» (có lý do) hoặc sửa lại hồ sơ'
            FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = n.Id
            WHERE n.IsDeleted = 0 AND dbo.fn_HR_NhomNS_HoSo(n.LoaiNhanVienId, n.ChucVuId) <> d.Nhom;
        INSERT #k SELECT CASE WHEN d.GiuLuc IS NOT NULL AND ISNULL(CAST(d.GiuChucVuId AS VARCHAR(36)), '') = ISNULL(CAST(n.ChucVuId AS VARCHAR(36)), '')
                               AND ISNULL(d.GiuLoai, -1) = ISNULL(n.LoaiNhanVienId, -1) THEN 'GIU_MA' ELSE 'CHO_DOI_MA' END,
                n.Id, n.HoTen, n.MaNhanSu, N'Theo chức danh / nhóm phải là ' + m.MaDung
            FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = n.Id
            CROSS APPLY (SELECT MaDung = dbo.fn_HR_MaNhanSu_TienToNhom(d.Nhom, n.ChucVuId) + d.Duoi) m
            WHERE n.IsDeleted = 0 AND n.MaNhanSu <> m.MaDung AND ISNULL(dbo.fn_HR_NhomNS_HoSo(n.LoaiNhanVienId, n.ChucVuId), d.Nhom) = d.Nhom;
        INSERT #k SELECT 'DOI_NGOAI_LUONG', n.Id, n.HoTen, n.MaNhanSu, N'Mã hồ sơ khác dòng thời gian (' + h.Ma + N') — đổi không qua luồng đổi mã'
            FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_MA_HIEULUC h ON h.NhanSuId = n.Id AND h.DenNgay IS NULL AND h.HuyLuc IS NULL
            WHERE n.IsDeleted = 0 AND h.Ma <> ISNULL(n.MaNhanSu, N'');
        INSERT #k SELECT 'MA_NGUOI_KHAC', n.Id, n.HoTen, n.MaNhanSu, N'Mã thuộc hồ sơ khác trong sổ sở hữu (' + ISNULL(o.HoTen, N'?') + N', ' + CASE WHEN o.IsDeleted = 1 THEN N'đã xoá' ELSE N'đang dùng' END + N')'
            FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_MA_SOHUU s ON s.Ma = n.MaNhanSu AND s.NhanSuId <> n.Id
            LEFT JOIN dbo.THONGTINNHANSU o ON o.Id = s.NhanSuId WHERE n.IsDeleted = 0;
        INSERT #k SELECT 'MAY_CHONG', NULL, NULL, a.MaMay, N'Hai khoảng hiệu lực chồng nhau' FROM dbo.CC_MAY_MA_HIEULUC a
            JOIN dbo.CC_MAY_MA_HIEULUC b ON b.MaMay = a.MaMay AND b.Id > a.Id AND b.HuyLuc IS NULL
            WHERE a.HuyLuc IS NULL AND a.TuLuc < ISNULL(b.DenLuc, '9999-12-31') AND b.TuLuc < ISNULL(a.DenLuc, '9999-12-31');
        INSERT #k SELECT 'MAY_KHONG_KHOP', NULL, NULL, m.MaMay, N'Mã máy đang dùng (CC_MAY_MA) không có khoảng hiệu lực mở cùng người'
            FROM dbo.CC_MAY_MA m WHERE NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_MA_HIEULUC h WHERE h.MaMay = m.MaMay AND h.TaiKhoanId = m.TaiKhoanId AND h.DenLuc IS NULL AND h.HuyLuc IS NULL);
        INSERT #k SELECT 'LUOT_MOCOI', NULL, NULL, l.MaMay, CAST(COUNT(*) AS NVARCHAR(10)) + N' lượt «đã ghi» nhưng dòng chấm công đã mất / khác người'
            FROM dbo.CC_MAY_LUOTCHAM l LEFT JOIN dbo.CHAMCONG c ON c.Id = l.ChamCongId AND ISNULL(c.IsDeleted, 0) = 0
            WHERE l.TrangThai = 'GHI' AND (c.Id IS NULL OR c.NhanVienId <> l.TaiKhoanId) GROUP BY l.MaMay;
        INSERT #k SELECT 'LUOT_LECH_HIEULUC', NULL, NULL, l.MaMay, CAST(COUNT(*) AS NVARCHAR(10)) + N' lượt «đã ghi» cho người khác chủ mã máy tại thời điểm chấm'
            FROM dbo.CC_MAY_LUOTCHAM l CROSS APPLY (SELECT Tk = dbo.fn_CC_May_NguoiTaiLuc(l.MaMay, l.ThoiGian)) x
            WHERE l.TrangThai = 'GHI' AND x.Tk IS NOT NULL AND x.Tk <> l.TaiKhoanId GROUP BY l.MaMay;
        SELECT (SELECT
            Dem = JSON_QUERY(ISNULL((SELECT Loai, So = COUNT(*) FROM #k GROUP BY Loai FOR JSON PATH), N'[]')),
            Ds = JSON_QUERY(ISNULL((SELECT TOP 500 * FROM #k ORDER BY Loai, HoTen FOR JSON PATH), N'[]')),
            MayChuaGan = (SELECT COUNT(DISTINCT MaMay) FROM dbo.CC_MAY_LUOTCHAM WHERE TrangThai = 'CHUAGAN'),
            QuanTri = @LaQT, QuyenMay = @QuyenMay
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ls-nguoi: lịch sử một người ---------- */
    IF @Lenh = 'ls-nguoi'
    BEGIN
        SET @Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        IF @Id IS NULL THROW 51923, N'Thiếu người.', 1;
        SELECT (SELECT
            n.HoTen, Ma = n.MaNhanSu, d.Nhom, d.Duoi, ChucVu = cv.TenChucVu, Loai = n.LoaiNhanVienId,
            NhomHoSo = dbo.fn_HR_NhomNS_HoSo(n.LoaiNhanVienId, n.ChucVuId),
            MaDung = CASE WHEN d.NhanSuId IS NULL THEN NULL ELSE dbo.fn_HR_MaNhanSu_TienToNhom(d.Nhom, n.ChucVuId) + d.Duoi END,
            GiuMa = CAST(CASE WHEN d.GiuLuc IS NULL THEN 0 ELSE 1 END AS BIT),
            HieuLuc = JSON_QUERY(ISNULL((SELECT h.Id, h.Ma, TuNgay = CONVERT(VARCHAR(10), h.TuNgay, 126), DenNgay = CONVERT(VARCHAR(10), h.DenNgay, 126),
                        h.LanId, h.Nguon, Huy = CONVERT(VARCHAR(16), h.HuyLuc, 126)
                     FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = n.Id ORDER BY h.TuNgay DESC, h.Id DESC FOR JSON PATH), N'[]')),
            DinhDanhLs = JSON_QUERY(ISNULL((SELECT l.Id, l.Truong, l.GiaTriCu, l.GiaTriMoi, l.LyDo, l.Nguoi, Ngay = CONVERT(VARCHAR(16), l.Ngay, 126),
                        PhucHoi = CONVERT(VARCHAR(16), l.PhucHoiLuc, 126)
                     FROM dbo.HR_NHANSU_DINHDANH_LS l WHERE l.NhanSuId = n.Id ORDER BY l.Ngay DESC FOR JSON PATH), N'[]')),
            MaCu = JSON_QUERY(ISNULL((SELECT s.Ma FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.NhanSuId = n.Id AND s.Ma <> ISNULL(n.MaNhanSu, N'') FOR JSON PATH), N'[]')),
            May = JSON_QUERY(ISNULL((SELECT h.Id, h.MaMay, TuLuc = CONVERT(VARCHAR(16), h.TuLuc, 126), DenLuc = CONVERT(VARCHAR(16), h.DenLuc, 126),
                        h.Nguon, h.LyDo, Huy = CONVERT(VARCHAR(16), h.HuyLuc, 126),
                        SoLuot = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM l WHERE l.MaMay = h.MaMay AND l.TaiKhoanId = h.TaiKhoanId AND l.TrangThai = 'GHI'
                                  AND l.ThoiGian >= h.TuLuc AND (h.DenLuc IS NULL OR l.ThoiGian < h.DenLuc))
                     FROM dbo.CC_MAY_MA_HIEULUC h WHERE h.TaiKhoanId = t.Id ORDER BY h.HuyLuc, h.TuLuc DESC FOR JSON PATH), N'[]')),
            TkId = t.Id, t.UserName, QuanTri = @LaQT, QuyenMay = @QuyenMay
        FROM dbo.THONGTINNHANSU n
        LEFT JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = n.Id
        LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
        OUTER APPLY (SELECT TOP 1 a.Id, a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = n.Id AND ISNULL(a.IsDeleted, 0) = 0) t
        WHERE n.Id = @Id
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- dongbo: tự đổi mã theo chức danh / chuyển nhóm; ghi nhận đổi ngoài luồng ---------- */
    IF @Lenh = 'dongbo'
    BEGIN
        IF @LaQT = 0 AND @Q & 4 = 0 THROW 51924, N'Cần quyền Sửa «Thông tin nhân sự».', 1;
        -- hồ sơ mới: ghi định danh + sổ sở hữu + dòng thời gian (giống khoitao, chỉ phần thiếu)
        IF @ThuKhong = 0
        BEGIN
            ;WITH c AS (SELECT n.Id, Nhom = dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu), Duoi = dbo.fn_HR_MaNhanSu_DuoiCuaMa(n.MaNhanSu),
                               r = ROW_NUMBER() OVER (PARTITION BY dbo.fn_HR_MaNhanSu_DuoiCuaMa(n.MaNhanSu) ORDER BY n.NgayTao)
                        FROM dbo.THONGTINNHANSU n WHERE n.IsDeleted = 0 AND dbo.fn_HR_NhomNS_TheoMa(n.MaNhanSu) IS NOT NULL
                          AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH d WHERE d.NhanSuId = n.Id))
            INSERT dbo.HR_NHANSU_DINHDANH (NhanSuId, Nhom, Duoi, Nguoi)
            SELECT c.Id, c.Nhom, c.Duoi, @u FROM c
            WHERE c.r = 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH d WHERE d.Duoi = c.Duoi)
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s JOIN dbo.THONGTINNHANSU o ON o.Id = s.NhanSuId AND o.IsDeleted = 0
                              WHERE dbo.fn_HR_MaNhanSu_DuoiCuaMa(s.Ma) = c.Duoi AND s.NhanSuId <> c.Id);
            INSERT dbo.HR_NHANSU_MA_SOHUU (Ma, NhanSuId, Nguon)
            SELECT n.MaNhanSu, n.Id, 'hoso' FROM dbo.THONGTINNHANSU n
            WHERE n.IsDeleted = 0 AND ISNULL(n.MaNhanSu, N'') <> N''
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = n.MaNhanSu)
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = n.Id AND h.HuyLuc IS NULL);
            INSERT dbo.HR_NHANSU_MA_HIEULUC (NhanSuId, Ma, TuNgay, Nguon)
            SELECT n.Id, n.MaNhanSu, CAST(ISNULL(n.NgayVaoCty, n.NgayTao) AS DATE), N'hồ sơ mới'
            FROM dbo.THONGTINNHANSU n
            WHERE n.IsDeleted = 0 AND ISNULL(n.MaNhanSu, N'') <> N''
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_HIEULUC h WHERE h.NhanSuId = n.Id AND h.HuyLuc IS NULL)
              AND EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = n.MaNhanSu AND s.NhanSuId = n.Id);
            -- «giữ mã» hết hiệu lực khi chức vụ / loại đã đổi
            UPDATE d SET GiuChucVuId = NULL, GiuLoai = NULL, GiuLuc = NULL
            FROM dbo.HR_NHANSU_DINHDANH d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId
            WHERE d.GiuLuc IS NOT NULL AND (ISNULL(CAST(d.GiuChucVuId AS VARCHAR(36)), '') <> ISNULL(CAST(n.ChucVuId AS VARCHAR(36)), '')
                                         OR ISNULL(d.GiuLoai, -1) <> ISNULL(n.LoaiNhanVienId, -1));
        END

        CREATE TABLE #v (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(300), MaHS NVARCHAR(100), MaTL NVARCHAR(100), Nhom VARCHAR(4), NhomHS VARCHAR(4),
                         Duoi VARCHAR(60), ChucVuId UNIQUEIDENTIFIER, Loai INT, Viec VARCHAR(20), MaDung NVARCHAR(100), NhomMoi VARCHAR(4), TuNgay DATE,
                         LyDo NVARCHAR(500), KetQua NVARCHAR(500));
        INSERT #v (NhanSuId, HoTen, MaHS, MaTL, Nhom, NhomHS, Duoi, ChucVuId, Loai)
        SELECT n.Id, n.HoTen, n.MaNhanSu, h.Ma, d.Nhom, dbo.fn_HR_NhomNS_HoSo(n.LoaiNhanVienId, n.ChucVuId), d.Duoi, n.ChucVuId, n.LoaiNhanVienId
        FROM dbo.THONGTINNHANSU n JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = n.Id
        LEFT JOIN dbo.HR_NHANSU_MA_HIEULUC h ON h.NhanSuId = n.Id AND h.DenNgay IS NULL AND h.HuyLuc IS NULL
        WHERE n.IsDeleted = 0
          AND NOT (d.GiuLuc IS NOT NULL AND ISNULL(CAST(d.GiuChucVuId AS VARCHAR(36)), '') = ISNULL(CAST(n.ChucVuId AS VARCHAR(36)), '')
                   AND ISNULL(d.GiuLoai, -1) = ISNULL(n.LoaiNhanVienId, -1));
        -- A. đổi ngoài luồng (sửa hồ sơ trực tiếp): ghi nhận qua luồng chuẩn nếu đúng nhóm + đuôi + chủ mã
        UPDATE v SET Viec = 'GHINHAN', MaDung = v.MaHS, LyDo = N'Ghi nhận mã đã sửa trực tiếp trên hồ sơ'
        FROM #v v WHERE v.MaTL IS NOT NULL AND v.MaHS <> v.MaTL
          AND dbo.fn_HR_NhomNS_TheoMa(v.MaHS) = v.Nhom AND dbo.fn_HR_MaNhanSu_DuoiGoc(dbo.fn_HR_MaNhanSu_DuoiCuaMa(v.MaHS)) = dbo.fn_HR_MaNhanSu_DuoiGoc(v.Duoi)
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = v.MaHS AND s.NhanSuId <> v.NhanSuId);
        UPDATE v SET Viec = 'NGOAILUONG', KetQua = N'Mã hồ sơ «' + v.MaHS + N'» đổi ngoài luồng, sai nhóm / đuôi / chủ mã — cần quản trị xử lý'
        FROM #v v WHERE v.MaTL IS NOT NULL AND v.MaHS <> v.MaTL AND v.Viec IS NULL;
        -- C. lệch nhóm: chỉ nhận khi có «Chuyển nhóm» chưa hoàn tác, đúng loại hiện tại, sau lần đặt nhóm
        UPDATE v SET Viec = 'NHOM', NhomMoi = v.NhomHS, TuNgay = c.NgayChuyen,
                     LyDo = N'Chuyển nhóm ' + v.Nhom + N' → ' + v.NhomHS + N' từ ' + CONVERT(VARCHAR(10), c.NgayChuyen, 103) + ISNULL(N': ' + c.LyDo, N'')
        FROM #v v JOIN dbo.HR_NHANSU_DINHDANH d ON d.NhanSuId = v.NhanSuId
        CROSS APPLY (SELECT TOP 1 c.NgayChuyen, c.LyDo FROM dbo.HR_NHANSU_CHUYENNHOM c
                     WHERE c.NhanSuId = v.NhanSuId AND c.DaHoanTac = 0 AND c.LoaiMoi = v.Loai AND c.NgayTao > d.NgayNhom AND c.NgayChuyen <= @Nay
                     ORDER BY c.NgayTao DESC) c
        WHERE v.Viec IS NULL AND v.NhomHS IS NOT NULL AND v.NhomHS <> v.Nhom;
        UPDATE v SET Viec = 'LECHNHOM', KetQua = N'Lệch nhóm ' + v.Nhom + N' ↔ ' + v.NhomHS + N' — chờ quản trị xác nhận «Đổi nhóm»'
        FROM #v v WHERE v.Viec IS NULL AND v.NhomHS IS NOT NULL AND v.NhomHS <> v.Nhom;
        -- B. cùng nhóm, chức danh đổi tiền tố
        UPDATE v SET Viec = 'CHUCDANH', MaDung = dbo.fn_HR_MaNhanSu_TienToNhom(v.Nhom, v.ChucVuId) + v.Duoi
        FROM #v v WHERE v.Viec IS NULL AND v.MaHS = ISNULL(v.MaTL, v.MaHS) AND v.MaHS <> dbo.fn_HR_MaNhanSu_TienToNhom(v.Nhom, v.ChucVuId) + v.Duoi;
        UPDATE v SET MaDung = dbo.fn_HR_MaNhanSu_TienToNhom(v.NhomMoi, v.ChucVuId) + v.Duoi FROM #v v WHERE v.Viec = 'NHOM';
        -- ngày hiệu lực theo lịch sử hồ sơ (chức vụ / loại hiện tại có hiệu lực từ ngày…); tương lai → chờ
        UPDATE v SET TuNgay = x.Ngay,
                     LyDo = ISNULL(v.LyDo, N'Đổi theo chức danh: ' + ISNULL((SELECT TenChucVu FROM dbo.DM_CHUCVU WHERE Id = v.ChucVuId), N'(trống)'))
        FROM #v v OUTER APPLY (SELECT Ngay = MAX(l.NgayHieuLuc) FROM dbo.HR_NHANSU_LICHSU l
                               WHERE l.NhanSuId = v.NhanSuId AND ((l.Truong = 'ChucVuId' AND l.GiaTriMoi = CAST(v.ChucVuId AS NVARCHAR(36)))
                                                               OR (l.Truong = 'LoaiNhanVienId' AND l.GiaTriMoi = CAST(v.Loai AS NVARCHAR(10))))) x
        WHERE v.Viec = 'CHUCDANH';
        UPDATE #v SET Viec = 'CHOHIEULUC', KetQua = N'Chờ tới ngày hiệu lực ' + CONVERT(VARCHAR(10), TuNgay, 103) WHERE Viec = 'CHUCDANH' AND TuNgay > @Nay;
        -- đích bị người khác giữ → không đổi, báo
        UPDATE v SET Viec = 'KETMA', KetQua = N'Mã đích «' + v.MaDung + N'» đã thuộc người khác'
        FROM #v v WHERE v.Viec IN ('CHUCDANH', 'NHOM')
          AND (EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s WHERE s.Ma = v.MaDung AND s.NhanSuId <> v.NhanSuId)
               OR EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU o WHERE o.MaNhanSu = v.MaDung AND o.Id <> v.NhanSuId));

        IF @ThuKhong = 0
        BEGIN
            DECLARE @nId UNIQUEIDENTIFIER, @nViec VARCHAR(20), @nMa NVARCHAR(100), @nMaTL NVARCHAR(100), @nNhom VARCHAR(4), @nNhomMoi VARCHAR(4),
                    @nTu DATE, @nLd NVARCHAR(500), @nLs BIGINT, @kq NVARCHAR(MAX), @Lan UNIQUEIDENTIFIER, @ap NVARCHAR(MAX);
            CREATE TABLE #r (Json NVARCHAR(MAX));
            DECLARE cu CURSOR LOCAL FAST_FORWARD FOR
                SELECT NhanSuId, Viec, MaDung, MaTL, Nhom, NhomMoi, TuNgay, LyDo FROM #v WHERE Viec IN ('GHINHAN', 'CHUCDANH', 'NHOM');
            OPEN cu;
            FETCH NEXT FROM cu INTO @nId, @nViec, @nMa, @nMaTL, @nNhom, @nNhomMoi, @nTu, @nLd;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                BEGIN TRY
                    SET XACT_ABORT ON;
                    BEGIN TRAN;
                        IF @nViec = 'GHINHAN' UPDATE dbo.THONGTINNHANSU SET MaNhanSu = @nMaTL WHERE Id = @nId;   -- trả về mã trước để luồng chuẩn đổi đủ (MaNV, mã máy, lịch sử)
                        IF @nViec = 'NHOM'
                        BEGIN
                            UPDATE dbo.HR_NHANSU_DINHDANH SET Nhom = @nNhomMoi, NgayNhom = GETDATE() WHERE NhanSuId = @nId;
                            INSERT dbo.HR_NHANSU_DINHDANH_LS (NhanSuId, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi) VALUES (@nId, 'Nhom', @nNhom, @nNhomMoi, @nLd, @u);
                            SET @nLs = SCOPE_IDENTITY();
                        END
                        IF @nTu IS NOT NULL EXEC sys.sp_set_session_context N'mans_tungay', @nTu;
                        SET @ap = (SELECT Ds = JSON_QUERY((SELECT Id = @nId, MaMoi = @nMa FOR JSON PATH)), LyDo = @nLd FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                        DELETE #r;
                        INSERT #r EXEC dbo.sp_HR_NhanSu_MaChamCong 'ap', @ap, @u;
                        EXEC sys.sp_set_session_context N'mans_tungay', NULL;
                        SET @Lan = TRY_CONVERT(UNIQUEIDENTIFIER, (SELECT TOP 1 JSON_VALUE(Json, '$.LanId') FROM #r));
                        IF @nViec = 'NHOM' UPDATE dbo.HR_NHANSU_DINHDANH_LS SET LanId = @Lan WHERE Id = @nLs;
                    COMMIT;
                    UPDATE #v SET KetQua = N'Đã đổi → ' + @nMa + ISNULL(N' (lần ' + CAST(@Lan AS VARCHAR(36)) + N')', N'') WHERE NhanSuId = @nId;
                END TRY
                BEGIN CATCH
                    IF XACT_STATE() <> 0 ROLLBACK;
                    EXEC sys.sp_set_session_context N'mans_tungay', NULL;
                    UPDATE #v SET KetQua = N'Lỗi: ' + LEFT(ERROR_MESSAGE(), 400) WHERE NhanSuId = @nId;
                END CATCH
                FETCH NEXT FROM cu INTO @nId, @nViec, @nMa, @nMaTL, @nNhom, @nNhomMoi, @nTu, @nLd;
            END
            CLOSE cu; DEALLOCATE cu;
        END
        SELECT (SELECT ThuKhong = @ThuKhong,
                       Ds = JSON_QUERY(ISNULL((SELECT NhanSuId, HoTen, MaHS, MaDung, Viec, TuNgay = CONVERT(VARCHAR(10), TuNgay, 126), LyDo, KetQua
                                               FROM #v WHERE Viec IS NOT NULL ORDER BY Viec, HoTen FOR JSON PATH), N'[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- nhom-doi / duoi-doi: quản trị đổi nhóm / đuôi cố định (lý do bắt buộc) ---------- */
    IF @Lenh IN ('nhom-doi', 'duoi-doi')
    BEGIN
        IF @LaQT = 0 AND NOT (@Lenh = 'duoi-doi' AND @Q & 4 = 4) THROW 51925, N'Chỉ quản trị (admin / ceo) đổi nhóm NS hoặc phần chữ của đuôi mã.', 1;
        IF @LyDo IS NULL THROW 51926, N'Cần lý do.', 1;
        SET @Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        DECLARE @dNhom VARCHAR(4), @dDuoi VARCHAR(60), @dCv UNIQUEIDENTIFIER, @dMa NVARCHAR(100), @gMoi VARCHAR(60), @Tu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay'));
        SELECT @dNhom = d.Nhom, @dDuoi = d.Duoi, @dCv = n.ChucVuId, @dMa = n.MaNhanSu
        FROM dbo.HR_NHANSU_DINHDANH d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId AND n.IsDeleted = 0 WHERE d.NhanSuId = @Id;
        IF @dNhom IS NULL THROW 51927, N'Người này chưa có nhóm / đuôi cố định (mã chưa đúng quy cách).', 1;
        IF @Tu > @Nay THROW 51928, N'Ngày hiệu lực không được sau hôm nay (đổi nhóm tương lai: chờ tới ngày rồi đổi).', 1;
        IF @Lenh = 'nhom-doi'
        BEGIN
            SET @gMoi = UPPER(LTRIM(RTRIM(JSON_VALUE(@j, '$.Nhom'))));
            IF @gMoi NOT IN ('NS01', 'NS02', 'NS04') THROW 51929, N'Nhóm phải là NS01 / NS02 / NS04.', 1;
            IF @gMoi = @dNhom THROW 51929, N'Nhóm không đổi.', 1;
            SET @gMoi = @gMoi;
        END
        ELSE
        BEGIN
            SET @gMoi = LOWER(LTRIM(RTRIM(JSON_VALUE(@j, '$.Duoi'))));
            IF ISNULL(@gMoi, '') = '' OR @gMoi LIKE '%[^a-z0-9]%' OR LEN(@gMoi) > 40 THROW 51929, N'Đuôi chỉ gồm chữ thường không dấu và số (tối đa 40).', 1;
            IF @gMoi = @dDuoi THROW 51929, N'Đuôi không đổi.', 1;
            IF @LaQT = 0 AND dbo.fn_HR_MaNhanSu_DuoiGoc(@gMoi) <> dbo.fn_HR_MaNhanSu_DuoiGoc(@dDuoi)
                THROW 51925, N'Chỉ được thêm / đổi số sau đuôi; đổi phần chữ do quản trị làm.', 1;
            IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DINHDANH WHERE Duoi = @gMoi AND NhanSuId <> @Id)
                THROW 51929, N'Đuôi này đã là đuôi cố định của người khác.', 1;
        END
        DECLARE @MaMoi NVARCHAR(100) = CASE WHEN @Lenh = 'nhom-doi' THEN dbo.fn_HR_MaNhanSu_TienToNhom(@gMoi, @dCv) + @dDuoi
                                             ELSE dbo.fn_HR_MaNhanSu_TienToNhom(@dNhom, @dCv) + @gMoi END;
        IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU WHERE Ma = @MaMoi AND NhanSuId <> @Id) OR EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE MaNhanSu = @MaMoi AND Id <> @Id)
        BEGIN SET @e = N'Mã «' + @MaMoi + N'» đã thuộc người khác.'; THROW 51929, @e, 1; END
        IF @ThuKhong = 1 BEGIN SELECT (SELECT MaCu = @dMa, MaMoi = @MaMoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
        DECLARE @Ls BIGINT = NULL, @Lan2 UNIQUEIDENTIFIER, @ap2 NVARCHAR(MAX), @t0 DATETIME = DATEADD(SECOND, -1, GETDATE());
        CREATE TABLE #r2 (Json NVARCHAR(MAX));
        SET XACT_ABORT ON;
        BEGIN TRAN;
            IF @Lenh = 'nhom-doi' UPDATE dbo.HR_NHANSU_DINHDANH SET Nhom = @gMoi, NgayNhom = GETDATE() WHERE NhanSuId = @Id;
            ELSE IF dbo.fn_HR_MaNhanSu_DuoiGoc(@gMoi) <> dbo.fn_HR_MaNhanSu_DuoiGoc(@dDuoi) UPDATE dbo.HR_NHANSU_DINHDANH SET Duoi = @gMoi WHERE NhanSuId = @Id;
            IF @Lenh = 'nhom-doi' OR dbo.fn_HR_MaNhanSu_DuoiGoc(@gMoi) <> dbo.fn_HR_MaNhanSu_DuoiGoc(@dDuoi)
            BEGIN
                INSERT dbo.HR_NHANSU_DINHDANH_LS (NhanSuId, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi)
                VALUES (@Id, CASE WHEN @Lenh = 'nhom-doi' THEN 'Nhom' ELSE 'Duoi' END, CASE WHEN @Lenh = 'nhom-doi' THEN @dNhom ELSE @dDuoi END, @gMoi, @LyDo, @u);
                SET @Ls = SCOPE_IDENTITY();
            END
            IF @Tu IS NOT NULL EXEC sys.sp_set_session_context N'mans_tungay', @Tu;
            SET @ap2 = (SELECT Ds = JSON_QUERY((SELECT Id = @Id, MaMoi = @MaMoi FOR JSON PATH)), LyDo = @LyDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT #r2 EXEC dbo.sp_HR_NhanSu_MaChamCong 'ap', @ap2, N'he-thong:quantri';
            EXEC sys.sp_set_session_context N'mans_tungay', NULL;
            SET @Lan2 = TRY_CONVERT(UNIQUEIDENTIFIER, (SELECT TOP 1 JSON_VALUE(Json, '$.LanId') FROM #r2));
            IF @Ls IS NOT NULL UPDATE dbo.HR_NHANSU_DINHDANH_LS SET LanId = @Lan2 WHERE Id = @Ls;
            UPDATE dbo.HR_NHANSU_DINHDANH_LS SET Nguoi = @u, LyDo = @LyDo WHERE LanId = @Lan2 AND Truong = 'Duoi';
            UPDATE dbo.HR_NHANSU_MACU SET Nguoi = @u WHERE LanId = @Lan2;
            -- 11/12 demo PROD: 'ap' chạy bằng he-thong:quantri → mã máy giữ lại + dòng thời gian ghi đúng người thao tác
            UPDATE m SET NguoiGan = @u FROM dbo.CC_MAY_MA m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId
            WHERE t.NhanSuId = @Id AND m.NguoiGan = N'he-thong:quantri' AND m.NgayGan >= @t0;
            UPDATE h SET Nguon = REPLACE(h.Nguon, N'he-thong:quantri', @u) FROM dbo.CC_MAY_MA_HIEULUC h JOIN dbo.TAIKHOAN t ON t.Id = h.TaiKhoanId
            WHERE t.NhanSuId = @Id AND h.NgayTao >= @t0 AND h.Nguon LIKE N'he-thong:quantri%';
            UPDATE dbo.HR_NHANSU_MA_HIEULUC SET Nguon = REPLACE(Nguon, N'he-thong:quantri', @u)
            WHERE NhanSuId = @Id AND NgayTao >= @t0 AND Nguon LIKE N'%he-thong:quantri%';
        COMMIT;
        SELECT (SELECT MaCu = @dMa, MaMoi = @MaMoi, LanId = @Lan2 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- mã máy theo khoảng ---------- */
    IF @Lenh IN ('may-gan-hl', 'may-dong', 'may-huy')
    BEGIN
        IF @QuyenMay = 0 THROW 51935, N'Cần quyền Sửa / Duyệt «Quản lý chấm công».', 1;
        IF @LyDo IS NULL THROW 51926, N'Cần lý do.', 1;
        DECLARE @MaMay NVARCHAR(100) = LTRIM(RTRIM(JSON_VALUE(@j, '$.MaMay'))), @TkM UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TaiKhoanId')),
                -- 11/12 demo PROD: ô datetime-local gửi «yyyy-MM-ddTHH:mm» (không giây) → style 126 trả NULL; thêm «:00»
                @TuL DATETIME = TRY_CONVERT(DATETIME, JSON_VALUE(@j, '$.TuLuc') + CASE WHEN LEN(JSON_VALUE(@j, '$.TuLuc')) = 16 THEN ':00' ELSE '' END, 126),
                @DenL DATETIME = TRY_CONVERT(DATETIME, JSON_VALUE(@j, '$.DenLuc') + CASE WHEN LEN(JSON_VALUE(@j, '$.DenLuc')) = 16 THEN ':00' ELSE '' END, 126),
                @HlId BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.Id')), @SoLuot INT = 0, @luot BIGINT, @kqL VARCHAR(10);

        IF @Lenh = 'may-gan-hl'
        BEGIN
            IF ISNULL(@MaMay, N'') = N'' OR @TkM IS NULL OR @TuL IS NULL THROW 51936, N'Cần mã máy, tài khoản và thời điểm bắt đầu.', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @TkM AND ISNULL(IsDeleted, 0) = 0) THROW 51936, N'Tài khoản không tồn tại.', 1;
            IF @DenL IS NOT NULL AND @DenL <= @TuL THROW 51936, N'Thời điểm kết thúc phải sau thời điểm bắt đầu.', 1;
            -- mã máy trùng mã NS / MaNV của người khác → không cho (tránh lượt nhảy sang người đó khi hết khoảng)
            IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.MaNV = @MaMay AND a.Id <> @TkM AND ISNULL(a.IsDeleted, 0) = 0)
               OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_MA_SOHUU s JOIN dbo.TAIKHOAN a ON a.Id = @TkM WHERE s.Ma = @MaMay AND s.NhanSuId <> ISNULL(a.NhanSuId, '00000000-0000-0000-0000-000000000000'))
                THROW 51937, N'Mã máy này là mã nhân sự / mã nhân viên của người khác.', 1;
            -- lượt đã vào bảng công người khác trong khoảng → chặn (toàn vẹn)
            SET @SoLuot = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaMay AND TrangThai = 'GHI' AND TaiKhoanId <> @TkM
                           AND ThoiGian >= @TuL AND (@DenL IS NULL OR ThoiGian < @DenL));
            IF @SoLuot > 0 BEGIN SET @e = N'Trong khoảng này đã có ' + CAST(@SoLuot AS NVARCHAR(10)) + N' lượt của mã đã vào bảng công người khác — chọn khoảng khác.'; THROW 51938, @e, 1; END
            IF @ThuKhong = 1
            BEGIN
                SELECT (SELECT SoLuotChuaGan = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaMay AND TrangThai = 'CHUAGAN' AND ThoiGian >= @TuL AND (@DenL IS NULL OR ThoiGian < @DenL))
                        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
                RETURN;
            END
            SET XACT_ABORT ON;
            BEGIN TRAN;
                -- khoảng đang mở của người khác bắt đầu trước → đóng tại TuLuc mới (mở mới không có DenLuc)
                IF @DenL IS NULL
                    UPDATE dbo.CC_MAY_MA_HIEULUC SET DenLuc = @TuL WHERE MaMay = @MaMay AND DenLuc IS NULL AND HuyLuc IS NULL AND TuLuc < @TuL AND TaiKhoanId <> @TkM;
                INSERT dbo.CC_MAY_MA_HIEULUC (MaMay, TaiKhoanId, TuLuc, DenLuc, Nguon, LyDo)
                VALUES (@MaMay, @TkM, @TuL, @DenL, @u + N' (gán theo khoảng)', @LyDo);   -- trigger chặn chồng
                -- khoảng mở tới nay → mã đang dùng
                IF @DenL IS NULL AND @TuL <= GETDATE()
                BEGIN
                    DELETE dbo.CC_MAY_MA WHERE MaMay = @MaMay AND TaiKhoanId <> @TkM;
                    IF NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_MA WHERE MaMay = @MaMay)
                    BEGIN
                        INSERT dbo.CC_MAY_MA (MaMay, TaiKhoanId, NguoiGan, NgayGan) VALUES (@MaMay, @TkM, @u, GETDATE());
                        INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay) VALUES (@MaMay, NULL, @TkM, @u + N' (gán theo khoảng)', GETDATE());
                    END
                END
            COMMIT;
            -- áp lại lượt chưa gắn trong khoảng
            DECLARE cl CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaMay AND TrangThai = 'CHUAGAN' AND ThoiGian >= @TuL AND (@DenL IS NULL OR ThoiGian < @DenL) ORDER BY ThoiGian;
            OPEN cl; FETCH NEXT FROM cl INTO @luot; SET @SoLuot = 0;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                EXEC dbo.sp_CC_May_GhiLuot @LuotId = @luot, @oKetQua = @kqL OUTPUT;
                IF @kqL = 'GHI' SET @SoLuot += 1;
                FETCH NEXT FROM cl INTO @luot;
            END
            CLOSE cl; DEALLOCATE cl;
            SELECT (SELECT MaMay = @MaMay, SoLuotGhi = @SoLuot FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        IF @Lenh = 'may-dong'   -- máy đã cập nhật mã mới: đóng mã cũ từ thời điểm (lượt sau đó của mã cũ sẽ «chưa gắn»)
        BEGIN
            IF ISNULL(@MaMay, N'') = N'' THROW 51936, N'Cần mã máy.', 1;
            SET @DenL = ISNULL(@DenL, GETDATE());
            SELECT TOP 1 @HlId = Id, @TkM = TaiKhoanId, @TuL = TuLuc FROM dbo.CC_MAY_MA_HIEULUC WHERE MaMay = @MaMay AND DenLuc IS NULL AND HuyLuc IS NULL;
            IF @HlId IS NULL THROW 51936, N'Mã máy này không có khoảng đang mở.', 1;
            IF @DenL <= @TuL THROW 51936, N'Thời điểm đóng phải sau thời điểm bắt đầu khoảng.', 1;
            SET @SoLuot = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaMay AND TrangThai = 'GHI' AND TaiKhoanId = @TkM AND ThoiGian >= @DenL);
            IF @SoLuot > 0 BEGIN SET @e = N'Sau thời điểm đóng còn ' + CAST(@SoLuot AS NVARCHAR(10)) + N' lượt của mã đã vào bảng công — chọn thời điểm sau lượt cuối.'; THROW 51938, @e, 1; END
            SET XACT_ABORT ON;
            BEGIN TRAN;
                UPDATE dbo.CC_MAY_MA_HIEULUC SET DenLuc = @DenL, LyDo = ISNULL(LyDo + N' · ', N'') + N'Đóng: ' + @LyDo WHERE Id = @HlId;
                IF EXISTS (SELECT 1 FROM dbo.CC_MAY_MA WHERE MaMay = @MaMay AND TaiKhoanId = @TkM)
                BEGIN
                    DELETE dbo.CC_MAY_MA WHERE MaMay = @MaMay AND TaiKhoanId = @TkM;
                    INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay) VALUES (@MaMay, @TkM, NULL, @u + N' (đóng mã cũ — máy đã cập nhật)', GETDATE());
                END
            COMMIT;
            SELECT (SELECT MaMay = @MaMay, DenLuc = CONVERT(VARCHAR(16), @DenL, 126) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        -- may-huy: huỷ một khoảng gán nhầm (chỉ khi chưa có lượt nào vào bảng công qua khoảng đó)
        SELECT @MaMay = MaMay, @TkM = TaiKhoanId, @TuL = TuLuc, @DenL = DenLuc FROM dbo.CC_MAY_MA_HIEULUC WHERE Id = @HlId AND HuyLuc IS NULL;
        IF @MaMay IS NULL THROW 51936, N'Không có khoảng cần huỷ.', 1;
        SET @SoLuot = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaMay AND TrangThai = 'GHI' AND TaiKhoanId = @TkM AND ThoiGian >= @TuL AND (@DenL IS NULL OR ThoiGian < @DenL));
        IF @SoLuot > 0 BEGIN SET @e = N'Khoảng này đã đưa ' + CAST(@SoLuot AS NVARCHAR(10)) + N' lượt vào bảng công — không huỷ được (dùng «Đóng mã» từ thời điểm sau lượt cuối, hoặc sửa bảng công có lý do).'; THROW 51938, @e, 1; END
        SET XACT_ABORT ON;
        BEGIN TRAN;
            UPDATE dbo.CC_MAY_MA_HIEULUC SET HuyLuc = GETDATE(), HuyNguoi = @u, LyDo = ISNULL(LyDo + N' · ', N'') + N'Huỷ: ' + @LyDo WHERE Id = @HlId;
            IF @DenL IS NULL AND EXISTS (SELECT 1 FROM dbo.CC_MAY_MA WHERE MaMay = @MaMay AND TaiKhoanId = @TkM)
            BEGIN
                DELETE dbo.CC_MAY_MA WHERE MaMay = @MaMay AND TaiKhoanId = @TkM;
                INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay) VALUES (@MaMay, @TkM, NULL, @u + N' (huỷ khoảng gán nhầm)', GETDATE());
            END
        COMMIT;
        SELECT (SELECT MaMay = @MaMay, Huy = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    ;THROW 51939, N'Lệnh không hợp lệ.', 1;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_LichSu_DieuChinh
    @iUserName nvarchar(256), @iLenh varchar(20), @iNhanSuId uniqueidentifier = NULL, @iTruong nvarchar(100) = NULL,
    @iGiaTri nvarchar(500) = NULL, @iNgay date = NULL, @iId bigint = NULL, @iLyDo nvarchar(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    -- xem (ds / nhatky): ai mở được hồ sơ đều xem (quyền Xem màn Thông tin nhân sự kiểm ở BE/FE); GHI chỉ admin / ceo
    DECLARE @laQT bit = CASE WHEN dbo.fn_HT_LaQuanTriHeThong(@iUserName) = 1 OR ISNULL(dbo.fn_HT_LaCeoDonVi(@iUserName), 0) = 1 THEN 1 ELSE 0 END;
    IF @laQT = 0 AND @iLenh NOT IN ('ds', 'nhatky')
        THROW 50470, N'Chỉ admin / ceo được điều chỉnh lịch sử nhân sự.', 1;
    DECLARE @truongs TABLE (Truong nvarchar(100) PRIMARY KEY, TenTruong nvarchar(200), Loai varchar(10));
    INSERT @truongs VALUES (N'PhongBanId', N'Phòng ban', 'PB'), (N'TK_PhongBanId', N'Phòng ban (tài khoản)', 'PB'),
                           (N'NguoiQuanLyId', N'Người quản lý trực tiếp', 'TK'), (N'ChucVuId', N'Chức vụ', 'CV'),
                           (N'DonViId', N'Công ty (đơn vị)', 'DV'), (N'LoaiNhanVienId', N'Loại nhân viên', 'LNV'), (N'IsActived', N'Đang làm việc', 'BIT');

    IF @iLenh = 'ds'
    BEGIN
        SELECT l.Id, l.Truong, l.TenTruong, l.GiaTriCu, l.GiaTriMoi, l.HienThiCu, l.HienThiMoi, l.NgayHieuLuc, l.Nguon, l.NguoiSua, l.NgaySua,
               CAST(CASE WHEN t.Truong IS NULL THEN 0 ELSE 1 END AS bit) ChoSua
        FROM dbo.HR_NHANSU_LICHSU l LEFT JOIN @truongs t ON t.Truong = l.Truong
        WHERE l.NhanSuId = @iNhanSuId
        ORDER BY l.Truong, ISNULL(l.NgayHieuLuc, '19000101'), l.Id;
        SELECT Truong, TenTruong, Loai FROM @truongs;
        SELECT 'PB' Loai, CAST(Id AS varchar(36)) Ma, TenGoi Ten FROM dbo.DM_PHONGBAN WHERE ISNULL(IsDeleted, 0) = 0
        UNION ALL SELECT 'TK', CAST(Id AS varchar(36)), LTRIM(RTRIM(ISNULL(HoLot, '') + N' ' + ISNULL(Ten, ''))) + N' (' + UserName + N')'
                  FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0
        UNION ALL SELECT 'CV', CAST(Id AS varchar(36)), TenChucVu FROM dbo.DM_CHUCVU WHERE ISNULL(IsDeleted, 0) = 0
        UNION ALL SELECT 'DV', CAST(Id AS varchar(36)), LTRIM(RTRIM(TenGoi)) FROM dbo.DM_DONVI WHERE ISNULL(IsDeleted, 0) = 0
        UNION ALL SELECT 'LNV', v.Ma, v.Ten FROM (VALUES ('1', N'Chính thức'), ('2', N'Thử việc'), ('3', N'Cộng tác viên'), ('4', N'Tập sự'), ('5', N'Thực tập'),
                  ('6', N'Không trả lương'), ('7', N'Trả lương theo ngày'), ('8', N'Khoán tháng'), ('9', N'Thời vụ')) v (Ma, Ten)
        UNION ALL SELECT 'BIT', v.Ma, v.Ten FROM (VALUES ('1', N'Đang làm'), ('0', N'Đã nghỉ')) v (Ma, Ten)
        ORDER BY 1, 3;
        SELECT @laQT AS LaQuanTri;
        RETURN;
    END
    IF @iLenh = 'nhatky'
    BEGIN
        SELECT Id, LichSuId, Truong, HanhDong, TruocJson, SauJson, LyDo, NguoiSua, NgaySua, DaPhucHoi, NguoiPhucHoi, NgayPhucHoi
        FROM dbo.HR_NHANSU_LICHSU_DC WHERE NhanSuId = @iNhanSuId ORDER BY Id DESC;
        RETURN;
    END

    IF NULLIF(LTRIM(RTRIM(@iLyDo)), N'') IS NULL AND @iLenh IN ('them', 'sua', 'xoa', 'phuchoi') THROW 50471, N'Nhập lý do điều chỉnh.', 1;
    DECLARE @dong TABLE (Id bigint, NhanSuId uniqueidentifier, Truong nvarchar(100), TenTruong nvarchar(200), GiaTriMoi nvarchar(500), HienThiMoi nvarchar(500), NgayHieuLuc date, Nguon nvarchar(50));
    IF @iId IS NOT NULL
        INSERT @dong SELECT Id, NhanSuId, Truong, TenTruong, GiaTriMoi, HienThiMoi, NgayHieuLuc, Nguon FROM dbo.HR_NHANSU_LICHSU WHERE Id = @iId;
    IF @iLenh IN ('sua', 'xoa')
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM @dong) THROW 50472, N'Không tìm thấy dòng lịch sử.', 1;
        SELECT @iNhanSuId = NhanSuId, @iTruong = Truong FROM @dong;
    END
    IF @iLenh IN ('them', 'sua') AND NOT EXISTS (SELECT 1 FROM @truongs WHERE Truong = @iTruong)
        THROW 50473, N'Trường này không điều chỉnh lịch sử ở đây.', 1;
    IF @iLenh = 'them' AND (@iNhanSuId IS NULL OR @iNgay IS NULL) THROW 50474, N'Chọn ngày hiệu lực.', 1;
    IF @iNgay > CAST(GETDATE() AS date) THROW 50475, N'Ngày hiệu lực không được sau hôm nay.', 1;

    -- hiển thị của giá trị
    DECLARE @loai varchar(10) = (SELECT Loai FROM @truongs WHERE Truong = @iTruong), @ht nvarchar(500) = NULL;
    SET @iGiaTri = NULLIF(LTRIM(RTRIM(@iGiaTri)), N'');
    IF @iGiaTri IS NOT NULL
    BEGIN
        SET @ht = CASE @loai
            WHEN 'PB' THEN (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = TRY_CAST(@iGiaTri AS uniqueidentifier))
            WHEN 'TK' THEN (SELECT LTRIM(RTRIM(ISNULL(HoLot, '') + N' ' + ISNULL(Ten, ''))) + N' (' + UserName + N')' FROM dbo.TAIKHOAN WHERE Id = TRY_CAST(@iGiaTri AS uniqueidentifier))
            WHEN 'CV' THEN (SELECT TenChucVu FROM dbo.DM_CHUCVU WHERE Id = TRY_CAST(@iGiaTri AS uniqueidentifier))
            WHEN 'DV' THEN (SELECT LTRIM(RTRIM(TenGoi)) FROM dbo.DM_DONVI WHERE Id = TRY_CAST(@iGiaTri AS uniqueidentifier))
            WHEN 'LNV' THEN CASE @iGiaTri WHEN '1' THEN N'Chính thức' WHEN '2' THEN N'Thử việc' WHEN '3' THEN N'Cộng tác viên' WHEN '4' THEN N'Tập sự' WHEN '5' THEN N'Thực tập'
                                 WHEN '6' THEN N'Không trả lương' WHEN '7' THEN N'Trả lương theo ngày' WHEN '8' THEN N'Khoán tháng' WHEN '9' THEN N'Thời vụ' END
            WHEN 'BIT' THEN CASE @iGiaTri WHEN '1' THEN N'Đang làm' WHEN '0' THEN N'Đã nghỉ' END END;
        IF @ht IS NULL THROW 50476, N'Giá trị không có trong danh mục.', 1;
        IF @loai IN ('PB', 'TK', 'CV', 'DV') SET @iGiaTri = UPPER(CAST(TRY_CAST(@iGiaTri AS uniqueidentifier) AS varchar(36)));
    END

    DECLARE @truoc nvarchar(max) = (SELECT * FROM @dong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @idMoi bigint = @iId, @hd varchar(10);
    BEGIN TRAN;
    IF @iLenh = 'them'
    BEGIN
        INSERT dbo.HR_NHANSU_LICHSU (NhanSuId, Truong, TenTruong, GiaTriCu, GiaTriMoi, HienThiCu, HienThiMoi, NgayHieuLuc, Nguon, NguoiSua)
        SELECT @iNhanSuId, @iTruong, (SELECT TenTruong FROM @truongs WHERE Truong = @iTruong), NULL, @iGiaTri, NULL, @ht, @iNgay, N'admin-dieuchinh', @iUserName;
        SET @idMoi = SCOPE_IDENTITY(); SET @hd = 'THEM';
    END
    ELSE IF @iLenh = 'sua'
    BEGIN
        UPDATE dbo.HR_NHANSU_LICHSU
        SET GiaTriMoi = CASE WHEN @iGiaTri IS NULL THEN GiaTriMoi ELSE @iGiaTri END,
            HienThiMoi = CASE WHEN @iGiaTri IS NULL THEN HienThiMoi ELSE @ht END,
            NgayHieuLuc = ISNULL(@iNgay, NgayHieuLuc)
        WHERE Id = @iId;
        SET @hd = 'SUA';
    END
    ELSE IF @iLenh = 'xoa'
    BEGIN
        DELETE dbo.HR_NHANSU_LICHSU WHERE Id = @iId;
        SET @hd = 'XOA';
    END
    ELSE IF @iLenh = 'phuchoi'
    BEGIN
        -- @iId = Id nhật ký điều chỉnh (HR_NHANSU_LICHSU_DC)
        DECLARE @dc TABLE (LichSuId bigint, NhanSuId uniqueidentifier, Truong nvarchar(100), HanhDong varchar(10), TruocJson nvarchar(max), DaPhucHoi bit);
        INSERT @dc SELECT LichSuId, NhanSuId, Truong, HanhDong, TruocJson, DaPhucHoi FROM dbo.HR_NHANSU_LICHSU_DC WHERE Id = @iId;
        IF NOT EXISTS (SELECT 1 FROM @dc) THROW 50477, N'Không tìm thấy lần điều chỉnh.', 1;
        IF EXISTS (SELECT 1 FROM @dc WHERE DaPhucHoi = 1) THROW 50478, N'Lần điều chỉnh này đã phục hồi.', 1;
        DECLARE @dcHd varchar(10), @dcLs bigint, @dcTruoc nvarchar(max);
        SELECT @dcHd = HanhDong, @dcLs = LichSuId, @dcTruoc = TruocJson, @iNhanSuId = NhanSuId, @iTruong = Truong FROM @dc;
        SET @truoc = (SELECT * FROM dbo.HR_NHANSU_LICHSU WHERE Id = @dcLs FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @dcHd = 'THEM' DELETE dbo.HR_NHANSU_LICHSU WHERE Id = @dcLs;
        ELSE IF @dcHd = 'SUA'
            UPDATE dbo.HR_NHANSU_LICHSU SET GiaTriMoi = JSON_VALUE(@dcTruoc, '$.GiaTriMoi'), HienThiMoi = JSON_VALUE(@dcTruoc, '$.HienThiMoi'),
                   NgayHieuLuc = TRY_CAST(JSON_VALUE(@dcTruoc, '$.NgayHieuLuc') AS date)
            WHERE Id = @dcLs;
        ELSE IF @dcHd = 'XOA'
        BEGIN
            INSERT dbo.HR_NHANSU_LICHSU (NhanSuId, Truong, TenTruong, GiaTriMoi, HienThiMoi, NgayHieuLuc, Nguon, NguoiSua)
            SELECT @iNhanSuId, @iTruong, JSON_VALUE(@dcTruoc, '$.TenTruong'), JSON_VALUE(@dcTruoc, '$.GiaTriMoi'), JSON_VALUE(@dcTruoc, '$.HienThiMoi'),
                   TRY_CAST(JSON_VALUE(@dcTruoc, '$.NgayHieuLuc') AS date), ISNULL(JSON_VALUE(@dcTruoc, '$.Nguon'), N'phuc-hoi'), @iUserName;
            SET @dcLs = SCOPE_IDENTITY();
        END
        UPDATE dbo.HR_NHANSU_LICHSU_DC SET DaPhucHoi = 1, NguoiPhucHoi = @iUserName, NgayPhucHoi = GETDATE() WHERE Id = @iId;
        SET @idMoi = @dcLs; SET @hd = 'PHUCHOI';
    END
    ELSE THROW 50479, N'Lệnh không hợp lệ.', 1;

    -- chuẩn hoá chuỗi «cũ → mới» theo ngày hiệu lực của trường
    ;WITH x AS (SELECT l.GiaTriCu, l.HienThiCu,
                       LAG(l.GiaTriMoi) OVER (ORDER BY ISNULL(l.NgayHieuLuc, '19000101'), l.Id) AS Cu,
                       LAG(l.HienThiMoi) OVER (ORDER BY ISNULL(l.NgayHieuLuc, '19000101'), l.Id) AS HtCu
                FROM dbo.HR_NHANSU_LICHSU l WHERE l.NhanSuId = @iNhanSuId AND l.Truong = @iTruong)
    UPDATE x SET GiaTriCu = Cu, HienThiCu = HtCu
    WHERE ISNULL(GiaTriCu, N'∅') <> ISNULL(Cu, N'∅') OR ISNULL(HienThiCu, N'∅') <> ISNULL(HtCu, N'∅');

    INSERT dbo.HR_NHANSU_LICHSU_DC (LichSuId, NhanSuId, Truong, HanhDong, TruocJson, SauJson, LyDo, NguoiSua)
    SELECT @idMoi, @iNhanSuId, @iTruong, @hd, @truoc,
           (SELECT * FROM dbo.HR_NHANSU_LICHSU WHERE Id = @idMoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iLyDo, @iUserName;
    COMMIT;
    SELECT @idMoi Id, @hd HanhDong;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CL_ThieuCCDuAn
    @iLenh VARCHAR(30), @iJson NVARCHAR(MAX) = N'{}', @iNguoi NVARCHAR(100) = NULL
AS
/* tcda-co (có liên quan → hiện tab) · tcda-ds {Nam} · tcda-ct {Nam, Thang, TaiKhoanId} · tcda-moc-ds {DuAnId | TaiKhoanId} · tcda-moc-luu {DuAnId, TaiKhoanId, BatDau, KetThuc, LyDo}
   · tcda-nghi-luu {DuAnId, Ngay, LyDo, Xoa} · tcda-ls {DuAnId, TaiKhoanId?}.
   12/12 (tuanthu_quanly_chamcong_12-12.sql): tcda-tt-ds {Ky, Ngay} xếp hạng tuân thủ + huy hiệu · tcda-tt-ls lịch sử cấu hình · tcda-chinh-luu {DuAnId, TaiKhoanId | Xoa, LyDo} phụ trách chính.
   Xem tất cả: ceo / Duyệt «Điểm đánh giá & KPI» / Sửa-Duyệt «Quản lý chấm công» / Xem «Lương»; còn lại: chính mình + cấp dưới (NguoiQuanLyId nhiều cấp). */
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' OR @u LIKE N'ns:%' THROW 51950, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @Tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @Tk IS NULL THROW 51950, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @LaCeo BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_LaQuanTriHeThong(@u) = 1 THEN 1 ELSE 0 END;
    DECLARE @XemHet BIT = CASE WHEN @LaCeo = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'thongtinnhansu_diemdanhgiacontroller') & 16 <> 0
                                    OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                    OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @Cap TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @Tk AND ISNULL(a.IsDeleted, 0) = 0
                  UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
    INSERT @Cap SELECT DISTINCT Id FROM cap OPTION (MAXRECURSION 10);
    DECLARE @Nam INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@iJson, '$.Nam')), YEAR(GETDATE()));
    DECLARE @DuAn UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.DuAnId'));
    DECLARE @Nguoi UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.TaiKhoanId'));
    DECLARE @Diem DECIMAL(9,2), @Tran DECIMAL(9,2), @TuNgay DATE, @LanDauNhac BIT;
    SELECT @Diem = DiemMoiNgay, @Tran = TranDiem, @TuNgay = TuNgay, @LanDauNhac = LanDauNhac FROM dbo.fn_CL_ThieuCCDuAn_MucTru(DATEFROMPARTS(@Nam, 12, 31));

    /* ---------- có liên quan không (hiện / ẩn tab — nhẹ, không tính ngày thiếu) ---------- */
    IF @iLenh = 'tcda-co'
    BEGIN
        DECLARE @CongKhaiCo BIT = (SELECT CASE WHEN Bat = 1 AND CongKhai = 1 THEN 1 ELSE 0 END FROM dbo.fn_CL_TuanThuCC_CauHinh());
        SELECT (SELECT CAST(CASE WHEN @XemHet = 1 OR @CongKhaiCo = 1 OR EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q WHERE q.TaiKhoanId = @Tk OR q.TaiKhoanId IN (SELECT Id FROM @Cap))
                                 THEN 1 ELSE 0 END AS BIT) AS Co, @XemHet AS XemHet, @CongKhaiCo AS CongKhai,
                       CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q WHERE q.TaiKhoanId = @Tk OR q.TaiKhoanId IN (SELECT Id FROM @Cap)) THEN 1 ELSE 0 END AS BIT) AS LienQuan
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END


    /* ---------- 12/12 Đợt 1: bảng xếp hạng tuân thủ chấm công dự án (tuần / tháng) + huy hiệu ---------- */
    IF @iLenh = 'tcda-tt-ds'
    BEGIN
        DECLARE @cfBat BIT, @cfCong BIT, @cfTop INT, @cfHien VARCHAR(20), @cfTot INT, @cfDat INT, @cfKem INT, @cfChuoi INT, @cfTienBo INT;
        SELECT @cfBat = Bat, @cfCong = CongKhai, @cfTop = CongKhaiTop, @cfHien = HienDuoiNguong, @cfTot = NguongTot, @cfDat = NguongDat, @cfKem = NguongKem,
               @cfChuoi = HuyHieuChuoi, @cfTienBo = HuyHieuTienBo FROM dbo.fn_CL_TuanThuCC_CauHinh();
        IF @cfBat = 0 BEGIN SELECT (SELECT CAST(0 AS BIT) AS Bat FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
        DECLARE @Ky VARCHAR(10) = CASE WHEN JSON_VALUE(@iJson, '$.Ky') = 'thang' THEN 'thang' ELSE 'tuan' END;
        DECLARE @homQuaTt DATE = DATEADD(DAY, -1, CAST(GETDATE() AS date));
        DECLARE @NgayX DATE = ISNULL(TRY_CONVERT(date, JSON_VALUE(@iJson, '$.Ngay')), @homQuaTt);
        DECLARE @kTu DATE, @kDen DATE, @pTu DATE, @pDen DATE;
        IF @Ky = 'thang'
            SELECT @kTu = DATEFROMPARTS(YEAR(@NgayX), MONTH(@NgayX), 1), @kDen = EOMONTH(@NgayX),
                   @pTu = DATEADD(MONTH, -1, DATEFROMPARTS(YEAR(@NgayX), MONTH(@NgayX), 1)), @pDen = EOMONTH(DATEADD(MONTH, -1, @NgayX));
        ELSE
            SELECT @kTu = DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @NgayX) % 7), @NgayX), @kDen = DATEADD(DAY, 6 - (DATEDIFF(DAY, '19000101', @NgayX) % 7), @NgayX),
                   @pTu = DATEADD(DAY, -7 - (DATEDIFF(DAY, '19000101', @NgayX) % 7), @NgayX), @pDen = DATEADD(DAY, -1 - (DATEDIFF(DAY, '19000101', @NgayX) % 7), @NgayX);
        SELECT * INTO #xh FROM dbo.fn_CL_TuanThuCC_XepHang(@kTu, @kDen) WHERE Diem IS NOT NULL;
        SELECT TaiKhoanId, Diem INTO #xt FROM dbo.fn_CL_TuanThuCC_XepHang(@pTu, @pDen) WHERE Diem IS NOT NULL;
        SELECT * INTO #pd FROM dbo.fn_CL_TuanThuCC(@kTu, @kDen);
        DECLARE @chDen DATE = CASE WHEN @kDen < @homQuaTt THEN @kDen ELSE @homQuaTt END;
        SELECT * INTO #ch FROM dbo.fn_CL_TuanThuCC_Chuoi(@chDen);
        SELECT x.*, t.Diem AS DiemTruoc, x.Diem - t.Diem AS TienBo, ISNULL(ch.Chuoi, 0) AS Chuoi,
               RANK() OVER (ORDER BY x.Diem DESC, x.PDungHan DESC) AS Hang,
               CASE WHEN t.Diem IS NOT NULL AND x.Diem - t.Diem > 0 AND x.Diem >= @cfKem THEN ROW_NUMBER() OVER (ORDER BY CASE WHEN t.Diem IS NULL THEN -999 ELSE x.Diem - t.Diem END DESC) END AS HangTienBo,
               CAST(CASE WHEN @XemHet = 1 OR x.TaiKhoanId = @Tk OR x.TaiKhoanId IN (SELECT Id FROM @Cap) OR @cfHien = 'tatca' THEN 1 ELSE 0 END AS BIT) AS XemDu
        INTO #kq FROM #xh x LEFT JOIN #xt t ON t.TaiKhoanId = x.TaiKhoanId LEFT JOIN #ch ch ON ch.TaiKhoanId = x.TaiKhoanId;
        SELECT (SELECT CAST(1 AS BIT) AS Bat, @Ky AS Ky, CONVERT(VARCHAR(10), @kTu, 23) AS Tu, CONVERT(VARCHAR(10), @kDen, 23) AS Den,
                       CONVERT(VARCHAR(10), @pTu, 23) AS TruocTu, CONVERT(VARCHAR(10), @pDen, 23) AS TruocDen, @XemHet AS XemHet,
                       JSON_QUERY((SELECT @cfTot AS Tot, @cfDat AS Dat, @cfKem AS Kem, @cfCong AS CongKhai, @cfTop AS [Top], @cfHien AS HienDuoiNguong,
                                          @cfChuoi AS ChuoiNgay, @cfTienBo AS TienBo,
                                          JSON_QUERY((SELECT WDuNgay AS DuNgay, WDungHan AS DungHan, WTuKhai AS TuKhai, WSaiSot AS SaiSot, HanNgay, GioDuyetTuKhai, NgayXuLySaiSot
                                                      FROM dbo.fn_CL_TuanThuCC_CauHinh() FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS TrongSo
                                   FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS CauHinh,
                       (SELECT COUNT(*) FROM #kq) AS TongNguoi,
                       (SELECT COUNT(*) FROM #kq k WHERE k.XemDu = 0 AND NOT (@cfCong = 1 AND ((k.Hang <= @cfTop AND k.Diem >= @cfDat) OR ISNULL(k.HangTienBo, 99) <= 3))) AS SoAn,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(k.TaiKhoanId AS VARCHAR(36)) AS TkId, a.UserName, LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))) AS HoTen, pb.TenGoi AS PhongBan,
                                  CAST(CASE WHEN k.TaiKhoanId = @Tk THEN 1 ELSE 0 END AS BIT) AS LaToi, k.Hang, k.Diem, k.DiemTruoc, k.TienBo, k.XepLoai, k.Chuoi, k.XemDu,
                                  CASE WHEN k.XemDu = 1 THEN NULL WHEN k.Hang <= @cfTop AND k.Diem >= @cfDat THEN 'top' ELSE 'tienbo' END AS LyDoHien,
                                  k.PDuNgay, k.PDungHan, k.PTuKhai, k.PSaiSot, k.SoNgay, k.SoCo, k.SoDungHan, k.SoChuaHan, k.TkN, k.TkDung, k.SsN, k.SsDung, k.SoDuAn,
                                  NULLIF(CONCAT(CASE WHEN k.Diem >= @cfTot THEN 'MAUMUC,' END, CASE WHEN k.Chuoi >= @cfChuoi THEN 'CHUOI,' END,
                                                CASE WHEN k.SsN = k.SsDung AND k.Diem >= @cfDat THEN 'SACH,' END,
                                                CASE WHEN k.TienBo >= @cfTienBo AND k.Diem >= @cfKem THEN 'TIENBO,' END), '') AS HuyHieu,
                                  JSON_QUERY(CASE WHEN k.XemDu = 1 THEN (
                                      SELECT CAST(p.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, p.LaChinh, p.SoNgay, p.SoCo, p.SoDungHan, p.SoChuaHan, p.TkN, p.TkDung, p.SsN, p.SsDung
                                      FROM #pd p JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId WHERE p.TaiKhoanId = k.TaiKhoanId
                                      ORDER BY p.SoNgay - p.SoDungHan DESC, d.MaDuAn FOR JSON PATH) END) AS DuAn
                           FROM #kq k JOIN dbo.TAIKHOAN a ON a.Id = k.TaiKhoanId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId
                           WHERE k.XemDu = 1 OR (@cfCong = 1 AND ((k.Hang <= @cfTop AND k.Diem >= @cfDat) OR ISNULL(k.HangTienBo, 99) <= 3))
                           ORDER BY k.Hang, a.UserName FOR JSON PATH), N'[]')) AS Ds
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 12/12 Đợt 1: lịch sử cấu hình CC_DUAN_TUANTHU ---------- */
    IF @iLenh = 'tcda-tt-ls'
    BEGIN
        IF @XemHet = 0 THROW 51961, N'Chỉ ceo / người xem toàn bộ điểm đánh giá xem lịch sử cấu hình.', 1;
        SELECT (SELECT ISNULL((SELECT TOP (30) l.Id, CONVERT(VARCHAR(16), l.NgaySua, 120) AS Luc, l.NguoiSua, l.GiaTriCu, l.GiaTriMoi
                               FROM dbo.HT_CAUHINH_CHUNG_LS l WHERE l.Khoa = 'CC_DUAN_TUANTHU' ORDER BY l.Id DESC FOR JSON PATH), N'[]')) AS Json;
        RETURN;
    END

    /* ---------- 12/12 Đợt 0: chọn người phụ trách chính của dự án ---------- */
    IF @iLenh = 'tcda-chinh-luu'
    BEGIN
        IF @DuAn IS NULL THROW 51962, N'Thiếu dự án.', 1;
        DECLARE @XoaC BIT = CASE WHEN JSON_VALUE(@iJson, '$.Xoa') IN ('true', '1') THEN 1 ELSE 0 END;
        DECLARE @LyDoC NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
        DECLARE @ChinhCu UNIQUEIDENTIFIER = (SELECT TOP 1 TaiKhoanId FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() WHERE DuAnId = @DuAn AND LaChinh = 1);
        DECLARE @DaChon UNIQUEIDENTIFIER = (SELECT TaiKhoanId FROM dbo.CL_DUAN_CC_CHINH WHERE DuAnId = @DuAn);
        IF @XoaC = 0 AND (@Nguoi IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() WHERE DuAnId = @DuAn AND TaiKhoanId = @Nguoi AND LaUyQuyen = 0))
            THROW 51963, N'Người được chọn phải là người quản lý chấm công được giao của dự án (không phải người nhận uỷ quyền).', 1;
        IF NOT (@LaCeo = 1 OR ISNULL(dbo.fn_DUAN_LaChuTri(@u, @DuAn), 0) = 1 OR @ChinhCu = @Tk
                OR EXISTS (SELECT 1 FROM @Cap WHERE Id = @ChinhCu) OR (@Nguoi IS NOT NULL AND EXISTS (SELECT 1 FROM @Cap WHERE Id = @Nguoi)))
            THROW 51964, N'Chỉ ceo, người chủ trì dự án, người phụ trách chính hiện tại hoặc cấp trên của họ được đổi phụ trách chính.', 1;
        IF @XoaC = 0 AND @Nguoi = @DaChon BEGIN SET @iLenh = 'tcda-moc-ds'; SET @Nguoi = NULL; END
        ELSE
        BEGIN
            IF @DaChon IS NOT NULL AND @LyDoC IS NULL THROW 51965, N'Đổi người phụ trách chính đã chọn cần ghi lý do.', 1;
            BEGIN TRAN;
            IF @XoaC = 1 DELETE dbo.CL_DUAN_CC_CHINH WHERE DuAnId = @DuAn;
            ELSE MERGE dbo.CL_DUAN_CC_CHINH AS t USING (SELECT @DuAn AS DuAnId) s ON t.DuAnId = s.DuAnId
                 WHEN MATCHED THEN UPDATE SET TaiKhoanId = @Nguoi, NguoiSua = @u, NgaySua = GETDATE()
                 WHEN NOT MATCHED THEN INSERT (DuAnId, TaiKhoanId, NguoiSua, NgaySua) VALUES (@DuAn, @Nguoi, @u, GETDATE());
            INSERT dbo.CL_DUAN_MOC_CHAMCONG_LS (DuAnId, TaiKhoanId, Loai, LyDo, Nguoi)
            VALUES (@DuAn, CASE WHEN @XoaC = 1 THEN @ChinhCu ELSE @Nguoi END, 'CHINH',
                    LEFT(N'Phụ trách chính: ' + ISNULL((SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @ChinhCu), N'(chưa có)') + N' → '
                         + CASE WHEN @XoaC = 1 THEN N'mặc định (người được giao sớm nhất)' ELSE ISNULL((SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @Nguoi), N'?') END
                         + ISNULL(N' · ' + @LyDoC, N''), 500), @u);
            COMMIT;
            SET @iLenh = 'tcda-moc-ds'; SET @Nguoi = NULL;
        END
    END

    /* ---------- sửa mốc của một người quản lý ---------- */
    IF @iLenh = 'tcda-moc-luu'
    BEGIN
        IF @DuAn IS NULL OR @Nguoi IS NULL THROW 51951, N'Thiếu dự án / người quản lý.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() WHERE DuAnId = @DuAn AND TaiKhoanId = @Nguoi)
            THROW 51952, N'Người này không phải người quản lý chấm công của dự án.', 1;
        IF NOT (@LaCeo = 1 OR @Nguoi = @Tk OR EXISTS (SELECT 1 FROM @Cap WHERE Id = @Nguoi))
            THROW 51953, N'Chỉ chính người quản lý, trưởng phòng của họ hoặc ceo được sửa mốc chấm công.', 1;
        DECLARE @Bd DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@iJson, '$.BatDau'), '')), @Kt DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@iJson, '$.KetThuc'), ''));
        DECLARE @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
        IF @Bd IS NOT NULL AND @Kt IS NOT NULL AND @Kt < @Bd THROW 51954, N'Ngày kết thúc chấm công phải sau ngày bắt đầu.', 1;
        DECLARE @BdCu DATE, @KtCu DATE;
        SELECT @BdCu = BatDau, @KtCu = KetThuc FROM dbo.CL_DUAN_MOC_CHAMCONG WHERE DuAnId = @DuAn AND TaiKhoanId = @Nguoi;
        IF @@ROWCOUNT > 0 AND (@BdCu IS NOT NULL OR @KtCu IS NOT NULL) AND @LyDo IS NULL THROW 51955, N'Sửa lại mốc đã khai cần ghi lý do.', 1;
        BEGIN TRAN;
        MERGE dbo.CL_DUAN_MOC_CHAMCONG AS t
        USING (SELECT @DuAn AS DuAnId, @Nguoi AS TaiKhoanId) s ON t.DuAnId = s.DuAnId AND t.TaiKhoanId = s.TaiKhoanId
        WHEN MATCHED THEN UPDATE SET BatDau = @Bd, KetThuc = @Kt, LyDo = @LyDo, NguoiSua = @u, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, TaiKhoanId, BatDau, KetThuc, LyDo, NguoiSua, NgaySua) VALUES (@DuAn, @Nguoi, @Bd, @Kt, @LyDo, @u, GETDATE());
        INSERT dbo.CL_DUAN_MOC_CHAMCONG_LS (DuAnId, TaiKhoanId, Loai, BatDauCu, KetThucCu, BatDauMoi, KetThucMoi, LyDo, Nguoi)
        VALUES (@DuAn, @Nguoi, 'MOC', @BdCu, @KtCu, @Bd, @Kt, @LyDo, @u);
        COMMIT;
        SET @iLenh = 'tcda-moc-ds'; SET @Nguoi = NULL;
    END

    /* ---------- ngày dự án nghỉ ---------- */
    IF @iLenh = 'tcda-nghi-luu'
    BEGIN
        DECLARE @Ngay DATE = TRY_CONVERT(DATE, JSON_VALUE(@iJson, '$.Ngay'));
        DECLARE @Xoa BIT = CASE WHEN JSON_VALUE(@iJson, '$.Xoa') IN ('true', '1') THEN 1 ELSE 0 END;
        DECLARE @LyDoN NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
        IF @DuAn IS NULL OR @Ngay IS NULL THROW 51956, N'Thiếu dự án / ngày.', 1;
        IF @Xoa = 0 AND @LyDoN IS NULL THROW 51957, N'Ghi lý do dự án nghỉ ngày này.', 1;
        IF NOT (@LaCeo = 1 OR ISNULL(dbo.fn_DUAN_LaChuTri(@u, @DuAn), 0) = 1
                OR EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q WHERE q.DuAnId = @DuAn AND (q.TaiKhoanId = @Tk OR q.TaiKhoanId IN (SELECT Id FROM @Cap))))
            THROW 51958, N'Chỉ người quản lý chấm công dự án, trưởng phòng của họ, chủ trì hoặc ceo được khai ngày nghỉ dự án.', 1;
        BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM dbo.CL_DUAN_NGAYNGHI WHERE DuAnId = @DuAn AND Ngay = @Ngay)
            UPDATE dbo.CL_DUAN_NGAYNGHI SET IsDeleted = @Xoa, LyDo = ISNULL(@LyDoN, LyDo), Nguoi = @u, Luc = GETDATE() WHERE DuAnId = @DuAn AND Ngay = @Ngay;
        ELSE IF @Xoa = 0
            INSERT dbo.CL_DUAN_NGAYNGHI (DuAnId, Ngay, LyDo, Nguoi) VALUES (@DuAn, @Ngay, @LyDoN, @u);
        INSERT dbo.CL_DUAN_MOC_CHAMCONG_LS (DuAnId, Loai, Ngay, LyDo, Nguoi)
        VALUES (@DuAn, 'NGHI', @Ngay, CASE WHEN @Xoa = 1 THEN N'Bỏ ngày nghỉ' ELSE N'Ngày nghỉ: ' + @LyDoN END, @u);
        COMMIT;
        SET @iLenh = 'tcda-moc-ds'; SET @Nguoi = NULL;
    END

    /* ---------- mốc theo dự án (mọi người quản lý) hoặc theo người (mọi dự án) ---------- */
    IF @iLenh = 'tcda-moc-ds'
    BEGIN
        IF @DuAn IS NULL AND @Nguoi IS NULL SET @Nguoi = @Tk;
        IF @Nguoi IS NOT NULL AND NOT (@XemHet = 1 OR @Nguoi = @Tk OR EXISTS (SELECT 1 FROM @Cap WHERE Id = @Nguoi))
            THROW 51959, N'Không có quyền xem người này.', 1;
        DECLARE @Den DATE = CASE WHEN @Nam < YEAR(GETDATE()) THEN DATEFROMPARTS(@Nam, 12, 31) ELSE CAST(GETDATE() AS date) END;
        SELECT (SELECT @Nam AS Nam, @Diem AS DiemMoiNgay, @Tran AS TranDiem, CONVERT(VARCHAR(10), @TuNgay, 23) AS TuNgay,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(q.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn,
                                  CAST(q.TaiKhoanId AS VARCHAR(36)) AS TaiKhoanId, a.UserName, LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))) AS HoTen,
                                  CONVERT(VARCHAR(10), mc.BatDau, 23) AS BatDau, CONVERT(VARCHAR(10), mc.KetThuc, 23) AS KetThuc, mc.LyDo, mc.NguoiSua,
                                  CONVERT(VARCHAR(10), d.ThoiGianBatDau, 23) AS DuAnBatDau, CONVERT(VARCHAR(10), d.ThoiGianKetThuc, 23) AS DuAnKetThuc,
                                  CAST(CASE WHEN mc.BatDau IS NULL OR mc.KetThuc IS NULL THEN 1 ELSE 0 END AS BIT) AS DungMocDA,
                                  CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = q.DuAnId AND ISNULL(n.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS BIT) AS CoNLD,
                                  CAST(CASE WHEN @LaCeo = 1 OR q.TaiKhoanId = @Tk OR q.TaiKhoanId IN (SELECT Id FROM @Cap) THEN 1 ELSE 0 END AS BIT) AS SuaDuoc,
                                  (SELECT COUNT(*) FROM dbo.fn_CL_ThieuCCDuAn_Ngay(DATEFROMPARTS(@Nam, 1, 1), @Den) f WHERE f.TaiKhoanId = q.TaiKhoanId AND f.DuAnId = q.DuAnId) AS SoNgayThieu,
                                  q.LaChinh, q.ChinhDaChon, q.LaUyQuyen, CONVERT(VARCHAR(10), q.NgayGiao, 23) AS NgayGiao
                           FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q
                           JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
                           JOIN dbo.TAIKHOAN a ON a.Id = q.TaiKhoanId
                           LEFT JOIN dbo.CL_DUAN_MOC_CHAMCONG mc ON mc.DuAnId = q.DuAnId AND mc.TaiKhoanId = q.TaiKhoanId
                           WHERE (@DuAn IS NULL OR q.DuAnId = @DuAn) AND (@Nguoi IS NULL OR q.TaiKhoanId = @Nguoi)
                           ORDER BY d.MaDuAn, a.UserName FOR JSON PATH), N'[]')) AS Ds,
                       JSON_QUERY(ISNULL((
                           SELECT CONVERT(VARCHAR(10), x.Ngay, 23) AS Ngay, x.LyDo, x.Nguoi
                           FROM dbo.CL_DUAN_NGAYNGHI x WHERE @DuAn IS NOT NULL AND x.DuAnId = @DuAn AND x.IsDeleted = 0 AND YEAR(x.Ngay) = @Nam
                           ORDER BY x.Ngay FOR JSON PATH), N'[]')) AS NgayNghi,
                       CAST(CASE WHEN @DuAn IS NOT NULL AND (@LaCeo = 1 OR ISNULL(dbo.fn_DUAN_LaChuTri(@u, @DuAn), 0) = 1
                                 OR EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q WHERE q.DuAnId = @DuAn AND (q.TaiKhoanId = @Tk OR q.TaiKhoanId IN (SELECT Id FROM @Cap))))
                            THEN 1 ELSE 0 END AS BIT) AS NghiSuaDuoc,
                       CAST(CASE WHEN @DuAn IS NOT NULL AND (@LaCeo = 1 OR ISNULL(dbo.fn_DUAN_LaChuTri(@u, @DuAn), 0) = 1
                                 OR EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q WHERE q.DuAnId = @DuAn AND q.LaChinh = 1 AND (q.TaiKhoanId = @Tk OR q.TaiKhoanId IN (SELECT Id FROM @Cap))))
                            THEN 1 ELSE 0 END AS BIT) AS ChinhSuaDuoc,
                       (SELECT ChiTruPhuTrachChinh FROM dbo.fn_CL_TuanThuCC_CauHinh()) AS ChiTruChinh,
                       (SELECT TinhTuNgayGiao FROM dbo.fn_CL_TuanThuCC_CauHinh()) AS TinhTuNgayGiao
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- tổng hợp theo người × tháng của năm ---------- */
    IF @iLenh = 'tcda-ds'
    BEGIN
        CREATE TABLE #t (TaiKhoanId UNIQUEIDENTIFIER, Thang INT, SoNgay INT, SoNgayMocDA INT, SoDuAn INT, LanDau BIT, DiemTru DECIMAL(9,2));
        DECLARE @th INT = 1, @thCuoi INT = CASE WHEN @Nam < YEAR(GETDATE()) THEN 12 WHEN @Nam > YEAR(GETDATE()) THEN 0 ELSE MONTH(GETDATE()) END;
        WHILE @th <= @thCuoi
        BEGIN
            INSERT #t SELECT TaiKhoanId, @th, SoNgay, SoNgayMocDA, SoDuAn, LanDau, DiemTru FROM dbo.fn_CL_ThieuCCDuAn_Thang(@Nam, @th);
            SET @th += 1;
        END
        SELECT (SELECT @Nam AS Nam, @Diem AS DiemMoiNgay, @Tran AS TranDiem, CONVERT(VARCHAR(10), @TuNgay, 23) AS TuNgay, @LanDauNhac AS LanDauNhac,
                       @XemHet AS XemHet, CASE WHEN EXISTS (SELECT 1 FROM @Cap) THEN 1 ELSE 0 END AS LaQuanLy,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(a.Id AS VARCHAR(36)) AS TkId, a.UserName, LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))) AS HoTen, pb.TenGoi AS PhongBan,
                                  CAST(CASE WHEN a.Id = @Tk THEN 1 ELSE 0 END AS BIT) AS LaToi,
                                  SUM(t.SoNgay) AS TongNgay, SUM(t.DiemTru) AS TongDiem, SUM(t.SoNgayMocDA) AS TongMocDA,
                                  JSON_QUERY((SELECT x.Thang AS t, x.SoNgay AS n, x.SoNgayMocDA AS nda, x.SoDuAn AS da, x.LanDau AS ld, x.DiemTru AS d
                                              FROM #t x WHERE x.TaiKhoanId = a.Id ORDER BY x.Thang FOR JSON PATH)) AS Thang
                           FROM #t t JOIN dbo.TAIKHOAN a ON a.Id = t.TaiKhoanId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId
                           WHERE @XemHet = 1 OR a.Id = @Tk OR a.Id IN (SELECT Id FROM @Cap)
                           GROUP BY a.Id, a.UserName, a.HoLot, a.Ten, pb.TenGoi
                           ORDER BY SUM(t.DiemTru) DESC, SUM(t.SoNgay) DESC FOR JSON PATH), N'[]')) AS Ds
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ngày thiếu của một người trong tháng ---------- */
    IF @iLenh = 'tcda-ct'
    BEGIN
        DECLARE @Thg INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@iJson, '$.Thang')), MONTH(GETDATE()));
        SET @Nguoi = ISNULL(@Nguoi, @Tk);
        IF NOT (@XemHet = 1 OR @Nguoi = @Tk OR EXISTS (SELECT 1 FROM @Cap WHERE Id = @Nguoi)) THROW 51959, N'Không có quyền xem người này.', 1;
        SELECT (SELECT @Nam AS Nam, @Thg AS Thang,
                       JSON_QUERY(ISNULL((SELECT x.SoNgay, x.SoNgayMocDA, x.LanDau, x.DiemTru FROM dbo.fn_CL_ThieuCCDuAn_Thang(@Nam, @Thg) x
                                          WHERE x.TaiKhoanId = @Nguoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), N'{}')) AS TongHop,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(f.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, f.DungMocDA,
                                  STRING_AGG(CAST(DAY(f.Ngay) AS VARCHAR(2)), ',') WITHIN GROUP (ORDER BY f.Ngay) AS Ngay, COUNT(*) AS SoNgay
                           FROM dbo.fn_CL_ThieuCCDuAn_Ngay(DATEFROMPARTS(@Nam, @Thg, 1), EOMONTH(DATEFROMPARTS(@Nam, @Thg, 1))) f
                           JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = f.DuAnId
                           WHERE f.TaiKhoanId = @Nguoi
                           GROUP BY f.DuAnId, d.MaDuAn, d.TenDuAn, f.DungMocDA ORDER BY d.MaDuAn FOR JSON PATH), N'[]')) AS DuAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- lịch sử sửa mốc / ngày nghỉ ---------- */
    IF @iLenh = 'tcda-ls'
    BEGIN
        IF @DuAn IS NULL THROW 51951, N'Thiếu dự án.', 1;
        SELECT (SELECT ISNULL((
                    SELECT l.Loai, CONVERT(VARCHAR(16), l.Luc, 120) AS Luc, l.Nguoi, a.UserName AS NguoiQuanLy,
                           CONVERT(VARCHAR(10), l.Ngay, 23) AS Ngay, CONVERT(VARCHAR(10), l.BatDauCu, 23) AS BatDauCu, CONVERT(VARCHAR(10), l.KetThucCu, 23) AS KetThucCu,
                           CONVERT(VARCHAR(10), l.BatDauMoi, 23) AS BatDauMoi, CONVERT(VARCHAR(10), l.KetThucMoi, 23) AS KetThucMoi, l.LyDo
                    FROM dbo.CL_DUAN_MOC_CHAMCONG_LS l LEFT JOIN dbo.TAIKHOAN a ON a.Id = l.TaiKhoanId
                    WHERE l.DuAnId = @DuAn AND (@Nguoi IS NULL OR l.TaiKhoanId = @Nguoi OR l.Loai = 'NGHI')
                    ORDER BY l.Id DESC FOR JSON PATH), N'[]')) AS Json;
        RETURN;
    END

    ;THROW 51960, N'Chức năng không hợp lệ.', 1;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HT_DonVi_LanhDao
    @ThamSo nvarchar(max), @Nguoi nvarchar(256) = NULL
AS
BEGIN
    /* Đợt 4d — DS · GAN {DonViId, TaiKhoanId|UserName, VaiTro CEO|BGD, TuNgay, DenNgay, GhiChu} · BO {Id, LyDo} · LS */
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD varchar(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Tk uniqueidentifier = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'));
    IF @HD NOT IN ('DS', 'GAN', 'BO', 'LS') THROW 52401, N'Thao tác không hợp lệ.', 1;
    IF @HD IN ('GAN', 'BO') AND @Tk IS NOT NULL
       AND NOT ((dbo.fn_HT_LaCeo(@Nguoi) = 1 OR dbo.fn_HT_LaQuanTriHeThong(@Nguoi) = 1)
                AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = @Tk AND m.IsDangChon = 1 AND m.IsActived = 1 AND m.IsXemTatCa = 1))
        THROW 52402, N'Chỉ ceo tập đoàn hoặc admin (chế độ xem tất cả) được gán / bỏ lãnh đạo đơn vị.', 1;

    IF @HD = 'GAN'
    BEGIN
        DECLARE @DonVi uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.DonViId')),
                @TaiKhoan uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.TaiKhoanId')),
                @VaiTro varchar(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.VaiTro'), 'CEO')),
                @Tu date = ISNULL(TRY_CONVERT(date, JSON_VALUE(@ThamSo, '$.TuNgay')), CAST(GETDATE() AS date)),
                @Den date = TRY_CONVERT(date, JSON_VALUE(@ThamSo, '$.DenNgay'));
        IF @TaiKhoan IS NULL
            SELECT @TaiKhoan = Id FROM dbo.TAIKHOAN WHERE UserName = JSON_VALUE(@ThamSo, '$.UserName') AND ISNULL(IsDeleted, 0) = 0;
        IF NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @DonVi) THROW 52403, N'Đơn vị không tồn tại.', 1;
        IF @TaiKhoan IS NULL THROW 52404, N'Không tìm thấy tài khoản.', 1;
        IF @VaiTro NOT IN ('CEO', 'BGD') THROW 52405, N'Vai trò chỉ CEO hoặc BGD.', 1;
        IF @Den IS NOT NULL AND @Den < @Tu THROW 52406, N'Đến ngày trước từ ngày.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = @TaiKhoan AND m.DonViId = @DonVi AND m.IsActived = 1)
            THROW 52407, N'Tài khoản chưa thuộc đơn vị này (gắn tài khoản vào đơn vị trước).', 1;
        IF EXISTS (SELECT 1 FROM dbo.HT_DONVI_LANHDAO WHERE DonViId = @DonVi AND TaiKhoanId = @TaiKhoan AND VaiTro = @VaiTro AND IsActived = 1
                     AND (DenNgay IS NULL OR DenNgay >= @Tu) AND (@Den IS NULL OR TuNgay <= @Den))
            THROW 52408, N'Đã có khoảng hiệu lực trùng.', 1;
        DECLARE @Id uniqueidentifier = NEWID();
        INSERT dbo.HT_DONVI_LANHDAO (Id, DonViId, TaiKhoanId, VaiTro, TuNgay, DenNgay, GhiChu, NguoiTao)
        VALUES (@Id, @DonVi, @TaiKhoan, @VaiTro, @Tu, @Den, JSON_VALUE(@ThamSo, '$.GhiChu'), @Nguoi);
        INSERT dbo.HT_DONVI_LANHDAO_LS (LanhDaoId, HanhDong, SauJson, Nguoi)
        SELECT @Id, 'GAN', (SELECT * FROM dbo.HT_DONVI_LANHDAO WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Nguoi;
        SELECT (SELECT @Id AS Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @HD = 'BO'
    BEGIN
        DECLARE @IdBo uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.Id')),
                @LyDo nvarchar(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N'');
        IF @LyDo IS NULL THROW 52409, N'Nhập lý do.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_DONVI_LANHDAO WHERE Id = @IdBo AND IsActived = 1) THROW 52410, N'Không tìm thấy dòng đang hiệu lực.', 1;
        INSERT dbo.HT_DONVI_LANHDAO_LS (LanhDaoId, HanhDong, TruocJson, LyDo, Nguoi)
        SELECT @IdBo, 'BO', (SELECT * FROM dbo.HT_DONVI_LANHDAO WHERE Id = @IdBo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @Nguoi;
        UPDATE dbo.HT_DONVI_LANHDAO SET IsActived = 0, DenNgay = ISNULL(DenNgay, CAST(GETDATE() AS date)), NguoiSua = @Nguoi, NgaySua = GETDATE()
        WHERE Id = @IdBo;
        SELECT (SELECT @IdBo AS Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @HD = 'LS'
    BEGIN
        SELECT (SELECT TOP 200 LanhDaoId, HanhDong, TruocJson, SauJson, LyDo, Nguoi, Ngay FROM dbo.HT_DONVI_LANHDAO_LS ORDER BY Ngay DESC FOR JSON PATH) AS Json;
        RETURN;
    END
    SELECT (SELECT l.Id, l.DonViId, d.TenGoi AS DonVi, t.UserName, l.VaiTro, l.TuNgay, l.DenNgay, l.IsActived, l.GhiChu
            FROM dbo.HT_DONVI_LANHDAO l JOIN dbo.DM_DONVI d ON d.Id = l.DonViId JOIN dbo.TAIKHOAN t ON t.Id = l.TaiKhoanId
            ORDER BY d.TenGoi, l.VaiTro, t.UserName FOR JSON PATH) AS Json;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HT_DaDonVi_XemTatCa
    @ThamSo nvarchar(max), @Nguoi nvarchar(256) = NULL
AS
BEGIN
    /* Đợt 4e — xem đầu tệp dadonvi_dot4e_bo_xemtatca_12-12.sql */
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD varchar(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'XEM')),
            @Tk uniqueidentifier = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'));
    IF @HD NOT IN ('XEM', 'AP', 'PHUCHOI', 'LS') THROW 52381, N'Thao tác không hợp lệ.', 1;
    IF @Tk IS NOT NULL AND dbo.fn_HT_LaCeo(@Nguoi) = 0 AND dbo.fn_HT_LaQuanTriHeThong(@Nguoi) = 0
        THROW 52382, N'Chỉ ceo / admin được đổi phạm vi «xem tất cả».', 1;

    IF @HD = 'LS'
    BEGIN
        SELECT (SELECT Lan, MIN(HanhDong) AS HanhDong, MIN(Ngay) AS Ngay, MIN(Nguoi) AS Nguoi, COUNT(*) AS SoTaiKhoan,
                       STRING_AGG(UserName, N', ') AS TaiKhoan
                FROM dbo.HT_DADONVI_XEMTATCA_LS GROUP BY Lan ORDER BY MIN(Ngay) DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    IF @HD = 'PHUCHOI'
    BEGIN
        DECLARE @LanCu uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.Lan'));
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_DADONVI_XEMTATCA_LS WHERE Lan = @LanCu AND HanhDong = 'AP') THROW 52383, N'Không tìm thấy lần bỏ «xem tất cả» này.', 1;
        DECLARE @LanPH uniqueidentifier = NEWID();
        BEGIN TRAN;
        INSERT dbo.HT_DADONVI_XEMTATCA_LS (Lan, HanhDong, TaiKhoanDonViId, TaiKhoanId, UserName, DonViId, XemTatCaCu, XemTatCaMoi, GhiChu, Nguoi)
        SELECT @LanPH, 'PHUCHOI', l.TaiKhoanDonViId, l.TaiKhoanId, l.UserName, l.DonViId, m.IsXemTatCa, l.XemTatCaCu,
               N'Phục hồi lần ' + CAST(@LanCu AS nvarchar(36)), @Nguoi
        FROM dbo.HT_DADONVI_XEMTATCA_LS l JOIN dbo.TAIKHOAN_DONVI m ON m.Id = l.TaiKhoanDonViId
        WHERE l.Lan = @LanCu AND l.HanhDong = 'AP';
        UPDATE m SET IsXemTatCa = l.XemTatCaCu, NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.TAIKHOAN_DONVI m JOIN dbo.HT_DADONVI_XEMTATCA_LS l ON l.TaiKhoanDonViId = m.Id
        WHERE l.Lan = @LanCu AND l.HanhDong = 'AP';
        DECLARE @SoPH int = @@ROWCOUNT;
        COMMIT;
        SELECT (SELECT @LanPH AS Lan, @SoPH AS SoTaiKhoan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- XEM / AP: danh sách tài khoản sẽ bỏ «xem tất cả» ---------- */
    DECLARE @TatCa bit = ISNULL(TRY_CONVERT(bit, JSON_VALUE(@ThamSo, '$.TatCa')), 0),
            @DaDeployBE bit = ISNULL(TRY_CONVERT(bit, JSON_VALUE(@ThamSo, '$.DaDeployBE')), 0),
            @ChoPhepCheo bit = ISNULL(TRY_CONVERT(bit, JSON_VALUE(@ThamSo, '$.ChoPhepCheo')), 0);
    DECLARE @DonVi TABLE (Id uniqueidentifier PRIMARY KEY);
    INSERT @DonVi SELECT DISTINCT TRY_CONVERT(uniqueidentifier, value) FROM OPENJSON(@ThamSo, '$.DonVi') WHERE TRY_CONVERT(uniqueidentifier, value) IS NOT NULL;
    IF @TatCa = 0 AND NOT EXISTS (SELECT 1 FROM @DonVi) THROW 52384, N'Chọn đơn vị (DonVi) hoặc TatCa = 1.', 1;
    DECLARE @Giu TABLE (U nvarchar(256) PRIMARY KEY);
    INSERT @Giu SELECT DISTINCT LOWER(LTRIM(RTRIM(value))) FROM OPENJSON(@ThamSo, '$.Giu') WHERE NULLIF(LTRIM(RTRIM(value)), '') IS NOT NULL;
    IF NOT EXISTS (SELECT 1 FROM @Giu) INSERT @Giu VALUES (N'ceo'), (N'admin');
    DECLARE @Co4b bit = CASE WHEN OBJECT_ID('dbo.fn_RLS_DuAn') IS NOT NULL THEN 1 ELSE 0 END;

    DECLARE @Ds TABLE (TkDvId uniqueidentifier PRIMARY KEY, TaiKhoanId uniqueidentifier, UserName nvarchar(256), DonViId uniqueidentifier,
                       HoatDong bit, CoHoSo bit, HoSoKhacDonVi bit, DuAnCheo int, ViecCheo int);
    INSERT @Ds
    SELECT m.Id, t.Id, t.UserName, m.DonViId, CAST(ISNULL(t.IsActived, 0) AS bit),
           CAST(CASE WHEN t.NhanSuId IS NULL THEN 0 ELSE 1 END AS bit),
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.Id = t.NhanSuId AND n.DonViId IS NOT NULL AND n.DonViId <> m.DonViId) THEN 1 ELSE 0 END AS bit),
           (SELECT COUNT(DISTINCT p.DuAnId) FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = p.DuAnId
             WHERE p.NhanSuId = t.Id AND ISNULL(p.IsDeleted, 0) = 0 AND ISNULL(a.IsDeleted, 0) = 0 AND a.DonViId IS NOT NULL AND a.DonViId <> m.DonViId),
           (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v
             WHERE v.NguoiThucHienId = t.Id AND ISNULL(v.IsDeleted, 0) = 0 AND v.DonViId IS NOT NULL AND v.DonViId <> m.DonViId)
    FROM dbo.TAIKHOAN_DONVI m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId
    WHERE m.IsXemTatCa = 1 AND m.IsActived = 1 AND ISNULL(t.IsDeleted, 0) = 0
      AND (@TatCa = 1 OR m.DonViId IN (SELECT Id FROM @DonVi))
      AND LOWER(t.UserName) NOT IN (SELECT U FROM @Giu);

    DECLARE @SoCheo int = (SELECT COUNT(*) FROM @Ds WHERE DuAnCheo > 0 OR ViecCheo > 0);
    DECLARE @Lan uniqueidentifier = NULL, @Chan nvarchar(1000) = NULL;
    IF @HD = 'AP'
    BEGIN
        IF @DaDeployBE = 0
            SET @Chan = N'Chưa xác nhận đã deploy BE (KetNoiSql — kết nối tự mở mang người gọi). Chưa deploy mà bỏ «xem tất cả» thì Sổ lương / thuế / chi lương vẫn thấy dữ liệu đơn vị khác.';
        ELSE IF @SoCheo > 0 AND @Co4b = 0 AND @ChoPhepCheo = 0
            SET @Chan = CAST(@SoCheo AS nvarchar(10)) + N' tài khoản đang được phân công dự án / việc ở đơn vị khác — bỏ «xem tất cả» khi chưa có Đợt 4b (lọc dự án theo phân công) thì họ mất dự án / việc đó. Làm 4b trước hoặc ChoPhepCheo = 1 khi chủ dự án đồng ý.';
        IF @Chan IS NULL AND EXISTS (SELECT 1 FROM @Ds)
        BEGIN
            SET @Lan = NEWID();
            BEGIN TRAN;
            INSERT dbo.HT_DADONVI_XEMTATCA_LS (Lan, HanhDong, TaiKhoanDonViId, TaiKhoanId, UserName, DonViId, XemTatCaCu, XemTatCaMoi, GhiChu, Nguoi)
            SELECT @Lan, 'AP', d.TkDvId, d.TaiKhoanId, d.UserName, d.DonViId, 1, 0,
                   CASE WHEN d.DuAnCheo + d.ViecCheo > 0 THEN N'Phân công chéo: ' + CAST(d.DuAnCheo AS nvarchar(10)) + N' dự án, ' + CAST(d.ViecCheo AS nvarchar(10)) + N' việc' END, @Nguoi
            FROM @Ds d;
            UPDATE m SET IsXemTatCa = 0, NgaySua = GETDATE(), NguoiSua = @Nguoi
            FROM dbo.TAIKHOAN_DONVI m JOIN @Ds d ON d.TkDvId = m.Id;
            COMMIT;
        END
    END

    SELECT (SELECT @HD AS HanhDong, @Lan AS Lan, @Chan AS BiChan, @Co4b AS CoDot4b, @SoCheo AS SoTaiKhoanPhanCongCheo,
                   (SELECT COUNT(*) FROM @Ds) AS SoTaiKhoan,
                   (SELECT STRING_AGG(U, N', ') FROM @Giu) AS Giu,
                   JSON_QUERY(ISNULL((SELECT d.UserName, dv.TenGoi AS DonVi, d.HoatDong, d.CoHoSo, d.HoSoKhacDonVi, d.DuAnCheo, d.ViecCheo
                                      FROM @Ds d LEFT JOIN dbo.DM_DONVI dv ON dv.Id = d.DonViId
                                      ORDER BY dv.TenGoi, d.UserName FOR JSON PATH), '[]')) AS TaiKhoan
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

CREATE OR ALTER FUNCTION dbo.fn_HT_UYQUYEN_LaQuanTri(@UserId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @UserId AND IsDeleted = 0 AND IsActived = 1 AND (LOWER(LTRIM(RTRIM(UserName))) = 'ceo' OR dbo.fn_HT_LaQuanTriHeThong(UserName) = 1))
                THEN 1 ELSE 0 END;
END
GO

/* Lấy thông báo của CHÍNH tài khoản đang đăng nhập.
   RS1 tổng quan · RS2 ghi chú phiên bản (HETHONG_HUONGDAN nhóm «Bản cập nhật») · RS3 chức năng mới chưa xem · RS4 chức năng được cấp 30 ngày gần đây */
CREATE OR ALTER PROCEDURE dbo.sp_HT_ThongBaoCapNhat_Lay
    @UserName NVARCHAR(256),
    @PhienBan VARCHAR(40) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @UserId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @UserName AND IsDeleted = 0);
    IF @UserId IS NULL THROW 51901, N'Không tìm thấy tài khoản.', 1;
    IF dbo.fn_HT_PhienBan_Khoa(@PhienBan) IS NULL SET @PhienBan = NULL;

    DECLARE @Menu TABLE (ControllerName VARCHAR(200) PRIMARY KEY, Controller VARCHAR(200), Action VARCHAR(200), TenGoi NVARCHAR(500), TenNhom NVARCHAR(500), NhomSort INT, Sort INT);
    INSERT @Menu SELECT DISTINCT LOWER(ControllerName), Controller, Action, TenGoi, TenNhom, NhomSort, Sort FROM dbo.fn_HT_ThongBao_MenuHieuLuc(@UserId);
    DECLARE @AnhChup NVARCHAR(MAX) = ',' + ISNULL((SELECT STRING_AGG(CAST(ControllerName AS NVARCHAR(MAX)), ',') WITHIN GROUP (ORDER BY ControllerName) FROM @Menu), '') + ',';

    DECLARE @LanDau BIT = 0;
    IF NOT EXISTS (SELECT 1 FROM dbo.HT_THONGBAO_CAPNHAT WHERE UserName = @UserName)
    BEGIN
        -- lần đầu: chụp menu hiện tại (không báo cả trăm màn là «mới»); phiên bản để NULL → sẽ thấy «Có gì mới» của bản đang chạy
        INSERT dbo.HT_THONGBAO_CAPNHAT (UserName, TaiKhoanId, MenuDaBiet, NgayCapNhatMenu) VALUES (@UserName, @UserId, @AnhChup, GETDATE());
        SET @LanDau = 1;
    END

    DECLARE @DaXem VARCHAR(40), @MenuDaBiet NVARCHAR(MAX);
    SELECT @DaXem = PhienBanDaXem, @MenuDaBiet = ISNULL(MenuDaBiet, N',') FROM dbo.HT_THONGBAO_CAPNHAT WHERE UserName = @UserName;
    DECLARE @KhoaHienTai VARCHAR(20) = dbo.fn_HT_PhienBan_Khoa(@PhienBan), @KhoaDaXem VARCHAR(20) = dbo.fn_HT_PhienBan_Khoa(@DaXem);
    DECLARE @CoPhienBanMoi BIT = CASE WHEN @PhienBan IS NOT NULL AND ISNULL(@DaXem, '') <> @PhienBan THEN 1 ELSE 0 END;

    SELECT M.*, HD.Ma AS HuongDanMa, HD.TieuDe AS HuongDanTieuDe
    INTO #Moi
    FROM @Menu M
    OUTER APPLY (SELECT TOP 1 H.Ma, H.TieuDe FROM dbo.HETHONG_HUONGDAN H
                 CROSS APPLY STRING_SPLIT(ISNULL(H.ViTri, N''), ',') S
                 WHERE H.IsDeleted = 0 AND ISNULL(H.Nhom, N'') <> N'Bản cập nhật'
                   AND (LOWER(LTRIM(RTRIM(S.value))) IN (LOWER(M.Controller), '/' + LOWER(M.Controller), LOWER(M.ControllerName), '/' + LOWER(M.Controller) + '/index')
                        OR LOWER(LTRIM(RTRIM(S.value))) LIKE '/' + LOWER(M.Controller) + '/%')
                 -- khớp đúng màn (ThongTinNhanSu) trước khớp một trang con (/ThongTinNhanSu/DiemDanhGia)
                 ORDER BY CASE WHEN LOWER(LTRIM(RTRIM(S.value))) LIKE '/' + LOWER(M.Controller) + '/%'
                                AND LOWER(LTRIM(RTRIM(S.value))) <> '/' + LOWER(M.Controller) + '/index' THEN 1 ELSE 0 END, H.ThuTu, H.TieuDe) HD
    WHERE @MenuDaBiet NOT LIKE N'%,' + M.ControllerName + N',%';

    -- RS1
    SELECT @PhienBan AS PhienBanHienTai, @DaXem AS PhienBanDaXem, @CoPhienBanMoi AS CoPhienBanMoi, @LanDau AS LanDau,
           (SELECT COUNT(*) FROM #Moi) AS SoChucNangMoi,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @UserId AND (UserName = 'ceo' OR dbo.fn_HT_LaQuanTriHeThong(UserName) = 1)) THEN 1 ELSE 0 END AS BIT) AS DuocSuaGhiChu;

    -- RS2: chưa xem → các bản (khoá đã xem, khoá hiện tại] (tối đa 5, mới nhất trước); đã xem → bản đang chạy (xem lại)
    SELECT TOP 5 H.Ma, H.TieuDe, H.MoTa, H.NoiDung, dbo.fn_HT_PhienBan_Khoa(H.Ma) AS Khoa,
           CAST(CASE WHEN @CoPhienBanMoi = 1 THEN 1 ELSE 0 END AS BIT) AS ChuaXem, ISNULL(H.NgaySua, H.NgayTao) AS NgayCapNhat
    FROM dbo.HETHONG_HUONGDAN H
    WHERE H.IsDeleted = 0 AND H.Nhom = N'Bản cập nhật' AND H.Ma LIKE 'phien-ban-%'
      AND dbo.fn_HT_PhienBan_Khoa(H.Ma) IS NOT NULL
      AND (@KhoaHienTai IS NULL OR dbo.fn_HT_PhienBan_Khoa(H.Ma) <= @KhoaHienTai)
      AND (@CoPhienBanMoi = 0 OR @KhoaDaXem IS NULL OR dbo.fn_HT_PhienBan_Khoa(H.Ma) > @KhoaDaXem)
    ORDER BY dbo.fn_HT_PhienBan_Khoa(H.Ma) DESC;
    -- (FE: chưa xem lần đầu (@DaXem NULL) chỉ hiện bản mới nhất; danh sách trả tối đa 5 bản)

    -- RS3
    SELECT ControllerName, TenGoi, TenNhom,
           '/' + Controller + CASE WHEN ISNULL(Action, '') IN ('', 'index') THEN '' ELSE '/' + Action END AS Url,
           HuongDanMa, HuongDanTieuDe
    FROM #Moi ORDER BY NhomSort, Sort, TenGoi;

    -- RS4: chức năng đã được báo trong 30 ngày (xem lại trong chuông) — chỉ màn vẫn còn quyền
    SELECT TOP 20 L.ControllerName, M.TenGoi, M.TenNhom,
           '/' + M.Controller + CASE WHEN ISNULL(M.Action, '') IN ('', 'index') THEN '' ELSE '/' + M.Action END AS Url, L.Ngay
    FROM (SELECT ControllerName, MAX(Ngay) Ngay FROM dbo.HT_THONGBAO_CAPNHAT_LS
          WHERE UserName = @UserName AND Loai = 'CHUCNANG' AND Ngay >= DATEADD(DAY, -30, GETDATE()) GROUP BY ControllerName) L
    JOIN @Menu M ON M.ControllerName = L.ControllerName
    ORDER BY L.Ngay DESC;

    -- RS5: lịch sử phiên bản (mọi ghi chú phiên bản đã phát hành ≤ bản đang chạy, mới nhất trước)
    SELECT TOP 30 H.Ma, H.TieuDe, H.MoTa, dbo.fn_HT_PhienBan_Khoa(H.Ma) AS Khoa, ISNULL(H.NgaySua, H.NgayTao) AS NgayCapNhat
    FROM dbo.HETHONG_HUONGDAN H
    WHERE H.IsDeleted = 0 AND H.Nhom = N'Bản cập nhật' AND H.Ma LIKE 'phien-ban-%' AND dbo.fn_HT_PhienBan_Khoa(H.Ma) IS NOT NULL
      AND (@KhoaHienTai IS NULL OR dbo.fn_HT_PhienBan_Khoa(H.Ma) <= @KhoaHienTai)
    ORDER BY dbo.fn_HT_PhienBan_Khoa(H.Ma) DESC;
END
GO
