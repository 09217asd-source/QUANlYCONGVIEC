/* =====================================================================================================================
   15/12/2026 — BẢNG VINH DANH bản 4: «MƯA LỜI KHEN» TỪ BAN GIÁM ĐỐC (chủ dự án «thường xuyên có cơn mưa lời khen cho người được vinh danh (từ BGĐ)»)
   - Người khen «với tư cách Ban Giám đốc» = chức năng SYS_MENU riêng 'hr_vinhdanh_khenbgdcontroller' «Vinh danh · Lời khen Ban Giám đốc» (chỉ Xem),
     admin bật / tắt ở Phân quyền vai trò / từng người. Chủ dự án 15/12 «Ban Giám đốc thôi (bỏ Lê Thị Thu Hiền ra)» → cấp sẵn ceo, longdd, huongttt
     (phòng Ban Giám đốc, trừ hienltt); admin / nhóm «Admin · Toàn quyền» KHÔNG tự có (không phải người Ban Giám đốc).
   - HR_VINHDANH_CHUCMUNG.LaBgd: lời chúc của người BGĐ được đánh dấu (ghi lúc gửi) → bài hiện dải «Ban Giám đốc khen» + hiệu ứng mưa lời khen.
   - sp_HR_VinhDanh: lệnh mới «khen-loat» (BGĐ khen MỘT LẦN mọi bài 7 ngày qua chưa khen, tối đa 50); lời khen BGĐ báo chuông riêng
     «🌟 Ban Giám đốc khen bạn» (một chuông / người gửi / bài / ngày; bài Xuất sắc tháng báo mọi người trong danh sách); BGĐ được 200 lời / ngày (người khác 30);
     kết quả thêm SoKhenBgd, KhenBgdJson, ToiDaChuc, LaBgd trong ChucMungJson; dòng meta thêm LaBgd, DaKhen, ChoKhen.
   - sp_HR_VinhDanh_TuDong (5): mỗi ngày (trừ Chủ nhật) từ 9 giờ nhắc từng người BGĐ «n bài vinh danh mới đang chờ lời khen» (khoá vinhdanh-nhacbgd:<ngày>);
     tắt HT_CAUHINH_CHUNG VINHDANH_TUDONG {"NhacBgd":0}, đổi giờ {"GioNhacBgd":10}.
   Idempotent. ĐÃ CHẠY: DEV ✓ 15/12 · PROD ✓ 15/12 (chủ dự án «Chạy PROD»; md5 DEV = PROD sp_HR_VinhDanh A80632E9, sp_HR_VinhDanh_TuDong C808512D; PROD có chức năng: ceo, huongttt, longdd)
   PHỤC HỒI: DELETE dbo.HT_QUYEN_RIENG / dbo.PHANQUYEN / dbo.SYS_MENU WHERE ControllerName = 'hr_vinhdanh_khenbgdcontroller'; chạy DOCUMENTS/NhanSu/Luong/_saoluu_vinhdanh_truoc_khenbgd_15-12.sql (cột LaBgd để lại không hại; muốn bỏ:
     ALTER TABLE dbo.HR_VINHDANH_CHUCMUNG DROP CONSTRAINT DF_HR_VINHDANH_CHUCMUNG_LaBgd; ALTER TABLE dbo.HR_VINHDANH_CHUCMUNG DROP COLUMN LaBgd;)
   ===================================================================================================================== */
IF COL_LENGTH('dbo.HR_VINHDANH_CHUCMUNG', 'LaBgd') IS NULL
    ALTER TABLE dbo.HR_VINHDANH_CHUCMUNG ADD LaBgd bit NOT NULL CONSTRAINT DF_HR_VINHDANH_CHUCMUNG_LaBgd DEFAULT 0;
