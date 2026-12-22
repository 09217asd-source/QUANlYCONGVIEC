/* 15/12/2026 — chủ dự án «chỉ cho phép vietlq, hieutc, hailq sửa thôi»: sửa giờ chấm công cần chức năng SYS_MENU riêng (admin bật / tắt ở Phân quyền).
   DEV ✓ 15/12/2026 · PROD ✓ 15/12/2026 («Chạy PROD», lô 32251EC2-49DD-40CE-B683-E27C3E6385E7). Phục hồi: cc_quyen_suagio_3nguoi_phuchoi_15-12.sql */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
SET XACT_ABORT ON;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'quanlychamcong_suagiocontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT 'quanlychamcong_suagiocontroller', 'quanlychamcong', 'suagio', N'Chấm công · Sửa giờ của nhân viên', NhomQuyenId, 16, 1, 0, 0, 0, 0, 0, 1, 0 FROM dbo.SYS_MENU WHERE ControllerName = 'quanlychamcongcontroller';
-- +: cấp chức năng sửa giờ (3 người chủ dự án chọn + admin quản trị) · −: bỏ Thêm (2) / Sửa (4) / Xoá (8) ở màn «Quản lý chấm công» của người khác, giữ Xem / Duyệt / Thống kê
DECLARE @ds TABLE (U VARCHAR(50), C VARCHAR(100), Them INT, Bo INT);
INSERT @ds VALUES ('vietlq','quanlychamcong_suagiocontroller',1,0),('hieutc','quanlychamcong_suagiocontroller',1,0),('hailq','quanlychamcong_suagiocontroller',1,0),('admin','quanlychamcong_suagiocontroller',1,0);
INSERT @ds SELECT UserName,'quanlychamcongcontroller',0,14 FROM dbo.TAIKHOAN
 WHERE ISNULL(IsDeleted,0)=0 AND ISNULL(IsActived,1)=1 AND LOWER(UserName) NOT IN ('vietlq','hieutc','hailq','admin','ceo') AND dbo.fn_HT_QuyenHieuLuc_Ma(UserName,'quanlychamcongcontroller') & 14 <> 0;
DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @ly NVARCHAR(300) = N'quyen-suagio-1512: chủ dự án «chỉ cho phép vietlq, hieutc, hailq sửa thôi»';
DECLARE @x TABLE (TaiKhoanId UNIQUEIDENTIFIER, C VARCHAR(100), Co BIT, BoCu INT, ThemCu INT, BoMoi INT, ThemMoi INT);
INSERT @x SELECT t.Id, d.C, CASE WHEN r.TaiKhoanId IS NULL THEN 0 ELSE 1 END, ISNULL(r.MaBo,0), ISNULL(r.MaThem,0), ISNULL(r.MaBo,0) | d.Bo, ISNULL(r.MaThem,0) | d.Them
FROM @ds d JOIN dbo.TAIKHOAN t ON t.UserName = d.U AND ISNULL(t.IsDeleted,0)=0 LEFT JOIN dbo.HT_QUYEN_RIENG r ON r.TaiKhoanId = t.Id AND r.ControllerName = d.C;
DELETE @x WHERE BoCu = BoMoi AND ThemCu = ThemMoi;
BEGIN TRAN;
INSERT dbo.HT_QUYEN_RIENG_LS (Id, Lo, TaiKhoanId, ControllerName, MaBoCu, MaBoMoi, LyDo, Nguoi, Luc, DaPhucHoi, MaThemCu, MaThemMoi)
SELECT NEWID(), @lo, TaiKhoanId, C, BoCu, BoMoi, @ly + CASE WHEN Co = 0 THEN N' [mới]' ELSE N'' END, 'claude:suagio-1512', GETDATE(), 0, ThemCu, ThemMoi FROM @x;
UPDATE r SET MaBo = x.BoMoi, MaThem = x.ThemMoi, NguoiSua = 'claude:suagio-1512', NgaySua = GETDATE(), LyDo = LEFT(ISNULL(r.LyDo + N' · ', N'') + @ly, 400) FROM dbo.HT_QUYEN_RIENG r JOIN @x x ON x.TaiKhoanId = r.TaiKhoanId AND x.C = r.ControllerName;
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem) SELECT TaiKhoanId, C, BoMoi, @ly, 'claude:suagio-1512', GETDATE(), ThemMoi FROM @x WHERE Co = 0;
COMMIT;
GO
/* 14/12/2026 WF-G-1412: chụp điểm KPI khi nhân viên xác nhận bảng công + khoá sửa giờ sau hạn xác nhận (fn_CC_BangCong_KhoaHan). Bản trước md5 F75C0A44 */

/* WF-E-1412 (14/12/2026, Workforce Đợt E): dấu hiệu làm việc quá sức (fn_CC_KietSuc) ở Hôm nay / bảng công khai cho người xem được giờ + nhắc tuần người quản lý trực tiếp. */

