/* 02/12/2026 — HOÀN TÁC: trả sp_HR_LUONG_TrinhDuyet về như cũ (ceo HOẶC người đang có quyền duyệt quản lý danh sách) — không làm đổi chức năng đang có. «Chỉ ceo thấy tab» áp ở giao diện. DEV + PROD. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_TrinhDuyet
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER),
            @GC NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.GhiChu'))), N''),
            @LaCeo BIT = CASE WHEN LOWER(LTRIM(RTRIM(ISNULL(@Nguoi, N'')))) = N'ceo' THEN 1 ELSE 0 END,
            @LaND BIT = dbo.fn_HR_LUONG_LaNguoiDuyet(@Nguoi), @Lan UNIQUEIDENTIFIER = NEWID(), @Moi UNIQUEIDENTIFIER = NULL,
            @BatDau DATETIME = DATEADD(SECOND, -1, GETDATE()), @Gui BIT = 0;   -- @Gui: lượt ghi này có xếp thư → trả «Thu» để C# gửi
    DECLARE @R TABLE (Id UNIQUEIDENTIFIER, Nam INT, Thang INT, Loai VARCHAR(10), TrangThai VARCHAR(10), NguoiTrinh NVARCHAR(100), GhiChu NVARCHAR(1000));

    /* ---------- quản lý người duyệt + email mặc định (ceo hoặc người duyệt) ---------- */
    IF @HD IN ('ND_LUU', 'ND_XOA', 'ND_PHUCHOI', 'CH_LUU')
    BEGIN
        IF @LaND = 0 THROW 51301, N'Chỉ ceo hoặc người đang có quyền duyệt lương được quản lý danh sách người duyệt.', 1;
        DECLARE @U NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.UserName'))), N''), @Em NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.Email'))), N''),
                @Tt INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.ThuTu') AS INT), @Ac BIT = TRY_CAST(JSON_VALUE(@ThamSo, '$.IsActive') AS BIT),
                @NdId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NguoiDuyetId') AS UNIQUEIDENTIFIER), @Cu NVARCHAR(MAX), @Mo NVARCHAR(MAX);
        BEGIN TRAN;
        IF @HD = 'CH_LUU'
        BEGIN
            IF @Em IS NULL OR @Em NOT LIKE N'%_@_%._%' THROW 51302, N'Email mặc định không hợp lệ.', 1;
            SELECT @Cu = (SELECT Khoa, GiaTri FROM dbo.HR_LUONG_DUYET_CAUHINH WHERE Khoa = 'EmailMacDinh' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE dbo.HR_LUONG_DUYET_CAUHINH SET GiaTri = @Em, NguoiSua = @Nguoi, NgaySua = GETDATE() WHERE Khoa = 'EmailMacDinh';
            INSERT dbo.HR_LUONG_NGUOIDUYET_LS (LanId, Bang, RefKey, ThaoTac, SnapCu, SnapMoi, LyDo, Nguoi)
            VALUES (@Lan, 'CH', 'EmailMacDinh', 'SUA', @Cu, (SELECT Khoa = 'EmailMacDinh', GiaTri = @Em FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @GC, @Nguoi);
        END
        ELSE IF @HD = 'ND_LUU'
        BEGIN
            IF @U IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @U AND ISNULL(IsDeleted, 0) = 0) THROW 51303, N'Chọn tài khoản người duyệt (tài khoản phải có trong hệ thống).', 1;
            IF @Em IS NOT NULL AND @Em NOT LIKE N'%_@_%._%' THROW 51302, N'Email không hợp lệ.', 1;
            IF @NdId IS NULL SELECT @NdId = Id FROM dbo.HR_LUONG_NGUOIDUYET WHERE UserName = @U AND IsDeleted = 0;
            IF @NdId IS NULL
            BEGIN
                SET @NdId = NEWID();
                INSERT dbo.HR_LUONG_NGUOIDUYET (Id, UserName, Email, ThuTu, IsActive, GhiChu, NguoiTao) VALUES (@NdId, @U, @Em, ISNULL(@Tt, 1), ISNULL(@Ac, 1), @GC, @Nguoi);
                INSERT dbo.HR_LUONG_NGUOIDUYET_LS (LanId, Bang, RefKey, ThaoTac, SnapMoi, LyDo, Nguoi)
                SELECT @Lan, 'ND', CAST(@NdId AS NVARCHAR(50)), 'THEM', (SELECT d.UserName, d.Email, d.ThuTu, d.IsActive, d.GhiChu FROM dbo.HR_LUONG_NGUOIDUYET d WHERE d.Id = @NdId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @GC, @Nguoi;
            END
            ELSE
            BEGIN
                SELECT @Cu = (SELECT d.UserName, d.Email, d.ThuTu, d.IsActive, d.GhiChu FROM dbo.HR_LUONG_NGUOIDUYET d WHERE d.Id = @NdId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                UPDATE dbo.HR_LUONG_NGUOIDUYET SET UserName = @U, Email = @Em, ThuTu = ISNULL(@Tt, ThuTu), IsActive = ISNULL(@Ac, IsActive), GhiChu = COALESCE(@GC, GhiChu), NguoiSua = @Nguoi, NgaySua = GETDATE() WHERE Id = @NdId;
                INSERT dbo.HR_LUONG_NGUOIDUYET_LS (LanId, Bang, RefKey, ThaoTac, SnapCu, SnapMoi, LyDo, Nguoi)
                SELECT @Lan, 'ND', CAST(@NdId AS NVARCHAR(50)), 'SUA', @Cu, (SELECT d.UserName, d.Email, d.ThuTu, d.IsActive, d.GhiChu FROM dbo.HR_LUONG_NGUOIDUYET d WHERE d.Id = @NdId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @GC, @Nguoi;
            END
        END
        ELSE IF @HD = 'ND_XOA'
        BEGIN
            IF @NdId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_NGUOIDUYET WHERE Id = @NdId AND IsDeleted = 0) THROW 51304, N'Không thấy người duyệt.', 1;
            INSERT dbo.HR_LUONG_NGUOIDUYET_LS (LanId, Bang, RefKey, ThaoTac, SnapCu, LyDo, Nguoi)
            SELECT @Lan, 'ND', CAST(@NdId AS NVARCHAR(50)), 'XOA', (SELECT d.UserName, d.Email, d.ThuTu, d.IsActive, d.GhiChu FROM dbo.HR_LUONG_NGUOIDUYET d WHERE d.Id = @NdId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @GC, @Nguoi;
            UPDATE dbo.HR_LUONG_NGUOIDUYET SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE() WHERE Id = @NdId;
        END
        ELSE   -- ND_PHUCHOI {LanId}: trả mọi thay đổi của 1 lần về bản trước
        BEGIN
            DECLARE @PL UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.LanId') AS UNIQUEIDENTIFIER);
            IF NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_NGUOIDUYET_LS WHERE LanId = @PL AND DaPhucHoi = 0) THROW 51305, N'Lần thay đổi không có hoặc đã phục hồi.', 1;
            -- người duyệt
            UPDATE d SET UserName = JSON_VALUE(l.SnapCu, '$.UserName'), Email = JSON_VALUE(l.SnapCu, '$.Email'), ThuTu = ISNULL(TRY_CAST(JSON_VALUE(l.SnapCu, '$.ThuTu') AS INT), d.ThuTu),
                         IsActive = ISNULL(TRY_CAST(JSON_VALUE(l.SnapCu, '$.IsActive') AS BIT), 1), GhiChu = JSON_VALUE(l.SnapCu, '$.GhiChu'), IsDeleted = 0, NguoiSua = @Nguoi, NgaySua = GETDATE()
            FROM dbo.HR_LUONG_NGUOIDUYET d JOIN dbo.HR_LUONG_NGUOIDUYET_LS l ON l.Bang = 'ND' AND l.RefKey = CAST(d.Id AS NVARCHAR(50))
            WHERE l.LanId = @PL AND l.ThaoTac IN ('SUA', 'XOA');
            UPDATE d SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE()
            FROM dbo.HR_LUONG_NGUOIDUYET d JOIN dbo.HR_LUONG_NGUOIDUYET_LS l ON l.Bang = 'ND' AND l.RefKey = CAST(d.Id AS NVARCHAR(50))
            WHERE l.LanId = @PL AND l.ThaoTac = 'THEM';
            UPDATE c SET GiaTri = JSON_VALUE(l.SnapCu, '$.GiaTri'), NguoiSua = @Nguoi, NgaySua = GETDATE()
            FROM dbo.HR_LUONG_DUYET_CAUHINH c JOIN dbo.HR_LUONG_NGUOIDUYET_LS l ON l.Bang = 'CH' AND l.RefKey = c.Khoa WHERE l.LanId = @PL;
            UPDATE dbo.HR_LUONG_NGUOIDUYET_LS SET DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE LanId = @PL;
            INSERT dbo.HR_LUONG_NGUOIDUYET_LS (LanId, Bang, RefKey, ThaoTac, LyDo, Nguoi) VALUES (@Lan, 'ND', CAST(@PL AS NVARCHAR(50)), 'PHUCHOI', ISNULL(@GC, N'Phục hồi lần thay đổi'), @Nguoi);
        END
        COMMIT;
        SET @HD = 'DS';
    END

    /* ---------- trình duyệt / đề nghị mở khoá ---------- */
    IF @HD IN ('TRINH', 'MOKHOA')
    BEGIN
        IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 51310, N'Thiếu tháng / năm.', 1;
        DECLARE @Loai VARCHAR(10) = CASE WHEN @HD = 'TRINH' THEN 'DUYET' ELSE 'MOKHOA' END,
                @DaChi BIT = dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang), @DaDuyet BIT = dbo.fn_HR_LUONG_DaDuyet(@Nam, @Thang);
        IF EXISTS (SELECT 1 FROM dbo.HR_LUONG_TRINHDUYET WHERE Nam = @Nam AND Thang = @Thang AND Loai = @Loai AND TrangThai = 'CHO')
            THROW 51311, N'Tháng này đang có một lượt chờ duyệt — chờ người duyệt xử lý hoặc huỷ lượt đó.', 1;
        IF @Loai = 'DUYET'
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0) THROW 51312, N'Tháng chưa có bảng lương — lưu bảng lương tháng trước khi trình.', 1;
            IF @DaChi = 1 THROW 51313, N'Tháng đã chi trả (đã khoá) — không trình lại; cần sửa thì gửi đề nghị mở khoá.', 1;
            IF @DaDuyet = 1 THROW 51314, N'Bảng lương tháng đã được duyệt — cần sửa thì gửi đề nghị mở khoá.', 1;
        END
        ELSE
        BEGIN
            IF @DaChi = 0 AND @DaDuyet = 0 THROW 51315, N'Tháng đang mở sửa — không cần mở khoá.', 1;
            IF @GC IS NULL THROW 51316, N'Ghi lý do đề nghị mở khoá (lưu vết).', 1;
        END
        DECLARE @Tom NVARCHAR(MAX) = (SELECT
            SoNV = (SELECT COUNT(*) FROM dbo.HR_BANGLUONG_THANG b WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0),
            TongNV = (SELECT SUM(ISNULL(b.ThucLinh, 0)) FROM dbo.HR_BANGLUONG_THANG b WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0),
            SoCTV = (SELECT COUNT(*) FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0),
            TongCTV = (SELECT SUM(ISNULL(k.TongThucLanh, 0)) FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0),
            DaChi = @DaChi
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SET @Moi = NEWID();
        BEGIN TRAN;
        INSERT dbo.HR_LUONG_TRINHDUYET (Id, Nam, Thang, Loai, TrangThai, NguoiTrinh, GhiChu, TomTat) VALUES (@Moi, @Nam, @Thang, @Loai, 'CHO', @Nguoi, @GC, @Tom);
        INSERT dbo.HR_LUONG_TRINHDUYET_LS (TrinhId, Nam, Thang, HanhDong, GhiChu, Nguoi) VALUES (@Moi, @Nam, @Thang, @HD, @GC, @Nguoi);
        COMMIT;
        IF @LaCeo = 1 BEGIN SET @Id = @Moi; SET @HD = 'DUYET'; SET @GC = N'ceo thực hiện trực tiếp (không qua quy trình)'; END
        ELSE
        BEGIN   -- báo người duyệt
            DECLARE @Url NVARCHAR(500) = N'/KeToan/SoLuong?sbph=ketoan&sheet=ns3341&nam=' + CAST(@Nam AS NVARCHAR(4)) + N'&thang=' + CAST(@Thang AS NVARCHAR(2)) + N'&duyet=1',
                    @TD NVARCHAR(300) = CASE WHEN @Loai = 'DUYET' THEN N'Trình duyệt bảng lương tháng ' ELSE N'Đề nghị mở khoá lương tháng ' END + CAST(@Thang AS NVARCHAR(2)) + N'/' + CAST(@Nam AS NVARCHAR(4)),
                    @Nd NVARCHAR(2000);
            SET @Nd = @Nguoi + CASE WHEN @Loai = 'DUYET' THEN N' đã rà soát và trình bảng lương tháng ' ELSE N' đề nghị mở khoá để sửa lương tháng ' END + CAST(@Thang AS NVARCHAR(2)) + N'/' + CAST(@Nam AS NVARCHAR(4)) + N'.'
                    + CHAR(10) + N'Nhân viên: ' + ISNULL(JSON_VALUE(@Tom, '$.SoNV'), N'0') + N' người · thực lĩnh ' + ISNULL(FORMAT(TRY_CAST(JSON_VALUE(@Tom, '$.TongNV') AS DECIMAL(18,0)), 'N0', 'vi-VN'), N'0')
                    + N' · CTV/khoán: ' + ISNULL(JSON_VALUE(@Tom, '$.SoCTV'), N'0') + N' dòng · ' + ISNULL(FORMAT(TRY_CAST(JSON_VALUE(@Tom, '$.TongCTV') AS DECIMAL(18,0)), 'N0', 'vi-VN'), N'0') + N'.'
                    + CASE WHEN @GC IS NOT NULL THEN CHAR(10) + N'Ghi chú: ' + @GC ELSE N'' END
                    + CHAR(10) + N'Thẩm quyền tiếp theo: Người duyệt lương (ceo / người được ủy quyền) mở Sổ lương kiểm tra → Phê duyệt hoặc Trả lại (ghi lý do).';
            DECLARE @NdDs TABLE (U NVARCHAR(100)); INSERT @NdDs SELECT N'ceo' UNION SELECT d.UserName FROM dbo.HR_LUONG_NGUOIDUYET d WHERE d.IsDeleted = 0 AND d.IsActive = 1;
            DECLARE @u1 NVARCHAR(100);
            DECLARE cu CURSOR LOCAL FAST_FORWARD FOR SELECT U FROM @NdDs WHERE U <> @Nguoi;
            OPEN cu; FETCH NEXT FROM cu INTO @u1;
            WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_HR_LUONG_TrinhDuyet_Bao @Moi, @u1, @TD, @Nd, 'warn', @Url, @Nguoi; FETCH NEXT FROM cu INTO @u1; END
            CLOSE cu; DEALLOCATE cu;
            SET @HD = 'DS'; SET @Gui = 1;
        END
    END

    /* ---------- phê duyệt / trả lại / huỷ ---------- */
    IF @HD IN ('DUYET', 'TRALAI', 'HUY')
    BEGIN
        INSERT @R SELECT Id, Nam, Thang, Loai, TrangThai, NguoiTrinh, GhiChu FROM dbo.HR_LUONG_TRINHDUYET WHERE Id = @Id;
        IF NOT EXISTS (SELECT 1 FROM @R) THROW 51320, N'Không thấy lượt trình.', 1;
        IF NOT EXISTS (SELECT 1 FROM @R WHERE TrangThai = 'CHO') THROW 51321, N'Lượt trình này đã được xử lý.', 1;
        IF @HD IN ('DUYET', 'TRALAI') AND @LaND = 0 THROW 51322, N'Bạn không có quyền duyệt lương (người duyệt: ceo hoặc người được ủy quyền trong Quản lý nhân sự).', 1;
        IF @HD = 'HUY' AND @LaND = 0 AND NOT EXISTS (SELECT 1 FROM @R WHERE NguoiTrinh = @Nguoi) THROW 51323, N'Chỉ người trình hoặc người duyệt được huỷ lượt trình.', 1;
        IF @HD = 'TRALAI' AND @GC IS NULL THROW 51324, N'Ghi lý do trả lại để người lập kiểm tra khắc phục.', 1;
        SELECT @Nam = Nam, @Thang = Thang FROM @R;
        DECLARE @LoaiR VARCHAR(10) = (SELECT Loai FROM @R), @NgTrinh NVARCHAR(100) = (SELECT NguoiTrinh FROM @R);
        BEGIN TRAN;
        UPDATE dbo.HR_LUONG_TRINHDUYET SET TrangThai = CASE @HD WHEN 'DUYET' THEN 'DADUYET' WHEN 'TRALAI' THEN 'TRALAI' ELSE 'HUY' END,
               NguoiXuLy = @Nguoi, NgayXuLy = GETDATE(), LyDo = @GC, TuDong = CASE WHEN @LaCeo = 1 AND NguoiTrinh = @Nguoi AND @HD = 'DUYET' THEN 1 ELSE 0 END
        WHERE Id = @Id;
        INSERT dbo.HR_LUONG_TRINHDUYET_LS (TrinhId, Nam, Thang, HanhDong, GhiChu, Nguoi) VALUES (@Id, @Nam, @Thang, @HD, @GC, @Nguoi);
        IF @HD = 'DUYET' AND @LoaiR = 'DUYET'
        BEGIN   -- chốt: dòng bảng lương tháng → 2 (job / tính lại bỏ qua, Sổ lương khoá sửa)
            INSERT dbo.HR_LUONG_TTDUYET_LS (BangLuongId, Nam, Thang, TrangThaiCu, TrangThaiMoi, Nguon, Nguoi)
            SELECT b.Id, b.Nam, b.Thang, b.TrangThaiDuyet, 2, N'duyet-luong', @Nguoi FROM dbo.HR_BANGLUONG_THANG b
            WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.TrangThaiDuyet, 0) < 2;
            UPDATE dbo.HR_BANGLUONG_THANG SET TrangThaiDuyet = 2 WHERE Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(TrangThaiDuyet, 0) < 2;
        END
        IF @HD = 'DUYET' AND @LoaiR = 'MOKHOA'
        BEGIN   -- mở khoá: đã chi → kỳ mở sửa (2) + trả trạng thái dòng; đã duyệt → dòng về 1
            IF dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1
            BEGIN
                UPDATE dbo.HR_LUONG_KY_CHITRA SET TrangThai = 2, NguoiMoSua = @Nguoi, NgayMoSua = GETDATE(),
                       LyDoMoSua = LEFT(N'Duyệt đề nghị của ' + ISNULL(@NgTrinh, N'') + N': ' + ISNULL((SELECT GhiChu FROM @R), N''), 500) WHERE Nam = @Nam AND Thang = @Thang;
                INSERT dbo.HR_LUONG_KY_CHITRA_LS (Nam, Thang, HanhDong, GhiChu, Nguoi) VALUES (@Nam, @Thang, 'MOSUA', LEFT(N'Quy trình mở khoá — đề nghị của ' + ISNULL(@NgTrinh, N'') + N': ' + ISNULL((SELECT GhiChu FROM @R), N''), 500), @Nguoi);
                EXEC dbo.sp_HR_LUONG_KyChiTra_DongBoTrangThai @Nam, @Thang, 0, @Nguoi;
            END
            INSERT dbo.HR_LUONG_TTDUYET_LS (BangLuongId, Nam, Thang, TrangThaiCu, TrangThaiMoi, Nguon, Nguoi)
            SELECT b.Id, b.Nam, b.Thang, b.TrangThaiDuyet, 1, N'mokhoa-duyet', @Nguoi FROM dbo.HR_BANGLUONG_THANG b
            WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThaiDuyet = 2;
            UPDATE dbo.HR_BANGLUONG_THANG SET TrangThaiDuyet = 1 WHERE Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 AND TrangThaiDuyet = 2;
        END
        COMMIT;
        -- báo người trình (ceo tự làm thì không cần)
        IF @NgTrinh IS NOT NULL AND @NgTrinh <> @Nguoi AND @HD IN ('DUYET', 'TRALAI')
        BEGIN
            DECLARE @Url2 NVARCHAR(500) = N'/KeToan/SoLuong?sbph=ketoan&sheet=ns3341&nam=' + CAST(@Nam AS NVARCHAR(4)) + N'&thang=' + CAST(@Thang AS NVARCHAR(2)) + N'&duyet=1',
                    @TD2 NVARCHAR(300) = CASE WHEN @LoaiR = 'DUYET' THEN N'Bảng lương tháng ' ELSE N'Đề nghị mở khoá lương tháng ' END + CAST(@Thang AS NVARCHAR(2)) + N'/' + CAST(@Nam AS NVARCHAR(4))
                                         + CASE WHEN @HD = 'DUYET' THEN N' đã được phê duyệt' ELSE N' bị trả lại' END,
                    @Nd2 NVARCHAR(2000);
            SET @Nd2 = @Nguoi + CASE WHEN @HD = 'DUYET' THEN N' đã phê duyệt.' ELSE N' trả lại.' END + CASE WHEN @GC IS NOT NULL THEN CHAR(10) + CASE WHEN @HD = 'TRALAI' THEN N'Lý do: ' ELSE N'Ghi chú: ' END + @GC ELSE N'' END
                     + CHAR(10) + N'Thẩm quyền tiếp theo: ' + CASE WHEN @HD = 'TRALAI' THEN N'Người lập (' + @NgTrinh + N') vào Sổ lương kiểm tra, khắc phục rồi Trình duyệt lại.'
                                                                  WHEN @LoaiR = 'DUYET' THEN N'Kế toán chi lương theo bảng đã duyệt → bấm «Xác nhận chi trả» để khoá tháng.'
                                                                  ELSE N'Người lập sửa số liệu → Trình duyệt lại bảng lương tháng.' END;
            DECLARE @Md2 VARCHAR(10) = CASE WHEN @HD = 'DUYET' THEN 'info' ELSE 'bad' END;
            EXEC dbo.sp_HR_LUONG_TrinhDuyet_Bao @Id, @NgTrinh, @TD2, @Nd2, @Md2, @Url2, @Nguoi;
            SET @Gui = 1;
        END
        SET @HD = 'DS';
    END

    /* ---------- C# ghi kết quả gửi thư ---------- */
    IF @HD = 'THUKQ'
    BEGIN
        UPDATE t SET TrangThai = CASE WHEN j.Loi IS NULL THEN 'DAGUI' ELSE 'LOI' END, Loi = j.Loi, NgayGui = GETDATE()
        FROM dbo.HR_LUONG_THUGUI t JOIN OPENJSON(@ThamSo, '$.Thu') WITH (Id BIGINT '$.Id', Loi NVARCHAR(1000) '$.Loi') j ON j.Id = t.Id
        WHERE t.TrangThai = 'CHO';
        SELECT (SELECT Ok = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD NOT IN ('DS', 'LS') THROW 51330, N'Thao tác không hợp lệ.', 1;
    -- DS: trạng thái tháng + người duyệt + chờ duyệt của tôi + thư chờ gửi (C# đọc «Thu» để gửi)
    SELECT (SELECT Nam = @Nam, Thang = @Thang, LaCeo = @LaCeo, LaNguoiDuyet = @LaND, Toi = @Nguoi,
        DaDuyet = dbo.fn_HR_LUONG_DaDuyet(@Nam, @Thang), DaChi = dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang),
        KyMoSua = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_LUONG_KY_CHITRA WHERE Nam = @Nam AND Thang = @Thang AND TrangThai = 2) THEN 1 ELSE 0 END AS BIT),
        EmailMacDinh = (SELECT GiaTri FROM dbo.HR_LUONG_DUYET_CAUHINH WHERE Khoa = 'EmailMacDinh'),
        NguoiDuyet = JSON_QUERY(ISNULL((
            SELECT * FROM (
                SELECT NguoiDuyetId = NULL, UserName = N'ceo', HoTen = (SELECT TOP 1 LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')) FROM dbo.TAIKHOAN t WHERE t.UserName = N'ceo'),
                       EmailRieng = NULL, EmailNhan = dbo.fn_HR_LUONG_EmailNhan(N'ceo'), ThuTu = 0, IsActive = CAST(1 AS BIT), GhiChu = N'Luôn có quyền duyệt — thao tác của ceo thực hiện ngay', CoDinh = CAST(1 AS BIT)
                UNION ALL
                SELECT d.Id, d.UserName, (SELECT TOP 1 LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')) FROM dbo.TAIKHOAN t WHERE t.UserName = d.UserName),
                       d.Email, dbo.fn_HR_LUONG_EmailNhan(d.UserName), d.ThuTu, d.IsActive, d.GhiChu, CAST(0 AS BIT)
                FROM dbo.HR_LUONG_NGUOIDUYET d WHERE d.IsDeleted = 0) x ORDER BY x.ThuTu, x.UserName FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        Luot = JSON_QUERY(ISNULL((SELECT TOP 20 r.Id, r.Loai, r.TrangThai, r.NguoiTrinh, NgayTrinh = CONVERT(VARCHAR(16), r.NgayTrinh, 120), r.GhiChu, r.TomTat,
                                          r.NguoiXuLy, NgayXuLy = CONVERT(VARCHAR(16), r.NgayXuLy, 120), r.LyDo, r.TuDong
                                   FROM dbo.HR_LUONG_TRINHDUYET r WHERE r.Nam = @Nam AND r.Thang = @Thang ORDER BY r.NgayTrinh DESC FOR JSON PATH), '[]')),
        ChoToi = JSON_QUERY(ISNULL((SELECT r.Id, r.Nam, r.Thang, r.Loai, r.NguoiTrinh, NgayTrinh = CONVERT(VARCHAR(16), r.NgayTrinh, 120), r.GhiChu
                                    FROM dbo.HR_LUONG_TRINHDUYET r WHERE r.TrangThai = 'CHO' AND @LaND = 1 ORDER BY r.NgayTrinh FOR JSON PATH), '[]')),
        TaiKhoan = JSON_QUERY(ISNULL((SELECT t.UserName, HoTen = LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')), EmailHoSo = n.Email
                                      FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
                                      WHERE @HD = 'LS' AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 ORDER BY t.UserName FOR JSON PATH), '[]')),
        LichSuND = JSON_QUERY(ISNULL((SELECT TOP 100 l.LanId, l.Bang, l.ThaoTac, l.SnapCu, l.SnapMoi, l.LyDo, l.Nguoi, Ngay = CONVERT(VARCHAR(16), l.Ngay, 120), l.DaPhucHoi
                                      FROM dbo.HR_LUONG_NGUOIDUYET_LS l WHERE @HD = 'LS' ORDER BY l.Id DESC FOR JSON PATH), '[]')),
        Thu = JSON_QUERY(ISNULL((SELECT t.Id, t.Den, t.TieuDe, t.Html FROM dbo.HR_LUONG_THUGUI t WHERE @Gui = 1 AND t.TrangThai = 'CHO' AND t.NgayTao >= @BatDau FOR JSON PATH), '[]')),
        ThuGanDay = JSON_QUERY(ISNULL((SELECT TOP 10 t.NguoiNhan, t.Den, t.TieuDe, t.TrangThai, t.Loi, NgayTao = CONVERT(VARCHAR(16), t.NgayTao, 120)
                                       FROM dbo.HR_LUONG_THUGUI t JOIN dbo.HR_LUONG_TRINHDUYET r ON r.Id = t.TrinhId WHERE r.Nam = @Nam AND r.Thang = @Thang ORDER BY t.Id DESC FOR JSON PATH), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