GO
/* chức năng SYS_MENU + cấp sẵn (HT_QUYEN_RIENG.MaThem, nhật ký _LS) */
SET NOCOUNT ON;
DECLARE @Ma varchar(100) = 'hr_vinhdanh_khenbgdcontroller';
DECLARE @Nhom uniqueidentifier = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'thongtinnhansu_diemdanhgiacontroller');
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma)
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES (@Ma, 'vinhdanh', 'khenbgd', N'Vinh danh · Lời khen Ban Giám đốc', @Nhom, 99, 1, 0, 0, 0, 0, 0, 1, 0);
DECLARE @Lo uniqueidentifier = NEWID(), @LyDo nvarchar(500) = N'Chủ dự án 15/12: lời khen vinh danh với tư cách Ban Giám đốc — chỉ Ban Giám đốc (bỏ Lê Thị Thu Hiền)';
DECLARE @Cap TABLE (TaiKhoanId uniqueidentifier, MaThemCu int NULL, MaBoCu int NULL, CoDong bit);
INSERT @Cap SELECT a.Id, r.MaThem, r.MaBo, CASE WHEN r.TaiKhoanId IS NULL THEN 0 ELSE 1 END
FROM dbo.TAIKHOAN a LEFT JOIN dbo.HT_QUYEN_RIENG r ON r.TaiKhoanId = a.Id AND r.ControllerName = @Ma
WHERE ISNULL(a.IsDeleted, 0) = 0 AND a.UserName IN ('ceo', 'longdd', 'huongttt') AND ISNULL(r.MaThem, 0) & 1 = 0;
INSERT dbo.HT_QUYEN_RIENG_LS (Id, Lo, TaiKhoanId, ControllerName, MaBoCu, MaBoMoi, LyDo, Nguoi, Luc, DaPhucHoi, MaThemCu, MaThemMoi)
SELECT NEWID(), @Lo, c.TaiKhoanId, @Ma, ISNULL(c.MaBoCu, 0), ISNULL(c.MaBoCu, 0), @LyDo, 'claude:vinhdanh-camxuc', GETDATE(), 0, ISNULL(c.MaThemCu, 0), ISNULL(c.MaThemCu, 0) | 1 FROM @Cap c;
UPDATE r SET MaThem = ISNULL(r.MaThem, 0) | 1, LyDo = @LyDo, NguoiSua = 'claude:vinhdanh-camxuc', NgaySua = GETDATE()
FROM dbo.HT_QUYEN_RIENG r JOIN @Cap c ON c.TaiKhoanId = r.TaiKhoanId AND c.CoDong = 1 WHERE r.ControllerName = @Ma;
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem)
SELECT c.TaiKhoanId, @Ma, 0, @LyDo, 'claude:vinhdanh-camxuc', GETDATE(), 1 FROM @Cap c WHERE c.CoDong = 0;
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_VinhDanh
    @iNguoi varchar(256), @iLenh varchar(20), @iId uniqueidentifier = NULL, @iChu nvarchar(400) = NULL,
    @iTrang int = 1, @iSoDong int = 15, @iCuaToi bit = 0,
    @iNhanSuId uniqueidentifier = NULL   -- 15/12 bản 2: bài của một người (hồ sơ nhân sự); @iCuaToi = 1 → của tôi (gồm cả bài Xuất sắc tháng có tên)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier, @tenMe nvarchar(300);
    SELECT @me = Id, @tenMe = LTRIM(RTRIM(CONCAT(HoLot, N' ', Ten))) FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 52301, N'Không xác định được tài khoản.', 1;
    DECLARE @ql bit = dbo.fn_HR_VinhDanh_QuanLy(@iNguoi);
    -- 15/12 bản 4 «mưa lời khen từ Ban Giám đốc»: chức năng SYS_MENU hr_vinhdanh_khenbgdcontroller (admin bật / tắt; cấp sẵn ceo, longdd, huongttt)
    DECLARE @bgd bit = ISNULL(dbo.fn_HT_CoChucNang(@iNguoi, 'hr_vinhdanh_khenbgdcontroller'), 0), @daKhen int = NULL;
    DECLARE @nb TABLE (BaiId uniqueidentifier, Nhan uniqueidentifier, PRIMARY KEY (BaiId, Nhan));
    SET @iLenh = LOWER(LTRIM(RTRIM(@iLenh)));
    DECLARE @loc uniqueidentifier = CASE WHEN @iCuaToi = 1 THEN @me END;
    IF @iNhanSuId IS NOT NULL
    BEGIN
        SELECT TOP 1 @loc = a.Id FROM dbo.TAIKHOAN a WHERE a.NhanSuId = @iNhanSuId AND ISNULL(a.IsDeleted, 0) = 0 ORDER BY ISNULL(a.IsActived, 0) DESC;
        IF @loc IS NULL SELECT TOP 1 @loc = a.Id FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU n ON n.Id = @iNhanSuId AND n.MaNhanSu IN (a.MaNV, a.UserName) WHERE ISNULL(a.IsDeleted, 0) = 0;
        IF @loc IS NULL SET @loc = '00000000-0000-0000-0000-000000000001';   -- không có tài khoản → không có bài
    END

    /* ---------- dang: bài từ một dòng chấm tay cộng điểm (gọi từ sp_DIEMTHANG_ChamTay; @iChu = tên tiêu chí) ---------- */
    IF @iLenh = 'dang'
    BEGIN
        INSERT dbo.HR_VINHDANH (Id, Loai, Khoa, TaiKhoanId, Nam, Thang, TieuDe, NoiDung, Diem, NguoiTao, NgayTao)
        SELECT NEWID(), 'CHAMTAY', CONCAT('chamtay:', CAST(c.Id AS varchar(36))), c.TaiKhoanId, c.Nam, c.Thang,
               LEFT(ISNULL(NULLIF(LTRIM(@iChu), N''), c.TieuChi), 300), NULLIF(LTRIM(c.GhiChu), N''), c.Diem, c.NguoiCham, GETDATE()
        FROM dbo.HR_DIEMTHANG_CHAMTAY c
        WHERE c.Id = @iId AND ISNULL(c.IsDeleted, 0) = 0 AND c.Diem > 0
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH v WHERE v.Khoa = CONCAT('chamtay:', CAST(c.Id AS varchar(36))));
        RETURN;
    END

    /* Bài đang thấy được (dùng cho mọi lệnh đọc / ghi theo bài) */
    DECLARE @bai TABLE (Id uniqueidentifier PRIMARY KEY, Loai varchar(10), TaiKhoanId uniqueidentifier, NguoiTao varchar(256), An bit);
    IF @iId IS NOT NULL
        INSERT @bai SELECT v.Id, v.Loai, v.TaiKhoanId, v.NguoiTao, v.An FROM dbo.HR_VINHDANH v
        WHERE v.Id = @iId
          AND (v.TaiKhoanId IS NULL OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = v.TaiKhoanId))
          AND (v.Loai <> 'CHAMTAY' OR EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG_CHAMTAY c WHERE v.Khoa = CONCAT('chamtay:', CAST(c.Id AS varchar(36))) AND ISNULL(c.IsDeleted, 0) = 0));

    /* ---------- camxuc: bấm lại cùng biểu tượng = bỏ ---------- */
    IF @iLenh = 'camxuc'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM @bai WHERE An = 0) THROW 52302, N'Không tìm thấy bài vinh danh.', 1;
        IF @iChu IS NULL OR @iChu COLLATE Latin1_General_BIN2 NOT IN (N'👍', N'❤️', N'😂', N'🎉', N'😮', N'😢', N'🙏', N'✅') THROW 52303, N'Biểu cảm không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_VINHDANH_CAMXUC WHERE BaiId = @iId AND TaiKhoanId = @me AND Ky COLLATE Latin1_General_BIN2 = @iChu COLLATE Latin1_General_BIN2)
            DELETE dbo.HR_VINHDANH_CAMXUC WHERE BaiId = @iId AND TaiKhoanId = @me;
        ELSE
        BEGIN
            DELETE dbo.HR_VINHDANH_CAMXUC WHERE BaiId = @iId AND TaiKhoanId = @me;
            INSERT dbo.HR_VINHDANH_CAMXUC (BaiId, TaiKhoanId, Ky) VALUES (@iId, @me, @iChu);
            SET @iLenh = 'bao';
        END
        IF @iLenh <> 'bao' BEGIN SET @iLenh = 'mot'; GOTO DOC; END
    END

    /* ---------- chucmung ---------- */
    IF @iLenh = 'chucmung'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM @bai WHERE An = 0) THROW 52302, N'Không tìm thấy bài vinh danh.', 1;
        SET @iChu = LTRIM(RTRIM(REPLACE(REPLACE(@iChu, CHAR(13), N' '), CHAR(10), N' ')));
        IF ISNULL(@iChu, N'') = N'' THROW 52304, N'Nhập lời chúc mừng.', 1;
        IF LEN(@iChu) > 200 THROW 52305, N'Lời chúc tối đa 200 ký tự.', 1;
        IF (SELECT COUNT(*) FROM dbo.HR_VINHDANH_CHUCMUNG WHERE TaiKhoanId = @me AND NgayTao >= CAST(GETDATE() AS date)) >= CASE WHEN @bgd = 1 THEN 200 ELSE 30 END
            THROW 52306, N'Bạn đã gửi đủ số lời chúc cho phép hôm nay.', 1;
        INSERT dbo.HR_VINHDANH_CHUCMUNG (Id, BaiId, TaiKhoanId, Chu, LaBgd) VALUES (NEWID(), @iId, @me, @iChu, @bgd);
        IF @bgd = 1 BEGIN INSERT @nb (BaiId, Nhan) SELECT Id, TaiKhoanId FROM @bai WHERE TaiKhoanId IS NOT NULL; SET @iLenh = 'bao-bgd'; END
        ELSE SET @iLenh = 'bao';
    END

    /* ---------- khen-loat (bản 4): Ban Giám đốc khen một lần mọi bài 7 ngày qua chưa có lời khen của mình (không khen bài về chính mình) ---------- */
    IF @iLenh = 'khen-loat'
    BEGIN
        IF @bgd = 0 THROW 52311, N'Chỉ Ban Giám đốc dùng được «Khen tất cả».', 1;
        SET @iChu = LTRIM(RTRIM(REPLACE(REPLACE(@iChu, CHAR(13), N' '), CHAR(10), N' ')));
        IF ISNULL(@iChu, N'') = N'' THROW 52304, N'Nhập lời khen.', 1;
        IF LEN(@iChu) > 200 THROW 52305, N'Lời khen tối đa 200 ký tự.', 1;
        DECLARE @kl TABLE (Id uniqueidentifier PRIMARY KEY, TaiKhoanId uniqueidentifier);
        INSERT @kl SELECT TOP 50 v.Id, v.TaiKhoanId FROM dbo.HR_VINHDANH v
        WHERE v.An = 0 AND v.NgayTao >= DATEADD(day, -7, GETDATE()) AND v.NgayTao <= GETDATE() AND ISNULL(v.TaiKhoanId, '00000000-0000-0000-0000-000000000001') <> @me
          AND (v.TaiKhoanId IS NULL OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = v.TaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0))
          AND (v.Loai <> 'CHAMTAY' OR EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG_CHAMTAY c WHERE v.Khoa = CONCAT('chamtay:', CAST(c.Id AS varchar(36))) AND ISNULL(c.IsDeleted, 0) = 0))
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH_CHUCMUNG m WHERE m.BaiId = v.Id AND m.TaiKhoanId = @me AND m.IsDeleted = 0)
        ORDER BY v.NgayTao DESC;
        INSERT dbo.HR_VINHDANH_CHUCMUNG (Id, BaiId, TaiKhoanId, Chu, LaBgd) SELECT NEWID(), Id, @me, @iChu, 1 FROM @kl;
        SET @daKhen = @@ROWCOUNT;
        INSERT @nb (BaiId, Nhan) SELECT Id, TaiKhoanId FROM @kl WHERE TaiKhoanId IS NOT NULL;
        -- bài «Xuất sắc tháng» (không gắn một người): báo mọi người trong danh sách đạt mốc
        INSERT @nb (BaiId, Nhan)
        SELECT DISTINCT k.Id, d.TaiKhoanId FROM @kl k JOIN dbo.HR_VINHDANH v ON v.Id = k.Id AND v.Loai = 'THANG'
        CROSS APPLY (SELECT MAX(TRY_CAST(JSON_VALUE(x.value, '$.tu') AS decimal(9,2))) Moc
                     FROM dbo.fn_DIEMTHANG_CauHinh(EOMONTH(DATEFROMPARTS(v.Nam, v.Thang, 1))) ch CROSS APPLY OPENJSON(ch.ThamSoJson, '$.xepLoai') x) m
        JOIN dbo.HR_DIEMTHANG d ON d.Nam = v.Nam AND d.Thang = v.Thang AND d.Diem >= m.Moc AND ISNULL(d.DiemLiet, 0) = 0
        WHERE d.TaiKhoanId <> @me;
        SET @iLenh = 'bao-bgd';
    END

    /* chuông «Ban Giám đốc khen bạn» — một chuông / người gửi / bài / ngày, lỗi gửi chuông không chặn thao tác */
    IF @iLenh = 'bao-bgd'
    BEGIN
        BEGIN TRY
            IF EXISTS (SELECT 1 FROM @bai b JOIN dbo.HR_VINHDANH v ON v.Id = b.Id AND v.Loai = 'THANG')
                INSERT @nb (BaiId, Nhan)
                SELECT DISTINCT v.Id, d.TaiKhoanId FROM @bai b JOIN dbo.HR_VINHDANH v ON v.Id = b.Id AND v.Loai = 'THANG'
                CROSS APPLY (SELECT MAX(TRY_CAST(JSON_VALUE(x.value, '$.tu') AS decimal(9,2))) Moc
                             FROM dbo.fn_DIEMTHANG_CauHinh(EOMONTH(DATEFROMPARTS(v.Nam, v.Thang, 1))) ch CROSS APPLY OPENJSON(ch.ThamSoJson, '$.xepLoai') x) m
                JOIN dbo.HR_DIEMTHANG d ON d.Nam = v.Nam AND d.Thang = v.Thang AND d.Diem >= m.Moc AND ISNULL(d.DiemLiet, 0) = 0
                WHERE d.TaiKhoanId <> @me AND NOT EXISTS (SELECT 1 FROM @nb n WHERE n.BaiId = v.Id AND n.Nhan = d.TaiKhoanId);
            DELETE @nb WHERE Nhan = @me;
            DECLARE @tdB nvarchar(500) = LEFT(CONCAT(N'🌟 Ban Giám đốc khen bạn — ', @tenMe, N': «', LEFT(@iChu, 160), N'»'), 500);
            ;WITH n AS (SELECT nb.BaiId, nb.Nhan, CONCAT('vinhdanh-bgd:', CAST(nb.BaiId AS varchar(36)), ':', CAST(@me AS varchar(36)), ':', CONVERT(char(8), GETDATE(), 112)) Khoa FROM @nb nb)
            UPDATE t SET TieuDe = @tdB, NgayNhac = GETDATE(), DaAn = 0, NoiDung = JSON_MODIFY(t.NoiDung, '$.Nd', ISNULL(LEFT(@iChu, 200), N''))
            FROM dbo.DUAN_THONGBAO_NHACVIEC t JOIN n ON t.UserId = n.Nhan AND t.LoaiNhac = N'VINHDANH' AND t.DaDoc = 0 AND t.NoiDung LIKE CONCAT(N'%"Khoa":"', n.Khoa, N'"%');
            ;WITH n AS (SELECT nb.BaiId, nb.Nhan, CONCAT('vinhdanh-bgd:', CAST(nb.BaiId AS varchar(36)), ':', CAST(@me AS varchar(36)), ':', CONVERT(char(8), GETDATE(), 112)) Khoa FROM @nb nb)
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', n.Nhan, N'VINHDANH', @tdB,
                   (SELECT Nd = ISNULL(LEFT(@iChu, 200), N''), Kieu = 'MOTLAN', Khoa = n.Khoa, Gui = CONVERT(varchar(19), GETDATE(), 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   CONCAT(N'/ThongTinNhanSu/DiemDanhGia?tab=vd&bai=', CAST(n.BaiId AS varchar(36))), N'success', 0, 0, GETDATE(), @iNguoi, GETDATE()
            FROM n
            WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC t WHERE t.UserId = n.Nhan AND t.LoaiNhac = N'VINHDANH' AND t.NoiDung LIKE CONCAT(N'%"Khoa":"', n.Khoa, N'"%'));
        END TRY
        BEGIN CATCH
            SET @tdB = NULL;   -- lỗi gửi chuông không chặn thao tác
        END CATCH
        SET @iLenh = CASE WHEN @iId IS NULL OR @daKhen IS NOT NULL THEN 'ds' ELSE 'mot' END;
        IF @iLenh = 'ds' SET @iId = NULL;
        GOTO DOC;
    END

    /* chuông gộp cho người được vinh danh (không tự báo cho mình) — lỗi gửi chuông không chặn thao tác */
    IF @iLenh = 'bao'
    BEGIN
        BEGIN TRY
            DECLARE @nhan uniqueidentifier = (SELECT TaiKhoanId FROM @bai);
            IF @nhan IS NOT NULL AND @nhan <> @me
            BEGIN
                DECLARE @k varchar(80) = CONCAT('vinhdanh:', CAST(@iId AS varchar(36)), ':', CONVERT(char(8), GETDATE(), 112));
                DECLARE @so int = (SELECT COUNT(*) FROM (SELECT TaiKhoanId FROM dbo.HR_VINHDANH_CAMXUC WHERE BaiId = @iId AND TaiKhoanId <> @nhan
                                                         UNION SELECT TaiKhoanId FROM dbo.HR_VINHDANH_CHUCMUNG WHERE BaiId = @iId AND IsDeleted = 0 AND TaiKhoanId <> @nhan) x);
                DECLARE @td nvarchar(500) = LEFT(CONCAT(@tenMe, CASE WHEN @so > 1 THEN CONCAT(N' và ', @so - 1, N' người khác') ELSE N'' END,
                                                        N' đã chúc mừng bài vinh danh của bạn'), 500);
                DECLARE @tb uniqueidentifier = (SELECT TOP 1 Id FROM dbo.DUAN_THONGBAO_NHACVIEC
                                                WHERE UserId = @nhan AND LoaiNhac = N'VINHDANH' AND DaDoc = 0 AND NoiDung LIKE CONCAT(N'%"Khoa":"', @k, N'"%'));   -- LIKE: NoiDung bảng chung có dòng không phải JSON
                IF @tb IS NOT NULL
                    UPDATE dbo.DUAN_THONGBAO_NHACVIEC SET TieuDe = @td, NguoiTao = @iNguoi, NgayNhac = GETDATE(), DaAn = 0,
                           NoiDung = JSON_MODIFY(NoiDung, '$.Nd', ISNULL(LEFT(@iChu, 200), N'')) WHERE Id = @tb;
                ELSE
                    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                    VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @nhan, N'VINHDANH', @td,
                            (SELECT Nd = ISNULL(LEFT(@iChu, 200), N''), Kieu = 'MOTLAN', Khoa = @k, Gui = CONVERT(varchar(19), GETDATE(), 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                            CONCAT(N'/ThongTinNhanSu/DiemDanhGia?tab=vd&bai=', CAST(@iId AS varchar(36))), N'info', 0, 0, GETDATE(), @iNguoi, GETDATE());
            END
        END TRY
        BEGIN CATCH
            SET @iChu = NULL;   -- lỗi gửi chuông không chặn thao tác
        END CATCH
        SET @iLenh = 'mot'; GOTO DOC;
    END

    /* ---------- chucmung-xoa: lời của mình hoặc người quản lý / người được vinh danh ---------- */
    IF @iLenh = 'chucmung-xoa'
    BEGIN
        DECLARE @baiCm uniqueidentifier, @cmCua uniqueidentifier;
        SELECT @baiCm = BaiId, @cmCua = TaiKhoanId FROM dbo.HR_VINHDANH_CHUCMUNG WHERE Id = @iId AND IsDeleted = 0;
        IF @baiCm IS NULL THROW 52307, N'Không tìm thấy lời chúc.', 1;
        IF NOT (@cmCua = @me OR @ql = 1 OR EXISTS (SELECT 1 FROM dbo.HR_VINHDANH WHERE Id = @baiCm AND TaiKhoanId = @me))
            THROW 52308, N'Bạn không xoá được lời chúc này.', 1;
        UPDATE dbo.HR_VINHDANH_CHUCMUNG SET IsDeleted = 1, NguoiXoa = @iNguoi, NgayXoa = GETDATE() WHERE Id = @iId;
        SET @iId = @baiCm; DELETE @bai;
        INSERT @bai SELECT v.Id, v.Loai, v.TaiKhoanId, v.NguoiTao, v.An FROM dbo.HR_VINHDANH v WHERE v.Id = @iId;
        SET @iLenh = 'mot'; GOTO DOC;
    END

    /* ---------- an / hien ---------- */
    IF @iLenh IN ('an', 'hien')
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM @bai) THROW 52302, N'Không tìm thấy bài vinh danh.', 1;
        IF NOT (@ql = 1 OR EXISTS (SELECT 1 FROM @bai WHERE TaiKhoanId = @me OR NguoiTao = @iNguoi))
            THROW 52309, N'Bạn không ẩn / hiện được bài này.', 1;
        UPDATE dbo.HR_VINHDANH SET An = CASE WHEN @iLenh = 'an' THEN 1 ELSE 0 END, NguoiAn = @iNguoi, NgayAn = GETDATE() WHERE Id = @iId;
        SET @iLenh = 'mot'; GOTO DOC;
    END

    /* ---------- chucmung-ds: mọi lời chúc của một bài ---------- */
    IF @iLenh = 'chucmung-ds'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM @bai) THROW 52302, N'Không tìm thấy bài vinh danh.', 1;
        SELECT m.Id, m.TaiKhoanId, a.UserName, LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))) HoTen, NULLIF(a.AnhDaiDien, N'') Anh, m.Chu, m.NgayTao,
               CAST(CASE WHEN m.TaiKhoanId = @me OR @ql = 1 OR b.TaiKhoanId = @me THEN 1 ELSE 0 END AS bit) DuocXoa, m.LaBgd
        FROM dbo.HR_VINHDANH_CHUCMUNG m JOIN @bai b ON b.Id = m.BaiId JOIN dbo.TAIKHOAN a ON a.Id = m.TaiKhoanId
        WHERE m.IsDeleted = 0 ORDER BY m.NgayTao;
        RETURN;
    END

    /* ---------- huyhieu (15/12 bản 2): người được vinh danh 30 ngày qua → huy hiệu 🏅 cạnh tên (Điểm danh hôm nay…) ---------- */
    IF @iLenh = 'huyhieu'
    BEGIN
        DECLARE @tu30 datetime = DATEADD(day, -30, GETDATE());
        ;WITH b AS (
            SELECT v.Id, v.TaiKhoanId, v.TieuDe, v.NgayTao FROM dbo.HR_VINHDANH v
            WHERE v.An = 0 AND v.Loai <> 'THANG' AND v.NgayTao >= @tu30 AND v.TaiKhoanId IS NOT NULL
              AND (v.Loai <> 'CHAMTAY' OR EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG_CHAMTAY c WHERE v.Khoa = CONCAT('chamtay:', CAST(c.Id AS varchar(36))) AND ISNULL(c.IsDeleted, 0) = 0))
            UNION ALL
            SELECT v.Id, d.TaiKhoanId, v.TieuDe, v.NgayTao FROM dbo.HR_VINHDANH v
            CROSS APPLY (SELECT MAX(TRY_CAST(JSON_VALUE(x.value, '$.tu') AS decimal(9,2))) Moc
                         FROM dbo.fn_DIEMTHANG_CauHinh(EOMONTH(DATEFROMPARTS(v.Nam, v.Thang, 1))) ch CROSS APPLY OPENJSON(ch.ThamSoJson, '$.xepLoai') x) m
            JOIN dbo.HR_DIEMTHANG d ON d.Nam = v.Nam AND d.Thang = v.Thang AND d.Diem >= m.Moc AND ISNULL(d.DiemLiet, 0) = 0
            WHERE v.Loai = 'THANG' AND v.An = 0 AND v.NgayTao >= @tu30
        ), x AS (SELECT b.*, ROW_NUMBER() OVER (PARTITION BY b.TaiKhoanId ORDER BY b.NgayTao DESC) r, COUNT(*) OVER (PARTITION BY b.TaiKhoanId) So FROM b)
        SELECT x.TaiKhoanId, a.NhanSuId, x.Id BaiId, x.TieuDe, x.So
        FROM x JOIN dbo.TAIKHOAN a ON a.Id = x.TaiKhoanId WHERE x.r = 1;
        RETURN;
    END

    IF @iLenh NOT IN ('ds', 'mot') THROW 52310, N'Lệnh không hợp lệ.', 1;

    /* ---------- ds: tự tạo bài «Xuất sắc tháng» của THÁNG TRƯỚC (một lần, danh sách tính sống khi đọc) ---------- */
    IF @iLenh = 'ds'
    BEGIN
        DECLARE @dt date = DATEADD(month, -1, DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1));
        DECLARE @kT varchar(80) = CONCAT('thang:', FORMAT(@dt, 'yyyy-MM'));
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH WHERE Khoa = @kT)
        BEGIN
        BEGIN TRY
            INSERT dbo.HR_VINHDANH (Id, Loai, Khoa, TaiKhoanId, Nam, Thang, TieuDe, NoiDung, NguoiTao, NgayTao)
            VALUES (NEWID(), 'THANG', @kT, NULL, YEAR(@dt), MONTH(@dt), CONCAT(N'Xuất sắc tháng ', MONTH(@dt), N'/', YEAR(@dt)),
                    N'Những đồng nghiệp đạt xếp loại cao nhất theo thang điểm KPI tháng.', 'he-thong', DATEADD(day, 1, EOMONTH(@dt)));
        END TRY
        BEGIN CATCH
            SET @kT = NULL;   -- trùng khoá khi hai người mở cùng lúc
        END CATCH
        END
    END