/* WF-B-1412 (14/12/2026, rà soát Workforce 5 trụ cột — Đợt B): ngưỡng đi muộn cấu hình, nhắc sau N phút, nhắc vắng chưa giải trình cuối tháng, IP / thiết bị lượt điện thoại. */
CREATE OR ALTER PROCEDURE dbo.sp_CC_CongTy_TheoDoi
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(@iNguoi)), N'');
    IF @u IS NULL OR @u LIKE N'ns:%' THROW 51801, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @GraceMuon INT = dbo.fn_CC_GraceMuon();   -- WF-B-1412: ngưỡng đi muộn / về sớm (CC_NHAC_TUDONG.GraceMuonPhut 15–60, mặc định 15 = như trước)

    /* ---------- ctytd-ghi: người chấm tự ghi lượt vừa chấm (sau ChamCongTaiHienTruong/Post thành công) ---------- */
    IF @iLenh = 'ctytd-ghi'
    BEGIN
        DECLARE @Tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @Tk IS NULL THROW 51802, N'Không tìm thấy tài khoản.', 1;
        DECLARE @Kieu VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Kieu'), 'CTY')), @Vao BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.IsCheckIn')), 1),
                @Lat DECIMAL(12, 8) = TRY_CONVERT(DECIMAL(12, 8), JSON_VALUE(@j, '$.Lat')), @Lon DECIMAL(12, 8) = TRY_CONVERT(DECIMAL(12, 8), JSON_VALUE(@j, '$.Lon')),
                @Acc INT = TRY_CONVERT(INT, ROUND(TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.DoChinhXac')), 0)), @MayAnh BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.MayAnh')), 0);
        DECLARE @IpG NVARCHAR(64) = LEFT(NULLIF(JSON_VALUE(@j, '$._ip'), N''), 64), @TbG NVARCHAR(400) = LEFT(NULLIF(JSON_VALUE(@j, '$._tb'), N''), 400);   -- WF-B-1412
        IF @Kieu NOT IN ('CTY', 'WFH', 'CONGTAC', 'DUAN') SET @Kieu = 'CTY';
        IF @Lat NOT BETWEEN -90 AND 90 OR @Lon NOT BETWEEN -180 AND 180 SELECT @Lat = NULL, @Lon = NULL;
        DECLARE @Cc UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.CHAMCONG WHERE NhanVienId = @Tk AND CAST(NgayThang AS DATE) = @HomNay AND ISNULL(IsDeleted, 0) = 0 ORDER BY GioVao);
        -- chống ghi trùng: cùng người + cùng loại trong 2 phút
        IF EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUKIEN WHERE TaiKhoanId = @Tk AND Ngay = @HomNay AND Loai = CASE WHEN @Vao = 1 THEN 'VAO' ELSE 'RA' END AND ThoiGian > DATEADD(MINUTE, -2, GETDATE()))
        BEGIN SELECT (SELECT 1 AS Trung FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
        DECLARE @Kc INT, @Bk INT, @TenCty NVARCHAR(300);
        IF @Lat IS NOT NULL AND @Kieu = 'CTY'
            SELECT TOP 1 @Kc = CAST(ROUND(geography::Point(@Lat, @Lon, 4326).STDistance(geography::Point(v.LAT, v.LON, 4326)), 0) AS INT), @Bk = ISNULL(v.BanKinhM, 200), @TenCty = v.Ten
            FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'CONGTY' AND v.LAT IS NOT NULL AND v.LON IS NOT NULL
            ORDER BY geography::Point(@Lat, @Lon, 4326).STDistance(geography::Point(v.LAT, v.LON, 4326));
        IF @Lat IS NOT NULL AND @Kieu = 'CONGTAC'   -- WF-D-1412: công tác theo dự án → so điểm dự án gần nhất của lịch công tác (không so văn phòng)
            SELECT TOP 1 @Kc = g.KhoangCachM, @Bk = g.BanKinhM, @TenCty = N'dự án ' + d.MaDuAn
            FROM dbo.fn_CC_DangKyNgay(@Tk, @HomNay) x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
            CROSS APPLY dbo.fn_CL_CHAMNHANH_DiemGan(x.DuAnId, @Lat, @Lon) g
            WHERE x.Loai = 'CONGTAC' AND g.KhoangCachM IS NOT NULL ORDER BY g.KhoangCachM;
        DECLARE @Ngoai BIT = CASE WHEN @Kc IS NOT NULL AND @Kc > @Bk + ISNULL(CASE WHEN @Acc < 100 THEN @Acc END, 0) THEN 1 ELSE 0 END;
        INSERT dbo.CC_CONGTY_SUKIEN (TaiKhoanId, Ngay, Loai, Kieu, ChamCongId, Lat, Lon, DoChinhXacM, KhoangCachM, BanKinhM, NgoaiBanKinh, MayAnh, NguoiTao, IP, ThietBi)
        VALUES (@Tk, @HomNay, CASE WHEN @Vao = 1 THEN 'VAO' ELSE 'RA' END, @Kieu, @Cc, @Lat, @Lon, @Acc, @Kc, @Bk, @Ngoai, @MayAnh, LEFT(@u, 100), @IpG, @TbG);
        SELECT (SELECT @Kc AS KhoangCachM, @Bk AS BanKinhM, @Ngoai AS NgoaiBanKinh, @TenCty AS CongTy FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- Đợt 3 (10/12): ctytd-tonghop — TỔNG HỢP CHẤM CÔNG CÔNG TY THEO KỲ (tuần / tháng / quý, tối đa 93 ngày) ----------
       Mỗi ngày = kết quả màn «Hôm nay» (cùng quy tắc: chấm công dự án = đã chấm, chờ máy, nghỉ phép, ngày nghỉ theo lịch) lưu ở CC_CONGTY_NGAY.
       Ngày chưa có / vừa có sửa chấm công / sửa giờ sau lần tính / còn trong 3 ngày sửa sai → tính lại; hôm nay luôn tính lại; TinhLai = 1 (quản lý toàn công ty) tính lại cả kỳ.
       Phạm vi: ceo / Sửa-Duyệt «Quản lý chấm công» / Xem Lương → toàn công ty (như màn Hôm nay); người quản lý → cấp dưới (TAIKHOAN.NguoiQuanLyId). */
    /* ---------- Đợt 4 (10/12): MÁY CHẤM CÔNG — ctytd-may-ds (mã chưa gắn) · ctytd-may-gan (gán mã → tài khoản, áp lại lượt đã lưu)
       · ctytd-may-nhatky (BE đọc tệp nhật ký máy chấm công trên máy chủ → @j.Luot, ghi lại lượt còn thiếu, trùng tự bỏ).
       Quyền: ceo / Sửa-Duyệt «Quản lý chấm công». ---------- */
    IF @iLenh IN ('ctytd-may-tt', 'ctytd-may-dongbo', 'ctytd-may-ds', 'ctytd-may-gan', 'ctytd-may-nhatky', 'ctytd-may-ra', 'ctytd-may-khongdung')   -- Đợt 5: + rà mã / không dùng máy
    BEGIN
        IF NOT (dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0)
            THROW 51850, N'Cần quyền Sửa / Duyệt «Quản lý chấm công» để xử lý dữ liệu máy chấm công.', 1;
        IF @iLenh = 'ctytd-may-tt' BEGIN EXEC dbo.sp_CC_May_TrangThai; RETURN; END   -- MAYTT-1512: trạng thái đường nhận dữ liệu máy
        IF @iLenh = 'ctytd-may-dongbo'   -- MAYTT-1512: «Đồng bộ ngay» — BE (MayChamCongScheduler) đọc lại 35 ngày trong ≤ 10 giây
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_KETNOI WHERE Nguon = 'DOC') INSERT dbo.CC_MAY_KETNOI (Nguon) VALUES ('DOC');
            UPDATE dbo.CC_MAY_KETNOI SET YeuCau = GETDATE() WHERE Nguon = 'DOC';
            EXEC dbo.sp_CC_May_TrangThai; RETURN;
        END
        IF @iLenh = 'ctytd-may-gan'
        BEGIN
            DECLARE @MaG NVARCHAR(50) = LTRIM(RTRIM(JSON_VALUE(@j, '$.MaMay'))), @TkG UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TkId'));
            IF ISNULL(@MaG, N'') = N'' THROW 51851, N'Thiếu mã máy chấm công.', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @TkG AND ISNULL(IsDeleted, 0) = 0) THROW 51852, N'Không tìm thấy tài khoản cần gán.', 1;
            DECLARE @TkCu UNIQUEIDENTIFIER = (SELECT TaiKhoanId FROM dbo.CC_MAY_MA WHERE MaMay = @MaG);
            SET XACT_ABORT ON; BEGIN TRAN;
                IF @TkCu IS NULL INSERT dbo.CC_MAY_MA (MaMay, TaiKhoanId, NguoiGan, NgayGan) VALUES (@MaG, @TkG, @u, GETDATE());
                ELSE UPDATE dbo.CC_MAY_MA SET TaiKhoanId = @TkG, NguoiGan = @u, NgayGan = GETDATE() WHERE MaMay = @MaG;
                INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay) VALUES (@MaG, @TkCu, @TkG, @u, GETDATE());
                DECLARE @Lg BIGINT, @SoAp INT = 0, @Kq VARCHAR(10);
                DECLARE cg CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaG AND TrangThai = 'CHUAGAN' ORDER BY ThoiGian;
                OPEN cg; FETCH NEXT FROM cg INTO @Lg;
                WHILE @@FETCH_STATUS = 0
                BEGIN
                    EXEC dbo.sp_CC_May_GhiLuot @LuotId = @Lg, @oKetQua = @Kq OUTPUT;
                    IF @Kq = 'GHI' SET @SoAp += 1;
                    FETCH NEXT FROM cg INTO @Lg;
                END
                CLOSE cg; DEALLOCATE cg;
            COMMIT;
            SELECT (SELECT @MaG AS MaMay, @SoAp AS SoLuot FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        IF @iLenh = 'ctytd-may-nhatky'
        BEGIN
            DECLARE @Nk TABLE (Ma NVARCHAR(50), Tg DATETIME, Serial NVARCHAR(100));
            INSERT @Nk SELECT DISTINCT LTRIM(RTRIM(x.Ma)), TRY_CONVERT(DATETIME, STUFF(STUFF(STUFF(x.Tg, 9, 0, ' '), 12, 0, ':'), 15, 0, ':')), x.Serial
            FROM OPENJSON(@j, '$.Luot') WITH (Ma NVARCHAR(50) '$.Ma', Tg VARCHAR(14) '$.Tg', Serial NVARCHAR(100) '$.Serial') x WHERE LEN(x.Tg) = 14;
            DECLARE @NkMa NVARCHAR(50), @NkTg DATETIME, @NkSe NVARCHAR(100), @NkKq VARCHAR(10), @Moi INT = 0, @Trung INT = 0, @Cg INT = 0, @Loi INT = 0;
            DECLARE cn CURSOR LOCAL FAST_FORWARD FOR SELECT Ma, Tg, Serial FROM @Nk WHERE Tg IS NOT NULL AND ISNULL(Ma, N'') <> N'' ORDER BY Tg;
            OPEN cn; FETCH NEXT FROM cn INTO @NkMa, @NkTg, @NkSe;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                SET @NkKq = NULL;
                BEGIN TRY EXEC dbo.sp_CC_May_GhiLuot @MaMay = @NkMa, @ThoiGian = @NkTg, @Serial = @NkSe, @Nguon = 'NHATKY', @oKetQua = @NkKq OUTPUT; END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; SET @NkKq = 'LOI'; END CATCH
                IF @NkKq = 'GHI' SET @Moi += 1; ELSE IF @NkKq = 'TRUNG' SET @Trung += 1; ELSE IF @NkKq = 'CHUAGAN' SET @Cg += 1; ELSE SET @Loi += 1;
                FETCH NEXT FROM cn INTO @NkMa, @NkTg, @NkSe;
            END
            CLOSE cn; DEALLOCATE cn;
            SELECT (SELECT (SELECT COUNT(*) FROM @Nk) AS Tong, @Moi AS Moi, @Trung AS Trung, @Cg AS ChuaGan, @Loi + (SELECT COUNT(*) FROM @Nk WHERE Tg IS NULL OR ISNULL(Ma, N'') = N'') AS Loi,
                           TRY_CONVERT(INT, JSON_VALUE(@j, '$.SoTep')) AS SoTep, JSON_VALUE(@j, '$.TuNgay') AS TuNgay, JSON_VALUE(@j, '$.DenNgay') AS DenNgay, CASE WHEN JSON_VALUE(@j, '$.CoThuMuc') = 'true' THEN 1 ELSE 0 END AS CoThuMuc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        /* Đợt 5 (10/12): ctytd-may-khongdung {TkId, KhongDung} — đánh dấu người không dùng máy chấm công (làm hiện trường / dự án) để rà soát gọn */
        IF @iLenh = 'ctytd-may-khongdung'
        BEGIN
            DECLARE @TkKd UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TkId')), @Kd BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.KhongDung')), 1);
            IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @TkKd AND ISNULL(IsDeleted, 0) = 0) THROW 51853, N'Không tìm thấy tài khoản.', 1;
            IF @Kd = 1 AND NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_KHONGDUNG WHERE TaiKhoanId = @TkKd) INSERT dbo.CC_MAY_KHONGDUNG (TaiKhoanId, Nguoi, Ngay) VALUES (@TkKd, @u, GETDATE());
            IF @Kd = 0 DELETE dbo.CC_MAY_KHONGDUNG WHERE TaiKhoanId = @TkKd;
            INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay) VALUES (CASE WHEN @Kd = 1 THEN N'(không dùng máy)' ELSE N'(dùng máy lại)' END, @TkKd, @TkKd, @u, GETDATE());
            SELECT (SELECT CAST(@TkKd AS VARCHAR(36)) AS TkId, @Kd AS KhongDung FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        /* Đợt 5 (10/12): ctytd-may-ra — RÀ MÃ MÁY CHẤM CÔNG: nhân viên công ty (có kết quả ngày 35 ngày qua) + mã máy hiện có (MaNV / mã nhân sự / gán tay),
           lượt máy 35 ngày, ngày chưa chấm; tình trạng MAY (máy đã nhận lượt) · CHUATHAY (có mã, 35 ngày chưa thấy lượt) · KHONGMA (không mã máy) · KHONGDUNG.
           Mã chưa gắn + GỢI Ý người: người «chưa chấm» đúng những ngày mã đó có lượt, chưa có lượt máy riêng → điểm = số ngày khớp / số ngày mã có lượt. */
        IF @iLenh = 'ctytd-may-ra'
        BEGIN
            DECLARE @Tu35 DATE = DATEADD(DAY, -35, @HomNay);
            DECLARE @RaNg TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(200), PhongBan NVARCHAR(300), SoNgayLam INT, SoChua INT, LuotMay INT, MayCuoi DATETIME);
            INSERT @RaNg (TkId, HoTen, PhongBan, SoNgayLam, SoChua)
            SELECT n.TaiKhoanId, MAX(n.HoTen), MAX(n.PhongBan), SUM(CASE WHEN n.HeSoNgay > 0 THEN 1 ELSE 0 END), SUM(CASE WHEN n.HeSoNgay > 0 AND n.TrangThai = 'CHUA' THEN 1 ELSE 0 END)
            FROM dbo.CC_CONGTY_NGAY n JOIN dbo.TAIKHOAN t ON t.Id = n.TaiKhoanId AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
            WHERE n.Ngay >= @Tu35 GROUP BY n.TaiKhoanId;
            UPDATE g SET LuotMay = l.So, MayCuoi = l.Cuoi
            FROM @RaNg g CROSS APPLY (SELECT COUNT(*) AS So, MAX(ThoiGian) AS Cuoi FROM dbo.CC_MAY_LUOTCHAM x WHERE x.TaiKhoanId = g.TkId AND x.ThoiGian >= @Tu35) l;
            -- mã chưa gắn: ngày có lượt
            DECLARE @RaCg TABLE (MaMay NVARCHAR(50), Ngay DATE, PRIMARY KEY (MaMay, Ngay));
            INSERT @RaCg SELECT DISTINCT MaMay, CAST(ThoiGian AS DATE) FROM dbo.CC_MAY_LUOTCHAM WHERE TrangThai = 'CHUAGAN' AND ThoiGian >= @Tu35;
            DECLARE @RaGy TABLE (MaMay NVARCHAR(50), TkId UNIQUEIDENTIFIER, Khop INT, Tong INT);
            INSERT @RaGy
            SELECT c.MaMay, g.TkId, COUNT(*), (SELECT COUNT(*) FROM @RaCg c2 WHERE c2.MaMay = c.MaMay)
            FROM @RaCg c JOIN dbo.CC_CONGTY_NGAY n ON n.Ngay = c.Ngay AND n.TrangThai = 'CHUA'
                 JOIN @RaNg g ON g.TkId = n.TaiKhoanId AND ISNULL(g.LuotMay, 0) = 0
            WHERE NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_KHONGDUNG k WHERE k.TaiKhoanId = g.TkId)
            GROUP BY c.MaMay, g.TkId;
            SELECT (SELECT
                JSON_QUERY(ISNULL((SELECT CAST(g.TkId AS VARCHAR(36)) AS TkId, g.HoTen, g.PhongBan, t.UserName, NULLIF(t.MaNV, N'') AS MaNV, ns.MaNhanSu,
                                          (SELECT STRING_AGG(m.MaMay, N', ') FROM dbo.CC_MAY_MA m WHERE m.TaiKhoanId = g.TkId) AS MaGan,
                                          ISNULL(g.LuotMay, 0) AS LuotMay, CONVERT(VARCHAR(16), g.MayCuoi, 120) AS MayCuoi, g.SoNgayLam, g.SoChua,
                                          TinhTrang = CASE WHEN k.TaiKhoanId IS NOT NULL THEN 'KHONGDUNG'
                                                           WHEN ISNULL(g.LuotMay, 0) > 0 THEN 'MAY'
                                                           WHEN ISNULL(t.MaNV, N'') <> N'' OR EXISTS (SELECT 1 FROM dbo.CC_MAY_MA m WHERE m.TaiKhoanId = g.TkId)
                                                                OR (ns.MaNhanSu IS NOT NULL AND ns.MaNhanSu NOT LIKE N'%[^0-9]%') THEN 'CHUATHAY'
                                                           ELSE 'KHONGMA' END
                                   FROM @RaNg g JOIN dbo.TAIKHOAN t ON t.Id = g.TkId LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId
                                   LEFT JOIN dbo.CC_MAY_KHONGDUNG k ON k.TaiKhoanId = g.TkId
                                   ORDER BY CASE WHEN k.TaiKhoanId IS NOT NULL THEN 3 WHEN ISNULL(g.LuotMay, 0) > 0 THEN 2 ELSE 1 END, g.SoChua DESC, g.HoTen FOR JSON PATH), N'[]')) AS Nguoi,
                JSON_QUERY(ISNULL((SELECT l.MaMay, COUNT(*) AS SoLuot, COUNT(DISTINCT CAST(l.ThoiGian AS DATE)) AS SoNgay,
                                          CONVERT(VARCHAR(16), MIN(l.ThoiGian), 120) AS Dau, CONVERT(VARCHAR(16), MAX(l.ThoiGian), 120) AS Cuoi,
                                          JSON_QUERY(ISNULL((SELECT TOP 3 CAST(y.TkId AS VARCHAR(36)) AS TkId, g.HoTen, y.Khop, y.Tong FROM @RaGy y JOIN @RaNg g ON g.TkId = y.TkId
                                                             WHERE y.MaMay = l.MaMay AND y.Khop * 2 >= y.Tong ORDER BY y.Khop DESC, g.HoTen FOR JSON PATH), N'[]')) AS GoiY
                                   FROM dbo.CC_MAY_LUOTCHAM l WHERE l.TrangThai = 'CHUAGAN' AND l.ThoiGian >= @Tu35
                                   GROUP BY l.MaMay ORDER BY COUNT(*) DESC FOR JSON PATH), N'[]')) AS ChuaGan,
                JSON_QUERY(ISNULL((SELECT m.MaMay, CAST(m.TaiKhoanId AS VARCHAR(36)) AS TkId, ISNULL(n.HoTen, t.UserName) AS HoTen, m.NguoiGan, CONVERT(VARCHAR(16), m.NgayGan, 120) AS NgayGan
                                   FROM dbo.CC_MAY_MA m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId ORDER BY m.NgayGan DESC FOR JSON PATH), N'[]')) AS DaGan,
                (SELECT CONVERT(VARCHAR(16), MAX(NgayNhan), 120) FROM dbo.CC_MAY_LUOTCHAM WHERE Nguon = 'NHATKY') AS NhatKyCuoi
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        -- ctytd-may-ds: mã chưa gắn (35 ngày) + mã đã gán tay
        SELECT (SELECT
            JSON_QUERY(ISNULL((SELECT l.MaMay, COUNT(*) AS SoLuot, CONVERT(VARCHAR(16), MIN(l.ThoiGian), 120) AS Dau, CONVERT(VARCHAR(16), MAX(l.ThoiGian), 120) AS Cuoi,
                                      COUNT(DISTINCT CAST(l.ThoiGian AS DATE)) AS SoNgay
                               FROM dbo.CC_MAY_LUOTCHAM l WHERE l.TrangThai = 'CHUAGAN' AND l.ThoiGian >= DATEADD(DAY, -35, CAST(GETDATE() AS DATE))
                               GROUP BY l.MaMay ORDER BY COUNT(*) DESC FOR JSON PATH), N'[]')) AS ChuaGan,
            JSON_QUERY(ISNULL((SELECT m.MaMay, CAST(m.TaiKhoanId AS VARCHAR(36)) AS TkId, ISNULL(n.HoTen, t.UserName) AS HoTen, m.NguoiGan, CONVERT(VARCHAR(16), m.NgayGan, 120) AS NgayGan
                               FROM dbo.CC_MAY_MA m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId ORDER BY m.NgayGan DESC FOR JSON PATH), N'[]')) AS DaGan,
            (SELECT CONVERT(VARCHAR(16), MAX(NgayNhan), 120) FROM dbo.CC_MAY_LUOTCHAM WHERE Nguon = 'NHATKY') AS NhatKyCuoi
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- Đợt 5 (10/12): ctytd-cuatoi {Thang} — phần bổ sung cho «Công của tôi» (ct-thang): lịch ngày nghỉ / lễ theo chính sách, ảnh lúc chấm,
       lần sửa giờ (ai / lý do), giải trình đi muộn, ngày bị trừ điểm «Thiếu chấm công» (fn_HR_ThieuChamCong_Ngay = đúng nguồn tính điểm tháng) + tổng điểm trừ. Chỉ của chính mình. */
    IF @iLenh = 'ctytd-cuatoi'
    BEGIN
        DECLARE @TkCt UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @TkCt IS NULL THROW 51860, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @C1 DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
        SET @C1 = DATEFROMPARTS(YEAR(@C1), MONTH(@C1), 1);
        DECLARE @C2 DATE = EOMONTH(@C1);
        DECLARE @CNg TABLE (Ngay DATE PRIMARY KEY);
        ;WITH n AS (SELECT 0 AS i UNION ALL SELECT i + 1 FROM n WHERE i < 30) INSERT @CNg SELECT DATEADD(DAY, i, @C1) FROM n WHERE DATEADD(DAY, i, @C1) <= @C2;
        DECLARE @Tru TABLE (Ngay DATE PRIMARY KEY, Ma VARCHAR(5), XacNhan VARCHAR(10), Tinh BIT);
        IF OBJECT_ID('dbo.fn_HR_ThieuChamCong_Ngay') IS NOT NULL
            INSERT @Tru SELECT Ngay, MAX(Ma), MAX(XacNhan), MAX(CAST(Tinh AS INT)) FROM dbo.fn_HR_ThieuChamCong_Ngay(YEAR(@C1), MONTH(@C1)) WHERE TaiKhoanId = @TkCt GROUP BY Ngay;
        DECLARE @DiemNgay DECIMAL(6, 2), @TranDiem DECIMAL(6, 2);
        IF OBJECT_ID('dbo.fn_HR_ThieuChamCong_MucTru') IS NOT NULL SELECT @DiemNgay = DiemMoiNgay, @TranDiem = TranDiem FROM dbo.fn_HR_ThieuChamCong_MucTru(@C1);
        DECLARE @SoTinh INT = (SELECT COUNT(*) FROM @Tru WHERE Tinh = 1), @SoCho INT = (SELECT COUNT(*) FROM @Tru WHERE ISNULL(Tinh, 0) = 0);
        SELECT (SELECT CONVERT(VARCHAR(7), @C1, 126) AS Thang, @GraceMuon AS Grace, @DiemNgay AS DiemMoiNgay, @TranDiem AS TranDiem, @SoTinh AS SoNgayTru, @SoCho AS SoNgayChoXacNhan,
                       CASE WHEN @DiemNgay IS NULL THEN NULL WHEN @SoTinh * @DiemNgay > ISNULL(@TranDiem, 1000) THEN @TranDiem ELSE @SoTinh * @DiemNgay END AS DiemTru,
                       dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@C1), MONTH(@C1)) AS KhoaChiTra,
                       JSON_QUERY((SELECT YEAR(@C1) AS Nam, SUM(MucNam + TonDauKy) AS DuocHuong, SUM(DaNghi) AS DaNghi, SUM(DangXuLy) AS DangXuLy, SUM(ConLai) AS ConLai   -- Đợt 8: phép năm (giờ)
                                   FROM dbo.fn_HR_PhepNam(YEAR(@C1), @TkCt) WHERE LaPhepNam = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS PhepNam,
                       (SELECT COUNT(*) FROM dbo.HR_CC_DOICA WHERE DoiVoiTkId = @TkCt AND TrangThai = 'CHO_DT') AS DoiCaNho,
                       (SELECT COUNT(*) FROM dbo.HR_CC_DOICA WHERE TaiKhoanId = @TkCt AND TrangThai IN ('CHO', 'CHO_DT')) AS DoiCaGui,
                       (SELECT ConLai FROM dbo.fn_HR_PhepNam(YEAR(@C1), @TkCt) WHERE LoaiPhepId = '9B000000-0000-4000-8000-000000000001') AS NghiBuConLai,   -- Đợt 9: quỹ nghỉ bù (giờ)
            JSON_QUERY(ISNULL((
                SELECT CONVERT(VARCHAR(10), g.Ngay, 23) AS Ngay, l.HeSo, l.TenNghi,
                       CAST(cc.Id AS VARCHAR(36)) AS CcId,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.CHAMCONG_DINHKEM a WHERE a.ChamCongId = cc.Id) THEN 1 ELSE 0 END AS CoAnh,
                       (SELECT COUNT(*) FROM dbo.CC_CONGTY_SUAGIO s WHERE s.TaiKhoanId = @TkCt AND s.Ngay = g.Ngay) AS SoSua,
                       JSON_QUERY((SELECT TOP 1 s.Loai, s.NguoiSua, CONVERT(VARCHAR(16), s.NgaySua, 120) AS NgaySua, s.LyDo,
                                          CONVERT(VARCHAR(5), s.GioVaoCu, 108) AS VaoCu, CONVERT(VARCHAR(5), s.GioRaCu, 108) AS RaCu,
                                          CONVERT(VARCHAR(5), s.GioVaoMoi, 108) AS VaoMoi, CONVERT(VARCHAR(5), s.GioRaMoi, 108) AS RaMoi
                                   FROM dbo.CC_CONGTY_SUAGIO s WHERE s.TaiKhoanId = @TkCt AND s.Ngay = g.Ngay ORDER BY s.NgaySua DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS SuaCuoi,
                       (SELECT TOP 1 b.Loai FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = @TkCt AND b.Ngay = g.Ngay AND b.TrangThai IN (0, 1, 9) ORDER BY b.NgayTao DESC) AS BsLoai,
                       (SELECT COUNT(*) FROM dbo.HR_CHAMCONG_BOSUNG_ANH h WHERE h.DaXoa = 0 AND h.BoSungId = (SELECT TOP 1 b.Id FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = @TkCt AND b.Ngay = g.Ngay AND b.TrangThai IN (0, 1, 9) ORDER BY b.NgayTao DESC)) AS BsAnh,
                       t.Ma AS TruMa, t.XacNhan AS TruXacNhan, t.Tinh AS TruTinh,
                       o.GioOT AS OtKhai, o.GioNgoaiCa AS OtCoMat, o.Lech AS OtLech, cn.TenCa AS CaGan,   -- Đợt 7
                       CONVERT(VARCHAR(5), cn.Bd, 108) AS CaBd, CONVERT(VARCHAR(5), cn.Kt, 108) AS CaKt,
                       cn.Nguon AS CaNguon, ot.GioDuyet AS OtDuyet, ot.GioChoCon AS OtChoCon, ot.GioChoHt AS OtChoHt,   -- Đợt 8
                       (SELECT TOP 1 d.TrangThai FROM dbo.HR_CC_DOICA d WHERE d.Ngay = g.Ngay AND (d.TaiKhoanId = @TkCt OR d.DoiVoiTkId = @TkCt) AND d.TrangThai IN ('CHO', 'CHO_DT')) AS DoiCaCho,
                       nb.SoGio AS NghiBu, CAST(nb.Id AS VARCHAR(36)) AS NbId,   -- Đợt 9: nghỉ bù + giờ sai (ra trước vào / ra khác ngày, trừ ca qua đêm)
                       CASE WHEN cc.GioRa IS NOT NULL AND cc.GioVao IS NOT NULL AND (cc.GioRa <= cc.GioVao OR (CAST(cc.GioRa AS DATE) <> CAST(cc.GioVao AS DATE)
                                 AND NOT (cn.Kt IS NOT NULL AND cn.Kt < cn.Bd AND DATEDIFF(HOUR, cc.GioVao, cc.GioRa) <= 20))) THEN 1 ELSE 0 END AS GioSai
                FROM @CNg g
                CROSS APPLY dbo.fn_CC_CongTy_LichNgay(g.Ngay) l
                OUTER APPLY (SELECT TOP 1 c.Id, c.GioVao, c.GioRa FROM dbo.CHAMCONG c WHERE c.NhanVienId = @TkCt AND c.NgayThang >= g.Ngay AND c.NgayThang < DATEADD(DAY, 1, g.Ngay) AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.GioVao) cc
                LEFT JOIN @Tru t ON t.Ngay = g.Ngay
                LEFT JOIN (SELECT * FROM dbo.fn_CC_OT_DoiChieu(@C1, @C2) WHERE TkId = @TkCt) o ON o.Ngay = g.Ngay
                OUTER APPLY dbo.fn_CC_CaNguoi(@TkCt, g.Ngay) cn
                LEFT JOIN dbo.fn_CC_OT_TrangThai(@C1, @C2, @TkCt) ot ON ot.Ngay = g.Ngay
                OUTER APPLY (SELECT TOP 1 n.Id, n.SoGio FROM dbo.HR_CC_NGHIBU n WHERE n.TaiKhoanId = @TkCt AND n.Ngay = g.Ngay AND n.TrangThai = 'CHON') nb
                ORDER BY g.Ngay FOR JSON PATH), N'[]')) AS Ngay
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 10/12 Đợt 6: ẢNH MINH CHỨNG đơn bổ sung công / giải trình (lưu trong CSDL; trình duyệt đã nén ≤ 1,5 MB; tối đa 5 ảnh / đơn) ----------
       Thêm / xoá: chính người gửi khi đơn còn chờ duyệt. Xem: người gửi, người quản lý (fn_HR_LaQuanLyCua), ceo, Sửa / Duyệt «Quản lý chấm công». */
    IF @iLenh IN ('ctytd-bs-anh', 'ctytd-bs-anh-them', 'ctytd-bs-anh-xoa', 'ctytd-bs-anh-dem')
    BEGIN
        DECLARE @TkA UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @TkA IS NULL THROW 51870, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @XemHetA BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        IF @iLenh = 'ctytd-bs-anh-dem'
        BEGIN
            SELECT ISNULL((SELECT CAST(b.Id AS VARCHAR(36)) AS BoSungId, COUNT(h.Id) AS SoAnh
                           FROM (SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) AS Id FROM OPENJSON(@j, '$.Ids')) x
                           JOIN dbo.HR_CHAMCONG_BOSUNG b ON b.Id = x.Id
                           JOIN dbo.HR_CHAMCONG_BOSUNG_ANH h ON h.BoSungId = b.Id AND h.DaXoa = 0
                           WHERE b.TaiKhoanId = @TkA OR @XemHetA = 1 OR dbo.fn_HR_LaQuanLyCua(@u, b.TaiKhoanId) = 1
                           GROUP BY b.Id FOR JSON PATH), N'[]') AS Json;
            RETURN;
        END
        DECLARE @BsA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.BoSungId')), @IdAnh UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @ChuA UNIQUEIDENTIFIER, @TtA TINYINT;
        IF @iLenh = 'ctytd-bs-anh-xoa' SET @BsA = (SELECT BoSungId FROM dbo.HR_CHAMCONG_BOSUNG_ANH WHERE Id = @IdAnh AND DaXoa = 0);
        SELECT @ChuA = TaiKhoanId, @TtA = TrangThai FROM dbo.HR_CHAMCONG_BOSUNG WHERE Id = @BsA;
        IF @ChuA IS NULL THROW 51871, N'Không tìm thấy đơn / ảnh.', 1;
        IF @iLenh = 'ctytd-bs-anh'
        BEGIN
            IF @ChuA <> @TkA AND @XemHetA = 0 AND dbo.fn_HR_LaQuanLyCua(@u, @ChuA) = 0 THROW 51872, N'Bạn không xem được ảnh của đơn này.', 1;
            SELECT ISNULL((SELECT CAST(Id AS VARCHAR(36)) AS Id, Ten, Loai, DoLon, NguoiTao, CONVERT(VARCHAR(16), NgayTao, 120) AS NgayTao, DuLieu AS B64
                           FROM dbo.HR_CHAMCONG_BOSUNG_ANH WHERE BoSungId = @BsA AND DaXoa = 0 ORDER BY NgayTao FOR JSON PATH), N'[]') AS Json;
            RETURN;
        END
        IF @ChuA <> @TkA THROW 51873, N'Chỉ người gửi đơn được thêm / xoá ảnh.', 1;
        IF @TtA <> 0 THROW 51874, N'Đơn đã được xử lý — không thêm / xoá ảnh nữa.', 1;
        IF @iLenh = 'ctytd-bs-anh-xoa'
        BEGIN
            UPDATE dbo.HR_CHAMCONG_BOSUNG_ANH SET DaXoa = 1, NguoiXoa = @u, NgayXoa = GETDATE() WHERE Id = @IdAnh AND DaXoa = 0;
            SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        -- ctytd-bs-anh-them {BoSungId, Ten, Loai, Anh (base64, có thể kèm «data:…;base64,»)}
        DECLARE @B64 VARCHAR(MAX) = (SELECT CAST(Anh AS VARCHAR(MAX)) FROM OPENJSON(@j) WITH (Anh NVARCHAR(MAX) '$.Anh')), @LoaiA VARCHAR(50) = LOWER(LEFT(ISNULL(JSON_VALUE(@j, '$.Loai'), ''), 50));
        IF @B64 LIKE 'data:%' SET @B64 = SUBSTRING(@B64, CHARINDEX(',', @B64) + 1, LEN(@B64));
        DECLARE @Bin VARBINARY(MAX) = CASE WHEN @B64 IS NULL OR @B64 = '' THEN NULL ELSE CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@B64"))', 'VARBINARY(MAX)') END;
        IF @Bin IS NULL OR DATALENGTH(@Bin) < 100 THROW 51875, N'Ảnh không hợp lệ.', 1;
        IF DATALENGTH(@Bin) > 1572864 THROW 51876, N'Ảnh quá lớn (tối đa 1,5 MB sau khi nén).', 1;
        IF NOT (SUBSTRING(@Bin, 1, 3) = 0xFFD8FF OR SUBSTRING(@Bin, 1, 4) = 0x89504E47 OR (SUBSTRING(@Bin, 1, 4) = 0x52494646 AND SUBSTRING(@Bin, 9, 4) = 0x57454250))
            THROW 51878, N'Chỉ nhận ảnh JPG / PNG / WEBP.', 1;
        SET @LoaiA = CASE WHEN SUBSTRING(@Bin, 1, 3) = 0xFFD8FF THEN 'image/jpeg' WHEN SUBSTRING(@Bin, 1, 4) = 0x89504E47 THEN 'image/png' ELSE 'image/webp' END;
        IF (SELECT COUNT(*) FROM dbo.HR_CHAMCONG_BOSUNG_ANH WHERE BoSungId = @BsA AND DaXoa = 0) >= 5 THROW 51877, N'Mỗi đơn tối đa 5 ảnh.', 1;
        DECLARE @IdMoiA UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.HR_CHAMCONG_BOSUNG_ANH (Id, BoSungId, Ten, Loai, DuLieu, DoLon, NguoiTao)
        VALUES (@IdMoiA, @BsA, LEFT(ISNULL(NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ten'))), N''), N'Ảnh minh chứng'), 200), @LoaiA, @Bin, DATALENGTH(@Bin), @u);
        SELECT (SELECT CAST(@IdMoiA AS VARCHAR(36)) AS Id, DATALENGTH(@Bin) AS DoLon FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 10/12 Đợt 10c: ctytd-ca-thang {Thang, TkIds[]} — giờ ca theo người từng ngày (fn_CC_CaNguoi: đổi ca đã duyệt > lịch gán theo thứ),
       để Bảng công tháng hiện giờ mặc định khi dữ liệu cũ thiếu giờ chấm. Chỉ đọc giờ ca (không giờ chấm / vị trí), tối đa 500 người; cần đăng nhập.
       MacDinh = ca bắt đầu sớm nhất (như hn-tongquan); người không gán ca → không có dòng (FE dùng MacDinh). ---------- */
    IF @iLenh = 'ctytd-ca-thang'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0) THROW 51880, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @ThCaTh DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01');
        IF @ThCaTh IS NULL SET @ThCaTh = DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1);
        DECLARE @TkCaTh TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @TkCaTh SELECT DISTINCT TOP 500 TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.TkIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        DECLARE @NgCaTh TABLE (Ngay DATE PRIMARY KEY);
        ;WITH d AS (SELECT @ThCaTh AS Ngay UNION ALL SELECT DATEADD(DAY, 1, Ngay) FROM d WHERE Ngay < EOMONTH(@ThCaTh)) INSERT @NgCaTh SELECT Ngay FROM d OPTION (MAXRECURSION 40);
        SELECT (SELECT
            JSON_QUERY((SELECT TOP 1 CONVERT(VARCHAR(5), ThoiGianBatDau, 108) AS Bd, CONVERT(VARCHAR(5), ThoiGianKetThuc, 108) AS Kt, TenCa
                        FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL AND ThoiGianKetThuc IS NOT NULL
                        ORDER BY ThoiGianBatDau FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS MacDinh,
            JSON_QUERY(ISNULL((SELECT CAST(t.TkId AS VARCHAR(36)) AS TkId,
                                      JSON_QUERY(ISNULL((SELECT DAY(n.Ngay) AS n, CONVERT(VARCHAR(5), c.Bd, 108) AS v, CONVERT(VARCHAR(5), c.Kt, 108) AS r, c.KyHieu AS ca
                                                         FROM @NgCaTh n CROSS APPLY dbo.fn_CC_CaNguoi(t.TkId, n.Ngay) c ORDER BY n.Ngay FOR JSON PATH), N'[]')) AS Ngay
                               FROM @TkCaTh t FOR JSON PATH), N'[]')) AS Ds
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 10/12 Đợt 7: CA LÀM VIỆC THEO NGƯỜI — danh mục ca CHUNG với chấm công sản lượng dự án (DM_CALAMVIEC) ----------
       ctytd-ca-ds {Ngay?} · ctytd-ca-gan {TkIds[], CaId (rỗng = bỏ gán, về ca theo giờ vào), TuNgay, GhiChu} · ctytd-ca-xoa {Id}
       Quyền: ceo / Sửa-Duyệt «Quản lý chấm công» → mọi người; người quản lý → cấp dưới (nhiều cấp), không tự gán cho mình.
       Từ ngày: không trước đầu tháng hiện tại, không vào tháng đã chốt chi trả lương. Ngày đã qua → chốt lại ngày + tổng hợp lại bảng công tháng. */
    IF @iLenh IN ('ctytd-ca-ds', 'ctytd-ca-gan', 'ctytd-ca-xoa')
    BEGIN
        DECLARE @TkCa UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @TkCa IS NULL THROW 51880, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @CaTat BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        DECLARE @CapCa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkCa AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @CapCa SELECT DISTINCT Id FROM cap OPTION (MAXRECURSION 10);
        IF @CaTat = 0 AND NOT EXISTS (SELECT 1 FROM @CapCa) THROW 51881, N'Gán ca làm việc dành cho người quản lý (có nhân viên cấp dưới) hoặc người có quyền Sửa / Duyệt «Quản lý chấm công».', 1;

        IF @iLenh = 'ctytd-ca-ds'
        BEGIN
            DECLARE @NgCa DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay);
            DECLARE @NvCa TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY);
            -- nhân viên công ty = có kết quả ngày «Theo dõi chấm công tại công ty» 35 ngày gần nhất, hoặc đã từng được gán ca
            INSERT @NvCa SELECT DISTINCT x.TkId FROM (SELECT TaiKhoanId AS TkId FROM dbo.CC_CONGTY_NGAY WHERE Ngay >= DATEADD(DAY, -35, @HomNay)
                                                      UNION SELECT TaiKhoanId FROM dbo.HR_CC_CA_NGUOI WHERE DaXoa = 0) x
                JOIN dbo.TAIKHOAN a ON a.Id = x.TkId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
                WHERE (@CaTat = 1 AND (x.TkId <> @TkCa OR dbo.fn_HT_LaCeoDonVi(@u) = 1)) OR x.TkId IN (SELECT Id FROM @CapCa);
            SELECT (SELECT CONVERT(VARCHAR(10), @NgCa, 23) AS Ngay, @CaTat AS ToanCty,
                CONVERT(VARCHAR(10), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1), 23) AS TuNgayMin,
                JSON_QUERY(ISNULL((SELECT CAST(Id AS VARCHAR(36)) AS Id, TenCa, KyHieu, CONVERT(VARCHAR(5), ThoiGianBatDau, 108) AS Bd, CONVERT(VARCHAR(5), ThoiGianKetThuc, 108) AS Kt,
                                          ISNULL(IsNoiBo, 0) AS NoiBo
                                   FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL AND ThoiGianKetThuc IS NOT NULL
                                   ORDER BY ThoiGianBatDau FOR JSON PATH), N'[]')) AS Cas,
                JSON_QUERY(ISNULL((SELECT CAST(n.TkId AS VARCHAR(36)) AS TkId, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), a.UserName) AS HoTen,
                                          (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)) AS PhongBan,
                                          CAST(cn.CaId AS VARCHAR(36)) AS CaId, cn.TenCa, cn.KyHieu, CONVERT(VARCHAR(5), cn.Bd, 108) AS Bd, CONVERT(VARCHAR(5), cn.Kt, 108) AS Kt,
                                          JSON_QUERY(ISNULL((SELECT TOP 21 CAST(g.Id AS VARCHAR(36)) AS Id, CONVERT(VARCHAR(10), g.TuNgay, 23) AS TuNgay, ISNULL(c.TenCa, N'(bỏ gán)') AS TenCa, g.Thu, c.KyHieu,   -- Đợt 8: + thứ (lịch theo tuần)
                                                                    g.GhiChu, g.NguoiTao, CONVERT(VARCHAR(16), g.NgayTao, 120) AS NgayTao,
                                                                    CASE WHEN g.TuNgay >= DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1) THEN 1 ELSE 0 END AS CoXoa
                                                             FROM dbo.HR_CC_CA_NGUOI g LEFT JOIN dbo.DM_CALAMVIEC c ON c.Id = g.CaId
                                                             WHERE g.TaiKhoanId = n.TkId AND g.DaXoa = 0 ORDER BY g.TuNgay DESC, g.NgayTao DESC FOR JSON PATH), N'[]')) AS LichSu
                                   FROM @NvCa n JOIN dbo.TAIKHOAN a ON a.Id = n.TkId
                                   LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
                                   OUTER APPLY dbo.fn_CC_CaNguoi(n.TkId, @NgCa) cn
                                   ORDER BY 3, 2 FOR JSON PATH), N'[]')) AS Nguoi
              FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        DECLARE @GanTk TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY);
        DECLARE @CaGan UNIQUEIDENTIFIER, @TuGan DATE, @GcGan NVARCHAR(500), @XoaId UNIQUEIDENTIFIER;
        DECLARE @LichGan TABLE (Thu TINYINT PRIMARY KEY, CaId UNIQUEIDENTIFIER NULL);   -- Đợt 8: lịch theo tuần {Lich:[{Thu 1–7, CaId (rỗng = theo giờ vào)}]}
        IF @iLenh = 'ctytd-ca-xoa'
        BEGIN
            SET @XoaId = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
            INSERT @GanTk SELECT TaiKhoanId FROM dbo.HR_CC_CA_NGUOI WHERE Id = @XoaId AND DaXoa = 0;
            IF @@ROWCOUNT = 0 THROW 51882, N'Không tìm thấy dòng gán ca (có thể đã xoá).', 1;
            SET @TuGan = (SELECT TuNgay FROM dbo.HR_CC_CA_NGUOI WHERE Id = @XoaId);
        END
        ELSE
        BEGIN
            INSERT @GanTk SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.TkIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
            IF NOT EXISTS (SELECT 1 FROM @GanTk) THROW 51883, N'Chọn ít nhất một nhân viên.', 1;
            SET @CaGan = TRY_CONVERT(UNIQUEIDENTIFIER, NULLIF(JSON_VALUE(@j, '$.CaId'), N''));
            SET @TuGan = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay'));
            SET @GcGan = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu'))), N'');
            INSERT @LichGan SELECT Thu, CaId FROM (SELECT TRY_CONVERT(TINYINT, JSON_VALUE(value, '$.Thu')) AS Thu, TRY_CONVERT(UNIQUEIDENTIFIER, NULLIF(JSON_VALUE(value, '$.CaId'), N'')) AS CaId,
                                                         ROW_NUMBER() OVER (PARTITION BY JSON_VALUE(value, '$.Thu') ORDER BY [key]) AS rn FROM OPENJSON(@j, '$.Lich')) x
                WHERE x.rn = 1 AND x.Thu BETWEEN 1 AND 7;
            IF EXISTS (SELECT 1 FROM @LichGan l WHERE l.CaId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_CALAMVIEC c WHERE c.Id = l.CaId AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.IsActived, 1) = 1 AND c.ThoiGianBatDau IS NOT NULL AND c.ThoiGianKetThuc IS NOT NULL))
                THROW 51885, N'Ca làm việc không có trong danh mục (hoặc thiếu giờ bắt đầu / kết thúc).', 1;
            IF EXISTS (SELECT 1 FROM @LichGan) SET @CaGan = NULL;
            IF @TuGan IS NULL THROW 51884, N'Chọn ngày bắt đầu áp dụng ca.', 1;
            IF @CaGan IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_CALAMVIEC WHERE Id = @CaGan AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL AND ThoiGianKetThuc IS NOT NULL)
                THROW 51885, N'Ca làm việc không có trong danh mục (hoặc thiếu giờ bắt đầu / kết thúc).', 1;
        END
        IF @TuGan < DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1) THROW 51886, N'Chỉ gán / xoá ca từ đầu tháng hiện tại trở đi (tháng trước đã tổng hợp bảng công).', 1;
        IF @TuGan <= @HomNay AND ISNULL(dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@TuGan), MONTH(@TuGan)), 0) = 1 THROW 51887, N'Tháng này đã chốt chi trả lương — không đổi ca làm việc.', 1;
        IF EXISTS (SELECT 1 FROM @GanTk g WHERE NOT ((@CaTat = 1 AND (g.TkId <> @TkCa OR dbo.fn_HT_LaCeoDonVi(@u) = 1)) OR g.TkId IN (SELECT Id FROM @CapCa)))
            THROW 51888, N'Có nhân viên ngoài phạm vi quản lý của bạn (người quản lý chỉ gán ca cho cấp dưới, không tự gán cho mình).', 1;

        BEGIN TRAN;
        IF @iLenh = 'ctytd-ca-xoa'
            UPDATE dbo.HR_CC_CA_NGUOI SET DaXoa = 1, NguoiXoa = @u, NgayXoa = GETDATE()   -- Đợt 8: xoá cả bản gán (mọi thứ trong tuần cùng ngày bắt đầu)
            WHERE DaXoa = 0 AND TuNgay = @TuGan AND TaiKhoanId = (SELECT TaiKhoanId FROM dbo.HR_CC_CA_NGUOI WHERE Id = @XoaId);
        ELSE
        BEGIN
            UPDATE a SET DaXoa = 1, NguoiXoa = @u, NgayXoa = GETDATE() FROM dbo.HR_CC_CA_NGUOI a JOIN @GanTk g ON g.TkId = a.TaiKhoanId WHERE a.TuNgay = @TuGan AND a.DaXoa = 0;
            IF EXISTS (SELECT 1 FROM @LichGan)   -- Đợt 8: lịch theo tuần — một dòng / thứ
                INSERT dbo.HR_CC_CA_NGUOI (TaiKhoanId, CaId, TuNgay, GhiChu, NguoiTao, Thu) SELECT g.TkId, l.CaId, @TuGan, @GcGan, @u, l.Thu FROM @GanTk g CROSS JOIN @LichGan l;
            ELSE
            INSERT dbo.HR_CC_CA_NGUOI (TaiKhoanId, CaId, TuNgay, GhiChu, NguoiTao) SELECT TkId, @CaGan, @TuGan, @GcGan, @u FROM @GanTk;
            DECLARE @TenGan NVARCHAR(300) = ISNULL((SELECT TenCa + N' (' + CONVERT(VARCHAR(5), ThoiGianBatDau, 108) + N'–' + CONVERT(VARCHAR(5), ThoiGianKetThuc, 108) + N')' FROM dbo.DM_CALAMVIEC WHERE Id = @CaGan),
                                                   N'theo giờ vào (bỏ gán ca riêng)');
            IF EXISTS (SELECT 1 FROM @LichGan)
                SET @TenGan = N'lịch theo tuần — ' + (SELECT STRING_AGG(CASE l.Thu WHEN 7 THEN N'CN' ELSE N'T' + CAST(l.Thu + 1 AS NVARCHAR(2)) END + N': ' + ISNULL(c.TenCa, N'theo giờ vào'), N', ') WITHIN GROUP (ORDER BY l.Thu)
                                                          FROM @LichGan l LEFT JOIN dbo.DM_CALAMVIEC c ON c.Id = l.CaId)
                              + CASE WHEN (SELECT COUNT(*) FROM @LichGan) < 7 THEN N'; ngày khác: theo giờ vào' ELSE N'' END;
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.TkId, 'NHAC', N'Ca làm việc của bạn',
                   (SELECT Nd = N'Từ ' + CONVERT(VARCHAR(10), @TuGan, 103) + N' ca làm việc của bạn: ' + @TenGan + N' (' + @u + N' gán' + ISNULL(N': ' + @GcGan, N'') + N'). Đi muộn / về sớm tính theo ca này.',
                           Kieu = 'MOTLAN', Khoa = N'CAGAN|' + CONVERT(VARCHAR(10), @TuGan, 23) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'/Home/Index?tab=congtoi', 'info', 0, 0, GETDATE(), @u, GETDATE()
            FROM @GanTk g WHERE g.TkId <> @TkCa;
        END
        COMMIT;

        -- ngày đã qua (kể cả hôm nay) → chốt lại ngày + tổng hợp lại bảng công tháng (dòng đã duyệt / chốt chỉ đánh dấu lệch)
        DECLARE @SoChotLai INT = 0;
        IF @TuGan <= @HomNay
        BEGIN
            DECLARE @dCa DATE = @TuGan, @jCa NVARCHAR(100);
            WHILE @dCa < @HomNay
            BEGIN
                IF EXISTS (SELECT 1 FROM dbo.CC_CONGTY_NGAY n JOIN @GanTk g ON g.TkId = n.TaiKhoanId WHERE n.Ngay = @dCa)
                BEGIN
                    SET @jCa = N'{"Ngay":"' + CONVERT(VARCHAR(10), @dCa, 23) + N'"}';
                    EXEC dbo.sp_CC_CongTy_TheoDoi @iLenh = 'ctytd-chotngay', @iJson = @jCa, @iNguoi = N'he-thong:nhac';
                    SET @SoChotLai += 1;
                END
                SET @dCa = DATEADD(DAY, 1, @dCa);
            END
            DECLARE @IdsCa NVARCHAR(MAX) = (SELECT '[' + STRING_AGG('"' + CAST(TkId AS VARCHAR(36)) + '"', ',') + ']' FROM @GanTk);
            DECLARE @ThCa DATE = DATEFROMPARTS(YEAR(@TuGan), MONTH(@TuGan), 1);
            IF EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG c JOIN @GanTk g ON g.TkId = c.TaiKhoanId WHERE c.Thang = @ThCa)
                EXEC dbo.sp_HR_CongThang_TongHop @ThCa, @IdsCa, @u;
        END
        SELECT (SELECT (SELECT COUNT(*) FROM @GanTk) AS SoNguoi, @SoChotLai AS SoNgayChotLai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 10/12 Đợt 7: NHÂN VIÊN XÁC NHẬN BẢNG CÔNG THÁNG ----------
       ctytd-bc-toi {Thang?} (mặc định tháng trước): bảng công tháng của tôi + trạng thái xác nhận · ctytd-bc-xacnhan {Thang, DongY, NoiDung, Ngay[]}:
       chỉ bản thân, tháng đã hết, bảng công chưa chốt (TrangThai < 3); khiếu nại cần nội dung, báo chuông người quản lý trực tiếp (không có → ceo).
       ctytd-bc-kn-xl {Thang, TaiKhoanId, TraLoi}: người quản lý (nhiều cấp) / Sửa-Duyệt «Quản lý chấm công» / ceo trả lời khiếu nại → báo chuông nhân viên.
       Lịch sử: HR_CONG_THANG_LS (NV_DONGY · NV_KHIEUNAI · KN_XULY). */
    IF @iLenh IN ('ctytd-bc-toi', 'ctytd-bc-xacnhan', 'ctytd-bc-kn-xl')
    BEGIN
        DECLARE @TkXn UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @TkXn IS NULL THROW 51890, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @ThXn DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01');
        IF @ThXn IS NULL SET @ThXn = DATEADD(MONTH, -1, DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
        SET @ThXn = DATEFROMPARTS(YEAR(@ThXn), MONTH(@ThXn), 1);
        DECLARE @HetTh BIT = CASE WHEN @ThXn < DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1) THEN 1 ELSE 0 END;

        IF @iLenh = 'ctytd-bc-kn-xl'
        BEGIN
            DECLARE @TkKn UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TaiKhoanId')), @TlKn NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.TraLoi'))), N'');
            IF NOT EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG_NVXN WHERE Thang = @ThXn AND TaiKhoanId = @TkKn AND TrangThai = 'KHIEUNAI') THROW 51891, N'Không có khiếu nại bảng công của người này trong tháng.', 1;
            IF NOT (dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 OR dbo.fn_HR_LaQuanLyCua(@u, @TkKn) = 1)
                THROW 51892, N'Chỉ người quản lý của nhân viên, người có quyền Sửa / Duyệt «Quản lý chấm công» hoặc ceo trả lời khiếu nại.', 1;
            IF @TkKn = @TkXn AND dbo.fn_HT_LaCeoDonVi(@u) = 0 THROW 51893, N'Không tự xử lý khiếu nại của mình.', 1;
            IF @TlKn IS NULL OR LEN(@TlKn) < 5 THROW 51894, N'Nhập nội dung trả lời (sửa gì / vì sao giữ nguyên).', 1;
            BEGIN TRAN;
            UPDATE dbo.HR_CONG_THANG_NVXN SET TraLoi = @TlKn, NguoiXuLy = @u, NgayXuLy = GETDATE() WHERE Thang = @ThXn AND TaiKhoanId = @TkKn;
            INSERT dbo.HR_CONG_THANG_LS (Thang, TaiKhoanId, HanhDong, NoiDung, Nguoi, Luc) VALUES (@ThXn, @TkKn, 'KN_XULY', LEFT(N'Trả lời khiếu nại: ' + @TlKn, 2000), @u, GETDATE());
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @TkKn, 'NHAC', N'Khiếu nại bảng công tháng ' + CONVERT(VARCHAR(7), @ThXn, 126) + N' đã được trả lời',
                    (SELECT Nd = LEFT(@u + N': ' + @TlKn + N' — Mở «Công của tôi» xem lại bảng công và xác nhận lại.', 900), Kieu = 'MOTLAN', Khoa = N'KNXL|' + CONVERT(VARCHAR(7), @ThXn, 126) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                    N'/Home/Index?tab=congtoi&bangcong=' + CONVERT(VARCHAR(7), @ThXn, 126), 'info', 0, 0, GETDATE(), @u, GETDATE());
            COMMIT;
            SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        -- bảng công tháng của tôi: chưa có dòng / còn tạm tính → tổng hợp lại riêng tôi (dòng đã duyệt / chốt không đổi số)
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG WHERE Thang = @ThXn AND TaiKhoanId = @TkXn AND TrangThai > 0) AND @ThXn <= @HomNay
        BEGIN
            DECLARE @IdXn NVARCHAR(100) = N'["' + CAST(@TkXn AS VARCHAR(36)) + N'"]';
            EXEC dbo.sp_HR_CongThang_TongHop @ThXn, @IdXn, @u;
        END

        IF @iLenh = 'ctytd-bc-xacnhan'
        BEGIN
            DECLARE @DyXn BIT = TRY_CONVERT(BIT, JSON_VALUE(@j, '$.DongY')), @NdXn NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.NoiDung'))), N''),
                    @NgXn NVARCHAR(300) = (SELECT STRING_AGG(CAST(TRY_CONVERT(INT, value) AS VARCHAR(3)), ',') FROM OPENJSON(@j, '$.Ngay') WHERE TRY_CONVERT(INT, value) BETWEEN 1 AND 31);
            IF @DyXn IS NULL THROW 51895, N'Chọn Đồng ý hoặc Khiếu nại.', 1;
            IF @HetTh = 0 THROW 51896, N'Tháng chưa kết thúc — xác nhận bảng công từ ngày 1 tháng sau.', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG WHERE Thang = @ThXn AND TaiKhoanId = @TkXn) THROW 51897, N'Tháng này chưa có bảng công của bạn.', 1;
            IF EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG WHERE Thang = @ThXn AND TaiKhoanId = @TkXn AND TrangThai >= 3) THROW 51898, N'Bảng công tháng này đã chốt — liên hệ ceo nếu cần sửa.', 1;
            IF @DyXn = 0 AND (@NdXn IS NULL OR LEN(@NdXn) < 5) THROW 51899, N'Ghi rõ ngày nào / sai gì để người quản lý kiểm tra.', 1;
            BEGIN TRAN;
            MERGE dbo.HR_CONG_THANG_NVXN AS t
            USING (SELECT c.NgayCong, c.Vang, dt.Diem, dt.XepLoai, dt.DiemTichLuy FROM dbo.HR_CONG_THANG c
                   OUTER APPLY (SELECT TOP 1 d.Diem, d.XepLoai, d.DiemTichLuy FROM dbo.HR_DIEMTHANG d WHERE d.TaiKhoanId = @TkXn AND d.Nam = YEAR(@ThXn) AND d.Thang = MONTH(@ThXn)) dt   -- WF-G-1412
                   WHERE c.Thang = @ThXn AND c.TaiKhoanId = @TkXn) AS s ON t.Thang = @ThXn AND t.TaiKhoanId = @TkXn
            WHEN MATCHED THEN UPDATE SET TrangThai = CASE WHEN @DyXn = 1 THEN 'DONGY' ELSE 'KHIEUNAI' END, NoiDung = @NdXn, Ngays = @NgXn, NgayCongLuc = s.NgayCong, VangLuc = s.Vang,
                                         DiemKpiLuc = s.Diem, XepLoaiLuc = s.XepLoai, TichLuyLuc = s.DiemTichLuy,   -- WF-G-1412: chụp điểm KPI tháng lúc xác nhận
                                         NgayGui = GETDATE(), TraLoi = CASE WHEN @DyXn = 1 THEN t.TraLoi END, NguoiXuLy = CASE WHEN @DyXn = 1 THEN t.NguoiXuLy END,
                                         NgayXuLy = CASE WHEN @DyXn = 1 THEN t.NgayXuLy END
            WHEN NOT MATCHED THEN INSERT (Thang, TaiKhoanId, TrangThai, NoiDung, Ngays, NgayCongLuc, VangLuc, DiemKpiLuc, XepLoaiLuc, TichLuyLuc)
                                  VALUES (@ThXn, @TkXn, CASE WHEN @DyXn = 1 THEN 'DONGY' ELSE 'KHIEUNAI' END, @NdXn, @NgXn, s.NgayCong, s.Vang, s.Diem, s.XepLoai, s.DiemTichLuy);
            INSERT dbo.HR_CONG_THANG_LS (Thang, TaiKhoanId, HanhDong, NoiDung, Nguoi, Luc)
            VALUES (@ThXn, @TkXn, CASE WHEN @DyXn = 1 THEN 'NV_DONGY' ELSE 'NV_KHIEUNAI' END,
                    LEFT(CASE WHEN @DyXn = 1 THEN N'Nhân viên đồng ý bảng công' ELSE N'Nhân viên khiếu nại' + ISNULL(N' (ngày ' + @NgXn + N')', N'') + N': ' + @NdXn END, 2000), @u, GETDATE());
            IF @DyXn = 0
            BEGIN
                DECLARE @QlXn UNIQUEIDENTIFIER = (SELECT a.NguoiQuanLyId FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId AND ISNULL(q.IsDeleted, 0) = 0 WHERE a.Id = @TkXn);
                IF @QlXn IS NULL SET @QlXn = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE LOWER(UserName) = N'ceo' AND ISNULL(IsDeleted, 0) = 0);
                DECLARE @TenXn NVARCHAR(200) = (SELECT TOP 1 HoTen FROM dbo.HR_CONG_THANG WHERE Thang = @ThXn AND TaiKhoanId = @TkXn);
                IF @QlXn IS NOT NULL AND @QlXn <> @TkXn
                    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                    VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @QlXn, 'NHAC', LEFT(N'Khiếu nại bảng công ' + CONVERT(VARCHAR(7), @ThXn, 126) + N' — ' + ISNULL(@TenXn, @u), 300),
                            (SELECT Nd = LEFT(ISNULL(N'Ngày ' + @NgXn + N': ', N'') + @NdXn + N' — Kiểm tra / sửa ngày công rồi trả lời khiếu nại (người có khiếu nại chưa xử lý không duyệt / chốt được).', 900),
                                    Kieu = 'MOTLAN', Khoa = N'KN|' + CONVERT(VARCHAR(7), @ThXn, 126) + N'|' + CAST(@TkXn AS VARCHAR(36)) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                            N'/ChamCongChinhLy?chamnhanh=1&tab=bc&thang=' + CONVERT(VARCHAR(7), @ThXn, 126), 'warn', 0, 0, GETDATE(), @u, GETDATE());
            END
            COMMIT;
        END

        SELECT (SELECT CONVERT(VARCHAR(7), @ThXn, 126) AS Thang, @HetTh AS HetThang, CONVERT(VARCHAR(10), dbo.fn_CC_BangCong_HanXn(@ThXn), 23) AS HanXacNhan,
                       c.CongChuan, c.NgayCong, c.GioCong, c.GioOT, c.OtKhai, c.OtLech, c.SoMuon, c.PhutMuon, c.ThieuRa, c.Vang, c.NghiPhep, c.NghiKhongLuong, c.LamTaiNha, c.CongTac,
                       c.TrangThai, c.LechSauChot, CONVERT(VARCHAR(16), c.NgayTongHop, 120) AS NgayTongHop, JSON_QUERY(c.ChiTiet) AS Ngay,
                       xn.TrangThai AS NvXn, v.NoiDung AS NvNoiDung, v.Ngays AS NvNgay, CONVERT(VARCHAR(16), v.NgayGui, 120) AS NvNgayGui, v.TraLoi AS NvTraLoi, v.NguoiXuLy AS NvNguoiXuLy,
                       CONVERT(VARCHAR(16), v.NgayXuLy, 120) AS NvNgayXuLy,
                       -- WF-G-1412: điểm KPI tháng hiện tại + số đã chụp lúc xác nhận; khoá bảng công sau hạn xác nhận
                       dk.Diem AS DiemKpi, dk.XepLoai AS XepLoaiKpi, dk.DiemTichLuy AS TichLuyKpi, v.DiemKpiLuc, v.XepLoaiLuc, v.TichLuyLuc,
                       dbo.fn_CC_BangCong_KhoaHan(@ThXn) AS KhoaHan,
                       CASE WHEN @HetTh = 1 AND c.TaiKhoanId IS NOT NULL AND c.TrangThai < 3 THEN 1 ELSE 0 END AS CoXacNhan,
                       JSON_QUERY(ISNULL((SELECT TOP 10 HanhDong, NoiDung, Nguoi, CONVERT(VARCHAR(16), Luc, 120) AS Luc FROM dbo.HR_CONG_THANG_LS
                                          WHERE Thang = @ThXn AND TaiKhoanId = @TkXn ORDER BY Luc DESC, Id DESC FOR JSON PATH), N'[]')) AS NhatKy
                FROM (SELECT 1 AS x) z
                LEFT JOIN dbo.HR_CONG_THANG c ON c.Thang = @ThXn AND c.TaiKhoanId = @TkXn
                LEFT JOIN dbo.HR_CONG_THANG_NVXN v ON v.Thang = @ThXn AND v.TaiKhoanId = @TkXn
                CROSS APPLY dbo.fn_CC_BangCong_NvXn(@ThXn, @TkXn) xn
                OUTER APPLY (SELECT TOP 1 d.Diem, d.XepLoai, d.DiemTichLuy FROM dbo.HR_DIEMTHANG d WHERE d.TaiKhoanId = @TkXn AND d.Nam = YEAR(@ThXn) AND d.Thang = MONTH(@ThXn)) dk   -- WF-G-1412
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 10/12 Đợt 8: ĐỔI CA MỘT NGÀY ----------
       ctytd-doica-ds {Ngay?}: ca của tôi ngày đó, danh mục ca, đồng nghiệp + ca của họ, đề nghị liên quan (của tôi / đồng nghiệp nhờ / chờ tôi duyệt).
       ctytd-doica-gui {Ngay, CaId | DoiVoi, LyDo}: từ đầu tháng hiện tại đến 60 ngày tới, tháng chưa chốt chi trả; đổi với đồng nghiệp → đồng nghiệp đồng ý trước.
       ctytd-doica-dt {Id, DongY}: đồng nghiệp đồng ý / từ chối. ctytd-doica-duyet {Id, Duyet, GhiChu}: người quản lý (nhiều cấp) / Sửa-Duyệt «Quản lý chấm công» / ceo.
       ctytd-doica-huy {Id, GhiChu}: người xin huỷ khi còn chờ; người duyệt huỷ đổi ca đã duyệt khi chưa qua ngày. Đã duyệt + ngày đã qua → chốt lại ngày, tổng hợp lại bảng công. */
    IF @iLenh IN ('ctytd-doica-ds', 'ctytd-doica-gui', 'ctytd-doica-dt', 'ctytd-doica-duyet', 'ctytd-doica-huy')
    BEGIN
        DECLARE @TkDc UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @TkDc IS NULL THROW 51900, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @DcTat BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        DECLARE @Th0Dc DATE = DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1);

        IF @iLenh = 'ctytd-doica-ds'
        BEGIN
            DECLARE @NgDc DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay);
            DECLARE @DnDc TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY);
            INSERT @DnDc SELECT DISTINCT x.TkId FROM (SELECT TaiKhoanId AS TkId FROM dbo.CC_CONGTY_NGAY WHERE Ngay >= DATEADD(DAY, -35, @HomNay)
                                                      UNION SELECT TaiKhoanId FROM dbo.HR_CC_CA_NGUOI WHERE DaXoa = 0) x
                JOIN dbo.TAIKHOAN a ON a.Id = x.TkId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
                WHERE x.TkId <> @TkDc;
            SELECT (SELECT CONVERT(VARCHAR(10), @NgDc, 23) AS Ngay, CONVERT(VARCHAR(10), @Th0Dc, 23) AS NgayMin,
                           CONVERT(VARCHAR(10), DATEADD(DAY, 60, @HomNay), 23) AS NgayMax, @DcTat AS ToanCty,
                JSON_QUERY((SELECT TOP 1 CAST(CaId AS VARCHAR(36)) AS CaId, TenCa, KyHieu, CONVERT(VARCHAR(5), Bd, 108) AS Bd, CONVERT(VARCHAR(5), Kt, 108) AS Kt, Nguon
                            FROM dbo.fn_CC_CaNguoi(@TkDc, @NgDc) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS CaToi,
                JSON_QUERY(ISNULL((SELECT CAST(Id AS VARCHAR(36)) AS Id, TenCa, KyHieu, CONVERT(VARCHAR(5), ThoiGianBatDau, 108) AS Bd, CONVERT(VARCHAR(5), ThoiGianKetThuc, 108) AS Kt
                                   FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL AND ThoiGianKetThuc IS NOT NULL
                                   ORDER BY ThoiGianBatDau FOR JSON PATH), N'[]')) AS Cas,
                JSON_QUERY(ISNULL((SELECT CAST(n.TkId AS VARCHAR(36)) AS TkId, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), a.UserName) AS HoTen,
                                          (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)) AS PhongBan,
                                          CAST(cn.CaId AS VARCHAR(36)) AS CaId, cn.TenCa, CONVERT(VARCHAR(5), cn.Bd, 108) AS Bd, CONVERT(VARCHAR(5), cn.Kt, 108) AS Kt
                                   FROM @DnDc n JOIN dbo.TAIKHOAN a ON a.Id = n.TkId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
                                   OUTER APPLY dbo.fn_CC_CaNguoi(n.TkId, @NgDc) cn
                                   ORDER BY 3, 2 FOR JSON PATH), N'[]')) AS DongNghiep,
                JSON_QUERY(ISNULL((SELECT TOP 100 CAST(d.Id AS VARCHAR(36)) AS Id, CONVERT(VARCHAR(10), d.Ngay, 23) AS Ngay, d.TrangThai, d.LyDo,
                                          ISNULL(NULLIF(LTRIM(RTRIM(t1.HoTen)), N''), a1.UserName) AS HoTen, ISNULL(NULLIF(LTRIM(RTRIM(t2.HoTen)), N''), a2.UserName) AS DoiVoi,
                                          c1.TenCa AS CaCu, CONVERT(VARCHAR(5), c1.ThoiGianBatDau, 108) + N'–' + CONVERT(VARCHAR(5), c1.ThoiGianKetThuc, 108) AS CaCuGio,
                                          c2.TenCa AS CaMoi, CONVERT(VARCHAR(5), c2.ThoiGianBatDau, 108) + N'–' + CONVERT(VARCHAR(5), c2.ThoiGianKetThuc, 108) AS CaMoiGio,
                                          d.NguoiDuyet, CONVERT(VARCHAR(16), d.NgayDuyet, 120) AS NgayDuyet, d.GhiChuDuyet, d.NguoiTao, CONVERT(VARCHAR(16), d.NgayTao, 120) AS NgayTao,
                                          CASE WHEN d.TaiKhoanId = @TkDc THEN 1 ELSE 0 END AS LaToi, CASE WHEN d.DoiVoiTkId = @TkDc THEN 1 ELSE 0 END AS LaDoiTac,
                                          CASE WHEN d.TrangThai = 'CHO' AND (d.TaiKhoanId <> @TkDc AND ISNULL(d.DoiVoiTkId, '00000000-0000-0000-0000-000000000000') <> @TkDc OR dbo.fn_HT_LaCeoDonVi(@u) = 1)
                                                    AND (@DcTat = 1 OR dbo.fn_HR_LaQuanLyCua(@u, d.TaiKhoanId) = 1) THEN 1 ELSE 0 END AS CoDuyet,
                                          CASE WHEN d.TrangThai = 'DUYET' AND d.Ngay >= @HomNay AND (@DcTat = 1 OR dbo.fn_HR_LaQuanLyCua(@u, d.TaiKhoanId) = 1) THEN 1 ELSE 0 END AS CoHuyDuyet
                                   FROM dbo.HR_CC_DOICA d
                                   JOIN dbo.TAIKHOAN a1 ON a1.Id = d.TaiKhoanId LEFT JOIN dbo.THONGTINNHANSU t1 ON t1.Id = a1.NhanSuId
                                   LEFT JOIN dbo.TAIKHOAN a2 ON a2.Id = d.DoiVoiTkId LEFT JOIN dbo.THONGTINNHANSU t2 ON t2.Id = a2.NhanSuId
                                   LEFT JOIN dbo.DM_CALAMVIEC c1 ON c1.Id = d.CaCuId LEFT JOIN dbo.DM_CALAMVIEC c2 ON c2.Id = d.CaMoiId
                                   WHERE d.Ngay >= DATEADD(DAY, -45, @HomNay)
                                     AND (d.TaiKhoanId = @TkDc OR d.DoiVoiTkId = @TkDc OR @DcTat = 1 OR dbo.fn_HR_LaQuanLyCua(@u, d.TaiKhoanId) = 1)
                                   ORDER BY CASE WHEN d.TrangThai IN ('CHO', 'CHO_DT') THEN 0 ELSE 1 END, d.Ngay DESC, d.NgayTao DESC FOR JSON PATH), N'[]')) AS Ds
              FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        DECLARE @IdDc UNIQUEIDENTIFIER, @NgG DATE, @CaCuG UNIQUEIDENTIFIER, @CaMoiG UNIQUEIDENTIFIER, @DvG UNIQUEIDENTIFIER, @LyDoG NVARCHAR(500), @TtG VARCHAR(10), @ChuG UNIQUEIDENTIFIER;
        DECLARE @BaoDc TABLE (TkId UNIQUEIDENTIFIER, TieuDe NVARCHAR(200), Nd NVARCHAR(800), Url NVARCHAR(300));
        DECLARE @ChotLaiDc BIT = 0, @SoChotDc INT = 0;
        DECLARE @TenNg NVARCHAR(200) = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), a.UserName) FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId WHERE a.Id = @TkDc);

        IF @iLenh = 'ctytd-doica-gui'
        BEGIN
            SET @NgG = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay'));
            SET @DvG = TRY_CONVERT(UNIQUEIDENTIFIER, NULLIF(JSON_VALUE(@j, '$.DoiVoi'), N''));
            SET @CaMoiG = TRY_CONVERT(UNIQUEIDENTIFIER, NULLIF(JSON_VALUE(@j, '$.CaId'), N''));
            SET @LyDoG = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
            IF @NgG IS NULL OR @NgG < @Th0Dc OR @NgG > DATEADD(DAY, 60, @HomNay) THROW 51901, N'Ngày đổi ca: từ đầu tháng hiện tại đến 60 ngày tới.', 1;
            IF ISNULL(dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@NgG), MONTH(@NgG)), 0) = 1 THROW 51902, N'Tháng này đã chốt chi trả lương — không đổi ca.', 1;
            IF @LyDoG IS NULL OR LEN(@LyDoG) < 3 THROW 51909, N'Nhập lý do đổi ca.', 1;
            IF EXISTS (SELECT 1 FROM dbo.HR_CC_DOICA WHERE Ngay = @NgG AND TrangThai IN ('CHO_DT', 'CHO', 'DUYET') AND (TaiKhoanId = @TkDc OR DoiVoiTkId = @TkDc))
                THROW 51903, N'Ngày này bạn đã có đề nghị đổi ca (đang chờ / đã duyệt) — huỷ đề nghị cũ trước.', 1;
            SET @CaCuG = (SELECT TOP 1 CaId FROM dbo.fn_CC_CaNguoi(@TkDc, @NgG));
            IF @DvG IS NOT NULL
            BEGIN
                IF @DvG = @TkDc OR NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @DvG AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1) THROW 51904, N'Chọn đồng nghiệp khác (tài khoản đang hoạt động).', 1;
                IF EXISTS (SELECT 1 FROM dbo.HR_CC_DOICA WHERE Ngay = @NgG AND TrangThai IN ('CHO_DT', 'CHO', 'DUYET') AND (TaiKhoanId = @DvG OR DoiVoiTkId = @DvG))
                    THROW 51905, N'Đồng nghiệp này đã có đề nghị đổi ca ngày đó.', 1;
                SET @CaMoiG = (SELECT TOP 1 CaId FROM dbo.fn_CC_CaNguoi(@DvG, @NgG));
                IF @CaCuG IS NULL OR @CaMoiG IS NULL THROW 51906, N'Đổi với đồng nghiệp cần cả hai người đã được gán ca ngày đó (nhờ người quản lý gán ca, hoặc chọn «đổi sang ca»).', 1;
                SET @TtG = 'CHO_DT';
            END
            ELSE
            BEGIN
                IF @CaMoiG IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_CALAMVIEC WHERE Id = @CaMoiG AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL AND ThoiGianKetThuc IS NOT NULL)
                    THROW 51908, N'Chọn ca muốn đổi sang (trong danh mục ca làm việc).', 1;
                SET @TtG = 'CHO';
            END
            IF @CaMoiG = @CaCuG THROW 51907, N'Ca mới trùng ca hiện tại — không cần đổi.', 1;
            SET @IdDc = NEWID();
            INSERT dbo.HR_CC_DOICA (Id, TaiKhoanId, Ngay, CaCuId, CaMoiId, DoiVoiTkId, LyDo, TrangThai, NguoiTao)
            VALUES (@IdDc, @TkDc, @NgG, @CaCuG, @CaMoiG, @DvG, @LyDoG, @TtG, @u);
            IF @TtG = 'CHO_DT'
                INSERT @BaoDc VALUES (@DvG, N'Đồng nghiệp nhờ đổi ca', @TenNg + N' nhờ đổi ca ngày ' + CONVERT(VARCHAR(10), @NgG, 103) + N' (bạn làm ca '
                    + ISNULL((SELECT TenCa FROM dbo.DM_CALAMVIEC WHERE Id = @CaCuG), N'') + N', họ làm ca ' + ISNULL((SELECT TenCa FROM dbo.DM_CALAMVIEC WHERE Id = @CaMoiG), N'') + N'). Lý do: ' + @LyDoG,
                    N'/Home/Index?tab=congtoi&doica=1');
        END
        ELSE
        BEGIN
            SET @IdDc = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
            SELECT @NgG = Ngay, @CaCuG = CaCuId, @CaMoiG = CaMoiId, @DvG = DoiVoiTkId, @TtG = TrangThai, @ChuG = TaiKhoanId, @LyDoG = LyDo FROM dbo.HR_CC_DOICA WHERE Id = @IdDc;
            IF @ChuG IS NULL THROW 51910, N'Không tìm thấy đề nghị đổi ca.', 1;
            DECLARE @GcDc NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu'))), N'');
            DECLARE @TenChu NVARCHAR(200) = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), a.UserName) FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId WHERE a.Id = @ChuG);
            DECLARE @NgTxt NVARCHAR(20) = CONVERT(VARCHAR(10), @NgG, 103);
            DECLARE @CoQl BIT = CASE WHEN @DcTat = 1 OR dbo.fn_HR_LaQuanLyCua(@u, @ChuG) = 1 THEN 1 ELSE 0 END;

            IF @iLenh = 'ctytd-doica-dt'
            BEGIN
                IF @TtG <> 'CHO_DT' OR @DvG <> @TkDc THROW 51911, N'Đề nghị này không chờ bạn đồng ý (đã xử lý hoặc không phải của bạn).', 1;
                IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.DongY')), 0) = 1
                BEGIN
                    UPDATE dbo.HR_CC_DOICA SET TrangThai = 'CHO', DtLuc = GETDATE() WHERE Id = @IdDc;
                    INSERT @BaoDc VALUES (@ChuG, N'Đồng nghiệp đã đồng ý đổi ca', @TenNg + N' đồng ý đổi ca ngày ' + @NgTxt + N' — chờ người quản lý duyệt.', N'/Home/Index?tab=congtoi&doica=1');
                    DECLARE @QlDc UNIQUEIDENTIFIER = (SELECT a.NguoiQuanLyId FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId AND ISNULL(q.IsDeleted, 0) = 0 WHERE a.Id = @ChuG);
                    IF @QlDc IS NULL SET @QlDc = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE LOWER(UserName) = N'ceo' AND ISNULL(IsDeleted, 0) = 0);
                    INSERT @BaoDc VALUES (@QlDc, N'Đề nghị đổi ca chờ duyệt', @TenChu + N' đổi ca với ' + @TenNg + N' ngày ' + @NgTxt + N'. Lý do: ' + ISNULL(@LyDoG, N''), N'/ChamCongChinhLy?chamnhanh=1&tab=bc&doica=1');
                END
                ELSE
                BEGIN
                    UPDATE dbo.HR_CC_DOICA SET TrangThai = 'TUCHOI', DtLuc = GETDATE(), NguoiDuyet = @u, NgayDuyet = GETDATE(), GhiChuDuyet = ISNULL(@GcDc, N'Đồng nghiệp không đồng ý') WHERE Id = @IdDc;
                    INSERT @BaoDc VALUES (@ChuG, N'Đồng nghiệp không đồng ý đổi ca', @TenNg + N' không đồng ý đổi ca ngày ' + @NgTxt + ISNULL(N': ' + @GcDc, N'') + N'.', N'/Home/Index?tab=congtoi&doica=1');
                END
            END
            ELSE IF @iLenh = 'ctytd-doica-duyet'
            BEGIN
                IF @TtG <> 'CHO' THROW 51912, N'Đề nghị không ở trạng thái chờ duyệt (đồng nghiệp chưa đồng ý hoặc đã xử lý).', 1;
                IF @CoQl = 0 THROW 51913, N'Chỉ người quản lý của nhân viên, người có quyền Sửa / Duyệt «Quản lý chấm công» hoặc ceo duyệt đổi ca.', 1;
                IF (@ChuG = @TkDc OR @DvG = @TkDc) AND dbo.fn_HT_LaCeoDonVi(@u) = 0 THROW 51914, N'Không tự duyệt đổi ca của mình.', 1;
                DECLARE @DuyetDc BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Duyet')), 0);
                IF @DuyetDc = 0 AND (@GcDc IS NULL OR LEN(@GcDc) < 3) THROW 51915, N'Từ chối cần ghi lý do.', 1;
                IF @DuyetDc = 1
                BEGIN
                    IF @NgG <= @HomNay AND ISNULL(dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@NgG), MONTH(@NgG)), 0) = 1 THROW 51902, N'Tháng này đã chốt chi trả lương — không đổi ca.', 1;
                    IF EXISTS (SELECT 1 FROM dbo.HR_CC_DOICA WHERE Id <> @IdDc AND Ngay = @NgG AND TrangThai = 'DUYET'
                               AND (TaiKhoanId IN (@ChuG, ISNULL(@DvG, @ChuG)) OR DoiVoiTkId IN (@ChuG, ISNULL(@DvG, @ChuG))))
                        THROW 51903, N'Ngày này đã có đổi ca khác được duyệt cho người liên quan.', 1;
                    UPDATE dbo.HR_CC_DOICA SET TrangThai = 'DUYET', NguoiDuyet = @u, NgayDuyet = GETDATE(), GhiChuDuyet = @GcDc WHERE Id = @IdDc;
                    SET @ChotLaiDc = 1;
                END
                ELSE UPDATE dbo.HR_CC_DOICA SET TrangThai = 'TUCHOI', NguoiDuyet = @u, NgayDuyet = GETDATE(), GhiChuDuyet = @GcDc WHERE Id = @IdDc;
                DECLARE @NdDuyet NVARCHAR(800) = N'Đổi ca ngày ' + @NgTxt + N' (' + ISNULL((SELECT TenCa FROM dbo.DM_CALAMVIEC WHERE Id = @CaCuG), N'?') + N' → '
                    + ISNULL((SELECT TenCa FROM dbo.DM_CALAMVIEC WHERE Id = @CaMoiG), N'?') + N') ' + CASE WHEN @DuyetDc = 1 THEN N'đã được duyệt' ELSE N'bị từ chối' END
                    + N' bởi ' + @u + ISNULL(N': ' + @GcDc, N'') + N'.';
                INSERT @BaoDc VALUES (@ChuG, CASE WHEN @DuyetDc = 1 THEN N'Đổi ca đã được duyệt' ELSE N'Đổi ca bị từ chối' END, @NdDuyet, N'/Home/Index?tab=congtoi&doica=1');
                IF @DvG IS NOT NULL INSERT @BaoDc VALUES (@DvG, CASE WHEN @DuyetDc = 1 THEN N'Đổi ca đã được duyệt' ELSE N'Đổi ca bị từ chối' END, @NdDuyet + N' (bạn đổi cùng ' + @TenChu + N')', N'/Home/Index?tab=congtoi&doica=1');
            END
            ELSE   -- ctytd-doica-huy
            BEGIN
                IF @TtG IN ('CHO_DT', 'CHO') AND @ChuG = @TkDc
                    UPDATE dbo.HR_CC_DOICA SET TrangThai = 'HUY', NguoiDuyet = @u, NgayDuyet = GETDATE(), GhiChuDuyet = ISNULL(@GcDc, N'Người xin tự huỷ') WHERE Id = @IdDc;
                ELSE IF @TtG = 'DUYET' AND @NgG >= @HomNay AND @CoQl = 1
                BEGIN
                    UPDATE dbo.HR_CC_DOICA SET TrangThai = 'HUY', NguoiDuyet = @u, NgayDuyet = GETDATE(), GhiChuDuyet = ISNULL(@GcDc, N'Huỷ đổi ca đã duyệt') WHERE Id = @IdDc;
                    INSERT @BaoDc VALUES (@ChuG, N'Đổi ca đã bị huỷ', N'Đổi ca ngày ' + @NgTxt + N' đã bị huỷ bởi ' + @u + ISNULL(N': ' + @GcDc, N'') + N' — làm theo ca được gán.', N'/Home/Index?tab=congtoi&doica=1');
                    IF @DvG IS NOT NULL INSERT @BaoDc VALUES (@DvG, N'Đổi ca đã bị huỷ', N'Đổi ca ngày ' + @NgTxt + N' (cùng ' + @TenChu + N') đã bị huỷ — làm theo ca được gán.', N'/Home/Index?tab=congtoi&doica=1');
                    SET @ChotLaiDc = 1;
                END
                ELSE THROW 51916, N'Chỉ người xin huỷ đề nghị đang chờ; người duyệt huỷ đổi ca đã duyệt khi chưa qua ngày đó.', 1;
            END
        END

        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', b.TkId, 'NHAC', b.TieuDe,
               (SELECT Nd = b.Nd, Kieu = 'MOTLAN', Khoa = N'DOICA|' + CAST(@IdDc AS VARCHAR(36)) + N'|' + @iLenh FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               b.Url, 'info', 0, 0, GETDATE(), @u, GETDATE()
        FROM @BaoDc b WHERE b.TkId IS NOT NULL AND b.TkId <> @TkDc;

        -- đổi ca đã duyệt / huỷ cho ngày đã qua → chốt lại ngày + tổng hợp lại bảng công tháng (dòng đã duyệt / chốt chỉ đánh dấu lệch)
        IF @ChotLaiDc = 1 AND @NgG < @HomNay
        BEGIN
            DECLARE @jDc NVARCHAR(100) = N'{"Ngay":"' + CONVERT(VARCHAR(10), @NgG, 23) + N'"}';
            IF EXISTS (SELECT 1 FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @NgG AND TaiKhoanId IN (@ChuG, ISNULL(@DvG, @ChuG)))
            BEGIN
                EXEC dbo.sp_CC_CongTy_TheoDoi @iLenh = 'ctytd-chotngay', @iJson = @jDc, @iNguoi = N'he-thong:nhac';
                SET @SoChotDc = 1;
            END
            DECLARE @IdsDc NVARCHAR(200) = N'["' + CAST(@ChuG AS VARCHAR(36)) + N'"' + ISNULL(N',"' + CAST(@DvG AS VARCHAR(36)) + N'"', N'') + N']';
            DECLARE @ThDc DATE = DATEFROMPARTS(YEAR(@NgG), MONTH(@NgG), 1);
            IF EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG WHERE Thang = @ThDc AND TaiKhoanId IN (@ChuG, ISNULL(@DvG, @ChuG)))
                EXEC dbo.sp_HR_CongThang_TongHop @ThDc, @IdsDc, @u;
        END
        SELECT (SELECT CAST(@IdDc AS VARCHAR(36)) AS Id, (SELECT TrangThai FROM dbo.HR_CC_DOICA WHERE Id = @IdDc) AS TrangThai, @SoChotDc AS SoNgayChotLai
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 10/12 Đợt 8: ĐỐI CHIẾU TĂNG CA CHO MÀN DUYỆT VIỆC CON (luồng duyệt OT sẵn có — chỉ đọc, không đổi cách duyệt) ----------
       ctytd-ot-lech {Ids[]}: Id việc con OT đang hiện trên màn duyệt → lệch chấm công của người thực hiện ngày đó (KHONGCHAM / VUOT).
       Chỉ dòng người dùng liên quan: ceo · Sửa-Duyệt «Quản lý chấm công» · người thực hiện / người tạo · đang được giao (AssignTo) · người duyệt hoàn thành
       (đã chọn hoặc mặc định) · chủ trì dự án · người kiểm tra · người quản lý của người thực hiện. */
    /* ---------- 10/12 Đợt 9: NGHỈ BÙ (chủ dự án «chọn một: OT hoặc nghỉ bù») ----------
       Ngày nghỉ theo lịch (Thứ 7 / Chủ nhật / lễ — fn_CC_CongTy_LichNgay HeSo = 0) có giờ vào + giờ ra: chính nhân viên chọn «nghỉ bù» cho ngày đó.
       Giờ được bù = giờ có mặt (fn_CC_GioCoMat) − giờ đã khai tăng ca cùng ngày (việc con IsOT, mọi trạng thái — fn_CC_OT_TrangThai), làm tròn xuống 0,5 giờ
       → cùng một giờ không vừa tăng ca vừa nghỉ bù. Dùng quỹ bằng ĐƠN NGHỈ PHÉP sẵn có loại «Nghỉ bù»; khai tăng ca SAU khi đã chọn → người duyệt thấy ở Duyệt việc con.
       ctytd-nghibu-ds {Nam?, TkId?} · ctytd-nghibu-chon {Ngay, GhiChu?} · ctytd-nghibu-huy {Id, LyDo?} (người đó / quản lý chấm công; quỹ còn lại không âm). */
    IF @iLenh IN ('ctytd-nghibu-ds', 'ctytd-nghibu-chon', 'ctytd-nghibu-huy')
    BEGIN
        DECLARE @TkNb UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @TkNb IS NULL THROW 51930, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @NbTat BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        DECLARE @NbLoai UNIQUEIDENTIFIER = '9B000000-0000-4000-8000-000000000001';
        IF @iLenh = 'ctytd-nghibu-chon'
        BEGIN
            DECLARE @NbNgay DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay'));
            IF @NbNgay IS NULL OR @NbNgay > @HomNay THROW 51931, N'Chọn ngày đã làm (không chọn ngày tới).', 1;
            IF YEAR(@NbNgay) <> YEAR(@HomNay) THROW 51932, N'Chỉ chọn nghỉ bù cho ngày làm trong năm nay (quỹ nghỉ bù dùng trong năm).', 1;
            IF ISNULL((SELECT TOP 1 HeSo FROM dbo.fn_CC_CongTy_LichNgay(@NbNgay)), 1) <> 0 THROW 51933, N'Chỉ ngày nghỉ theo lịch (Thứ 7, Chủ nhật, ngày lễ) mới chọn nghỉ bù.', 1;
            IF EXISTS (SELECT 1 FROM dbo.HR_CC_NGHIBU WHERE TaiKhoanId = @TkNb AND Ngay = @NbNgay AND TrangThai = 'CHON') THROW 51934, N'Ngày này đã chọn nghỉ bù.', 1;
            DECLARE @NbMat DECIMAL(6, 2), @NbOt DECIMAL(7, 2);
            SELECT TOP 1 @NbMat = g.Gio FROM dbo.CHAMCONG c CROSS APPLY dbo.fn_CC_GioCoMat(c.GioVao, c.GioRa) g
            WHERE c.NhanVienId = @TkNb AND c.NgayThang >= @NbNgay AND c.NgayThang < DATEADD(DAY, 1, @NbNgay) AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.GioVao;
            IF ISNULL(@NbMat, 0) <= 0 THROW 51935, N'Ngày này chưa có đủ giờ vào và giờ ra đúng — bổ sung / sửa chấm công trước.', 1;
            SET @NbOt = ISNULL((SELECT TOP 1 GioDuyet + GioChoCon + GioChoHt FROM dbo.fn_CC_OT_TrangThai(@NbNgay, @NbNgay, @TkNb)), 0);
            DECLARE @NbGio DECIMAL(5, 2) = FLOOR((@NbMat - @NbOt) * 2) / 2.0;
            IF @NbGio <= 0 THROW 51936, N'Giờ làm ngày này đã khai tăng ca hết — chọn một: tăng ca hoặc nghỉ bù (muốn nghỉ bù thì bỏ dấu OT ở việc con, việc vẫn giữ để khai kết quả).', 1;
            INSERT dbo.HR_CC_NGHIBU (TaiKhoanId, Ngay, SoGio, GioCoMat, GioOT, GhiChu, NguoiTao)
            VALUES (@TkNb, @NbNgay, @NbGio, @NbMat, @NbOt, LEFT(NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu'))), N''), 500), LEFT(@u, 100));
            SET @j = N'{}';
        END
        IF @iLenh = 'ctytd-nghibu-huy'
        BEGIN
            DECLARE @NbId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NbTk UNIQUEIDENTIFIER, @NbN DATE, @NbG DECIMAL(5, 2);
            SELECT @NbTk = TaiKhoanId, @NbN = Ngay, @NbG = SoGio FROM dbo.HR_CC_NGHIBU WHERE Id = @NbId AND TrangThai = 'CHON';
            IF @NbTk IS NULL THROW 51937, N'Không tìm thấy ngày nghỉ bù (đã huỷ?).', 1;
            IF NOT (@NbTk = @TkNb OR @NbTat = 1) THROW 51938, N'Chỉ chính người đó hoặc quản lý chấm công được huỷ.', 1;
            IF ISNULL((SELECT TOP 1 ConLai FROM dbo.fn_HR_PhepNam(YEAR(@NbN), @NbTk) WHERE LoaiPhepId = @NbLoai), 0) - @NbG < 0
                THROW 51939, N'Quỹ nghỉ bù đã dùng (có đơn nghỉ bù đang chờ / đã duyệt) — huỷ hoặc giảm đơn nghỉ bù trước.', 1;
            UPDATE dbo.HR_CC_NGHIBU SET TrangThai = 'HUY', NguoiHuy = LEFT(@u, 100), NgayHuy = GETDATE(), LyDoHuy = LEFT(NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N''), 500)
            WHERE Id = @NbId;
            SET @j = (SELECT YEAR(@NbN) AS Nam, CAST(@NbTk AS VARCHAR(36)) AS TkId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        END
        DECLARE @NbXem UNIQUEIDENTIFIER = ISNULL(TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TkId')), @TkNb);
        IF NOT (@NbXem = @TkNb OR @NbTat = 1 OR dbo.fn_HR_LaQuanLyCua(@u, @NbXem) = 1) THROW 51940, N'Bạn chỉ xem nghỉ bù của mình hoặc người mình quản lý.', 1;
        DECLARE @NbNam INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.Nam')), YEAR(@HomNay));
        DECLARE @Nb1 DATE = DATEFROMPARTS(@NbNam, 1, 1), @Nb2 DATE = CASE WHEN @NbNam = YEAR(@HomNay) THEN @HomNay ELSE DATEFROMPARTS(@NbNam, 12, 31) END;
        SELECT (SELECT @NbNam AS Nam, CAST(@NbXem AS VARCHAR(36)) AS TkId, CASE WHEN @NbXem = @TkNb AND @NbNam = YEAR(@HomNay) THEN 1 ELSE 0 END AS DuocChon,
                       CASE WHEN @NbXem = @TkNb OR @NbTat = 1 THEN 1 ELSE 0 END AS DuocHuy,
                JSON_QUERY((SELECT MucNam AS Duoc, TonDauKy, DaNghi, DangXuLy, ConLai FROM dbo.fn_HR_PhepNam(@NbNam, @NbXem) WHERE LoaiPhepId = @NbLoai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Quy,
                JSON_QUERY(ISNULL((
                    SELECT CONVERT(VARCHAR(10), x.Ngay, 23) AS Ngay, l.TenNghi, CONVERT(VARCHAR(16), x.GioVao, 120) AS GioVao, CONVERT(VARCHAR(16), x.GioRa, 120) AS GioRa,
                           g.Gio AS GioCoMat, ISNULL(ot.GioDuyet + ot.GioChoCon + ot.GioChoHt, 0) AS GioOT, ISNULL(ot.GioDuyet, 0) AS OtDuyet,
                           CAST(nb.Id AS VARCHAR(36)) AS NbId, nb.SoGio, nb.GhiChu, CONVERT(VARCHAR(16), nb.NgayTao, 120) AS NgayChon
                    FROM (SELECT CAST(c.NgayThang AS DATE) AS Ngay, c.GioVao, c.GioRa, ROW_NUMBER() OVER (PARTITION BY CAST(c.NgayThang AS DATE) ORDER BY c.GioVao) AS Rn
                          FROM dbo.CHAMCONG c WHERE c.NhanVienId = @NbXem AND c.NgayThang >= @Nb1 AND c.NgayThang < DATEADD(DAY, 1, @Nb2) AND ISNULL(c.IsDeleted, 0) = 0) x
                    CROSS APPLY dbo.fn_CC_CongTy_LichNgay(x.Ngay) l
                    OUTER APPLY dbo.fn_CC_GioCoMat(x.GioVao, x.GioRa) g
                    OUTER APPLY dbo.fn_CC_OT_TrangThai(x.Ngay, x.Ngay, @NbXem) ot
                    OUTER APPLY (SELECT TOP 1 n.Id, n.SoGio, n.GhiChu, n.NgayTao FROM dbo.HR_CC_NGHIBU n WHERE n.TaiKhoanId = @NbXem AND n.Ngay = x.Ngay AND n.TrangThai = 'CHON') nb
                    WHERE x.Rn = 1 AND l.HeSo = 0
                    ORDER BY x.Ngay DESC FOR JSON PATH), N'[]')) AS Ngay,
                JSON_QUERY(ISNULL((SELECT TOP 20 CONVERT(VARCHAR(16), np.TuNgay, 120) AS TuNgay, CONVERT(VARCHAR(16), np.DenNgay, 120) AS DenNgay,
                                          ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) AS Gio, np.TrangThaiDuyetId AS TrangThai, np.LyDo
                                   FROM dbo.NS_NGHIPHEP np WHERE np.UserId = @NbXem AND np.LoaiPhepId = @NbLoai AND np.IsDeleted = 0 AND YEAR(np.TuNgay) = @NbNam
                                   ORDER BY np.TuNgay DESC FOR JSON PATH), N'[]')) AS Don
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 10/12 Đợt 9: GIỜ SAI + LỊCH CA TUẦN ----------
       Phạm vi: ceo / Sửa-Duyệt «Quản lý chấm công» → toàn công ty (người có trong theo dõi 35 ngày gần nhất); người quản lý → cấp dưới (TAIKHOAN.NguoiQuanLyId) + chính mình.
       ctytd-giosai {Tu?, Den?} (mặc định 90 ngày): giờ ra ≤ giờ vào, hoặc giờ ra khác ngày giờ vào mà không phải ca qua đêm → sửa bằng «Sửa giờ» (lý do + lịch sử).
       ctytd-lichca {Tu?, PhongBan?}: lịch ca tuần (thứ Hai → Chủ nhật) theo người: ca gán / đổi ca đã duyệt (fn_CC_CaNguoi), đổi ca đang chờ, nghỉ phép đã duyệt, ngày nghỉ theo lịch. */
    IF @iLenh IN ('ctytd-giosai', 'ctytd-lichca', 'ctytd-bc-otnb')   -- Đợt 10: + báo cáo tăng ca & nghỉ bù
    BEGIN
        DECLARE @TkPv UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @TkPv IS NULL THROW 51941, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @PvTat BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        DECLARE @Pv TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        IF @PvTat = 1
            INSERT @Pv SELECT DISTINCT n.TaiKhoanId FROM dbo.CC_CONGTY_NGAY n JOIN dbo.TAIKHOAN a ON a.Id = n.TaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
            WHERE n.Ngay >= DATEADD(DAY, -35, @HomNay) AND n.TaiKhoanId IS NOT NULL;
        ELSE
        BEGIN
            ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkPv AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
                          UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND c.Lv < 6)
            INSERT @Pv SELECT DISTINCT Id FROM cap OPTION (MAXRECURSION 10);
        END
        IF NOT EXISTS (SELECT 1 FROM @Pv WHERE Id = @TkPv) INSERT @Pv VALUES (@TkPv);

        IF @iLenh = 'ctytd-giosai'
        BEGIN
            DECLARE @GsTu DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Tu')), DATEADD(DAY, -90, @HomNay)), @GsDen DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Den')), @HomNay);
            IF DATEDIFF(DAY, @GsTu, @GsDen) > 400 SET @GsTu = DATEADD(DAY, -400, @GsDen);
            SELECT ISNULL((SELECT CAST(c.NhanVienId AS VARCHAR(36)) AS TkId, LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))) AS HoTen, pb.TenGoi AS PhongBan,
                                  CONVERT(VARCHAR(10), c.NgayThang, 23) AS Ngay, CONVERT(VARCHAR(16), c.GioVao, 120) AS GioVao, CONVERT(VARCHAR(16), c.GioRa, 120) AS GioRa,
                                  CASE WHEN c.GioRa <= c.GioVao THEN 'RA_TRUOC' ELSE 'KHAC_NGAY' END AS Loai, q.TenCa
                           FROM dbo.CHAMCONG c JOIN dbo.TAIKHOAN a ON a.Id = c.NhanVienId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId
                           OUTER APPLY dbo.fn_CC_CaNguoi(c.NhanVienId, CAST(c.NgayThang AS DATE)) q
                           WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= @GsTu AND c.NgayThang < DATEADD(DAY, 1, @GsDen) AND c.GioRa IS NOT NULL AND c.GioVao IS NOT NULL
                             AND (@PvTat = 1 OR c.NhanVienId IN (SELECT Id FROM @Pv))
                             AND (c.GioRa <= c.GioVao OR (CAST(c.GioRa AS DATE) <> CAST(c.GioVao AS DATE) AND NOT (q.Kt IS NOT NULL AND q.Kt < q.Bd AND DATEDIFF(HOUR, c.GioVao, c.GioRa) <= 20)))
                           ORDER BY c.NgayThang DESC FOR JSON PATH), N'[]') AS Json;
            RETURN;
        END

        /* 10/12 Đợt 10: BÁO CÁO TĂNG CA & NGHỈ BÙ theo tháng — chỉ đọc, cùng nguồn các màn sẵn có:
           tăng ca = việc con IsOT theo luồng QLCV (fn_CC_OT_TrangThai: đã duyệt / chờ duyệt việc con / chờ duyệt hoàn thành), lệch = fn_CC_OT_LechNgay,
           ngày nghỉ đi làm = ngày lịch HeSo = 0 có chấm công, nghỉ bù = HR_CC_NGHIBU (chọn trong tháng) + đơn nghỉ phép loại «Nghỉ bù» (đã duyệt / chờ) + quỹ còn (fn_HR_PhepNam).
           ctytd-bc-otnb {Thang 'yyyy-MM', PhongBan?, TatCa?}; mặc định chỉ người có số liệu. */
        IF @iLenh = 'ctytd-bc-otnb'
        BEGIN
            DECLARE @BoT1 DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
            SET @BoT1 = DATEFROMPARTS(YEAR(@BoT1), MONTH(@BoT1), 1);
            DECLARE @BoT2 DATE = EOMONTH(@BoT1), @BoPb NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.PhongBan'))), N''),
                    @BoTat BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0), @BoNb UNIQUEIDENTIFIER = '9B000000-0000-4000-8000-000000000001';
            DECLARE @BoOt TABLE (TkId UNIQUEIDENTIFIER, Ngay DATE, Duyet DECIMAL(7, 2), ChoCon DECIMAL(7, 2), ChoHt DECIMAL(7, 2));
            IF @PvTat = 1   -- toàn công ty: thêm người có tăng ca / nghỉ bù trong tháng dù không có trong theo dõi 35 ngày
                INSERT @Pv SELECT DISTINCT x.Id FROM (SELECT o.TkId AS Id FROM dbo.fn_CC_OT_TrangThai(@BoT1, @BoT2, NULL) o
                                                      UNION SELECT n.TaiKhoanId FROM dbo.HR_CC_NGHIBU n WHERE n.TrangThai = 'CHON' AND n.Ngay >= @BoT1 AND n.Ngay <= @BoT2
                                                      UNION SELECT n.UserId FROM dbo.NS_NGHIPHEP n WHERE n.LoaiPhepId = @BoNb AND n.IsDeleted = 0 AND n.TuNgay >= @BoT1 AND n.TuNgay < DATEADD(DAY, 1, @BoT2)) x
                           JOIN dbo.TAIKHOAN a ON a.Id = x.Id AND ISNULL(a.IsDeleted, 0) = 0
                           WHERE x.Id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @Pv p WHERE p.Id = x.Id);
            INSERT @BoOt SELECT o.TkId, o.Ngay, o.GioDuyet, o.GioChoCon, o.GioChoHt FROM dbo.fn_CC_OT_TrangThai(@BoT1, @BoT2, NULL) o WHERE o.TkId IN (SELECT Id FROM @Pv);
            DECLARE @BoR TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(200), PhongBan NVARCHAR(300), OtDuyet DECIMAL(8, 2), OtChoCon DECIMAL(8, 2), OtChoHt DECIMAL(8, 2),
                                NgayOt INT, NgayLech INT, NgayNghiLam INT, GioNghiLam DECIMAL(8, 2), NbChon DECIMAL(8, 2), NbDaNghi DECIMAL(8, 2), NbCho DECIMAL(8, 2), NbConLai DECIMAL(8, 2),
                                DuyetCon NVARCHAR(1000) NULL, DuyetHt NVARCHAR(1000) NULL, QuanLy NVARCHAR(200) NULL);   -- Đợt 10b: người duyệt
            INSERT @BoR
            SELECT a.Id, LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), ISNULL(pb.TenGoi, N'Chưa có phòng ban'),
                   ISNULL(ot.Duyet, 0), ISNULL(ot.ChoCon, 0), ISNULL(ot.ChoHt, 0), ISNULL(ot.SoNgay, 0), ISNULL(le.SoNgay, 0),
                   ISNULL(nl.SoNgay, 0), ISNULL(nl.Gio, 0), ISNULL(nb.Gio, 0), ISNULL(np.DaNghi, 0), ISNULL(np.Cho, 0), ISNULL(q.ConLai, 0), NULL, NULL, NULL
            FROM @Pv p JOIN dbo.TAIKHOAN a ON a.Id = p.Id LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId
            OUTER APPLY (SELECT SUM(o.Duyet) AS Duyet, SUM(o.ChoCon) AS ChoCon, SUM(o.ChoHt) AS ChoHt, COUNT(*) AS SoNgay FROM @BoOt o WHERE o.TkId = a.Id) ot
            OUTER APPLY (SELECT COUNT(*) AS SoNgay FROM @BoOt o CROSS APPLY dbo.fn_CC_OT_LechNgay(a.Id, o.Ngay, o.Duyet + o.ChoCon + o.ChoHt) x
                         WHERE o.TkId = a.Id AND x.Lech IS NOT NULL) le
            OUTER APPLY (SELECT COUNT(*) AS SoNgay, SUM(ISNULL(g.Gio, 0)) AS Gio
                         FROM (SELECT CAST(c.NgayThang AS DATE) AS Ngay, c.GioVao, c.GioRa, ROW_NUMBER() OVER (PARTITION BY CAST(c.NgayThang AS DATE) ORDER BY c.GioVao) AS Rn
                               FROM dbo.CHAMCONG c WHERE c.NhanVienId = a.Id AND c.NgayThang >= @BoT1 AND c.NgayThang < DATEADD(DAY, 1, @BoT2) AND ISNULL(c.IsDeleted, 0) = 0 AND c.GioVao IS NOT NULL) x
                         CROSS APPLY dbo.fn_CC_CongTy_LichNgay(x.Ngay) l OUTER APPLY dbo.fn_CC_GioCoMat(x.GioVao, x.GioRa) g
                         WHERE x.Rn = 1 AND l.HeSo = 0) nl
            OUTER APPLY (SELECT SUM(n.SoGio) AS Gio FROM dbo.HR_CC_NGHIBU n WHERE n.TaiKhoanId = a.Id AND n.TrangThai = 'CHON' AND n.Ngay >= @BoT1 AND n.Ngay <= @BoT2) nb
            OUTER APPLY (SELECT SUM(CASE WHEN n.TrangThaiDuyetId = 2 THEN ISNULL(n.GioHuongLuong, 0) + ISNULL(n.GioKhongHuongLuong, 0) ELSE 0 END) AS DaNghi,
                                SUM(CASE WHEN ISNULL(n.TrangThaiDuyetId, 0) IN (0, 1) THEN ISNULL(n.GioHuongLuong, 0) + ISNULL(n.GioKhongHuongLuong, 0) ELSE 0 END) AS Cho
                         FROM dbo.NS_NGHIPHEP n WHERE n.UserId = a.Id AND n.LoaiPhepId = @BoNb AND n.IsDeleted = 0 AND n.TuNgay >= @BoT1 AND n.TuNgay < DATEADD(DAY, 1, @BoT2)) np
            OUTER APPLY (SELECT TOP 1 f.ConLai FROM dbo.fn_HR_PhepNam(YEAR(@BoT1), a.Id) f WHERE f.LoaiPhepId = @BoNb) q
            WHERE @BoPb IS NULL OR ISNULL(pb.TenGoi, N'Chưa có phòng ban') = @BoPb;
            /* 10/12/2026 Đợt 10b (chủ dự án «Hiện người duyệt giờ trong báo cáo tăng ca») — chỉ đọc, theo luồng QLCV sẵn có:
               DuyetCon = người bấm duyệt việc con OT (PheDuyetCongViecCon ghi NguoiSua khi TrangThaiId = 6), kèm số giờ;
               DuyetHt  = người duyệt hoàn thành việc chính (DUAN_QUANLYCONGVIEC_LICHSU TrangThaiMoi = 6 mới nhất, thiếu thì NguoiSua việc chính);
               QuanLy   = người quản lý trực tiếp (người phải duyệt phần đang chờ). */
            UPDATE r SET
                DuyetCon = (SELECT STRING_AGG(x.Ten + N' (' + CAST(CAST(x.Gio AS DECIMAL(9, 1)) AS NVARCHAR(20)) + N' g)', N', ') WITHIN GROUP (ORDER BY x.Gio DESC)
                            FROM (SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), ct.NguoiSua) AS Ten, SUM(ct.SoGioCong) AS Gio
                                  FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId AND ISNULL(cv.IsDeleted, 0) = 0
                                  OUTER APPLY (SELECT TOP 1 a2.HoLot, a2.Ten FROM dbo.TAIKHOAN a2 WHERE a2.UserName = ct.NguoiSua ORDER BY ISNULL(a2.IsDeleted, 0)) t
                                  WHERE cv.NguoiThucHienId = r.TkId AND ISNULL(ct.IsDeleted, 0) = 0 AND ct.IsOT = 1 AND ISNULL(ct.SoGioCong, 0) > 0 AND ct.TrangThaiId = 6
                                    AND ct.NgayHoanThanh >= @BoT1 AND ct.NgayHoanThanh < DATEADD(DAY, 1, @BoT2) AND ct.NguoiSua IS NOT NULL
                                  GROUP BY ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), ct.NguoiSua)) x),
                DuyetHt = (SELECT STRING_AGG(y.Ten, N', ')
                           FROM (SELECT DISTINCT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), cv.NguoiSua) AS Ten
                                 FROM dbo.DUAN_QUANLYCONGVIEC cv
                                 OUTER APPLY (SELECT TOP 1 l.CreatedBy FROM dbo.DUAN_QUANLYCONGVIEC_LICHSU l WHERE l.CongViecId = cv.Id AND l.TrangThaiMoi = 6 ORDER BY l.CreatedDate DESC) ls
                                 OUTER APPLY (SELECT TOP 1 a2.HoLot, a2.Ten FROM dbo.TAIKHOAN a2 WHERE (ls.CreatedBy IS NOT NULL AND a2.Id = ls.CreatedBy) OR (ls.CreatedBy IS NULL AND a2.UserName = cv.NguoiSua)
                                              ORDER BY ISNULL(a2.IsDeleted, 0)) t
                                 WHERE cv.NguoiThucHienId = r.TkId AND ISNULL(cv.IsDeleted, 0) = 0 AND cv.TrangThaiId = 6
                                   AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct WHERE ct.CongViecId = cv.Id AND ISNULL(ct.IsDeleted, 0) = 0 AND ct.IsOT = 1 AND ISNULL(ct.SoGioCong, 0) > 0
                                                 AND ct.NgayHoanThanh >= @BoT1 AND ct.NgayHoanThanh < DATEADD(DAY, 1, @BoT2))) y
                           WHERE y.Ten IS NOT NULL),
                QuanLy = (SELECT LTRIM(RTRIM(ISNULL(q.HoLot, N'') + N' ' + ISNULL(q.Ten, N''))) FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId WHERE a.Id = r.TkId)
            FROM @BoR r WHERE r.OtDuyet + r.OtChoCon + r.OtChoHt > 0;
            SELECT (SELECT CONVERT(VARCHAR(7), @BoT1, 126) AS Thang, @PvTat AS ToanCty,
                    JSON_QUERY(ISNULL((SELECT DISTINCT ISNULL(pb.TenGoi, N'Chưa có phòng ban') AS Ten FROM @Pv p JOIN dbo.TAIKHOAN a ON a.Id = p.Id LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId
                                       ORDER BY 1 FOR JSON PATH), N'[]')) AS PhongBan,
                    JSON_QUERY(ISNULL((SELECT CAST(r.TkId AS VARCHAR(36)) AS TkId, r.HoTen, r.PhongBan, r.OtDuyet, r.OtChoCon, r.OtChoHt, r.OtDuyet + r.OtChoCon + r.OtChoHt AS OtKhai,
                                              r.NgayOt, r.NgayLech, r.NgayNghiLam, r.GioNghiLam, r.NbChon, r.NbDaNghi, r.NbCho, r.NbConLai, r.DuyetCon, r.DuyetHt, r.QuanLy
                                       FROM @BoR r WHERE @BoTat = 1 OR r.OtDuyet + r.OtChoCon + r.OtChoHt + r.NgayNghiLam + r.NbChon + r.NbDaNghi + r.NbCho + r.NbConLai > 0
                                       ORDER BY r.PhongBan, r.HoTen FOR JSON PATH), N'[]')) AS Ds,
                    JSON_QUERY((SELECT COUNT(*) AS SoNguoi, SUM(OtDuyet) AS OtDuyet, SUM(OtChoCon + OtChoHt) AS OtCho, SUM(NgayLech) AS NgayLech, SUM(NgayNghiLam) AS NgayNghiLam,
                                       SUM(NbChon) AS NbChon, SUM(NbDaNghi) AS NbDaNghi, SUM(NbCho) AS NbCho, SUM(NbConLai) AS NbConLai
                                FROM @BoR FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tong
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        DECLARE @LcTu DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Tu')), @HomNay);
        SET @LcTu = DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @LcTu) % 7), @LcTu);   -- về thứ Hai
        DECLARE @LcNg TABLE (Ngay DATE PRIMARY KEY);
        INSERT @LcNg SELECT DATEADD(DAY, v.i, @LcTu) FROM (VALUES (0), (1), (2), (3), (4), (5), (6)) v(i);
        DECLARE @LcPb NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.PhongBan'))), N'');
        SELECT (SELECT CONVERT(VARCHAR(10), @LcTu, 23) AS Tu, CONVERT(VARCHAR(10), DATEADD(DAY, 6, @LcTu), 23) AS Den, @PvTat AS ToanCty,
                JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), g.Ngay, 23) AS Ngay, l.HeSo, l.TenNghi FROM @LcNg g CROSS APPLY dbo.fn_CC_CongTy_LichNgay(g.Ngay) l ORDER BY g.Ngay FOR JSON PATH), N'[]')) AS Ngay,
                JSON_QUERY(ISNULL((SELECT CAST(Id AS VARCHAR(36)) AS Id, TenCa, KyHieu, CONVERT(VARCHAR(5), ThoiGianBatDau, 108) AS Bd, CONVERT(VARCHAR(5), ThoiGianKetThuc, 108) AS Kt,
                                          CASE WHEN CAST(ThoiGianKetThuc AS TIME) < CAST(ThoiGianBatDau AS TIME) THEN 1 ELSE 0 END AS QuaDem
                                   FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL AND ThoiGianKetThuc IS NOT NULL
                                   ORDER BY ThoiGianBatDau FOR JSON PATH), N'[]')) AS Ca,
                JSON_QUERY(ISNULL((
                    SELECT CAST(a.Id AS VARCHAR(36)) AS TkId, LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))) AS HoTen, ISNULL(pb.TenGoi, N'Chưa có phòng ban') AS PhongBan,
                           JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), g.Ngay, 23) AS Ngay, CAST(q.CaId AS VARCHAR(36)) AS CaId, q.KyHieu, q.TenCa, q.Nguon,
                                                     CONVERT(VARCHAR(5), q.Bd, 108) AS Bd, CONVERT(VARCHAR(5), q.Kt, 108) AS Kt,
                                                     (SELECT TOP 1 d.TrangThai FROM dbo.HR_CC_DOICA d WHERE d.Ngay = g.Ngay AND (d.TaiKhoanId = a.Id OR d.DoiVoiTkId = a.Id) AND d.TrangThai IN ('CHO', 'CHO_DT')) AS DoiCho,
                                                     CASE WHEN EXISTS (SELECT 1 FROM dbo.NS_NGHIPHEP np WHERE np.UserId = a.Id AND np.IsDeleted = 0 AND np.TrangThaiDuyetId = 2
                                                                         AND CAST(np.TuNgay AS DATE) <= g.Ngay AND CAST(np.DenNgay AS DATE) >= g.Ngay) THEN 1 ELSE 0 END AS NghiPhep
                                              FROM @LcNg g OUTER APPLY dbo.fn_CC_CaNguoi(a.Id, g.Ngay) q ORDER BY g.Ngay FOR JSON PATH), N'[]')) AS Ngay
                    FROM @Pv p JOIN dbo.TAIKHOAN a ON a.Id = p.Id LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId
                    WHERE @LcPb IS NULL OR ISNULL(pb.TenGoi, N'Chưa có phòng ban') = @LcPb
                    ORDER BY ISNULL(pb.TenGoi, N'Chưa có phòng ban'), a.Ten, a.HoLot FOR JSON PATH), N'[]')) AS Ds,
                JSON_QUERY(ISNULL((SELECT d.TrangThai, COUNT(*) AS So FROM dbo.HR_CC_DOICA d WHERE d.Ngay >= @LcTu AND d.Ngay <= DATEADD(DAY, 6, @LcTu)
                                     AND (d.TaiKhoanId IN (SELECT Id FROM @Pv) OR d.DoiVoiTkId IN (SELECT Id FROM @Pv)) GROUP BY d.TrangThai FOR JSON PATH), N'[]')) AS DoiCa
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'ctytd-ot-lech'
    BEGIN
        DECLARE @TkOl UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @TkOl IS NULL THROW 51920, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @OlCeo BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        DECLARE @OlIds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @OlIds SELECT DISTINCT TOP 3000 TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.Ids') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        DECLARE @OlDong TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, TkId UNIQUEIDENTIFIER, Ngay DATE);
        INSERT @OlDong
        SELECT ct.Id, cv.NguoiThucHienId, CAST(ct.NgayHoanThanh AS DATE)
        FROM @OlIds i JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.Id = i.Id AND ISNULL(ct.IsDeleted, 0) = 0 AND ct.IsOT = 1
        JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId
        LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = cv.DuAnId
        WHERE ct.NgayHoanThanh IS NOT NULL
          AND (@OlCeo = 1 OR ct.NguoiTao = @u OR cv.NguoiThucHienId = @TkOl OR cv.AssignTo = @TkOl OR da.NguoiChuTriId = @TkOl OR cv.NguoiKiemTraId = @TkOl
               OR COALESCE((SELECT TOP 1 h.NguoiDuyetId FROM dbo.DUAN_QUANLYCONGVIEC_DUYETHT h WHERE h.CongViecId = cv.Id), dbo.fn_QCV_NguoiDuyetMacDinh(cv.NguoiThucHienId)) = @TkOl
               OR dbo.fn_HR_LaQuanLyCua(@u, cv.NguoiThucHienId) = 1)
        -- giờ OT của người đó trong ngày = mọi việc con OT chưa xoá (kể cả đang chờ duyệt) — đối chiếu trước khi duyệt
        SELECT ISNULL((SELECT CAST(d.Id AS VARCHAR(36)) AS Id, x.Lech, g.Gio AS GioOtNgay, x.GioNgoaiCa, nb.SoGio AS NghiBu   -- Đợt 9: ngày đã chọn nghỉ bù
                       FROM @OlDong d
                       CROSS APPLY (SELECT CAST(SUM(ISNULL(c2.SoGioCong, 0)) AS DECIMAL(7, 2)) AS Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c2
                                    JOIN dbo.DUAN_QUANLYCONGVIEC v2 ON v2.Id = c2.CongViecId AND ISNULL(v2.IsDeleted, 0) = 0
                                    WHERE v2.NguoiThucHienId = d.TkId AND c2.IsOT = 1 AND ISNULL(c2.IsDeleted, 0) = 0
                                      AND c2.NgayHoanThanh >= d.Ngay AND c2.NgayHoanThanh < DATEADD(DAY, 1, d.Ngay)) g
                       CROSS APPLY dbo.fn_CC_OT_LechNgay(d.TkId, d.Ngay, g.Gio) x
                       OUTER APPLY (SELECT TOP 1 n.SoGio FROM dbo.HR_CC_NGHIBU n WHERE n.TaiKhoanId = d.TkId AND n.Ngay = d.Ngay AND n.TrangThai = 'CHON') nb
                       WHERE x.Lech IS NOT NULL OR nb.SoGio IS NOT NULL FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    /* ---------- 10/12 Đợt 8: PHÉP NĂM CỦA TÔI ---------- ctytd-phep-toi {Nam?}: theo loại phép (giờ; FE đổi ra ngày ÷ 8) + đơn nghỉ trong năm. */
    IF @iLenh = 'ctytd-phep-toi'
    BEGIN
        DECLARE @TkPh UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @TkPh IS NULL THROW 51925, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @NamPh INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.Nam')), YEAR(@HomNay));
        SELECT (SELECT @NamPh AS Nam,
                JSON_QUERY(ISNULL((SELECT TenLoaiPhep, LaPhepNam, MucNam, TonDauKy, DaNghi, DangXuLy, ConLai FROM dbo.fn_HR_PhepNam(@NamPh, @TkPh)
                                   ORDER BY LaPhepNam DESC, TenLoaiPhep FOR JSON PATH), N'[]')) AS Loai,
                JSON_QUERY(ISNULL((SELECT TOP 30 CONVERT(VARCHAR(16), np.TuNgay, 120) AS TuNgay, CONVERT(VARCHAR(16), np.DenNgay, 120) AS DenNgay, lp.TenGoi AS LoaiPhep,
                                          ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) AS Gio, np.TrangThaiDuyetId AS TrangThai, np.LyDo
                                   FROM dbo.NS_NGHIPHEP np LEFT JOIN dbo.DM_LOAIPHEP lp ON lp.Id = np.LoaiPhepId
                                   WHERE np.UserId = @TkPh AND np.IsDeleted = 0 AND YEAR(np.TuNgay) = @NamPh ORDER BY np.TuNgay DESC FOR JSON PATH), N'[]')) AS Don
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'ctytd-tonghop'
    BEGIN
        DECLARE @TkTh UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @TkTh IS NULL THROW 51840, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @ToanCty BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                         OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;
        DECLARE @CapTh TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        IF @ToanCty = 0
        BEGIN
            ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkTh AND ISNULL(a.IsDeleted, 0) = 0
                          UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
            INSERT @CapTh SELECT DISTINCT Id FROM cap OPTION (MAXRECURSION 10);
            IF NOT EXISTS (SELECT 1 FROM @CapTh) THROW 51841, N'Tổng hợp chấm công dành cho người quản lý (có nhân viên cấp dưới) hoặc người có quyền Quản lý chấm công / Lương.', 1;
        END
        DECLARE @TuTh DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1)),
                @DenTh DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay')), @HomNay),
                @TinhLai BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TinhLai')), 0);
        IF @DenTh > @HomNay SET @DenTh = @HomNay;
        IF @TuTh > @DenTh THROW 51842, N'Từ ngày phải trước đến ngày (và không sau hôm nay).', 1;
        IF DATEDIFF(DAY, @TuTh, @DenTh) > 92 THROW 51843, N'Chọn tối đa 3 tháng (93 ngày) mỗi lần.', 1;
        IF @TinhLai = 1 AND @ToanCty = 0 SET @TinhLai = 0;

        DECLARE @dTh DATE = @TuTh, @jdTh NVARCHAR(100), @TinhTh DATETIME;
        WHILE @dTh <= @DenTh
        BEGIN
            SET @TinhTh = (SELECT MIN(NgayTinh) FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @dTh);
            IF @dTh = @HomNay OR @TinhLai = 1 OR @TinhTh IS NULL OR @TinhTh < DATEADD(DAY, 3, CAST(@dTh AS DATETIME))
               OR EXISTS (SELECT 1 FROM dbo.CHAMCONG x WHERE x.NgayThang >= @dTh AND x.NgayThang < DATEADD(DAY, 1, @dTh)
                            AND (x.NgayTao > @TinhTh OR x.NgaySua > @TinhTh OR x.NgayXoa > @TinhTh))
               OR EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUAGIO g WHERE g.Ngay = @dTh AND g.NgaySua > @TinhTh)
               OR EXISTS (SELECT 1 FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.Ngay = @dTh AND b.NgayDuyet > @TinhTh)   -- Đợt 5: đơn bổ sung / giải trình duyệt sau lần tính
            BEGIN
                SET @jdTh = N'{"Ngay":"' + CONVERT(VARCHAR(10), @dTh, 23) + N'"}';
                EXEC dbo.sp_CC_CongTy_TheoDoi @iLenh = 'ctytd-chotngay', @iJson = @jdTh, @iNguoi = N'he-thong:nhac';
            END
            SET @dTh = DATEADD(DAY, 1, @dTh);
        END

        DECLARE @Lich TABLE (Ngay DATE PRIMARY KEY, HeSo DECIMAL(4, 2), TenNghi NVARCHAR(200));
        ;WITH k AS (SELECT @TuTh AS Ngay UNION ALL SELECT DATEADD(DAY, 1, Ngay) FROM k WHERE Ngay < @DenTh)
        INSERT @Lich SELECT k.Ngay, f.HeSo, f.TenNghi FROM k CROSS APPLY dbo.fn_CC_CongTy_LichNgay(k.Ngay) f OPTION (MAXRECURSION 100);

        -- mã một ký tự / người / ngày: D đủ · V đang làm · M muộn · R thiếu giờ ra · X ngoài văn phòng (từ xa / công tác / hiện trường / dự án) · C chưa chấm
        -- · P nghỉ phép / xin nghỉ · T chờ máy chấm công · L ngày nghỉ theo lịch · B làm ngày nghỉ · «.» chưa thuộc danh sách
        DECLARE @Nn TABLE (Ngay DATE, TkId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), PhongBan NVARCHAR(300), TrangThai VARCHAR(10), Muon INT, VeSom INT, ThieuRa BIT,
                           Noi VARCHAR(5), HeSo DECIMAL(4, 2), Ma CHAR(1), CoGT BIT, DonCho BIT, PRIMARY KEY (TkId, Ngay));
        INSERT @Nn
        SELECT n.Ngay, n.TaiKhoanId, n.HoTen, n.PhongBan, n.TrangThai, n.Muon, n.VeSom, n.ThieuRa, n.Noi, l.HeSo,
               CASE WHEN n.TrangThai IN ('NGHI', 'XINNGHI') THEN 'P'
                    WHEN l.HeSo = 0 THEN CASE WHEN n.TrangThai IN ('VAO', 'DU', 'WFH') THEN 'B' ELSE 'L' END
                    WHEN n.TrangThai = 'CHUA' THEN 'C'
                    WHEN n.TrangThai = 'CHOMAY' THEN 'T'
                    WHEN n.Muon > 0 THEN 'M'
                    WHEN n.ThieuRa = 1 THEN 'R'
                    WHEN n.TrangThai = 'WFH' OR n.Noi IN ('WFH', 'CT', 'HT', 'DA') THEN 'X'
                    WHEN n.TrangThai = 'VAO' THEN 'V'
                    ELSE 'D' END,
               CASE WHEN gt.Co IS NULL THEN 0 ELSE 1 END, CASE WHEN dc.Co IS NULL THEN 0 ELSE 1 END   -- Đợt 6: có đơn giải trình (chờ / đã duyệt) · có đơn bổ sung chờ duyệt
        FROM dbo.CC_CONGTY_NGAY n JOIN @Lich l ON l.Ngay = n.Ngay
        OUTER APPLY (SELECT TOP 1 1 AS Co FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = n.TaiKhoanId AND b.Ngay = n.Ngay AND b.Loai = 'GIAITRINH' AND b.TrangThai IN (0, 1)) gt
        OUTER APPLY (SELECT TOP 1 1 AS Co FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = n.TaiKhoanId AND b.Ngay = n.Ngay AND b.TrangThai = 0) dc
        WHERE @ToanCty = 1 OR n.TaiKhoanId IN (SELECT Id FROM @CapTh);

        DECLARE @OtTh TABLE (TkId UNIQUEIDENTIFIER, Ngay DATE, GioOT DECIMAL(7, 2), Lech VARCHAR(10), PRIMARY KEY (TkId, Ngay));   -- Đợt 7
        INSERT @OtTh SELECT TkId, Ngay, GioOT, Lech FROM dbo.fn_CC_OT_DoiChieu(@TuTh, @DenTh);
        SELECT (SELECT CONVERT(VARCHAR(10), @TuTh, 23) AS TuNgay, CONVERT(VARCHAR(10), @DenTh, 23) AS DenNgay, @ToanCty AS ToanCty,
                (SELECT COUNT(*) FROM @Lich WHERE HeSo > 0) AS SoNgayLam,
                JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), l.Ngay, 23) AS Ngay, l.HeSo, l.TenNghi, COUNT(n.TkId) AS Tong,
                                          SUM(CASE WHEN n.Ma IN ('D', 'V', 'M', 'R', 'X', 'B') THEN 1 ELSE 0 END) AS DaCham,
                                          SUM(CASE WHEN n.Ma = 'C' THEN 1 ELSE 0 END) AS ChuaCham, SUM(CASE WHEN n.Ma = 'P' THEN 1 ELSE 0 END) AS Nghi,
                                          SUM(CASE WHEN n.Ma = 'T' THEN 1 ELSE 0 END) AS ChoMay, SUM(CASE WHEN n.Muon > 0 THEN 1 ELSE 0 END) AS DiMuon,
                                          SUM(CASE WHEN n.ThieuRa = 1 THEN 1 ELSE 0 END) AS ThieuRa,
                                          SUM(CASE WHEN n.Ma <> 'P' AND (n.TrangThai = 'WFH' OR n.Noi IN ('WFH', 'CT', 'HT', 'DA')) THEN 1 ELSE 0 END) AS NgoaiVP
                                   FROM @Lich l LEFT JOIN @Nn n ON n.Ngay = l.Ngay GROUP BY l.Ngay, l.HeSo, l.TenNghi ORDER BY l.Ngay FOR JSON PATH), N'[]')) AS Ngay,
                JSON_QUERY(ISNULL((SELECT CAST(p.TkId AS VARCHAR(36)) AS TkId, p.HoTen, p.PhongBan,
                                          SUM(CASE WHEN n.HeSo > 0 THEN 1 ELSE 0 END) AS NgayPhai,
                                          SUM(CASE WHEN n.HeSo > 0 AND n.Ma IN ('D', 'V', 'M', 'R', 'X') THEN 1 ELSE 0 END) AS DaCham,
                                          SUM(CASE WHEN n.Ma = 'C' THEN 1 ELSE 0 END) AS ChuaCham,
                                          SUM(CASE WHEN n.HeSo > 0 AND n.Ma = 'P' THEN 1 ELSE 0 END) AS Nghi,
                                          SUM(CASE WHEN n.Ma = 'T' THEN 1 ELSE 0 END) AS ChoMay,
                                          SUM(CASE WHEN n.Muon > 0 THEN 1 ELSE 0 END) AS Muon, SUM(n.Muon) AS PhutMuon,
                                          SUM(CASE WHEN n.VeSom > 0 THEN 1 ELSE 0 END) AS VeSom, SUM(n.VeSom) AS PhutVeSom,
                                          SUM(CASE WHEN n.ThieuRa = 1 THEN 1 ELSE 0 END) AS ThieuRa,
                                          SUM(CASE WHEN n.HeSo > 0 AND n.Ma <> 'P' AND (n.TrangThai = 'WFH' OR n.Noi IN ('WFH', 'CT', 'HT')) THEN 1 ELSE 0 END) AS NgoaiVP,
                                          SUM(CASE WHEN n.Noi = 'DA' THEN 1 ELSE 0 END) AS DuAn,
                                          SUM(CASE WHEN n.Ma = 'B' THEN 1 ELSE 0 END) AS LamNgayNghi,
                                          SUM(CASE WHEN n.Muon > 0 AND n.CoGT = 0 THEN 1 ELSE 0 END) AS ChuaGiaiTrinh, SUM(CAST(n.DonCho AS INT)) AS DonCho,
                                          (SELECT SUM(o.GioOT) FROM @OtTh o WHERE o.TkId = p.TkId) AS OtKhai,
                                          (SELECT COUNT(*) FROM @OtTh o WHERE o.TkId = p.TkId AND o.Lech IS NOT NULL) AS OtLech,
                                          (SELECT STRING_AGG(ISNULL(m.Ma, '.'), '') WITHIN GROUP (ORDER BY l2.Ngay) FROM @Lich l2 LEFT JOIN @Nn m ON m.Ngay = l2.Ngay AND m.TkId = p.TkId) AS Ma
                                   FROM (SELECT TkId, MAX(HoTen) AS HoTen, MAX(PhongBan) AS PhongBan FROM @Nn GROUP BY TkId) p
                                   JOIN @Nn n ON n.TkId = p.TkId
                                   GROUP BY p.TkId, p.HoTen, p.PhongBan
                                   ORDER BY SUM(CASE WHEN n.Ma = 'C' THEN 1 ELSE 0 END) DESC, p.PhongBan, p.HoTen FOR JSON PATH), N'[]')) AS Nguoi
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ctytd-tongquan: «Theo dõi hôm nay» ---------- */
    IF @iLenh IN ('ctytd-tongquan', 'ctytd-congkhai', 'ctytd-nhactudong', 'ctytd-chotngay')
    BEGIN
        /* Đợt 2 (10/12): ctytd-congkhai = bảng CÔNG KHAI cho mọi nhân viên có tài khoản (chủ dự án «công khai cho mọi nhân viên công ty») — cả công ty,
           chỉ trạng thái / giờ vào ra / nơi, KHÔNG khoảng cách, ảnh, sai lệch; ctytd-nhactudong = job nhắc tự động (chỉ «he-thong:nhac»). Cả hai đọc
           hn-tongquan với phạm vi toàn công ty (tài khoản ceo — chỉ đọc). */
        DECLARE @TkToi UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @iLenh IN ('ctytd-nhactudong', 'ctytd-chotngay') AND @u <> N'he-thong:nhac' THROW 51810, N'Lệnh dành cho hệ thống.', 1;
        IF @iLenh = 'ctytd-congkhai' AND @TkToi IS NULL THROW 51811, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @uXem NVARCHAR(100) = CASE WHEN @iLenh = 'ctytd-tongquan' THEN @u
                                           ELSE ISNULL((SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE LOWER(UserName) = N'ceo' AND ISNULL(IsDeleted, 0) = 0), @u) END;
        DECLARE @Ngay DATE = CASE WHEN @iLenh = 'ctytd-nhactudong' THEN @HomNay ELSE ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay) END;
        IF @Ngay > @HomNay SET @Ngay = @HomNay;
        DECLARE @R TABLE (Json NVARCHAR(MAX));
        DECLARE @jg NVARCHAR(MAX) = (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT @R EXEC dbo.sp_CL_CHAMNHANH @iLenh = 'hn-tongquan', @iJson = @jg, @iNguoi = @uXem;   -- cùng phạm vi + trạng thái màn «Hôm nay»
        DECLARE @G NVARCHAR(MAX) = (SELECT TOP 1 Json FROM @R);
        IF @G IS NULL OR ISJSON(@G) = 0 THROW 51803, N'Không đọc được dữ liệu chấm công hôm nay.', 1;

        -- ca (đang dùng), ca mặc định = ca bắt đầu sớm nhất (như hn-tongquan)
        DECLARE @Ca TABLE (Id UNIQUEIDENTIFIER, Ten NVARCHAR(200), KyHieu NVARCHAR(20), Bd TIME, Kt TIME);
        INSERT @Ca SELECT Id, TenCa, KyHieu, ThoiGianBatDau, ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL AND ThoiGianKetThuc IS NOT NULL;
        DECLARE @CaMd UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM @Ca ORDER BY Bd);
        DECLARE @Bay TIME = CAST(GETDATE() AS TIME);

        DECLARE @Ds TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, TrangThai VARCHAR(10), GioVaoS VARCHAR(5), GioRaS VARCHAR(5), MuonHn INT, HienTruong NVARCHAR(200),
                           CcId UNIQUEIDENTIFIER, GhiChu NVARCHAR(2000), LatV DECIMAL(12, 8), LonV DECIMAL(12, 8), LatR DECIMAL(12, 8), LonR DECIMAL(12, 8), TaiHt BIT,
                           Noi VARCHAR(5), CaId UNIQUEIDENTIFIER, Muon INT, VeSom INT, ThieuRa BIT, KcV INT, KcR INT, BkV INT, NgoaiBk BIT, KhongAnh BIT, MayAnh BIT, GioLa BIT,
                           NsId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), PhongBan NVARCHAR(300), DuAn NVARCHAR(200), DaNhac BIT);
        INSERT @Ds (TkId, TrangThai, GioVaoS, GioRaS, MuonHn, HienTruong, NsId, HoTen, PhongBan, DaNhac)
        SELECT TkId, TrangThai, GioVao, GioRa, ISNULL(Muon, 0), HienTruong, NsId, HoTen, PhongBan, ISNULL(DaNhac, 0)
        FROM OPENJSON(@G, '$.Ds') WITH (TkId UNIQUEIDENTIFIER, TrangThai VARCHAR(10), GioVao VARCHAR(5), GioRa VARCHAR(5), Muon INT, HienTruong NVARCHAR(200),
                                        NsId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), PhongBan NVARCHAR(300), DaNhac BIT);

        /* 15/12/2026 DDHN-TP-1512 (chủ dự án «hiển thị điểm danh cả trưởng phòng»): trưởng phòng / người quản lý trực tiếp có hồ sơ không bắt buộc chấm công (IsChamCong = 0)
           cũng có tên ở màn «Hôm nay» + bảng công khai. CHỈ hai lệnh hiển thị: ctytd-chotngay (CC_CONGTY_NGAY → điểm, lương) và ctytd-nhactudong (nhắc) KHÔNG có họ.
           Phạm vi như hn-tongquan: xem toàn công ty, hoặc chỉ cấp dưới của người xem. Không tính muộn / về sớm / thiếu ra. */
        DECLARE @TpKb TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, UserName NVARCHAR(100), QuanLy NVARCHAR(100), NghiId UNIQUEIDENTIFIER, WfhId UNIQUEIDENTIFIER);
        IF @iLenh IN ('ctytd-tongquan', 'ctytd-congkhai')
        BEGIN
            DECLARE @TpTat BIT = CASE WHEN @iLenh = 'ctytd-congkhai' THEN 1 ELSE ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@G, '$.TatCa')), 0) END;
            INSERT @TpKb (TkId, UserName, QuanLy, NghiId, WfhId)
            SELECT a.Id, a.UserName, (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN q WHERE q.Id = a.NguoiQuanLyId),
                   (SELECT TOP 1 n.Id FROM dbo.NS_NGHIPHEP n WHERE n.UserId = a.Id AND ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (1, 2)
                      AND CAST(n.TuNgay AS DATE) <= @Ngay AND CAST(ISNULL(n.DenNgay, n.TuNgay) AS DATE) >= @Ngay ORDER BY n.TrangThaiDuyetId DESC),
                   (SELECT TOP 1 w.Id FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = a.Id AND ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId = 2 AND CAST(w.ThoiGian AS DATE) = @Ngay)
            FROM dbo.TAIKHOAN a
            JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
            CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @Ngay, @Ngay) lk
            WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin') AND lk.CoLam = 1
              AND (dbo.fn_HR_LaLanhDao(t.ChucVuId) = 1
                   OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN nv WHERE nv.NguoiQuanLyId = a.Id AND nv.Id <> a.Id AND ISNULL(nv.IsDeleted, 0) = 0 AND ISNULL(nv.IsActived, 1) = 1))
              AND NOT EXISTS (SELECT 1 FROM @Ds d0 WHERE d0.TkId = a.Id)
              AND a.Id NOT IN (SELECT TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds())
              AND (@TpTat = 1 OR dbo.fn_HR_LaQuanLyCua(@u, a.Id) = 1);
            INSERT @Ds (TkId, TrangThai, GioVaoS, GioRaS, MuonHn, HienTruong, NsId, HoTen, PhongBan, DaNhac)
            SELECT p.TkId,
                   CASE WHEN c.GioVao IS NOT NULL THEN CASE WHEN c.GioRa IS NULL THEN 'VAO' ELSE 'DU' END
                        WHEN (SELECT n.TrangThaiDuyetId FROM dbo.NS_NGHIPHEP n WHERE n.Id = p.NghiId) = 2 THEN 'NGHI' WHEN p.WfhId IS NOT NULL THEN 'WFH'
                        WHEN p.NghiId IS NOT NULL THEN 'XINNGHI' ELSE 'CHUA' END,
                   CONVERT(VARCHAR(5), c.GioVao, 108), CONVERT(VARCHAR(5), c.GioRa, 108), 0,
                   CASE WHEN c.GhiChu LIKE N'%hiện trường%' OR c.GhiChu LIKE N'%Quét mã dự án%' OR c.GhiChu LIKE N'Dự án %' THEN LEFT(c.GhiChu, 200)
                        WHEN c.IsChamCongTaiHienTruong = 1 THEN N'tại hiện trường' END,
                   t.Id, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), p.UserName),
                   (SELECT TOP 1 b.TenGoi FROM dbo.DM_PHONGBAN b WHERE b.Id = ISNULL(t.PhongBanId, a.PhongBanId)), 0
            FROM @TpKb p JOIN dbo.TAIKHOAN a ON a.Id = p.TkId JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
            OUTER APPLY (SELECT TOP 1 x.GioVao, x.GioRa, x.GhiChu, x.IsChamCongTaiHienTruong FROM dbo.CHAMCONG x
                         WHERE x.NhanVienId = p.TkId AND CAST(x.NgayThang AS DATE) = @Ngay AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY x.GioVao) c;
        END

        UPDATE d SET CcId = c.Id, GhiChu = c.GhiChu, LatV = c.LAT, LonV = c.LON, LatR = c.LAT_RA, LonR = c.LON_RA, TaiHt = ISNULL(c.IsChamCongTaiHienTruong, 0)
        FROM @Ds d CROSS APPLY (SELECT TOP 1 x.Id, x.GhiChu, x.LAT, x.LON, x.LAT_RA, x.LON_RA, x.IsChamCongTaiHienTruong FROM dbo.CHAMCONG x
                                WHERE x.NhanVienId = d.TkId AND CAST(x.NgayThang AS DATE) = @Ngay AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY x.GioVao) c;

        -- Đợt 2 (chủ dự án 10/12): ngày nhân viên CÓ CHẤM CÔNG DỰ ÁN (quét mã dự án · điểm danh có mặt / muộn / nửa ngày · bảng công dự án)
        -- = có chấm công công ty: chưa chấm ở công ty → tính «đã chấm» (nơi DA, không muộn / thiếu ra — giờ giấc do dự án quản lý)
        UPDATE d SET DuAn = x.Ma
        FROM @Ds d CROSS APPLY (SELECT TOP 1 ISNULL(NULLIF(da.MaDuAn, N''), da.TenDuAn) AS Ma
                                FROM (SELECT l.DuAnId, 1 AS Uu FROM dbo.CL_CHAMNHANH_LOG l WHERE l.NhanSuId = d.NsId AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')
                                      UNION ALL SELECT dd.DuAnId, 2 FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.NhanSuId = d.NsId AND dd.Ngay = @Ngay AND dd.TrangThai IN ('CM', 'M', 'NN')
                                      UNION ALL SELECT k.DuAnId, 3 FROM dbo.CHAMCONGNHANSUCHINHLY k WHERE k.NhanSuId = d.NsId AND CAST(k.NgayChamCong AS DATE) = @Ngay AND ISNULL(k.IsDeleted, 0) = 0) s
                                JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = s.DuAnId ORDER BY s.Uu) x
        WHERE d.NsId IS NOT NULL AND d.CcId IS NULL;
        UPDATE @Ds SET TrangThai = 'DU' WHERE DuAn IS NOT NULL AND TrangThai IN ('CHUA', 'VAO');

        -- Máy chấm công TỰ ĐẨY từng lượt vào hệ thống lúc chấm (api LienThongMayChamCong/check-in → sp_LienThongMayChamCong_CheckInOut, dòng không toạ độ;
        -- phần mềm KHÔNG có chức năng kéo dữ liệu từ máy). Hôm đó máy chưa gửi lượt nào (máy / kết nối ngừng) → người hay chấm bằng máy (dòng máy trong 14 ngày)
        -- là «CHOMAY» (chờ dữ liệu máy), KHÔNG tính chưa chấm, không nhắc / không hiện đỏ trên bảng công khai; máy gửi bù (có giờ chấm gốc) là tự đúng lại.
        DECLARE @DaNhapMay BIT = CASE WHEN (SELECT COUNT(*) FROM dbo.CHAMCONG x WHERE CAST(x.NgayThang AS DATE) = @Ngay AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL
                                              AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0 AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Bổ sung công%' AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Sửa giờ%') >= 3 THEN 1 ELSE 0 END;
        DECLARE @MayCuoi DATETIME = (SELECT MAX(CASE WHEN x.GioRa > x.GioVao THEN x.GioRa ELSE x.GioVao END) FROM dbo.CHAMCONG x
                                     WHERE x.NgayThang >= DATEADD(DAY, -14, @Ngay) AND x.NgayThang < DATEADD(DAY, 1, @Ngay) AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL
                                       AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0 AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Bổ sung công%' AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Sửa giờ%');
        IF @DaNhapMay = 0
            UPDATE d SET TrangThai = 'CHOMAY' FROM @Ds d
            WHERE d.TrangThai = 'CHUA' AND EXISTS (SELECT 1 FROM dbo.CHAMCONG x WHERE x.NhanVienId = d.TkId AND x.NgayThang >= DATEADD(DAY, -14, @Ngay) AND x.NgayThang < @Ngay
                                                      AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0);

        -- Đợt 3 (10/12): ngày NGHỈ THEO LỊCH (chính sách ngày công mặc định HR_DM_CHINHSACH_NGAYCONG — hiện «Nghỉ Thứ 7 và Chủ nhật» — + ngày lễ HR_DM_NGAYNGHI_LE)
        -- → không ai «chưa chấm» / «chờ máy», không nhắc; ai vẫn chấm thì là làm ngày nghỉ.
        DECLARE @HeSoNgay DECIMAL(4, 2), @TenNgayNghi NVARCHAR(200);
        SELECT @HeSoNgay = HeSo, @TenNgayNghi = TenNghi FROM dbo.fn_CC_CongTy_LichNgay(@Ngay);
        IF @HeSoNgay = 0 UPDATE @Ds SET TrangThai = 'NGAYNGHI' WHERE TrangThai IN ('CHUA', 'CHOMAY');

        -- DDHN-TP-1512: ngày đã qua không có dữ liệu → không đưa người không bắt buộc chấm vào (tránh ghi «Vắng chưa giải trình»)
        IF @Ngay < @HomNay DELETE d FROM @Ds d JOIN @TpKb p ON p.TkId = d.TkId WHERE d.TrangThai = 'CHUA';
        -- nơi chấm
        UPDATE @Ds SET Noi = CASE WHEN DuAn IS NOT NULL THEN 'DA'
                                  WHEN GioVaoS IS NULL THEN NULL
                                  WHEN GhiChu LIKE N'%làm từ xa%' OR TrangThai = 'WFH' THEN 'WFH'
                                  WHEN GhiChu LIKE N'%công tác%' THEN 'CT'
                                  WHEN HienTruong IS NOT NULL OR GhiChu LIKE N'%hiện trường%' THEN 'HT'
                                  WHEN CcId IS NOT NULL AND LatV IS NULL AND ISNULL(TaiHt, 0) = 0 THEN 'MAY'
                                  ELSE 'CTY' END;

        -- ca theo giờ vào thực tế: ca bắt đầu MUỘN NHẤT mà giờ bắt đầu ≤ giờ vào + 60 phút (10:50 → ca hành chính, muộn; 12:30 → ca chiều);
        -- không ca nào → ca mặc định; chưa vào → ca mặc định
        UPDATE d SET CaId = COALESCE(gan.CaId, k.Id, @CaMd)   -- Đợt 7: ca gán theo người (ctytd-ca-gan) thắng ca đoán theo giờ vào
        FROM @Ds d OUTER APPLY (SELECT TOP 1 g.CaId FROM dbo.fn_CC_CaNguoi(d.TkId, @Ngay) g WHERE g.CaId IN (SELECT Id FROM @Ca)) gan
        OUTER APPLY (SELECT TOP 1 c.Id FROM @Ca c WHERE d.GioVaoS IS NOT NULL AND c.Bd <= DATEADD(MINUTE, 60, TRY_CONVERT(TIME, d.GioVaoS))
                                  AND TRY_CONVERT(TIME, d.GioVaoS) < '23:00'
                                ORDER BY c.Bd DESC) k;

        UPDATE d SET
            Muon = CASE WHEN d.GioVaoS IS NULL OR d.Noi IN ('CT', 'WFH', 'DA') THEN 0
                        WHEN d.MuonHn = 0 AND c.Id = @CaMd THEN 0                       -- hn-tongquan đã miễn (ngày đi / về công tác…)
                        WHEN DATEDIFF(MINUTE, c.Bd, TRY_CONVERT(TIME, d.GioVaoS)) > @GraceMuon THEN DATEDIFF(MINUTE, c.Bd, TRY_CONVERT(TIME, d.GioVaoS)) ELSE 0 END,
            VeSom = CASE WHEN d.GioRaS IS NULL OR d.Noi IN ('CT', 'DA') OR c.Kt IS NULL THEN 0
                         WHEN DATEDIFF(MINUTE, TRY_CONVERT(TIME, d.GioRaS), c.Kt) > @GraceMuon AND (TRY_CONVERT(TIME, d.GioRaS) > TRY_CONVERT(TIME, d.GioVaoS) OR c.Kt < c.Bd) THEN DATEDIFF(MINUTE, TRY_CONVERT(TIME, d.GioRaS), c.Kt) ELSE 0 END,
            ThieuRa = CASE WHEN d.GioVaoS IS NOT NULL AND d.GioRaS IS NULL AND ISNULL(d.Noi, '') <> 'DA' AND (CASE WHEN c.Kt < c.Bd   -- Đợt 9: ca qua đêm — giờ ra thuộc sáng hôm sau
                                                                                       THEN CASE WHEN @Ngay < DATEADD(DAY, -1, @HomNay) OR (@Ngay = DATEADD(DAY, -1, @HomNay) AND @Bay > DATEADD(MINUTE, 60, c.Kt)) THEN 1 ELSE 0 END
                                                                                       WHEN @Ngay < @HomNay OR @Bay > DATEADD(MINUTE, 60, c.Kt) THEN 1 ELSE 0 END) = 1 THEN 1 ELSE 0 END,
            GioLa = CASE WHEN d.GioVaoS IS NOT NULL AND (TRY_CONVERT(TIME, d.GioVaoS) < '05:00' OR (TRY_CONVERT(TIME, d.GioVaoS) > '21:00' AND c.Bd < '17:00')) THEN 1 ELSE 0 END
        FROM @Ds d JOIN @Ca c ON c.Id = d.CaId;

        UPDATE d SET Muon = 0, VeSom = 0, ThieuRa = 0, GioLa = 0 FROM @Ds d JOIN @TpKb p ON p.TkId = d.TkId;   -- DDHN-TP-1512
        -- khoảng cách tới điểm công ty gần nhất (chỉ lượt chấm tại công ty bằng điện thoại)
        UPDATE d SET KcV = v.Kc, BkV = v.Bk
        FROM @Ds d CROSS APPLY (SELECT TOP 1 CAST(ROUND(geography::Point(d.LatV, d.LonV, 4326).STDistance(geography::Point(p.LAT, p.LON, 4326)), 0) AS INT) AS Kc, ISNULL(p.BanKinhM, 200) AS Bk
                                FROM dbo.HT_VITRI_MACDINH p WHERE p.Loai = 'CONGTY' AND p.LAT IS NOT NULL AND p.LON IS NOT NULL
                                ORDER BY geography::Point(d.LatV, d.LonV, 4326).STDistance(geography::Point(p.LAT, p.LON, 4326))) v
        WHERE d.Noi = 'CTY' AND d.LatV IS NOT NULL AND d.LatV BETWEEN -90 AND 90 AND d.LonV BETWEEN -180 AND 180;
        UPDATE d SET KcR = v.Kc
        FROM @Ds d CROSS APPLY (SELECT TOP 1 CAST(ROUND(geography::Point(d.LatR, d.LonR, 4326).STDistance(geography::Point(p.LAT, p.LON, 4326)), 0) AS INT) AS Kc
                                FROM dbo.HT_VITRI_MACDINH p WHERE p.Loai = 'CONGTY' AND p.LAT IS NOT NULL AND p.LON IS NOT NULL
                                ORDER BY geography::Point(d.LatR, d.LonR, 4326).STDistance(geography::Point(p.LAT, p.LON, 4326))) v
        WHERE d.Noi = 'CTY' AND d.LatR IS NOT NULL AND d.LatR BETWEEN -90 AND 90 AND d.LonR BETWEEN -180 AND 180;

        UPDATE d SET
            NgoaiBk = CASE WHEN d.KcV > d.BkV + ISNULL(sv.Acc, 0) OR d.KcR > d.BkV + ISNULL(sr.Acc, 0) THEN 1 ELSE 0 END,
            KhongAnh = CASE WHEN d.CcId IS NOT NULL AND d.LatV IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONG_DINHKEM a WHERE a.ChamCongId = d.CcId) THEN 1 ELSE 0 END,
            MayAnh = CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUKIEN s WHERE s.TaiKhoanId = d.TkId AND s.Ngay = @Ngay AND s.MayAnh = 1) THEN 1 ELSE 0 END
        FROM @Ds d
        OUTER APPLY (SELECT MAX(CASE WHEN s.DoChinhXacM < 100 THEN s.DoChinhXacM END) AS Acc FROM dbo.CC_CONGTY_SUKIEN s WHERE s.TaiKhoanId = d.TkId AND s.Ngay = @Ngay AND s.Loai = 'VAO') sv
        OUTER APPLY (SELECT MAX(CASE WHEN s.DoChinhXacM < 100 THEN s.DoChinhXacM END) AS Acc FROM dbo.CC_CONGTY_SUKIEN s WHERE s.TaiKhoanId = d.TkId AND s.Ngay = @Ngay AND s.Loai = 'RA') sr;

        DECLARE @BoSung INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@G, '$.SoBoSungCho')), 0);
        DECLARE @CaMdBd TIME = (SELECT Bd FROM @Ca WHERE Id = @CaMd), @CaMdKt TIME = (SELECT Kt FROM @Ca WHERE Id = @CaMd);

        /* 14/12 Đợt 3 ĐIỂM DANH THEO VAI TRÒ — QUẢN LÝ THEO NGOẠI LỆ: mỗi người đếm trong @MlNgay ngày gần nhất (kết quả ngày đã chốt CC_CONGTY_NGAY + hôm nay)
           · SoMuon = số ngày đi muộn chưa có giải trình được duyệt · SoVang = số ngày «chưa chấm» chưa có đơn bổ sung (chờ / đã duyệt) và không có dòng chấm công.
           CanhBao: 'vang' (đỏ) khi SoVang ≥ VangLapSoLan (mặc định 1) · 'muon' (vàng) khi SoMuon ≥ MuonLapSoLan (mặc định 3). Ngưỡng ở Cấu hình chung
           CC_NHAC_TUDONG {MuonLapSoLan, MuonLapSoNgay (7–90, mặc định 30), VangLapSoLan}. Chỉ đọc, không đổi trạng thái / số liệu công. */
        DECLARE @CfMl NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'CC_NHAC_TUDONG');
        DECLARE @MlLan INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@CfMl, '$.MuonLapSoLan')), 3), @MlNgay INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@CfMl, '$.MuonLapSoNgay')), 30),
                @VgLan INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@CfMl, '$.VangLapSoLan')), 1);
        IF @MlLan < 1 SET @MlLan = 3;
        IF @MlNgay NOT BETWEEN 7 AND 90 SET @MlNgay = 30;
        IF @VgLan < 1 SET @VgLan = 1;
        DECLARE @Lap TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, SoMuon INT, SoVang INT, CanhBao VARCHAR(5), KietSuc INT, KietSucNd NVARCHAR(300));   -- WF-E-1412: + làm việc quá sức
        IF @iLenh IN ('ctytd-tongquan', 'ctytd-congkhai')
        BEGIN
            DECLARE @MlTu DATE = DATEADD(DAY, -@MlNgay, @Ngay);
            INSERT @Lap (TkId, SoMuon, SoVang)
            SELECT d.TkId,
                   ISNULL(m.N, 0) + CASE WHEN d.Muon > 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = d.TkId AND b.Ngay = @Ngay AND b.Loai = 'GIAITRINH' AND b.TrangThai = 1) THEN 1 ELSE 0 END,
                   CASE WHEN ISNULL(co.N, 0) > 0 THEN ISNULL(v.N, 0) ELSE 0 END   -- người không chấm công công ty ngày nào trong kỳ (làm dự án / chưa dùng) → không tính vắng lặp
            FROM @Ds d
            OUTER APPLY (SELECT COUNT(*) AS N FROM dbo.CC_CONGTY_NGAY n WHERE n.TaiKhoanId = d.TkId AND n.Ngay >= @MlTu AND n.Ngay < @Ngay AND n.TrangThai IN ('VAO', 'DU')) co
            OUTER APPLY (SELECT COUNT(*) AS N FROM dbo.CC_CONGTY_NGAY n WHERE n.TaiKhoanId = d.TkId AND n.Ngay >= @MlTu AND n.Ngay < @Ngay AND n.Muon > 0
                           AND NOT EXISTS (SELECT 1 FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = n.TaiKhoanId AND b.Ngay = n.Ngay AND b.Loai = 'GIAITRINH' AND b.TrangThai = 1)) m
            OUTER APPLY (SELECT COUNT(*) AS N FROM dbo.CC_CONGTY_NGAY n WHERE n.TaiKhoanId = d.TkId AND n.Ngay >= @MlTu AND n.Ngay < @Ngay AND n.TrangThai = 'CHUA'
                           AND NOT EXISTS (SELECT 1 FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = n.TaiKhoanId AND b.Ngay = n.Ngay AND b.TrangThai IN (0, 1))
                           AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONG c WHERE c.NhanVienId = n.TaiKhoanId AND CAST(c.NgayThang AS DATE) = n.Ngay AND ISNULL(c.IsDeleted, 0) = 0)) v;
            DELETE l FROM @Lap l JOIN dbo.fn_CC_MienDiemDanh_Ds() m ON m.TaiKhoanId = l.TkId;   -- miễn điểm danh (CC_MIEN_DIEMDANH) không cảnh báo
            UPDATE @Lap SET CanhBao = CASE WHEN SoVang >= @VgLan THEN 'vang' WHEN SoMuon >= @MlLan THEN 'muon' END;
            -- WF-E-1412: dấu hiệu làm việc quá sức (fn_CC_KietSuc: tăng ca / ra muộn / làm khuya ≥ N ngày trong M ngày) — chỉ người quản lý / nhân sự thấy, không trừ điểm
            DECLARE @Ks TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, SoNgay INT, MoTa NVARCHAR(300)); INSERT @Ks SELECT TkId, SoNgay, MoTa FROM dbo.fn_CC_KietSuc(@Ngay);
            UPDATE l SET KietSuc = ks.SoNgay, KietSucNd = ks.MoTa FROM @Lap l JOIN @Ks ks ON ks.TkId = l.TkId;
            INSERT @Lap (TkId, SoMuon, SoVang, KietSuc, KietSucNd) SELECT ks.TkId, 0, 0, ks.SoNgay, ks.MoTa FROM @Ks ks JOIN @Ds d ON d.TkId = ks.TkId WHERE NOT EXISTS (SELECT 1 FROM @Lap x WHERE x.TkId = ks.TkId);
        END

        /* ---------- ctytd-congkhai: bảng công khai (mọi nhân viên) ---------- */
        IF @iLenh = 'ctytd-congkhai'
        BEGIN
            /* 14/12 XEMGIO-1412: giờ vào / ra, muộn, về sớm, thiếu ra của người khác chỉ hiện cho người được xem (dbo.fn_CC_XemGio_TatCa / fn_CC_XemGio_Ds:
               chính mình · ceo · Quản lý chấm công Sửa/Duyệt · Lương Xem · quản lý trực tiếp nhiều cấp · chủ trì / quản lý chấm công dự án có người đó);
               người khác chỉ thấy trạng thái chung. */
            DECLARE @CkXgTat BIT = dbo.fn_CC_XemGio_TatCa(@u);
            DECLARE @CkXg TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY);
            IF @CkXgTat = 0 INSERT @CkXg (TkId) SELECT DISTINCT TkId FROM dbo.fn_CC_XemGio_Ds(@u) WHERE TkId IS NOT NULL;
            SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, @CkXgTat AS XemGioTatCa, ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@G, '$.ChuNhat')), 0) AS ChuNhat, @HeSoNgay AS HeSoNgay, @TenNgayNghi AS TenNgayNghi,
                    CONVERT(VARCHAR(5), @CaMdBd, 108) AS CaBd, CONVERT(VARCHAR(5), @CaMdKt, 108) AS CaKt, @GraceMuon AS Grace,
                    CASE WHEN @Ngay = @HomNay AND @HeSoNgay > 0 AND CAST(GETDATE() AS TIME) >= DATEADD(MINUTE, @GraceMuon, ISNULL(@CaMdBd, '08:00')) THEN 1 ELSE 0 END AS QuaGioVao, @DaNhapMay AS DaNhapMay, CONVERT(VARCHAR(16), @MayCuoi, 120) AS MayCuoi,
                    JSON_QUERY((SELECT TrangThai, GioVaoS AS GioVao, GioRaS AS GioRa, Muon, ThieuRa, CASE WHEN Noi = 'MAY' THEN 'CTY' ELSE Noi END AS Noi, DuAn
                                FROM @Ds WHERE TkId = @TkToi AND TkId NOT IN (SELECT TkId FROM @TpKb) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Toi,
                    JSON_QUERY((SELECT COUNT(*) AS Tong,
                                       SUM(CASE WHEN TrangThai IN ('VAO', 'DU') THEN 1 ELSE 0 END) AS DaCham,
                                       SUM(CASE WHEN TrangThai = 'CHUA' THEN 1 ELSE 0 END) AS ChuaCham,
                                       SUM(CASE WHEN TrangThai = 'CHOMAY' THEN 1 ELSE 0 END) AS ChoMay,
                                       SUM(CASE WHEN Muon > 0 THEN 1 ELSE 0 END) AS DiMuon,
                                       SUM(CASE WHEN TrangThai IN ('NGHI', 'XINNGHI') THEN 1 ELSE 0 END) AS Nghi,
                                       SUM(CASE WHEN TrangThai = 'WFH' OR Noi IN ('WFH', 'CT', 'HT', 'DA') THEN 1 ELSE 0 END) AS NgoaiVP,
                                       SUM(CASE WHEN ThieuRa = 1 THEN 1 ELSE 0 END) AS ThieuRa,
                                       SUM(CASE WHEN TrangThai = 'NGHI' OR TrangThai = 'NGAYNGHI' THEN 1 ELSE 0 END) AS NghiPhep,
                                       SUM(CASE WHEN TrangThai = 'XINNGHI' THEN 1 ELSE 0 END) AS XinNghi,
                                       SUM(CASE WHEN TrangThai IN ('VAO', 'DU') AND ISNULL(Noi, '') NOT IN ('WFH', 'CT') THEN 1 ELSE 0 END) AS CoMat,
                                       SUM(CASE WHEN TrangThai = 'WFH' OR Noi IN ('WFH', 'CT') THEN 1 ELSE 0 END) AS WfhCt
                                FROM @Ds FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS The,
                    @MlLan AS MuonLapSoLan, @MlNgay AS MuonLapSoNgay,
                    JSON_QUERY(ISNULL((SELECT d.HoTen, ISNULL(d.PhongBan, N'Chưa có phòng ban') AS PhongBan, d.TrangThai,
                                              CASE WHEN x.Xg = 1 THEN d.GioVaoS END AS GioVao, CASE WHEN x.Xg = 1 THEN d.GioRaS END AS GioRa,
                                              CASE WHEN x.Xg = 1 THEN d.Muon END AS Muon, CASE WHEN x.Xg = 1 THEN d.VeSom END AS VeSom, CASE WHEN x.Xg = 1 THEN d.ThieuRa END AS ThieuRa,
                                              CASE WHEN d.Noi = 'MAY' THEN 'CTY' ELSE d.Noi END AS Noi, d.DuAn,
                                              CASE WHEN d.TkId = @TkToi THEN 1 ELSE 0 END AS LaToi, x.Xg AS XemGio,
                                              CASE WHEN x.Xg = 1 THEN l.SoMuon END AS SoMuon, CASE WHEN x.Xg = 1 THEN l.SoVang END AS SoVang, CASE WHEN x.Xg = 1 THEN l.CanhBao END AS CanhBao,
                                              CASE WHEN x.Xg = 1 AND d.TkId <> @TkToi THEN l.KietSuc END AS KietSuc, CASE WHEN x.Xg = 1 AND d.TkId <> @TkToi THEN l.KietSucNd END AS KietSucNd   -- WF-E-1412
                                       FROM @Ds d LEFT JOIN @Lap l ON l.TkId = d.TkId
                                       CROSS APPLY (SELECT CAST(CASE WHEN @CkXgTat = 1 OR d.TkId = @TkToi OR EXISTS (SELECT 1 FROM @CkXg g WHERE g.TkId = d.TkId) THEN 1 ELSE 0 END AS BIT) AS Xg) x
                                       ORDER BY CASE d.TrangThai WHEN 'CHUA' THEN 0 ELSE 1 END, d.PhongBan, d.HoTen FOR JSON PATH), N'[]')) AS Ds
                   FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        /* ---------- Đợt 3: ctytd-chotngay (nội bộ, «he-thong:nhac») — lưu kết quả MỘT NGÀY (toàn công ty, cùng quy tắc màn «Hôm nay») vào CC_CONGTY_NGAY
           để tổng hợp theo kỳ nhanh. Không trả bảng kết quả (được gọi lồng bằng EXEC). */
        IF @iLenh = 'ctytd-chotngay'
        BEGIN
            UPDATE d SET Muon = 0, VeSom = 0 FROM @Ds d   -- Đợt 5: giải trình đi muộn / về sớm đã duyệt
            WHERE EXISTS (SELECT 1 FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = d.TkId AND b.Ngay = @Ngay AND b.Loai = 'GIAITRINH' AND b.TrangThai = 1);
            BEGIN TRAN;
            DELETE dbo.CC_CONGTY_NGAY WHERE Ngay = @Ngay;
            INSERT dbo.CC_CONGTY_NGAY (Ngay, TaiKhoanId, NsId, HoTen, PhongBan, TrangThai, GioVao, GioRa, Muon, VeSom, ThieuRa, Noi, DuAn, HeSoNgay, NgayTinh)
            SELECT @Ngay, TkId, NsId, HoTen, ISNULL(PhongBan, N'Chưa có phòng ban'), TrangThai, GioVaoS, GioRaS, ISNULL(Muon, 0), ISNULL(VeSom, 0), ISNULL(ThieuRa, 0), Noi, DuAn,
                   @HeSoNgay, GETDATE()
            FROM @Ds;
            COMMIT;
            RETURN;
        END

        /* ---------- ctytd-nhactudong: job 30 phút (NhacVanHanh) — CẢNH BÁO ai chưa chấm / quên giờ ra, mỗi người tối đa 1 lần / loại / ngày ----------
           Chưa chấm: từ giờ vào ca mặc định + 30 phút đến hết ca, trừ Chủ nhật, nghỉ phép / làm từ xa / công tác / đã chấm dự án (đã loại ở trên).
           Khoá «NHACCC|ngày» trùng khoá nút «Nhắc» của quản lý (hn-nhac) → không nhắc trùng. Quên giờ ra: sau hết ca + 60 phút, trước 23:00, khoá «NHACRA|ngày». */
        IF @iLenh = 'ctytd-nhactudong'
        BEGIN
            DECLARE @SoNhac INT = 0, @SoRa INT = 0, @KhoaCc NVARCHAR(40) = N'NHACCC|' + CONVERT(VARCHAR(10), @Ngay, 23), @KhoaRa NVARCHAR(40) = N'NHACRA|' + CONVERT(VARCHAR(10), @Ngay, 23);
            DECLARE @CfN NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'CC_NHAC_TUDONG');   -- bật / tắt từng loại nhắc
            DECLARE @PhutNhac INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@CfN, '$.PhutNhacVao')), 15);   -- WF-B-1412: nhắc chưa chấm sau N phút từ giờ vào ca (5–120, mặc định 15; job 5 phút)
            IF @PhutNhac NOT BETWEEN 5 AND 120 SET @PhutNhac = 15;
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@G, '$.ChuNhat')), 0) = 0 AND @HeSoNgay > 0   -- Đợt 3: cả Thứ 7 / ngày lễ theo lịch
            BEGIN
                IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@CfN, '$.BatChuaCham')), 1) = 1 AND @Bay >= DATEADD(MINUTE, @PhutNhac, ISNULL(@CaMdBd, '08:00')) AND @Bay < ISNULL(@CaMdKt, '17:15')
                BEGIN
                    DECLARE @NdCc NVARCHAR(MAX) = (SELECT Nd = N'Bạn chưa chấm công hôm nay (ca bắt đầu ' + CONVERT(VARCHAR(5), ISNULL(@CaMdBd, '08:00'), 108)
                                                             + N'). Mở «Chấm công tại hiện trường» trên điện thoại để chấm (công ty, làm từ xa, công tác hoặc dự án). Nghỉ / làm ca khác thì gửi đơn để không bị tính thiếu công.',
                                                          Kieu = 'MOTLAN', Khoa = @KhoaCc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.TkId, 'NHAC', N'Chưa chấm công hôm nay', @NdCc, N'/ChamCongTaiHienTruong/Index', 'warn', 0, 0, GETDATE(), 'he-thong:nhac', GETDATE()
                    FROM @Ds d WHERE d.TrangThai = 'CHUA'
                      AND NOT EXISTS (SELECT 1 FROM @Ca c WHERE c.Id = d.CaId AND c.Bd > DATEADD(MINUTE, -@PhutNhac, @Bay))   -- Đợt 7: ca của người này chưa bắt đầu đủ 30 phút
                      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = d.TkId AND x.LoaiNhac = 'NHAC' AND x.NgayTao >= CAST(@Ngay AS DATETIME) AND x.NoiDung LIKE N'%' + @KhoaCc + N'%');
                    SET @SoNhac = @@ROWCOUNT;
                END
                IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@CfN, '$.BatThieuRa')), 1) = 1 AND @Bay < '23:00'
                BEGIN
                    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.TkId, 'NHAC', N'Chưa chấm giờ ra hôm nay',
                           (SELECT Nd = N'Bạn đã chấm vào lúc ' + d.GioVaoS + N' nhưng chưa chấm giờ ra. Chấm ra ngay trên điện thoại; đã về mà quên thì gửi «Bổ sung công» ở Trang chủ › Công của tôi.',
                                   Kieu = 'MOTLAN', Khoa = @KhoaRa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                           N'/ChamCongTaiHienTruong/Index', 'warn', 0, 0, GETDATE(), 'he-thong:nhac', GETDATE()
                    FROM @Ds d WHERE d.ThieuRa = 1
                      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = d.TkId AND x.LoaiNhac = 'NHAC' AND x.NgayTao >= CAST(@Ngay AS DATETIME) AND x.NoiDung LIKE N'%' + @KhoaRa + N'%');
                    SET @SoRa = @@ROWCOUNT;
                END
            END
            /* Đợt 5 (10/12): sáng ngày làm việc — nhắc ngày làm việc gần nhất trước đó còn «chưa chấm» / «thiếu giờ ra» mà chưa có đơn bổ sung / nghỉ:
               mở thẳng «Công của tôi» đúng ngày để gửi bổ sung công (khoá «NHACBS|ngày», tắt bằng CC_NHAC_TUDONG.BatHomQua = false). */
            DECLARE @SoBs INT = 0, @D0 DATE = NULL, @kBs INT = 1;
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@CfN, '$.BatHomQua')), 1) = 1 AND @HeSoNgay > 0 AND @Bay >= DATEADD(MINUTE, 30, ISNULL(@CaMdBd, '08:00')) AND @Bay < '20:00'
            BEGIN
                WHILE @kBs <= 7 AND @D0 IS NULL
                BEGIN
                    IF (SELECT HeSo FROM dbo.fn_CC_CongTy_LichNgay(DATEADD(DAY, -@kBs, @HomNay))) > 0 SET @D0 = DATEADD(DAY, -@kBs, @HomNay);
                    SET @kBs += 1;
                END
                DECLARE @KhoaBs NVARCHAR(40) = N'NHACBS|' + CONVERT(VARCHAR(10), @D0, 23);
                IF @D0 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.NguoiTao = 'he-thong:nhac' AND x.NgayTao >= CAST(@HomNay AS DATETIME) AND x.NoiDung LIKE N'%' + @KhoaBs + N'%')
                BEGIN
                    IF ISNULL((SELECT MIN(NgayTinh) FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @D0), '19000101') < DATEADD(DAY, 1, CAST(@D0 AS DATETIME))   -- kết quả ngày đó chưa chốt sau khi hết ngày → chốt lại
                    BEGIN
                        DECLARE @jd0 NVARCHAR(100) = N'{"Ngay":"' + CONVERT(VARCHAR(10), @D0, 23) + N'"}';
                        EXEC dbo.sp_CC_CongTy_TheoDoi @iLenh = 'ctytd-chotngay', @iJson = @jd0, @iNguoi = N'he-thong:nhac';
                    END
                    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', n.TaiKhoanId, 'NHAC',
                           CASE WHEN n.TrangThai = 'CHUA' THEN N'Ngày ' ELSE N'Thiếu giờ ra ngày ' END + CONVERT(VARCHAR(5), @D0, 103) + CASE WHEN n.TrangThai = 'CHUA' THEN N' bạn chưa có chấm công' ELSE N'' END,
                           (SELECT Nd = CASE WHEN n.TrangThai = 'CHUA' THEN N'Ngày ' + CONVERT(VARCHAR(10), @D0, 103) + N' không có lượt chấm công nào của bạn.'
                                             ELSE N'Ngày ' + CONVERT(VARCHAR(10), @D0, 103) + N' bạn chấm vào lúc ' + ISNULL(n.GioVao, N'?') + N' nhưng không có giờ ra.' END
                                        + N' Có đi làm thì bấm để gửi «Bổ sung công» (người quản lý duyệt) — không bổ sung có thể bị tính thiếu công / trừ điểm tháng.',
                                   Kieu = 'MOTLAN', Khoa = @KhoaBs FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                           N'/Home/Index?tab=congtoi&ngay=' + CONVERT(VARCHAR(10), @D0, 23), 'warn', 0, 0, GETDATE(), 'he-thong:nhac', GETDATE()
                    FROM dbo.CC_CONGTY_NGAY n
                    WHERE n.Ngay = @D0 AND (n.TrangThai = 'CHUA' OR n.ThieuRa = 1)
                      AND NOT EXISTS (SELECT 1 FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = n.TaiKhoanId AND b.Ngay = @D0 AND b.TrangThai IN (0, 1))
                      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = n.TaiKhoanId AND x.NgayTao >= CAST(@HomNay AS DATETIME) AND x.NoiDung LIKE N'%' + @KhoaBs + N'%');
                    SET @SoBs = @@ROWCOUNT;
                END
            END
            /* Đợt 6 (10/12): BÁO CÁO CHUYÊN CẦN ĐỊNH KỲ — thứ Hai (tuần trước) và ngày 1–5 (tháng trước), từ 08:30: một chuông tóm tắt cho người quản lý trực tiếp
               (nhân viên trực tiếp của mình) + ceo (toàn công ty), bấm mở «Tổng hợp theo kỳ» đúng kỳ. Khoá «BCCC|T|từ ngày» / «BCCC|M|tháng» theo người nhận;
               tắt bằng CC_NHAC_TUDONG.BatBaoCao = false. Không gửi khi kỳ không có ai thuộc phạm vi. */
            DECLARE @SoBc INT = 0;
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@CfN, '$.BatBaoCao')), 1) = 1 AND @Bay >= '08:30' AND @Bay < '20:00'
            BEGIN
                DECLARE @BcKy TABLE (Loai CHAR(1), Tu DATE, Den DATE, Khoa NVARCHAR(40), Ten NVARCHAR(60));
                IF DATEDIFF(DAY, '19000101', @HomNay) % 7 = 0
                    INSERT @BcKy VALUES ('T', DATEADD(DAY, -7, @HomNay), DATEADD(DAY, -1, @HomNay), N'BCCC|T|' + CONVERT(VARCHAR(10), DATEADD(DAY, -7, @HomNay), 23),
                                         N'tuần ' + CONVERT(VARCHAR(5), DATEADD(DAY, -7, @HomNay), 103) + N' – ' + CONVERT(VARCHAR(5), DATEADD(DAY, -1, @HomNay), 103));
                IF DAY(@HomNay) <= 5
                    INSERT @BcKy VALUES ('M', DATEADD(MONTH, -1, DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1)), EOMONTH(DATEADD(MONTH, -1, @HomNay)),
                                         N'BCCC|M|' + CONVERT(VARCHAR(7), DATEADD(MONTH, -1, @HomNay), 126), N'tháng ' + RIGHT(CONVERT(VARCHAR(10), DATEADD(MONTH, -1, @HomNay), 103), 7));
                DECLARE @Bc TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(200), QlId UNIQUEIDENTIFIER, Phai INT, Du INT, Chua INT, Muon INT, ThieuRa INT, ChuaGT INT);
                DECLARE @NhanBc TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY, ToanCty BIT);
                DECLARE @bL CHAR(1), @bTu DATE, @bDen DATE, @bKhoa NVARCHAR(40), @bTen NVARCHAR(60), @bD DATE, @bjd NVARCHAR(100), @bCeo UNIQUEIDENTIFIER;
                SET @bCeo = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE LOWER(UserName) = N'ceo' AND ISNULL(IsDeleted, 0) = 0);
                DECLARE cbc CURSOR LOCAL FAST_FORWARD FOR SELECT Loai, Tu, Den, Khoa, Ten FROM @BcKy;
                OPEN cbc; FETCH NEXT FROM cbc INTO @bL, @bTu, @bDen, @bKhoa, @bTen;
                WHILE @@FETCH_STATUS = 0
                BEGIN
                    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.NguoiTao = 'he-thong:nhac' AND x.NgayTao >= DATEADD(DAY, -6, CAST(@HomNay AS DATETIME)) AND x.NoiDung LIKE N'%' + @bKhoa + N'"%')
                    BEGIN
                        SET @bD = @bTu;   -- ngày chưa chốt lại sau khi hết ngày → chốt lại (số mới nhất: bổ sung, sửa giờ, nghỉ phép duyệt muộn)
                        WHILE @bD <= @bDen
                        BEGIN
                            IF ISNULL((SELECT MIN(NgayTinh) FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @bD), '19000101') < DATEADD(DAY, 1, CAST(@bD AS DATETIME))
                            BEGIN
                                SET @bjd = N'{"Ngay":"' + CONVERT(VARCHAR(10), @bD, 23) + N'"}';
                                EXEC dbo.sp_CC_CongTy_TheoDoi @iLenh = 'ctytd-chotngay', @iJson = @bjd, @iNguoi = N'he-thong:nhac';
                            END
                            SET @bD = DATEADD(DAY, 1, @bD);
                        END
                        DELETE @Bc; DELETE @NhanBc;
                        INSERT @Bc
                        SELECT n.TaiKhoanId, MAX(n.HoTen), MAX(a.NguoiQuanLyId),
                               SUM(CASE WHEN ISNULL(n.HeSoNgay, 1) > 0 AND n.TrangThai NOT IN ('NGHI', 'XINNGHI', 'NGAYNGHI') THEN 1 ELSE 0 END),
                               SUM(CASE WHEN ISNULL(n.HeSoNgay, 1) > 0 AND n.TrangThai IN ('DU', 'WFH') AND ISNULL(n.Muon, 0) = 0 AND ISNULL(n.ThieuRa, 0) = 0 THEN 1 ELSE 0 END),
                               SUM(CASE WHEN ISNULL(n.HeSoNgay, 1) > 0 AND n.TrangThai = 'CHUA' THEN 1 ELSE 0 END),
                               SUM(CASE WHEN n.Muon > 0 THEN 1 ELSE 0 END), SUM(CASE WHEN n.ThieuRa = 1 THEN 1 ELSE 0 END),
                               SUM(CASE WHEN n.Muon > 0 AND gt.Co IS NULL THEN 1 ELSE 0 END)
                        FROM dbo.CC_CONGTY_NGAY n
                        JOIN dbo.TAIKHOAN a ON a.Id = n.TaiKhoanId
                        OUTER APPLY (SELECT TOP 1 1 AS Co FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = n.TaiKhoanId AND b.Ngay = n.Ngay AND b.Loai = 'GIAITRINH' AND b.TrangThai IN (0, 1)) gt
                        WHERE n.Ngay BETWEEN @bTu AND @bDen
                        GROUP BY n.TaiKhoanId;
                        INSERT @NhanBc SELECT DISTINCT b.QlId, 0 FROM @Bc b JOIN dbo.TAIKHOAN q ON q.Id = b.QlId AND ISNULL(q.IsDeleted, 0) = 0 WHERE b.QlId IS NOT NULL;
                        IF @bCeo IS NOT NULL
                        BEGIN
                            UPDATE @NhanBc SET ToanCty = 1 WHERE UserId = @bCeo;
                            IF @@ROWCOUNT = 0 INSERT @NhanBc VALUES (@bCeo, 1);
                        END
                        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', r.UserId, 'NHAC',
                               LEFT(N'Chuyên cần ' + @bTen + N' — ' + CAST(s.SoNguoi AS NVARCHAR(10)) + N' người' + CASE WHEN r.ToanCty = 1 THEN N' (toàn công ty)' ELSE N'' END, 300),
                               (SELECT Nd = N'Đủ công đúng giờ ' + CAST(CASE WHEN s.Phai > 0 THEN CAST(ROUND(100.0 * s.Du / s.Phai, 0) AS INT) ELSE 100 END AS NVARCHAR(5)) + N'% ('
                                            + CAST(s.Du AS NVARCHAR(10)) + N'/' + CAST(s.Phai AS NVARCHAR(10)) + N' ngày-người).'
                                            + CASE WHEN s.Chua > 0 THEN N' Chưa chấm: ' + CAST(s.Chua AS NVARCHAR(10)) + N' ngày — ' + ISNULL(nc.Ds, N'') + N'.' ELSE N' Không ai bỏ chấm.' END
                                            + CASE WHEN s.Muon > 0 THEN N' Đi muộn: ' + CAST(s.Muon AS NVARCHAR(10)) + N' lượt — ' + ISNULL(nm.Ds, N'') + N'.' ELSE N'' END
                                            + CASE WHEN s.ThieuRa > 0 THEN N' Thiếu giờ ra: ' + CAST(s.ThieuRa AS NVARCHAR(10)) + N' lượt.' ELSE N'' END
                                            + CASE WHEN s.ChuaGT > 0 THEN N' Muộn chưa giải trình: ' + CAST(s.ChuaGT AS NVARCHAR(10)) + N' ngày.' ELSE N'' END
                                            + N' Bấm để xem chi tiết theo người.',
                                       Kieu = 'MOTLAN', Khoa = @bKhoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                               N'/Home/Index?tab=chamcong&tonghop=' + CONVERT(VARCHAR(10), @bTu, 23) + N',' + CONVERT(VARCHAR(10), @bDen, 23),
                               CASE WHEN s.Chua > 0 OR s.ChuaGT > 0 THEN 'warn' ELSE 'info' END, 0, 0, GETDATE(), 'he-thong:nhac', GETDATE()
                        FROM @NhanBc r
                        CROSS APPLY (SELECT COUNT(*) AS SoNguoi, ISNULL(SUM(Phai), 0) AS Phai, ISNULL(SUM(Du), 0) AS Du, ISNULL(SUM(Chua), 0) AS Chua, ISNULL(SUM(Muon), 0) AS Muon,
                                            ISNULL(SUM(ThieuRa), 0) AS ThieuRa, ISNULL(SUM(ChuaGT), 0) AS ChuaGT
                                     FROM @Bc b WHERE (r.ToanCty = 1 OR b.QlId = r.UserId) AND b.TkId <> r.UserId) s
                        OUTER APPLY (SELECT STRING_AGG(z.HoTen + N' ' + CAST(z.Chua AS NVARCHAR(5)), N', ') AS Ds
                                     FROM (SELECT TOP 5 b.HoTen, b.Chua FROM @Bc b WHERE (r.ToanCty = 1 OR b.QlId = r.UserId) AND b.TkId <> r.UserId AND b.Chua > 0 ORDER BY b.Chua DESC, b.HoTen) z) nc
                        OUTER APPLY (SELECT STRING_AGG(z.HoTen + N' ' + CAST(z.Muon AS NVARCHAR(5)), N', ') AS Ds
                                     FROM (SELECT TOP 5 b.HoTen, b.Muon FROM @Bc b WHERE (r.ToanCty = 1 OR b.QlId = r.UserId) AND b.TkId <> r.UserId AND b.Muon > 0 ORDER BY b.Muon DESC, b.HoTen) z) nm
                        WHERE s.SoNguoi > 0
                          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = r.UserId AND x.NguoiTao = 'he-thong:nhac' AND x.NgayTao >= DATEADD(DAY, -6, CAST(@HomNay AS DATETIME)) AND x.NoiDung LIKE N'%' + @bKhoa + N'"%');
                        SET @SoBc += @@ROWCOUNT;
                    END
                    FETCH NEXT FROM cbc INTO @bL, @bTu, @bDen, @bKhoa, @bTen;
                END
                CLOSE cbc; DEALLOCATE cbc;
            END
            /* Đợt 7 (10/12): nhân viên XÁC NHẬN BẢNG CÔNG tháng trước — nhắc 2 lần: ngày làm việc đầu tiên của tháng (khoá «XNBC|tháng|D») và ngày hạn
               (CC_NHAC_TUDONG.HanXacNhan, mặc định 5 — khoá «XNBC|tháng|H»), chỉ người chưa phản hồi và bảng công chưa chốt. Tắt: CC_NHAC_TUDONG.BatXacNhan = false.
               Người chưa có dòng bảng công tháng trước (có kết quả chấm công ngày) → tổng hợp trước (tạm tính, dòng đã duyệt / chốt không đổi). */
            DECLARE @SoXn INT = 0, @ThXnN DATE = DATEADD(MONTH, -1, DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1)), @KhXn NVARCHAR(40) = NULL;
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@CfN, '$.BatXacNhan')), 1) = 1 AND @HeSoNgay > 0 AND @Bay >= '08:30' AND @Bay < '20:00'
            BEGIN
                IF @HomNay < dbo.fn_CC_BangCong_HanXn(@ThXnN)
                   AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.NguoiTao = 'he-thong:nhac' AND x.NgayTao >= DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1)
                                 AND x.NoiDung LIKE N'%XNBC|' + CONVERT(VARCHAR(7), @ThXnN, 126) + N'|D%')
                    SET @KhXn = N'XNBC|' + CONVERT(VARCHAR(7), @ThXnN, 126) + N'|D';
                ELSE IF @HomNay >= dbo.fn_CC_BangCong_HanXn(@ThXnN)
                     AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.NguoiTao = 'he-thong:nhac' AND x.NgayTao >= DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1)
                                       AND x.NoiDung LIKE N'%XNBC|' + CONVERT(VARCHAR(7), @ThXnN, 126) + N'|H%')
                     AND @HomNay <= DATEADD(DAY, 3, dbo.fn_CC_BangCong_HanXn(@ThXnN))
                    SET @KhXn = N'XNBC|' + CONVERT(VARCHAR(7), @ThXnN, 126) + N'|H';
                IF @KhXn IS NOT NULL
                BEGIN
                    DECLARE @IdsXnN NVARCHAR(MAX) = (SELECT '[' + STRING_AGG('"' + CAST(z.TaiKhoanId AS VARCHAR(36)) + '"', ',') + ']'
                                                     FROM (SELECT DISTINCT n.TaiKhoanId FROM dbo.CC_CONGTY_NGAY n
                                                           WHERE n.Ngay >= @ThXnN AND n.Ngay <= EOMONTH(@ThXnN)
                                                             AND NOT EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG c WHERE c.Thang = @ThXnN AND c.TaiKhoanId = n.TaiKhoanId)) z);
                    IF @IdsXnN IS NOT NULL EXEC dbo.sp_HR_CongThang_TongHop @ThXnN, @IdsXnN, N'he-thong:nhac';
                    DECLARE @HanXnN DATE = dbo.fn_CC_BangCong_HanXn(@ThXnN);
                    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', c.TaiKhoanId, 'NHAC', N'Xác nhận bảng công tháng ' + CONVERT(VARCHAR(7), @ThXnN, 126),
                           (SELECT Nd = N'Bảng công tháng ' + RIGHT(CONVERT(VARCHAR(10), @ThXnN, 103), 7) + N' của bạn: ' + CAST(CAST(c.NgayCong AS FLOAT) AS NVARCHAR(10)) + N'/'
                                        + CAST(CAST(c.CongChuan AS FLOAT) AS NVARCHAR(10)) + N' công' + CASE WHEN c.Vang > 0 THEN N', vắng ' + CAST(c.Vang AS NVARCHAR(5)) + N' ngày' ELSE N'' END
                                        + N'. Mở «Công của tôi» bấm Đồng ý hoặc Khiếu nại trước ' + CONVERT(VARCHAR(10), @HanXnN, 103) + N' (quá hạn không phản hồi = đồng ý).',
                                   Kieu = 'MOTLAN', Khoa = @KhXn FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                           N'/Home/Index?tab=congtoi&bangcong=' + CONVERT(VARCHAR(7), @ThXnN, 126), CASE WHEN RIGHT(@KhXn, 1) = 'H' THEN 'warn' ELSE 'info' END, 0, 0, GETDATE(), 'he-thong:nhac', GETDATE()
                    FROM dbo.HR_CONG_THANG c
                    JOIN dbo.TAIKHOAN a ON a.Id = c.TaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
                    WHERE c.Thang = @ThXnN AND c.TrangThai < 3
                      AND NOT EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG_NVXN v WHERE v.Thang = c.Thang AND v.TaiKhoanId = c.TaiKhoanId)
                      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = c.TaiKhoanId AND x.NguoiTao = 'he-thong:nhac'
                                        AND x.NgayTao >= DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1) AND x.NoiDung LIKE N'%' + @KhXn + N'%');
                    SET @SoXn = @@ROWCOUNT;
                END
            END
            /* WF-E-1412: LÀM VIỆC QUÁ SỨC — thứ Hai 08:00–20:00, mỗi người quản lý trực tiếp (TAIKHOAN.NguoiQuanLyId) một chuông / tuần, RIÊNG TƯ (không công khai, không trừ điểm):
               nhân viên có dấu hiệu theo fn_CC_KietSuc (tăng ca / ra sau giờ ra / làm khuya ≥ N ngày trong M ngày tới hôm qua). Tắt: CC_NHAC_TUDONG.BatKietSuc = false. */
            DECLARE @SoKs INT = 0;
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@CfN, '$.BatKietSuc')), 1) = 1 AND DATEDIFF(DAY, '19000101', @HomNay) % 7 = 0 AND @Bay >= '08:00' AND @Bay < '20:00'
            BEGIN
                DECLARE @KsKh NVARCHAR(40) = N'KIETSUC|' + CONVERT(VARCHAR(10), @HomNay, 23);
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                SELECT NEWID(), '00000000-0000-0000-0000-000000000000', q.QlId, 'NHAC',
                       CAST(q.N AS NVARCHAR(5)) + N' nhân viên có dấu hiệu làm việc quá sức',
                       (SELECT Nd = N'Tuần qua: ' + q.Ds + N'. Gợi ý: trao đổi riêng, sắp xếp lại việc / cho nghỉ bù. Thông tin chỉ gửi bạn, không ảnh hưởng điểm.',
                               Kieu = 'MOTLAN', Khoa = @KsKh FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                       N'/Home/Index?tab=chamcong', 'info', 0, 0, GETDATE(), 'he-thong:nhac', GETDATE()
                FROM (SELECT a.NguoiQuanLyId AS QlId, COUNT(*) AS N,
                             STRING_AGG(CAST(ISNULL(ns.HoTen, a.UserName) + N' (' + ks.MoTa + N')' AS NVARCHAR(MAX)), N'; ') AS Ds
                      FROM dbo.fn_CC_KietSuc(DATEADD(DAY, -1, @HomNay)) ks
                      JOIN dbo.TAIKHOAN a ON a.Id = ks.TkId AND a.NguoiQuanLyId IS NOT NULL
                      LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = a.NhanSuId
                      GROUP BY a.NguoiQuanLyId) q
                JOIN dbo.TAIKHOAN m ON m.Id = q.QlId AND ISNULL(m.IsDeleted, 0) = 0 AND ISNULL(m.IsActived, 1) = 1
                WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = q.QlId AND x.NguoiTao = 'he-thong:nhac' AND x.NgayTao >= CAST(@HomNay AS DATETIME)
                                    AND x.NoiDung LIKE N'%' + @KsKh + N'%');
                SET @SoKs = @@ROWCOUNT;
            END
            /* WF-B-1412: NHẮC VẮNG CHƯA GIẢI TRÌNH TRƯỚC KỲ CHỐT — N ngày cuối tháng (CC_NHAC_TUDONG.NhacVangTruocChot, mặc định 3; 0 = tắt), 08:30–20:00,
               một chuông / người / tháng (khoá «VANGGT|tháng»): ngày đã qua trong tháng «chưa chấm» (CC_CONGTY_NGAY CHUA), không đơn bổ sung chờ / duyệt, không dòng chấm công.
               Chỉ người có chấm công công ty trong 30 ngày (như cảnh báo vắng lặp), bỏ người miễn điểm danh. Tắt riêng: CC_NHAC_TUDONG.BatVangChuaGt = false. */
            DECLARE @SoVcg INT = 0, @VcgSoNgay INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@CfN, '$.NhacVangTruocChot')), 3);
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@CfN, '$.BatVangChuaGt')), 1) = 1 AND @VcgSoNgay BETWEEN 1 AND 10 AND @Bay >= '08:30' AND @Bay < '20:00'
               AND @HomNay >= DATEADD(DAY, -@VcgSoNgay, EOMONTH(@HomNay))
            BEGIN
                DECLARE @VcgTh DATE = DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1), @VcgKh NVARCHAR(40) = N'VANGGT|' + CONVERT(VARCHAR(7), @HomNay, 126);
                DECLARE @VcgHan DATE = dbo.fn_CC_BangCong_HanXn(@VcgTh);
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                SELECT NEWID(), '00000000-0000-0000-0000-000000000000', v.TkId, 'NHAC',
                       N'Còn ' + CAST(v.N AS NVARCHAR(5)) + N' ngày vắng chưa giải trình tháng ' + RIGHT(CONVERT(VARCHAR(10), @VcgTh, 103), 7),
                       (SELECT Nd = N'Tháng này bạn có ' + CAST(v.N AS NVARCHAR(5)) + N' ngày không có chấm công và chưa có đơn: ' + v.Ds
                                    + N'. Gửi «Bổ sung công» hoặc đơn nghỉ / làm tại nhà trước khi chốt bảng công (hạn xác nhận ' + CONVERT(VARCHAR(10), @VcgHan, 103)
                                    + N') để không bị tính vắng.', Kieu = 'MOTLAN', Khoa = @VcgKh FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                       N'/Home/Index?tab=congtoi', 'warn', 0, 0, GETDATE(), 'he-thong:nhac', GETDATE()
                FROM (SELECT n.TaiKhoanId AS TkId, COUNT(*) AS N,
                             STRING_AGG(CONVERT(VARCHAR(5), n.Ngay, 103), ', ') WITHIN GROUP (ORDER BY n.Ngay) AS Ds
                      FROM dbo.CC_CONGTY_NGAY n
                      WHERE n.Ngay >= @VcgTh AND n.Ngay < @HomNay AND n.TrangThai = 'CHUA'
                        AND NOT EXISTS (SELECT 1 FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = n.TaiKhoanId AND b.Ngay = n.Ngay AND b.TrangThai IN (0, 1))
                        AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONG cc WHERE cc.NhanVienId = n.TaiKhoanId AND CAST(cc.NgayThang AS DATE) = n.Ngay AND ISNULL(cc.IsDeleted, 0) = 0)
                      GROUP BY n.TaiKhoanId) v
                JOIN dbo.TAIKHOAN a ON a.Id = v.TkId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
                WHERE EXISTS (SELECT 1 FROM dbo.CC_CONGTY_NGAY c2 WHERE c2.TaiKhoanId = v.TkId AND c2.Ngay >= DATEADD(DAY, -30, @HomNay) AND c2.TrangThai IN ('VAO', 'DU'))
                  AND NOT EXISTS (SELECT 1 FROM dbo.fn_CC_MienDiemDanh_Ds() m WHERE m.TaiKhoanId = v.TkId)
                  AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = v.TkId AND x.NguoiTao = 'he-thong:nhac' AND x.NgayTao >= CAST(@VcgTh AS DATETIME)
                                    AND x.NoiDung LIKE N'%' + @VcgKh + N'%');
                SET @SoVcg = @@ROWCOUNT;
            END
            /* Đợt 9 (10/12): NHẮC ĐỔI CA — 16:00–21:00 hôm trước, mỗi người trong đề nghị đổi ca ĐÃ DUYỆT (người xin + đồng nghiệp đổi cùng) một chuông, khoá «NHACDC|ngày|Id». */
            DECLARE @SoDc INT = 0;
            IF @Bay >= '16:00' AND @Bay < '21:00'
            BEGIN
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                SELECT NEWID(), '00000000-0000-0000-0000-000000000000', x.TkId, 'NHAC', N'Ngày mai bạn làm ' + c.TenCa + N' (đổi ca)',
                       (SELECT Nd = N'Đổi ca ngày ' + CONVERT(VARCHAR(5), d.Ngay, 103) + N' đã duyệt: bạn làm ' + c.TenCa + N' ' + CONVERT(VARCHAR(5), c.ThoiGianBatDau, 108) + N'–'
                                    + CONVERT(VARCHAR(5), c.ThoiGianKetThuc, 108) + N'. Chấm công theo ca này để không bị tính đi muộn / về sớm.',
                               Kieu = 'MOTLAN', Khoa = N'NHACDC|' + CONVERT(VARCHAR(10), d.Ngay, 23) + N'|' + CAST(d.Id AS VARCHAR(36)) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                       N'/Home/Index?tab=congtoi&doica=1', 'info', 0, 0, GETDATE(), 'he-thong:nhac', GETDATE()
                FROM dbo.HR_CC_DOICA d
                CROSS APPLY (VALUES (d.TaiKhoanId, d.CaMoiId), (d.DoiVoiTkId, d.CaCuId)) x (TkId, CaId)
                JOIN dbo.DM_CALAMVIEC c ON c.Id = x.CaId
                WHERE d.TrangThai = 'DUYET' AND d.Ngay = DATEADD(DAY, 1, @HomNay) AND x.TkId IS NOT NULL
                  AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC y WHERE y.UserId = x.TkId AND y.LoaiNhac = 'NHAC' AND y.NgayTao >= DATEADD(DAY, -2, CAST(@HomNay AS DATETIME))
                                    AND y.NoiDung LIKE N'%NHACDC|' + CONVERT(VARCHAR(10), d.Ngay, 23) + N'|' + CAST(d.Id AS VARCHAR(36)) + N'%');
                SET @SoDc = @@ROWCOUNT;
            END

            /* Đợt 10 (10/12): NHẮC SỬA GIỜ SAI — 08:30–20:00, giờ ra ≤ giờ vào hoặc giờ ra khác ngày (không phải ca qua đêm) trong 30 ngày tới hôm qua:
               một chuông cho chính người đó (mở «Công của tôi» đúng ngày, gửi bổ sung công) + một chuông cho người quản lý trực tiếp (mở «Giờ sai» để sửa có lý do);
               mỗi dòng mỗi người nhận MỘT lần (khoá «NHACGS|ngày|TkId» / «NHACGSQ|ngày|TkId»), không tự sửa dữ liệu; tắt bằng CC_NHAC_TUDONG.BatGioSai = false. */
            DECLARE @SoGs INT = 0;
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@CfN, '$.BatGioSai')), 1) = 1 AND @Bay >= '08:30' AND @Bay < '20:00'
            BEGIN
                DECLARE @Gs TABLE (TkId UNIQUEIDENTIFIER, QlId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), Ngay DATE, GioVao DATETIME, GioRa DATETIME);
                INSERT @Gs
                SELECT c.NhanVienId, a.NguoiQuanLyId, LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), CAST(c.NgayThang AS DATE), c.GioVao, c.GioRa
                FROM dbo.CHAMCONG c JOIN dbo.TAIKHOAN a ON a.Id = c.NhanVienId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
                OUTER APPLY dbo.fn_CC_CaNguoi(c.NhanVienId, CAST(c.NgayThang AS DATE)) q
                WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= DATEADD(DAY, -30, @HomNay) AND c.NgayThang < @HomNay AND c.GioRa IS NOT NULL AND c.GioVao IS NOT NULL
                  AND (c.GioRa <= c.GioVao OR (CAST(c.GioRa AS DATE) <> CAST(c.GioVao AS DATE) AND NOT (q.Kt IS NOT NULL AND q.Kt < q.Bd AND DATEDIFF(HOUR, c.GioVao, c.GioRa) <= 20)));
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                SELECT NEWID(), '00000000-0000-0000-0000-000000000000', r.UserId, 'NHAC', r.TieuDe,
                       (SELECT Nd = r.Nd, Kieu = 'MOTLAN', Khoa = r.Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), r.Url, 'warn', 0, 0, GETDATE(), 'he-thong:nhac', GETDATE()
                FROM (SELECT g.TkId AS UserId, N'Giờ chấm công ngày ' + CONVERT(VARCHAR(5), g.Ngay, 103) + N' bị sai' AS TieuDe,
                             N'Ngày ' + CONVERT(VARCHAR(10), g.Ngay, 103) + N' giờ vào ' + CONVERT(VARCHAR(16), g.GioVao, 120) + N', giờ ra ' + CONVERT(VARCHAR(16), g.GioRa, 120)
                               + CASE WHEN g.GioRa <= g.GioVao THEN N' (ra trước vào).' ELSE N' (ra sang ngày khác).' END
                               + N' Bấm để xem ngày đó và gửi «Bổ sung công» với giờ đúng, hoặc báo người quản lý sửa giờ.' AS Nd,
                             N'NHACGS|' + CONVERT(VARCHAR(10), g.Ngay, 23) + N'|' + CAST(g.TkId AS VARCHAR(36)) AS Khoa,
                             N'/Home/Index?tab=congtoi&ngay=' + CONVERT(VARCHAR(10), g.Ngay, 23) AS Url
                      FROM @Gs g
                      UNION ALL
                      SELECT g.QlId, N'Giờ chấm công sai: ' + g.HoTen + N' ngày ' + CONVERT(VARCHAR(5), g.Ngay, 103),
                             g.HoTen + N' ngày ' + CONVERT(VARCHAR(10), g.Ngay, 103) + N' có giờ vào ' + CONVERT(VARCHAR(16), g.GioVao, 120) + N', giờ ra ' + CONVERT(VARCHAR(16), g.GioRa, 120)
                               + N'. Bấm để mở «Giờ sai» và sửa giờ (ghi lý do, có lịch sử + phục hồi).',
                             N'NHACGSQ|' + CONVERT(VARCHAR(10), g.Ngay, 23) + N'|' + CAST(g.TkId AS VARCHAR(36)),
                             N'/ChamCongChinhLy?chamnhanh=1&tab=bc&giosai=1'
                      FROM @Gs g WHERE g.QlId IS NOT NULL AND g.QlId <> g.TkId) r
                WHERE r.UserId IS NOT NULL
                  AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC y WHERE y.UserId = r.UserId AND y.LoaiNhac = 'NHAC' AND y.NguoiTao = 'he-thong:nhac'
                                    AND y.NgayTao >= DATEADD(DAY, -45, CAST(@HomNay AS DATETIME)) AND y.NoiDung LIKE N'%' + r.Khoa + N'%');
                SET @SoGs = @@ROWCOUNT;
            END
            /* Đợt 10c (10/12, chủ dự án «Nhắc tăng ca lệch»): NHẮC TĂNG CA CHƯA KHỚP CHẤM CÔNG — 08:30–20:00. Giờ OT khai trong công việc (fn_CC_OT_TrangThai,
               mọi trạng thái duyệt) 30 ngày tới hôm qua, từ ngày áp dụng «Tăng ca trong điểm tích luỹ» ($.otTichLuy.apDungTu, thang điểm đang hiệu lực; tắt → không nhắc),
               ngày lệch theo fn_CC_OT_LechNgay (KHONGCHAM / VUOT), chưa có đơn bổ sung công chờ / đã duyệt ngày đó.
               Một chuông cho chính người đó (liệt kê các ngày, mở «Công của tôi») + một chuông cho người quản lý trực tiếp; chỉ gửi lại khi có NGÀY LỆCH MỚI
               (khoá «NHACOT|ngày lệch mới nhất|TkId» / «NHACOTQ|…»). Chỉ nhắc, không sửa dữ liệu, không chặn khai việc. Tắt bằng CC_NHAC_TUDONG.BatOtLech = false. */
            DECLARE @SoOt INT = 0, @OtTu DATE = NULL;
            SELECT @OtTu = CASE WHEN JSON_VALUE(h.ThamSoJson, '$.otTichLuy.bat') = 'true' THEN ISNULL(TRY_CONVERT(DATE, JSON_VALUE(h.ThamSoJson, '$.otTichLuy.apDungTu')), '19000101') END
            FROM dbo.fn_DIEMTHANG_CauHinh(@HomNay) f JOIN dbo.HR_DANHGIA_CAUHINH h ON h.Id = f.Id;
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@CfN, '$.BatOtLech')), 1) = 1 AND @OtTu IS NOT NULL AND @Bay >= '08:30' AND @Bay < '20:00'
            BEGIN
                IF @OtTu < DATEADD(DAY, -30, @HomNay) SET @OtTu = DATEADD(DAY, -30, @HomNay);
                DECLARE @OtHq DATE = DATEADD(DAY, -1, @HomNay);
                DECLARE @Ot TABLE (TkId UNIQUEIDENTIFIER, Ngay DATE, Gio DECIMAL(9, 2), Lech VARCHAR(10));
                IF @OtTu <= @OtHq
                    INSERT @Ot
                    SELECT o.TkId, o.Ngay, o.G, x.Lech
                    FROM (SELECT t.TkId, t.Ngay, SUM(ISNULL(t.GioDuyet, 0) + ISNULL(t.GioChoCon, 0) + ISNULL(t.GioChoHt, 0)) AS G
                          FROM dbo.fn_CC_OT_TrangThai(@OtTu, @OtHq, NULL) t GROUP BY t.TkId, t.Ngay) o
                    CROSS APPLY dbo.fn_CC_OT_LechNgay(o.TkId, o.Ngay, o.G) x
                    WHERE o.G > 0 AND x.Lech IS NOT NULL
                      AND NOT EXISTS (SELECT 1 FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = o.TkId AND b.Ngay = o.Ngay AND b.TrangThai IN (0, 1));
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                SELECT NEWID(), '00000000-0000-0000-0000-000000000000', r.UserId, 'NHAC', LEFT(r.TieuDe, 300),
                       (SELECT Nd = r.Nd, Kieu = 'MOTLAN', Khoa = r.Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), r.Url, 'warn', 0, 0, GETDATE(), 'he-thong:nhac', GETDATE()
                FROM (SELECT s.TkId AS UserId, N'Tăng ca chưa khớp chấm công: ' + CAST(s.SoNgay AS NVARCHAR(5)) + N' ngày' AS TieuDe,
                             N'Bạn khai tăng ca ' + REPLACE(CAST(CAST(s.Gio AS FLOAT) AS NVARCHAR(20)), N'.', N',') + N' giờ ở ' + CAST(s.SoNgay AS NVARCHAR(5)) + N' ngày chưa khớp chấm công: ' + s.Ds
                               + N'. Giờ tăng ca ngày lệch không được cộng điểm tích luỹ (lương tăng ca không đổi). Quên chấm công thì gửi «Bổ sung công» ngày đó; khai nhầm giờ thì sửa giờ trong công việc.' AS Nd,
                             N'NHACOT|' + CONVERT(VARCHAR(10), s.NgayMoi, 23) + N'|' + CAST(s.TkId AS VARCHAR(36)) AS Khoa,
                             N'/Home/Index?tab=congtoi&ngay=' + CONVERT(VARCHAR(10), s.NgayMoi, 23) AS Url
                      FROM (SELECT o.TkId, COUNT(*) AS SoNgay, SUM(o.Gio) AS Gio, MAX(o.Ngay) AS NgayMoi,
                                   STRING_AGG(CONVERT(NVARCHAR(5), o.Ngay, 103) + CASE o.Lech WHEN 'VUOT' THEN N' (vượt giờ có mặt)' ELSE N' (không chấm công)' END, N', ') WITHIN GROUP (ORDER BY o.Ngay) AS Ds
                            FROM @Ot o GROUP BY o.TkId) s
                      UNION ALL
                      SELECT a.NguoiQuanLyId, N'Tăng ca chưa khớp chấm công: ' + LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))) + N' (' + CAST(s.SoNgay AS NVARCHAR(5)) + N' ngày)',
                             LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))) + N' khai tăng ca ' + REPLACE(CAST(CAST(s.Gio AS FLOAT) AS NVARCHAR(20)), N'.', N',') + N' giờ ở ' + CAST(s.SoNgay AS NVARCHAR(5))
                               + N' ngày chưa khớp chấm công (' + s.Ds + N'). Khi duyệt việc con / hoàn thành, cột OT có nhãn lệch; người đó cần bổ sung công hoặc sửa giờ khai.',
                             N'NHACOTQ|' + CONVERT(VARCHAR(10), s.NgayMoi, 23) + N'|' + CAST(s.TkId AS VARCHAR(36)),
                             N'/ChamCongNhanVien?chamnhanh=1&tab=bc'
                      FROM (SELECT o.TkId, COUNT(*) AS SoNgay, SUM(o.Gio) AS Gio, MAX(o.Ngay) AS NgayMoi,
                                   STRING_AGG(CONVERT(NVARCHAR(5), o.Ngay, 103), N', ') WITHIN GROUP (ORDER BY o.Ngay) AS Ds
                            FROM @Ot o GROUP BY o.TkId) s
                      JOIN dbo.TAIKHOAN a ON a.Id = s.TkId
                      WHERE a.NguoiQuanLyId IS NOT NULL AND a.NguoiQuanLyId <> s.TkId) r
                JOIN dbo.TAIKHOAN u ON u.Id = r.UserId AND ISNULL(u.IsDeleted, 0) = 0 AND ISNULL(u.IsActived, 1) = 1
                WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC y WHERE y.UserId = r.UserId AND y.LoaiNhac = 'NHAC' AND y.NguoiTao = 'he-thong:nhac'
                                    AND y.NgayTao >= DATEADD(DAY, -45, CAST(@HomNay AS DATETIME)) AND y.NoiDung LIKE N'%' + r.Khoa + N'%');
                SET @SoOt = @@ROWCOUNT;
            END
            SELECT (SELECT @SoNhac AS ChuaCham, @SoRa AS ThieuRa, @SoBs AS HomQua, @SoBc AS BaoCao, @SoXn AS XacNhan, @SoDc AS DoiCa, @SoGs AS GioSai, @SoOt AS OtLech, @SoVcg AS VangChuaGt, @SoKs AS KietSuc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        -- ctytd-tongquan: quyền sửa giờ theo dòng (Đợt 2) — ceo / Sửa-Duyệt «Quản lý chấm công» → mọi người; còn lại → cấp dưới (không tự sửa của mình)
        -- QUYEN-SUAGIO-1512: chỉ người có chức năng «Chấm công · Sửa giờ của nhân viên» (admin phân công) hoặc ceo
        DECLARE @SuaTatCa BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcong_suagiocontroller') & 1 = 1 THEN 1 ELSE 0 END;
        DECLARE @Cap TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkToi AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Cap SELECT DISTINCT Id FROM cap OPTION (MAXRECURSION 10);

        -- «Vừa xảy ra»: 10 lượt vào / ra mới nhất trong phạm vi (ngày đang xem)
        -- Đợt 4: máy chấm công — lượt chưa gắn người (35 ngày), đã đồng bộ nhật ký chưa; chỉ người sửa được chấm công cả công ty thấy / thao tác
        DECLARE @MayQuyen BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        DECLARE @MayChuaGan INT = CASE WHEN @MayQuyen = 1 THEN (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE TrangThai = 'CHUAGAN' AND ThoiGian >= DATEADD(DAY, -35, @HomNay)) ELSE 0 END;
        DECLARE @MayDaDongBo BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_MAY_LUOTCHAM WHERE Nguon = 'NHATKY') THEN 1 ELSE 0 END;
        DECLARE @MayCanRa INT = CASE WHEN @MayQuyen = 1 THEN (   -- Đợt 5: người không có mã máy nào (MaNV / gán tay / mã nhân sự dạng số), chưa thấy lượt máy 35 ngày, chưa đánh dấu không dùng máy
            SELECT COUNT(*) FROM @Ds d JOIN dbo.TAIKHOAN t ON t.Id = d.TkId LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId
            WHERE ISNULL(t.MaNV, N'') = N'' AND (ns.MaNhanSu IS NULL OR ns.MaNhanSu LIKE N'%[^0-9]%')
              AND NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_MA m WHERE m.TaiKhoanId = d.TkId) AND NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_KHONGDUNG k WHERE k.TaiKhoanId = d.TkId)
              AND NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_LUOTCHAM l WHERE l.TaiKhoanId = d.TkId AND l.ThoiGian >= DATEADD(DAY, -35, @HomNay))) ELSE 0 END;
        -- MAYTT-1512: lượt máy trong ngày của từng người (đối chiếu) + nguồn giờ vào / ra
        DECLARE @Lm TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, Luot NVARCHAR(400));
        INSERT @Lm SELECT l.TaiKhoanId, LEFT(STRING_AGG(CAST(CONVERT(VARCHAR(5), l.ThoiGian, 108) AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY l.ThoiGian), 400) FROM dbo.CC_MAY_LUOTCHAM l
        WHERE l.ThoiGian >= @Ngay AND l.ThoiGian < DATEADD(DAY, 1, @Ngay) AND l.TaiKhoanId IS NOT NULL GROUP BY l.TaiKhoanId;
        DECLARE @Vxr NVARCHAR(MAX) = (
            SELECT TOP 10 CAST(e.TkId AS VARCHAR(36)) AS TkId, CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_MAY_LUOTCHAM m WHERE m.TaiKhoanId = e.TkId AND m.ThoiGian = e.Gio) THEN 1 ELSE 0 END AS TuMay, CAST(e.CcId AS VARCHAR(36)) AS CcId, e.Loai, CONVERT(VARCHAR(5), e.Gio, 108) AS Gio, e.Noi,
                   CASE WHEN e.Loai = 'VAO' THEN d.KcV ELSE d.KcR END AS KhoangCachM, d.BkV AS BanKinhM,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CHAMCONG_DINHKEM a WHERE a.ChamCongId = e.CcId AND a.Loai = CASE WHEN e.Loai = 'VAO' THEN 1 ELSE 2 END) THEN 1 ELSE 0 END AS CoAnh,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUKIEN s WHERE s.TaiKhoanId = e.TkId AND s.Ngay = @Ngay AND s.Loai = e.Loai AND s.MayAnh = 1) THEN 1 ELSE 0 END AS MayAnh
            FROM (SELECT d.TkId, d.CcId, 'VAO' AS Loai, c.GioVao AS Gio, d.Noi FROM @Ds d JOIN dbo.CHAMCONG c ON c.Id = d.CcId WHERE c.GioVao IS NOT NULL
                  UNION ALL
                  SELECT d.TkId, d.CcId, 'RA', c.GioRa, d.Noi FROM @Ds d JOIN dbo.CHAMCONG c ON c.Id = d.CcId WHERE c.GioRa IS NOT NULL) e
            JOIN @Ds d ON d.TkId = e.TkId
            ORDER BY e.Gio DESC FOR JSON PATH);

        -- DDHN-TP-1512: danh sách trên màn lấy từ Goc.Ds → thêm cùng người (KhongBb = 1: hồ sơ không bắt buộc chấm công)
        DECLARE @TpCu NVARCHAR(MAX) = JSON_QUERY(@G, '$.Ds'), @TpMoi NVARCHAR(MAX) = (
            SELECT CAST(d.TkId AS VARCHAR(36)) AS TkId, CAST(d.NsId AS VARCHAR(36)) AS NsId, p.UserName, d.HoTen, d.PhongBan, p.QuanLy, d.TrangThai, d.GioVaoS AS GioVao, d.GioRaS AS GioRa,
                   0 AS Muon, CAST(0 AS BIT) AS ThieuRa, d.HienTruong, CAST(p.NghiId AS VARCHAR(36)) AS NghiId, CAST(p.WfhId AS VARCHAR(36)) AS WfhId, CAST(0 AS BIT) AS DaNhac, CAST(1 AS BIT) AS KhongBb
            FROM @TpKb p JOIN @Ds d ON d.TkId = p.TkId ORDER BY d.PhongBan, d.HoTen FOR JSON PATH);
        IF @TpMoi IS NOT NULL
            SET @G = JSON_MODIFY(@G, '$.Ds', JSON_QUERY(CASE WHEN ISNULL(@TpCu, N'[]') = N'[]' THEN @TpMoi ELSE LEFT(@TpCu, LEN(@TpCu) - 1) + N',' + STUFF(@TpMoi, 1, 1, N'') END));

        SELECT (SELECT
            JSON_QUERY(@G) AS Goc,
            JSON_QUERY((SELECT
                SUM(CASE WHEN TrangThai IN ('VAO', 'DU') AND Noi IN ('CTY', 'MAY') THEN 1 ELSE 0 END) AS HienDien,
                SUM(CASE WHEN TrangThai = 'CHUA' OR Muon > 0 OR VeSom > 0 OR ThieuRa = 1 THEN 1 ELSE 0 END) AS BatThuong,
                SUM(CASE WHEN TrangThai = 'WFH' OR Noi IN ('WFH', 'CT', 'HT', 'DA') THEN 1 ELSE 0 END) AS NgoaiVanPhong,
                SUM(CASE WHEN TrangThai = 'XINNGHI' THEN 1 ELSE 0 END) + @BoSung AS ChoDuyet,
                SUM(CASE WHEN NgoaiBk = 1 OR KhongAnh = 1 OR MayAnh = 1 OR GioLa = 1 THEN 1 ELSE 0 END) AS SaiLech,
                SUM(CASE WHEN TrangThai = 'CHUA' THEN 1 ELSE 0 END) AS ChuaCham, SUM(CASE WHEN TrangThai = 'CHOMAY' THEN 1 ELSE 0 END) AS ChoMay, SUM(CASE WHEN Muon > 0 THEN 1 ELSE 0 END) AS DiMuon,
                SUM(CASE WHEN VeSom > 0 THEN 1 ELSE 0 END) AS VeSom, SUM(CASE WHEN ThieuRa = 1 THEN 1 ELSE 0 END) AS ThieuRa,
                SUM(CASE WHEN TrangThai IN ('NGHI', 'NGAYNGHI') THEN 1 ELSE 0 END) AS NghiPhep, SUM(CASE WHEN TrangThai = 'XINNGHI' THEN 1 ELSE 0 END) AS XinNghi,
                SUM(CASE WHEN TrangThai IN ('VAO', 'DU') AND ISNULL(Noi, '') NOT IN ('WFH', 'CT') THEN 1 ELSE 0 END) AS CoMat,
                SUM(CASE WHEN TrangThai = 'WFH' OR Noi IN ('WFH', 'CT') THEN 1 ELSE 0 END) AS WfhCt,
                (SELECT COUNT(*) FROM @Lap WHERE CanhBao = 'vang') AS CbVang, (SELECT COUNT(*) FROM @Lap WHERE CanhBao = 'muon') AS CbMuon,
                (SELECT COUNT(*) FROM @Lap WHERE KietSuc IS NOT NULL) AS CbKietSuc   -- WF-E-1412
              FROM @Ds FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS The,
            @MlLan AS MuonLapSoLan, @MlNgay AS MuonLapSoNgay,
            JSON_QUERY(ISNULL((SELECT CAST(d.TkId AS VARCHAR(36)) AS TkId, CAST(d.CcId AS VARCHAR(36)) AS CcId, d.Noi, c.KyHieu AS Ca, c.Ten AS TenCa,
                                      CONVERT(VARCHAR(5), c.Bd, 108) AS CaBd, CONVERT(VARCHAR(5), c.Kt, 108) AS CaKt,
                                      d.Muon, d.VeSom, d.ThieuRa, d.KcV AS KhoangCachVao, d.KcR AS KhoangCachRa, d.BkV AS BanKinhM,
                                      d.NgoaiBk AS NgoaiBanKinh, d.KhongAnh, d.MayAnh, d.GioLa, d.TrangThai, d.DuAn, d.GioVaoS AS GioVao, d.GioRaS AS GioRa,
                                      CASE WHEN @SuaTatCa = 1 AND (d.TkId <> @TkToi OR dbo.fn_HT_LaCeoDonVi(@u) = 1) THEN 1 ELSE 0 END AS CoSua,
                                      (SELECT COUNT(*) FROM dbo.CC_CONGTY_SUAGIO g WHERE g.TaiKhoanId = d.TkId AND g.Ngay = @Ngay) AS DaSua,
                                      l.SoMuon, l.SoVang, l.CanhBao, l.KietSuc, l.KietSucNd, lm.Luot AS MayLuot,
                                      CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_MAY_LUOTCHAM m WHERE m.TaiKhoanId = d.TkId AND m.ThoiGian = cg.GioVao) THEN 'MAY' WHEN cg.LAT IS NOT NULL OR ISNULL(cg.IsChamCongTaiHienTruong, 0) = 1 THEN 'DD' END AS NguonVao,
                                      CASE WHEN cg.GioRa IS NULL THEN NULL WHEN EXISTS (SELECT 1 FROM dbo.CC_MAY_LUOTCHAM m WHERE m.TaiKhoanId = d.TkId AND m.ThoiGian = cg.GioRa) THEN 'MAY' WHEN cg.LAT_RA IS NOT NULL OR ISNULL(cg.IsChamCongTaiHienTruong, 0) = 1 THEN 'DD' END AS NguonRa   -- WF-E-1412
                               FROM @Ds d LEFT JOIN @Ca c ON c.Id = d.CaId LEFT JOIN @Lap l ON l.TkId = d.TkId LEFT JOIN @Lm lm ON lm.TkId = d.TkId LEFT JOIN dbo.CHAMCONG cg ON cg.Id = d.CcId FOR JSON PATH), N'[]')) AS Them,
            JSON_QUERY(ISNULL(@Vxr, N'[]')) AS VuaXayRa,
            JSON_QUERY(ISNULL((SELECT KyHieu, Ten, CONVERT(VARCHAR(5), Bd, 108) AS Bd, CONVERT(VARCHAR(5), Kt, 108) AS Kt FROM @Ca ORDER BY Bd FOR JSON PATH), N'[]')) AS Cas,
            CASE WHEN EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'CONGTY' AND LAT IS NOT NULL) THEN 1 ELSE 0 END AS CoViTriCongTy, @DaNhapMay AS DaNhapMay, CONVERT(VARCHAR(16), @MayCuoi, 120) AS MayCuoi, @MayQuyen AS MayQuyen, @MayChuaGan AS MayChuaGan, @MayDaDongBo AS MayDaDongBo, @MayCanRa AS MayCanRa, @HeSoNgay AS HeSoNgay, @TenNgayNghi AS TenNgayNghi
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- Đợt 2 (10/12): SỬA GIỜ VÀO / RA tại dòng — lý do bắt buộc, lưu bản cũ (CC_CONGTY_SUAGIO + CHAMCONG_LICHSU), phục hồi theo lần ----------
       Quyền: ceo / Sửa-Duyệt «Quản lý chấm công» → mọi người; người quản lý → cấp dưới (TAIKHOAN.NguoiQuanLyId, nhiều cấp);
       không tự sửa giờ của mình (dùng đơn bổ sung công). Tháng đã chốt chi trả (fn_HR_LUONG_KhoaChiTra) → chỉ ceo, đánh dấu SauChi.
       Ngày tương lai không sửa. Báo chuông cho người được sửa. */
    IF @iLenh IN ('ctytd-suagio', 'ctytd-lichsu', 'ctytd-phuchoi', 'ctytd-anh', 'ctytd-luot')   -- Đợt 4: + ctytd-anh (ảnh lúc chấm, quyền như xem lịch sử)
    BEGIN
        DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @TkMe IS NULL THROW 51820, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @LaCeoS BIT = dbo.fn_HT_LaCeoDonVi(@u);
        DECLARE @SuaAll BIT = CASE WHEN @LaCeoS = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        -- QUYEN-SUAGIO-1512 (chủ dự án 15/12 «chỉ cho phép vietlq, hieutc, hailq sửa thôi»): SỬA / PHỤC HỒI giờ cần chức năng riêng; @SuaAll + cấp dưới chỉ còn để XEM lịch sử / ảnh / lượt
        DECLARE @SuaQ BIT = CASE WHEN @LaCeoS = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcong_suagiocontroller') & 1 = 1 THEN 1 ELSE 0 END;
        IF @iLenh IN ('ctytd-suagio', 'ctytd-phuchoi') AND @SuaQ = 0 THROW 51823, N'Bạn chưa được phân công sửa giờ chấm công — liên hệ người được giao hoặc admin (chức năng «Chấm công · Sửa giờ của nhân viên»).', 1;
        IF @SuaQ = 1 SET @SuaAll = 1;
        DECLARE @CapS TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @CapS SELECT DISTINCT Id FROM cap OPTION (MAXRECURSION 10);

        DECLARE @SgId UNIQUEIDENTIFIER, @TkS UNIQUEIDENTIFIER, @NgS DATE, @VaoMoi DATETIME, @RaMoi DATETIME, @LyS NVARCHAR(500), @LoaiS VARCHAR(10) = 'SUA', @TuLan UNIQUEIDENTIFIER;
        IF @iLenh = 'ctytd-phuchoi'
        BEGIN
            SET @SgId = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
            SELECT @TkS = TaiKhoanId, @NgS = Ngay, @VaoMoi = GioVaoCu, @RaMoi = GioRaCu, @TuLan = Id FROM dbo.CC_CONGTY_SUAGIO WHERE Id = @SgId;
            IF @TkS IS NULL THROW 51821, N'Không tìm thấy lần sửa cần phục hồi.', 1;
            SELECT @LoaiS = 'PHUCHOI', @LyS = LEFT(N'Phục hồi về trước lần sửa ' + (SELECT CONVERT(VARCHAR(16), NgaySua, 120) + N' (' + NguoiSua + N')' FROM dbo.CC_CONGTY_SUAGIO WHERE Id = @SgId)
                                                  + ISNULL(N': ' + NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N''), N''), 500);
        END
        ELSE IF @iLenh = 'ctytd-anh'
        BEGIN
            DECLARE @CcA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.CcId'));
            SELECT @TkS = NhanVienId, @NgS = CAST(NgayThang AS DATE) FROM dbo.CHAMCONG WHERE Id = @CcA AND ISNULL(IsDeleted, 0) = 0;
            IF @TkS IS NULL THROW 51827, N'Không tìm thấy lượt chấm công.', 1;
        END
        ELSE
        BEGIN
            SET @TkS = ISNULL(TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TkId')), CASE WHEN @iLenh = 'ctytd-luot' THEN @TkMe END);   -- Đợt 9: lượt chấm của chính mình
            SET @NgS = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay'));
            IF @TkS IS NULL OR @NgS IS NULL THROW 51822, N'Thiếu người hoặc ngày.', 1;
        END
        IF NOT (@SuaAll = 1 OR @TkS IN (SELECT Id FROM @CapS) OR (@iLenh IN ('ctytd-lichsu', 'ctytd-anh', 'ctytd-luot') AND (@TkS = @TkMe OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1)))
            THROW 51823, N'Bạn chỉ sửa / xem lịch sử giờ chấm công của người mình quản lý.', 1;

        IF @iLenh = 'ctytd-luot'   -- 10/12 Đợt 9: mọi lượt chấm trong ngày (máy chấm công + điện thoại); giờ có mặt cộng theo từng cặp vào–ra (nhiều lượt ra vào)
        BEGIN
            DECLARE @LtDen DATETIME = DATEADD(DAY, 1, CAST(@NgS AS DATETIME));
            SELECT TOP 1 @LtDen = DATEADD(HOUR, 3, DATEADD(DAY, 1, CAST(@NgS AS DATETIME)) + CAST(q.Kt AS DATETIME)) FROM dbo.fn_CC_CaNguoi(@TkS, @NgS) q WHERE q.Kt < q.Bd;   -- ca qua đêm
            DECLARE @Lt TABLE (Id INT IDENTITY PRIMARY KEY, Gio DATETIME, Nguon NVARCHAR(20), Loai VARCHAR(5), IP NVARCHAR(64), ThietBi NVARCHAR(400));   -- WF-B-1412: + IP / thiết bị
            INSERT @Lt (Gio, Nguon, Loai) SELECT ThoiGian, N'Máy chấm công', NULL FROM dbo.CC_MAY_LUOTCHAM WHERE TaiKhoanId = @TkS AND ThoiGian >= @NgS AND ThoiGian < @LtDen;
            INSERT @Lt (Gio, Nguon, Loai, IP, ThietBi)
            SELECT ThoiGian, CASE Kieu WHEN 'WFH' THEN N'Từ xa' WHEN 'CONGTAC' THEN N'Công tác' WHEN 'DUAN' THEN N'Dự án' ELSE N'Điện thoại' END, Loai, IP, ThietBi
            FROM dbo.CC_CONGTY_SUKIEN WHERE TaiKhoanId = @TkS AND Ngay = @NgS;
            ;WITH o AS (SELECT Gio, Nguon, Loai, IP, ThietBi, ROW_NUMBER() OVER (ORDER BY Gio, Id) AS Rn, LEAD(Gio) OVER (ORDER BY Gio, Id) AS Sau FROM @Lt)
            SELECT (SELECT CONVERT(VARCHAR(10), @NgS, 23) AS Ngay, (SELECT COUNT(*) FROM o) AS SoLuot,
                           CAST((SELECT SUM(DATEDIFF(MINUTE, Gio, Sau)) FROM o WHERE Rn % 2 = 1 AND Sau IS NOT NULL) / 60.0 AS DECIMAL(6, 2)) AS GioCoMatCap,
                           CASE WHEN (SELECT COUNT(*) FROM o) % 2 = 1 THEN 1 ELSE 0 END AS LeLuot,
                           JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(16), Gio, 120) AS Gio, Nguon, ISNULL(Loai, CASE WHEN Rn % 2 = 1 THEN 'VAO' ELSE 'RA' END) AS Loai, IP, ThietBi
                                              FROM o ORDER BY Rn FOR JSON PATH), N'[]')) AS Luot,
                           JSON_QUERY((SELECT TOP 1 CONVERT(VARCHAR(16), GioVao, 120) AS GioVao, CONVERT(VARCHAR(16), GioRa, 120) AS GioRa FROM dbo.CHAMCONG
                                       WHERE NhanVienId = @TkS AND CAST(NgayThang AS DATE) = @NgS AND ISNULL(IsDeleted, 0) = 0 ORDER BY GioVao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS ChamCong
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        IF @iLenh = 'ctytd-lichsu'
        BEGIN
            SELECT ISNULL((SELECT CAST(g.Id AS VARCHAR(36)) AS Id, g.Loai, CONVERT(VARCHAR(5), g.GioVaoCu, 108) AS VaoCu, CONVERT(VARCHAR(5), g.GioRaCu, 108) AS RaCu,
                                  CONVERT(VARCHAR(5), g.GioVaoMoi, 108) AS VaoMoi, CONVERT(VARCHAR(5), g.GioRaMoi, 108) AS RaMoi, g.LyDo, g.SauChi, g.NguoiSua,
                                  CONVERT(VARCHAR(16), g.NgaySua, 120) AS NgaySua,
                                  CASE WHEN g.Loai <> 'PHUCHOI' AND @SuaQ = 1 AND (g.TaiKhoanId <> @TkMe OR @LaCeoS = 1) THEN 1 ELSE 0 END AS CoPhucHoi
                           FROM dbo.CC_CONGTY_SUAGIO g WHERE g.TaiKhoanId = @TkS AND g.Ngay = @NgS ORDER BY g.NgaySua DESC FOR JSON PATH), N'[]') AS Json;
            RETURN;
        END

        -- Đợt 4 (10/12): ảnh lúc chấm vào / ra (CHAMCONG_DINHKEM, đường dẫn tệp BE «Files/…») — mở bằng trình xem tệp chung
        IF @iLenh = 'ctytd-anh'
        BEGIN
            SELECT ISNULL((SELECT CASE a.Loai WHEN 1 THEN 'VAO' WHEN 2 THEN 'RA' ELSE 'KHAC' END AS Loai, REPLACE(a.URL, '\', '/') AS Url, a.TenTapTin AS Ten, a.MoRong
                           FROM dbo.CHAMCONG_DINHKEM a WHERE a.ChamCongId = @CcA ORDER BY a.Loai FOR JSON PATH), N'[]') AS Json;
            RETURN;
        END

        IF @TkS = @TkMe AND @LaCeoS = 0 THROW 51824, N'Không tự sửa giờ chấm công của mình — gửi «Bổ sung công» để người quản lý duyệt.', 1;
        IF @NgS > @HomNay THROW 51825, N'Không sửa giờ cho ngày chưa tới.', 1;
        DECLARE @SauChi BIT = dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@NgS), MONTH(@NgS));
        IF @SauChi = 1 AND @LaCeoS = 0 THROW 51826, N'Tháng này đã chốt chi trả lương — chỉ CEO được sửa giờ chấm công (có lý do, lưu lịch sử).', 1;
        -- WF-G-1412: quá hạn nhân viên xác nhận bảng công → chỉ CEO / Sửa-Duyệt «Quản lý chấm công» (nhân sự) sửa, lý do ghi «sau hạn xác nhận»
        DECLARE @SauHanS BIT = dbo.fn_CC_BangCong_KhoaHan(@NgS);
        IF @SauHanS = 1 AND @SuaAll = 0 THROW 51833, N'Bảng công tháng này đã quá hạn xác nhận (khoá) — chỉ nhân sự (Sửa / Duyệt «Quản lý chấm công») hoặc CEO được sửa, có lý do.', 1;

        IF @iLenh = 'ctytd-suagio'
        BEGIN
            DECLARE @Vs VARCHAR(8) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GioVao'))), ''), @Rs VARCHAR(8) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GioRa'))), '');
            IF (@Vs IS NOT NULL AND TRY_CONVERT(TIME, @Vs) IS NULL) OR (@Rs IS NOT NULL AND TRY_CONVERT(TIME, @Rs) IS NULL) THROW 51827, N'Giờ không hợp lệ (dạng 08:05).', 1;
            IF @Vs IS NULL THROW 51828, N'Cần có giờ vào.', 1;
            SET @VaoMoi = CAST(@NgS AS DATETIME) + CAST(TRY_CONVERT(TIME, @Vs) AS DATETIME);
            SET @RaMoi = CASE WHEN @Rs IS NOT NULL THEN CAST(@NgS AS DATETIME) + CAST(TRY_CONVERT(TIME, @Rs) AS DATETIME) END;
            IF @RaMoi IS NOT NULL AND @RaMoi <= @VaoMoi AND EXISTS (SELECT 1 FROM dbo.fn_CC_CaNguoi(@TkS, @NgS) q WHERE q.Kt < q.Bd)
                SET @RaMoi = DATEADD(DAY, 1, @RaMoi);   -- Đợt 9: ca qua đêm — giờ ra là sáng hôm sau
            IF @RaMoi IS NOT NULL AND @RaMoi <= @VaoMoi THROW 51829, N'Giờ ra phải sau giờ vào.', 1;
            IF @NgS = @HomNay AND (@VaoMoi > DATEADD(MINUTE, 5, GETDATE()) OR @RaMoi > DATEADD(MINUTE, 5, GETDATE())) THROW 51830, N'Không đặt giờ sau thời điểm hiện tại.', 1;
            SET @LyS = LEFT(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), 500);
            IF LEN(ISNULL(@LyS, N'')) < 5 THROW 51831, N'Ghi lý do sửa (ít nhất 5 ký tự).', 1;
        END
        IF @SauHanS = 1 AND @SauChi = 0 SET @LyS = LEFT(N'[Sau hạn xác nhận] ' + ISNULL(@LyS, N''), 500);   -- WF-G-1412

        DECLARE @CcS UNIQUEIDENTIFIER, @VaoCu DATETIME, @RaCu DATETIME, @CaS UNIQUEIDENTIFIER, @MoiTao BIT = 0;
        SELECT TOP 1 @CcS = Id, @VaoCu = GioVao, @RaCu = GioRa FROM dbo.CHAMCONG WHERE NhanVienId = @TkS AND CAST(NgayThang AS DATE) = @NgS AND ISNULL(IsDeleted, 0) = 0 ORDER BY GioVao;
        IF @iLenh = 'ctytd-suagio' AND @CcS IS NOT NULL AND ISNULL(@VaoCu, 0) = ISNULL(@VaoMoi, 0) AND ISNULL(@RaCu, 0) = ISNULL(@RaMoi, 0) THROW 51832, N'Giờ không thay đổi.', 1;
        SELECT TOP 1 @CaS = Id FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;

        SET XACT_ABORT ON;
        BEGIN TRAN;
        IF @CcS IS NOT NULL
        BEGIN
            INSERT dbo.CHAMCONG_LICHSU (Id, LienKetId, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua)
            SELECT NEWID(), Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50) FROM dbo.CHAMCONG WHERE Id = @CcS;
            IF @VaoMoi IS NULL   -- phục hồi về «chưa có dòng chấm công» (lần sửa đã tạo dòng mới) → xoá mềm
                UPDATE dbo.CHAMCONG SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 50) WHERE Id = @CcS;
            ELSE
                UPDATE dbo.CHAMCONG SET GioVao = @VaoMoi, GioRa = @RaMoi, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50),
                       GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + CASE WHEN @LoaiS = 'PHUCHOI' THEN N'Phục hồi giờ (' ELSE N'Sửa giờ (' END + @u + N'): ' + @LyS, 1000)
                WHERE Id = @CcS;
        END
        ELSE
        BEGIN
            IF @VaoMoi IS NULL THROW 51833, N'Không có dòng chấm công để phục hồi.', 1;
            SELECT @CcS = NEWID(), @MoiTao = 1;
            INSERT dbo.CHAMCONG (Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, GhiChu, NgayTao, NguoiTao, IsDeleted, IsChamCongTaiHienTruong)
            VALUES (@CcS, @TkS, CAST(@NgS AS DATETIME), @CaS, @VaoMoi, @RaMoi, LEFT(N'Sửa giờ (' + @u + N'): ' + @LyS, 1000), GETDATE(), LEFT(@u, 50), 0, 0);
        END
        DECLARE @MoiId UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.CC_CONGTY_SUAGIO (Id, TaiKhoanId, Ngay, ChamCongId, Loai, GioVaoCu, GioRaCu, GioVaoMoi, GioRaMoi, LyDo, SauChi, NguoiSua, TuLanId)
        VALUES (@MoiId, @TkS, @NgS, @CcS, CASE WHEN @MoiTao = 1 THEN 'TAO' ELSE @LoaiS END, CASE WHEN @MoiTao = 1 THEN NULL ELSE @VaoCu END, CASE WHEN @MoiTao = 1 THEN NULL ELSE @RaCu END,
                @VaoMoi, @RaMoi, @LyS, @SauChi, LEFT(@u, 100), @TuLan);
        DECLARE @NdS NVARCHAR(MAX) = (SELECT Nd = N'Giờ chấm công ngày ' + CONVERT(VARCHAR(10), @NgS, 103) + N' đã được ' + @u + CASE WHEN @LoaiS = 'PHUCHOI' THEN N' phục hồi' ELSE N' sửa' END
                                                 + N': vào ' + ISNULL(CONVERT(VARCHAR(5), @VaoMoi, 108), N'—') + N', ra ' + ISNULL(CONVERT(VARCHAR(5), @RaMoi, 108), N'—') + N'. Lý do: ' + @LyS,
                                             Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @TkS, 'NHAC', N'Giờ chấm công đã được sửa', @NdS, N'/Home/Index?tab=congtoi', 'info', 0, 0, GETDATE(), LEFT(@u, 100), GETDATE());
        COMMIT;
        SELECT (SELECT CAST(@MoiId AS VARCHAR(36)) AS Id, CAST(@CcS AS VARCHAR(36)) AS CcId, CONVERT(VARCHAR(5), @VaoMoi, 108) AS GioVao, CONVERT(VARCHAR(5), @RaMoi, 108) AS GioRa, @SauChi AS SauChi
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 14/12 Đợt 4 ĐIỂM DANH THEO VAI TRÒ: NHẬT KÝ CHẤM CÔNG GỐC cho nhân sự / kế toán (chỉ đọc) ----------
       ctytd-nhatkygoc {Tu?, Den? (tối đa 31 ngày, mặc định đầu tháng → hôm nay), PhongBan?, TkId?, Kiem?}
       Mỗi người × ngày: từng lượt quẹt (máy chấm công CC_MAY_LUOTCHAM + điện thoại / từ xa / công tác / dự án CC_CONGTY_SUKIEN) kèm phương thức,
       giờ vào / ra bảng công (CHAMCONG), tổng giờ, đi muộn / về sớm / thiếu ra (CC_CONGTY_NGAY), tăng ca (HR_CONG_THANG.ChiTiet ot),
       đơn liên quan + trạng thái duyệt (bổ sung công / giải trình, nghỉ phép, làm tại nhà — có lý do), số lần sửa giờ.
       Quyền: dbo.fn_CC_XemGio_TatCa (ceo · Quản lý chấm công Sửa/Duyệt · Lương Xem · admin · uỷ quyền từ ceo) — người khác bị từ chối; {Kiem:1} chỉ trả {Co}. */
    IF @iLenh = 'ctytd-nhatkygoc'
    BEGIN
        DECLARE @NkCo BIT = dbo.fn_CC_XemGio_TatCa(@u);
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Kiem')), 0) = 1 BEGIN SELECT (SELECT @NkCo AS Co FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
        IF @NkCo = 0 THROW 51840, N'Nhật ký chấm công gốc chỉ dành cho nhân sự / kế toán / quản lý chấm công / ceo.', 1;
        DECLARE @NkDen DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Den')), @HomNay);
        IF @NkDen > @HomNay SET @NkDen = @HomNay;
        DECLARE @NkTu DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Tu')), DATEFROMPARTS(YEAR(@NkDen), MONTH(@NkDen), 1));
        IF @NkTu > @NkDen SET @NkTu = @NkDen;
        IF DATEDIFF(DAY, @NkTu, @NkDen) > 30 SET @NkTu = DATEADD(DAY, -30, @NkDen);
        DECLARE @NkPb NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.PhongBan'))), N''), @NkTk UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TkId'));
        DECLARE @NkDen1 DATETIME = DATEADD(DAY, 1, CAST(@NkDen AS DATETIME));

        DECLARE @NkD TABLE (TkId UNIQUEIDENTIFIER, Ngay DATE, PRIMARY KEY (TkId, Ngay));
        INSERT @NkD SELECT DISTINCT x.TkId, x.Ngay FROM (
            SELECT TaiKhoanId AS TkId, Ngay FROM dbo.CC_CONGTY_NGAY WHERE Ngay >= @NkTu AND Ngay <= @NkDen AND TrangThai <> 'NGAYNGHI'
            UNION SELECT NhanVienId, CAST(NgayThang AS DATE) FROM dbo.CHAMCONG WHERE NgayThang >= @NkTu AND NgayThang < @NkDen1 AND ISNULL(IsDeleted, 0) = 0 AND NhanVienId IS NOT NULL
            UNION SELECT TaiKhoanId, CAST(ThoiGian AS DATE) FROM dbo.CC_MAY_LUOTCHAM WHERE ThoiGian >= @NkTu AND ThoiGian < @NkDen1 AND TaiKhoanId IS NOT NULL
            UNION SELECT TaiKhoanId, Ngay FROM dbo.HR_CHAMCONG_BOSUNG WHERE Ngay >= @NkTu AND Ngay <= @NkDen) x
        WHERE (@NkTk IS NULL OR x.TkId = @NkTk);

        DECLARE @NkP TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(200), PhongBan NVARCHAR(300), MaNv NVARCHAR(100));
        INSERT @NkP SELECT a.Id, LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), ISNULL(pb.TenGoi, N'Chưa có phòng ban'), ISNULL(ns.MaNhanSu, a.UserName)
        FROM dbo.TAIKHOAN a LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = a.NhanSuId
        WHERE a.Id IN (SELECT DISTINCT TkId FROM @NkD) AND ISNULL(a.IsDeleted, 0) = 0;
        DELETE d FROM @NkD d WHERE NOT EXISTS (SELECT 1 FROM @NkP p WHERE p.TkId = d.TkId AND (@NkPb IS NULL OR p.PhongBan = @NkPb));

        -- tăng ca theo ngày (bảng công tháng HR_CONG_THANG.ChiTiet «ot», cùng số Sổ lương)
        DECLARE @NkOt TABLE (TkId UNIQUEIDENTIFIER, Ngay DATE, Ot DECIMAL(7, 2), PRIMARY KEY (TkId, Ngay));
        INSERT @NkOt SELECT h.TaiKhoanId, DATEADD(DAY, o.n - 1, DATEFROMPARTS(YEAR(h.Thang), MONTH(h.Thang), 1)), SUM(o.ot)
        FROM dbo.HR_CONG_THANG h CROSS APPLY OPENJSON(h.ChiTiet) WITH (n INT, ot DECIMAL(7, 2)) o
        WHERE h.Thang >= DATEFROMPARTS(YEAR(@NkTu), MONTH(@NkTu), 1) AND h.Thang <= @NkDen AND ISJSON(h.ChiTiet) = 1 AND o.ot > 0
          AND h.TaiKhoanId IN (SELECT DISTINCT TkId FROM @NkD)
        GROUP BY h.TaiKhoanId, DATEADD(DAY, o.n - 1, DATEFROMPARTS(YEAR(h.Thang), MONTH(h.Thang), 1));

        SELECT (SELECT CONVERT(VARCHAR(10), @NkTu, 23) AS Tu, CONVERT(VARCHAR(10), @NkDen, 23) AS Den,
                JSON_QUERY(ISNULL((SELECT DISTINCT p.PhongBan AS Ten FROM @NkP p ORDER BY p.PhongBan FOR JSON PATH), N'[]')) AS PhongBans,
                JSON_QUERY(ISNULL((
                    SELECT TOP 5000 CAST(d.TkId AS VARCHAR(36)) AS TkId, p.HoTen, p.PhongBan, p.MaNv, CONVERT(VARCHAR(10), d.Ngay, 23) AS Ngay,
                           CONVERT(VARCHAR(5), c.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), c.GioRa, 108) AS GioRa,
                           CASE WHEN c.GioRa > c.GioVao THEN CAST(DATEDIFF(MINUTE, c.GioVao, c.GioRa) / 60.0 AS DECIMAL(6, 2)) END AS SoGio,
                           n.TrangThai, n.Noi, n.DuAn, NULLIF(n.Muon, 0) AS Muon, NULLIF(n.VeSom, 0) AS VeSom, NULLIF(n.ThieuRa, 0) AS ThieuRa, ot.Ot,
                           lt.SoLuot, lt.Luot, lt.PhuongThuc,
                           CASE WHEN c.GhiChu LIKE N'%Bổ sung công%' THEN 1 ELSE 0 END AS TuBoSung,
                           (SELECT COUNT(*) FROM dbo.CC_CONGTY_SUAGIO g WHERE g.TaiKhoanId = d.TkId AND g.Ngay = d.Ngay) AS SoSua,
                           JSON_QUERY(ISNULL((SELECT Loai, TrangThai, LyDo FROM (
                                SELECT CASE b.Loai WHEN 'GIAITRINH' THEN N'Giải trình' WHEN 'QUENVAO' THEN N'Bổ sung giờ vào' WHEN 'QUENRA' THEN N'Bổ sung giờ ra' WHEN 'CONGTAC' THEN N'Công tác / gặp khách' ELSE N'Bổ sung công' END AS Loai,
                                       CASE b.TrangThai WHEN 1 THEN N'Đã duyệt' WHEN 9 THEN N'Từ chối' ELSE N'Chờ duyệt' END AS TrangThai, LEFT(b.LyDo, 300) AS LyDo
                                FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = d.TkId AND b.Ngay = d.Ngay
                                UNION ALL
                                SELECT N'Nghỉ phép', CASE np.TrangThaiDuyetId WHEN 2 THEN N'Đã duyệt' WHEN 3 THEN N'Không duyệt' WHEN 1 THEN N'Chờ duyệt' ELSE N'Chưa gửi' END, LEFT(np.LyDo, 300)
                                FROM dbo.NS_NGHIPHEP np WHERE np.UserId = d.TkId AND ISNULL(np.IsDeleted, 0) = 0 AND CAST(np.TuNgay AS DATE) <= d.Ngay AND CAST(ISNULL(np.DenNgay, np.TuNgay) AS DATE) >= d.Ngay
                                UNION ALL
                                SELECT N'Làm tại nhà', CASE w.TrangThaiDuyetId WHEN 2 THEN N'Đã duyệt' WHEN 3 THEN N'Không duyệt' WHEN 1 THEN N'Chờ duyệt' ELSE N'Chưa gửi' END, LEFT(w.LyDo, 300)
                                FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = d.TkId AND ISNULL(w.IsDeleted, 0) = 0 AND CAST(w.ThoiGian AS DATE) = d.Ngay) don FOR JSON PATH), N'[]')) AS Don
                    FROM @NkD d JOIN @NkP p ON p.TkId = d.TkId
                    LEFT JOIN dbo.CC_CONGTY_NGAY n ON n.TaiKhoanId = d.TkId AND n.Ngay = d.Ngay
                    LEFT JOIN @NkOt ot ON ot.TkId = d.TkId AND ot.Ngay = d.Ngay
                    OUTER APPLY (SELECT TOP 1 x.GioVao, x.GioRa, x.GhiChu FROM dbo.CHAMCONG x WHERE x.NhanVienId = d.TkId AND CAST(x.NgayThang AS DATE) = d.Ngay AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY x.GioVao) c
                    OUTER APPLY (SELECT COUNT(*) AS SoLuot,
                                        STRING_AGG(CONVERT(VARCHAR(5), l.Gio, 108) + N' ' + l.Nguon + ISNULL(N' (' + CASE l.Loai WHEN 'VAO' THEN N'vào' WHEN 'RA' THEN N'ra' END + N')', N''), N' · ') WITHIN GROUP (ORDER BY l.Gio) AS Luot,
                                        (SELECT STRING_AGG(z.Nguon, N', ') FROM (SELECT DISTINCT l2.Nguon FROM (
                                            SELECT N'Máy chấm công' AS Nguon FROM dbo.CC_MAY_LUOTCHAM m WHERE m.TaiKhoanId = d.TkId AND m.ThoiGian >= d.Ngay AND m.ThoiGian < DATEADD(DAY, 1, CAST(d.Ngay AS DATETIME))
                                            UNION ALL SELECT CASE s.Kieu WHEN 'WFH' THEN N'Từ xa' WHEN 'CONGTAC' THEN N'Công tác' WHEN 'DUAN' THEN N'Dự án' ELSE N'Điện thoại' END FROM dbo.CC_CONGTY_SUKIEN s WHERE s.TaiKhoanId = d.TkId AND s.Ngay = d.Ngay) l2) z) AS PhuongThuc
                                 FROM (SELECT m.ThoiGian AS Gio, N'Máy' AS Nguon, CAST(NULL AS VARCHAR(5)) AS Loai FROM dbo.CC_MAY_LUOTCHAM m
                                       WHERE m.TaiKhoanId = d.TkId AND m.ThoiGian >= d.Ngay AND m.ThoiGian < DATEADD(DAY, 1, CAST(d.Ngay AS DATETIME))
                                       UNION ALL
                                       SELECT s.ThoiGian, CASE s.Kieu WHEN 'WFH' THEN N'Từ xa' WHEN 'CONGTAC' THEN N'Công tác' WHEN 'DUAN' THEN N'Dự án' ELSE N'Điện thoại' END, s.Loai
                                       FROM dbo.CC_CONGTY_SUKIEN s WHERE s.TaiKhoanId = d.TkId AND s.Ngay = d.Ngay) l) lt
                    ORDER BY p.PhongBan, p.HoTen, d.Ngay FOR JSON PATH), N'[]')) AS Ds
               FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    ;THROW 51800, N'Lệnh không hợp lệ.', 1;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CC_DiemDanh_HomNay
    @iLenh VARCHAR(40),
    @iJson NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N''))), @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @MeId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
    DECLARE @CeoId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE LOWER(UserName) = N'ceo' AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
    DECLARE @Xem BIT = CASE WHEN @u = N'he-thong:nhac' THEN 1 ELSE dbo.fn_CC_DDHN_CoQuyen(@u) END;
    DECLARE @QuanLy BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR (@MeId IS NOT NULL AND dbo.fn_HT_UYQUYEN_LaQuanTri(@MeId) = 1) THEN 1 ELSE 0 END;

    /* ---------- ddhn-quyen: FE hiện / ẩn biểu tượng (không lỗi) ---------- */
    IF @iLenh = 'ddhn-quyen'
    BEGIN
        SELECT (SELECT CAST(CASE WHEN @MeId IS NULL THEN 0 ELSE @Xem END AS BIT) AS Xem, @QuanLy AS QuanLy, CAST(dbo.fn_HT_LaCeoDonVi(@u) AS BIT) AS LaCeo
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ddhn-tongquan / ddhn-nhac: tính số liệu ---------- */
    IF @iLenh IN ('ddhn-tongquan', 'ddhn-nhac')
    BEGIN
        IF @iLenh = 'ddhn-nhac' AND @u <> N'he-thong:nhac' THROW 51960, N'Lệnh dành cho hệ thống.', 1;
        IF @Xem = 0 THROW 51961, N'Chỉ ceo hoặc người được ceo uỷ quyền xem «Điểm danh hôm nay».', 1;
        DECLARE @Ngay DATE = CASE WHEN @iLenh = 'ddhn-nhac' THEN @HomNay ELSE ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay) END;
        IF @Ngay > @HomNay SET @Ngay = @HomNay;
        IF @Ngay < DATEADD(DAY, -31, @HomNay) THROW 51962, N'Chỉ xem được 31 ngày gần đây.', 1;

        -- (1) nhân viên công ty: dùng kết quả ngày của màn «Hôm nay» (tính lại hôm nay khi bản lưu cũ hơn 3 phút; ngày trước chưa có thì tính)
        DECLARE @Tinh DATETIME = (SELECT MIN(NgayTinh) FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @Ngay);
        IF @Tinh IS NULL OR (@Ngay = @HomNay AND @Tinh < DATEADD(MINUTE, -3, GETDATE()))
           OR EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUAGIO sg WHERE sg.Ngay = @Ngay AND sg.NgaySua >= @Tinh)   -- DDHN-SUA-1512: vừa sửa giờ tay → tính lại ngay
        BEGIN
            DECLARE @jN NVARCHAR(100) = N'{"Ngay":"' + CONVERT(VARCHAR(10), @Ngay, 23) + N'"}';
            BEGIN TRY
                EXEC dbo.sp_CC_CongTy_TheoDoi @iLenh = 'ctytd-chotngay', @iJson = @jN, @iNguoi = N'he-thong:nhac';
            END TRY
            BEGIN CATCH
                IF XACT_STATE() <> 0 ROLLBACK;
                IF NOT EXISTS (SELECT 1 FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @Ngay) THROW;   -- không có bản cũ để dùng → báo lỗi
            END CATCH
            SET @Tinh = (SELECT MIN(NgayTinh) FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @Ngay);
        END

        DECLARE @Cty TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(200), PhongBan NVARCHAR(300), TrangThai VARCHAR(10), Nhom VARCHAR(5),
                            GioVao VARCHAR(5), GioRa VARCHAR(5), Muon INT, Noi VARCHAR(5), DuAn NVARCHAR(200), Sdt NVARCHAR(50),
                            KhongBb BIT NOT NULL DEFAULT 0, LamNgayNghi BIT NOT NULL DEFAULT 0);
        INSERT @Cty (TkId, HoTen, PhongBan, TrangThai, Nhom, GioVao, GioRa, Muon, Noi, DuAn, Sdt)
        SELECT n.TaiKhoanId, n.HoTen, n.PhongBan, n.TrangThai,
               CASE WHEN n.TrangThai IN ('VAO', 'DU') THEN 'DA' WHEN n.TrangThai = 'CHUA' THEN 'CHUA' WHEN n.TrangThai = 'CHOMAY' THEN 'MAY'
                    WHEN n.TrangThai = 'NGAYNGHI' THEN 'LICH' ELSE 'NGHI' END,
               n.GioVao, n.GioRa, n.Muon, CASE WHEN n.Noi = 'MAY' THEN 'CTY' ELSE n.Noi END, n.DuAn, t.SoDienThoai
        FROM dbo.CC_CONGTY_NGAY n
        JOIN dbo.TAIKHOAN a ON a.Id = n.TaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
        LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NsId
        WHERE n.Ngay = @Ngay
          AND n.TaiKhoanId NOT IN (SELECT TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds());   -- 14/12/2026 miễn điểm danh (CC_MIEN_DIEMDANH) — ẩn cả ngày đã lưu trước khi bật
        -- 13/12 (chủ dự án «thấy 3 người điểm danh nhưng chỉ báo 1»): người KHÔNG bắt buộc chấm công (hồ sơ IsChamCong = 0 / thời vụ) không có trong
        -- danh sách màn «Hôm nay» nhưng VẪN CHẤM ngày xem → tính «đã điểm danh» (KhongBb = 1), không bao giờ là «chưa». Chỉ thêm ở bảng này, màn khác không đổi.
        INSERT @Cty (TkId, HoTen, PhongBan, TrangThai, Nhom, GioVao, GioRa, Muon, Noi, DuAn, Sdt, KhongBb)
        SELECT a.Id, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten)))),
               (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)),
               CASE WHEN c.GioRa IS NULL THEN 'VAO' ELSE 'DU' END, 'DA',
               CONVERT(VARCHAR(5), c.GioVao, 108), CONVERT(VARCHAR(5), c.GioRa, 108), 0,
               CASE WHEN c.GhiChu LIKE N'%làm từ xa%' THEN 'WFH' WHEN c.GhiChu LIKE N'%công tác%' THEN 'CT'
                    WHEN ISNULL(c.IsChamCongTaiHienTruong, 0) = 1 OR c.GhiChu LIKE N'%hiện trường%' THEN 'HT' ELSE 'CTY' END,
               NULL, t.SoDienThoai, 1
        FROM dbo.TAIKHOAN a
        CROSS APPLY (SELECT TOP 1 x.GioVao, x.GioRa, x.GhiChu, x.IsChamCongTaiHienTruong FROM dbo.CHAMCONG x
                     WHERE x.NhanVienId = a.Id AND x.NgayThang >= @Ngay AND x.NgayThang < DATEADD(DAY, 1, @Ngay) AND ISNULL(x.IsDeleted, 0) = 0 AND x.GioVao IS NOT NULL
                     ORDER BY x.GioVao) c
        LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin')
          AND NOT EXISTS (SELECT 1 FROM @Cty z WHERE z.TkId = a.Id)
          AND a.Id NOT IN (SELECT TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds());   -- 14/12/2026 miễn điểm danh (CC_MIEN_DIEMDANH)

        /* 15/12/2026 DDHN-TP-1512 (chủ dự án «hiển thị điểm danh cả trưởng phòng»): trưởng phòng / người quản lý trực tiếp có hồ sơ không bắt buộc chấm công
           (IsChamCong = 0) trước đây chỉ có tên vào ngày họ có chấm → nay luôn có tên, trạng thái cùng quy tắc màn «Hôm nay».
           CHỈ HIỂN THỊ ở bảng này: không ghi CC_CONGTY_NGAY, không nhắc người đó, không trừ điểm, không đổi cờ hồ sơ / lương.
           Ngày đã qua mà không có dữ liệu thì không đưa vào (tránh ghi «Vắng chưa giải trình» cho người không bắt buộc chấm). */
        DECLARE @TpMay BIT = CASE WHEN (SELECT COUNT(*) FROM dbo.CHAMCONG x WHERE x.NgayThang >= @Ngay AND x.NgayThang < DATEADD(DAY, 1, @Ngay) AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL
                                          AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0 AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Bổ sung công%' AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Sửa giờ%') >= 3 THEN 1 ELSE 0 END;
        DECLARE @TpNghi BIT = CASE WHEN (SELECT HeSo FROM dbo.fn_CC_CongTy_LichNgay(@Ngay)) = 0 THEN 1 ELSE 0 END;
        INSERT @Cty (TkId, HoTen, PhongBan, TrangThai, Nhom, Muon, Noi, DuAn, Sdt, KhongBb)
        SELECT z.Id, z.HoTen, z.PhongBan, z.Tt,
               CASE z.Tt WHEN 'DU' THEN 'DA' WHEN 'CHUA' THEN 'CHUA' WHEN 'CHOMAY' THEN 'MAY' WHEN 'NGAYNGHI' THEN 'LICH' ELSE 'NGHI' END,
               0, CASE WHEN z.Tt = 'DU' THEN 'DA' END, z.DuAn, z.Sdt, 1
        FROM (SELECT a.Id, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), a.UserName) AS HoTen,
                     (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)) AS PhongBan,
                     da.Ma AS DuAn, t.SoDienThoai AS Sdt,
                     CASE WHEN da.Ma IS NOT NULL THEN 'DU' WHEN np.TrangThaiDuyetId = 2 THEN 'NGHI' WHEN wf.Id IS NOT NULL THEN 'WFH' WHEN np.Id IS NOT NULL THEN 'XINNGHI'
                          WHEN @TpNghi = 1 THEN 'NGAYNGHI'
                          WHEN @TpMay = 0 AND EXISTS (SELECT 1 FROM dbo.CHAMCONG x WHERE x.NhanVienId = a.Id AND x.NgayThang >= DATEADD(DAY, -14, @Ngay) AND x.NgayThang < @Ngay
                                                        AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0) THEN 'CHOMAY'
                          ELSE 'CHUA' END AS Tt
              FROM dbo.TAIKHOAN a
              JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
              CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @Ngay, @Ngay) lk
              OUTER APPLY (SELECT TOP 1 ISNULL(NULLIF(q.MaDuAn, N''), q.TenDuAn) AS Ma
                           FROM (SELECT l.DuAnId FROM dbo.CL_CHAMNHANH_LOG l WHERE l.NhanSuId = t.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')
                                 UNION ALL SELECT dd.DuAnId FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.NhanSuId = t.Id AND dd.Ngay = @Ngay AND RTRIM(dd.TrangThai) IN ('CM', 'M', 'NN')) s
                           JOIN dbo.DUAN_QUANLYDUAN q ON q.Id = s.DuAnId) da
              OUTER APPLY (SELECT TOP 1 n.Id, n.TrangThaiDuyetId FROM dbo.NS_NGHIPHEP n WHERE n.UserId = a.Id AND ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (1, 2)
                             AND CAST(n.TuNgay AS DATE) <= @Ngay AND CAST(ISNULL(n.DenNgay, n.TuNgay) AS DATE) >= @Ngay ORDER BY n.TrangThaiDuyetId DESC) np
              OUTER APPLY (SELECT TOP 1 w.Id FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = a.Id AND ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId = 2 AND CAST(w.ThoiGian AS DATE) = @Ngay) wf
              WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin') AND lk.CoLam = 1
                AND (dbo.fn_HR_LaLanhDao(t.ChucVuId) = 1
                     OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN nv WHERE nv.NguoiQuanLyId = a.Id AND nv.Id <> a.Id AND ISNULL(nv.IsDeleted, 0) = 0 AND ISNULL(nv.IsActived, 1) = 1))
                AND NOT EXISTS (SELECT 1 FROM @Cty c0 WHERE c0.TkId = a.Id)
                AND a.Id NOT IN (SELECT TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds())) z
        WHERE NOT (z.Tt = 'CHUA' AND @Ngay < @HomNay);

        -- (2) dự án đang làm: chưa kết thúc, có chấm công trong 7 ngày qua (tính đến ngày xem)
        DECLARE @Tu DATE = DATEADD(DAY, -7, @Ngay);
        DECLARE @Da TABLE (DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, PRIMARY KEY (DuAnId, NhanSuId));   -- có điểm danh / chấm công ngày xem
        INSERT @Da
        SELECT DISTINCT x.DuAnId, x.NhanSuId FROM (
            SELECT g.DuAnId, g.NhanSuId FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.Ngay = @Ngay AND g.NhanSuId IS NOT NULL
            UNION ALL SELECT l.DuAnId, l.NhanSuId FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA') AND l.NhanSuId IS NOT NULL
            UNION ALL SELECT dd.DuAnId, dd.NhanSuId FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.Ngay = @Ngay AND RTRIM(dd.TrangThai) IN ('CM', 'M', 'NN')
            UNION ALL SELECT c.DuAnId, c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c
                      WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Ngay AND c.NgayChamCong < DATEADD(DAY, 1, @Ngay) AND c.NhanSuId IS NOT NULL) x
        WHERE x.DuAnId IS NOT NULL;

        DECLARE @DuAn TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Ma NVARCHAR(200), Ten NVARCHAR(1000));
        INSERT @DuAn
        SELECT da.Id, da.MaDuAn, da.TenDuAn
        FROM dbo.DUAN_QUANLYDUAN da
        WHERE ISNULL(da.IsDeleted, 0) = 0 AND ISNULL(da.TrangThaiDuAnId, 0) <> 6
          AND (EXISTS (SELECT 1 FROM @Da d WHERE d.DuAnId = da.Id)
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = da.Id AND g.Ngay >= @Tu AND g.Ngay <= @Ngay)
               OR EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = da.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Tu AND c.NgayChamCong < DATEADD(DAY, 1, @Ngay))
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = da.Id AND dd.Ngay >= @Tu AND dd.Ngay <= @Ngay));

        DECLARE @Nl TABLE (DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), Sdt NVARCHAR(50), TenTo NVARCHAR(300), Nhom VARCHAR(5), GioVao VARCHAR(5),
                           GioRa VARCHAR(5), ChoDuyet BIT NOT NULL DEFAULT 0, Nguon VARCHAR(5), CanhBao NVARCHAR(300),   -- 13/12 tối: giờ ra + người đăng ký mới + nguồn
                           PRIMARY KEY (DuAnId, NhanSuId));
        INSERT @Nl (DuAnId, NhanSuId, HoTen, Sdt, TenTo, Nhom)
        SELECT p.Id, nl.NhanSuId, t.HoTen, t.SoDienThoai, pb.TenGoi,
               CASE WHEN EXISTS (SELECT 1 FROM @Da d WHERE d.DuAnId = p.Id AND d.NhanSuId = nl.NhanSuId) THEN 'DA'
                    WHEN RTRIM(dd.TrangThai) IN ('V', 'P') THEN 'NGHI' ELSE 'CHUA' END
        FROM @DuAn p
        CROSS APPLY dbo.fn_CL_CHAMNHANH_NhanLuc(p.Id, @Ngay) nl
        JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId)
        LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = p.Id AND dd.Ngay = @Ngay AND dd.NhanSuId = nl.NhanSuId
        WHERE ISNULL(nl.Khoi, '') <> 'CHINHTHUC'
           OR EXISTS (SELECT 1 FROM @Da d WHERE d.DuAnId = p.Id AND d.NhanSuId = nl.NhanSuId);
        -- người có chấm công dự án nhưng không nằm trong nhân lực (thêm nhanh tại chỗ) vẫn tính đã điểm danh
        INSERT @Nl (DuAnId, NhanSuId, HoTen, Sdt, TenTo, Nhom)
        SELECT d.DuAnId, d.NhanSuId, t.HoTen, t.SoDienThoai, NULL, 'DA'
        FROM @Da d JOIN @DuAn p ON p.Id = d.DuAnId JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId
        WHERE NOT EXISTS (SELECT 1 FROM @Nl n WHERE n.DuAnId = d.DuAnId AND n.NhanSuId = d.NhanSuId);
        -- 13/12 tối: người đăng ký mới (quét QR, chưa duyệt thành hồ sơ — NhanSuId NULL) vẫn là đã điểm danh; Id = DangKyId
        INSERT @Nl (DuAnId, NhanSuId, HoTen, Sdt, TenTo, Nhom, ChoDuyet)
        SELECT x.DuAnId, x.DangKyId, k.HoTen, k.SDT, NULL, 'DA', 1
        FROM (SELECT g.DuAnId, g.DangKyId FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.Ngay = @Ngay AND g.NhanSuId IS NULL AND g.DangKyId IS NOT NULL
              UNION SELECT l.DuAnId, l.DangKyId FROM dbo.CL_CHAMNHANH_LOG l
                    WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA') AND l.NhanSuId IS NULL AND l.DangKyId IS NOT NULL) x
        JOIN @DuAn p ON p.Id = x.DuAnId
        JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = x.DangKyId
        WHERE NOT EXISTS (SELECT 1 FROM @Nl n WHERE n.DuAnId = x.DuAnId AND (n.NhanSuId = x.DangKyId OR n.NhanSuId = k.NhanSuId));
        -- giờ vào / ra: bản ngày CL_CHAMNHANH_NGAY (đã hậu kiểm) trước, thiếu thì lấy lượt quét VAO / RA
        UPDATE n SET GioVao = COALESCE(CONVERT(VARCHAR(5), g.Vao, 108), CONVERT(VARCHAR(5), l.Vao, 108)),
                     GioRa  = COALESCE(CONVERT(VARCHAR(5), g.Ra, 108), CONVERT(VARCHAR(5), l.Ra, 108)),
                     CanhBao = g.CanhBao,
                     Nguon = CASE WHEN g.Vao IS NOT NULL OR l.Vao IS NOT NULL OR g.Co = 1 THEN 'QR'
                                  WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = n.DuAnId AND dd.Ngay = @Ngay AND dd.NhanSuId = n.NhanSuId
                                                 AND RTRIM(dd.TrangThai) IN ('CM', 'M', 'NN')) THEN 'QL'
                                  ELSE 'CC' END
        FROM @Nl n
        OUTER APPLY (SELECT MIN(g.GioVao) AS Vao, MAX(g.GioRa) AS Ra, MAX(g.CanhBao) AS CanhBao, CASE WHEN COUNT(*) > 0 THEN 1 ELSE 0 END AS Co
                     FROM dbo.CL_CHAMNHANH_NGAY g
                     WHERE g.DuAnId = n.DuAnId AND g.Ngay = @Ngay AND (g.NhanSuId = n.NhanSuId OR (n.ChoDuyet = 1 AND g.DangKyId = n.NhanSuId))) g
        OUTER APPLY (SELECT MIN(CASE WHEN l.Loai = 'VAO' THEN l.ThoiGian END) AS Vao, MAX(CASE WHEN l.Loai = 'RA' THEN l.ThoiGian END) AS Ra
                     FROM dbo.CL_CHAMNHANH_LOG l
                     WHERE l.DuAnId = n.DuAnId AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')
                       AND (l.NhanSuId = n.NhanSuId OR (n.ChoDuyet = 1 AND l.DangKyId = n.NhanSuId))) l
        WHERE n.Nhom = 'DA';
        DELETE p FROM @DuAn p WHERE NOT EXISTS (SELECT 1 FROM @Nl n WHERE n.DuAnId = p.Id);   -- dự án không còn nhân lực thời vụ

        DECLARE @HeSoNgay DECIMAL(4, 2), @TenNgayNghi NVARCHAR(200);
        SELECT @HeSoNgay = HeSo, @TenNgayNghi = TenNghi FROM dbo.fn_CC_CongTy_LichNgay(@Ngay);
        -- 13/12: ngày nghỉ theo lịch → ai chấm là «làm ngày nghỉ», không tính đi muộn
        IF ISNULL(@HeSoNgay, 1) = 0 UPDATE @Cty SET Muon = 0, LamNgayNghi = 1 WHERE Nhom = 'DA';
        DECLARE @CtyDa INT = (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'DA'), @CtyChua INT = (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'CHUA'),
                @CtyMay INT = (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'MAY'), @CtyNghi INT = (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'NGHI'),
                @DaDa INT = (SELECT COUNT(*) FROM @Nl WHERE Nhom = 'DA'), @DaChua INT = (SELECT COUNT(*) FROM @Nl WHERE Nhom = 'CHUA'),
                @DaNghi INT = (SELECT COUNT(*) FROM @Nl WHERE Nhom = 'NGHI'), @SoDuAn INT = (SELECT COUNT(*) FROM @DuAn),
                @DuAnChua INT = (SELECT COUNT(DISTINCT DuAnId) FROM @Nl WHERE Nhom = 'CHUA');

        /* ---------- ddhn-nhac: chuông tổng hợp cho ceo + người được uỷ quyền ---------- */
        IF @iLenh = 'ddhn-nhac'
        BEGIN
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE((SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'CC_DDHN_NHAC'), '$.Bat')), 1) = 0 RETURN;
            IF @HeSoNgay = 0 AND @DaDa = 0 AND @CtyDa = 0 RETURN;   -- ngày nghỉ theo lịch, không ai đi làm
            DECLARE @CaBd TIME = (SELECT TOP 1 CAST(ThoiGianBatDau AS TIME) FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL ORDER BY ThoiGianBatDau),
                    @CaKt TIME = (SELECT TOP 1 CAST(ThoiGianKetThuc AS TIME) FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL ORDER BY ThoiGianBatDau);
            DECLARE @Bay TIME = CAST(GETDATE() AS TIME);
            IF @Bay < DATEADD(MINUTE, 60, ISNULL(@CaBd, '08:00')) OR @Bay > ISNULL(@CaKt, '17:30') RETURN;
            DECLARE @Khoa NVARCHAR(40) = N'DDHN|' + CONVERT(VARCHAR(10), @Ngay, 23);
            DECLARE @TieuDe NVARCHAR(300) = LEFT(N'Điểm danh hôm nay: công ty ' + CAST(@CtyDa AS NVARCHAR(10)) + N'/' + CAST(@CtyDa + @CtyChua + @CtyMay AS NVARCHAR(10))
                                                + N' đã chấm · ' + CAST(@SoDuAn AS NVARCHAR(10)) + N' dự án ' + CAST(@DaDa AS NVARCHAR(10)) + N'/' + CAST(@DaDa + @DaChua AS NVARCHAR(10)) + N' người', 300);
            DECLARE @Nd NVARCHAR(MAX) = (SELECT Nd = N'Cập nhật ' + CONVERT(VARCHAR(5), GETDATE(), 108) + N' ' + CONVERT(VARCHAR(10), @Ngay, 103)
                                                   + N'. Nhân viên công ty: ' + CAST(@CtyDa AS NVARCHAR(10)) + N' đã chấm, ' + CAST(@CtyChua AS NVARCHAR(10)) + N' chưa chấm'
                                                   + CASE WHEN @CtyMay > 0 THEN N', ' + CAST(@CtyMay AS NVARCHAR(10)) + N' chờ dữ liệu máy chấm công' ELSE N'' END
                                                   + CASE WHEN @CtyNghi > 0 THEN N', ' + CAST(@CtyNghi AS NVARCHAR(10)) + N' nghỉ / có đơn' ELSE N'' END
                                                   + N'. Dự án: ' + CAST(@SoDuAn AS NVARCHAR(10)) + N' dự án đang làm, ' + CAST(@DaDa AS NVARCHAR(10)) + N' người đã điểm danh, '
                                                   + CAST(@DaChua AS NVARCHAR(10)) + N' người chưa' + CASE WHEN @DuAnChua > 0 THEN N' (ở ' + CAST(@DuAnChua AS NVARCHAR(10)) + N' dự án)' ELSE N'' END
                                                   + N'. Bấm để xem ai chưa điểm danh.',
                                                Kieu = 'MOTLAN', Khoa = @Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            DECLARE @Nhan TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
            INSERT @Nhan SELECT DISTINCT x.Id FROM (
                SELECT a.Id FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND dbo.fn_HT_LaCeoDonVi(a.UserName) = 1
                UNION ALL
                SELECT U.NguoiNhanId FROM dbo.fn_HT_UYQUYEN_HieuLuc() U JOIN dbo.TAIKHOAN a ON a.Id = U.NguoiUyQuyenId
                WHERE dbo.fn_HT_LaCeoDonVi(a.UserName) = 1
                  AND (U.ToanBo = 1 OR EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN_PHAMVI P WHERE P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay' AND P.IsXem = 1))) x;
            -- chuông đã có hôm nay, chưa đọc → cập nhật số mới (không chồng chuông)
            UPDATE b SET TieuDe = @TieuDe, NoiDung = @Nd, MucDo = CASE WHEN @CtyChua + @DaChua > 0 THEN 'warn' ELSE 'info' END
            FROM dbo.DUAN_THONGBAO_NHACVIEC b JOIN @Nhan r ON r.UserId = b.UserId
            WHERE b.LoaiNhac = 'NHAC' AND b.NguoiTao = N'he-thong:ddhn' AND b.NgayNhac >= @Ngay AND JSON_VALUE(b.NoiDung, '$.Khoa') = @Khoa AND ISNULL(b.DaDoc, 0) = 0 AND ISNULL(b.DaAn, 0) = 0;
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', r.UserId, 'NHAC', @TieuDe, @Nd, N'/Home/Index?sbddhn=1',
                   CASE WHEN @CtyChua + @DaChua > 0 THEN 'warn' ELSE 'info' END, 0, 0, GETDATE(), N'he-thong:ddhn', GETDATE()
            FROM @Nhan r
            WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = r.UserId AND b.LoaiNhac = 'NHAC' AND b.NguoiTao = N'he-thong:ddhn'
                              AND b.NgayNhac >= @Ngay AND JSON_VALUE(b.NoiDung, '$.Khoa') = @Khoa);
            RETURN;
        END

        /* ---------- ddhn-tongquan ---------- */
        /* 14/12 XEMGIO-1412: giờ vào / ra + muộn của từng người chỉ cho người được xem (fn_CC_XemGio_TatCa / fn_CC_XemGio_Ds), còn lại chỉ trạng thái */
        DECLARE @XgTat BIT = dbo.fn_CC_XemGio_TatCa(@u);
        DECLARE @XgTk TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY); DECLARE @XgNs TABLE (NsId UNIQUEIDENTIFIER PRIMARY KEY);
        IF @XgTat = 0
        BEGIN
            DECLARE @XgD TABLE (TkId UNIQUEIDENTIFIER, NsId UNIQUEIDENTIFIER);
            INSERT @XgD SELECT TkId, NsId FROM dbo.fn_CC_XemGio_Ds(@u);
            INSERT @XgTk SELECT DISTINCT TkId FROM @XgD WHERE TkId IS NOT NULL;
            INSERT @XgNs SELECT DISTINCT NsId FROM @XgD WHERE NsId IS NOT NULL;
        END
        /* 15/12/2026 DDHN-SUA-1512 (chủ dự án «trưởng phòng có thể cập nhật được cho các bạn theo thực tế»): cờ CoSua — đúng quy tắc quyền của ctytd-suagio
           (QUYEN-SUAGIO-1512: ceo hoặc chức năng «Chấm công · Sửa giờ của nhân viên»; không tự sửa của mình). Ghi vẫn qua ctytd-suagio, máy chủ kiểm lại. */
        DECLARE @LaCeoSg BIT = dbo.fn_HT_LaCeoDonVi(@u);
        DECLARE @SuaAllSg BIT = CASE WHEN @LaCeoSg = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcong_suagiocontroller') & 1 = 1 THEN 1 ELSE 0 END;
        DECLARE @KhoaSg BIT = CASE WHEN @LaCeoSg = 0 AND dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@Ngay), MONTH(@Ngay)) = 1 THEN 1
                                   WHEN @SuaAllSg = 0 AND dbo.fn_CC_BangCong_KhoaHan(@Ngay) = 1 THEN 1 ELSE 0 END;
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, @XgTat AS XemGioTatCa, CONVERT(VARCHAR(16), @Tinh, 120) AS LucTinh, @HeSoNgay AS HeSoNgay, @TenNgayNghi AS TenNgayNghi,
                       @QuanLy AS QuanLy,
                       JSON_QUERY((SELECT @CtyDa + @CtyChua + @CtyMay + @CtyNghi AS Tong, @CtyDa AS Da, @CtyChua AS Chua, @CtyMay AS ChoMay, @CtyNghi AS Nghi,
                                          (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'LICH') AS NgayNghi, (SELECT COUNT(*) FROM @Cty WHERE Muon > 0) AS DiMuon,
                                          (SELECT COUNT(*) FROM @Cty WHERE KhongBb = 1) AS KhongBb, (SELECT COUNT(*) FROM @Cty WHERE LamNgayNghi = 1) AS LamNgayNghi
                                   FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Cty,
                       JSON_QUERY(ISNULL((SELECT CAST(c.TkId AS VARCHAR(36)) AS Id, c.HoTen, ISNULL(c.PhongBan, N'Chưa có phòng ban') AS PhongBan, c.TrangThai, c.Nhom,
                                                 CASE WHEN x.Xg = 1 THEN c.GioVao END AS GioVao, CASE WHEN x.Xg = 1 THEN c.GioRa END AS GioRa, CASE WHEN x.Xg = 1 THEN c.Muon END AS Muon,
                                                 c.Noi, c.DuAn, c.Sdt, c.KhongBb, c.LamNgayNghi, x.Xg AS XemGio,
                                                 CAST(CASE WHEN @KhoaSg = 0 AND x.Xg = 1 AND ISNULL(c.Noi, '') <> 'DA' AND (c.TkId <> @MeId OR @LaCeoSg = 1)
                                                                AND @SuaAllSg = 1 THEN 1 ELSE 0 END AS BIT) AS CoSua,
                                                 (SELECT COUNT(*) FROM dbo.CC_CONGTY_SUAGIO sg WHERE sg.TaiKhoanId = c.TkId AND sg.Ngay = @Ngay) AS DaSua
                                          FROM @Cty c
                                          CROSS APPLY (SELECT CAST(CASE WHEN @XgTat = 1 OR c.TkId = @MeId OR EXISTS (SELECT 1 FROM @XgTk g WHERE g.TkId = c.TkId) THEN 1 ELSE 0 END AS BIT) AS Xg) x
                                          ORDER BY CASE Nhom WHEN 'CHUA' THEN 0 WHEN 'MAY' THEN 1 WHEN 'NGHI' THEN 2 WHEN 'DA' THEN 3 ELSE 4 END, PhongBan, HoTen FOR JSON PATH), N'[]')) AS CtyDs,
                       JSON_QUERY((SELECT @SoDuAn AS SoDuAn, @DuAnChua AS DuAnChua, @DaDa + @DaChua + @DaNghi AS Tong, @DaDa AS Da, @DaChua AS Chua, @DaNghi AS Nghi
                                   FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DuAnThe,
                       JSON_QUERY(ISNULL((SELECT CAST(p.Id AS VARCHAR(36)) AS Id, p.Ma, p.Ten,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id) AS NhanLuc,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'DA') AS Da,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'CHUA') AS Chua,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'NGHI') AS Nghi,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'DA' AND n.GioVao IS NOT NULL AND n.GioRa IS NULL) AS ChuaRa,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.ChoDuyet = 1) AS ChoDuyet,
                                                 -- 13/12 tối (bản 2): người quản lý chấm công dự án còn hiệu lực ngày xem (★ = người phụ trách chính, Cap > 0 = uỷ quyền)
                                                 JSON_QUERY(ISNULL((SELECT t.HoTen, t.SoDienThoai AS Sdt,
                                                                           CAST(MAX(CASE WHEN c.DuAnId IS NOT NULL THEN 1 ELSE 0 END) AS BIT) AS Chinh,
                                                                           CAST(MIN(CASE WHEN ISNULL(q.Cap, 0) > 0 THEN 1 ELSE 0 END) AS BIT) AS UyQuyen
                                                                    FROM dbo.CL_CHAMNHANH_QUANLY q
                                                                    JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                                                                    LEFT JOIN dbo.CL_DUAN_CC_CHINH c ON c.DuAnId = p.Id
                                                                         AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN tk WHERE tk.Id = c.TaiKhoanId AND tk.NhanSuId = q.NhanSuId)
                                                                    WHERE q.DuAnId = p.Id AND q.TrangThai = 1
                                                                      AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @Ngay) = 1)
                                                                    GROUP BY t.Id, t.HoTen, t.SoDienThoai
                                                                    ORDER BY MAX(CASE WHEN c.DuAnId IS NOT NULL THEN 1 ELSE 0 END) DESC, MIN(ISNULL(q.Cap, 0)), t.HoTen FOR JSON PATH), N'[]')) AS QuanLy,
                                                 JSON_QUERY(ISNULL((SELECT CAST(n.NhanSuId AS VARCHAR(36)) AS Id, n.HoTen, n.Sdt, n.TenTo, n.Nhom,
                                                                           CASE WHEN x.Xg = 1 THEN n.GioVao END AS GioVao, CASE WHEN x.Xg = 1 THEN n.GioRa END AS GioRa,
                                                                           n.ChoDuyet, n.Nguon, CASE WHEN x.Xg = 1 THEN n.CanhBao END AS CanhBao, x.Xg AS XemGio
                                                                    FROM @Nl n
                                                                    CROSS APPLY (SELECT CAST(CASE WHEN @XgTat = 1 OR EXISTS (SELECT 1 FROM @XgNs g WHERE g.NsId = n.NhanSuId) THEN 1 ELSE 0 END AS BIT) AS Xg) x
                                                                    WHERE n.DuAnId = p.Id
                                                                    ORDER BY CASE n.Nhom WHEN 'CHUA' THEN 0 WHEN 'NGHI' THEN 1 ELSE 2 END, n.TenTo, n.HoTen FOR JSON PATH), N'[]')) AS Ds
                                          FROM @DuAn p
                                          ORDER BY (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'CHUA') DESC, p.Ma FOR JSON PATH), N'[]')) AS DuAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- UỶ QUYỀN XEM (ceo; admin thay mặt ceo) — ghi vào bảng uỷ quyền sẵn có ---------- */
    IF @iLenh IN ('ddhn-uq-ds', 'ddhn-uq-tim', 'ddhn-uq-luu', 'ddhn-uq-thuhoi')
    BEGIN
        IF @QuanLy = 0 OR @MeId IS NULL THROW 51963, N'Chỉ ceo (hoặc admin thay mặt ceo) uỷ quyền xem «Điểm danh hôm nay».', 1;
        IF @CeoId IS NULL THROW 51964, N'Không tìm thấy tài khoản ceo đang hoạt động.', 1;

        IF @iLenh = 'ddhn-uq-tim'
        BEGIN
            DECLARE @q NVARCHAR(200) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Q'), N'')));
            SELECT ISNULL((SELECT TOP 20 CAST(a.Id AS VARCHAR(36)) AS Id, a.UserName, LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))) AS HoTen
                           FROM dbo.TAIKHOAN a
                           WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.Id <> @CeoId
                             AND (@q = N'' OR a.UserName LIKE N'%' + @q + N'%' COLLATE Latin1_General_CI_AI
                                  OR CONCAT(a.HoLot, N' ', a.Ten) LIKE N'%' + @q + N'%' COLLATE Latin1_General_CI_AI)
                           ORDER BY a.Ten, a.HoLot FOR JSON PATH), N'[]') AS Json;
            RETURN;
        END

        IF @iLenh = 'ddhn-uq-luu'
        BEGIN
            DECLARE @Nhan1 UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NguoiNhanId'));
            DECLARE @TuN DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @HomNay), @DenN DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.DenNgay'), ''));
            DECLARE @LyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
            IF @Nhan1 IS NULL OR @Nhan1 = @CeoId THROW 51965, N'Chọn người được xem (khác ceo).', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @Nhan1 AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1) THROW 51966, N'Tài khoản không tồn tại hoặc đã bị khoá.', 1;
            IF @DenN IS NOT NULL AND @DenN < @TuN THROW 51967, N'Đến ngày phải sau hoặc bằng từ ngày.', 1;
            IF @DenN IS NOT NULL AND @DenN < @HomNay THROW 51968, N'Đến ngày đã qua.', 1;
            IF @LyDo IS NULL THROW 51969, N'Nhập lý do uỷ quyền.', 1;
            IF EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN U JOIN dbo.HT_UYQUYEN_PHAMVI P ON P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay'
                       WHERE U.NguoiUyQuyenId = @CeoId AND U.NguoiNhanId = @Nhan1 AND U.IsDeleted = 0 AND U.TrangThai = 1
                         AND (U.DenNgay IS NULL OR U.DenNgay >= @HomNay))
                THROW 51970, N'Người này đang được uỷ quyền xem — thu hồi bản cũ trước khi cấp lại.', 1;
            DECLARE @IdM UNIQUEIDENTIFIER = NEWID();
            BEGIN TRAN;
            INSERT dbo.HT_UYQUYEN (Id, NguoiUyQuyenId, NguoiNhanId, ToanBo, ChoLamThay, TuNgay, DenNgay, LyDo, TrangThai, NguoiTao, NgayTao)
            VALUES (@IdM, @CeoId, @Nhan1, 0, 0, @TuN, @DenN, @LyDo, 1, @u, GETDATE());
            INSERT dbo.HT_UYQUYEN_PHAMVI (UyQuyenId, ControllerName, IsXem) VALUES (@IdM, 'diemdanhhomnay', 1);
            INSERT dbo.HT_UYQUYEN_LICHSU (UyQuyenId, HanhDong, NguoiThucHienId, NguoiThucHien, NoiDung)
            VALUES (@IdM, N'TAO', @MeId, @u, dbo.fn_HT_UYQUYEN_AnhChup(@IdM));
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @Nhan1, N'NHAC',
                    LEFT(N'Bạn được uỷ quyền xem «Điểm danh hôm nay» (công ty + dự án) từ ' + CONVERT(NVARCHAR(10), @TuN, 103)
                         + CASE WHEN @DenN IS NULL THEN N', vĩnh viễn' ELSE N' đến ' + CONVERT(NVARCHAR(10), @DenN, 103) END, 300),
                    (SELECT Nd = @LyDo, Kieu = 'MOTLAN', Khoa = CONCAT('UYQUYEN|', CAST(@IdM AS VARCHAR(36))), Gui = @u FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                    N'/Home/Index?sbddhn=1', 'info', 0, 0, GETDATE(), @u, GETDATE());
            COMMIT;
            SET @iLenh = 'ddhn-uq-ds';
        END

        IF @iLenh = 'ddhn-uq-thuhoi'
        BEGIN
            DECLARE @IdT UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NhanT UNIQUEIDENTIFIER;
            DECLARE @LyDoT NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
            SELECT @NhanT = U.NguoiNhanId FROM dbo.HT_UYQUYEN U
            WHERE U.Id = @IdT AND U.NguoiUyQuyenId = @CeoId AND U.IsDeleted = 0 AND U.TrangThai = 1
              AND EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN_PHAMVI P WHERE P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay');
            IF @NhanT IS NULL THROW 51971, N'Uỷ quyền không còn hiệu lực hoặc không phải uỷ quyền «Điểm danh hôm nay».', 1;
            BEGIN TRAN;
            UPDATE dbo.HT_UYQUYEN SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = @LyDoT WHERE Id = @IdT;
            INSERT dbo.HT_UYQUYEN_LICHSU (UyQuyenId, HanhDong, NguoiThucHienId, NguoiThucHien, NoiDung)
            VALUES (@IdT, N'THUHOI', @MeId, @u, dbo.fn_HT_UYQUYEN_AnhChup(@IdT));
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @NhanT, N'NHAC', N'Đã thu hồi uỷ quyền xem «Điểm danh hôm nay»',
                    (SELECT Nd = @LyDoT, Kieu = 'MOTLAN', Khoa = CONCAT('UYQUYEN|', CAST(@IdT AS VARCHAR(36)), '|THUHOI'), Gui = @u FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                    N'/TaiKhoan/UyQuyen?tab=nhan', 'warn', 0, 0, GETDATE(), @u, GETDATE());
            COMMIT;
            SET @iLenh = 'ddhn-uq-ds';
        END

        -- ddhn-uq-ds: người đang xem được = uỷ quyền riêng 'diemdanhhomnay' + uỷ quyền toàn bộ của ceo (thu hồi toàn bộ ở màn Uỷ quyền)
        SELECT ISNULL((SELECT CAST(U.Id AS VARCHAR(36)) AS Id, CAST(U.NguoiNhanId AS VARCHAR(36)) AS NguoiNhanId, B.UserName,
                              LTRIM(RTRIM(CONCAT(B.HoLot, N' ', B.Ten))) AS HoTen, U.ToanBo, CONVERT(VARCHAR(10), U.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), U.DenNgay, 23) AS DenNgay,
                              U.LyDo, U.NguoiTao, CONVERT(VARCHAR(16), U.NgayTao, 120) AS NgayTao,
                              CASE WHEN U.TuNgay > @HomNay THEN 'CHUA' WHEN U.DenNgay IS NOT NULL AND U.DenNgay < @HomNay THEN 'HETHAN'
                                   WHEN B.IsActived = 0 OR B.IsDeleted = 1 THEN 'KHOA' ELSE 'HIEULUC' END AS TinhTrang
                       FROM dbo.HT_UYQUYEN U JOIN dbo.TAIKHOAN B ON B.Id = U.NguoiNhanId
                       WHERE U.NguoiUyQuyenId = @CeoId AND U.IsDeleted = 0 AND U.TrangThai = 1
                         AND (U.ToanBo = 1 OR EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN_PHAMVI P WHERE P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay' AND P.IsXem = 1))
                       ORDER BY U.ToanBo, U.NgayTao DESC FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    ;THROW 51972, N'Lệnh không hợp lệ.', 1;
END
GO
