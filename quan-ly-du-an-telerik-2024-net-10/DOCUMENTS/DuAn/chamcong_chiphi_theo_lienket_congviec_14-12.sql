/* 14/12/2026 — chấm công sản lượng ghi chi phí vào dòng kế hoạch theo LIÊN KẾT công việc trước (dòng do tab «Kế hoạch» Cập nhật dự án tạo có thể khác tên danh mục), không có mới ghép theo tên.
   Sinh từ định nghĩa đang chạy (md5 2D7961E6). Idempotent. Phục hồi: DOCUMENTS/DuAn/_saoluu_sp_CL_CHAMNHANH_DongBoChiPhi_truoc_lienket_14-12.sql. Tình trạng ghi cuối tệp. */
/* 09/12/2026 gộp lại (hồi quy 08/12): sp_CL_CHAMNHANH_DongBoChiPhi ← dongbochiphi_khongtrung_chitra_06-12 → bm12_chot_chan_ghi_07-12 */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_DongBoChiPhi
    @DuAnId UNIQUEIDENTIFIER, @Ngay DATE, @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @Thang DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1), @Cuoi DATE = EOMONTH(@Ngay), @KH UNIQUEIDENTIFIER, @Ma NVARCHAR(200), @Ten NVARCHAR(500);
        SELECT @Ma = MaDuAn, @Ten = TenDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        SELECT TOP 1 @KH = Id FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayKeHoach DESC, PhienBan DESC, NgayTao DESC;
        DECLARE @DaChot BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = @Thang AND TrangThai = 1)
                                     OR dbo.fn_CL_BM12_DaChot(@DuAnId, @Thang) = 1 THEN 1 ELSE 0 END;   -- 07/12: sổ chấm công dự án đã CHỐT = số cuối (không còn «TẠM TÍNH»)
        -- 06/12/2026 KHÔNG TÍNH TRÙNG: dự án·tháng ĐÃ CHI TRẢ thời vụ (HR_THOIVU_CHITRA / tự chi «thoivu-chitra» — cùng điều kiện nhánh tạm tính của
        -- fn_DUAN_ChiPhiThucTe) thì chi phí nhân công đã nằm ở nguồn chi trả → không sinh khoản [chamnhanh:], xoá khoản cũ của tháng, không nhắc / gửi thư.
        -- Tháng chủ dự án đã BỎ tính ở dự án này (khoản giữ 0 đ, GhiChu «] ĐÃ BỎ (…») → giữ nguyên dòng làm dấu, không ghi lại số tiền.
        DECLARE @KhoaThang NVARCHAR(30) = N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @Thang, 23) + N':%';
        IF EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA h WHERE h.DuAnId = @DuAnId AND ISNULL(h.IsDeleted, 0) = 0 AND h.Nam = YEAR(@Thang) AND h.Thang = MONTH(@Thang))
           OR EXISTS (SELECT 1 FROM dbo.DUAN_CHIPHI_TUCHI t WHERE t.DuAnId = @DuAnId AND ISNULL(t.IsDeleted, 0) = 0 AND t.GhiChu = 'thoivu-chitra'
                      AND t.NgayChi >= @Thang AND t.NgayChi < DATEADD(DAY, 1, CAST(@Cuoi AS DATETIME)))
        BEGIN
            DELETE k FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId
            WHERE kh.DuAnId = @DuAnId AND k.GhiChu LIKE @KhoaThang AND k.GhiChu NOT LIKE N'%] ĐÃ BỎ (%';
            RETURN;
        END
        IF EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId
                   WHERE kh.DuAnId = @DuAnId AND k.GhiChu LIKE @KhoaThang AND k.GhiChu LIKE N'%] ĐÃ BỎ (%') RETURN;
        DECLARE @tt TABLE (CongViecId UNIQUEIDENTIFIER, TenGoi NVARCHAR(300), DVT NVARCHAR(100), SoNguoi INT, Gio FLOAT, KL FLOAT, Tien DECIMAL(18, 0), ChoNgay INT, ChoTien DECIMAL(18, 0));
        INSERT @tt (CongViecId, TenGoi, DVT, SoNguoi, Gio, KL, Tien, ChoNgay, ChoTien)
        SELECT v.CongViecId, MAX(cv.TenGoi), MAX(cv.DinhMuc), COUNT(DISTINCT c.NhanSuId), SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)), SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)), SUM(ISNULL(v.ThanhTien, 0)), 0, 0
        FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
        LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Thang AND c.NgayChamCong < DATEADD(DAY, 1, CAST(@Cuoi AS DATETIME))
        GROUP BY v.CongViecId;
        -- ngày công đang chờ duyệt (tự chấm / tự khai / điểm danh của người quản lý quét mã) — ước tính theo mức công hiện hành
        ;WITH cho AS (
            SELECT x.CongViecId, g.Id AS NgayId,
                   dbo.fn_CL_QuyDoi_Tien(x.CongViecId, ISNULL(cv.LoaiChamCongId, 1), x.TGian, x.OT_TGian, x.KLuong, x.OT_KLuong, cv.DonVi, cv.DonVi_GioCong, cv.MucCong, g.Ngay, NULL, NULL, NULL, NULL) AS Tien
            FROM dbo.CL_CHAMNHANH_NGAY g JOIN dbo.CL_CHAMNHANH_TUKHAI x ON x.NgayId = g.Id
            OUTER APPLY (SELECT TOP 1 * FROM dbo.fn_CL_CHAMNHANH_CongViec(g.NhanSuId, g.DuAnId, g.Ngay) f WHERE f.CongViecId = x.CongViecId) cv
            WHERE g.DuAnId = @DuAnId AND g.TrangThai IN (0, 2) AND g.Ngay >= @Thang AND g.Ngay <= @Cuoi)
        MERGE @tt AS t USING (SELECT CongViecId, COUNT(DISTINCT NgayId) AS SoNgay, SUM(ISNULL(Tien, 0)) AS Tien FROM cho GROUP BY CongViecId) s
            ON (t.CongViecId = s.CongViecId) OR (t.CongViecId IS NULL AND s.CongViecId IS NULL)
        WHEN MATCHED THEN UPDATE SET ChoNgay = s.SoNgay, ChoTien = s.Tien
        WHEN NOT MATCHED THEN INSERT (CongViecId, TenGoi, SoNguoi, Gio, KL, Tien, ChoNgay, ChoTien)
             VALUES (s.CongViecId, (SELECT TenGoi FROM dbo.DM_CONGVIEC WHERE Id = s.CongViecId), 0, 0, 0, 0, s.SoNgay, s.Tien);
        DECLARE @Tong DECIMAL(18, 0) = ISNULL((SELECT SUM(Tien) FROM @tt), 0), @TongCho DECIMAL(18, 0) = ISNULL((SELECT SUM(ChoTien) FROM @tt), 0);
        DECLARE @CanhBao NVARCHAR(500) = NULL, @SoVuot INT = 0;
        IF @KH IS NULL
            SET @CanhBao = N'Dự án chưa có kế hoạch chi phí — chưa ghi được vào «Ghi nhận chi phí thực tế dự án»';
        ELSE
        BEGIN
            DECLARE @cv UNIQUEIDENTIFIER, @tg NVARCHAR(300), @dvt NVARCHAR(100), @sn INT, @gio FLOAT, @kl FLOAT, @tien DECIMAL(18, 0), @cn INT, @ct DECIMAL(18, 0);
            DECLARE @Key NVARCHAR(100), @Dong UNIQUEIDENTIFIER, @Nhom UNIQUEIDENTIFIER, @KHTien FLOAT, @LuyKe FLOAT, @GhiChu NVARCHAR(1000), @KcId UNIQUEIDENTIFIER;
            DECLARE ccp CURSOR LOCAL FAST_FORWARD FOR SELECT CongViecId, TenGoi, DVT, SoNguoi, Gio, KL, Tien, ChoNgay, ChoTien FROM @tt;
            OPEN ccp; FETCH NEXT FROM ccp INTO @cv, @tg, @dvt, @sn, @gio, @kl, @tien, @cn, @ct;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                SET @Key = N'[chamnhanh:' + CONVERT(VARCHAR(7), @Thang, 23) + N':' + ISNULL(LOWER(CAST(@cv AS VARCHAR(36))), N'khac') + N']';
                SELECT @Dong = NULL, @Nhom = NULL, @KHTien = NULL;
                -- 14/12: ưu tiên dòng kế hoạch GẮN công việc (DUAN_KEHOACH_CHIPHI_CONGVIEC — tab «Kế hoạch» Cập nhật dự án / Lập kế hoạch kinh phí ghi), không có mới ghép theo tên như cũ
                SELECT TOP 1 @Dong = ct.Id, @Nhom = ct.NhomViecId, @KHTien = ct.ThanhTien FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET ct
                JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = ct.Id
                WHERE ct.KeHoachId = @KH AND ISNULL(ct.IsDeleted, 0) = 0 AND @cv IS NOT NULL AND l.CongViecId = @cv
                ORDER BY ct.ThanhTien DESC, ct.NgayTao;
                IF @Dong IS NULL
                SELECT TOP 1 @Dong = ct.Id, @Nhom = ct.NhomViecId, @KHTien = ct.ThanhTien FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET ct
                WHERE ct.KeHoachId = @KH AND ISNULL(ct.IsDeleted, 0) = 0 AND @tg IS NOT NULL
                  AND (ct.NoiDungChi = @tg OR ct.NoiDungChi LIKE (@tg + N'%') COLLATE Latin1_General_CI_AI OR @tg LIKE LTRIM(RTRIM(ct.NoiDungChi)) + N'%')
                ORDER BY CASE WHEN ct.NoiDungChi = @tg THEN 0 ELSE 1 END, ct.ThanhTien DESC;
                SET @KcId = (SELECT TOP 1 Id FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI WHERE KeHoachId = @KH AND GhiChu LIKE REPLACE(@Key, N'[', N'[[]') + N'%');
                IF ISNULL(@tien, 0) = 0 AND ISNULL(@ct, 0) = 0
                BEGIN
                    IF @KcId IS NOT NULL DELETE dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI WHERE Id = @KcId;
                END
                ELSE
                BEGIN
                    SET @LuyKe = ISNULL((SELECT SUM(ThanhTienThucTe) FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI WHERE @Dong IS NOT NULL AND DongKeHoachId = @Dong AND (@KcId IS NULL OR Id <> @KcId)), 0) + ISNULL(@tien, 0);
                    SET @GhiChu = @Key + N' ' + CASE WHEN @DaChot = 1 THEN N'Đã duyệt cuối.' ELSE N'TẠM TÍNH theo chấm công thời gian thực — chưa duyệt cuối.' END
                        + CASE WHEN @cn > 0 THEN N' Còn ' + CAST(@cn AS NVARCHAR(10)) + N' ngày công chờ duyệt (ước +' + FORMAT(@ct, 'N0', 'vi-VN') + N' đ).' ELSE N'' END
                        + CASE WHEN @Dong IS NULL THEN N' ⚠ Không có dòng kế hoạch cùng tên công việc «' + ISNULL(@tg, N'?') + N'».'
                               WHEN @KHTien > 0 AND @LuyKe > @KHTien THEN N' ⚠ VƯỢT KẾ HOẠCH: lũy kế ' + FORMAT(@LuyKe, 'N0', 'vi-VN') + N' / kế hoạch ' + FORMAT(@KHTien, 'N0', 'vi-VN') + N' đ.'
                               WHEN @KHTien > 0 AND @LuyKe > @KHTien * 0.9 THEN N' ⚠ Sắp vượt kế hoạch (' + CAST(CAST(ROUND(@LuyKe * 100 / @KHTien, 0) AS INT) AS NVARCHAR(10)) + N'%).' ELSE N'' END;
                    IF @KHTien > 0 AND @LuyKe > @KHTien SET @SoVuot = @SoVuot + 1;
                    IF @KcId IS NULL
                        INSERT dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI (Id, KeHoachId, DongKeHoachId, NhomViecId, TenNhomViec, NoiDungChi, NgayChi, SoNhanSu, KhoiLuongDat, DonGiaChi, ThanhTienThucTe, NguonId, TenNguon, GhiChu, TrangThaiId, SoLuong, DVT, ThoiGian)
                        VALUES (NEWID(), @KH, @Dong, @Nhom, N'Nhân sự (chấm công thời vụ)', LEFT(N'Tiền công thời vụ – ' + ISNULL(@tg, N'việc khác') + N' (chấm công ' + RIGHT(CONVERT(VARCHAR(10), @Thang, 103), 7) + N')', 500),
                                CASE WHEN @Cuoi > CAST(GETDATE() AS DATE) THEN CAST(GETDATE() AS DATE) ELSE @Cuoi END, @sn, @kl, CASE WHEN @kl > 0 THEN ROUND(@tien / @kl, 0) END, @tien,
                                1, CASE WHEN @DaChot = 1 THEN N'Chấm công thời vụ – ĐÃ DUYỆT CUỐI' ELSE N'Chấm công thời vụ – TẠM TÍNH (thời gian thực)' END, LEFT(@GhiChu, 1000), 1, @kl, @dvt, @gio);
                    ELSE
                        UPDATE dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI SET DongKeHoachId = @Dong, NhomViecId = @Nhom, SoNhanSu = @sn, KhoiLuongDat = @kl, DonGiaChi = CASE WHEN @kl > 0 THEN ROUND(@tien / @kl, 0) END,
                               ThanhTienThucTe = @tien, TenNguon = CASE WHEN @DaChot = 1 THEN N'Chấm công thời vụ – ĐÃ DUYỆT CUỐI' ELSE N'Chấm công thời vụ – TẠM TÍNH (thời gian thực)' END,
                               GhiChu = LEFT(@GhiChu, 1000), SoLuong = @kl, DVT = @dvt, ThoiGian = @gio, NgayChi = CASE WHEN @Cuoi > CAST(GETDATE() AS DATE) THEN CAST(GETDATE() AS DATE) ELSE @Cuoi END
                        WHERE Id = @KcId;
                END
                FETCH NEXT FROM ccp INTO @cv, @tg, @dvt, @sn, @gio, @kl, @tien, @cn, @ct;
            END
            CLOSE ccp; DEALLOCATE ccp;
            -- khoản của công việc không còn số liệu trong tháng: xoá
            DELETE k FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k
            WHERE k.KeHoachId = @KH AND k.GhiChu LIKE N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @Thang, 23) + N':%'
              AND NOT EXISTS (SELECT 1 FROM @tt t WHERE k.GhiChu LIKE N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @Thang, 23) + N':' + ISNULL(LOWER(CAST(t.CongViecId AS VARCHAR(36))), N'khac') + N']%' AND (ISNULL(t.Tien, 0) > 0 OR ISNULL(t.ChoTien, 0) > 0));
            IF @SoVuot > 0 SET @CanhBao = CAST(@SoVuot AS NVARCHAR(10)) + N' công việc VƯỢT KẾ HOẠCH chi phí';
        END
        -- BÁO KỊP THỜI người theo dõi chi phí: số tiền đổi / cảnh báo mới (nhắc việc gộp theo ngày; email tối đa 1 lần / dự án / giờ, hoặc ngay khi có cảnh báo mới)
        DECLARE @Cu DECIMAL(18, 0), @CuCho DECIMAL(18, 0), @CbCu NVARCHAR(500), @LucEmail DATETIME;
        SELECT @Cu = SoTien, @CuCho = SoTienCho, @CbCu = CanhBao, @LucEmail = LucEmail FROM dbo.CL_CHAMNHANH_CHIPHI_TB WHERE DuAnId = @DuAnId AND Thang = @Thang;
        IF ISNULL(@Cu, -1) <> @Tong OR ISNULL(@CuCho, -1) <> @TongCho OR ISNULL(@CbCu, N'') <> ISNULL(@CanhBao, N'')
        BEGIN
            DECLARE @TieuDe NVARCHAR(300) = N'Chi phí nhân công thời vụ ' + ISNULL(@Ma, N'') + N' tháng ' + RIGHT(CONVERT(VARCHAR(10), @Thang, 103), 7) + N': ' + FORMAT(@Tong, 'N0', 'vi-VN') + N' đ'
                                         + CASE WHEN @DaChot = 1 THEN N' (đã duyệt cuối)' ELSE N' (tạm tính)' END;
            DECLARE @Nd NVARCHAR(1000) = N'Từ chấm công dự án: ' + FORMAT(@Tong, 'N0', 'vi-VN') + N' đ' + CASE WHEN @Cu IS NOT NULL THEN N' (' + CASE WHEN @Tong >= @Cu THEN N'+' ELSE N'' END + FORMAT(@Tong - @Cu, 'N0', 'vi-VN') + N')' ELSE N'' END
                                       + CASE WHEN @TongCho > 0 THEN N'; chờ duyệt ước +' + FORMAT(@TongCho, 'N0', 'vi-VN') + N' đ' ELSE N'' END
                                       + CASE WHEN @CanhBao IS NOT NULL THEN N'. ⚠ ' + @CanhBao ELSE N'' END + N'. Đã cập nhật «Ghi nhận chi phí thực tế dự án».';
            DECLARE @Url NVARCHAR(400) = N'/GhiNhanChiPhiThucTeDuAn/Index';
            DECLARE @DenCP TABLE (UserId UNIQUEIDENTIFIER, Email NVARCHAR(200));
            INSERT @DenCP SELECT a.Id, COALESCE(NULLIF(t.Email, N''), NULLIF(a.Email, N''))
            FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
            LEFT JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
            WHERE q.TrangThai = 1 AND q.Quyen & 16 = 16 AND (q.DuAnId IS NULL OR q.DuAnId = @DuAnId);
            IF NOT EXISTS (SELECT 1 FROM @DenCP) INSERT @DenCP SELECT Id, NULLIF(Email, N'') FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0;
            DECLARE @NdJ NVARCHAR(MAX) = (SELECT Nd = @Nd, Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE n SET TieuDe = @TieuDe, NoiDung = @NdJ, NgayNhac = GETDATE(), MucDo = CASE WHEN @CanhBao IS NOT NULL THEN 'bad' ELSE 'info' END
            FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN @DenCP d ON d.UserId = n.UserId
            WHERE n.LoaiNhac = 'NHAC' AND n.Url = @Url AND n.TieuDe LIKE N'Chi phí nhân công thời vụ ' + ISNULL(@Ma, N'') + N' %' AND ISNULL(n.DaDoc, 0) = 0 AND n.NgayTao >= CAST(CAST(GETDATE() AS DATE) AS DATETIME);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.UserId, 'NHAC', @TieuDe, @NdJ, @Url, CASE WHEN @CanhBao IS NOT NULL THEN 'bad' ELSE 'info' END, 0, 0, GETDATE(), ISNULL(@Nguoi, N'chamnhanh'), GETDATE()
            FROM @DenCP d WHERE d.UserId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = d.UserId AND n.LoaiNhac = 'NHAC' AND n.Url = @Url
                       AND n.TieuDe LIKE N'Chi phí nhân công thời vụ ' + ISNULL(@Ma, N'') + N' %' AND ISNULL(n.DaDoc, 0) = 0 AND n.NgayTao >= CAST(CAST(GETDATE() AS DATE) AS DATETIME));
            DECLARE @GuiThu BIT = CASE WHEN @LucEmail IS NULL OR @LucEmail < DATEADD(HOUR, -1, GETDATE()) OR (@CanhBao IS NOT NULL AND ISNULL(@CbCu, N'') <> @CanhBao) THEN 1 ELSE 0 END;
            IF @GuiThu = 1
                INSERT dbo.CL_CHAMNHANH_THUGUI (DuAnId, Den, TieuDe, Html)
                SELECT DISTINCT @DuAnId, d.Email, N'[SmartBee] ' + @TieuDe,
                       N'<div style="font-family:Arial,sans-serif;font-size:14px;color:#222"><p><b>' + @TieuDe + N'</b></p><p>Dự án: ' + ISNULL(@Ten, N'') + N' (' + ISNULL(@Ma, N'') + N')</p><p>' + @Nd + N'</p>'
                       + N'<p><a href="[[GOC]]/GhiNhanChiPhiThucTeDuAn/Index">Mở Ghi nhận chi phí thực tế dự án</a> · <a href="[[GOC]]/ChamCongChinhLy?chamnhanh=1&amp;tab=tq&amp;duAnId=' + LOWER(CAST(@DuAnId AS VARCHAR(36))) + N'">Tổng quan chấm công</a></p>'
                       + N'<p style="color:#888;font-size:12px">Thư tự động từ chấm công dự án — số liệu tạm tính đến khi duyệt cuối.</p></div>'
                FROM @DenCP d WHERE d.Email LIKE N'%_@_%._%';
            MERGE dbo.CL_CHAMNHANH_CHIPHI_TB AS o USING (SELECT 1 x) s ON o.DuAnId = @DuAnId AND o.Thang = @Thang
            WHEN MATCHED THEN UPDATE SET SoTien = @Tong, SoTienCho = @TongCho, CanhBao = @CanhBao, LucBao = GETDATE(), LucEmail = CASE WHEN @GuiThu = 1 THEN GETDATE() ELSE LucEmail END
            WHEN NOT MATCHED THEN INSERT (DuAnId, Thang, SoTien, SoTienCho, CanhBao, LucBao, LucEmail) VALUES (@DuAnId, @Thang, @Tong, @TongCho, @CanhBao, GETDATE(), CASE WHEN @GuiThu = 1 THEN GETDATE() END);
        END
    END TRY
    BEGIN CATCH
        IF XACT_STATE() = 0 INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham) VALUES ('HO', 'TUCHOI', LEFT(N'Đồng bộ chi phí lỗi: ' + ERROR_MESSAGE(), 300), @DuAnId, @Ngay, @Nguoi);
    END CATCH
END
GO

-- Đã chạy DEV 14/12/2026 chiều (md5 sp_CL_CHAMNHANH_DongBoChiPhi = C82AFD94); thử: chấm công ghi chi phí vào đúng dòng công việc tạo từ tab Kế hoạch. PROD đọc thử: 0/28 khoản chấm công hiện có đổi dòng.
-- PROD: CHƯA chạy — chờ chủ dự án «chạy PROD». Sao lưu: _saoluu_sp_CL_CHAMNHANH_DongBoChiPhi_truoc_lienket_14-12.sql.
-- PROD ✓ 14/12/2026 tối (chủ dự án «Chạy PROD»): md5 DEV = PROD C82AFD94.