DOC:
    /* trang bài */
    DECLARE @tu int = (ISNULL(NULLIF(@iTrang, 0), 1) - 1) * ISNULL(NULLIF(@iSoDong, 0), 15), @n int = ISNULL(NULLIF(@iSoDong, 0), 15);
    IF @n > 50 SET @n = 50;

    ;WITH v AS (
        SELECT v.* FROM dbo.HR_VINHDANH v
        WHERE (@iLenh = 'ds' OR v.Id = @iId)
          AND (v.An = 0 OR @ql = 1 OR v.TaiKhoanId = @me OR v.NguoiTao = @iNguoi)
          AND (v.TaiKhoanId IS NULL OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = v.TaiKhoanId))
          AND (v.Loai <> 'CHAMTAY' OR EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG_CHAMTAY c WHERE v.Khoa = CONCAT('chamtay:', CAST(c.Id AS varchar(36))) AND ISNULL(c.IsDeleted, 0) = 0))
    ), dsT AS (   -- người đạt mốc cao nhất của bài tháng (thang điểm hiệu lực tháng đó, không dính điểm liệt)
        SELECT v.Id BaiId, d.TaiKhoanId, d.Diem, d.XepLoai
        FROM v CROSS APPLY (SELECT MAX(TRY_CAST(JSON_VALUE(x.value, '$.tu') AS decimal(9,2))) Moc
                            FROM dbo.fn_DIEMTHANG_CauHinh(EOMONTH(DATEFROMPARTS(v.Nam, v.Thang, 1))) ch CROSS APPLY OPENJSON(ch.ThamSoJson, '$.xepLoai') x) m
        JOIN dbo.HR_DIEMTHANG d ON d.Nam = v.Nam AND d.Thang = v.Thang AND d.Diem >= m.Moc AND ISNULL(d.DiemLiet, 0) = 0
        WHERE v.Loai = 'THANG'
    ), vv AS (
        SELECT v.* FROM v WHERE (v.Loai <> 'THANG' OR EXISTS (SELECT 1 FROM dsT JOIN dbo.TAIKHOAN a ON a.Id = dsT.TaiKhoanId WHERE dsT.BaiId = v.Id))
          AND (@loc IS NULL OR v.TaiKhoanId = @loc OR (v.Loai = 'THANG' AND EXISTS (SELECT 1 FROM dsT WHERE dsT.BaiId = v.Id AND dsT.TaiKhoanId = @loc)))
    ), trang AS (
        SELECT vv.*, COUNT(*) OVER () Tong FROM vv ORDER BY vv.NgayTao DESC OFFSET @tu ROWS FETCH NEXT @n ROWS ONLY
    )
    SELECT t.Id, t.Loai, t.TaiKhoanId, t.Nam, t.Thang, t.TieuDe, t.NoiDung, t.Diem, t.NgayTao, t.An, t.Tong,
           a.UserName, LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))) HoTen, NULLIF(a.AnhDaiDien, N'') Anh, pb.TenGoi PhongBan,
           t.NguoiTao, CASE WHEN t.NguoiTao = 'he-thong' THEN N'SmartBee' ELSE LTRIM(RTRIM(CONCAT(g.HoLot, N' ', g.Ten))) END NguoiTaoTen,
           (SELECT Ky = Ky COLLATE Latin1_General_BIN2, COUNT(*) So FROM dbo.HR_VINHDANH_CAMXUC c WHERE c.BaiId = t.Id GROUP BY Ky COLLATE Latin1_General_BIN2 ORDER BY COUNT(*) DESC, MIN(c.NgayTao) FOR JSON PATH) CamXucJson,
           (SELECT Ky FROM dbo.HR_VINHDANH_CAMXUC c WHERE c.BaiId = t.Id AND c.TaiKhoanId = @me) CuaToi,
           (SELECT COUNT(*) FROM dbo.HR_VINHDANH_CHUCMUNG m WHERE m.BaiId = t.Id AND m.IsDeleted = 0) SoChucMung,
           (SELECT TOP 3 m.Id, a2.UserName, LTRIM(RTRIM(CONCAT(a2.HoLot, N' ', a2.Ten))) HoTen, m.Chu, m.NgayTao,
                   CAST(CASE WHEN m.TaiKhoanId = @me OR @ql = 1 OR t.TaiKhoanId = @me THEN 1 ELSE 0 END AS bit) DuocXoa, m.LaBgd
            FROM dbo.HR_VINHDANH_CHUCMUNG m JOIN dbo.TAIKHOAN a2 ON a2.Id = m.TaiKhoanId
            WHERE m.BaiId = t.Id AND m.IsDeleted = 0 ORDER BY m.NgayTao DESC FOR JSON PATH) ChucMungJson,
           (SELECT COUNT(*) FROM dbo.HR_VINHDANH_CHUCMUNG m WHERE m.BaiId = t.Id AND m.IsDeleted = 0 AND m.LaBgd = 1) SoKhenBgd,
           (SELECT TOP 8 m.Id, LTRIM(RTRIM(CONCAT(a4.HoLot, N' ', a4.Ten))) HoTen, NULLIF(a4.AnhDaiDien, N'') Anh, m.Chu, m.NgayTao
            FROM dbo.HR_VINHDANH_CHUCMUNG m JOIN dbo.TAIKHOAN a4 ON a4.Id = m.TaiKhoanId
            WHERE m.BaiId = t.Id AND m.IsDeleted = 0 AND m.LaBgd = 1 ORDER BY m.NgayTao DESC FOR JSON PATH) KhenBgdJson,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_VINHDANH_CHUCMUNG m WHERE m.BaiId = t.Id AND m.IsDeleted = 0 AND m.TaiKhoanId = @me) THEN 1 ELSE 0 END AS bit) ToiDaChuc,
           (SELECT a3.Id, a3.UserName, LTRIM(RTRIM(CONCAT(a3.HoLot, N' ', a3.Ten))) HoTen, NULLIF(a3.AnhDaiDien, N'') Anh, d.Diem, d.XepLoai
            FROM dsT d JOIN dbo.TAIKHOAN a3 ON a3.Id = d.TaiKhoanId WHERE d.BaiId = t.Id ORDER BY d.Diem DESC FOR JSON PATH) DsJson,
           CAST(CASE WHEN @ql = 1 OR t.TaiKhoanId = @me OR t.NguoiTao = @iNguoi THEN 1 ELSE 0 END AS bit) DuocAn
    FROM trang t
    LEFT JOIN dbo.TAIKHOAN a ON a.Id = t.TaiKhoanId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId
    LEFT JOIN dbo.TAIKHOAN g ON g.UserName = t.NguoiTao AND ISNULL(g.IsDeleted, 0) = 0
    ORDER BY t.NgayTao DESC;

    SELECT QuanLy = @ql, ToiId = @me, LaBgd = @bgd, DaKhen = @daKhen,
           ChoKhen = CASE WHEN @bgd = 1 THEN (SELECT COUNT(*) FROM dbo.HR_VINHDANH v
                WHERE v.An = 0 AND v.NgayTao >= DATEADD(day, -7, GETDATE()) AND v.NgayTao <= GETDATE() AND ISNULL(v.TaiKhoanId, '00000000-0000-0000-0000-000000000001') <> @me
                  AND (v.Loai <> 'CHAMTAY' OR EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG_CHAMTAY c WHERE v.Khoa = CONCAT('chamtay:', CAST(c.Id AS varchar(36))) AND ISNULL(c.IsDeleted, 0) = 0))
                  AND NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH_CHUCMUNG m WHERE m.BaiId = v.Id AND m.TaiKhoanId = @me AND m.IsDeleted = 0)) END;
END
GO
/* =====================================================================================================================
   15/12/2026 — VINH DANH TỰ ĐỘNG (chủ dự án «Làm mục 3 và 4»):
     (3) Đầu tháng (ngày 1–5, sau 8 giờ): tạo bài «Xuất sắc tháng trước» nếu chưa có + MỘT chuông riêng / người lọt danh sách
         (LoaiNhac VINHDANH, khoá vinhdanh-thang:<yyyy-MM>:<tk>, chống trùng). Quá ngày 5 không gửi bù (tránh báo muộn).
     (4) Công việc được chấm 5 sao (DUAN_CONGVIEC_SAO.KetQua = 5, chấm trong 7 ngày) → tự đăng bài THANHTICH (khoá bu:sao:<cv>, cùng khoá
         bản ghi bù dữ liệu cũ → không trùng) + chuông cho người làm. Chấm lại xuống dưới 5 sao → bài tự ẩn; lên lại 5 sao → hiện lại.
   Gọi: job NhacVanHanh 30 phút (CORE/REPONSITORY/DUAN/NhacVanHanh.cs — thêm "sp_HR_VinhDanh_TuDong"); SP chưa có thì job bỏ qua.
   Tắt: HT_CAUHINH_CHUNG Khoa 'VINHDANH_TUDONG' GiaTri {"Bat":0} hoặc {"NhacThang":0} / {"Sao5":0}.
   ĐÃ CHẠY: DEV ✓ 15/12 (thử dữ liệu giả rồi huỷ: chuông tháng 1 lần/người, không trùng; 5 sao đăng bài + chuông; hạ sao ẩn, lên lại hiện) · PROD chưa
   PHỤC HỒI: DROP PROCEDURE dbo.sp_HR_VinhDanh_TuDong;  (bài / chuông đã tạo xoá theo khoá như ghi chú vinhdanh-camxuc-1512)
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_VinhDanh_TuDong
    @iBayGio datetime = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @bg datetime = ISNULL(@iBayGio, GETDATE());
    DECLARE @ch nvarchar(max) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VINHDANH_TUDONG');
    IF ISJSON(@ch) = 1 AND ISNULL(TRY_CAST(JSON_VALUE(@ch, '$.Bat') AS int), 1) = 0 RETURN;
    DECLARE @nhacThang bit = CASE WHEN ISJSON(@ch) = 1 AND TRY_CAST(JSON_VALUE(@ch, '$.NhacThang') AS int) = 0 THEN 0 ELSE 1 END,
            @sao5 bit      = CASE WHEN ISJSON(@ch) = 1 AND TRY_CAST(JSON_VALUE(@ch, '$.Sao5') AS int) = 0 THEN 0 ELSE 1 END;
    -- 15/12 bản 4: nhắc Ban Giám đốc khen bài vinh danh mới — mỗi ngày từ giờ GioNhacBgd (mặc định 9), tắt {"NhacBgd":0}
    DECLARE @nhacBgd bit = CASE WHEN ISJSON(@ch) = 1 AND TRY_CAST(JSON_VALUE(@ch, '$.NhacBgd') AS int) = 0 THEN 0 ELSE 1 END,
            @gioBgd int  = ISNULL(CASE WHEN ISJSON(@ch) = 1 THEN TRY_CAST(JSON_VALUE(@ch, '$.GioNhacBgd') AS int) END, 9);
    DECLARE @rong uniqueidentifier = '00000000-0000-0000-0000-000000000000';

    /* ---------- (3) Xuất sắc tháng trước ---------- */
    IF @nhacThang = 1 AND DAY(@bg) <= 5 AND DATEPART(hour, @bg) >= 8
    BEGIN
        DECLARE @dt date = DATEADD(month, -1, DATEFROMPARTS(YEAR(@bg), MONTH(@bg), 1));
        DECLARE @kT varchar(80) = CONCAT('thang:', FORMAT(@dt, 'yyyy-MM'));
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH WHERE Khoa = @kT)
        BEGIN TRY
            INSERT dbo.HR_VINHDANH (Id, Loai, Khoa, TaiKhoanId, Nam, Thang, TieuDe, NoiDung, NguoiTao, NgayTao)
            VALUES (NEWID(), 'THANG', @kT, NULL, YEAR(@dt), MONTH(@dt), CONCAT(N'Xuất sắc tháng ', MONTH(@dt), N'/', YEAR(@dt)),
                    N'Những đồng nghiệp đạt xếp loại cao nhất theo thang điểm KPI tháng.', 'he-thong', DATEADD(day, 1, EOMONTH(@dt)));
        END TRY BEGIN CATCH END CATCH;

        DECLARE @bai uniqueidentifier, @an bit;
        SELECT @bai = Id, @an = An FROM dbo.HR_VINHDANH WHERE Khoa = @kT;
        IF @bai IS NOT NULL AND @an = 0
        BEGIN
            DECLARE @moc decimal(9,2) = (SELECT MAX(TRY_CAST(JSON_VALUE(x.value, '$.tu') AS decimal(9,2)))
                                         FROM dbo.fn_DIEMTHANG_CauHinh(EOMONTH(@dt)) c CROSS APPLY OPENJSON(c.ThamSoJson, '$.xepLoai') x);
            ;WITH ds AS (
                SELECT d.TaiKhoanId, d.Diem, CONCAT('vinhdanh-thang:', FORMAT(@dt, 'yyyy-MM'), ':', CAST(d.TaiKhoanId AS varchar(36))) Khoa
                FROM dbo.HR_DIEMTHANG d JOIN dbo.TAIKHOAN a ON a.Id = d.TaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
                WHERE d.Nam = YEAR(@dt) AND d.Thang = MONTH(@dt) AND d.Diem >= @moc AND ISNULL(d.DiemLiet, 0) = 0
            )
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), @rong, ds.TaiKhoanId, N'VINHDANH',
                   CONCAT(N'🏅 Chúc mừng! Bạn được vinh danh «Xuất sắc tháng ', MONTH(@dt), N'/', YEAR(@dt), N'»'),
                   (SELECT Nd = CONCAT(N'Điểm KPI tháng ', MONTH(@dt), N': ', FORMAT(ds.Diem, '0.##', 'vi-VN'), N' — đồng nghiệp có thể thả cảm xúc và chúc mừng bạn trên bảng vinh danh.'),
                           Kieu = 'MOTLAN', Khoa = ds.Khoa, Gui = CONVERT(varchar(19), @bg, 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   CONCAT('/ThongTinNhanSu/DiemDanhGia?tab=vd&bai=', CAST(@bai AS varchar(36))), 'info', 0, 0, @bg, 'he-thong:vinhdanh', @bg
            FROM ds
            WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = ds.TaiKhoanId AND b.LoaiNhac = N'VINHDANH'
                                AND b.NoiDung LIKE CONCAT(N'%"Khoa":"', ds.Khoa, N'"%'));
        END
    END

    /* ---------- (4) Công việc 5 sao ---------- */
    IF @sao5 = 1
    BEGIN
        -- ẩn / hiện lại theo số sao hiện tại (chỉ bài tự động, không đụng bài người dùng tự ẩn: NguoiAn = he-thong)
        UPDATE v SET An = 1, NguoiAn = 'he-thong', NgayAn = @bg
        FROM dbo.HR_VINHDANH v JOIN dbo.DUAN_CONGVIEC_SAO s ON v.Khoa = CONCAT('bu:sao:', CAST(s.CongViecId AS varchar(36)))
        WHERE v.An = 0 AND ISNULL(s.KetQua, 0) < 5;
        UPDATE v SET An = 0, NguoiAn = NULL, NgayAn = NULL
        FROM dbo.HR_VINHDANH v JOIN dbo.DUAN_CONGVIEC_SAO s ON v.Khoa = CONCAT('bu:sao:', CAST(s.CongViecId AS varchar(36)))
        WHERE v.An = 1 AND v.NguoiAn = 'he-thong' AND s.KetQua = 5;

        DECLARE @moi TABLE (BaiId uniqueidentifier, TaiKhoanId uniqueidentifier, Ten nvarchar(400), CongViecId uniqueidentifier);
        INSERT dbo.HR_VINHDANH (Id, Loai, Khoa, TaiKhoanId, Nam, Thang, TieuDe, NoiDung, NguoiTao, NgayTao)
        OUTPUT inserted.Id, inserted.TaiKhoanId, inserted.NoiDung, NULL INTO @moi
        SELECT NEWID(), 'THANHTICH', CONCAT('bu:sao:', CAST(s.CongViecId AS varchar(36))), cv.NguoiThucHienId, YEAR(s.NgayCham), MONTH(s.NgayCham),
               N'Công việc được chấm 5 sao',
               LEFT(CONCAT(N'«', LTRIM(RTRIM(cv.TenCongViec)), N'»',
                           CASE WHEN s.DoKho IS NOT NULL THEN CONCAT(N' — độ khó ', s.DoKho, N'/5') ELSE N'' END,
                           CASE WHEN NULLIF(LTRIM(s.NhanXet), N'') IS NOT NULL THEN CONCAT(N'. Nhận xét: ', s.NhanXet) ELSE N'.' END), 1000),
               s.NguoiCham, s.NgayCham
        FROM dbo.DUAN_CONGVIEC_SAO s
        JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = s.CongViecId
        WHERE s.KetQua = 5 AND s.NgayCham >= DATEADD(day, -7, @bg) AND cv.NguoiThucHienId IS NOT NULL
          AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = cv.NguoiThucHienId AND ISNULL(a.IsDeleted, 0) = 0)
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH v WHERE v.Khoa = CONCAT('bu:sao:', CAST(s.CongViecId AS varchar(36))));

        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), @rong, m.TaiKhoanId, N'VINHDANH', N'⭐ Công việc của bạn được chấm 5 sao — đã lên bảng vinh danh',
               (SELECT Nd = LEFT(m.Ten, 200), Kieu = 'MOTLAN', Khoa = CONCAT('vinhdanh-sao:', CAST(m.BaiId AS varchar(36))), Gui = CONVERT(varchar(19), @bg, 120)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               CONCAT('/ThongTinNhanSu/DiemDanhGia?tab=vd&bai=', CAST(m.BaiId AS varchar(36))), 'info', 0, 0, @bg, 'he-thong:vinhdanh', @bg
        FROM @moi m WHERE m.TaiKhoanId IS NOT NULL;
    END

    /* ---------- (5) 15/12 bản 4: nhắc Ban Giám đốc «mưa lời khen» — bài 7 ngày qua chưa có lời khen của mình (không tính bài về chính mình) ---------- */
    IF @nhacBgd = 1 AND DATEPART(hour, @bg) >= @gioBgd AND DATEPART(weekday, @bg) <> 1
       AND EXISTS (SELECT 1 FROM dbo.HR_VINHDANH WHERE An = 0 AND NgayTao >= DATEADD(day, -7, @bg) AND NgayTao <= @bg)
    BEGIN
        DECLARE @ngay char(8) = CONVERT(char(8), @bg, 112);
        DECLARE @bgdDs TABLE (Id uniqueidentifier PRIMARY KEY, UserName varchar(256));
        INSERT @bgdDs SELECT a.Id, a.UserName FROM dbo.TAIKHOAN a
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.UserName IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC t WHERE t.UserId = a.Id AND t.LoaiNhac = N'VINHDANH'
                            AND t.NoiDung LIKE CONCAT(N'%"Khoa":"vinhdanh-nhacbgd:', @ngay, N'"%'))
          AND dbo.fn_HT_CoChucNang(a.UserName, 'hr_vinhdanh_khenbgdcontroller') = 1;
        ;WITH c AS (
            SELECT g.Id, COUNT(v.Id) So,
                   STRING_AGG(CAST(LEFT(CASE WHEN v.Loai = 'THANG' THEN v.TieuDe ELSE CONCAT(LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))), N' — ', v.TieuDe) END, 120) AS nvarchar(max)), N' · ') Ds
            FROM @bgdDs g
            JOIN dbo.HR_VINHDANH v ON v.An = 0 AND v.NgayTao >= DATEADD(day, -7, @bg) AND v.NgayTao <= @bg AND ISNULL(v.TaiKhoanId, '00000000-0000-0000-0000-000000000001') <> g.Id
            LEFT JOIN dbo.TAIKHOAN a ON a.Id = v.TaiKhoanId
            WHERE (v.TaiKhoanId IS NULL OR ISNULL(a.IsDeleted, 0) = 0)
              AND (v.Loai <> 'CHAMTAY' OR EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG_CHAMTAY ct WHERE v.Khoa = CONCAT('chamtay:', CAST(ct.Id AS varchar(36))) AND ISNULL(ct.IsDeleted, 0) = 0))
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH_CHUCMUNG m WHERE m.BaiId = v.Id AND m.TaiKhoanId = g.Id AND m.IsDeleted = 0)
            GROUP BY g.Id
        )
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), @rong, c.Id, N'VINHDANH',
               CONCAT(N'🌧 ', c.So, N' bài vinh danh mới đang chờ lời khen của Ban Giám đốc'),
               (SELECT Nd = LEFT(c.Ds, 300), Kieu = 'MOTLAN', Khoa = CONCAT('vinhdanh-nhacbgd:', @ngay), Gui = CONVERT(varchar(19), @bg, 120)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               '/ThongTinNhanSu/DiemDanhGia?tab=vd&khen=1', 'info', 0, 0, @bg, 'he-thong:vinhdanh', @bg
        FROM c WHERE c.So > 0;
    END
END
GO
