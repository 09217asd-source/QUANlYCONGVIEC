/* =====================================================================================
   14/12/2026 — WORKFORCE ĐỢT G (mốc WF-G-1412): KHOÁ BẢNG CÔNG SAU HẠN XÁC NHẬN + CHỤP ĐIỂM KPI KHI XÁC NHẬN
   Tệp: DOCUMENTS/ChamCong/CongTy/cc_workforce_dotG_14-12.sql — idempotent. Chủ dự án 14/12 «Làm tiếp Đợt G» (= đồng ý câu hỏi 5 báo cáo
   DOCUMENTS/HeThong/RaSoat_Workforce_5TrucCot_14-12.md: khoá bảng công từ hạn xác nhận, sau đó chỉ nhân sự / ceo sửa có lý do).
   1) HR_CONG_THANG_NVXN + DiemKpiLuc / XepLoaiLuc / TichLuyLuc (bảng SQL riêng, không EF): lúc nhân viên Đồng ý / Khiếu nại bảng công chụp điểm KPI tháng (HR_DIEMTHANG).
   2) fn_CC_BangCong_KhoaHan(@Ngay): 1 khi đã qua hạn xác nhận (fn_CC_BangCong_HanXn, ngày HanXacNhan tháng sau) và CC_NHAC_TUDONG.KhoaSauHanXn khác false (mặc định BẬT).
   3) Sau hạn: sửa giờ (ctytd-suagio / phuchoi), sửa ô bảng công (bc-sua), duyệt bổ sung công (hn-bosung-duyet) chỉ CEO / Sửa-Duyệt «Quản lý chấm công»;
      người quản lý trực tiếp bị chặn (đơn bổ sung công giữ nguyên chờ, báo «bỏ qua»); lý do / lịch sử ghi «sau hạn xác nhận». Tháng đã chi trả giữ quy tắc cũ (chỉ ceo).
   Không đổi số công / lương đã có. Máy chấm công / chấm điện thoại không bị chặn (ghi theo thời điểm thật).
   Sao lưu: _bk_sp_CC_CongTy_TheoDoi_truoc_wfG_20261214.sql (md5 F75C0A44), _bk_sp_CL_CHAMNHANH_truoc_wfG_20261214.sql (md5 271B2E04).
   PHỤC HỒI: chạy 2 tệp sao lưu; (tuỳ chọn) DROP FUNCTION dbo.fn_CC_BangCong_KhoaHan; 3 cột mới để nguyên (NULL) hoặc DROP.
   Tắt khoá không cần phục hồi: Cấu hình chung › Nhắc chấm công tại công ty › bỏ tích «Khoá bảng công sau hạn xác nhận».
   Đã chạy: DEV + PROD 14/12/2026 ✓ (md5 khớp: sp_CC_CongTy_TheoDoi · sp_CL_CHAMNHANH · fn_CC_BangCong_KhoaHan)
   ===================================================================================== */
GO
IF COL_LENGTH('dbo.HR_CONG_THANG_NVXN', 'DiemKpiLuc') IS NULL ALTER TABLE dbo.HR_CONG_THANG_NVXN ADD DiemKpiLuc DECIMAL(9, 2) NULL;
IF COL_LENGTH('dbo.HR_CONG_THANG_NVXN', 'XepLoaiLuc') IS NULL ALTER TABLE dbo.HR_CONG_THANG_NVXN ADD XepLoaiLuc VARCHAR(10) NULL;
IF COL_LENGTH('dbo.HR_CONG_THANG_NVXN', 'TichLuyLuc') IS NULL ALTER TABLE dbo.HR_CONG_THANG_NVXN ADD TichLuyLuc DECIMAL(18, 2) NULL;
GO
/* WF-G-1412: bảng công tháng chứa @Ngay đã quá hạn nhân viên xác nhận → khoá (chỉ nhân sự / ceo sửa). Tắt: CC_NHAC_TUDONG.KhoaSauHanXn = false. */
CREATE OR ALTER FUNCTION dbo.fn_CC_BangCong_KhoaHan (@Ngay DATE)
RETURNS BIT
AS
BEGIN
    IF @Ngay IS NULL RETURN 0;
    IF ISNULL((SELECT TOP 1 TRY_CONVERT(BIT, JSON_VALUE(GiaTri, '$.KhoaSauHanXn')) FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'CC_NHAC_TUDONG'), 1) = 0 RETURN 0;
    RETURN CASE WHEN CAST(GETDATE() AS DATE) > dbo.fn_CC_BangCong_HanXn(DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1)) THEN 1 ELSE 0 END;
END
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
    IF @iLenh IN ('ctytd-may-ds', 'ctytd-may-gan', 'ctytd-may-nhatky', 'ctytd-may-ra', 'ctytd-may-khongdung')   -- Đợt 5: + rà mã / không dùng máy
    BEGIN
        IF NOT (dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0)
            THROW 51850, N'Cần quyền Sửa / Duyệt «Quản lý chấm công» để xử lý dữ liệu máy chấm công.', 1;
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
                                FROM @Ds WHERE TkId = @TkToi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Toi,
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
        DECLARE @SuaTatCa BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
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
        DECLARE @Vxr NVARCHAR(MAX) = (
            SELECT TOP 10 CAST(e.TkId AS VARCHAR(36)) AS TkId, CAST(e.CcId AS VARCHAR(36)) AS CcId, e.Loai, CONVERT(VARCHAR(5), e.Gio, 108) AS Gio, e.Noi,
                   CASE WHEN e.Loai = 'VAO' THEN d.KcV ELSE d.KcR END AS KhoangCachM, d.BkV AS BanKinhM,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CHAMCONG_DINHKEM a WHERE a.ChamCongId = e.CcId AND a.Loai = CASE WHEN e.Loai = 'VAO' THEN 1 ELSE 2 END) THEN 1 ELSE 0 END AS CoAnh,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUKIEN s WHERE s.TaiKhoanId = e.TkId AND s.Ngay = @Ngay AND s.Loai = e.Loai AND s.MayAnh = 1) THEN 1 ELSE 0 END AS MayAnh
            FROM (SELECT d.TkId, d.CcId, 'VAO' AS Loai, c.GioVao AS Gio, d.Noi FROM @Ds d JOIN dbo.CHAMCONG c ON c.Id = d.CcId WHERE c.GioVao IS NOT NULL
                  UNION ALL
                  SELECT d.TkId, d.CcId, 'RA', c.GioRa, d.Noi FROM @Ds d JOIN dbo.CHAMCONG c ON c.Id = d.CcId WHERE c.GioRa IS NOT NULL) e
            JOIN @Ds d ON d.TkId = e.TkId
            ORDER BY e.Gio DESC FOR JSON PATH);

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
                                      CASE WHEN (@SuaTatCa = 1 OR d.TkId IN (SELECT Id FROM @Cap)) AND (d.TkId <> @TkToi OR dbo.fn_HT_LaCeoDonVi(@u) = 1) THEN 1 ELSE 0 END AS CoSua,
                                      (SELECT COUNT(*) FROM dbo.CC_CONGTY_SUAGIO g WHERE g.TaiKhoanId = d.TkId AND g.Ngay = @Ngay) AS DaSua,
                                      l.SoMuon, l.SoVang, l.CanhBao, l.KietSuc, l.KietSucNd   -- WF-E-1412
                               FROM @Ds d LEFT JOIN @Ca c ON c.Id = d.CaId LEFT JOIN @Lap l ON l.TkId = d.TkId FOR JSON PATH), N'[]')) AS Them,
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
                                  CASE WHEN g.Loai <> 'PHUCHOI' AND (@SuaAll = 1 OR g.TaiKhoanId IN (SELECT Id FROM @CapS)) AND (g.TaiKhoanId <> @TkMe OR @LaCeoS = 1) THEN 1 ELSE 0 END AS CoPhucHoi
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
/* 14/12/2026 WF-G-1412: khoá sửa ô bảng công / duyệt bổ sung công sau hạn xác nhận (fn_CC_BangCong_KhoaHan). Bản trước md5 271B2E04 */

/* 14/12/2026 — Kích hoạt điện thoại chấm công bấm trùng → dùng lại thẻ vừa cấp (sp_CL_CHAMNHANH, nhánh diem-kichhoat).
   Gốc: md5 5963410D (DEV = PROD trước khi chạy). Phục hồi: chạy lại nghilam_B_loc_13-12.sql phần sp_CL_CHAMNHANH (bản 5963410D).
   Chạy: DEV ✓ 14/12. PROD: chờ chủ dự án «chạy PROD». */

/* CHẶN DÒ MÃ: GIỮ NGUYÊN giới hạn, THÊM báo người quản lý + nhắc người dùng (12/12/2026, chủ dự án) — DOMA-1212
   Giữ: ≥ 10 lần sai (mã sai / tra cứu SĐT-CCCD sai) trên cùng IP trong 10 phút → khoá tạm (THROW 51301).
   Thêm:
   - Lần khoá đầu (một lần / IP / 10 phút): ghi CL_CHAMNHANH_LOG CachCham 'TB', KetQua 'KHOA' (không tính vào giới hạn) + chuông cho người
     có thẩm quyền dự án: thông báo RIÊNG mức khẩn, Url chấm công (&sk=khoatam) → tự bật ở cửa sổ nhắc nhỏ góc dưới phải (#sbNhac, nhóm «quan trọng»),
     không bị gộp vào «N ngày chờ kiểm tra»; đuôi SĐT đã thử + gợi ý kiểm tra hồ sơ / điểm danh hộ / đổi mã QR nếu bị dò.
   - Người dùng: lời khoá ghi rõ còn khoảng mấy phút, kiểm tra gì, báo ai («đã được thông báo»).
   - Sai SĐT/CCCD (51332): còn ≤ 5 lần thì nhắc «Còn N lần thử trước khi bị khoá tạm 10 phút».
   Không đổi FE / BE (trang QR hiện nguyên văn lời lỗi). Vá chuỗi trên định nghĩa sống (vachuoi_doma_baoquanly_12-12.py), bản gốc 161D9833.
   Phục hồi: _saoluu_sp_CL_CHAMNHANH_truoc_doma_12-12.sql.
   Đã chạy: DEV 12/12/2026 (sau vá md5 AC5B3E0F; thử 12 lần sai cùng IP: nhắc «Còn 5…1 lần», lần 11 khoá + lời rõ, 1 dòng KHOA, thông báo khẩn riêng cho người có thẩm quyền dự án; dữ liệu thử đã dọn)  ·  PROD ✓ 12/12 («chạy PROD»; trước 161D9833, sau md5 DEV = PROD AC5B3E0F)
*/

/* CỔNG JSON: @iNguoi = tài khoản đăng nhập (trống = trang công khai). Lệnh:
   CÔNG KHAI (chỉ bằng token):  qr-xem | qr-cham | qr-khai           (Token = thẻ QR cá nhân, hoặc ThietBi = điện thoại đã khoá + Hash)
                                diem-xem | diem-tim | diem-kichhoat | diem-dangky   (Diem = QR điểm chấm công dự án)
   CÁ NHÂN (tài khoản):         toi | toi-cham | toi-khai
   NGƯỜI CÓ THẨM QUYỀN:         duan | ds | cham | vitri | the-ds | the-cap | the-thuhoi | diem-the | log
                                dd-ds | dd-luu (điểm danh nhanh cả tổ) | tk-ds | tk-ct (chứng từ tự khai) | tk-duyet | tk-tuchoi (duyệt tự chấm / tự khai)
                                dk-ds | dk-anh | dk-duyet | dk-tuchoi (nhân sự mới đăng ký) | tb-go (gỡ khoá điện thoại) */
/* 09/12/2026 — GỘP LẠI CÁC NHÁNH BỊ MẤT 08/12 (gop_lai_hoiquy_chamnhanh_09-12.sql): uq-* (uỷ quyền nhiều cấp) · the-han · the-ma ·
   dd-anh · dx-ds/dx-duyet/dx-tuchoi · qr-dx · toi-dx* · diem-dx* · fn_HT_LaCeo · điểm danh Muộn — trên nền bản đang chạy (giữ vitri-ds/them/xoa
   nhiều điểm, thời vụ đình chỉ/phản hồi 08/12, TUKHAI_LS + CHICANTEN 09/12). Gộp 3 chiều: gốc = chamnhanh_thoivu_04-12.sql (git 07/12). */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH
    @iLenh    VARCHAR(30),
    @iJson    NVARCHAR(MAX) = NULL,
    @iNguoi   NVARCHAR(100) = NULL,
    @iIP      VARCHAR(64) = NULL,
    @iThietBi NVARCHAR(400) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @kq NVARCHAR(MAX), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    DECLARE @Ngay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay);
    DECLARE @CaId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.CaId'));
    DECLARE @Lat DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lat')), @Lon DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lon'));
    DECLARE @DoCX INT = TRY_CONVERT(INT, TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.DoChinhXac')));
    IF @Lat IS NOT NULL AND (ABS(@Lat) > 90 OR ABS(@Lon) > 180 OR (@Lat = 0 AND @Lon = 0)) SELECT @Lat = NULL, @Lon = NULL;
    SET @iIP = LEFT(@iIP, 64); SET @iThietBi = LEFT(@iThietBi, 400);
    IF @CaId IS NULL SELECT TOP 1 @CaId = Id FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
    DECLARE @Hash VARCHAR(64) = LEFT(LOWER(ISNULL(JSON_VALUE(@j, '$.Hash'), '')), 64);

    /* =============================== CÔNG KHAI =============================== */
    IF @iLenh LIKE 'qr-%' OR (@iLenh LIKE 'diem-%' AND @iLenh <> 'diem-the') OR @iLenh LIKE 'ql-%'   -- ql-*: người quản lý được CEO phân công, quét mã (không tài khoản)
    BEGIN
        -- chặn dò mã: IP có ≥ 10 lần mã sai / tra cứu sai trong 10 phút
        IF @iIP IS NOT NULL AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) AND KetQua = 'TUCHOI'
                                 AND (TheId IS NULL OR LyDo LIKE N'Tra cứu:%') AND CachCham IN ('QR', 'DIEM')) >= 10
        BEGIN
            -- 12/12 DOMA-1212 (chủ dự án): GIỮ giới hạn; khoá tạm thì BÁO người quản lý dự án (một lần / IP / 10 phút) + nói rõ cho người dùng còn bao lâu, làm gì
            DECLARE @DmDa UNIQUEIDENTIFIER, @DmMo INT, @DmSdt NVARCHAR(100), @DmMsg NVARCHAR(600);
            SELECT TOP 1 @DmDa = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND Token = LEFT(ISNULL(JSON_VALUE(@j, '$.Diem'), ''), 64) AND ISNULL(JSON_VALUE(@j, '$.Diem'), '') <> '';
            IF @DmDa IS NULL SELECT TOP 1 @DmDa = DuAnId FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND KetQua = 'TUCHOI' AND DuAnId IS NOT NULL AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) ORDER BY Id DESC;
            SELECT @DmMo = DATEDIFF(MINUTE, GETDATE(), DATEADD(MINUTE, 10, MIN(x.ThoiGian))) + 1
            FROM (SELECT TOP 10 ThoiGian FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) AND KetQua = 'TUCHOI'
                  AND (TheId IS NULL OR LyDo LIKE N'Tra cứu:%') AND CachCham IN ('QR', 'DIEM') ORDER BY ThoiGian DESC) x;
            IF @DmMo IS NULL OR @DmMo < 1 SET @DmMo = 1; IF @DmMo > 10 SET @DmMo = 10;
            IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND CachCham = 'TB' AND KetQua = 'KHOA' AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()))
            BEGIN
                SET @DmSdt = STUFF((SELECT DISTINCT N', …' + RIGHT(LyDo, 3) FROM dbo.CL_CHAMNHANH_LOG
                                    WHERE IP = @iIP AND KetQua = 'TUCHOI' AND LyDo LIKE N'Tra cứu: không khớp SĐT %' AND ThoiGian > DATEADD(MINUTE, -10, GETDATE())
                                    FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, N'');
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, IP, ThietBi, CanhBao)
                VALUES ('TB', 'KHOA', LEFT(N'Khoá tạm ' + CAST(@DmMo AS NVARCHAR(5)) + N' phút: nhập sai SĐT / CCCD ≥ 10 lần trong 10 phút' + ISNULL(N' (đuôi SĐT đã thử: ' + @DmSdt + N')', N''), 300),
                        @DmDa, @HomNay, @iIP, @iThietBi, N'Khoá tạm do nhập sai nhiều lần');
                IF @DmDa IS NOT NULL
                BEGIN TRY
                    -- thông báo RIÊNG mức khẩn (bad) + Url chấm công → «quan trọng»: tự bật trong cửa sổ nhắc nhỏ góc dưới phải (#sbNhac) của người quản lý,
                    -- không bị gộp / ghi đè bởi thông báo «N ngày chờ kiểm tra» (Url có &sk=khoatam)
                    DECLARE @DmDen TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
                    INSERT @DmDen SELECT DISTINCT t.UserId FROM dbo.fn_DUAN_NguoiThamQuyen(@DmDa, @HomNay) t WHERE t.ChiDoiTac = 0 AND t.UserId IS NOT NULL;
                    INSERT @DmDen SELECT DISTINCT a.Id FROM dbo.TAIKHOAN a JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.NhanSuId = a.NhanSuId AND q.TrangThai = 1 AND q.Quyen & 4 = 4 AND (q.DuAnId IS NULL OR q.DuAnId = @DmDa)
                    WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND NOT EXISTS (SELECT 1 FROM @DmDen d WHERE d.UserId = a.Id);
                    DELETE FROM @DmDen WHERE dbo.fn_DUAN_TB_CheDo(UserId, @DmDa, 'DAYDU') = 'TAT';
                    IF NOT EXISTS (SELECT 1 FROM @DmDen) INSERT @DmDen SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0;
                    DECLARE @DmMa NVARCHAR(200) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DmDa);
                    DECLARE @DmTd NVARCHAR(300) = LEFT(N'⚠ Chấm công QR ' + ISNULL(@DmMa, N'') + N': khoá tạm do nhập sai SĐT / CCCD nhiều lần', 300);
                    DECLARE @DmNd NVARCHAR(MAX) = (SELECT Nd = N'Lúc ' + CONVERT(VARCHAR(5), GETDATE(), 108) + N' một điện thoại / mạng hiện trường nhập sai SĐT hoặc 4 số cuối CCCD 10 lần trong 10 phút nên bị khoá tạm ~'
                        + CAST(@DmMo AS NVARCHAR(5)) + N' phút' + ISNULL(N' (đuôi SĐT đã thử: ' + @DmSdt + N')', N'')
                        + N'. Có thể người lao động nhớ sai hoặc hồ sơ sai SĐT / CCCD: kiểm tra, sửa hồ sơ hoặc điểm danh hộ. Nếu không phải người của dự án → có thể có người dò mã, cân nhắc đổi mã QR điểm chấm công.',
                        Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.UserId, 'NHAC', @DmTd, @DmNd,
                           N'/ChamCongChinhLy?chamnhanh=1&tab=duyet&duAnId=' + LOWER(CAST(@DmDa AS VARCHAR(36))) + N'&sk=khoatam', 'bad', 0, 0, GETDATE(), N'chamnhanh', GETDATE()
                    FROM @DmDen d;
                END TRY
                BEGIN CATCH END CATCH   -- thông báo lỗi không được làm hỏng lời khoá
            END
            SET @DmMsg = N'Bạn đã nhập sai số điện thoại / 4 số cuối CCCD quá nhiều lần nên tạm khoá. Thử lại sau khoảng ' + CAST(@DmMo AS NVARCHAR(5))
                       + N' phút. Kiểm tra lại số điện thoại đã đăng ký và 4 số cuối CCCD; nếu vẫn không được, báo tổ trưởng / người quản lý chấm công'
                       + CASE WHEN @DmDa IS NOT NULL THEN N' (đã được thông báo).' ELSE N'.' END;
            THROW 51301, @DmMsg, 1;
        END
        DECLARE @tok VARCHAR(64), @TheId UNIQUEIDENTIFIER, @NsQ UNIQUEIDENTIFIER, @DkQ UNIQUEIDENTIFIER, @DaQ UNIQUEIDENTIFIER, @Lech BIT = 0, @Cach VARCHAR(10) = 'QR';
        DECLARE @DiemId UNIQUEIDENTIFIER, @DaDiem UNIQUEIDENTIFIER, @HanTu DATE, @HanDen DATE, @HanMsg NVARCHAR(400), @LaTB BIT = 0;
        SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Diem'), ''))));
        IF @iLenh LIKE 'diem-%' OR (@iLenh LIKE 'ql-%' AND @tok <> '')
        BEGIN
            IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%' SELECT @DiemId = Id, @DaDiem = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'DIEM';
            IF @DiemId IS NULL
            BEGIN
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, IP, ThietBi, NguoiCham) VALUES ('DIEM', 'TUCHOI', N'Mã điểm chấm công không hợp lệ', @iIP, @iThietBi, @u);
                THROW 51307, N'Mã QR điểm chấm công không hợp lệ hoặc đã đổi. Hỏi tổ trưởng mã mới.', 1;
            END
            -- 06/12 THỜI HẠN: mã điểm ngoài thời hạn hiệu lực → báo rõ, không cho chấm
            SELECT @HanTu = HieuLucTu, @HanDen = HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Id = @DiemId;
            IF @HanDen < @HomNay OR @HanTu > @HomNay
            BEGIN
                SET @HanMsg = CASE WHEN @HanDen < @HomNay THEN N'Mã QR điểm chấm công của dự án đã hết hạn ngày ' + CONVERT(VARCHAR(10), @HanDen, 103) + N'. Liên hệ quản lý dự án để gia hạn hoặc lấy mã mới.'
                                   ELSE N'Mã QR điểm chấm công chỉ có hiệu lực từ ngày ' + CONVERT(VARCHAR(10), @HanTu, 103) + N'. Chưa chấm công được bằng mã này.' END;
                -- 06/12 (lượt 7): ghi kèm người giữ điện thoại đã khoá (nếu có) để quản lý biết AI đang bị chặn (tab Nhật ký)
                DECLARE @HanNs UNIQUEIDENTIFIER, @HanDk UNIQUEIDENTIFIER, @HanTb VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.ThietBi'), ''))));
                IF LEN(@HanTb) = 40 AND @HanTb NOT LIKE '%[^0-9a-f]%'
                    SELECT TOP 1 @HanNs = NhanSuId, @HanDk = CASE WHEN NhanSuId IS NULL THEN DangKyId END FROM dbo.CL_CHAMNHANH_THE WHERE Token = @HanTb AND TrangThai = 1 AND Loai = 'THIETBI';
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, TheId, IP, ThietBi, NguoiCham) VALUES ('DIEM', 'TUCHOI', LEFT(N'Mã điểm ngoài thời hạn: ' + @HanMsg, 300), @HanNs, @HanDk, @DaDiem, @DiemId, @iIP, @iThietBi, @u);
                THROW 51355, @HanMsg, 1;
            END
            SET @Cach = 'DIEM';
        END
        -- danh tính: thẻ QR cá nhân (Token) hoặc điện thoại đã khoá (ThietBi)
        SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Token'), ''))));
        IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
            SELECT @TheId = Id, @NsQ = NhanSuId, @DaQ = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'CANHAN';
        -- 06/12 THỜI HẠN: thẻ QR riêng ngoài thời hạn hiệu lực
        IF @TheId IS NOT NULL
        BEGIN
            SELECT @HanTu = HieuLucTu, @HanDen = HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Id = @TheId;
            IF @HanDen < @HomNay OR @HanTu > @HomNay
            BEGIN
                SET @HanMsg = CASE WHEN @HanDen < @HomNay THEN N'Thẻ QR chấm công của bạn đã hết hạn ngày ' + CONVERT(VARCHAR(10), @HanDen, 103) + N'. Liên hệ quản lý / tổ trưởng để gia hạn hoặc cấp thẻ mới.'
                                   ELSE N'Thẻ QR chấm công của bạn chỉ có hiệu lực từ ngày ' + CONVERT(VARCHAR(10), @HanTu, 103) + N'. Chưa chấm công được bằng thẻ này.' END;
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, IP, ThietBi, NguoiCham) VALUES ('QR', 'TUCHOI', LEFT(N'Thẻ ngoài thời hạn: ' + @HanMsg, 300), @NsQ, @DaQ, @TheId, @iIP, @iThietBi, @u);
                THROW 51356, @HanMsg, 1;
            END
        END
        IF @TheId IS NULL
        BEGIN
            SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.ThietBi'), ''))));
            IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
                SELECT @TheId = Id, @NsQ = NhanSuId, @DkQ = CASE WHEN NhanSuId IS NULL THEN DangKyId END, @DaQ = DuAnId,
                       @Lech = CASE WHEN ISNULL(HardwareHash, '') <> '' AND HardwareHash <> @Hash THEN 1 ELSE 0 END
                FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'THIETBI';
            IF @TheId IS NOT NULL AND @Cach = 'QR' SET @Cach = 'DIEM';
            IF @TheId IS NOT NULL SET @LaTB = 1;
        END
        IF @DaDiem IS NOT NULL SET @DaQ = @DaDiem;   -- quét QR điểm của dự án nào thì chấm vào dự án đó
        -- 06/12 THỜI HẠN: điện thoại đã khoá chấm thẳng (không quét mã) — mã điểm đang dùng của dự án ngoài thời hạn thì không cho chấm / khai
        IF @LaTB = 1 AND @DiemId IS NULL AND @DaQ IS NOT NULL AND @iLenh IN ('qr-cham', 'diem-cham', 'qr-khai', 'diem-khai')
        BEGIN
            SELECT @HanTu = NULL, @HanDen = NULL;
            SELECT TOP 1 @HanTu = HieuLucTu, @HanDen = HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DaQ AND TrangThai = 1 ORDER BY NgayCap DESC;
            IF @HanDen < @HomNay OR @HanTu > @HomNay
            BEGIN
                SET @HanMsg = CASE WHEN @HanDen < @HomNay THEN N'Mã QR chấm công của dự án đã hết hạn ngày ' + CONVERT(VARCHAR(10), @HanDen, 103) + N'. Liên hệ quản lý dự án để gia hạn.'
                                   ELSE N'Mã QR chấm công của dự án chỉ có hiệu lực từ ngày ' + CONVERT(VARCHAR(10), @HanTu, 103) + N'.' END;
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, TheId, IP, ThietBi, NguoiCham) VALUES ('DIEM', 'TUCHOI', LEFT(N'Mã dự án ngoài thời hạn: ' + @HanMsg, 300), @NsQ, @DkQ, @DaQ, @TheId, @iIP, @iThietBi, @u);
                THROW 51355, @HanMsg, 1;
            END
        END
        -- CHỐNG CHẤM HỘ — 12/12 DUNG-CHUNG-MAY-1212 (chủ dự án): nhiều người lao động được DÙNG CHUNG một điện thoại → chỉ cảnh báo + ghi nhật ký «Dùng chung máy»;
        --   Cấu hình chung khoá CL_DUNGCHUNG_MAY {"Bat":false} → chặn chấm công như cũ (51338). Không nới xác minh SĐT + CCCD, hạn QR, GPS, ảnh.
        DECLARE @DcmTen NVARCHAR(400) = CASE WHEN @NsQ IS NOT NULL AND @Hash <> '' AND (@iLenh LIKE '%cham' OR @iLenh LIKE '%khai' OR @iLenh LIKE '%xem')
                                             THEN dbo.fn_CL_CHAMNHANH_DungChungMay(@Hash, @NsQ) END;
        IF @iLenh LIKE '%cham' AND @DcmTen IS NOT NULL AND dbo.fn_CL_CHAMNHANH_ChoDungChungMay() = 0
            THROW 51338, N'Điện thoại này vừa chấm công cho người khác trong 12 giờ qua. Mỗi người chấm bằng điện thoại của mình — nhờ tổ trưởng chấm hộ nếu hết pin / hỏng máy.', 1;
        -- người quản lý (đang đăng nhập, có phân quyền) quét mã chung: kèm lối mở Điểm danh / Duyệt của dự án này
        --   (có tài khoản đang đăng nhập → mở popup hệ thống; không tài khoản nhưng được CEO phân công → mở quản lý ngay trên trang quét mã)
        DECLARE @QL TINYINT = CASE WHEN @DaDiem IS NULL THEN 0 WHEN @u IS NOT NULL THEN dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaDiem)
                                   WHEN @NsQ IS NOT NULL AND @TheId IS NOT NULL THEN dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsQ AS VARCHAR(36)), @DaDiem) ELSE 0 END;
        DECLARE @ThemQL NVARCHAR(MAX) = CASE WHEN @QL > 0 THEN (SELECT @QL AS QuanLy, LOWER(CAST(@DaDiem AS VARCHAR(36))) AS DuAnId, CASE WHEN @u IS NULL THEN 1 END AS KhongTaiKhoan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) END;
        IF @TheId IS NOT NULL AND @DkQ IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkQ AND TrangThai IN (0, 3) AND DuAnId = @DaQ)
            SELECT @TheId = NULL, @DkQ = NULL;
        -- điện thoại của người đã bị TỪ CHỐI tham gia: báo lý do mỗi lần quét (không cho chấm, không đăng ký lại)
        IF @TheId IS NULL AND LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
        BEGIN
            DECLARE @TcTen NVARCHAR(200), @TcLyDo NVARCHAR(300), @TcDa UNIQUEIDENTIFIER, @TcLuc DATETIME, @TcDinhChi BIT = 0;
            SELECT TOP 1 @TcTen = k.HoTen, @TcLyDo = CASE WHEN k.TrangThai = 8 THEN k.LyDoDinhChi ELSE k.LyDo END, @TcDa = k.DuAnId,
                         @TcLuc = CASE WHEN k.TrangThai = 8 THEN k.NgayDinhChi ELSE k.NgayDuyet END, @TcDinhChi = CASE WHEN k.TrangThai = 8 THEN 1 ELSE 0 END
            FROM dbo.CL_CHAMNHANH_THE x JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = x.DangKyId
            WHERE x.Token = @tok AND x.Loai = 'THIETBI' AND k.TrangThai IN (8, 9) AND (@DaDiem IS NULL OR k.DuAnId = @DaDiem);
            IF @TcTen IS NOT NULL
            BEGIN
                SELECT (SELECT 1 AS TuChoi, @TcDinhChi AS DinhChi, @TcTen AS HoTen, @TcLyDo AS LyDo, CONVERT(VARCHAR(10), @TcLuc, 103) AS Ngay, d.TenDuAn, d.MaDuAn
                        FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @TcDa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
                RETURN;
            END
        END
        -- 13/12 NGHI-LAM-1312: thẻ riêng / mã điểm của người đã nghỉ ở dự án (người quản lý khoá chấm công) → báo rõ lý do, không chấm / khai
        IF @NsQ IS NOT NULL AND @DaQ IS NOT NULL AND @iLenh IN ('qr-cham', 'qr-khai', 'qr-xem', 'diem-cham', 'diem-khai', 'diem-xem')
        BEGIN
            DECLARE @NghiMsg NVARCHAR(300) = dbo.fn_CL_NhanLuc_LyDoNghi(@DaQ, @NsQ, @HomNay);
            IF @NghiMsg IS NOT NULL
            BEGIN
                IF @iLenh NOT LIKE '%xem'
                    INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, TheId, IP, ThietBi, NguoiCham)
                    VALUES (CASE WHEN @iLenh LIKE 'diem-%' THEN 'DIEM' ELSE 'QR' END, 'TUCHOI', LEFT(@NghiMsg, 300), @NsQ, @DkQ, @DaQ, @TheId, @iIP, @iThietBi, @u);
                THROW 51391, @NghiMsg, 1;
            END
        END
        IF @TheId IS NOT NULL AND @NsQ IS NOT NULL AND @DaDiem IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) WHERE NhanSuId = @NsQ)
           AND dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsQ AS VARCHAR(36)), @DaQ) = 0
            THROW 51308, N'Bạn chưa có trong danh sách nhân lực của dự án này. Liên hệ tổ trưởng.', 1;

        /* ---- 08/12: PHẢN HỒI 2 CHIỀU phía NGƯỜI LAO ĐỘNG (xem tin quản lý + gửi phản hồi), xác định theo thẻ ---- */
        IF @iLenh IN ('qr-ph-xem', 'qr-ph-noi')
        BEGIN
            IF @NsQ IS NULL AND @DkQ IS NULL THROW 51369, N'Chưa xác định được bạn — quét lại thẻ.', 1;
            IF @iLenh = 'qr-ph-noi'
            BEGIN
                DECLARE @phwNd NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.NoiDung'))), N'');
                IF @phwNd IS NULL THROW 51368, N'Nhập nội dung phản hồi.', 1;
                INSERT dbo.CL_CHAMNHANH_PHANHOI (DuAnId, NhanSuId, DangKyId, VaiTro, Nguoi, NoiDung, DaDocNL)
                SELECT @DaQ, @NsQ, @DkQ, 'NL', (SELECT TOP 1 HoTen FROM dbo.CL_CHAMNHANH_DANGKY WHERE ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@DkQ IS NOT NULL AND Id = @DkQ)) AND DuAnId = @DaQ ORDER BY NgayTao DESC), LEFT(@phwNd, 1000), 1;
            END
            UPDATE dbo.CL_CHAMNHANH_PHANHOI SET DaDocNL = 1 WHERE DuAnId = @DaQ AND VaiTro = 'QL' AND DaDocNL = 0 AND ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@DkQ IS NOT NULL AND DangKyId = @DkQ));
            SELECT (SELECT VaiTro, Nguoi, NoiDung, CONVERT(VARCHAR(16), NgayGui, 120) AS NgayGui FROM dbo.CL_CHAMNHANH_PHANHOI
                    WHERE DuAnId = @DaQ AND ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@DkQ IS NOT NULL AND DangKyId = @DkQ)) ORDER BY NgayGui FOR JSON PATH) AS Json; RETURN;
        END

        /* ---- NGƯỜI QUẢN LÝ KHÔNG TÀI KHOẢN (CEO phân công) — điện thoại đã khoá với hồ sơ: dùng lệnh quản lý của dự án theo đúng quyền được giao ---- */
        IF @iLenh LIKE 'ql-%'
        BEGIN
            IF @TheId IS NULL OR @NsQ IS NULL THROW 51380, N'Điện thoại chưa xác nhận người quản lý — quét mã dự án và xác nhận SĐT + 4 số cuối CCCD trước.', 1;
            SET @iLenh = SUBSTRING(@iLenh, 4, 30);
            IF @iLenh NOT IN ('duan', 'tq', 'dd-ds', 'dd-luu', 'dd-anh', 'dx-ds', 'dx-duyet', 'dx-tuchoi', 'ds', 'cham', 'vitri', 'tk-ds', 'tk-ct', 'tk-duyet', 'tk-tuchoi', 'dk-ds', 'dk-anh', 'dk-duyet', 'dk-tuchoi', 'anh-ngay', 'anh-log', 'anh-bat', 'log', 'hau-kiem', 'chot-ds', 'uq-ds', 'uq-tim', 'uq-cap', 'uq-thuhoi')
                THROW 51319, N'Lệnh không hợp lệ.', 1;
            SET @u = N'ns:' + LOWER(CAST(@NsQ AS VARCHAR(36)));
            IF @DuAnId IS NULL SET @DuAnId = @DaDiem;
            GOTO CanTaiKhoan;
        END

        /* ---- QR điểm: chưa định danh → trả danh sách tổ trưởng cho bước đăng ký ---- */
        IF @iLenh = 'diem-xem' AND @TheId IS NULL
        BEGIN
            SELECT (SELECT 1 AS CanDinhDanh, d.TenDuAn, d.MaDuAn, JSON_QUERY(@ThemQL) AS Them,
                           JSON_QUERY(ISNULL((SELECT u.Id, MAX(u.HoTen) AS HoTen, MAX(u.VaiTro) AS VaiTro FROM (SELECT CAST(t.Id AS VARCHAR(36)) AS Id, t.HoTen, nl.VaiTro FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) nl JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
                                              WHERE nl.VaiTro LIKE N'%trưởng%' OR nl.VaiTro LIKE N'%chỉ huy%' OR nl.VaiTro LIKE N'%quản lý%' OR nl.VaiTro LIKE N'%CHT%' OR nl.VaiTro LIKE N'%giám sát%'
                                              UNION SELECT CAST(t.Id AS VARCHAR(36)), t.HoTen, N'Quản lý dự án' FROM dbo.DUAN_QUANLYDUAN dd JOIN dbo.TAIKHOAN a ON a.Id = dd.NguoiChuTriId JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId WHERE dd.Id = @DaQ
                                              -- 07/12 Đợt 3: người CEO phân công quản lý chấm công dự án này (người thực sự duyệt đăng ký) — trước đây bị sót
                                              UNION SELECT CAST(t.Id AS VARCHAR(36)), t.HoTen, N'Quản lý chấm công' FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                                              WHERE q.DuAnId = @DaQ AND q.TrangThai = 1 AND (q.Quyen & 4) = 4
                                                AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1)
                                              ) u GROUP BY u.Id ORDER BY MAX(u.HoTen) FOR JSON PATH), N'[]')) AS ToTruong
                    FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DaQ FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        /* ---- LUỒNG 1: tra SĐT + 4 số cuối CCCD (định danh kép) ---- */
        IF @iLenh IN ('diem-tim', 'diem-kichhoat')
        BEGIN
            DECLARE @Sdt VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')), @C4 VARCHAR(4) = RIGHT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.CCCD4'), ''))), 4);
            IF @Sdt IS NULL OR LEN(@Sdt) < 9 OR LEN(@C4) <> 4 THROW 51330, N'Nhập đủ số điện thoại và 4 số cuối CCCD.', 1;
            DECLARE @NsT UNIQUEIDENTIFIER, @SoKhop INT;
            -- khớp cả hai; nhiều hồ sơ khớp thì ưu tiên người có trong nhân lực dự án này
            DECLARE @khop TABLE (Id UNIQUEIDENTIFIER, TrongDA BIT);
            INSERT @khop SELECT t.Id, CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) nl WHERE nl.NhanSuId = t.Id)
                                             OR dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(t.Id AS VARCHAR(36)), @DaQ) > 0
                                             OR dbo.fn_CL_CHAMNHANH_TkCongTy(t.Id) IS NOT NULL THEN 1 ELSE 0 END   -- nhân viên công ty: quét mã mọi dự án
            FROM dbo.THONGTINNHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) = @Sdt AND RIGHT(LTRIM(RTRIM(t.CCCD)), 4) = @C4;
            IF (SELECT COUNT(*) FROM @khop WHERE TrongDA = 1) >= 1 DELETE @khop WHERE TrongDA = 0;
            SELECT @SoKhop = COUNT(*), @NsT = MAX(CAST(Id AS VARCHAR(36))) FROM @khop;
            IF ISNULL(@SoKhop, 0) = 0
            BEGIN
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, IP, ThietBi) VALUES ('DIEM', 'TUCHOI', N'Tra cứu: không khớp SĐT ' + RIGHT(@Sdt, 3), @DaQ, @iIP, @iThietBi);
                IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE SDT = @Sdt AND TrangThai IN (0, 3)) THROW 51331, N'Số điện thoại này đã đăng ký và đang chờ tổ trưởng duyệt.', 1;
                IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @Sdt)
                BEGIN
                    -- 12/12 DOMA-1212: nhắc còn mấy lần trước khi khoá tạm
                    DECLARE @DmCon INT = 10 - (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) AND KetQua = 'TUCHOI'
                                               AND (TheId IS NULL OR LyDo LIKE N'Tra cứu:%') AND CachCham IN ('QR', 'DIEM'));
                    DECLARE @DmMs2 NVARCHAR(400) = N'Số điện thoại và 4 số cuối CCCD không khớp hồ sơ.'
                        + CASE WHEN @iIP IS NOT NULL AND @DmCon BETWEEN 1 AND 5 THEN N' Còn ' + CAST(@DmCon AS NVARCHAR(5)) + N' lần thử trên máy / mạng này trước khi bị khoá tạm 10 phút — kiểm tra kỹ 4 số cuối CCCD.'
                               WHEN @iIP IS NOT NULL AND @DmCon <= 0 THEN N' Máy / mạng này sẽ bị khoá tạm 10 phút; người quản lý chấm công đã được thông báo nếu tiếp tục sai.' ELSE N'' END;
                    THROW 51332, @DmMs2, 1;
                END
                SELECT (SELECT 1 AS ChuaCo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
            END
            IF @SoKhop > 1 THROW 51333, N'Có nhiều hồ sơ trùng thông tin. Liên hệ tổ trưởng.', 1;
            IF dbo.fn_CL_NhanLuc_LyDoNghi(@DaQ, @NsT, @HomNay) IS NOT NULL   -- 13/12 NGHI-LAM-1312
            BEGIN DECLARE @NghiMsg2 NVARCHAR(300) = dbo.fn_CL_NhanLuc_LyDoNghi(@DaQ, @NsT, @HomNay); THROW 51392, @NghiMsg2, 1; END
            IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) WHERE NhanSuId = @NsT) AND dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsT AS VARCHAR(36)), @DaQ) = 0
               AND dbo.fn_CL_CHAMNHANH_TkCongTy(@NsT) IS NULL
                THROW 51334, N'Hồ sơ của bạn chưa được phân vào dự án này. Liên hệ tổ trưởng.', 1;
            -- đổi điện thoại / xoá lịch sử trình duyệt: KHÔNG chặn — cho kích hoạt lại, gắn cờ «Đổi thiết bị» để tổ trưởng kiểm tra 1 lần
            --   DUNG-CHUNG-MAY-1212: thẻ cũ nằm trên CHÍNH điện thoại này (cùng mã máy) → kích hoạt lại không phải «đổi thiết bị» (nhiều người dùng chung máy, đổi qua lại)
            DECLARE @DoiTB BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @NsT
                                                     AND NOT (@Hash <> '' AND ISNULL(HardwareHash, '') = @Hash)) THEN 1 ELSE 0 END;
            -- chống chấm hộ → DUNG-CHUNG-MAY-1212: mặc định chỉ cảnh báo «dùng chung máy»; Cấu hình chung CL_DUNGCHUNG_MAY {"Bat":false} thì chặn như cũ
            DECLARE @DcmTen2 NVARCHAR(400) = CASE WHEN @Hash <> '' THEN dbo.fn_CL_CHAMNHANH_DungChungMay(@Hash, @NsT) END;
            IF @DcmTen2 IS NOT NULL AND dbo.fn_CL_CHAMNHANH_ChoDungChungMay() = 0
                THROW 51338, N'Điện thoại này vừa dùng chấm công cho người khác trong 12 giờ qua. Mỗi người dùng điện thoại của mình.', 1;
            IF @iLenh = 'diem-tim'
            BEGIN
                SELECT (SELECT 1 AS TimThay, t.HoTen, t.MaNhanSu AS MaNV, @DoiTB AS DoiThietBi, @DcmTen2 AS DungChungMay, (SELECT TOP 1 nl.VaiTro FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) nl WHERE nl.NhanSuId = t.Id) AS VaiTro, d.TenDuAn, d.MaDuAn FROM dbo.THONGTINNHANSU t, dbo.DUAN_QUANLYDUAN d WHERE t.Id = @NsT AND d.Id = @DaQ FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
                RETURN;
            END
            -- xác nhận + ảnh chân dung gốc → khoá vào điện thoại này
            DECLARE @j2 VARCHAR(MAX) = (SELECT AnhMat FROM OPENJSON(@j) WITH (AnhMat VARCHAR(MAX) '$.AnhMat'));   -- JSON_VALUE cắt ở 4000 ký tự
            DECLARE @AnhMat VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@j2"))', 'VARBINARY(MAX)');
            IF DATALENGTH(@AnhMat) < 3000 SET @AnhMat = NULL;   -- kích hoạt nhanh: không bắt chụp ảnh (mỗi lượt chấm đã chụp ảnh tại chỗ)
            IF DATALENGTH(@AnhMat) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
            DECLARE @TokTB VARCHAR(40) = LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @TbMoi UNIQUEIDENTIFIER = NEWID();
            BEGIN TRAN;
            /* 14/12 KÍCH HOẠT TRÙNG (chủ dự án): bấm «Đúng, lưu vào máy này» nhiều lần cùng lúc → mỗi lần thu hồi thẻ lần trước, máy giữ nhầm thẻ đã thu hồi (51302).
               Khoá theo người (UPDLOCK + HOLDLOCK) rồi: thẻ điện thoại còn hiệu lực của người này vừa cấp ≤ 120 giây, cùng máy, cùng dự án → dùng lại, không cấp thẻ mới. */
            DECLARE @TbVua UNIQUEIDENTIFIER, @TokVua VARCHAR(40);
            SELECT TOP 1 @TbVua = Id, @TokVua = Token FROM dbo.CL_CHAMNHANH_THE WITH (UPDLOCK, HOLDLOCK)
            WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @NsT AND NgayCap >= DATEADD(SECOND, -120, GETDATE())
              AND ISNULL(HardwareHash, '') = ISNULL(NULLIF(@Hash, ''), '') AND DuAnId = @DaQ
            ORDER BY NgayCap DESC;
            IF @TbVua IS NOT NULL
                SELECT @TbMoi = @TbVua, @TokTB = @TokVua, @DoiTB = 0;
            ELSE
            BEGIN
            -- DUNG-CHUNG-MAY-1212: thẻ cũ cùng máy cũng thu hồi (mỗi người một thẻ điện thoại đang dùng), không báo «đổi thiết bị»
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = CASE WHEN @DoiTB = 1 THEN N'doi-thiet-bi' ELSE N'kich-hoat-lai' END,
                   LyDoThuHoi = CASE WHEN @DoiTB = 1 THEN N'Kích hoạt lại trên điện thoại khác' ELSE N'Kích hoạt lại trên cùng điện thoại' END
            WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @NsT;
            INSERT dbo.CL_CHAMNHANH_THE (Id, Loai, NhanSuId, DuAnId, Token, NguoiCap, HardwareHash, SDT) VALUES (@TbMoi, 'THIETBI', @NsT, @DaQ, @TokTB, N'tu-kich-hoat', NULLIF(@Hash, ''), @Sdt);
            IF @AnhMat IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, NhanSuId, TheId, Data) VALUES ('CHANDUNG', @NsT, @TbMoi, @AnhMat);
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, IP, ThietBi, LAT, LON, DoChinhXacM, CanhBao)
            VALUES ('DIEM', 'OK', CASE WHEN @DoiTB = 1 THEN N'Đổi thiết bị: kích hoạt lại (SĐT + CCCD)' ELSE N'Kích hoạt điện thoại (định danh SĐT + CCCD)' END, @NsT, @DaQ, @TbMoi, @HomNay, @iIP, @iThietBi, @Lat, @Lon, @DoCX,
                    CASE WHEN @DoiTB = 1 THEN N'Đổi thiết bị' END);
            IF @DcmTen2 IS NOT NULL
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, Ngay, IP, ThietBi, CanhBao)
                VALUES ('TB', 'CANHBAO', LEFT(N'Dùng chung máy (xác nhận SĐT + CCCD) — 12 giờ qua máy này đã dùng cho: ' + @DcmTen2, 300), @NsT, @DaQ, @HomNay, @iIP, @iThietBi, N'Dùng chung máy');
            END
            COMMIT;
            IF @DoiTB = 1
            BEGIN
                DECLARE @SkTB NVARCHAR(300) = (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsT) + N' ĐỔI THIẾT BỊ (kích hoạt lại trên điện thoại khác) — kiểm tra lại 1 lần';
                EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DaQ, @SkTB, @u;
            END
            DECLARE @QL1 TINYINT = CASE WHEN @u IS NOT NULL THEN dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaQ) ELSE dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsT AS VARCHAR(36)), @DaQ) END;
            DECLARE @Them1 NVARCHAR(MAX) = (SELECT @TokTB AS ThietBi, NULLIF(@QL1, 0) AS QuanLy, CASE WHEN @QL1 > 0 THEN LOWER(CAST(@DaQ AS VARCHAR(36))) END AS DuAnId,
                                                   CASE WHEN @QL1 > 0 AND @u IS NULL THEN 1 END AS KhongTaiKhoan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            EXEC dbo.sp_CL_CHAMNHANH_CaNhan 'xem', @NsT, NULL, @DaQ, @TbMoi, 'DIEM', @u, @iIP, @iThietBi, @j, 0, @Them1;
            RETURN;
        END

        /* ---- LUỒNG 2: đăng ký nhân sự mới (tạm duyệt) ---- */
        IF @iLenh = 'diem-dangky'
        BEGIN
            DECLARE @HoTenDk NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@j, '$.HoTen'), 200)), @SdtDk VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')),
                    @CccdDk VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.CCCD')), @ToTr UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ToTruongId'));
            IF LEN(@HoTenDk) < 4 OR CHARINDEX(N' ', @HoTenDk) = 0 THROW 51340, N'Nhập đầy đủ họ và tên.', 1;
            IF @SdtDk IS NULL OR LEN(@SdtDk) NOT BETWEEN 10 AND 11 THROW 51341, N'Số điện thoại không hợp lệ.', 1;
            IF @CccdDk IS NULL OR LEN(@CccdDk) NOT IN (9, 12) THROW 51342, N'Số CCCD phải có 12 số (CMND cũ 9 số).', 1;
            IF @ToTr IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @ToTr AND ISNULL(IsDeleted, 0) = 0) THROW 51343, N'Tổ trưởng không hợp lệ.', 1;
            IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND (dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SdtDk OR dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CccdDk))
                THROW 51344, N'Số điện thoại hoặc CCCD đã có trên hệ thống — dùng «Xác nhận hồ sơ» thay vì đăng ký mới.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE TrangThai IN (0, 3) AND (SDT = @SdtDk OR CCCD = @CccdDk))
                THROW 51345, N'Số điện thoại hoặc CCCD này đã đăng ký, đang chờ duyệt.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE TrangThai = 9 AND DuAnId = @DaQ AND (SDT = @SdtDk OR CCCD = @CccdDk))
                THROW 51348, N'Đăng ký với số điện thoại / CCCD này đã bị từ chối tham gia dự án. Liên hệ tổ trưởng nếu có nhầm lẫn.', 1;
            -- 12/12 DANGKY-IP-1212 (chủ dự án): cả tổ đăng ký mới trên MỘT điện thoại / cùng mạng hiện trường → nới giới hạn theo IP:
            --   cho dùng chung máy (CL_DUNGCHUNG_MAY.Bat ≠ false) = $.DangKyMoiIPGio (mặc định 30 / giờ); chặn dùng chung = 5 / giờ như cũ.
            DECLARE @GhDkIP INT = CASE WHEN dbo.fn_CL_CHAMNHANH_ChoDungChungMay() = 1
                                       THEN ISNULL(TRY_CONVERT(INT, JSON_VALUE((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CL_DUNGCHUNG_MAY' AND ISJSON(GiaTri) = 1), '$.DangKyMoiIPGio')), 30)
                                       ELSE 5 END;
            IF @GhDkIP < 1 SET @GhDkIP = 1;
            IF @iIP IS NOT NULL AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY WHERE IP = @iIP AND NgayTao > DATEADD(HOUR, -1, GETDATE())) >= @GhDkIP
                THROW 51346, N'Thiết bị / mạng này đã đăng ký quá nhiều lần trong 1 giờ. Thử lại sau, hoặc nhờ tổ trưởng thêm người lao động.', 1;
            DECLARE @b1 VARCHAR(MAX), @b2 VARCHAR(MAX);
            SELECT @b1 = AnhMat, @b2 = AnhCCCD FROM OPENJSON(@j) WITH (AnhMat VARCHAR(MAX) '$.AnhMat', AnhCCCD VARCHAR(MAX) '$.AnhCCCD');
            DECLARE @AnhM VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b1"))', 'VARBINARY(MAX)'),
                    @AnhC VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b2"))', 'VARBINARY(MAX)');
            IF ISNULL(DATALENGTH(@AnhM), 0) < 3000 OR ISNULL(DATALENGTH(@AnhC), 0) < 3000 THROW 51347, N'Cần chụp ảnh mặt trước CCCD và ảnh chân dung.', 1;
            IF DATALENGTH(@AnhM) > 1500000 OR DATALENGTH(@AnhC) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
            DECLARE @DkMoi UNIQUEIDENTIFIER = NEWID(), @TbDk UNIQUEIDENTIFIER = NEWID(), @TokDk VARCHAR(40) = LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2));
            BEGIN TRAN;
            INSERT dbo.CL_CHAMNHANH_DANGKY (Id, DuAnId, HoTen, SDT, CCCD, ToTruongId, IP, ThietBi, MaXacNhan, LAT, LON, DoChinhXacM)
            VALUES (@DkMoi, @DaQ, @HoTenDk, @SdtDk, @CccdDk, @ToTr, @iIP, @iThietBi, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @Lat, @Lon, @DoCX);
            INSERT dbo.CL_CHAMNHANH_THE (Id, Loai, DangKyId, DuAnId, Token, NguoiCap, HardwareHash, SDT) VALUES (@TbDk, 'THIETBI', @DkMoi, @DaQ, @TokDk, N'tu-dang-ky', NULLIF(@Hash, ''), @SdtDk);
            INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, Data) VALUES ('CHANDUNG', @DkMoi, @TbDk, @AnhM), ('CCCD', @DkMoi, @TbDk, @AnhC);
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DangKyId, DuAnId, TheId, Ngay, IP, ThietBi, LAT, LON, DoChinhXacM, KhoangCachM)
            VALUES ('DIEM', 'OK', N'Đăng ký nhân sự mới (tạm duyệt)', @DkMoi, @DaQ, @TbDk, @HomNay, @iIP, @iThietBi, @Lat, @Lon, @DoCX,
                    dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DaQ), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DaQ), @Lat, @Lon));
            COMMIT;
            DECLARE @SkDk NVARCHAR(300) = N'Nhân sự mới đăng ký: ' + @HoTenDk + N' (SĐT ' + @SdtDk + N') — cần đối chiếu ảnh CCCD';
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DaQ, @SkDk, @u, @ToTr, 1;
            DECLARE @Them2 NVARCHAR(MAX) = (SELECT @TokDk AS ThietBi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            EXEC dbo.sp_CL_CHAMNHANH_CaNhan 'xem', NULL, @DkMoi, @DaQ, @TbDk, 'DIEM', @u, @iIP, @iThietBi, @j, 0, @Them2;
            RETURN;
        END

        /* ---- người đăng ký SỬA LẠI đăng ký bị trả về (hoặc đang chờ) — chỉ bằng điện thoại đã khoá với đăng ký đó ---- */
        IF @iLenh = 'diem-sua'
        BEGIN
            IF @TheId IS NULL OR @DkQ IS NULL THROW 51349, N'Không tìm thấy đăng ký trên điện thoại này.', 1;
            DECLARE @HtS NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@j, '$.HoTen'), 200)), @SdS VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')),
                    @CcS VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.CCCD')), @TtS UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ToTruongId'));
            IF LEN(@HtS) < 4 OR CHARINDEX(N' ', @HtS) = 0 THROW 51340, N'Nhập đầy đủ họ và tên.', 1;
            IF @SdS IS NULL OR LEN(@SdS) NOT BETWEEN 10 AND 11 THROW 51341, N'Số điện thoại không hợp lệ.', 1;
            IF @CcS IS NULL OR LEN(@CcS) NOT IN (9, 12) THROW 51342, N'Số CCCD phải có 12 số (CMND cũ 9 số).', 1;
            IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND (dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SdS OR dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CcS))
                THROW 51344, N'Số điện thoại hoặc CCCD đã có trên hệ thống — dùng «Xác nhận hồ sơ» thay vì đăng ký mới.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id <> @DkQ AND TrangThai IN (0, 3) AND (SDT = @SdS OR CCCD = @CcS))
                THROW 51345, N'Số điện thoại hoặc CCCD này đã có đăng ký khác đang chờ duyệt.', 1;
            DECLARE @s1 VARCHAR(MAX), @s2 VARCHAR(MAX);
            SELECT @s1 = AnhMat, @s2 = AnhCCCD FROM OPENJSON(@j) WITH (AnhMat VARCHAR(MAX) '$.AnhMat', AnhCCCD VARCHAR(MAX) '$.AnhCCCD');
            DECLARE @AnhM2 VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@s1"))', 'VARBINARY(MAX)'),
                    @AnhC2 VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@s2"))', 'VARBINARY(MAX)');
            IF DATALENGTH(@AnhM2) > 1500000 OR DATALENGTH(@AnhC2) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
            BEGIN TRAN;
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET HoTen = @HtS, SDT = @SdS, CCCD = @CcS, ToTruongId = ISNULL(@TtS, ToTruongId), TrangThai = 0, LyDo = NULL, NguoiDuyet = NULL, NgayDuyet = NULL,
                   LAT = ISNULL(@Lat, LAT), LON = ISNULL(@Lon, LON), DoChinhXacM = CASE WHEN @Lat IS NULL THEN DoChinhXacM ELSE @DoCX END,
                   MaXacNhan = ISNULL(MaXacNhan, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)))
            WHERE Id = @DkQ;
            IF DATALENGTH(@AnhM2) >= 3000 BEGIN UPDATE dbo.CL_CHAMNHANH_ANH SET Data = NULL WHERE DangKyId = @DkQ AND Loai = 'CHANDUNG'; INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, Data) VALUES ('CHANDUNG', @DkQ, @TheId, @AnhM2); END
            IF DATALENGTH(@AnhC2) >= 3000 BEGIN UPDATE dbo.CL_CHAMNHANH_ANH SET Data = NULL WHERE DangKyId = @DkQ AND Loai = 'CCCD'; INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, Data) VALUES ('CCCD', @DkQ, @TheId, @AnhC2); END
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DangKyId, DuAnId, TheId, Ngay, IP, ThietBi) VALUES ('DIEM', 'OK', N'Sửa và gửi lại đăng ký', @DkQ, @DaQ, @TheId, @HomNay, @iIP, @iThietBi);
            COMMIT;
            DECLARE @SkS NVARCHAR(300) = N'Nhân sự mới gửi lại đăng ký đã sửa: ' + @HtS + N' (SĐT ' + @SdS + N')';
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DaQ, @SkS, @u, @TtS, 1;
            EXEC dbo.sp_CL_CHAMNHANH_CaNhan 'xem', NULL, @DkQ, @DaQ, @TheId, 'DIEM', @u, @iIP, @iThietBi, @j, 0, @ThemQL;
            RETURN;
        END

        IF @TheId IS NULL
        BEGIN
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, IP, ThietBi, NguoiCham) VALUES (@Cach, 'TUCHOI', N'Thẻ / thiết bị không hợp lệ hoặc đã thu hồi', @iIP, @iThietBi, @u);
            THROW 51302, N'Thẻ chấm công không hợp lệ hoặc đã bị thu hồi. Liên hệ tổ trưởng để cấp lại.', 1;
        END
        /* 07/12 đợt 3: ĐỀ XUẤT tăng ca / nghỉ / chuyển tổ của người lao động (trang quét mã) → sp_CL_DEXUAT */
        IF @iLenh IN ('qr-dx', 'diem-dx', 'qr-dx-ds', 'diem-dx-ds', 'qr-dx-huy', 'diem-dx-huy')
        BEGIN
            IF @NsQ IS NULL OR @DaQ IS NULL THROW 51481, N'Điện thoại / thẻ chưa gắn với hồ sơ người lao động của dự án — chưa gửi đề xuất được.', 1;
            DECLARE @LenhDx VARCHAR(20) = CASE WHEN @iLenh LIKE '%-ds' THEN 'cua-toi' WHEN @iLenh LIKE '%-huy' THEN 'huy' ELSE 'gui' END;
            DECLARE @NguoiDx NVARCHAR(100) = ISNULL(@u, N'ns:' + LOWER(CAST(@NsQ AS VARCHAR(36))));
            EXEC dbo.sp_CL_DEXUAT @LenhDx, @j, @NguoiDx, @NsQ, @DaQ;
            RETURN;
        END
        -- 06/12 (lượt 6) THỜI HẠN: mã / thẻ đang dùng còn ≤ 7 ngày → báo trước cho người lao động trên trang quét (Them.HanDen / HanLoai: THE | MA)
        DECLARE @HanThe DATE = (SELECT HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Id = @TheId AND Loai = 'CANHAN'),
                @HanMa DATE = CASE WHEN @Cach = 'DIEM' AND @DaQ IS NOT NULL THEN (SELECT TOP 1 HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DaQ AND TrangThai = 1 ORDER BY NgayCap DESC) END;
        DECLARE @HanBao DATE = CASE WHEN @HanThe IS NOT NULL AND (@HanMa IS NULL OR @HanThe <= @HanMa) THEN @HanThe ELSE @HanMa END;
        IF @HanBao >= @HomNay AND @HanBao <= DATEADD(DAY, 7, @HomNay)
            SET @ThemQL = JSON_MODIFY(JSON_MODIFY(ISNULL(@ThemQL, N'{}'), '$.HanDen', CONVERT(VARCHAR(10), @HanBao, 23)), '$.HanLoai', CASE WHEN @HanBao = @HanThe THEN 'THE' ELSE 'MA' END);
        DECLARE @Mode VARCHAR(10) = CASE WHEN @iLenh IN ('qr-cham', 'diem-cham') THEN 'cham' WHEN @iLenh IN ('qr-khai', 'diem-khai') THEN 'khai' ELSE 'xem' END;
        IF @DcmTen IS NOT NULL SET @ThemQL = JSON_MODIFY(ISNULL(@ThemQL, N'{}'), '$.DungChungMay', @DcmTen);   -- DUNG-CHUNG-MAY-1212: trang quét hiện cảnh báo vàng
        EXEC dbo.sp_CL_CHAMNHANH_CaNhan @Mode, @NsQ, @DkQ, @DaQ, @TheId, @Cach, @u, @iIP, @iThietBi, @j, @Lech, @ThemQL;
        IF @DcmTen IS NOT NULL AND @Mode IN ('cham', 'khai')
           AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE CachCham = 'TB' AND NhanSuId = @NsQ AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) AND LyDo LIKE N'Dùng chung máy (' + CASE @Mode WHEN 'cham' THEN N'chấm' ELSE N'khai' END + N'%')
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, IP, ThietBi, CanhBao)
            VALUES ('TB', 'CANHBAO', LEFT(N'Dùng chung máy (' + CASE @Mode WHEN 'cham' THEN N'chấm công' ELSE N'khai sản lượng' END + N') — 12 giờ qua máy này đã dùng cho: ' + @DcmTen, 300),
                    @NsQ, @DaQ, NULL, @HomNay, @iIP, @iThietBi, N'Dùng chung máy');
        RETURN;
    END

    /* =============================== CẦN TÀI KHOẢN (hoặc người quản lý quét mã: @u = 'ns:<NhanSuId>') =============================== */
    CanTaiKhoan:
    IF @u IS NULL THROW 51310, N'Vui lòng đăng nhập.', 1;
    /* 06/12: UỶ QUYỀN CHẤM CÔNG NHIỀU CẤP (uq_chamcong_nhieucap_06-12.sql) — tài khoản (chamnhanh-uq-*) và người quản lý quét mã (ql-uq-*) */
    IF @iLenh LIKE 'uq-%' BEGIN EXEC dbo.sp_CL_CHAMNHANH_UYQUYEN @iLenh, @j, @u, @DuAnId; RETURN; END

    /* ---------- cá nhân có tài khoản: bảng chấm công của mình + tự chấm / tự khai ---------- */
    IF @iLenh IN ('toi', 'toi-cham', 'toi-khai', 'toi-dx', 'toi-dx-ds', 'toi-dx-huy')
    BEGIN
        DECLARE @NsTk UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @NsTk IS NULL THROW 51350, N'Tài khoản chưa gắn hồ sơ nhân sự.', 1;
        DECLARE @dsDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @dsDa SELECT DISTINCT n.DuAnId FROM dbo.NHANSUCHINHLY n WHERE n.NhanSuId = @NsTk AND ISNULL(n.IsDeleted, 0) = 0 AND n.DuAnId IS NOT NULL
        UNION SELECT n.DuAnId FROM dbo.HR_NHANSU_DUAN n WHERE n.NhanSuId = @NsTk AND ISNULL(n.IsDeleted, 0) = 0 AND n.DuAnId IS NOT NULL
              AND ISNULL(n.TuNgay, '1900-01-01') <= @HomNay AND ISNULL(n.DenNgay, '9999-12-31') >= @HomNay;
        -- nhân viên công ty: chấm ở dự án vừa quét mã dù không có trong nhân lực dự án
        IF @DuAnId IS NOT NULL AND dbo.fn_CL_CHAMNHANH_TkCongTy(@NsTk) IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0)
            INSERT @dsDa SELECT @DuAnId WHERE NOT EXISTS (SELECT 1 FROM @dsDa WHERE Id = @DuAnId);
        IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM @dsDa WHERE Id = @DuAnId)
            SET @DuAnId = (SELECT TOP 1 x.Id FROM @dsDa x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id ORDER BY dbo.fn_CL_BM12_LaSoHoa(d.Id) DESC, d.MaDuAn);
        IF @DuAnId IS NULL THROW 51351, N'Bạn chưa thuộc dự án số hoá – chỉnh lý nào.', 1;
        IF @iLenh LIKE 'toi-dx%'   -- 07/12 đợt 3: đề xuất tăng ca / nghỉ / chuyển tổ
        BEGIN
            DECLARE @LenhDxT VARCHAR(20) = CASE @iLenh WHEN 'toi-dx-ds' THEN 'cua-toi' WHEN 'toi-dx-huy' THEN 'huy' ELSE 'gui' END;
            EXEC dbo.sp_CL_DEXUAT @LenhDxT, @j, @u, @NsTk, @DuAnId;
            RETURN;
        END
        DECLARE @ThemTk NVARCHAR(MAX) = (SELECT JSON_QUERY((SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn FROM @dsDa x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id ORDER BY d.MaDuAn FOR JSON PATH)) AS DuAn,
                                                CAST(@DuAnId AS VARCHAR(36)) AS DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @ModeTk VARCHAR(10) = CASE @iLenh WHEN 'toi-cham' THEN 'cham' WHEN 'toi-khai' THEN 'khai' ELSE 'xem' END;
        EXEC dbo.sp_CL_CHAMNHANH_CaNhan @ModeTk, @NsTk, NULL, @DuAnId, NULL, 'TK', @u, @iIP, @iThietBi, @j, 0, @ThemTk;
        RETURN;
    END

    /* ---------- 05/12: BẢNG CÔNG THÁNG (đợt 3) — bc-thang · bc-sua · bc-chot · bc-mokhoa ----------
       Phạm vi như «Hôm nay»: ceo / quản trị / quyền xem «Quản lý chấm công» → toàn công ty; còn lại → cấp dưới (nhiều cấp).
       Chốt 3 cấp: 1 trưởng phòng (người quản lý của người đó) · 2 kế toán (quyền Duyệt / Cập nhật «Quản lý chấm công») · 3 ceo (khoá). Sửa tay ngày (có lý do) → bỏ duyệt dòng đó, ghi nhật ký. */
    /* 05/12 đợt 4: CHI PHÍ NHÂN CÔNG TẠM TÍNH (chỉ đọc) — quyền kiểm trong sp_HR_ChiPhiNhanCong_Thang (ceo / quyền xem Lương hoặc Dashboard tài chính) */
    /* 05/12 đợt 5: VẬN HÀNH THÁNG — chi phí chung công ty + nhập doanh thu nhanh (quyền kiểm trong sp_TC_VanHanh: ceo / Dashboard tài chính / Lương) */
    IF @iLenh LIKE 'vh-%'
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51380, N'Cần đăng nhập tài khoản.', 1;
        EXEC dbo.sp_TC_VanHanh @iLenh, @j, @u;
        RETURN;
    END
    IF @iLenh = 'bc-chiphi'
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51380, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @ThCp DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
        EXEC dbo.sp_HR_ChiPhiNhanCong_Thang @ThCp, @u;
        RETURN;
    END
    IF @iLenh IN ('bc-thang', 'bc-sua', 'bc-chot', 'bc-mokhoa')
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51380, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @TkC3 UNIQUEIDENTIFIER, @VtC3 UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkC3 = Id, @VtC3 = VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
        DECLARE @LaCeo3 BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 THEN 1 ELSE 0 END;
        DECLARE @LaKt3 BIT = CASE WHEN @LaCeo3 = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        DECLARE @XemHet3 BIT = CASE WHEN @LaKt3 = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1   /* 07/12: xem TOÀN công ty = Sửa/Duyệt «Quản lý chấm công» hoặc Xem «Lương» (Xem QLCC nằm trong nhóm mặc định — chỉ thấy cấp dưới) */ THEN 1 ELSE 0 END;
        DECLARE @Th3 DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
        SET @Th3 = DATEFROMPARTS(YEAR(@Th3), MONTH(@Th3), 1);
        DECLARE @Th3b DATE = EOMONTH(@Th3);
        -- người trong phạm vi (NV công ty, có làm trong tháng, thuộc diện chấm công)
        DECLARE @Pv3 TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, LaCapDuoi BIT);
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkC3 AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Pv3
        SELECT a.Id, CASE WHEN a.Id IN (SELECT Id FROM cap) THEN 1 ELSE 0 END
        FROM dbo.TAIKHOAN a
        JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0)) AND ISNULL(t.IsDeleted, 0) = 0
        CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @Th3, @Th3b) lk
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin') AND ISNULL(t.IsChamCong, 1) = 1 AND lk.CoLam = 1 AND ISNULL(t.LoaiNhanVienId, 0) <> 9
          AND (@XemHet3 = 1 OR a.Id IN (SELECT Id FROM cap))
        OPTION (MAXRECURSION 10);
        IF NOT EXISTS (SELECT 1 FROM @Pv3) THROW 51381, N'Bạn chưa quản lý nhân viên công ty nào (không có cấp dưới, không có quyền xem «Quản lý chấm công»).', 1;
        DECLARE @Ids3 NVARCHAR(MAX);

        IF @iLenh = 'bc-sua'
        BEGIN
            DECLARE @TkS UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TaiKhoanId')), @NgS DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')),
                    @MaS VARCHAR(5) = UPPER(ISNULL(JSON_VALUE(@j, '$.Ma'), '')), @LyS NVARCHAR(500) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 500)));
            IF NOT EXISTS (SELECT 1 FROM @Pv3 WHERE TkId = @TkS) THROW 51382, N'Người này không thuộc phạm vi bạn quản lý.', 1;
            IF @TkS = @TkC3 AND @LaCeo3 = 0 THROW 51383, N'Không tự sửa công của mình — gửi đơn bổ sung công.', 1;
            IF @LaKt3 = 0 AND dbo.fn_HR_LaQuanLyCua(@u, @TkS) = 0 THROW 51384, N'Chỉ người quản lý trực tiếp / kế toán / ceo được sửa.', 1;
            IF @NgS IS NULL OR @NgS < @Th3 OR @NgS > @Th3b THROW 51385, N'Ngày không thuộc tháng đang xem.', 1;
            IF @MaS NOT IN ('X', 'NP', 'KL', 'WFH', 'CT', 'V', 'BO') THROW 51386, N'Mã không hợp lệ (X đủ công · NP nghỉ phép · KL không lương · WFH tại nhà · CT công tác · V vắng · BO bỏ sửa tay).', 1;
            IF EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG WHERE Thang = @Th3 AND TaiKhoanId = @TkS AND TrangThai = 3) THROW 51387, N'Tháng của người này đã ceo chốt (khoá) — cần ceo mở khoá.', 1;
            DECLARE @SauChiS BIT = ISNULL(dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@Th3), MONTH(@Th3)), 0);   -- 10/12 Đợt 6: lương tháng đã chốt chi trả → chỉ ceo sửa công, ghi «sau chi trả»
            IF @SauChiS = 1 AND @LaCeo3 = 0 THROW 51378, N'Tháng này đã chốt chi trả lương — chỉ ceo được sửa công (có lý do, lưu lịch sử).', 1;
            -- WF-G-1412: quá hạn nhân viên xác nhận → chỉ nhân sự (Sửa / Duyệt «Quản lý chấm công») / ceo sửa; người quản lý trực tiếp không sửa nữa
            DECLARE @SauHan3 BIT = dbo.fn_CC_BangCong_KhoaHan(@Th3);
            IF @SauHan3 = 1 AND @LaKt3 = 0 THROW 51379, N'Bảng công tháng này đã quá hạn xác nhận (khoá) — chỉ nhân sự (Sửa / Duyệt «Quản lý chấm công») hoặc ceo được sửa, có lý do.', 1;
            IF @SauHan3 = 1 AND @MaS <> 'BO' AND @SauChiS = 0 SET @LyS = LEFT(N'[Sau hạn xác nhận] ' + @LyS, 500);
            IF @MaS <> 'BO' AND LEN(@LyS) < 5 THROW 51389, N'Ghi rõ lý do sửa (ít nhất 5 ký tự).', 1;
            UPDATE dbo.HR_CONG_THANG_SUA SET DaHuy = 1, NguoiHuy = @u, NgayHuy = GETDATE() WHERE TaiKhoanId = @TkS AND Ngay = @NgS AND DaHuy = 0;
            IF @MaS <> 'BO' INSERT dbo.HR_CONG_THANG_SUA (TaiKhoanId, Ngay, Ma, LyDo, NguoiSua) VALUES (@TkS, @NgS, @MaS, @LyS, @u);
            UPDATE dbo.HR_CONG_THANG SET TrangThai = 0, NguoiDuyet1 = NULL, NgayDuyet1 = NULL, NguoiDuyet2 = NULL, NgayDuyet2 = NULL WHERE Thang = @Th3 AND TaiKhoanId = @TkS AND TrangThai IN (1, 2);
            INSERT dbo.HR_CONG_THANG_LS (Thang, TaiKhoanId, HanhDong, NoiDung, Nguoi) VALUES (@Th3, @TkS, 'SUA', CONVERT(VARCHAR(10), @NgS, 103) + N' → ' + @MaS + ISNULL(N': ' + NULLIF(@LyS, N''), N'') + CASE WHEN @SauChiS = 1 THEN N' (sửa sau chi trả)' ELSE N'' END, @u);
            SET @Ids3 = (SELECT JSON_QUERY('["' + CAST(@TkS AS VARCHAR(36)) + '"]'));
            EXEC dbo.sp_HR_CongThang_TongHop @Th3, @Ids3, @u;
            SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        IF @iLenh IN ('bc-chot', 'bc-mokhoa')
        BEGIN
            DECLARE @Chon3 TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY);
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1 INSERT @Chon3 SELECT TkId FROM @Pv3;
            ELSE INSERT @Chon3 SELECT DISTINCT p.TkId FROM OPENJSON(@j, '$.Ids') x JOIN @Pv3 p ON p.TkId = TRY_CONVERT(UNIQUEIDENTIFIER, x.value);
            DECLARE @SoC3 INT = 0;
            IF @iLenh = 'bc-mokhoa'
            BEGIN
                IF @LaCeo3 = 0 THROW 51379, N'Chỉ ceo mở khoá bảng công đã chốt.', 1;
                UPDATE c SET TrangThai = 0, NguoiChot = NULL, NgayChot = NULL, NguoiDuyet2 = NULL, NgayDuyet2 = NULL, NguoiDuyet1 = NULL, NgayDuyet1 = NULL
                FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId WHERE c.Thang = @Th3 AND c.TrangThai > 0;
                SET @SoC3 = @@ROWCOUNT;
                INSERT dbo.HR_CONG_THANG_LS (Thang, HanhDong, NoiDung, Nguoi) VALUES (@Th3, 'MOKHOA', CAST(@SoC3 AS NVARCHAR(10)) + N' người — ' + ISNULL(LEFT(JSON_VALUE(@j, '$.LyDo'), 300), N''), @u);
                SELECT (SELECT @SoC3 AS SoXuLy FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
            END
            -- tổng hợp lại trước khi chốt (dòng tạm tính lấy số mới nhất)
            SET @Ids3 = (SELECT '[' + STRING_AGG('"' + CAST(TkId AS VARCHAR(36)) + '"', ',') + ']' FROM @Chon3);
            IF @Ids3 IS NOT NULL EXEC dbo.sp_HR_CongThang_TongHop @Th3, @Ids3, @u;
            -- 10/12 Đợt 7: nhân viên khiếu nại bảng công chưa được xử lý → không duyệt / chốt người đó (xử lý khiếu nại trước)
            DECLARE @SoKn3 INT = 0;
            DELETE x FROM @Chon3 x WHERE EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG_NVXN v WHERE v.Thang = @Th3 AND v.TaiKhoanId = x.TkId AND v.TrangThai = 'KHIEUNAI' AND v.NgayXuLy IS NULL);
            SET @SoKn3 = @@ROWCOUNT;
            IF @LaCeo3 = 1
                UPDATE c SET TrangThai = 3, NguoiChot = @u, NgayChot = GETDATE(), LechSauChot = 0 FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId WHERE c.Thang = @Th3 AND c.TrangThai < 3;
            ELSE IF @LaKt3 = 1
                UPDATE c SET TrangThai = 2, NguoiDuyet2 = @u, NgayDuyet2 = GETDATE() FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId WHERE c.Thang = @Th3 AND c.TrangThai < 2 AND c.TaiKhoanId <> @TkC3;
            ELSE
                UPDATE c SET TrangThai = 1, NguoiDuyet1 = @u, NgayDuyet1 = GETDATE() FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId
                WHERE c.Thang = @Th3 AND c.TrangThai = 0 AND c.TaiKhoanId <> @TkC3 AND dbo.fn_HR_LaQuanLyCua(@u, c.TaiKhoanId) = 1;
            SET @SoC3 = @@ROWCOUNT;
            INSERT dbo.HR_CONG_THANG_LS (Thang, HanhDong, NoiDung, Nguoi) VALUES (@Th3, CASE WHEN @LaCeo3 = 1 THEN 'CHOT' WHEN @LaKt3 = 1 THEN 'DUYET_KT' ELSE 'DUYET_TP' END, CAST(@SoC3 AS NVARCHAR(10)) + N' người', @u);
            SELECT (SELECT @SoC3 AS SoXuLy, CASE WHEN @LaCeo3 = 1 THEN 3 WHEN @LaKt3 = 1 THEN 2 ELSE 1 END AS Cap, @SoKn3 AS SoKhieuNai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        -- bc-thang: tổng hợp lại dòng tạm tính rồi trả bảng
        SET @Ids3 = (SELECT '[' + STRING_AGG('"' + CAST(TkId AS VARCHAR(36)) + '"', ',') + ']' FROM @Pv3);
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.KhongTongHop')), 0) = 0 EXEC dbo.sp_HR_CongThang_TongHop @Th3, @Ids3, @u;
        SELECT (SELECT CONVERT(VARCHAR(7), @Th3, 126) AS Thang, @LaCeo3 AS LaCeo, @LaKt3 AS LaKeToan,
                       CASE WHEN @LaCeo3 = 1 OR (dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') | dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'dashboardtaichinhcontroller')) & 1 = 1 THEN 1 ELSE 0 END AS XemChiPhi,
                       (SELECT TOP 1 CongChuan FROM dbo.HR_CONG_THANG WHERE Thang = @Th3) AS CongChuan,
                       CONVERT(VARCHAR(10), dbo.fn_CC_BangCong_HanXn(@Th3), 23) AS HanXacNhan,
                       (SELECT COUNT(*) FROM dbo.HR_CC_DOICA d WHERE d.TrangThai = 'CHO' AND d.TaiKhoanId <> @TkC3 AND (@LaKt3 = 1 OR dbo.fn_HR_LaQuanLyCua(@u, d.TaiKhoanId) = 1)) AS DoiCaCho,   -- Đợt 8   -- Đợt 7: hạn nhân viên xác nhận (quá hạn không phản hồi = đồng ý)
                       JSON_QUERY(ISNULL((SELECT CAST(c.TaiKhoanId AS VARCHAR(36)) AS TkId, c.HoTen, c.PhongBan, c.CongChuan, c.NgayCong, c.GioCong, c.GioOT, c.SoMuon, c.PhutMuon, c.ThieuRa, c.Vang,
                                                 c.NghiPhep, c.NghiKhongLuong, c.LamTaiNha, c.CongTac, c.TrangThai, c.LechSauChot, c.NguoiDuyet1, c.NguoiDuyet2, c.NguoiChot,
                                                 (SELECT TOP (1) l.LoaiNhanVienId FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId OR (t.NhanSuId IS NULL AND n.MaNhanSu IN (t.MaNV, t.UserName) AND ISNULL(n.IsDeleted, 0) = 0)
                                                  CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @Th3b) l WHERE t.Id = c.TaiKhoanId) AS LoaiNv, (SELECT TOP (1) tk.MaNV FROM dbo.TAIKHOAN tk WHERE tk.Id = c.TaiKhoanId) AS MaNv,
                                                 p.LaCapDuoi, CASE WHEN c.TaiKhoanId = @TkC3 THEN 1 ELSE 0 END AS LaToi, JSON_QUERY(c.ChiTiet) AS Ngay,
                                                 c.OtKhai, c.OtLech, xn.TrangThai AS NvXn, v.NoiDung AS NvNoiDung, v.TraLoi AS NvTraLoi, v.NguoiXuLy AS NvNguoiXuLy,   -- Đợt 7
                                                 CONVERT(VARCHAR(16), v.NgayGui, 120) AS NvNgayGui,
                                                 (SELECT SUM(pn.ConLai) FROM dbo.fn_HR_PhepNam(YEAR(@Th3), c.TaiKhoanId) pn WHERE pn.LaPhepNam = 1) AS PhepConLai,   -- Đợt 8: phép năm còn (giờ)
                                                 ot.GioDuyet AS OtDuyet, ot.GioChoCon AS OtChoCon, ot.GioChoHt AS OtChoHt   -- Đợt 8: OT theo luồng duyệt việc con / hoàn thành
                                          FROM dbo.HR_CONG_THANG c JOIN @Pv3 p ON p.TkId = c.TaiKhoanId
                                          LEFT JOIN dbo.HR_CONG_THANG_NVXN v ON v.Thang = c.Thang AND v.TaiKhoanId = c.TaiKhoanId
                                          CROSS APPLY dbo.fn_CC_BangCong_NvXn(c.Thang, c.TaiKhoanId) xn
                                          OUTER APPLY (SELECT SUM(GioDuyet) AS GioDuyet, SUM(GioChoCon) AS GioChoCon, SUM(GioChoHt) AS GioChoHt FROM dbo.fn_CC_OT_TrangThai(@Th3, EOMONTH(@Th3), c.TaiKhoanId)) ot
                                          WHERE c.Thang = @Th3
                                          ORDER BY c.PhongBan, c.HoTen FOR JSON PATH), N'[]')) AS Ds,
                       JSON_QUERY(ISNULL((SELECT TOP 30 CONVERT(VARCHAR(16), l.Luc, 120) AS Luc, l.Nguoi, l.HanhDong, l.NoiDung, (SELECT TOP 1 HoTen FROM dbo.HR_CONG_THANG x WHERE x.Thang = @Th3 AND x.TaiKhoanId = l.TaiKhoanId) AS HoTen
                                          FROM dbo.HR_CONG_THANG_LS l WHERE l.Thang = @Th3 AND (l.TaiKhoanId IS NULL OR l.TaiKhoanId IN (SELECT TkId FROM @Pv3)) ORDER BY l.Id DESC FOR JSON PATH), N'[]')) AS NhatKy
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 05/12: CHẤM CÔNG CỦA TÔI (nhân viên tự phục vụ) + ĐƠN BỔ SUNG CÔNG ----------
       ct-thang       : lịch tháng của tôi (Thang = 'yyyy-MM'): giờ vào / ra (công ty hoặc mã QR dự án), muộn, thiếu ra, nghỉ phép, làm tại nhà, đơn bổ sung.
       ct-bosung      : gửi / sửa đơn bổ sung công một ngày (quên vào / ra, công tác…) → báo người quản lý trực tiếp.
       ct-bosung-huy  : tự huỷ đơn đang chờ.
       hn-bosung      : (người quản lý) đơn chờ duyệt trong phạm vi.  hn-bosung-duyet: duyệt / từ chối nhiều đơn → ghi CHAMCONG (bản cũ vào CHAMCONG_LICHSU), báo người gửi. */
    IF @iLenh IN ('ct-thang', 'ct-bosung', 'ct-bosung-huy', 'hn-bosung', 'hn-bosung-duyet')
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51392, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @TkB UNIQUEIDENTIFIER, @NsB UNIQUEIDENTIFIER, @VtB UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkB = a.Id, @VtB = a.VaiTroId, @NsB = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0))
        FROM dbo.TAIKHOAN a WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0;
        DECLARE @CaB UNIQUEIDENTIFIER, @CaBdB TIME, @CaKtB TIME;
        SELECT TOP 1 @CaB = Id, @CaBdB = ThoiGianBatDau, @CaKtB = ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
        DECLARE @LaSep BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;

        IF @iLenh = 'ct-thang'
        BEGIN
            DECLARE @T1 DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
            SET @T1 = DATEFROMPARTS(YEAR(@T1), MONTH(@T1), 1);
            DECLARE @T2 DATE = EOMONTH(@T1);
            DECLARE @Ng TABLE (Ngay DATE PRIMARY KEY);
            ;WITH n AS (SELECT 0 AS i UNION ALL SELECT i + 1 FROM n WHERE i < 30) INSERT @Ng SELECT DATEADD(DAY, i, @T1) FROM n WHERE DATEADD(DAY, i, @T1) <= @T2;
            DECLARE @NgKq NVARCHAR(MAX) = (
                SELECT CONVERT(VARCHAR(10), g.Ngay, 23) AS Ngay, DATEPART(WEEKDAY, g.Ngay) AS Thu, (DATEDIFF(DAY, '19000101', g.Ngay) % 7) AS T0,   -- T0: 0 = thứ Hai … 6 = Chủ nhật
                       CASE WHEN g.Ngay > @HomNay THEN 1 ELSE 0 END AS TuongLai,
                       CONVERT(VARCHAR(5), cc.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), cc.GioRa, 108) AS GioRa, cc.Nguon,
                       CASE WHEN cc.GioVao IS NOT NULL AND CAST(cc.GioVao AS TIME) > DATEADD(MINUTE, 15, ISNULL(@CaBdB, '08:00')) THEN DATEDIFF(MINUTE, ISNULL(@CaBdB, '08:00'), CAST(cc.GioVao AS TIME)) ELSE 0 END AS Muon,
                       CASE WHEN cc.GioVao IS NOT NULL AND cc.GioRa IS NULL AND (g.Ngay < @HomNay OR CAST(GETDATE() AS TIME) > DATEADD(MINUTE, 60, ISNULL(@CaKtB, '17:15'))) THEN 1 ELSE 0 END AS ThieuRa,
                       np.TrangThaiDuyetId AS Nghi, CAST(np.Id AS VARCHAR(36)) AS NghiId, wf.TrangThaiDuyetId AS Wfh,
                       bs.TrangThai AS BoSung, CAST(bs.Id AS VARCHAR(36)) AS BoSungId, CONVERT(VARCHAR(5), bs.GioVao, 108) AS BsVao, CONVERT(VARCHAR(5), bs.GioRa, 108) AS BsRa, bs.LyDo AS BsLyDo, bs.GhiChuDuyet AS BsGhiChu
                FROM @Ng g
                OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa, 'CTY' AS Nguon FROM dbo.CHAMCONG c WHERE c.NhanVienId = @TkB AND CAST(c.NgayThang AS DATE) = g.Ngay AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.GioVao) c0
                OUTER APPLY (SELECT MIN(CASE WHEN l.Loai = 'VAO' THEN l.GioGhi END) AS GioVao, MAX(CASE WHEN l.Loai = 'RA' THEN l.GioGhi END) AS GioRa
                             FROM dbo.CL_CHAMNHANH_LOG l WHERE c0.GioVao IS NULL AND @NsB IS NOT NULL AND l.NhanSuId = @NsB AND l.Ngay = g.Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')) c1
                CROSS APPLY (SELECT ISNULL(c0.GioVao, c1.GioVao) AS GioVao, CASE WHEN c0.GioVao IS NOT NULL THEN c0.GioRa ELSE c1.GioRa END AS GioRa,
                                    CASE WHEN c0.GioVao IS NOT NULL THEN 'CTY' WHEN c1.GioVao IS NOT NULL THEN 'DUAN' END AS Nguon) cc
                OUTER APPLY (SELECT TOP 1 n.Id, n.TrangThaiDuyetId FROM dbo.NS_NGHIPHEP n WHERE n.UserId = @TkB AND ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (0, 1, 2)
                               AND CAST(n.TuNgay AS DATE) <= g.Ngay AND CAST(ISNULL(n.DenNgay, n.TuNgay) AS DATE) >= g.Ngay ORDER BY n.TrangThaiDuyetId DESC) np
                OUTER APPLY (SELECT TOP 1 w.TrangThaiDuyetId FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = @TkB AND ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId IN (0, 1, 2) AND CAST(w.ThoiGian AS DATE) = g.Ngay ORDER BY w.TrangThaiDuyetId DESC) wf
                OUTER APPLY (SELECT TOP 1 b.Id, b.TrangThai, b.GioVao, b.GioRa, b.LyDo, b.GhiChuDuyet FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = @TkB AND b.Ngay = g.Ngay AND b.TrangThai IN (0, 1, 9) ORDER BY b.NgayTao DESC) bs
                ORDER BY g.Ngay FOR JSON PATH);
            SELECT (SELECT CONVERT(VARCHAR(7), @T1, 126) AS Thang, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay, CONVERT(VARCHAR(5), @CaBdB, 108) AS CaBatDau, CONVERT(VARCHAR(5), @CaKtB, 108) AS CaKetThuc,
                           (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsB) AS HoTen,
                           (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId WHERE a.Id = @TkB) AS QuanLy,
                           JSON_QUERY(ISNULL(@NgKq, N'[]')) AS Ngay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        IF @iLenh = 'ct-bosung'
        BEGIN
            DECLARE @NgB DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @VaoB TIME = TRY_CONVERT(TIME, NULLIF(JSON_VALUE(@j, '$.GioVao'), '')), @RaB TIME = TRY_CONVERT(TIME, NULLIF(JSON_VALUE(@j, '$.GioRa'), ''));
            DECLARE @LoaiB VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Loai'), 'KHAC')), @LyDoB NVARCHAR(500) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 500)));
            IF @TkB IS NULL THROW 51393, N'Không tìm thấy tài khoản.', 1;
            IF @NgB IS NULL OR @NgB > @HomNay THROW 51394, N'Chọn ngày cần bổ sung (không quá hôm nay).', 1;
            IF @NgB < DATEADD(DAY, -35, @HomNay) THROW 51395, N'Chỉ xin bổ sung công trong vòng 35 ngày.', 1;
            IF @LoaiB = 'GIAITRINH' SELECT @VaoB = NULL, @RaB = NULL;   -- 10/12 Đợt 5: giải trình đi muộn / về sớm — không đổi giờ
            ELSE IF @VaoB IS NULL AND @RaB IS NULL THROW 51396, N'Nhập giờ vào hoặc giờ ra cần bổ sung.', 1;
            IF @VaoB IS NOT NULL AND @RaB IS NOT NULL AND @RaB <= @VaoB THROW 51397, N'Giờ ra phải sau giờ vào.', 1;
            IF LEN(@LyDoB) < 5 THROW 51398, N'Ghi rõ lý do (ít nhất 5 ký tự).', 1;
            IF @LoaiB NOT IN ('QUENVAO', 'QUENRA', 'CONGTAC', 'KHAC', 'GIAITRINH') SET @LoaiB = 'KHAC';
            DECLARE @IdB UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.HR_CHAMCONG_BOSUNG WHERE TaiKhoanId = @TkB AND Ngay = @NgB AND TrangThai = 0);
            IF @IdB IS NOT NULL UPDATE dbo.HR_CHAMCONG_BOSUNG SET GioVao = @VaoB, GioRa = @RaB, Loai = @LoaiB, LyDo = @LyDoB, NgayTao = GETDATE() WHERE Id = @IdB;
            ELSE BEGIN SET @IdB = NEWID(); INSERT dbo.HR_CHAMCONG_BOSUNG (Id, TaiKhoanId, Ngay, GioVao, GioRa, Loai, LyDo, NguoiTao) VALUES (@IdB, @TkB, @NgB, @VaoB, @RaB, @LoaiB, @LyDoB, @u); END
            DECLARE @TenB NVARCHAR(200) = ISNULL((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsB), @u);
            DECLARE @TdB NVARCHAR(300) = LEFT(@TenB + CASE WHEN @LoaiB = 'GIAITRINH' THEN N' giải trình đi muộn / về sớm ngày ' ELSE N' xin bổ sung công ngày ' END + CONVERT(VARCHAR(10), @NgB, 103), 300);
            DECLARE @NdBs NVARCHAR(600) = LEFT(ISNULL(N'Vào ' + CONVERT(VARCHAR(5), @VaoB, 108), N'') + ISNULL(N' · ra ' + CONVERT(VARCHAR(5), @RaB, 108), N'') + N' — ' + @LyDoB, 600);
            EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkB, @TdB, @NdBs, N'/Home/Index?tab=chamcong', @u, 'warn';
            SELECT (SELECT CAST(@IdB AS VARCHAR(36)) AS Id, (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId WHERE a.Id = @TkB) AS GuiToi, dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@NgB), MONTH(@NgB)) AS KhoaChiTra FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        IF @iLenh = 'ct-bosung-huy'
        BEGIN
            UPDATE dbo.HR_CHAMCONG_BOSUNG SET TrangThai = 8, NgayDuyet = GETDATE(), NguoiDuyet = @u WHERE Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')) AND TaiKhoanId = @TkB AND TrangThai = 0;
            SELECT (SELECT @@ROWCOUNT AS SoHuy FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        -- người quản lý: đơn trong phạm vi = ceo / quyền duyệt Quản lý chấm công → tất cả; còn lại → đơn của cấp dưới (nhiều cấp)
        DECLARE @DsB TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @DsB SELECT b.Id FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TrangThai = 0 AND b.TaiKhoanId <> ISNULL(@TkB, '00000000-0000-0000-0000-000000000000')
            AND (@LaSep = 1 OR dbo.fn_HR_LaQuanLyCua(@u, b.TaiKhoanId) = 1);
        IF @iLenh = 'hn-bosung'
        BEGIN
            SET @kq = (SELECT CAST(b.Id AS VARCHAR(36)) AS Id, CAST(b.TaiKhoanId AS VARCHAR(36)) AS TkId, a.UserName, ISNULL(t.HoTen, a.UserName) AS HoTen,
                              (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)) AS PhongBan,
                              CONVERT(VARCHAR(10), b.Ngay, 23) AS Ngay, CONVERT(VARCHAR(5), b.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), b.GioRa, 108) AS GioRa, b.Loai, b.LyDo,
                              CONVERT(VARCHAR(16), b.NgayTao, 120) AS NgayTao,
                              (SELECT TOP 1 CONVERT(VARCHAR(5), c.GioVao, 108) + ISNULL(N' – ' + CONVERT(VARCHAR(5), c.GioRa, 108), N' – ?') FROM dbo.CHAMCONG c WHERE c.NhanVienId = b.TaiKhoanId AND CAST(c.NgayThang AS DATE) = b.Ngay AND ISNULL(c.IsDeleted, 0) = 0) AS HienCo
                       FROM @DsB x JOIN dbo.HR_CHAMCONG_BOSUNG b ON b.Id = x.Id JOIN dbo.TAIKHOAN a ON a.Id = b.TaiKhoanId
                       LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 y.Id FROM dbo.THONGTINNHANSU y WHERE y.MaNhanSu = a.UserName AND ISNULL(y.IsDeleted, 0) = 0))
                       ORDER BY b.Ngay DESC, b.NgayTao FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        -- hn-bosung-duyet
        DECLARE @DuyetB BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Duyet')), 1), @GcB NVARCHAR(500) = LEFT(JSON_VALUE(@j, '$.GhiChu'), 500);
        IF @DuyetB = 0 AND LEN(ISNULL(@GcB, N'')) < 3 THROW 51399, N'Từ chối cần ghi lý do.', 1;
        DECLARE @ChonB TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ChonB SELECT DISTINCT x.Id FROM OPENJSON(@j, '$.Ids') j JOIN @DsB x ON x.Id = TRY_CONVERT(UNIQUEIDENTIFIER, j.value);
        IF NOT EXISTS (SELECT 1 FROM @ChonB) THROW 51388, N'Không có đơn nào bạn được duyệt (đã xử lý, hoặc không thuộc người bạn quản lý).', 1;
        DECLARE @bId UNIQUEIDENTIFIER, @bTk UNIQUEIDENTIFIER, @bNg DATE, @bV TIME, @bR TIME, @bLy NVARCHAR(500), @ccId UNIQUEIDENTIFIER, @SoB INT = 0, @bLoai VARCHAR(10), @bKhoa BIT, @BoQuaB INT = 0, @CeoB BIT = dbo.fn_HT_LaCeoDonVi(@u);
        DECLARE cb CURSOR LOCAL FAST_FORWARD FOR SELECT b.Id, b.TaiKhoanId, b.Ngay, b.GioVao, b.GioRa, b.LyDo, b.Loai FROM @ChonB x JOIN dbo.HR_CHAMCONG_BOSUNG b ON b.Id = x.Id;
        OPEN cb; FETCH NEXT FROM cb INTO @bId, @bTk, @bNg, @bV, @bR, @bLy, @bLoai;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @bKhoa = dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@bNg), MONTH(@bNg));   -- 10/12 Đợt 5: tháng đã chốt chi trả → chỉ ceo duyệt (ghi «sau chi trả»)
            IF @DuyetB = 1 AND @bKhoa = 1 AND @CeoB = 0
            BEGIN
                SET @BoQuaB += 1;
                FETCH NEXT FROM cb INTO @bId, @bTk, @bNg, @bV, @bR, @bLy, @bLoai;
                CONTINUE;
            END
            IF @bKhoa = 1 SET @bLy = LEFT(@bLy + N' (duyệt sau chi trả)', 500);
            -- WF-G-1412: quá hạn xác nhận bảng công → chỉ nhân sự (Sửa / Duyệt «Quản lý chấm công») / ceo duyệt; người quản lý bỏ qua (đơn giữ chờ)
            IF @DuyetB = 1 AND @bKhoa = 0 AND dbo.fn_CC_BangCong_KhoaHan(@bNg) = 1
            BEGIN
                IF @CeoB = 0 AND dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 = 0
                BEGIN
                    SET @BoQuaB += 1;
                    FETCH NEXT FROM cb INTO @bId, @bTk, @bNg, @bV, @bR, @bLy, @bLoai;
                    CONTINUE;
                END
                SET @bLy = LEFT(@bLy + N' (duyệt sau hạn xác nhận)', 500);
            END
            BEGIN TRAN;
            SET @ccId = NULL;
            IF @DuyetB = 1 AND ISNULL(@bLoai, '') <> 'GIAITRINH'
            BEGIN
                SELECT TOP 1 @ccId = Id FROM dbo.CHAMCONG WHERE NhanVienId = @bTk AND CAST(NgayThang AS DATE) = @bNg AND ISNULL(IsDeleted, 0) = 0 ORDER BY GioVao;
                IF @ccId IS NOT NULL
                BEGIN
                    INSERT dbo.CHAMCONG_LICHSU (Id, LienKetId, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua)
                    SELECT NEWID(), Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50) FROM dbo.CHAMCONG WHERE Id = @ccId;
                    UPDATE dbo.CHAMCONG SET GioVao = ISNULL(CAST(@bNg AS DATETIME) + CAST(@bV AS DATETIME), GioVao), GioRa = ISNULL(CAST(@bNg AS DATETIME) + CAST(@bR AS DATETIME), GioRa),
                           GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + N'Bổ sung công (duyệt ' + @u + N'): ' + @bLy, 1000), NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
                    WHERE Id = @ccId;
                END
                ELSE
                BEGIN
                    SET @ccId = NEWID();
                    INSERT dbo.CHAMCONG (Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, GhiChu, NgayTao, NguoiTao, IsDeleted, IsChamCongTaiHienTruong)
                    VALUES (@ccId, @bTk, CAST(@bNg AS DATETIME), @CaB, CASE WHEN @bV IS NOT NULL THEN CAST(@bNg AS DATETIME) + CAST(@bV AS DATETIME) END, CASE WHEN @bR IS NOT NULL THEN CAST(@bNg AS DATETIME) + CAST(@bR AS DATETIME) END,
                            LEFT(N'Bổ sung công (duyệt ' + @u + N'): ' + @bLy, 1000), GETDATE(), LEFT(@u, 50), 0, 0);
                END
            END
            UPDATE dbo.HR_CHAMCONG_BOSUNG SET TrangThai = CASE WHEN @DuyetB = 1 THEN 1 ELSE 9 END, NguoiDuyet = @u, NgayDuyet = GETDATE(), GhiChuDuyet = @GcB, ChamCongId = @ccId WHERE Id = @bId;
            DECLARE @NdKq NVARCHAR(MAX) = (SELECT Nd = CASE WHEN @bLoai = 'GIAITRINH' THEN N'Giải trình ngày ' ELSE N'Đơn bổ sung công ngày ' END + CONVERT(VARCHAR(10), @bNg, 103) + CASE WHEN @DuyetB = 1 THEN N' đã được duyệt.' ELSE N' bị từ chối: ' + ISNULL(@GcB, N'') END, Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @bTk, 'NHAC', CASE WHEN @DuyetB = 1 THEN N'Bổ sung công đã duyệt' ELSE N'Bổ sung công bị từ chối' END, @NdKq, N'/Home/Index?tab=congtoi', CASE WHEN @DuyetB = 1 THEN 'info' ELSE 'bad' END, 0, 0, GETDATE(), LEFT(@u, 100), GETDATE());
            COMMIT;
            SET @SoB += 1;
            FETCH NEXT FROM cb INTO @bId, @bTk, @bNg, @bV, @bR, @bLy, @bLoai;
        END
        CLOSE cb; DEALLOCATE cb;
        SELECT (SELECT @SoB AS SoXuLy, @BoQuaB AS SoBoQua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 05/12: BẢNG ĐIỀU HÀNH CHẤM CÔNG HÔM NAY (người quản lý / ceo) ----------
       hn-tongquan: một màn gom NV công ty (CHAMCONG) + nghỉ phép (NS_NGHIPHEP) + làm tại nhà (NS_LAMVIECTAINHA) + thời vụ theo dự án (CL_CHAMNHANH_*).
         Phạm vi: ceo / quản trị / có quyền XEM «Quản lý chấm công» → toàn công ty; còn lại → cấp dưới (TAIKHOAN.NguoiQuanLyId, nhiều cấp).
         Trạng thái mỗi người: CHUA chưa chấm · VAO đã vào (chưa ra) · DU đủ vào/ra · NGHI nghỉ phép đã duyệt · XINNGHI xin nghỉ chờ duyệt · WFH làm tại nhà.
         Đi muộn: giờ vào > giờ bắt đầu ca + 15 phút. Thiếu ra: chưa ra khi đã qua giờ kết thúc ca + 60 phút (hoặc ngày đã qua).
       hn-nhac: nhắc người CHƯA chấm (Ids = tài khoản, hoặc TatCa = 1) — chuông thông báo, mỗi người tối đa 1 lần / ngày. */
    IF @iLenh IN ('hn-tongquan', 'hn-nhac')
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51390, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @TkH UNIQUEIDENTIFIER, @VtH UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkH = Id, @VtH = VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
        DECLARE @HnTatCa BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;   /* 07/12: toàn công ty = Sửa/Duyệt QLCC hoặc Xem Lương */
        DECLARE @HnSua BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;   -- 07/12: tính một lần
        DECLARE @CaBd TIME, @CaKt TIME;
        SELECT TOP 1 @CaBd = ThoiGianBatDau, @CaKt = ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
        SELECT @CaBd = ISNULL(@CaBd, '08:00'), @CaKt = ISNULL(@CaKt, '17:15');
        DECLARE @QuaRa BIT = CASE WHEN @Ngay < @HomNay OR CAST(GETDATE() AS TIME) > DATEADD(MINUTE, 60, @CaKt) THEN 1 ELSE 0 END;
        DECLARE @KhoaNhac NVARCHAR(40) = N'NHACCC|' + CONVERT(VARCHAR(10), @Ngay, 23);
        -- người trong phạm vi
        DECLARE @Pv TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, NsId UNIQUEIDENTIFIER, UserName NVARCHAR(100), HoTen NVARCHAR(200), PhongBan NVARCHAR(300), QuanLy NVARCHAR(100));
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkH AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Pv
        SELECT a.Id, t.Id, a.UserName, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), a.UserName),
               (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)),
               (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN q WHERE q.Id = a.NguoiQuanLyId)
        FROM dbo.TAIKHOAN a
        JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0)) AND ISNULL(t.IsDeleted, 0) = 0   -- TK chưa gắn hồ sơ: khớp mã
        CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @Ngay, @Ngay) lk
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin')
          AND ISNULL(t.IsChamCong, 1) = 1 AND lk.CoLam = 1 AND ISNULL(t.LoaiNhanVienId, 0) <> 9
          AND a.Id NOT IN (SELECT TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds())   -- 14/12/2026 miễn điểm danh (Cấu hình chung CC_MIEN_DIEMDANH, vd Ban Giám đốc): không tính / không nhắc
          AND (@HnTatCa = 1 OR a.Id IN (SELECT Id FROM cap))
        OPTION (MAXRECURSION 10);
        DECLARE @Hn TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, TrangThai VARCHAR(10), GioVao DATETIME, GioRa DATETIME, Muon INT, ThieuRa BIT, HienTruong NVARCHAR(200), NghiId UNIQUEIDENTIFIER, WfhId UNIQUEIDENTIFIER, DaNhac BIT);
        INSERT @Hn
        SELECT p.TkId,
               CASE WHEN np.Id IS NOT NULL AND np.TrangThaiDuyetId = 2 AND cc.GioVao IS NULL THEN 'NGHI'
                    WHEN wf.Id IS NOT NULL AND cc.GioVao IS NULL THEN 'WFH'
                    WHEN cc.GioVao IS NULL AND np.Id IS NOT NULL THEN 'XINNGHI'
                    WHEN cc.GioVao IS NULL THEN 'CHUA'
                    WHEN cc.GioRa IS NULL THEN 'VAO' ELSE 'DU' END,
               cc.GioVao, cc.GioRa,
               CASE WHEN cc.GioVao IS NOT NULL AND ctx.Loai IS NULL AND CAST(cc.GioVao AS TIME) > DATEADD(MINUTE, 15, ISNULL(ca.ThoiGianBatDau, @CaBd)) THEN DATEDIFF(MINUTE, ISNULL(ca.ThoiGianBatDau, @CaBd), CAST(cc.GioVao AS TIME)) ELSE 0 END,
               CASE WHEN cc.GioVao IS NOT NULL AND cc.GioRa IS NULL AND @QuaRa = 1 THEN 1 ELSE 0 END,
               CASE WHEN cc.GhiChu LIKE N'%hiện trường%' OR cc.GhiChu LIKE N'%Quét mã dự án%' OR cc.GhiChu LIKE N'Dự án %' THEN LEFT(cc.GhiChu, 200) WHEN cc.IsChamCongTaiHienTruong = 1 THEN N'tại hiện trường' END,
               CASE WHEN np.Id IS NOT NULL THEN np.Id END, wf.Id,
               CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = p.TkId AND x.LoaiNhac = 'NHAC' AND x.NgayTao >= CAST(@Ngay AS DATETIME) AND x.NoiDung LIKE N'%' + @KhoaNhac + N'%') THEN 1 ELSE 0 END
        FROM @Pv p
        OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa, c.GhiChu, c.IsChamCongTaiHienTruong, c.CaLamViecId FROM dbo.CHAMCONG c WHERE c.NhanVienId = p.TkId AND CAST(c.NgayThang AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.GioVao) c0
        -- 05/12: CTV / nhân viên chấm bằng mã QR dự án (chấm công nhanh) — không có dòng CHAMCONG → lấy giờ vào / ra từ nhật ký dự án
        OUTER APPLY (SELECT MIN(CASE WHEN l.Loai = 'VAO' THEN l.GioGhi END) AS GioVao, MAX(CASE WHEN l.Loai = 'RA' THEN l.GioGhi END) AS GioRa,
                            N'Dự án ' + MAX(d.MaDuAn) AS GhiChu
                     FROM dbo.CL_CHAMNHANH_LOG l LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = l.DuAnId
                     WHERE c0.GioVao IS NULL AND l.NhanSuId = p.NsId AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')) c1
        CROSS APPLY (SELECT ISNULL(c0.GioVao, c1.GioVao) AS GioVao, CASE WHEN c0.GioVao IS NOT NULL THEN c0.GioRa ELSE c1.GioRa END AS GioRa,
                            CASE WHEN c0.GioVao IS NOT NULL THEN c0.GhiChu ELSE c1.GhiChu END AS GhiChu,
                            CASE WHEN c0.GioVao IS NOT NULL THEN c0.IsChamCongTaiHienTruong WHEN c1.GioVao IS NOT NULL THEN 1 END AS IsChamCongTaiHienTruong, c0.CaLamViecId) cc
        LEFT JOIN dbo.DM_CALAMVIEC ca ON ca.Id = cc.CaLamViecId
        OUTER APPLY (SELECT TOP 1 n.Id, n.TrangThaiDuyetId FROM dbo.NS_NGHIPHEP n WHERE n.UserId = p.TkId AND ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (1, 2)
                       AND CAST(n.TuNgay AS DATE) <= @Ngay AND CAST(ISNULL(n.DenNgay, n.TuNgay) AS DATE) >= @Ngay ORDER BY n.TrangThaiDuyetId DESC) np
        OUTER APPLY (SELECT TOP 1 w.Id FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = p.TkId AND ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId = 2 AND CAST(w.ThoiGian AS DATE) = @Ngay) wf
        -- 06/12/2026: ngày đi / về công tác đã duyệt không tính đi muộn
        OUTER APPLY (SELECT TOP 1 x.Loai FROM dbo.fn_CC_DangKyNgay(p.TkId, @Ngay) x WHERE x.Loai = 'CONGTAC' AND x.NgayDiVe = 1) ctx;

        IF @iLenh = 'hn-nhac'
        BEGIN
            DECLARE @NhacIds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1 INSERT @NhacIds SELECT TkId FROM @Hn WHERE TrangThai = 'CHUA' AND DaNhac = 0;
            ELSE INSERT @NhacIds SELECT DISTINCT h.TkId FROM OPENJSON(@j, '$.Ids') x JOIN @Hn h ON h.TkId = TRY_CONVERT(UNIQUEIDENTIFIER, x.value) WHERE h.TrangThai IN ('CHUA', 'VAO') AND h.DaNhac = 0;
            DECLARE @NdN NVARCHAR(MAX) = (SELECT Nd = N'Bạn chưa chấm công ' + CASE WHEN @Ngay = @HomNay THEN N'hôm nay' ELSE N'ngày ' + CONVERT(VARCHAR(10), @Ngay, 103) END
                                                  + N'. Mở «Chấm công tại hiện trường» trên điện thoại (công ty hoặc hiện trường dự án) để chấm.', Kieu = 'MOTLAN', Khoa = @KhoaNhac FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', Id, 'NHAC', N'Nhắc chấm công ' + CONVERT(VARCHAR(5), @Ngay, 103), @NdN, N'/ChamCongTaiHienTruong/Index', 'warn', 0, 0, GETDATE(), LEFT(@u, 100), GETDATE() FROM @NhacIds;
            SELECT (SELECT @@ROWCOUNT AS SoNhac FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        -- thời vụ theo dự án được phân công (cùng quyền Chấm công nhanh)
        DECLARE @QDs1 TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Quyen TINYINT NOT NULL); INSERT @QDs1 SELECT DuAnId, Quyen FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u);   -- 13/12 hiệu năng: quyền mọi dự án tính một lần
        DECLARE @HnDa NVARCHAR(MAX) = (
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, nl.SoNhanLuc AS NhanLuc,
                   (SELECT COUNT(DISTINCT ISNULL(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai = 'VAO') AS DaVao,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = d.Id AND dd.Ngay = @Ngay AND dd.TrangThai IN ('CM', 'NN')) AS DiemDanh,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.HopLe = 0) AS GanCo,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.TrangThai IN (0, 2)) AS ChoDuyet,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS DangKyCho
            FROM dbo.DUAN_QUANLYDUAN d
            OUTER APPLY (SELECT COUNT(*) AS SoNhanLuc FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @Ngay)) nl
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND EXISTS (SELECT 1 FROM @QDs1 qd WHERE qd.DuAnId = d.Id AND (qd.Quyen & 1) = 1)
              AND (nl.SoNhanLuc > 0 OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @Ngay) OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.TrangThai IN (0, 2)))
            ORDER BY d.MaDuAn FOR JSON PATH);
        IF @HnTatCa = 0 AND NOT EXISTS (SELECT 1 FROM @Pv) AND @HnDa IS NULL
            THROW 51391, N'Bạn chưa quản lý nhân sự nào (chưa là người quản lý trực tiếp, chưa được giao quản lý chấm công dự án).', 1;
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, @HnTatCa AS TatCa, CONVERT(VARCHAR(5), @CaBd, 108) AS CaBatDau, CONVERT(VARCHAR(5), @CaKt, 108) AS CaKetThuc,
                       CASE WHEN DATEPART(WEEKDAY, @Ngay) = 1 OR (@@DATEFIRST = 7 AND DATEPART(WEEKDAY, @Ngay) = 1) THEN 1 ELSE 0 END AS ChuNhat,
                       JSON_QUERY((SELECT COUNT(*) AS NhanVien, SUM(CASE WHEN TrangThai IN ('VAO', 'DU') THEN 1 ELSE 0 END) AS DaCham, SUM(CASE WHEN TrangThai = 'CHUA' THEN 1 ELSE 0 END) AS ChuaCham,
                               SUM(CASE WHEN Muon > 0 THEN 1 ELSE 0 END) AS DiMuon, SUM(CASE WHEN ThieuRa = 1 THEN 1 ELSE 0 END) AS ThieuRa,
                               SUM(CASE WHEN TrangThai = 'NGHI' THEN 1 ELSE 0 END) AS NghiPhep, SUM(CASE WHEN TrangThai = 'XINNGHI' THEN 1 ELSE 0 END) AS XinNghi,
                               SUM(CASE WHEN TrangThai = 'WFH' THEN 1 ELSE 0 END) AS LamTaiNha, SUM(CASE WHEN HienTruong IS NOT NULL THEN 1 ELSE 0 END) AS HienTruong
                        FROM @Hn FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tong,
                       JSON_QUERY(ISNULL((SELECT CAST(p.TkId AS VARCHAR(36)) AS TkId, CAST(p.NsId AS VARCHAR(36)) AS NsId, p.UserName, p.HoTen, p.PhongBan, p.QuanLy, h.TrangThai,
                                                 CONVERT(VARCHAR(5), h.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), h.GioRa, 108) AS GioRa, h.Muon, h.ThieuRa, h.HienTruong,
                                                 CAST(h.NghiId AS VARCHAR(36)) AS NghiId, CAST(h.WfhId AS VARCHAR(36)) AS WfhId, h.DaNhac
                                          FROM @Pv p JOIN @Hn h ON h.TkId = p.TkId
                                          ORDER BY CASE h.TrangThai WHEN 'CHUA' THEN 0 WHEN 'XINNGHI' THEN 1 WHEN 'VAO' THEN 2 ELSE 3 END, h.ThieuRa DESC, h.Muon DESC, p.PhongBan, p.HoTen FOR JSON PATH), N'[]')) AS Ds,
                       JSON_QUERY(ISNULL(@HnDa, N'[]')) AS DuAn,
                       (SELECT COUNT(*) FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TrangThai = 0 AND b.TaiKhoanId <> ISNULL(@TkH, '00000000-0000-0000-0000-000000000000')
                          AND (@HnSua = 1
                               OR dbo.fn_HR_LaQuanLyCua(@u, b.TaiKhoanId) = 1)) AS SoBoSungCho
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 04/12: CHẤM CÔNG BẰNG ĐIỆN THOẠI (tài khoản, Chấm công tại hiện trường): TH1 công ty · TH2 hiện trường dự án ---------- */
    IF @iLenh IN ('cty-duan', 'cty-cham')
    BEGIN
        IF @u LIKE N'ns:%' THROW 51319, N'Lệnh không hợp lệ.', 1;
        DECLARE @TkC UNIQUEIDENTIFIER, @NsC UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkC = Id, @NsC = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
        IF @TkC IS NULL THROW 51350, N'Không tìm thấy tài khoản.', 1;
        -- dự án ĐƯỢC PHÂN CÔNG: nhân lực dự án (thời vụ / nhân sự chỉnh lý / HR_NHANSU_DUAN), phân công nhân sự dự án, chủ trì, người quản lý chấm công
        DECLARE @ctyDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ctyDa SELECT DISTINCT d.Id FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND (
              d.NguoiChuTriId = @TkC
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = d.Id AND p.NhanSuId = @TkC AND ISNULL(p.IsDeleted, 0) = 0)
           OR (@NsC IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = d.Id AND n.NhanSuId = @NsC AND ISNULL(n.IsDeleted, 0) = 0))
           OR (@NsC IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN n WHERE n.DuAnId = d.Id AND n.NhanSuId = @NsC AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.DenNgay, '9999-12-31') >= @HomNay))
           OR (@NsC IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @NsC AND q.TrangThai = 1 AND q.DuAnId = d.Id)));
        IF @iLenh = 'cty-duan'
        BEGIN
            SET @kq = (SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, v.LAT AS Lat, v.LON AS Lon, ISNULL(v.BanKinhM, 300) AS BanKinhM,
                              JSON_QUERY((SELECT q.Id, q.Ten, q.Lat, q.Lon, q.BanKinhM, q.MacDinh FROM (
                                          SELECT CAST(v.Id AS VARCHAR(36)) AS Id, v.Ten, v.LAT AS Lat, v.LON AS Lon, ISNULL(v.BanKinhM, 300) AS BanKinhM, 1 AS MacDinh, 0 AS Uu
                                          FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'DUAN' AND v.RefId = d.Id AND v.LAT IS NOT NULL
                                          UNION ALL
                                          SELECT CAST(p.Id AS VARCHAR(36)), p.Ten, p.LAT, p.LON, ISNULL(p.BanKinhM, 300), 0, 1
                                          FROM dbo.CL_DUAN_DIEMTHICONG p WHERE p.DuAnId = d.Id AND ISNULL(p.IsDeleted, 0) = 0 AND p.LAT IS NOT NULL
                                          ) q ORDER BY q.Uu, q.Ten FOR JSON PATH)) AS Diem
                       FROM @ctyDa x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id OUTER APPLY (SELECT TOP 1 LAT, LON, BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = d.Id) v
                       ORDER BY d.MaDuAn FOR JSON PATH);
            SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn, (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId WHERE a.Id = @TkC) AS QuanLy,
                           (SELECT x.Loai, x.DiaDiem, x.NgayDiVe, CONVERT(VARCHAR(10), x.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), x.DenNgay, 23) AS DenNgay, x.NoiDung,
                                   CAST(x.DuAnId AS VARCHAR(36)) AS DuAnId, dk.MaDuAn, dk.TenDuAn, dv.LAT AS Lat, dv.LON AS Lon, dv.BanKinhM   -- WF-D-1412: công tác theo dự án
                            FROM dbo.fn_CC_DangKyNgay(@TkC, @HomNay) x LEFT JOIN dbo.DUAN_QUANLYDUAN dk ON dk.Id = x.DuAnId
                            OUTER APPLY (SELECT TOP 1 v.LAT, v.LON, ISNULL(v.BanKinhM, 300) AS BanKinhM FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'DUAN' AND v.RefId = x.DuAnId AND v.LAT IS NOT NULL) dv FOR JSON PATH) AS DangKy
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        -- cty-cham: gọi NGAY SAU khi lượt chấm (ảnh + GPS) đã ghi CHAMCONG theo cách cũ thành công
        DECLARE @KieuC VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Kieu'), 'CTY')), @VaoC BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.IsCheckIn')), 1);
        DECLARE @TenC NVARCHAR(200) = COALESCE((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsC), @u), @GioC DATETIME = GETDATE();
        DECLARE @CcC UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.CHAMCONG WHERE NhanVienId = @TkC AND CAST(NgayThang AS DATE) = @HomNay AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);
        -- 06/12/2026: TH3 LÀM TỪ XA (đơn «Làm việc tại nhà» đã duyệt, bắt buộc tóm tắt đầu việc) · TH4 CÔNG TÁC (lịch công tác lãnh đạo đã duyệt, có tên trong thành phần)
        IF @KieuC IN ('WFH', 'CONGTAC')
        BEGIN
            DECLARE @DkC NVARCHAR(500), @DkDa UNIQUEIDENTIFIER;
            SELECT TOP 1 @DkC = ISNULL(x.DiaDiem, N''), @DkDa = x.DuAnId FROM dbo.fn_CC_DangKyNgay(@TkC, @HomNay) x WHERE x.Loai = @KieuC ORDER BY CASE WHEN x.DuAnId IS NULL THEN 1 ELSE 0 END;
            IF @DkC IS NULL THROW 51353, N'Hôm nay bạn chưa có đơn đã duyệt cho hình thức này (Làm việc tại nhà / Lịch công tác).', 1;
            DECLARE @TtC NVARCHAR(800) = LEFT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.TomTat'), N''))), 800);
            IF @KieuC = 'WFH' AND LEN(@TtC) < 5 THROW 51354, N'Ghi tóm tắt đầu việc (ít nhất 5 ký tự) để trưởng phòng đối soát.', 1;
            /* WF-D-1412: công tác theo dự án — so vị trí với điểm thi công / toạ độ dự án GẦN NHẤT của lịch công tác (không so văn phòng); chỉ cảnh báo, không chặn. */
            DECLARE @CtCb NVARCHAR(300) = NULL, @CtMa NVARCHAR(200) = NULL;
            IF @KieuC = 'CONGTAC' AND @DkDa IS NOT NULL
            BEGIN
                DECLARE @CtLat FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.Lat')), @CtLon FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.Lon')), @CtDo INT = TRY_CONVERT(INT, TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.DoChinhXac'))), @CtKc INT, @CtBk INT;
                SET @CtMa = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DkDa);
                SELECT @CtKc = KhoangCachM, @CtBk = BanKinhM FROM dbo.fn_CL_CHAMNHANH_DiemGan(@DkDa, @CtLat, @CtLon);
                IF @CtKc IS NOT NULL AND @CtKc > @CtBk + CASE WHEN ISNULL(@CtDo, 0) > 100 THEN 100 ELSE ISNULL(@CtDo, 0) END
                    SET @CtCb = N'ngoài bán kính dự án ' + ISNULL(@CtMa, N'') + N': cách ' + FORMAT(@CtKc, 'N0', 'vi-VN') + N' m (bán kính ' + CAST(@CtBk AS NVARCHAR(10)) + N' m)';
            END
            DECLARE @NhC NVARCHAR(200) = CASE WHEN @KieuC = 'WFH' THEN N'làm từ xa' ELSE N'công tác' + CASE WHEN @CtMa IS NOT NULL THEN N' dự án ' + @CtMa ELSE N'' END + CASE WHEN @DkC <> N'' THEN N' ' + @DkC ELSE N'' END END;
            IF @CcC IS NOT NULL UPDATE dbo.CHAMCONG SET GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N': ' + @NhC + CASE WHEN @TtC <> N'' THEN N' — ' + @TtC ELSE N'' END + CASE WHEN @CtCb IS NOT NULL THEN N' ⚠ ' + @CtCb ELSE N'' END, 2000) WHERE Id = @CcC;
            DECLARE @Td3 NVARCHAR(300) = LEFT(@TenC + N' chấm ' + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioC, 108) + N' · ' + @NhC, 300);
            DECLARE @Nd3 NVARCHAR(600) = LEFT(CASE WHEN @TtC <> N'' THEN N'Đầu việc: ' + @TtC + N'. ' ELSE N'' END + N'Chấm công bằng điện thoại (ảnh + vị trí) theo đơn đã duyệt.' + CASE WHEN @CtCb IS NOT NULL THEN N' ⚠ ' + @CtCb + N'.' ELSE N'' END + N' Đối soát ở Quản lý chấm công.', 600);
            DECLARE @Md3 VARCHAR(10) = CASE WHEN @CtCb IS NOT NULL THEN 'bad' ELSE 'info' END;
            EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkC, @Td3, @Nd3, N'/QuanLyChamCong/Index', @u, @Md3;
            SELECT (SELECT 1 AS Ok, N'Đã ghi nhận ' + @NhC + CASE WHEN @CtCb IS NOT NULL THEN N' — ⚠ ' + @CtCb ELSE N'' END + N' và báo người quản lý trực tiếp.' AS ThongBao, CASE WHEN @CtCb IS NOT NULL THEN 1 ELSE 0 END AS CanhBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @KieuC <> 'DUAN'
        BEGIN   -- TH1 LÀM VIỆC CÔNG TY: dữ liệu như cũ, chỉ báo trưởng phòng / quản lý trực tiếp
            DECLARE @Td1 NVARCHAR(300) = LEFT(@TenC + N' chấm ' + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioC, 108) + N' · làm việc công ty', 300);
            DECLARE @Nd1 NVARCHAR(600) = N'Chấm công bằng điện thoại tại công ty (ảnh + vị trí). Xem ở Quản lý chấm công.';
            EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkC, @Td1, @Nd1, N'/QuanLyChamCong/Index', @u, 'info';
            SELECT (SELECT 1 AS Ok, N'Đã báo người quản lý trực tiếp.' AS ThongBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        -- TH2 TẠI HIỆN TRƯỜNG DỰ ÁN: chịu quản lý như lao động thời vụ của dự án (nhật ký chấm, so bán kính, gắn cờ, theo dõi + thông báo tức thì)
        DECLARE @DaC UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
        IF @DaC IS NULL OR NOT EXISTS (SELECT 1 FROM @ctyDa WHERE Id = @DaC) THROW 51352, N'Chọn dự án bạn được phân công.', 1;
        DECLARE @LatC DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lat')), @LonC DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lon'));
        DECLARE @DoC INT = TRY_CONVERT(INT, TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.DoChinhXac'))), @VLatC FLOAT, @VLonC FLOAT, @BkC INT, @MaC NVARCHAR(200) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DaC);
        SELECT @VLatC = Lat, @VLonC = Lon, @BkC = BanKinhM FROM dbo.fn_CL_CHAMNHANH_DiemGan(@DaC, @LatC, @LonC);   -- 08/12: điểm thi công GẦN NHẤT (nhiều điểm/dự án), linh hoạt chỉ cảnh báo
        IF @BkC IS NULL SET @BkC = 300;
        DECLARE @KcC INT = dbo.fn_CL_CHAMNHANH_KhoangCach(@VLatC, @VLonC, @LatC, @LonC), @CbC NVARCHAR(300) = NULL;
        IF @LatC IS NULL SET @CbC = N'không có vị trí GPS';
        ELSE IF @KcC IS NOT NULL AND @KcC > @BkC + CASE WHEN ISNULL(@DoC, 0) > 100 THEN 100 ELSE ISNULL(@DoC, 0) END SET @CbC = N'ngoài bán kính: cách ' + FORMAT(@KcC, 'N0', 'vi-VN') + N' m (bán kính ' + CAST(@BkC AS NVARCHAR(10)) + N' m)';
        ELSE IF @DoC > 100 SET @CbC = N'sai số GPS ±' + CAST(@DoC AS NVARCHAR(10)) + N' m';
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, Ngay, Loai, GioGhi, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, NgoaiPhamVi, IP, ThietBi, CoAnh, HopLe, CanhBao, ChamCongCtyId)
        VALUES ('TK', 'OK', LEFT(CASE WHEN @VaoC = 1 THEN N'Vào ca ' ELSE N'Ra ca ' END + CONVERT(VARCHAR(5), @GioC, 108) + N' — chấm công bằng điện thoại tại hiện trường (NV công ty)', 300), @NsC, @DaC, @HomNay,
                CASE WHEN @VaoC = 1 THEN 'VAO' ELSE 'RA' END, @GioC, @u, @LatC, @LonC, @DoC, @KcC, CASE WHEN @CbC LIKE N'ngoài%' OR @CbC LIKE N'không có vị trí%' THEN 1 ELSE 0 END,
                @iIP, @iThietBi, 1, CASE WHEN @CbC IS NULL THEN 1 ELSE 0 END, @CbC, @CcC);
        IF @CcC IS NOT NULL UPDATE dbo.CHAMCONG SET GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N': hiện trường ' + ISNULL(@MaC, N'') + CASE WHEN @CbC IS NOT NULL THEN N' ⚠ ' + @CbC ELSE N'' END, 500) WHERE Id = @CcC;
        DECLARE @Td2 NVARCHAR(300) = LEFT(@TenC + N' chấm ' + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioC, 108) + N' tại hiện trường ' + ISNULL(@MaC, N''), 300);
        DECLARE @Nd2 NVARCHAR(600) = LEFT(N'Chấm công bằng điện thoại tại hiện trường dự án ' + ISNULL(@MaC, N'') + CASE WHEN @KcC IS NOT NULL THEN N' (cách công trường ' + CAST(@KcC AS NVARCHAR(10)) + N' m)' ELSE N'' END
                                         + CASE WHEN @CbC IS NOT NULL THEN N'. ⚠ ' + @CbC ELSE N'' END + N'.', 600);
        DECLARE @Url2 NVARCHAR(400) = N'/ChamCongChinhLy?chamnhanh=1&tab=log&duAnId=' + LOWER(CAST(@DaC AS VARCHAR(36))), @Md2 VARCHAR(10) = CASE WHEN @CbC IS NOT NULL THEN 'bad' ELSE 'info' END;
        EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkC, @Td2, @Nd2, @Url2, @u, @Md2, @DaC;   -- trưởng phòng / quản lý trực tiếp + người quản lý dự án
        SELECT (SELECT 1 AS Ok, CASE WHEN @CbC IS NULL THEN N'Đã ghi nhận tại hiện trường ' + ISNULL(@MaC, N'') ELSE N'Đã ghi nhận — ⚠ ' + @CbC END AS ThongBao, @KcC AS KhoangCachM FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- dự án được chấm hộ / duyệt ---------- */
    IF @iLenh = 'duan' EXEC dbo.sp_CL_CHAMNHANH_UQ_DonDep;   -- 06/12: uỷ quyền hết hạn / cấp trên hết quyền → đóng dòng
    IF @iLenh = 'duan'
    BEGIN
        DECLARE @Q0 TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, NULL);
        DECLARE @QDs2 TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Quyen TINYINT NOT NULL); INSERT @QDs2 SELECT DuAnId, Quyen FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u);   -- 13/12 hiệu năng: quyền mọi dự án tính một lần
        SET @kq = (
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, dbo.fn_CL_BM12_LaSoHoa(d.Id) AS LaSoHoa,
                   (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) AS SoNguoi,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.TrangThai = 0 AND g.NhanSuId IS NOT NULL) AS SoChoDuyet,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS SoDangKy,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL) AS LuotHomNay,
                   (SELECT COUNT(DISTINCT l.NhanSuId) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai = 'VAO') AS NguoiVaoHomNay,
                   v.LAT AS Lat, v.LON AS Lon, v.BanKinhM, (SELECT qd.Quyen FROM @QDs2 qd WHERE qd.DuAnId = d.Id) AS Quyen,
                   CAST(ISNULL((SELECT TOP 1 ISNULL(b.BatBuoc, 1) FROM dbo.CL_CHAMNHANH_BATANH b WHERE b.TrangThai = 1 AND b.NhanSuId IS NULL AND b.DuAnId = d.Id ORDER BY b.Id DESC), 1) AS INT) AS BatAnhDuAn,   -- 06/12: chưa cấu hình = bắt buộc
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_BATANH b WHERE b.TrangThai = 1 AND b.NhanSuId IS NULL AND b.DuAnId = d.Id) THEN 0 ELSE 1 END AS BatAnhMacDinh,
                   -- 07/12 Đợt 3: lúc người lao động phát sinh sự kiện gần nhất (quét / khai / đăng ký / đề xuất / dòng chấm công lao động) → FE tự chọn dự án mới nhất
                   CONVERT(VARCHAR(19), (SELECT MAX(z.Luc) FROM (
                        SELECT MAX(l.ThoiGian) AS Luc FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.KetQua = 'OK'
                        UNION ALL SELECT MAX(ISNULL(g.NgaySua, g.NgayTao)) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id
                        UNION ALL SELECT MAX(k.NgayTao) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id
                        UNION ALL SELECT MAX(x.NgayGui) FROM dbo.CL_DEXUAT x WHERE x.DuAnId = d.Id
                        UNION ALL SELECT MAX(ISNULL(c.NgaySua, c.NgayTao)) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = d.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayTao <= GETDATE()) z), 120) AS SuKienCuoi
            FROM dbo.DUAN_QUANLYDUAN d
            OUTER APPLY (SELECT TOP 1 LAT, LON, BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = d.Id) v
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1   -- mọi dự án công ty (dự án có nhân lực lên đầu)
              AND EXISTS (SELECT 1 FROM @QDs2 qd WHERE qd.DuAnId = d.Id AND (qd.Quyen & 1) = 1)   -- chỉ dự án được CEO phân công (ceo/admin: tất cả)
            ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) THEN 0 ELSE 1 END, d.MaDuAn
            FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn,
                       (SELECT CAST(Id AS VARCHAR(36)) AS Id, TenCa, CONVERT(VARCHAR(5), ThoiGianBatDau, 108) AS BatDau, CONVERT(VARCHAR(5), ThoiGianKetThuc, 108) AS KetThuc
                        FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau FOR JSON PATH) AS Ca,
                       @Q0 AS Quyen, CASE WHEN @u LIKE N'ns:%' THEN 1 ELSE 0 END AS KhongTaiKhoan, CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_CoChucNang(@u, 'chamcongchinhly_moiduancontroller') = 1 THEN 1 ELSE 0 END AS LaCeo,
                       -- 05/12: người quản lý nhân sự công ty (ceo / quản trị / quyền xem «Quản lý chấm công» / có cấp dưới) → thấy «Chấm công hôm nay»
                       CASE WHEN @u NOT LIKE N'ns:%' AND (dbo.fn_HT_LaCeoDonVi(@u) = 1
                                 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1
                                 OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN c ON c.NguoiQuanLyId = a.Id AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.IsActived, 1) = 1 WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0))
                            THEN 1 ELSE 0 END AS QuanLyNs,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.NHANSUCHINHLY n ON n.NhanSuId = a.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0 WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS CaNhan
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- CEO PHÂN CÔNG người theo dõi / quản lý chấm công (người trong ThongTinNhanSu, không cần tài khoản) ---------- */
    IF @iLenh LIKE 'pq-%'
    BEGIN
        -- ceo / quản trị: mọi dự án. NGƯỜI ĐƯỢC CEO UỶ QUYỀN (quyền Duyệt cuối — bit 8, có tài khoản): chỉ phân công trong dự án mình được uỷ quyền
        DECLARE @pqCeo BIT = CASE WHEN @u NOT LIKE N'ns:%' AND (dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_CoChucNang(@u, 'chamcongchinhly_moiduancontroller') = 1) THEN 1 ELSE 0 END;
        DECLARE @pqUq BIT = CASE WHEN @pqCeo = 0 AND @u NOT LIKE N'ns:%' AND @DuAnId IS NOT NULL AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) & 8) = 8 THEN 1 ELSE 0 END;
        IF @iLenh = 'pq-thuhoi' AND @pqCeo = 0
            SET @pqUq = CASE WHEN @u NOT LIKE N'ns:%' AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')) AND q.DuAnId IS NOT NULL
                                                                     AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, q.DuAnId) & 8) = 8) THEN 1 ELSE 0 END;
        IF @iLenh = 'pq-tim' AND @pqCeo = 0
            SET @pqUq = CASE WHEN @u NOT LIKE N'ns:%' AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0
                                                                     WHERE q.TrangThai = 1 AND q.Quyen & 8 = 8) THEN 1 ELSE 0 END;
        IF @pqCeo = 0 AND @pqUq = 0 THROW 51371, N'Chỉ ceo / quản trị hoặc người được CEO uỷ quyền (duyệt cuối) của dự án mới phân công người quản lý chấm công.', 1;
        IF @pqCeo = 0 AND (ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1) THROW 51374, N'Chỉ ceo / quản trị phân công «mọi dự án» hoặc xem phân công mọi dự án.', 1;
        IF @iLenh = 'pq-ds'
        BEGIN
            SET @kq = (SELECT CAST(q.Id AS VARCHAR(36)) AS Id, CAST(q.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                              CASE WHEN LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN N'…' + RIGHT(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), 3) END AS SDT3, dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) AS SDT,   /* 06/12: số đầy đủ cho nút «Zalo» (lệnh chỉ cho ceo / người được uỷ quyền) */
                              CASE WHEN NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN 1 ELSE 0 END AS DuThongTin,
                              NULLIF(dbo.fn_CL_CHAMNHANH_ThieuTTNS(q.NhanSuId), N'') AS ThieuTTNS,
                              (SELECT TOP 1 a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0) AS TaiKhoan,
                              CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.NhanSuId = q.NhanSuId) THEN 1 ELSE 0 END AS DaKhoaDT,
                              CAST(q.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, q.Quyen, q.GhiChu, CONVERT(VARCHAR(10), q.NgayCap, 23) AS NgayCap, q.NguoiCap
                       FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId
                       WHERE q.TrangThai = 1 AND q.UyQuyenTuId IS NULL AND (@DuAnId IS NULL OR ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1 OR q.DuAnId IS NULL OR q.DuAnId = @DuAnId)
                       ORDER BY CASE WHEN q.DuAnId IS NULL THEN 0 ELSE 1 END, d.MaDuAn, t.HoTen FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        IF @iLenh = 'pq-tim'
        BEGIN
            DECLARE @tk2 NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Q'), N'')));
            IF LEN(@tk2) < 2 THROW 51372, N'Nhập ít nhất 2 ký tự (tên, CCCD hoặc SĐT).', 1;
            SET @kq = (SELECT TOP 20 CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                              CASE WHEN LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN N'…' + RIGHT(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), 3) END AS SDT3, dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) AS SDT,   /* 06/12: số đầy đủ cho nút «Zalo» (lệnh chỉ cho ceo / người được uỷ quyền) */
                              CASE WHEN NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN 1 ELSE 0 END AS DuThongTin,
                              (SELECT TOP 1 a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = t.Id AND ISNULL(a.IsDeleted, 0) = 0) AS TaiKhoan,
                              dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) AS Khoi,
                              NULLIF(dbo.fn_CL_CHAMNHANH_ThieuTTNS(t.Id), N'') AS ThieuTTNS,   -- 04/12: chỉ hồ sơ đủ thông tin mới được giao
                              (SELECT TOP 1 pb.TenGoi FROM dbo.DM_PHONGBAN pb WHERE pb.Id = t.PhongBanId) AS PhongBan
                       FROM dbo.THONGTINNHANSU t
                       -- 04/12: tìm KHÔNG DẤU, nhiều chữ theo thứ tự («ho huu hieu», «hieu»), CCCD / SĐT / mã NV; trả 20 người khớp nhất (đủ nhanh với hàng chục nghìn hồ sơ)   -- 04/12 tối: Latin1_General_CI_AI (Vietnamese_CI_AI coi â ư ơ ă ê ô đ là chữ riêng → «xuan» không ra «Xuân»)
                       WHERE ISNULL(t.IsDeleted, 0) = 0 AND (t.HoTen COLLATE Latin1_General_CI_AI LIKE N'%' + REPLACE(@tk2, N' ', N'%') + N'%' COLLATE Latin1_General_CI_AI
                              OR t.CCCD LIKE (N'%' + @tk2 + N'%') COLLATE Latin1_General_CI_AI OR dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) LIKE N'%' + REPLACE(@tk2, N' ', N'') + N'%' OR t.MaNhanSu LIKE (N'%' + @tk2 + N'%') COLLATE Latin1_General_CI_AI)
                       -- 04/12: ƯU TIÊN người của công ty (có tài khoản hoặc khối chính thức), rồi hồ sơ đủ thông tin, rồi khớp tên liền
                       ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.NhanSuId = t.Id AND ISNULL(a.IsDeleted, 0) = 0) OR dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) = 'CHINHTHUC' THEN 0 ELSE 1 END,
                                CASE WHEN dbo.fn_CL_CHAMNHANH_ThieuTTNS(t.Id) = N'' THEN 0 ELSE 1 END,
                                CASE WHEN t.HoTen COLLATE Latin1_General_CI_AI LIKE N'%' + @tk2 + N'%' COLLATE Latin1_General_CI_AI THEN 0 ELSE 1 END, t.HoTen FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        IF @iLenh = 'pq-cap'
        BEGIN
            DECLARE @NsP UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId')), @QP TINYINT = ISNULL(TRY_CONVERT(TINYINT, JSON_VALUE(@j, '$.Quyen')), 2);
            DECLARE @TatCaDA BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0);
            IF @NsP IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @NsP AND ISNULL(IsDeleted, 0) = 0) THROW 51373, N'Chọn người trong Thông tin nhân sự.', 1;
            IF @TatCaDA = 0 AND (@DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId)) THROW 51311, N'Chưa chọn dự án.', 1;
            -- 04/12: chỉ người có hồ sơ ĐẦY ĐỦ trong Thông tin nhân sự mới được giao quản lý chấm công dự án
            DECLARE @thieuP NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ThieuTTNS(@NsP);
            IF 1 = 0 /* 09/12 CHICANTEN: chỉ cần có tên trong Thông tin nhân sự — thiếu hồ sơ không chặn, FE gắn nhãn */ AND @thieuP <> N'' BEGIN DECLARE @mThieu NVARCHAR(400) = N'Hồ sơ chưa đủ thông tin (thiếu ' + @thieuP + N'). Bổ sung trong Thông tin nhân sự rồi giao lại.'; THROW 51375, @mThieu, 1; END
            -- 04/12: THAY người (ThayId = phân công cũ cùng phạm vi): người mới nhận quyền của người cũ, người cũ bị thu hồi. Dữ liệu chấm công / duyệt đã ghi giữ nguyên.
            DECLARE @ThayId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ThayId')), @QCu TINYINT;
            IF @ThayId IS NOT NULL
            BEGIN
                SELECT @QCu = Quyen FROM dbo.CL_CHAMNHANH_QUANLY WHERE Id = @ThayId AND TrangThai = 1
                   AND ((@TatCaDA = 0 AND DuAnId = @DuAnId) OR (@TatCaDA = 1 AND DuAnId IS NULL));
                IF @QCu IS NULL THROW 51376, N'Phân công cần thay không còn hiệu lực (đã thu hồi / khác dự án).', 1;
                IF JSON_VALUE(@j, '$.Quyen') IS NULL SET @QP = @QCu;
            END
            SET @QP = @QP & 30; IF @QP = 0 SET @QP = 2;   -- 2 chấm hộ/điểm danh · 4 duyệt (không TK: chỉ kiểm tra) · 8 duyệt cuối (cần TK) · 16 theo dõi chi phí
            DECLARE @DaP UNIQUEIDENTIFIER = CASE WHEN @TatCaDA = 1 THEN NULL ELSE @DuAnId END;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY WHERE NhanSuId = @NsP AND TrangThai = 1 AND ((DuAnId = @DaP) OR (DuAnId IS NULL AND @DaP IS NULL)))
                UPDATE dbo.CL_CHAMNHANH_QUANLY SET Quyen = @QP, GhiChu = ISNULL(LEFT(JSON_VALUE(@j, '$.GhiChu'), 300), GhiChu), NgayCap = GETDATE(), NguoiCap = @u,
                       UyQuyenTuId = NULL, Cap = 0, HieuLucTu = NULL, HetHan = NULL, Kenh = NULL   -- 06/12: CEO giao trực tiếp → thành phân công gốc
                WHERE NhanSuId = @NsP AND TrangThai = 1 AND ((DuAnId = @DaP) OR (DuAnId IS NULL AND @DaP IS NULL));
            ELSE INSERT dbo.CL_CHAMNHANH_QUANLY (NhanSuId, DuAnId, Quyen, GhiChu, NguoiCap) VALUES (@NsP, @DaP, @QP, LEFT(JSON_VALUE(@j, '$.GhiChu'), 300), @u);
            IF @ThayId IS NOT NULL
                UPDATE dbo.CL_CHAMNHANH_QUANLY SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u
                WHERE Id = @ThayId AND TrangThai = 1 AND NhanSuId <> @NsP;
            SELECT (SELECT 1 AS Ok, CASE WHEN @ThayId IS NOT NULL THEN 1 ELSE 0 END AS DaThay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @iLenh = 'pq-thuhoi'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_QUANLY SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u WHERE Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')) AND TrangThai = 1;
            SELECT (SELECT @@ROWCOUNT AS SoThuHoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        ;THROW 51319, N'Lệnh không hợp lệ.', 1;
    END

    /* ---------- HẬU KIỂM chạy tay bất cứ lúc nào (quyền Duyệt); BackgroundService BE cũng chạy định kỳ ---------- */
    IF @iLenh = 'hau-kiem'
    BEGIN
        IF (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) & 4) = 0 OR @u LIKE N'ns:%' THROW 51370, N'Cần tài khoản có quyền Duyệt «Chấm công lao động» để chạy hậu kiểm.', 1;
        EXEC dbo.sp_CL_CHAMNHANH_HauKiem @Ngay, @u, @DuAnId;   -- bất cứ lúc nào; có dự án thì chỉ dự án đó
        RETURN;
    END

    /* ---------- 07/12: THẺ RIÊNG THEO DANH SÁCH NGƯỜI (helper SBChamNhanh.qrNguoi ở hồ sơ / ngăn xem / NSCL — màn không có dự án) ----------
       CHỈ ĐỌC, không sinh token; chỉ thẻ CANHAN đang hiệu lực thuộc dự án người xem có quyền chấm công (bit 1). Tối đa 500 người / lần. */
    IF @iLenh = 'the-ma'
    BEGIN
        IF @u LIKE N'ns:%' THROW 51319, N'Lệnh không hợp lệ.', 1;
        DECLARE @tmNs TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @tmNs SELECT DISTINCT TOP (500) x.Id FROM OPENJSON(@j, '$.NhanSuIds') o
            CROSS APPLY (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.value) AS Id) x WHERE x.Id IS NOT NULL;
        SET @kq = (
            SELECT CAST(th.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, th.Token, CONVERT(VARCHAR(10), th.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), th.HetHan, 23) AS HetHan,
                   CAST(th.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn
            FROM @tmNs n
            CROSS APPLY (SELECT TOP 1 x.NhanSuId, x.Token, x.HieuLucTu, x.HetHan, x.DuAnId FROM dbo.CL_CHAMNHANH_THE x
                         WHERE x.NhanSuId = n.NhanSuId AND x.TrangThai = 1 AND x.Loai = 'CANHAN' ORDER BY x.NgayCap DESC) th
            JOIN dbo.THONGTINNHANSU t ON t.Id = th.NhanSuId
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = th.DuAnId
            WHERE th.DuAnId IS NOT NULL AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, th.DuAnId) & 1) = 1
            FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- QUẢN LÝ MÃ CHẤM CÔNG CÁC DỰ ÁN CÔNG TY: mọi dự án đang hoạt động + tình trạng mã chung / vị trí / nhân lực ---------- */
    IF @iLenh = 'ma-ds'
    BEGIN
        DECLARE @QNull3 TINYINT = ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@u, NULL), 0);   -- 13/12: tính một lần (trước gọi 2 lần)
        IF (@QNull3 & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
        EXEC dbo.sp_CL_CHAMNHANH_TaoMaThieu NULL, NULL;   -- dự án mới tạo: tự phát sinh mã
        DECLARE @QDs3 TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Quyen TINYINT NOT NULL); INSERT @QDs3 SELECT DuAnId, Quyen FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u);   -- 13/12 hiệu năng: quyền mọi dự án tính một lần
        SET @kq = (
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, sh.LaSoHoa,   -- 13/12 hiệu năng: bảng nội tuyến, không gọi hàm từng dòng
                   nl3.SoNguoi,   -- 13/12: đếm một lần (dùng lại khi sắp xếp)
                   m.Token, CONVERT(VARCHAR(10), m.NgayCap, 23) AS NgayCap, m.NguoiCap, CONVERT(VARCHAR(10), m.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), m.HetHan, 23) AS HetHan,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.DuAnId = d.Id) AS SoDienThoai,
                   v.LAT AS Lat, v.LON AS Lon, v.BanKinhM,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL) AS LuotHomNay,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = d.Id AND n.TrangThai IN (0, 2)) AS ChoDuyet,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS DangKyCho,
                   -- người quản lý được CEO phân công riêng cho dự án (không tính người phân công «tất cả dự án»)
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = d.Id AND q.TrangThai = 1) AS SoQuanLy,
                   STUFF((SELECT TOP 3 N', ' + t.HoTen FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                          WHERE q.DuAnId = d.Id AND q.TrangThai = 1 ORDER BY q.NgayCap FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, N'') AS TenQuanLy
            FROM dbo.DUAN_QUANLYDUAN d
            OUTER APPLY (SELECT TOP 1 x.Token, x.NgayCap, x.NguoiCap, x.HieuLucTu, x.HetHan FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'DIEM' AND x.DuAnId = d.Id AND x.TrangThai = 1 ORDER BY x.NgayCap DESC) m
            OUTER APPLY (SELECT TOP 1 LAT, LON, BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = d.Id) v
            OUTER APPLY dbo.fn_CL_BM12_LaSoHoaT(d.Id) sh
            OUTER APPLY (SELECT COUNT(*) AS SoNguoi FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) nl3
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1
              AND EXISTS (SELECT 1 FROM @QDs3 qd WHERE qd.DuAnId = d.Id AND (qd.Quyen & 1) = 1)   -- chỉ dự án được phân công (ceo/admin: tất cả)
            ORDER BY CASE WHEN m.Token IS NOT NULL THEN 0 ELSE 1 END, nl3.SoNguoi DESC, d.MaDuAn
            FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn, @QNull3 AS Quyen,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId IS NULL AND q.TrangThai = 1) AS SoQuanLyTatCa,
                       CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 THEN 1 ELSE 0 END AS LaCeo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- quét MÃ XÁC NHẬN của người đăng ký (tổ trưởng / quản lý duyệt tại chỗ) ---------- */
    IF @iLenh = 'dk-ma'
    BEGIN
        DECLARE @MaXn VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Ma'), '')))), @DkXn UNIQUEIDENTIFIER, @DaXn UNIQUEIDENTIFIER;
        IF LEN(@MaXn) = 40 AND @MaXn NOT LIKE '%[^0-9a-f]%' SELECT @DkXn = Id, @DaXn = DuAnId FROM dbo.CL_CHAMNHANH_DANGKY WHERE MaXacNhan = @MaXn;
        IF @DkXn IS NULL THROW 51365, N'Mã xác nhận không hợp lệ.', 1;
        IF (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaXn) & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
        SELECT (SELECT CAST(k.Id AS VARCHAR(36)) AS Id, LOWER(CAST(k.DuAnId AS VARCHAR(36))) AS DuAnId, d.TenDuAn, d.MaDuAn, k.HoTen, k.SDT, k.CCCD, k.TrangThai, k.LyDo, k.NguoiDuyet,
                       CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, CONVERT(VARCHAR(16), k.NgayDuyet, 120) AS NgayDuyet, tt.HoTen AS ToTruong,
                       k.LAT AS Lat, k.LON AS Lon, k.DoChinhXacM,
                       dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), k.LAT, k.LON) AS KhoangCachM,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = k.Id) AS SoNgay,
                       (SELECT SUM(x.KLuong) FROM dbo.CL_CHAMNHANH_NGAY g JOIN dbo.CL_CHAMNHANH_TUKHAI x ON x.NgayId = g.Id WHERE g.DangKyId = k.Id) AS TongKLuong,
                       dbo.fn_CL_CHAMNHANH_Quyen(@u, k.DuAnId) AS Quyen,
                       JSON_QUERY(ISNULL((SELECT a.Loai, CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') AS B64
                                          FROM dbo.CL_CHAMNHANH_ANH a WHERE a.DangKyId = k.Id AND a.Data IS NOT NULL ORDER BY a.Loai FOR JSON PATH), N'[]')) AS Anh
                FROM dbo.CL_CHAMNHANH_DANGKY k LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
                WHERE k.Id = @DkXn FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- THEO DÕI (04/12): gắn ở Thông tin nhân sự + Trang chủ — mọi dự án người dùng được phân công (ceo / quản trị: tất cả)
         Kieu 'cham'  : người VỪA CHẤM CÔNG trong ngày (mới nhất trước) + tổng theo dự án
         Kieu 'dangky': người ĐĂNG KÝ LÀM VIỆC (người mới chưa có hồ sơ) — chờ xác nhận / trả lại / đã duyệt / từ chối ---------- */
    IF @iLenh = 'theo-doi'
    BEGIN
        IF @u LIKE N'ns:%' THROW 51319, N'Lệnh không hợp lệ.', 1;
        DECLARE @tdDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, MaDuAn NVARCHAR(200), TenDuAn NVARCHAR(500));
        DECLARE @QDs4 TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Quyen TINYINT NOT NULL); INSERT @QDs4 SELECT DuAnId, Quyen FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u);   -- 13/12 hiệu năng: quyền mọi dự án tính một lần
        INSERT @tdDa SELECT d.Id, d.MaDuAn, d.TenDuAn FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@DuAnId IS NULL OR d.Id = @DuAnId) AND EXISTS (SELECT 1 FROM @QDs4 qd WHERE qd.DuAnId = d.Id AND (qd.Quyen & 1) = 1);
        DECLARE @tdKieu VARCHAR(10) = LOWER(ISNULL(JSON_VALUE(@j, '$.Kieu'), 'cham'));
        -- 'moi': THÔNG BÁO TỨC THÌ trên màn hình quản lý / ceo — chỉ các lượt chấm MỚI hơn lượt đã thấy (TuLogId); lần đầu chỉ trả mốc MaxId
        IF @tdKieu = 'moi'
        BEGIN
            DECLARE @tuLog BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.TuLogId'));
            SELECT (SELECT (SELECT MAX(l.Id) FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId WHERE l.Ngay >= DATEADD(DAY, -1, @HomNay) AND l.KetQua = 'OK' AND l.Loai IS NOT NULL) AS MaxId,
                           JSON_QUERY(CASE WHEN @tuLog IS NULL THEN N'[]' ELSE ISNULL((SELECT TOP 20 l.Id AS LogId, CAST(l.DuAnId AS VARCHAR(36)) AS DuAnId, x.MaDuAn, COALESCE(t.HoTen, k.HoTen) AS HoTen, l.Loai,
                                                 CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, l.CachCham, CASE WHEN l.CanhBao IS NOT NULL THEN 1 ELSE 0 END AS GanCo, CASE WHEN l.DangKyId IS NOT NULL AND l.NhanSuId IS NULL THEN 1 ELSE 0 END AS NguoiMoi
                                          FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
                                          WHERE l.Id > @tuLog AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND (@u <> l.NguoiCham OR l.NguoiCham IS NULL)
                                          ORDER BY l.Id DESC FOR JSON PATH), N'[]') END) AS Ds,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 0 AND (@tuLog IS NOT NULL AND k.NgayTao > DATEADD(MINUTE, -2, GETDATE()))) AS DangKyMoi
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        IF @tdKieu = 'dangky'
        BEGIN
            DECLARE @tdTT INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.TrangThai'));   -- NULL = mọi trạng thái (30 ngày gần nhất + mọi đăng ký còn chờ)
            SET @kq = (SELECT TOP 300 CAST(k.Id AS VARCHAR(36)) AS Id, CAST(k.DuAnId AS VARCHAR(36)) AS DuAnId, x.MaDuAn, x.TenDuAn, k.HoTen,
                              CASE WHEN LEN(k.SDT) >= 9 THEN N'…' + RIGHT(k.SDT, 3) END AS SDT3, dbo.fn_CL_CHAMNHANH_SoDT(k.SDT) AS SDT,   /* 06/12: nút «Zalo» (theo-doi chặn ns:) */ RIGHT(k.CCCD, 4) AS CCCD4, k.TrangThai, k.LyDo,
                              CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, CONVERT(VARCHAR(16), k.NgayDuyet, 120) AS NgayDuyet, dbo.fn_CL_CHAMNHANH_TenNguoi(k.NguoiDuyet) AS NguoiDuyet,
                              ISNULL(k.NguoiDuyetTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(k.NguoiDuyet, k.DuAnId)) AS NguoiDuyetTT,
                              tt.HoTen AS ToTruong, CASE WHEN k.LAT IS NOT NULL THEN 1 ELSE 0 END AS CoViTri,
                              (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = k.Id) AS SoNgay
                       FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
                       WHERE (@tdTT IS NULL AND (k.TrangThai IN (0, 3) OR k.NgayTao >= DATEADD(DAY, -30, GETDATE()))) OR k.TrangThai = @tdTT
                       ORDER BY CASE WHEN k.TrangThai = 0 THEN 0 WHEN k.TrangThai = 3 THEN 1 ELSE 2 END, k.NgayTao DESC FOR JSON PATH);
            SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 0) AS SoCho,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 3) AS SoTraLai
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        SET @kq = (SELECT TOP 500 l.Id AS LogId, CAST(l.DuAnId AS VARCHAR(36)) AS DuAnId, x.MaDuAn, COALESCE(t.HoTen, k.HoTen) AS HoTen, l.Loai,
                          CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, CONVERT(VARCHAR(5), l.ThoiGian, 108) AS LucGui, l.CachCham,
                          CASE WHEN l.CachCham = 'HO' THEN dbo.fn_CL_CHAMNHANH_TenNguoi(l.NguoiCham) + ISNULL(N' · ' + dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(l.NguoiCham, l.DuAnId, l.ThoiGian), N'') END AS NguoiChamHo,
                          CAST(l.HopLe AS INT) AS HopLe, l.CanhBao, l.KhoangCachM, l.NgoaiPhamVi,
                          CASE WHEN l.DangKyId IS NOT NULL AND l.NhanSuId IS NULL THEN 1 ELSE 0 END AS NguoiMoi, CASE WHEN l.ChamCongCtyId IS NOT NULL THEN 1 ELSE 0 END AS CongTy,
                          CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_ANH a WHERE a.LogId = l.Id) THEN 1 ELSE 0 END AS CoAnh,
                          -- ngày công (đầu ngày) để DUYỆT / TỪ CHỐI NHIỀU ngay trên danh sách: TrangThai 0 chờ kiểm tra, 2 tạm tính (người mới), 1 đã duyệt, 9 từ chối
                          CASE WHEN l.ChamCongCtyId IS NULL THEN CAST(ng.Id AS VARCHAR(36)) END AS NgayId, CASE WHEN l.ChamCongCtyId IS NULL THEN ng.TrangThai END AS NgayTT,
                          -- 04/12: ai duyệt / kiểm tra ngày công này (thông tin chốt lúc duyệt)
                          CASE WHEN l.ChamCongCtyId IS NULL AND ng.TrangThai IN (1, 9) THEN ISNULL(ng.NguoiDuyetTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(ng.NguoiDuyet, l.DuAnId)) END AS NguoiDuyetTT,
                          CASE WHEN l.ChamCongCtyId IS NULL AND ng.TrangThai IN (1, 9) THEN CONVERT(VARCHAR(16), ng.NgayDuyet, 120) END AS NgayDuyet,
                          CASE WHEN l.ChamCongCtyId IS NULL AND ng.TrangThai NOT IN (1, 9) THEN ng.NguoiKiemTraTT END AS NguoiKiemTraTT
                   FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId
                   LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
                   OUTER APPLY (SELECT TOP 1 g.Id, g.TrangThai, g.NguoiDuyet, g.NguoiDuyetTT, g.NgayDuyet, g.NguoiKiemTraTT FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = l.DuAnId AND g.Ngay = l.Ngay
                                  AND ((l.NhanSuId IS NOT NULL AND g.NhanSuId = l.NhanSuId AND g.DangKyId IS NULL) OR (l.NhanSuId IS NULL AND l.DangKyId IS NOT NULL AND g.DangKyId = l.DangKyId AND g.NhanSuId IS NULL))) ng
                   WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL
                   ORDER BY l.Id DESC FOR JSON PATH);
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                       JSON_QUERY(ISNULL((SELECT CAST(x.Id AS VARCHAR(36)) AS DuAnId, x.MaDuAn, x.TenDuAn,
                                                 COUNT(DISTINCT CASE WHEN l.Loai = 'VAO' THEN ISNULL(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36))) END) AS SoVao,
                                                 COUNT(DISTINCT CASE WHEN l.Loai = 'RA' THEN ISNULL(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36))) END) AS SoRa,
                                                 SUM(CASE WHEN l.CanhBao IS NOT NULL THEN 1 ELSE 0 END) AS SoCo, COUNT(*) AS SoLuot
                                          FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId
                                          WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL
                                          GROUP BY x.Id, x.MaDuAn, x.TenDuAn ORDER BY COUNT(*) DESC FOR JSON PATH), N'[]')) AS DuAn,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 0) AS SoDangKyCho,
                       (SELECT COUNT(*) FROM @tdDa) AS SoDuAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 51311, N'Chưa chọn dự án.', 1;
    EXEC dbo.sp_CL_CHAMNHANH_TaoMaThieu @DuAnId, NULL;   -- mã chung tự phát sinh nếu dự án chưa có
    DECLARE @Q TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId);
    -- quyền theo PHÂN QUYỀN CHỨC NĂNG: xem (1) / chấm hộ – điểm danh – thẻ (2) / duyệt (4)
    /* ---------- DUYỆT CUỐI THÁNG (ra chi phí, thanh toán): người CEO uỷ quyền (bit 8) hoặc ceo; cần tài khoản ---------- */
    IF @iLenh LIKE 'chot-%'
    BEGIN
        DECLARE @ThC DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1);
        IF @iLenh IN ('chot-duyet', 'chot-huy') AND ((@Q & 8) = 0 OR @u LIKE N'ns:%') THROW 51391, N'Chỉ người được CEO uỷ quyền duyệt cuối (hoặc ceo) mới duyệt cuối / hủy duyệt cuối.', 1;
        IF (@Q & 1) = 0 THROW 51312, N'Bạn chưa được phân công dự án này.', 1;
        IF @iLenh = 'chot-duyet'
        BEGIN
            DECLARE @ConCho INT = (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND TrangThai IN (0, 2) AND Ngay >= @ThC AND Ngay <= EOMONTH(@ThC));
            IF @ConCho > 0 AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.BoQuaCho')), 0) = 0
                THROW 51392, N'Tháng này còn ngày công chờ duyệt — duyệt / từ chối hết trước, hoặc chọn «Vẫn duyệt cuối» (bỏ qua ngày chờ).', 1;
            UPDATE dbo.CL_CHAMNHANH_CHOT SET TrangThai = 0, NguoiHuy = @u, NgayHuy = GETDATE() WHERE DuAnId = @DuAnId AND Thang = @ThC AND TrangThai = 1;
            INSERT dbo.CL_CHAMNHANH_CHOT (DuAnId, Thang, TrangThai, SoTien, SoNguoi, GioCong, KhoiLuong, GhiChu, NguoiChot)
            SELECT @DuAnId, @ThC, 1, SUM(ISNULL(v.ThanhTien, 0)), COUNT(DISTINCT c.NhanSuId), SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)), SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)),
                   LEFT(JSON_VALUE(@j, '$.GhiChu'), 300), @u
            FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
            WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @ThC AND c.NgayChamCong < DATEADD(DAY, 1, CAST(EOMONTH(@ThC) AS DATETIME));
            EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @DuAnId, @ThC, @u;
            UPDATE dbo.CL_CHAMNHANH_CHOT SET SoKhoanChi = (SELECT COUNT(*) FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI h ON h.Id = k.KeHoachId
                                                          WHERE h.DuAnId = @DuAnId AND k.GhiChu LIKE N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @ThC, 23) + N':%')
            WHERE DuAnId = @DuAnId AND Thang = @ThC AND TrangThai = 1;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', N'Duyệt cuối tháng ' + RIGHT(CONVERT(VARCHAR(10), @ThC, 103), 7), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        IF @iLenh = 'chot-huy'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_CHOT SET TrangThai = 0, NguoiHuy = @u, NgayHuy = GETDATE() WHERE DuAnId = @DuAnId AND Thang = @ThC AND TrangThai = 1;
            EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @DuAnId, @ThC, @u;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', N'Hủy duyệt cuối tháng ' + RIGHT(CONVERT(VARCHAR(10), @ThC, 103), 7), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        -- chot-ds (và kết quả sau duyệt / hủy): tổng hợp tháng theo công việc + trạng thái
        SELECT (SELECT CONVERT(VARCHAR(7), @ThC, 23) AS Thang, CAST(CASE WHEN (@Q & 8) = 8 AND @u NOT LIKE N'ns:%' THEN 1 ELSE 0 END AS BIT) AS DuocChot,
                       JSON_QUERY((SELECT TOP 1 TrangThai, SoTien, SoNguoi, GioCong, KhoiLuong, SoKhoanChi, NguoiChot, CONVERT(VARCHAR(16), NgayChot, 120) AS NgayChot
                                   FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = @ThC ORDER BY NgayChot DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Chot,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND TrangThai IN (0, 2) AND Ngay >= @ThC AND Ngay <= EOMONTH(@ThC)) AS SoCho,
                       JSON_QUERY(ISNULL((SELECT MAX(cv.TenGoi) AS CongViec, COUNT(DISTINCT c.NhanSuId) AS SoNguoi, SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)) AS Gio,
                                                 SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS KLuong, SUM(ISNULL(v.ThanhTien, 0)) AS ThanhTien
                                          FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                                          LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
                                          WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @ThC AND c.NgayChamCong < DATEADD(DAY, 1, CAST(EOMONTH(@ThC) AS DATETIME))
                                          GROUP BY v.CongViecId ORDER BY SUM(ISNULL(v.ThanhTien, 0)) DESC FOR JSON PATH), N'[]')) AS CongViec,
                       (SELECT TOP 1 CanhBao FROM dbo.CL_CHAMNHANH_CHIPHI_TB WHERE DuAnId = @DuAnId AND Thang = @ThC) AS CanhBaoChiPhi
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF (@Q & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
    IF (@Q & 2) = 0 AND (@iLenh IN ('cham', 'dd-luu', 'dd-anh', 'vitri', 'vitri-them', 'vitri-xoa', 'the-cap', 'the-thuhoi', 'tb-go') OR (@iLenh = 'the-han' AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Xem')), 0) = 0) OR (@iLenh = 'diem-the' AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CapLai')), 0) = 1)
                         OR (@iLenh = 'diem-the' AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1)))
        THROW 51317, N'Bạn chưa có quyền Thêm / Cập nhật «Chấm công lao động» (chấm hộ, điểm danh, thẻ QR). Liên hệ quản trị phân quyền.', 1;
    IF (@Q & 4) = 0 AND @iLenh IN ('tk-duyet', 'tk-tuchoi', 'dk-duyet', 'dk-tuchoi', 'dk-dinhchi', 'dk-mo')
        THROW 51318, N'Bạn chưa có quyền Duyệt «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
    IF (@Q & 2) = 0 AND @iLenh = 'ph-gui'
        THROW 51317, N'Bạn chưa có quyền nhắn phản hồi cho người lao động (cần quyền Thêm/Cập nhật chấm công).', 1;
    -- người quản lý KHÔNG tài khoản: được kiểm tra / xác nhận điểm danh và khối lượng, KHÔNG chốt (từ chối, duyệt người mới cần người có tài khoản)
    IF @u LIKE N'ns:%' AND @iLenh IN ('tk-tuchoi', 'dk-duyet', 'dk-tuchoi', 'dk-dinhchi', 'dk-mo')
        THROW 51381, N'Người quản lý chưa có tài khoản chỉ được kiểm tra / xác nhận, không chốt kết quả — việc này cần người có tài khoản được quyền duyệt.', 1;
    /* 07/12 đợt 3: ĐỀ XUẤT tăng ca / nghỉ / chuyển tổ — xem (1) · duyệt / từ chối (4); người quản lý quét mã không từ chối (như tk-tuchoi), không duyệt chuyển tổ */
    IF @iLenh IN ('dx-ds', 'dx-duyet', 'dx-tuchoi')
    BEGIN
        IF (@Q & 4) = 0 AND @iLenh <> 'dx-ds' THROW 51318, N'Bạn chưa có quyền Duyệt «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
        IF @u LIKE N'ns:%' AND @iLenh = 'dx-tuchoi'
            THROW 51381, N'Người quản lý chưa có tài khoản chỉ được kiểm tra / xác nhận, không chốt kết quả — việc này cần người có tài khoản được quyền duyệt.', 1;
        DECLARE @LenhDxQ VARCHAR(20) = SUBSTRING(@iLenh, 4, 20);
        EXEC dbo.sp_CL_DEXUAT @LenhDxQ, @j, @u, NULL, @DuAnId, @Q;
        RETURN;
    END

    /* ---------- TỔNG QUAN cho người quản lý: từng ngày trong tháng (của ngày đang chọn) + số liệu đang chờ ---------- */
    IF @iLenh = 'tq'
    BEGIN
        DECLARE @Dau DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1), @Cuoi DATE = EOMONTH(@Ngay);
        IF @Cuoi > @HomNay SET @Cuoi = @HomNay;
        DECLARE @tqNgay TABLE (Ngay DATE PRIMARY KEY);
        INSERT @tqNgay SELECT DATEADD(DAY, v.number, @Dau) FROM master.dbo.spt_values v WHERE v.type = 'P' AND v.number BETWEEN 0 AND DATEDIFF(DAY, @Dau, @Cuoi);
        DECLARE @tq TABLE (Ngay DATE PRIMARY KEY, NhanLuc INT, CoMat INT, NuaNgay INT, Vang INT, Phep INT, GhiNhan INT, ChoDuyet INT, TuChoi INT, XaCT INT, KhongGps INT, Gio FLOAT, GioOT FLOAT, SL FLOAT, Tien FLOAT);
        INSERT @tq
        SELECT g.Ngay,
               (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, g.Ngay)),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'CM'),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'NN'),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'V'),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'P'),
               -- có ghi nhận làm việc: điểm danh có mặt / nửa ngày, giờ vào trong dữ liệu chấm công chỉnh lý, hoặc có giờ trong bảng công
               (SELECT COUNT(DISTINCT x.NhanSuId) FROM (
                    SELECT d.NhanSuId FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai IN ('CM', 'NN')
                    UNION SELECT c.NhanSuId FROM dbo.CHINHLY_DULIEUCHAMCONG c JOIN dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, g.Ngay) nl ON nl.NhanSuId = c.NhanSuId
                          WHERE ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.Ngay AS DATE) = g.Ngay AND c.GioVao IS NOT NULL
                    UNION SELECT c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                          WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = g.Ngay AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > 0) x),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.Ngay = g.Ngay AND n.TrangThai IN (0, 2)),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.Ngay = g.Ngay AND n.TrangThai = 9),
               (SELECT COUNT(DISTINCT COALESCE(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_LOG l
                 WHERE l.DuAnId = @DuAnId AND l.Ngay = g.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.CachCham <> 'HO' AND l.NgoaiPhamVi = 1 AND l.LAT IS NOT NULL),
               (SELECT COUNT(DISTINCT COALESCE(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_LOG l
                 WHERE l.DuAnId = @DuAnId AND l.Ngay = g.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.CachCham <> 'HO' AND l.LAT IS NULL),
               b.Gio, b.GioOT, b.SL, b.Tien
        FROM @tqNgay g
        OUTER APPLY (SELECT SUM(v.TGian) AS Gio, SUM(v.OT_TGian) AS GioOT, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS SL, SUM(v.ThanhTien) AS Tien
                     FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                     WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = g.Ngay) b;
        SELECT (SELECT CONVERT(VARCHAR(7), @Dau, 23) AS Thang, CONVERT(VARCHAR(10), @Ngay, 23) AS NgayChon,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND k.TrangThai = 0) AS DangKyCho,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND k.TrangThai = 3) AS DangKyTraLai,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.TrangThai IN (0, 2)) AS ChoDuyetTong,
                       (SELECT MIN(CONVERT(VARCHAR(10), n.Ngay, 23)) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.TrangThai IN (0, 2)) AS ChoDuyetTuNgay,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.DuAnId = @DuAnId) AS DienThoaiKhoa,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE x JOIN dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl ON nl.NhanSuId = x.NhanSuId WHERE x.Loai = 'CANHAN' AND x.TrangThai = 1) AS TheRieng,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId) THEN 1 ELSE 0 END AS CoViTri,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1) THEN 1 ELSE 0 END AS CoMaChung,
                       (SELECT TOP 1 CONVERT(VARCHAR(10), x.HetHan, 23) FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'DIEM' AND x.DuAnId = @DuAnId AND x.TrangThai = 1 ORDER BY x.NgayCap DESC) AS MaChungHetHan,
                       JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), Ngay, 23) AS Ngay, NhanLuc, CoMat, NuaNgay, Vang, Phep, GhiNhan,
                                                 CASE WHEN NhanLuc - GhiNhan - Vang - Phep > 0 THEN NhanLuc - GhiNhan - Vang - Phep ELSE 0 END AS ChuaCham,
                                                 ChoDuyet, TuChoi, XaCT, KhongGps, Gio, GioOT, SL, Tien
                                          FROM @tq ORDER BY Ngay DESC FOR JSON PATH), N'[]')) AS Ngay
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- danh sách người + trạng thái ngày (chấm hộ vào / ra) ---------- */
    /* ---------- 04/12: BẮT / BỎ CHỤP ẢNH khi chấm công cho từng người (quản lý có quyền chấm hộ) ---------- */
    IF @iLenh = 'anh-bat'
    BEGIN
        IF (@Q & 2) = 0 THROW 51312, N'Cần quyền chấm hộ / điểm danh của dự án này.', 1;
        -- 06/12: Xem = 1 → LỊCH SỬ bật / tắt chụp ảnh của dự án (ai, khi nào, cũ → mới, lý do; cả dự án + riêng từng người)
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Xem')), 0) = 1
        BEGIN
            SET @kq = (SELECT TOP 200 CASE WHEN b.NhanSuId IS NULL THEN N'Cả dự án' ELSE ISNULL(t.HoTen, N'(người)') END AS DoiTuong,
                              CAST(ISNULL(b.BatBuoc, 1) AS INT) AS BatBuoc, CAST(b.GiaTriCu AS INT) AS GiaTriCu, b.LyDo, CAST(b.TrangThai AS INT) AS ConHieuLuc,
                              dbo.fn_CL_CHAMNHANH_TenNguoi(b.NguoiDat) AS NguoiDat, CONVERT(VARCHAR(16), b.NgayDat, 120) AS NgayDat,
                              dbo.fn_CL_CHAMNHANH_TenNguoi(b.NguoiBo) AS NguoiBo, CONVERT(VARCHAR(16), b.NgayBo, 120) AS NgayBo
                       FROM dbo.CL_CHAMNHANH_BATANH b LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = b.NhanSuId
                       WHERE b.DuAnId = @DuAnId ORDER BY b.Id DESC FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        DECLARE @BatA BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Bat')), 1), @SoA INT = 0, @LyDoA NVARCHAR(300) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@j, '$.LyDo'), 300))), N'');
        DECLARE @dsBatA TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Cu BIT);
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CaDuAn')), 0) = 1
        BEGIN   -- CẤU HÌNH CẢ DỰ ÁN (NhanSuId NULL). 06/12: chưa cấu hình = BẮT BUỘC; mỗi lần bật / tắt thêm 1 dòng (BatBuoc mới, GiaTriCu, NguoiDat, NgayDat, LyDo), dòng trước đóng (NguoiBo, NgayBo)
            IF @BatA = 0 AND @LyDoA IS NULL THROW 51341, N'Nhập lý do tắt bắt buộc chụp ảnh của dự án.', 1;
            DECLARE @CuDA BIT = ISNULL((SELECT TOP 1 ISNULL(BatBuoc, 1) FROM dbo.CL_CHAMNHANH_BATANH WHERE TrangThai = 1 AND NhanSuId IS NULL AND DuAnId = @DuAnId ORDER BY Id DESC), 1);
            UPDATE dbo.CL_CHAMNHANH_BATANH SET TrangThai = 0, NguoiBo = @u, NgayBo = GETDATE() WHERE TrangThai = 1 AND NhanSuId IS NULL AND DuAnId = @DuAnId;
            INSERT dbo.CL_CHAMNHANH_BATANH (NhanSuId, DuAnId, LyDo, NguoiDat, BatBuoc, GiaTriCu) VALUES (NULL, @DuAnId, @LyDoA, @u, @BatA, @CuDA);
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
            VALUES ('HO', 'OK', LEFT(N'Cấu hình dự án — chụp ảnh khi tự chấm: ' + CASE WHEN @CuDA = 1 THEN N'bắt buộc' ELSE N'không bắt buộc' END + N' → '
                    + CASE WHEN @BatA = 1 THEN N'BẮT BUỘC' ELSE N'KHÔNG bắt buộc (chỉ cần vị trí)' END + ISNULL(N'. Lý do: ' + @LyDoA, N''), 300), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
            SELECT (SELECT 1 AS CaDuAn, @BatA AS Bat, @CuDA AS Cu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        INSERT @dsBatA (Id) SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        UPDATE @dsBatA SET Cu = dbo.fn_CL_CHAMNHANH_BatAnh(Id, @DuAnId);   -- giá trị trước khi đổi (lịch sử)
        UPDATE b SET TrangThai = 0, NguoiBo = @u, NgayBo = GETDATE() FROM dbo.CL_CHAMNHANH_BATANH b JOIN @dsBatA x ON x.Id = b.NhanSuId WHERE b.TrangThai = 1 AND b.DuAnId = @DuAnId;
        IF @BatA = 1 INSERT dbo.CL_CHAMNHANH_BATANH (NhanSuId, DuAnId, LyDo, NguoiDat, BatBuoc, GiaTriCu) SELECT Id, @DuAnId, @LyDoA, @u, 1, Cu FROM @dsBatA;
        SET @SoA = (SELECT COUNT(*) FROM @dsBatA);
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
        VALUES ('HO', 'OK', LEFT(CASE WHEN @BatA = 1 THEN N'Yêu cầu chụp ảnh khi chấm công: ' ELSE N'Bỏ yêu cầu chụp ảnh riêng: ' END + CAST(@SoA AS NVARCHAR(10)) + N' người' + ISNULL(N'. Lý do: ' + @LyDoA, N''), 300), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        SELECT (SELECT @SoA AS SoNguoi, @BatA AS Bat FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'ds'
    BEGIN
        SET @kq = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, nl.VaiTro, nl.Khoi, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                   CASE WHEN @u NOT LIKE N'ns:%' THEN dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) END AS SDT,   -- 06/12: SĐT đầy đủ cho nút «Zalo» (chỉ tài khoản quản lý, không trả cho trang QR công khai)
                   CONVERT(VARCHAR(5), dl.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), dl.GioRa, 108) AS GioRa,
                   lg.CachCham, dbo.fn_CL_CHAMNHANH_TenNguoi(lg.NguoiCham) + ISNULL(N' · ' + dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(lg.NguoiCham, lg.DuAnId, lg.ThoiGian), N'') AS NguoiCham, lg.NgoaiPhamVi, lg.KhoangCachM,
                   CASE WHEN th.Id IS NULL THEN 0 ELSE 1 END AS CoThe, CONVERT(VARCHAR(10), th.NgayCap, 23) AS NgayCapThe, dbo.fn_CL_CHAMNHANH_BatAnh(t.Id, @DuAnId) AS BatAnh
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c
                         WHERE ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.Ngay AS DATE) = @Ngay
                           AND (c.NhanSuId = t.Id OR (c.NhanSuId IS NULL AND NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND c.CCCD = LTRIM(RTRIM(t.CCCD))))
                         ORDER BY CASE WHEN c.NhanSuId = t.Id THEN 0 ELSE 1 END, c.NgayTao) dl
            OUTER APPLY (SELECT TOP 1 l.CachCham, l.NguoiCham, l.NgoaiPhamVi, l.KhoangCachM, l.DuAnId, l.ThoiGian FROM dbo.CL_CHAMNHANH_LOG l
                         WHERE l.NhanSuId = t.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL ORDER BY l.Id DESC) lg
            OUTER APPLY (SELECT TOP 1 x.Id, x.NgayCap FROM dbo.CL_CHAMNHANH_THE x WHERE x.NhanSuId = t.Id AND x.TrangThai = 1 AND x.Loai = 'CANHAN' ORDER BY x.NgayCap DESC) th
            ORDER BY t.HoTen
            FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- chấm hộ vào / ra: nhiều người, 1 lần chạm ---------- */
    IF @iLenh = 'cham'
    BEGIN
        DECLARE @LoaiH VARCHAR(5) = UPPER(ISNULL(JSON_VALUE(@j, '$.Loai'), 'TU'));
        IF @Ngay > @HomNay THROW 51313, N'Không chấm trước cho ngày sau.', 1;
        IF @Ngay < DATEADD(DAY, -31, @HomNay) THROW 51314, N'Chỉ chấm hộ trong vòng 31 ngày.', 1;
        DECLARE @VLat FLOAT, @VLon FLOAT, @BK INT;
        SELECT TOP 1 @VLat = LAT, @VLon = LON, @BK = ISNULL(BanKinhM, 300) FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId;
        DECLARE @KcH INT = dbo.fn_CL_CHAMNHANH_KhoangCach(@VLat, @VLon, @Lat, @Lon);
        DECLARE @NpvH BIT = CASE WHEN @KcH > @BK THEN 1 ELSE 0 END;
        -- ẢNH TẠI CHỖ khi tổ trưởng chấm hộ hôm nay (người / nhóm đứng tại nơi làm việc, có in giờ + toạ độ) — gắn vào lượt chấm của từng người
        DECLARE @b64H VARCHAR(MAX) = (SELECT Anh FROM OPENJSON(@j) WITH (Anh VARCHAR(MAX) '$.Anh'));
        DECLARE @AnhH VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b64H"))', 'VARBINARY(MAX)');
        IF DATALENGTH(@AnhH) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
        IF DATALENGTH(@AnhH) < 3000 SET @AnhH = NULL;
        -- 04/12: chấm hộ KHÔNG bắt chụp ảnh (chỉ cần toạ độ vị trí); ảnh gửi kèm (nếu có) vẫn lưu theo lượt
        DECLARE @CoAnhH BIT = CASE WHEN @AnhH IS NULL THEN 0 ELSE 1 END, @LogH BIGINT;
        DECLARE @kqH TABLE (NhanSuId UNIQUEIDENTIFIER, Ok BIT, ThongBao NVARCHAR(300), Loai VARCHAR(5), Gio VARCHAR(5));
        DECLARE @ns UNIQUEIDENTIFIER, @k1 VARCHAR(10), @l1 NVARCHAR(300), @lo1 VARCHAR(5), @g1 DATETIME;
        DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
            SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        OPEN cur; FETCH NEXT FROM cur INTO @ns;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) WHERE NhanSuId = @ns)
                INSERT @kqH VALUES (@ns, 0, N'Không thuộc nhân lực dự án ngày này.', NULL, NULL);
            ELSE
            BEGIN
                BEGIN TRAN;
                SET @LogH = NULL;
                EXEC dbo.sp_CL_CHAMNHANH_Ghi @ns, @DuAnId, @Ngay, @CaId, @LoaiH, 'HO', @u, NULL, @Lat, @Lon, @DoCX, @KcH, @NpvH, @iIP, @iThietBi, @k1 OUTPUT, @l1 OUTPUT, @lo1 OUTPUT, @g1 OUTPUT,
                     @CoAnh = @CoAnhH, @oLogId = @LogH OUTPUT;
                IF @k1 = 'OK' AND @AnhH IS NOT NULL AND @LogH IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, NhanSuId, LogId, Data) VALUES ('CHAM', @ns, @LogH, @AnhH);
                COMMIT;
                INSERT @kqH VALUES (@ns, CASE WHEN @k1 = 'OK' THEN 1 ELSE 0 END, @l1, @lo1, CONVERT(VARCHAR(5), @g1, 108));
            END
            FETCH NEXT FROM cur INTO @ns;
        END
        CLOSE cur; DEALLOCATE cur;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT (SELECT CAST(NhanSuId AS VARCHAR(36)) AS NhanSuId, Ok, ThongBao, Loai, Gio FROM @kqH FOR JSON PATH) AS KetQua,
                       (SELECT COUNT(*) FROM @kqH WHERE Ok = 1) AS SoOk, (SELECT COUNT(*) FROM @kqH WHERE Ok = 0) AS SoLoi,
                       @KcH AS KhoangCachM, @NpvH AS NgoaiPhamVi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ĐIỂM DANH NHANH: mặc định cả tổ có mặt, chỉ chạm người vắng / nghỉ ---------- */
    /* BANG-THANG-DD-1012 — 10/12/2026 (chủ dự án): BẢNG THÁNG điểm danh người lao động × ngày; gọi 'dd-ds' kèm "Thang":"yyyy-MM" (chỉ đọc) */
    IF @iLenh = 'dd-ds' AND JSON_VALUE(@j, '$.Thang') IS NOT NULL
    BEGIN
        DECLARE @btT DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01');
        IF @btT IS NULL THROW 51992, N'Tháng không hợp lệ.', 1;
        DECLARE @btC DATE = EOMONTH(@btT);
        DECLARE @btM DATE = CASE WHEN @btC > @HomNay THEN @HomNay ELSE @btC END;
        IF @btM < @btT SET @btM = @btT;
        DECLARE @btNg TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, ToId VARCHAR(36), Khoi VARCHAR(20));
        INSERT @btNg SELECT NhanSuId, ToId, Khoi FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @btM);
        INSERT @btNg (NhanSuId) SELECT DISTINCT d.NhanSuId FROM dbo.CL_CHAMNHANH_DIEMDANH d
            WHERE d.DuAnId = @DuAnId AND d.Ngay BETWEEN @btT AND @btC AND NOT EXISTS (SELECT 1 FROM @btNg x WHERE x.NhanSuId = d.NhanSuId);
        DECLARE @btG TABLE (NhanSuId UNIQUEIDENTIFIER, Ngay DATE, Gio FLOAT, PRIMARY KEY (NhanSuId, Ngay));
        INSERT @btG SELECT c.NhanSuId, CAST(c.NgayChamCong AS DATE), SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0))
            FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
            WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NhanSuId IS NOT NULL
              AND c.NgayChamCong >= @btT AND c.NgayChamCong < DATEADD(DAY, 1, CAST(@btC AS DATETIME))
            GROUP BY c.NhanSuId, CAST(c.NgayChamCong AS DATE);
        INSERT @btNg (NhanSuId) SELECT DISTINCT g.NhanSuId FROM @btG g WHERE NOT EXISTS (SELECT 1 FROM @btNg x WHERE x.NhanSuId = g.NhanSuId);
        DECLARE @btO TABLE (NhanSuId UNIQUEIDENTIFIER, Ngay DATE, PRIMARY KEY (NhanSuId, Ngay));
        INSERT @btO SELECT NhanSuId, Ngay FROM dbo.CL_CHAMNHANH_DIEMDANH WHERE DuAnId = @DuAnId AND Ngay BETWEEN @btT AND @btC
        UNION SELECT NhanSuId, Ngay FROM @btG
        UNION SELECT n.NhanSuId, n.Ngay FROM dbo.CL_CHAMNHANH_NGAY n JOIN @btNg x ON x.NhanSuId = n.NhanSuId WHERE n.DuAnId = @DuAnId AND n.DangKyId IS NULL AND n.Ngay BETWEEN @btT AND @btC
        UNION SELECT c.NhanSuId, CAST(c.Ngay AS DATE) FROM dbo.CHINHLY_DULIEUCHAMCONG c JOIN @btNg x ON x.NhanSuId = c.NhanSuId
              WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.Ngay >= @btT AND c.Ngay < DATEADD(DAY, 1, CAST(@btC AS DATETIME)) AND c.GioVao IS NOT NULL;
        SELECT (SELECT CONVERT(VARCHAR(7), @btT, 23) AS Thang, DAY(@btC) AS SoNgay, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay, dbo.fn_CL_BM12_DaChot(@DuAnId, @btT) AS DaChot /* BANG-THANG-CHOT-1012 */,
                       JSON_QUERY(ISNULL((SELECT CAST(t.Id AS VARCHAR(36)) AS Id, t.HoTen, ISNULL(pb.TenGoi, N'Chưa phân tổ') AS TenTo, x.Khoi, CONVERT(VARCHAR(10), nv.NgayVao, 23) AS Vao /* BANG-THANG-NGAYVAO-1012 */, CONVERT(VARCHAR(10), nr.NgayRa, 23) AS Ra /* BANG-THANG-NGAYRA-1012 */
                                          FROM @btNg x JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId
                                          LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, x.ToId)
                                          OUTER APPLY (SELECT MIN(a.v) AS NgayVao FROM (VALUES
                                              ((SELECT MIN(h.TuNgay) FROM dbo.HR_NHANSU_DUAN h WHERE h.DuAnId = @DuAnId AND h.NhanSuId = x.NhanSuId AND ISNULL(h.IsDeleted, 0) = 0)),
                                              ((SELECT MIN(CAST(c.NgayChamCong AS DATE)) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @DuAnId AND c.NhanSuId = x.NhanSuId AND ISNULL(c.IsDeleted, 0) = 0)),
                                              ((SELECT MIN(dd.Ngay) FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = @DuAnId AND dd.NhanSuId = x.NhanSuId)),
                                              ((SELECT MIN(n.Ngay) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = x.NhanSuId)),
                                              ((SELECT MIN(CAST(s.NgayTao AS DATE)) FROM dbo.NHANSUCHINHLY s WHERE s.DuAnId = @DuAnId AND s.NhanSuId = x.NhanSuId AND ISNULL(s.IsDeleted, 0) = 0))
                                          ) a(v)) nv
                                          OUTER APPLY (SELECT CASE WHEN h.SoDong > 0 AND h.SoDong = h.CoDen THEN h.DenMax
                                                                   WHEN lc.Cuoi < DATEADD(DAY, -7, @HomNay) THEN DATEADD(DAY, 7, lc.Cuoi) END AS NgayRa
                                                       FROM (SELECT COUNT(*) AS SoDong, COUNT(hd.DenNgay) AS CoDen, MAX(hd.DenNgay) AS DenMax FROM dbo.HR_NHANSU_DUAN hd
                                                             WHERE hd.DuAnId = @DuAnId AND hd.NhanSuId = x.NhanSuId AND ISNULL(hd.IsDeleted, 0) = 0) h
                                                       CROSS APPLY (SELECT MAX(b.v) AS Cuoi FROM (VALUES
                                                           ((SELECT MAX(CAST(c.NgayChamCong AS DATE)) FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                                                             WHERE c.DuAnId = @DuAnId AND c.NhanSuId = x.NhanSuId AND ISNULL(c.IsDeleted, 0) = 0 AND (ISNULL(v.TGian, 0) > 0 OR ISNULL(v.OT_TGian, 0) > 0))),
                                                           ((SELECT MAX(dd.Ngay) FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = @DuAnId AND dd.NhanSuId = x.NhanSuId AND dd.TrangThai IN ('CM', 'NN'))),
                                                           ((SELECT MAX(n.Ngay) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = x.NhanSuId))
                                                       ) b(v)) lc) nr
                                          ORDER BY pb.TenGoi, t.HoTen FOR JSON PATH), N'[]')) AS Ng,
                       JSON_QUERY(ISNULL((SELECT CAST(o.NhanSuId AS VARCHAR(36)) AS Id, DAY(o.Ngay) AS N, RTRIM(dd.TrangThai) AS TT, CAST(ISNULL(dd.DiMuon, 0) AS INT) AS Muon, dd.GioOT AS OT,
                                                 g.Gio, dbo.fn_CL_CHAMNHANH_TenNguoi(dd.NguoiCham) AS NguoiCham, CONVERT(VARCHAR(16), dd.NgayCham, 120) AS LucCham,
                                                 ng.TrangThai AS TuCham, CONVERT(VARCHAR(5), dl.GioVao, 108) AS Vao, CONVERT(VARCHAR(5), dl.GioRa, 108) AS Ra
                                          FROM @btO o
                                          LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = @DuAnId AND dd.Ngay = o.Ngay AND dd.NhanSuId = o.NhanSuId
                                          LEFT JOIN @btG g ON g.NhanSuId = o.NhanSuId AND g.Ngay = o.Ngay
                                          OUTER APPLY (SELECT TOP 1 n.TrangThai FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = o.NhanSuId AND n.Ngay = o.Ngay AND n.DangKyId IS NULL) ng
                                          OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE c.NhanSuId = o.NhanSuId AND CAST(c.Ngay AS DATE) = o.Ngay AND ISNULL(c.IsDeleted, 0) = 0) dl
                                          FOR JSON PATH), N'[]')) AS O
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @iLenh = 'dd-ds'
    BEGIN
        SET @kq = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS Id, t.HoTen, nl.VaiTro, nl.Khoi, nl.ToId, pb.TenGoi AS TenTo,
                   CASE WHEN @u NOT LIKE N'ns:%' THEN dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) END AS SDT,   -- 06/12: SĐT đầy đủ cho nút «Zalo» (chỉ tài khoản quản lý, không trả cho trang QR công khai)
                   RTRIM(dd.TrangThai) AS TT, dd.SoGio, CAST(ISNULL(dd.DiMuon, 0) AS INT) AS Muon, dd.GioOT AS OT, dbo.fn_CL_CHAMNHANH_TenNguoi(dd.NguoiCham) + ISNULL(N' · ' + dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(dd.NguoiCham, dd.DuAnId, dd.NgayCham), N'') AS NguoiCham, CONVERT(VARCHAR(5), dd.NgayCham, 108) AS LucCham,
                   CONVERT(VARCHAR(5), dl.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), dl.GioRa, 108) AS GioRa, ng.TrangThai AS TuCham,
                   dc.CcVao, dc.CcRa, dc.CcHienTruong, dc.TaiNha
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId)
            LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = @DuAnId AND dd.Ngay = @Ngay AND dd.NhanSuId = t.Id
            LEFT JOIN dbo.CL_CHAMNHANH_NGAY ng ON ng.DuAnId = @DuAnId AND ng.Ngay = @Ngay AND ng.NhanSuId = t.Id AND ng.DangKyId IS NULL
            OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE c.NhanSuId = t.Id AND CAST(c.Ngay AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0) dl
            OUTER APPLY dbo.fn_CL_CHAMNHANH_DoiChieu(t.Id, @DuAnId, @Ngay) dc
            ORDER BY pb.TenGoi, t.HoTen FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                       (SELECT TOP 1 CASE WHEN DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 > 8 THEN 8 ELSE DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 END
                        FROM dbo.DM_CALAMVIEC WHERE Id = @CaId) AS SoGioCa,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH WHERE DuAnId = @DuAnId AND Ngay = @Ngay) AS DaLuu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    /* 07/12 đợt 2 — ẢNH TẬP THỂ khi điểm danh (chủ dự án bỏ nhận diện khuôn mặt): ảnh đã ĐÓNG DẤU giờ máy chủ + GPS + dự án trên máy,
       lưu làm MINH CHỨNG của ngày (không nhận diện ai). Một dòng nhật ký 'HO' + CL_CHAMNHANH_ANH Loai 'TAPTHE' → xem ở tab Nhật ký (anh-log). */
    IF @iLenh = 'dd-anh'
    BEGIN
        IF @Ngay > @HomNay THROW 51313, N'Không chấm trước cho ngày sau.', 1;
        IF @Ngay < DATEADD(DAY, -31, @HomNay) THROW 51314, N'Chỉ điểm danh trong vòng 31 ngày.', 1;
        DECLARE @ttB64 VARCHAR(MAX), @ttSo INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.SoNguoi'));
        SELECT @ttB64 = Anh FROM OPENJSON(@j) WITH (Anh VARCHAR(MAX) '$.Anh');
        DECLARE @ttAnh VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@ttB64"))', 'VARBINARY(MAX)');
        IF @ttAnh IS NULL OR DATALENGTH(@ttAnh) < 3000 THROW 51476, N'Ảnh tập thể không hợp lệ — chụp lại.', 1;
        IF DATALENGTH(@ttAnh) > 3000000 THROW 51477, N'Ảnh quá lớn (tối đa 3 MB).', 1;
        DECLARE @ttLat FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.Lat')), @ttLon FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.Lon')), @ttDcx INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.DoChinhXac'));
        DECLARE @ttKc FLOAT = dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId), @ttLat, @ttLon);
        DECLARE @ttLog TABLE (Id BIGINT);
        BEGIN TRAN;
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, IP, ThietBi, CoAnh)
        OUTPUT inserted.Id INTO @ttLog
        VALUES ('HO', 'OK', N'Ảnh tập thể điểm danh (minh chứng)' + ISNULL(N' · ' + CONVERT(NVARCHAR(10), @ttSo) + N' người', N''), @DuAnId, @Ngay, @u, @ttLat, @ttLon, @ttDcx, @ttKc, @iIP, @iThietBi, 1);
        INSERT dbo.CL_CHAMNHANH_ANH (Loai, Data, LogId) SELECT 'TAPTHE', @ttAnh, Id FROM @ttLog;
        COMMIT;
        SELECT (SELECT (SELECT TOP 1 Id FROM @ttLog) AS LogId, CONVERT(VARCHAR(19), GETDATE(), 120) AS Luc, @ttKc AS KhoangCachM FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'dd-luu'
    BEGIN
        -- 07/12 đợt 3 OFFLINE: thao tác gửi lại từ hàng đợi trên máy (cùng KhoaCl) đã ghi rồi → bỏ qua, không ghi trùng
        DECLARE @KhoaDd UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.KhoaCl'));
        IF @KhoaDd IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_KHOACL WHERE Khoa = @KhoaDd)
        BEGIN SELECT (SELECT 1 AS DaGhi, 1 AS Trung FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
        IF @Ngay > @HomNay THROW 51313, N'Không chấm trước cho ngày sau.', 1;
        /* DD-XOA-1012: bỏ giới hạn 31 ngày — chặn bằng sổ chốt / duyệt cuối */
        IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1) AND TrangThai = 1)   /* DD-DUYETCUOI-1012 */
            THROW 51390, N'Tháng này của dự án đã DUYỆT CUỐI (đã ra chi phí) — muốn sửa điểm danh / công phải hủy duyệt cuối trước.', 1;
        DECLARE @GioCa FLOAT = (SELECT TOP 1 CASE WHEN DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 > 8 THEN 8 ELSE DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 END FROM dbo.DM_CALAMVIEC WHERE Id = @CaId);
        SET @GioCa = ISNULL(NULLIF(@GioCa, 0), 8);
        -- 07/12 đợt 1: «Muộn» (TT 'M' = có mặt đủ giờ ca + đánh dấu đi muộn) và giờ tăng ca theo người (OT 0–8 giờ, chỉ khi có mặt / ½ ngày)
        DECLARE @dd TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, TT CHAR(2), SoGio FLOAT, Cu CHAR(2) NULL, Muon BIT, OT FLOAT, CuMuon BIT, CuOT FLOAT);
        INSERT @dd (NhanSuId, TT, SoGio, Muon, OT)
        SELECT x.Id, CASE WHEN x.TT = 'M' THEN 'CM' ELSE x.TT END, CASE WHEN x.TT IN ('CM', 'M') THEN @GioCa WHEN x.TT = 'NN' THEN @GioCa / 2 ELSE 0 END,
               CASE WHEN x.TT = 'M' OR (x.TT IN ('CM', 'NN') AND ISNULL(x.Muon, 0) = 1) THEN 1 ELSE 0 END,
               CASE WHEN x.TT IN ('CM', 'M', 'NN') AND x.OT > 0 THEN CASE WHEN x.OT > 8 THEN 8 ELSE ROUND(x.OT * 4, 0) / 4 END ELSE 0 END
        FROM (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, Id) AS Id, MAX(UPPER(RTRIM(LEFT(TT, 2)))) AS TT, MAX(CAST(ISNULL(Muon, 0) AS INT)) AS Muon, MAX(ISNULL(OT, 0)) AS OT
              FROM OPENJSON(@j, '$.Ds') WITH (Id NVARCHAR(50), TT NVARCHAR(5), Muon BIT, OT FLOAT) GROUP BY TRY_CONVERT(UNIQUEIDENTIFIER, Id)) x
        WHERE (x.Id IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay))
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH e WHERE e.DuAnId = @DuAnId AND e.Ngay = @Ngay AND e.NhanSuId = x.Id)
               OR EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY e WHERE e.DuAnId = @DuAnId AND e.NhanSuId = x.Id AND ISNULL(e.IsDeleted, 0) = 0
                            AND e.NgayChamCong >= @Ngay AND e.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME))))
          AND x.TT IN ('CM', 'NN', 'V', 'P', 'M', 'X');   /* DD-XOA-1012 */
        IF NOT EXISTS (SELECT 1 FROM @dd) THROW 51360, N'Danh sách điểm danh trống.', 1;
        IF dbo.fn_CL_BM12_DaChot(@DuAnId, @Ngay) = 1 BEGIN DECLARE @mChotDd NVARCHAR(400) = N'Sổ chấm công dự án tháng ' + CONVERT(VARCHAR(7), @Ngay, 23) + N' đã CHỐT (đã chi) — không ghi / duyệt / sửa công được. Người có quyền mở khoá sổ trước nếu cần điều chỉnh.'; THROW 51204, @mChotDd, 1; END   -- 07/12
        UPDATE d SET Cu = o.TrangThai, CuMuon = ISNULL(o.DiMuon, 0), CuOT = ISNULL(o.GioOT, 0) FROM @dd d JOIN dbo.CL_CHAMNHANH_DIEMDANH o ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = d.NhanSuId;
        -- 07/12 đợt 3 OFFLINE: bản trên máy soạn lúc TaiLuc (giờ máy, đổi sang giờ máy chủ theo GuiLuc) — người khác đã sửa khác sau đó thì bản máy chủ thắng, báo lại
        DECLARE @TaiDd DATETIME = TRY_CONVERT(DATETIME, LEFT(JSON_VALUE(@j, '$.TaiLuc'), 19), 126), @GuiDd DATETIME = TRY_CONVERT(DATETIME, LEFT(JSON_VALUE(@j, '$.GuiLuc'), 19), 126);
        IF @TaiDd IS NOT NULL AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.GhiDe')), 0) = 0
        BEGIN
            SET @TaiDd = DATEADD(SECOND, -ABS(DATEDIFF(SECOND, @TaiDd, ISNULL(@GuiDd, @TaiDd))) - 2, GETDATE());
            DECLARE @xdDd NVARCHAR(1500);
            SELECT @xdDd = STRING_AGG(x.Ten, N'; ') FROM (SELECT TOP 12 ISNULL(t.HoTen, N'?') + N' (' + CASE RTRIM(o.TrangThai) WHEN 'CM' THEN N'có mặt' WHEN 'NN' THEN N'½ ngày' WHEN 'V' THEN N'vắng' WHEN 'P' THEN N'phép' ELSE RTRIM(o.TrangThai) END
                                                  + CASE WHEN ISNULL(o.GioOT, 0) > 0 THEN N' +' + REPLACE(CONVERT(VARCHAR(10), o.GioOT), '.', ',') + N'h' ELSE N'' END + N' · ' + ISNULL(o.NguoiCham, N'?') + N' ' + CONVERT(VARCHAR(5), o.NgayCham, 108) + N')' AS Ten
                FROM @dd d JOIN dbo.CL_CHAMNHANH_DIEMDANH o ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = d.NhanSuId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId
                WHERE o.NgayCham > @TaiDd AND ISNULL(o.NguoiCham, N'') <> @u AND (o.TrangThai <> d.TT OR ISNULL(o.GioOT, 0) <> d.OT OR ISNULL(o.DiMuon, 0) <> d.Muon)) x;
            IF @xdDd IS NOT NULL
            BEGIN
                DECLARE @mDd NVARCHAR(2000) = N'[XUNG_DOT] Trong lúc bạn mất mạng, người khác đã điểm danh khác: ' + @xdDd + N'. Bản trên máy chủ được giữ.';
                THROW 51480, @mDd, 1;
            END
        END
        DECLARE @nsD UNIQUEIDENTIFIER, @ttD CHAR(2), @sgD FLOAT, @cuD CHAR(2), @cvD UNIQUEIDENTIFIER, @SoGhi INT = 0;
        BEGIN TRAN;
        /* DD-XOA-1012: TT 'X' = xoá điểm danh (giờ công ngày đó về 0, giữ sản lượng; lưu vết trạng thái cũ vào CL_CHAMNHANH_LOG) */
        DECLARE @xoaDd TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, Cu CHAR(2) NULL, CuMuon BIT NULL, CuOT FLOAT NULL);
        INSERT @xoaDd SELECT NhanSuId, Cu, CuMuon, CuOT FROM @dd WHERE TT = 'X';
        DELETE @dd WHERE TT = 'X';
        IF EXISTS (SELECT 1 FROM @xoaDd)
        BEGIN
            IF @u LIKE N'ns:%' THROW 51361, N'Người quản lý chấm công không có tài khoản không xoá được điểm danh.', 1;
            DECLARE @nsX UNIQUEIDENTIFIER, @cvX UNIQUEIDENTIFIER;
            DECLARE cx CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId FROM @xoaDd;
            OPEN cx; FETCH NEXT FROM cx INTO @nsX;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                DECLARE cvx CURSOR LOCAL FAST_FORWARD FOR
                    SELECT DISTINCT v.CongViecId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                    WHERE c.NhanSuId = @nsX AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0 AND (ISNULL(v.TGian, 0) > 0 OR ISNULL(v.OT_TGian, 0) > 0);
                OPEN cvx; FETCH NEXT FROM cvx INTO @cvX;
                WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsX, @DuAnId, @Ngay, @cvX, 0, 0, NULL, NULL, NULL, @u; FETCH NEXT FROM cvx INTO @cvX; END
                CLOSE cvx; DEALLOCATE cvx;
                SET @SoGhi = @SoGhi + 1;
                FETCH NEXT FROM cx INTO @nsX;
            END
            CLOSE cx; DEALLOCATE cx;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, LAT, LON, DoChinhXacM, IP, ThietBi)
            SELECT 'HO', 'OK', LEFT(N'Xoá điểm danh: ' + STRING_AGG(CAST(ISNULL(t.HoTen, N'?') + N' (cũ: ' + ISNULL(CASE RTRIM(x.Cu) WHEN 'CM' THEN CASE WHEN x.CuMuon = 1 THEN N'có mặt, đi muộn' ELSE N'có mặt' END WHEN 'NN' THEN N'½ ngày' WHEN 'V' THEN N'vắng' WHEN 'P' THEN N'phép' ELSE RTRIM(x.Cu) END, N'chưa điểm danh')
                       + CASE WHEN ISNULL(x.CuOT, 0) > 0 THEN N' +' + REPLACE(CONVERT(VARCHAR(10), x.CuOT), '.', ',') + N'h' ELSE N'' END + N')' AS NVARCHAR(MAX)), N'; '), 300),
                   @DuAnId, @Ngay, @u, @Lat, @Lon, @DoCX, @iIP, @iThietBi
            FROM @xoaDd x LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId;
            DELETE o FROM dbo.CL_CHAMNHANH_DIEMDANH o JOIN @xoaDd x ON x.NhanSuId = o.NhanSuId WHERE o.DuAnId = @DuAnId AND o.Ngay = @Ngay;
        END
        MERGE dbo.CL_CHAMNHANH_DIEMDANH AS o USING @dd AS s ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = s.NhanSuId
        WHEN MATCHED AND (o.TrangThai <> s.TT OR ISNULL(o.DiMuon, 0) <> s.Muon OR ISNULL(o.GioOT, 0) <> s.OT) THEN UPDATE SET TrangThai = s.TT, SoGio = s.SoGio, DiMuon = s.Muon, GioOT = s.OT, NguoiCham = @u, NgayCham = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, Ngay, NhanSuId, TrangThai, SoGio, DiMuon, GioOT, NguoiCham) VALUES (@DuAnId, @Ngay, s.NhanSuId, s.TT, s.SoGio, s.Muon, s.OT, @u);
        -- ghi giờ công vào bảng công: người mới điểm danh / đổi trạng thái (không đụng người giữ nguyên để khỏi đè số đã sửa tay)
        DECLARE cd CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId, TT, SoGio, Cu FROM @dd WHERE Cu IS NULL OR Cu <> TT;
        OPEN cd; FETCH NEXT FROM cd INTO @nsD, @ttD, @sgD, @cuD;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @cvD = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@nsD, @DuAnId, @Ngay) ORDER BY DaGan DESC, NgayApDung DESC, Ma);
            IF @u LIKE N'ns:%'
            BEGIN   -- điểm danh bởi người quản lý KHÔNG tài khoản: chỉ là xác nhận cấp 1 → ngày công chờ người có tài khoản duyệt (chưa vào bảng công)
                DECLARE @ngP UNIQUEIDENTIFIER = (SELECT Id FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND Ngay = @Ngay AND NhanSuId = @nsD AND DangKyId IS NULL);
                IF @ngP IS NULL
                BEGIN
                    SET @ngP = NEWID();
                    INSERT dbo.CL_CHAMNHANH_NGAY (Id, DuAnId, NhanSuId, Ngay, TrangThai, Nguon, NguoiKiemTra, NgayKiemTra, CanhBao)
                    VALUES (@ngP, @DuAnId, @nsD, @Ngay, 0, 'DIEMDANH', @u, GETDATE(), N'điểm danh bởi người quản lý quét mã — chờ duyệt');
                END
                ELSE UPDATE dbo.CL_CHAMNHANH_NGAY SET NguoiKiemTra = @u, NgayKiemTra = GETDATE(), TrangThai = CASE WHEN TrangThai IN (1, 9) THEN TrangThai ELSE 0 END WHERE Id = @ngP;
                IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @ngP AND TrangThai = 1)
                BEGIN
                    DELETE dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @ngP AND TuDong = 1;
                    IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @ngP AND ISNULL(TGian, 0) > 0)
                        INSERT dbo.CL_CHAMNHANH_TUKHAI (NgayId, CongViecId, TGian, TuDong, GhiChu) VALUES (@ngP, @cvD, @sgD, 1, N'Điểm danh: ' + RTRIM(@ttD));
                END
                SET @SoGhi = @SoGhi + 1;
                FETCH NEXT FROM cd INTO @nsD, @ttD, @sgD, @cuD;
                CONTINUE;
            END
            -- có mặt / nửa ngày: chỉ ghi giờ ca khi trong ngày CHƯA có giờ nào (giờ đã chấm vào–ra / đã duyệt tự khai thì giữ nguyên, không cộng chồng)
            IF @ttD IN ('CM', 'NN')
            BEGIN
                IF NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                               WHERE c.NhanSuId = @nsD AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0
                                 AND ISNULL(v.TGian, 0) > 0 AND NOT (ISNULL(@cuD, '') IN ('CM', 'NN') AND v.CongViecId = @cvD))
                    EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsD, @DuAnId, @Ngay, @cvD, @sgD, NULL, NULL, NULL, NULL, @u;
            END
            ELSE
            BEGIN   -- vắng / nghỉ: mọi dòng việc trong ngày về 0 giờ, giữ sản lượng đã khai
                DECLARE @cvV UNIQUEIDENTIFIER;
                DECLARE cv0 CURSOR LOCAL FAST_FORWARD FOR
                    SELECT DISTINCT v.CongViecId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                    WHERE c.NhanSuId = @nsD AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0 AND (ISNULL(v.TGian, 0) > 0 OR ISNULL(v.OT_TGian, 0) > 0);
                OPEN cv0; FETCH NEXT FROM cv0 INTO @cvV;
                WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsD, @DuAnId, @Ngay, @cvV, 0, 0, NULL, NULL, NULL, @u; FETCH NEXT FROM cv0 INTO @cvV; END
                CLOSE cv0; DEALLOCATE cv0;
            END
            SET @SoGhi = @SoGhi + 1;
            FETCH NEXT FROM cd INTO @nsD, @ttD, @sgD, @cuD;
        END
        CLOSE cd; DEALLOCATE cd;
        IF @u NOT LIKE N'ns:%'
        BEGIN
            DECLARE @nsO UNIQUEIDENTIFIER, @otO FLOAT, @cvO UNIQUEIDENTIFIER;
            DECLARE co CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId, OT FROM @dd WHERE TT IN ('CM', 'NN') AND OT <> ISNULL(CuOT, 0);
            OPEN co; FETCH NEXT FROM co INTO @nsO, @otO;
            WHILE @@FETCH_STATUS = 0
            BEGIN   -- dòng việc đang có OT → dòng có giờ nhiều nhất → việc mặc định của người
                SET @cvO = (SELECT TOP 1 v.CongViecId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                            WHERE c.NhanSuId = @nsO AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0
                            ORDER BY CASE WHEN ISNULL(v.OT_TGian, 0) > 0 THEN 0 ELSE 1 END, ISNULL(v.TGian, 0) DESC);
                IF @cvO IS NULL SET @cvO = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@nsO, @DuAnId, @Ngay) ORDER BY DaGan DESC, NgayApDung DESC, Ma);
                EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsO, @DuAnId, @Ngay, @cvO, NULL, @otO, NULL, NULL, NULL, @u, N'Tăng ca (điểm danh nhanh)';
                FETCH NEXT FROM co INTO @nsO, @otO;
            END
            CLOSE co; DEALLOCATE co;
        END
        IF EXISTS (SELECT 1 FROM @dd) /* DD-XOA-LOG-1012 */ INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, LAT, LON, DoChinhXacM, IP, ThietBi)
        VALUES ('HO', 'OK', N'Điểm danh nhanh: ' + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'CM') AS NVARCHAR(10)) + N' có mặt, ' + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'NN') AS NVARCHAR(10)) + N' nửa ngày, '
                + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'V') AS NVARCHAR(10)) + N' vắng, ' + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'P') AS NVARCHAR(10)) + N' nghỉ phép'
                + ISNULL(N', ' + CAST(NULLIF((SELECT COUNT(*) FROM @dd WHERE Muon = 1), 0) AS NVARCHAR(10)) + N' đi muộn', N'')
                + ISNULL(N', ' + CAST(NULLIF((SELECT COUNT(*) FROM @dd WHERE OT > 0), 0) AS NVARCHAR(10)) + N' tăng ca', N''), @DuAnId, @Ngay, @u, @Lat, @Lon, @DoCX, @iIP, @iThietBi);
        IF @KhoaDd IS NOT NULL INSERT dbo.CL_KHOACL (Khoa, Lenh, Nguoi) VALUES (@KhoaDd, 'dd-luu', LEFT(@u, 100));
        COMMIT;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT (SELECT COUNT(*) FROM @dd) + (SELECT COUNT(*) FROM @xoaDd) AS SoNguoi, (SELECT COUNT(*) FROM @xoaDd) AS Xoa, @SoGhi AS SoGhi,
                       (SELECT COUNT(*) FROM @dd WHERE TT = 'CM') AS CM, (SELECT COUNT(*) FROM @dd WHERE TT = 'NN') AS NN,
                       (SELECT COUNT(*) FROM @dd WHERE TT = 'V') AS V, (SELECT COUNT(*) FROM @dd WHERE TT = 'P') AS P,
                       (SELECT COUNT(*) FROM @dd WHERE Muon = 1) AS M, (SELECT COUNT(*) FROM @dd WHERE OT > 0) AS SoOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- DUYỆT tự chấm / tự khai ---------- */
    IF @iLenh = 'tk-ct'   -- 05/12/2026: chứng từ người lao động gửi kèm tự khai (KT_DINHKEM 'CNTK') của 1 ngày — xem trước khi duyệt
    BEGIN
        DECLARE @NgCt UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NgayId')), @DaCt UNIQUEIDENTIFIER;
        SELECT @DaCt = DuAnId FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @NgCt;
        IF @DaCt IS NULL OR @u IS NULL OR (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaCt) & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
        SELECT ISNULL((SELECT CAST(k.Id AS VARCHAR(36)) AS Id, k.TenFile AS Ten, k.LoaiFile AS Loai, k.KichThuoc, cv.TenGoi AS CongViec, CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, k.NoiDung AS Data
                       FROM dbo.KT_DINHKEM k LEFT JOIN dbo.DM_CONGVIEC cv ON CAST(cv.Id AS VARCHAR(36)) = k.GhiChu
                       WHERE k.RefType = 'CNTK' AND k.RefId = @NgCt AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY k.NgayTao FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END
    IF @iLenh = 'tk-ds'
    BEGIN
        DECLARE @TTloc INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.TrangThai'));   -- NULL = chờ kiểm tra
        DECLARE @TuNgay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), DATEADD(DAY, -31, @HomNay));
        SET @kq = (
            SELECT TOP 500 CAST(n.Id AS VARCHAR(36)) AS Id, CONVERT(VARCHAR(10), n.Ngay, 23) AS Ngay, COALESCE(t.HoTen, k.HoTen) AS HoTen, n.NhanSuId, n.DangKyId,
                   CASE WHEN n.NhanSuId IS NULL THEN 'THOIVU' ELSE dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) END AS Khoi,
                   n.CanhBao, dbo.fn_CL_CHAMNHANH_TenNguoi(n.NguoiKiemTra) AS NguoiKiemTra, CONVERT(VARCHAR(16), n.NgayKiemTra, 120) AS NgayKiemTra,
                   ISNULL(n.NguoiKiemTraTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(n.NguoiKiemTra, n.DuAnId)) AS NguoiKiemTraTT,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_ANH a JOIN dbo.CL_CHAMNHANH_LOG l ON l.Id = a.LogId WHERE a.Loai = 'CHAM' AND a.Data IS NOT NULL AND l.Ngay = n.Ngay AND l.DuAnId = n.DuAnId
                      AND ((n.NhanSuId IS NOT NULL AND l.NhanSuId = n.NhanSuId) OR (n.NhanSuId IS NULL AND l.DangKyId = n.DangKyId))) AS SoAnh,
                   CONVERT(VARCHAR(5), COALESCE(n.GioVao, dl.GioVao), 108) AS GioVao, CONVERT(VARCHAR(5), COALESCE(n.GioRa, dl.GioRa), 108) AS GioRa, n.TrangThai, n.Nguon, dbo.fn_CL_CHAMNHANH_TenNguoi(n.NguoiDuyet) AS NguoiDuyet, n.LyDo,
                   (SELECT TOP 1 CAST(l.ThietBiLech AS INT) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId)) AND l.ThietBiLech = 1) AS ThietBiLech,
                   (SELECT TOP 1 1 FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.CachCham = 'TB' AND l.DuAnId = n.DuAnId AND l.NhanSuId = n.NhanSuId) AS DungChungMay,   -- DUNG-CHUNG-MAY-1212
                   (SELECT MAX(l.KhoangCachM) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.KetQua = 'OK' AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId))) AS KhoangCachM,
                   (SELECT MAX(CAST(l.NgoaiPhamVi AS INT)) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId))) AS NgoaiPhamVi,
                   (SELECT MAX(CASE WHEN l.LAT IS NULL THEN 1 ELSE 0 END) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId))) AS KhongGps,
                   (SELECT TOP 1 BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = n.DuAnId) AS BanKinhM,
                   JSON_QUERY((SELECT d.* FROM dbo.fn_CL_CHAMNHANH_DoiChieu(n.NhanSuId, n.DuAnId, n.Ngay) d WHERE n.NhanSuId IS NOT NULL FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DoiChieu,
                   JSON_QUERY(ISNULL((SELECT CAST(x.Id AS VARCHAR(36)) AS Id, CAST(x.CongViecId AS VARCHAR(36)) AS CongViecId, cv.TenGoi, cv.DinhMuc AS DonViTinh, x.TGian, x.OT_TGian, x.KLuong, x.OT_KLuong, x.GhiChu AS NoiDung, x.OT_NoiDung, x.TuDong,
                                             JSON_QUERY((SELECT l.Truong, l.Cu, l.Moi, dbo.fn_CL_CHAMNHANH_TenNguoi(l.Nguoi) AS Nguoi, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS Luc
                                                         FROM dbo.CL_CHAMNHANH_TUKHAI_LS l WHERE l.TuKhaiId = x.Id ORDER BY l.Id FOR JSON PATH)) AS DaSua,   /* 09/12 TUKHAI_LS */
                                             (SELECT COUNT(*) FROM dbo.KT_DINHKEM k WHERE k.RefType = 'CNTK' AND k.RefId = n.Id AND k.GhiChu = CAST(x.CongViecId AS VARCHAR(36)) AND ISNULL(k.IsDeleted, 0) = 0) AS SoChungTu,
                                             (SELECT q.ChungTu FROM dbo.DM_CONGVIEC_QUYDOI q WHERE q.CongViecId = x.CongViecId) AS ChungTu,
                                             ps.PhatSinh   -- 06/12/2026: việc phát sinh ngoài dự kiến (đề xuất) — fn_CL_CHAMNHANH_PhatSinh
                                      FROM dbo.CL_CHAMNHANH_TUKHAI x LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = x.CongViecId CROSS APPLY dbo.fn_CL_CHAMNHANH_PhatSinh(n.NhanSuId, n.DuAnId, n.Ngay, x.CongViecId, x.TuDong) ps WHERE x.NgayId = n.Id FOR JSON PATH), N'[]')) AS Dong
            FROM dbo.CL_CHAMNHANH_NGAY n
            LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
            LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = n.DangKyId
            OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE n.NhanSuId IS NOT NULL AND c.NhanSuId = n.NhanSuId AND CAST(c.Ngay AS DATE) = n.Ngay AND ISNULL(c.IsDeleted, 0) = 0) dl
            WHERE n.DuAnId = @DuAnId AND n.Ngay >= @TuNgay AND ((@TTloc IS NULL AND n.TrangThai IN (0, 2)) OR n.TrangThai = @TTloc)
            ORDER BY n.Ngay DESC, COALESCE(t.HoTen, k.HoTen) FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh IN ('tk-duyet', 'tk-tuchoi')
    BEGIN
        DECLARE @ids TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ids SELECT DISTINCT n.Id FROM OPENJSON(@j, '$.Ids') o JOIN dbo.CL_CHAMNHANH_NGAY n ON n.Id = TRY_CONVERT(UNIQUEIDENTIFIER, o.value)
        WHERE n.DuAnId = @DuAnId AND n.TrangThai IN (0, 2);
        IF NOT EXISTS (SELECT 1 FROM @ids) THROW 51361, N'Chưa chọn bản ghi chờ kiểm tra.', 1;
        DECLARE @SoDuyet INT = 0, @SoBoQua INT = 0, @nid UNIQUEIDENTIFIER;
        BEGIN TRAN;
        -- người duyệt sửa giờ / sản lượng ngay trên dòng trước khi duyệt
        /* 09/12 TUKHAI_LS: số quản lý sửa khác số tự khai → ghi lịch sử (giữ số gốc người lao động khai) */
        INSERT dbo.CL_CHAMNHANH_TUKHAI_LS (TuKhaiId, NgayId, Truong, Cu, Moi, Nguoi)
        SELECT x.Id, x.NgayId, v.Truong, v.Cu, v.Moi, LEFT(CAST(@u AS NVARCHAR(200)), 100)
        FROM dbo.CL_CHAMNHANH_TUKHAI x
        JOIN OPENJSON(@j, '$.Sua') WITH (Id UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT) s ON s.Id = x.Id
        LEFT JOIN dbo.DM_CONGVIEC c1 ON c1.Id = x.CongViecId
        LEFT JOIN dbo.DM_CONGVIEC c2 ON c2.Id = ISNULL(s.CongViecId, x.CongViecId)
        CROSS APPLY (VALUES ('TGian', FORMAT(x.TGian, '0.####'), FORMAT(s.TGian, '0.####')),
                            ('OT_TGian', FORMAT(x.OT_TGian, '0.####'), FORMAT(s.OT_TGian, '0.####')),
                            ('KLuong', FORMAT(x.KLuong, '0.####'), FORMAT(s.KLuong, '0.####')),
                            ('OT_KLuong', FORMAT(x.OT_KLuong, '0.####'), FORMAT(s.OT_KLuong, '0.####')),
                            ('CongViec', CASE WHEN x.CongViecId IS NULL THEN NULL ELSE ISNULL(c1.TenGoi, N'(việc đã xoá)') END,
                                         CASE WHEN ISNULL(s.CongViecId, x.CongViecId) IS NULL THEN NULL ELSE ISNULL(c2.TenGoi, N'(việc đã xoá)') END)) v (Truong, Cu, Moi)
        WHERE @iLenh = 'tk-duyet' AND x.NgayId IN (SELECT Id FROM @ids) AND ISNULL(v.Cu, N'\0') <> ISNULL(v.Moi, N'\0');
        UPDATE x SET TGian = s.TGian, OT_TGian = s.OT_TGian, KLuong = s.KLuong, OT_KLuong = s.OT_KLuong, CongViecId = ISNULL(s.CongViecId, x.CongViecId)
        FROM dbo.CL_CHAMNHANH_TUKHAI x
        JOIN OPENJSON(@j, '$.Sua') WITH (Id UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT) s ON s.Id = x.Id
        WHERE x.NgayId IN (SELECT Id FROM @ids);
        IF @u LIKE N'ns:%'
        BEGIN   -- cấp 1: KIỂM TRA / XÁC NHẬN (đã áp số sửa ở trên) — chờ người có tài khoản duyệt
            UPDATE dbo.CL_CHAMNHANH_NGAY SET NguoiKiemTra = @u, NgayKiemTra = GETDATE() WHERE Id IN (SELECT Id FROM @ids);
            SET @SoDuyet = @@ROWCOUNT;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
            VALUES ('HO', 'OK', N'Kiểm tra / xác nhận ' + CAST(@SoDuyet AS NVARCHAR(10)) + N' ngày công (chờ duyệt)', @DuAnId, @HomNay, @u, @iIP, @iThietBi);
            COMMIT;
            SELECT (SELECT @SoDuyet AS SoKiemTra, 0 AS SoDuyet, 0 AS SoBoQua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @iLenh = 'tk-tuchoi'
        BEGIN
            -- /* 10/12/2026 tukhai_tughi_bangcong */ trả lại → hoàn số đã tự ghi vào bảng công (ô quản lý chưa sửa)
            DECLARE ch10 CURSOR LOCAL FAST_FORWARD FOR SELECT i.Id FROM @ids i JOIN dbo.CL_CHAMNHANH_NGAY n ON n.Id = i.Id WHERE n.NhanSuId IS NOT NULL AND n.GhiBangCong IS NOT NULL;
            OPEN ch10; FETCH NEXT FROM ch10 INTO @nid;
            WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_HoanTuKhai @nid, @u; FETCH NEXT FROM ch10 INTO @nid; END
            CLOSE ch10; DEALLOCATE ch10;
            UPDATE dbo.CL_CHAMNHANH_NGAY SET TrangThai = 9, NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = LEFT(JSON_VALUE(@j, '$.LyDo'), 300) WHERE Id IN (SELECT Id FROM @ids);
            SET @SoDuyet = @@ROWCOUNT;
        END
        ELSE
        BEGIN
            DECLARE cn CURSOR LOCAL FAST_FORWARD FOR SELECT i.Id FROM @ids i JOIN dbo.CL_CHAMNHANH_NGAY n ON n.Id = i.Id WHERE n.NhanSuId IS NOT NULL;
            OPEN cn; FETCH NEXT FROM cn INTO @nid;
            WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_DuyetNgay @nid, @u; SET @SoDuyet = @SoDuyet + 1; FETCH NEXT FROM cn INTO @nid; END
            CLOSE cn; DEALLOCATE cn;
            SET @SoBoQua = (SELECT COUNT(*) FROM @ids) - @SoDuyet;   -- người mới chưa duyệt hồ sơ: phải duyệt ở «Nhân sự mới»
        END
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
        VALUES ('HO', 'OK', CASE WHEN @iLenh = 'tk-duyet' THEN N'Duyệt ' ELSE N'Từ chối ' END + CAST(@SoDuyet AS NVARCHAR(10)) + N' ngày tự chấm / tự khai', @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        COMMIT;
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT @SoDuyet AS SoDuyet, @SoBoQua AS SoBoQua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- NHÂN SỰ MỚI đăng ký qua QR điểm ---------- */
    IF @iLenh = 'dk-ds'
    BEGIN
        SET @kq = (
            SELECT CAST(k.Id AS VARCHAR(36)) AS Id, k.HoTen, k.SDT, k.CCCD, k.TrangThai, CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, tt.HoTen AS ToTruong, k.LyDo, k.NguoiDuyet, ISNULL(k.NguoiDuyetTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(k.NguoiDuyet, k.DuAnId)) AS NguoiDuyetTT,
                   k.LAT AS Lat, k.LON AS Lon, k.DoChinhXacM,
                   dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), k.LAT, k.LON) AS KhoangCachM,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = k.Id) AS SoNgay,
                   (SELECT SUM(x.KLuong) FROM dbo.CL_CHAMNHANH_NGAY g JOIN dbo.CL_CHAMNHANH_TUKHAI x ON x.NgayId = g.Id WHERE g.DangKyId = k.Id) AS TongKLuong,
                   CAST(k.NhanSuId AS VARCHAR(36)) AS NhanSuId, k.LyDoDinhChi, k.NguoiDinhChi, CONVERT(VARCHAR(16), k.NgayDinhChi, 120) AS NgayDinhChi
            FROM dbo.CL_CHAMNHANH_DANGKY k LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
            WHERE k.DuAnId = @DuAnId AND (k.TrangThai IN (0, 3, 8) OR k.NgayTao > DATEADD(DAY, -30, GETDATE()))
            ORDER BY k.TrangThai, k.NgayTao DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh = 'anh-log'   -- ảnh của 1 lượt chấm (nhật ký): chấm hộ có ảnh người được chấm tại chỗ
    BEGIN
        SELECT (SELECT TOP 1 CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') AS B64
                FROM dbo.CL_CHAMNHANH_ANH a JOIN dbo.CL_CHAMNHANH_LOG l ON l.Id = a.LogId
                WHERE a.LogId = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.Id')) AND l.DuAnId = @DuAnId AND a.Data IS NOT NULL FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @iLenh = 'anh-ngay'   -- ảnh chụp thực tế + vị trí từng lượt chấm của 1 ngày (để duyệt bản gắn cờ)
    BEGIN
        DECLARE @NgA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NsA2 UNIQUEIDENTIFIER, @DkA2 UNIQUEIDENTIFIER, @NgayA DATE;
        SELECT @NsA2 = NhanSuId, @DkA2 = DangKyId, @NgayA = Ngay FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @NgA AND DuAnId = @DuAnId;
        IF @NgayA IS NULL THROW 51366, N'Không tìm thấy ngày công.', 1;
        SET @kq = (SELECT l.Loai, CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS LucGui, l.LAT AS Lat, l.LON AS Lon, l.DoChinhXacM, l.KhoangCachM, l.CanhBao, CAST(l.HopLe AS INT) AS HopLe,
                          (SELECT TOP 1 CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') FROM dbo.CL_CHAMNHANH_ANH a WHERE a.LogId = l.Id AND a.Data IS NOT NULL) AS B64
                   FROM dbo.CL_CHAMNHANH_LOG l
                   WHERE l.DuAnId = @DuAnId AND l.Ngay = @NgayA AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND ((@NsA2 IS NOT NULL AND l.NhanSuId = @NsA2) OR (@NsA2 IS NULL AND l.DangKyId = @DkA2))
                   ORDER BY l.GioGhi FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh = 'dk-anh'
    BEGIN
        DECLARE @DkA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NsA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        IF @DkA IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkA AND DuAnId = @DuAnId) THROW 51362, N'Không tìm thấy đăng ký.', 1;
        IF @NsA IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) WHERE NhanSuId = @NsA) THROW 51362, N'Không thuộc dự án.', 1;
        SET @kq = (SELECT a.Loai, CONVERT(VARCHAR(16), a.NgayTao, 120) AS NgayTao, CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') AS B64
                   FROM dbo.CL_CHAMNHANH_ANH a WHERE a.Data IS NOT NULL AND ((@DkA IS NOT NULL AND a.DangKyId = @DkA) OR (@NsA IS NOT NULL AND a.NhanSuId = @NsA)) ORDER BY a.NgayTao DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh IN ('dk-duyet', 'dk-tuchoi')
    BEGIN
        DECLARE @DkId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        DECLARE @HT NVARCHAR(200), @SD VARCHAR(20), @CC VARCHAR(20), @TTr UNIQUEIDENTIFIER;
        SELECT @HT = HoTen, @SD = SDT, @CC = CCCD, @TTr = ToTruongId FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId AND DuAnId = @DuAnId AND TrangThai IN (0, 3);
        IF @HT IS NULL THROW 51363, N'Đăng ký không còn ở trạng thái chờ duyệt.', 1;
        BEGIN TRAN;
        -- TRẢ LẠI ĐỂ SỬA: người đăng ký quét mã sẽ thấy lý do + nút sửa; vẫn chấm công tạm tính được
        IF @iLenh = 'dk-tuchoi' AND UPPER(ISNULL(JSON_VALUE(@j, '$.Kieu'), '')) = 'SUA'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 3, NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Thông tin chưa đúng, cần sửa lại'), 300) WHERE Id = @DkId;
            COMMIT;
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
            SELECT (SELECT 3 AS Duyet FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @iLenh = 'dk-tuchoi'
        BEGIN   -- KHÔNG CHO THAM GIA (đăng ký ảo / sai người): huỷ toàn bộ dữ liệu; điện thoại quét lại sẽ thấy lý do
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 9, NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N'Từ chối'), 300) WHERE Id = @DkId;
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Từ chối đăng ký' WHERE DangKyId = @DkId AND TrangThai = 1;
            DELETE x FROM dbo.CL_CHAMNHANH_TUKHAI x JOIN dbo.CL_CHAMNHANH_NGAY g ON g.Id = x.NgayId WHERE g.DangKyId = @DkId;
            DELETE dbo.CL_CHAMNHANH_NGAY WHERE DangKyId = @DkId;
            UPDATE dbo.CL_CHAMNHANH_ANH SET Data = NULL WHERE DangKyId = @DkId;
            COMMIT;
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
            SELECT (SELECT 0 AS Duyet FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        -- duyệt chính thức: người duyệt sửa chính tả họ tên / SĐT / CCCD nếu cần
        SET @HT = ISNULL(NULLIF(dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@j, '$.HoTen'), 200)), N''), @HT);
        SET @SD = ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')), @SD);
        SET @CC = ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.CCCD')), @CC);
        IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND (dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CC OR dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SD))
        BEGIN ROLLBACK; THROW 51364, N'SĐT hoặc CCCD đã có hồ sơ — kiểm tra trùng trước khi duyệt.', 1; END
        DECLARE @NsMoi UNIQUEIDENTIFIER = NEWID(), @ToMoi UNIQUEIDENTIFIER, @DvMoi UNIQUEIDENTIFIER;
        SELECT TOP 1 @ToMoi = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @TTr AND ISNULL(IsDeleted, 0) = 0;
        IF @ToMoi IS NULL SELECT TOP 1 @ToMoi = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC;
        SELECT @DvMoi = DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        INSERT dbo.THONGTINNHANSU (Id, MaNhanSu, HoTen, CCCD, SoDienThoai, LoaiNhanVienId, PhongBanId, DonViId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
        VALUES (@NsMoi, dbo.fn_HR_MaNhanSu_Moi(@HT, 9, NULL) /* 11/12/2026 mã theo quy cách NS04_<đuôi> (trước: 'CTV-' + CCCD) */, @HT, @CC, @SD, 9, @ToMoi, @DvMoi, GETDATE(), @u, GETDATE(), @u, 1, 0);
        INSERT dbo.NHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted) VALUES (NEWID(), @DuAnId, @ToMoi, @NsMoi, GETDATE(), @u, GETDATE(), @u, 0);
        UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 1, NhanSuId = @NsMoi, HoTen = @HT, SDT = @SD, CCCD = @CC, NguoiDuyet = @u, NgayDuyet = GETDATE() WHERE Id = @DkId;
        UPDATE dbo.CL_CHAMNHANH_THE SET NhanSuId = @NsMoi WHERE DangKyId = @DkId;
        UPDATE dbo.CL_CHAMNHANH_ANH SET NhanSuId = @NsMoi WHERE DangKyId = @DkId;
        UPDATE dbo.CL_CHAMNHANH_LOG SET NhanSuId = @NsMoi WHERE DangKyId = @DkId;
        -- công / sản lượng tạm tính → hợp lệ (ghi bảng công)
        UPDATE dbo.CL_CHAMNHANH_NGAY SET NhanSuId = @NsMoi, DangKyId = NULL, TrangThai = 0 WHERE DangKyId = @DkId AND TrangThai = 2;
        DECLARE @nd UNIQUEIDENTIFIER, @SoNgayDuyet INT = 0;
        DECLARE cg CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM dbo.CL_CHAMNHANH_NGAY WHERE NhanSuId = @NsMoi AND DuAnId = @DuAnId AND TrangThai = 0
            AND NOT (Ngay = CAST(GETDATE() AS DATE) AND GioVao IS NOT NULL AND GioRa IS NULL);   /* 10/12/2026 dkduyet_giuca */ -- ngày đang dở để người lao động còn tự khai, quản lý duyệt sau
        OPEN cg; FETCH NEXT FROM cg INTO @nd;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_DuyetNgay @nd, @u; SET @SoNgayDuyet = @SoNgayDuyet + 1; FETCH NEXT FROM cg INTO @nd; END
        CLOSE cg; DEALLOCATE cg;
        COMMIT;
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT 1 AS Duyet, CAST(@NsMoi AS VARCHAR(36)) AS NhanSuId, @HT AS HoTen, @SoNgayDuyet AS SoNgay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'tb-go'   -- gỡ khoá điện thoại để người đó kích hoạt lại trên máy mới
    BEGIN
        UPDATE x SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Gỡ khoá điện thoại'
        FROM dbo.CL_CHAMNHANH_THE x
        WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.NhanSuId IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds'))
          AND x.NhanSuId IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay));
        SELECT (SELECT @@ROWCOUNT AS SoGo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 08/12: ĐÌNH CHỈ / ĐUỔI VIỆC người lao động ĐÃ DUYỆT (TrangThai 1→8) + MỞ LẠI (8→1) ---------- */
    IF @iLenh IN ('dk-dinhchi', 'dk-mo')
    BEGIN
        DECLARE @dcDk UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        DECLARE @dcNs UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        IF @dcDk IS NULL AND @dcNs IS NOT NULL
            SELECT TOP 1 @dcDk = Id FROM dbo.CL_CHAMNHANH_DANGKY WHERE DuAnId = @DuAnId AND NhanSuId = @dcNs ORDER BY NgayDuyet DESC;
        IF @dcDk IS NULL THROW 51365, N'Thiếu người lao động cần đình chỉ / mở lại.', 1;
        IF @dcNs IS NULL SELECT @dcNs = NhanSuId FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @dcDk AND DuAnId = @DuAnId;
        IF @iLenh = 'dk-dinhchi'
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @dcDk AND DuAnId = @DuAnId AND TrangThai = 1) THROW 51366, N'Chỉ đình chỉ người đã duyệt chính thức.', 1;
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 8, NgayDinhChi = GETDATE(), NguoiDinhChi = @u, LyDoDinhChi = LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Đình chỉ / đuổi việc'), 300) WHERE Id = @dcDk;
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Đình chỉ' WHERE DangKyId = @dcDk AND TrangThai = 1;
            IF @dcNs IS NOT NULL UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Đình chỉ' WHERE NhanSuId = @dcNs AND DuAnId = @DuAnId AND TrangThai = 1;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', LEFT(N'Đình chỉ: ' + ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 300), @dcNs, @dcDk, @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        ELSE
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 1, NgayDinhChi = NULL, NguoiDinhChi = NULL, LyDoDinhChi = NULL WHERE Id = @dcDk AND DuAnId = @DuAnId AND TrangThai = 8;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', N'Mở lại sau đình chỉ', @dcNs, @dcDk, @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        SELECT (SELECT 1 AS Ok, CASE WHEN @iLenh = 'dk-dinhchi' THEN 8 ELSE 1 END AS TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 08/12: PHẢN HỒI 2 CHIỀU quản lý ↔ người lao động (theo người / phiếu đăng ký của dự án) ---------- */
    IF @iLenh IN ('ph-ds', 'ph-gui')
    BEGIN
        DECLARE @phNs UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        DECLARE @phDk UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DangKyId'));
        IF @phNs IS NULL AND @phDk IS NULL THROW 51367, N'Chọn người lao động để xem / gửi phản hồi.', 1;
        IF @iLenh = 'ph-gui'
        BEGIN
            DECLARE @phNd NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.NoiDung'))), N'');
            IF @phNd IS NULL THROW 51368, N'Nhập nội dung phản hồi.', 1;
            INSERT dbo.CL_CHAMNHANH_PHANHOI (DuAnId, NhanSuId, DangKyId, VaiTro, Nguoi, NoiDung, DaDocQL) VALUES (@DuAnId, @phNs, @phDk, 'QL', @u, LEFT(@phNd, 1000), 1);
        END
        UPDATE dbo.CL_CHAMNHANH_PHANHOI SET DaDocQL = 1 WHERE DuAnId = @DuAnId AND VaiTro = 'NL' AND DaDocQL = 0 AND ((@phNs IS NOT NULL AND NhanSuId = @phNs) OR (@phDk IS NOT NULL AND DangKyId = @phDk));
        SELECT (SELECT CAST(Id AS VARCHAR(36)) AS Id, VaiTro, Nguoi, NoiDung, CONVERT(VARCHAR(16), NgayGui, 120) AS NgayGui
                FROM dbo.CL_CHAMNHANH_PHANHOI WHERE DuAnId = @DuAnId AND ((@phNs IS NOT NULL AND NhanSuId = @phNs) OR (@phDk IS NOT NULL AND DangKyId = @phDk))
                ORDER BY NgayGui FOR JSON PATH) AS Json; RETURN;
    END

    /* ---------- đặt vị trí dự án (điểm chấm công tại hiện trường) ---------- */
    IF @iLenh = 'vitri'
    BEGIN
        DECLARE @BKm INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.BanKinhM')), 300);
        IF @Lat IS NULL THROW 51315, N'Chưa lấy được toạ độ.', 1;
        IF @BKm < 50 SET @BKm = 50; IF @BKm > 5000 SET @BKm = 5000;
        IF EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId)
            UPDATE dbo.HT_VITRI_MACDINH SET LAT = @Lat, LON = @Lon, BanKinhM = @BKm, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Loai = 'DUAN' AND RefId = @DuAnId;
        ELSE
            INSERT dbo.HT_VITRI_MACDINH (Id, Loai, RefId, Ten, LAT, LON, BanKinhM, NgaySua, NguoiSua)
            SELECT NEWID(), 'DUAN', @DuAnId, LEFT(TenDuAn, 200), @Lat, @Lon, @BKm, GETDATE(), LEFT(@u, 256) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        SELECT (SELECT @Lat AS Lat, @Lon AS Lon, @BKm AS BanKinhM FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 08/12: NHIỀU ĐIỂM THI CÔNG của dự án (điểm phụ, ngoài điểm mặc định) — linh hoạt, chỉ để cảnh báo bán kính ---------- */
    IF @iLenh = 'vitri-ds'
    BEGIN
        SELECT (SELECT q.Id, q.Ten, q.Lat, q.Lon, q.BanKinhM, q.GhiChu, q.MacDinh FROM (
                    SELECT CAST(v.Id AS VARCHAR(36)) AS Id, v.Ten, v.LAT AS Lat, v.LON AS Lon, ISNULL(v.BanKinhM, 300) AS BanKinhM, CAST(NULL AS NVARCHAR(400)) AS GhiChu, 1 AS MacDinh, 0 AS Uu
                    FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'DUAN' AND v.RefId = @DuAnId
                    UNION ALL
                    SELECT CAST(p.Id AS VARCHAR(36)), p.Ten, p.LAT, p.LON, ISNULL(p.BanKinhM, 300), p.GhiChu, 0, 1
                    FROM dbo.CL_DUAN_DIEMTHICONG p WHERE p.DuAnId = @DuAnId AND ISNULL(p.IsDeleted, 0) = 0
                    ) q ORDER BY q.Uu, q.Ten FOR JSON PATH) AS Json;
        RETURN;
    END
    IF @iLenh = 'vitri-them'   -- thêm / sửa một điểm phụ (có Id = sửa); Ten bắt buộc, toạ độ bắt buộc
    BEGIN
        DECLARE @vtpId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        DECLARE @TenD NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ten'))), N'');
        DECLARE @BKmD INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.BanKinhM')), 300);
        DECLARE @GcD NVARCHAR(400) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu'))), N'');
        IF @TenD IS NULL THROW 51360, N'Nhập tên điểm thi công.', 1;
        IF @Lat IS NULL THROW 51315, N'Chưa lấy được toạ độ.', 1;
        IF @BKmD < 50 SET @BKmD = 50; IF @BKmD > 5000 SET @BKmD = 5000;
        IF @vtpId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_DUAN_DIEMTHICONG WHERE Id = @vtpId AND DuAnId = @DuAnId)
            UPDATE dbo.CL_DUAN_DIEMTHICONG SET Ten = @TenD, LAT = @Lat, LON = @Lon, BanKinhM = @BKmD, GhiChu = @GcD, IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Id = @vtpId AND DuAnId = @DuAnId;
        ELSE
            INSERT dbo.CL_DUAN_DIEMTHICONG (Id, DuAnId, Ten, LAT, LON, BanKinhM, GhiChu, NguoiSua) VALUES (ISNULL(@vtpId, NEWID()), @DuAnId, @TenD, @Lat, @Lon, @BKmD, @GcD, LEFT(@u, 256));
        SELECT (SELECT 1 AS Ok, N'Đã lưu điểm thi công.' AS ThongBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'vitri-xoa'   -- xoá mềm điểm phụ (phục hồi được); không xoá điểm mặc định ở đây
    BEGIN
        DECLARE @XoaId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        IF @XoaId IS NULL THROW 51361, N'Thiếu điểm cần xoá.', 1;
        UPDATE dbo.CL_DUAN_DIEMTHICONG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Id = @XoaId AND DuAnId = @DuAnId;
        SELECT (SELECT @@ROWCOUNT AS SoXoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- QR điểm chấm công của dự án (in dán tại công trường) ---------- */
    IF @iLenh = 'diem-the'
    BEGIN
        -- 06/12 THỜI HẠN: mã mới giữ hạn của mã cũ nếu còn hiệu lực; gửi kèm HieuLucTu / HetHan (CoHan = 1) thì dùng hạn gửi kèm
        DECLARE @DtCu TABLE (Id UNIQUEIDENTIFIER, HieuLucTu DATE, HetHan DATE);
        DECLARE @DtCoHan BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CoHan')), 0), @DtTu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HieuLucTu')), @DtDen DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HetHan'));
        IF @DtCoHan = 1 AND @DtDen < @DtTu THROW 51357, N'Ngày hết hạn phải sau ngày bắt đầu hiệu lực.', 1;
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CapLai')), 0) = 1
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Đổi mã (bảo mật)'), 300)
            OUTPUT deleted.Id, deleted.HieuLucTu, deleted.HetHan INTO @DtCu
            WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1)
        BEGIN
            DECLARE @DtMoi UNIQUEIDENTIFIER = NEWID(), @DtCuTu DATE, @DtCuDen DATE;
            SELECT TOP 1 @DtCuTu = HieuLucTu, @DtCuDen = HetHan FROM @DtCu;
            IF @DtCoHan = 0 AND @DtCuDen < @HomNay SELECT @DtCuTu = NULL, @DtCuDen = NULL;   -- mã cũ đã hết hạn: mã mới không giới hạn (đặt hạn bằng «Gia hạn»)
            INSERT dbo.CL_CHAMNHANH_THE (Id, Loai, DuAnId, Token, NguoiCap, HieuLucTu, HetHan)
            VALUES (@DtMoi, 'DIEM', @DuAnId, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @u,
                    CASE WHEN @DtCoHan = 1 THEN @DtTu ELSE @DtCuTu END, CASE WHEN @DtCoHan = 1 THEN @DtDen ELSE @DtCuDen END);
            IF @DtCoHan = 1 OR EXISTS (SELECT 1 FROM @DtCu)
                INSERT dbo.CL_CHAMNHANH_THE_HAN_LS (TheId, Loai, DuAnId, HanhDong, HieuLucTuCu, HetHanCu, HieuLucTu, HetHan, LyDo, Nguoi)
                SELECT @DtMoi, 'DIEM', @DuAnId, CASE WHEN EXISTS (SELECT 1 FROM @DtCu) THEN N'CAPLAI' ELSE N'CAPMOI' END, (SELECT TOP 1 HieuLucTu FROM @DtCu), (SELECT TOP 1 HetHan FROM @DtCu),
                       x.HieuLucTu, x.HetHan, LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Cấp mã điểm'), 300), @u
                FROM dbo.CL_CHAMNHANH_THE x WHERE x.Id = @DtMoi;
        END
        SELECT (SELECT TOP 1 x.Token, CONVERT(VARCHAR(10), x.NgayCap, 23) AS NgayCap, x.NguoiCap, CONVERT(VARCHAR(10), x.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), x.HetHan, 23) AS HetHan,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE z WHERE z.Loai = 'THIETBI' AND z.TrangThai = 1 AND z.DuAnId = @DuAnId) AS SoThietBi
                FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'DIEM' AND x.DuAnId = @DuAnId AND x.TrangThai = 1 ORDER BY x.NgayCap DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- thẻ QR cá nhân: danh sách (kèm token để in) ---------- */
    IF @iLenh = 'the-ds'
    BEGIN
        SET @kq = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, nl.VaiTro, nl.Khoi, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                   CASE WHEN @u NOT LIKE N'ns:%' THEN dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) END AS SDT,   -- 06/12: SĐT đầy đủ cho nút «Zalo» (chỉ tài khoản quản lý, không trả cho trang QR công khai)
                   th.Token, CONVERT(VARCHAR(10), th.NgayCap, 23) AS NgayCap, th.NguoiCap, CONVERT(VARCHAR(16), th.LanDungCuoi, 120) AS LanDungCuoi, th.SoLanDung,
                   CONVERT(VARCHAR(10), th.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), th.HetHan, 23) AS HetHan,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE z WHERE z.NhanSuId = t.Id AND z.TrangThai = 0 AND z.Loai = 'CANHAN') AS SoTheDaThuHoi,
                   (SELECT TOP 1 CONVERT(VARCHAR(10), z.NgayCap, 23) FROM dbo.CL_CHAMNHANH_THE z WHERE z.NhanSuId = t.Id AND z.TrangThai = 1 AND z.Loai = 'THIETBI') AS DienThoaiTu
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            OUTER APPLY (SELECT TOP 1 x.Token, x.NgayCap, x.NguoiCap, x.LanDungCuoi, x.SoLanDung, x.HieuLucTu, x.HetHan FROM dbo.CL_CHAMNHANH_THE x
                         WHERE x.NhanSuId = t.Id AND x.TrangThai = 1 AND x.Loai = 'CANHAN' ORDER BY x.NgayCap DESC) th
            ORDER BY t.HoTen FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- thẻ QR cá nhân: phát / cấp lại / thu hồi ---------- */
    IF @iLenh IN ('the-cap', 'the-thuhoi')
    BEGIN
        DECLARE @CapLai BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CapLai')), 0), @LyDoTH NVARCHAR(300) = LEFT(JSON_VALUE(@j, '$.LyDo'), 300);
        DECLARE @ds TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ds SELECT DISTINCT x.NhanSuId FROM OPENJSON(@j, '$.NhanSuIds') o
            CROSS APPLY (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.value) AS NhanSuId) x
            WHERE x.NhanSuId IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay));
        IF NOT EXISTS (SELECT 1 FROM @ds) THROW 51316, N'Chưa chọn người thuộc nhân lực dự án.', 1;
        DECLARE @SoThuHoi INT = 0, @SoCap INT = 0;
        -- 06/12 THỜI HẠN: thẻ cấp lại giữ hạn thẻ cũ nếu còn hiệu lực; gửi kèm HieuLucTu / HetHan (CoHan = 1) thì dùng hạn gửi kèm
        DECLARE @TcCu TABLE (NhanSuId UNIQUEIDENTIFIER, HieuLucTu DATE, HetHan DATE); DECLARE @TcMoi TABLE (Id UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, HieuLucTu DATE, HetHan DATE);
        DECLARE @TcCoHan BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CoHan')), 0), @TcTu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HieuLucTu')), @TcDen DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HetHan'));
        IF @TcCoHan = 1 AND @TcDen < @TcTu THROW 51357, N'Ngày hết hạn phải sau ngày bắt đầu hiệu lực.', 1;
        BEGIN TRAN;
        IF @iLenh = 'the-thuhoi' OR @CapLai = 1
        BEGIN
            UPDATE x SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = ISNULL(@LyDoTH, CASE WHEN @CapLai = 1 THEN N'Cấp lại thẻ' ELSE N'Thu hồi' END)
            OUTPUT deleted.NhanSuId, deleted.HieuLucTu, deleted.HetHan INTO @TcCu
            FROM dbo.CL_CHAMNHANH_THE x JOIN @ds d ON d.NhanSuId = x.NhanSuId WHERE x.TrangThai = 1 AND x.Loai = 'CANHAN';
            SET @SoThuHoi = @@ROWCOUNT;
        END
        IF @iLenh = 'the-cap'
        BEGIN
            INSERT dbo.CL_CHAMNHANH_THE (Loai, NhanSuId, DuAnId, Token, NguoiCap, HieuLucTu, HetHan)
            OUTPUT inserted.Id, inserted.NhanSuId, inserted.HieuLucTu, inserted.HetHan INTO @TcMoi
            SELECT 'CANHAN', d.NhanSuId, @DuAnId, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @u,
                   CASE WHEN @TcCoHan = 1 THEN @TcTu WHEN c.HetHan >= @HomNay THEN c.HieuLucTu END, CASE WHEN @TcCoHan = 1 THEN @TcDen WHEN c.HetHan >= @HomNay THEN c.HetHan END
            FROM @ds d OUTER APPLY (SELECT TOP 1 HieuLucTu, HetHan FROM @TcCu z WHERE z.NhanSuId = d.NhanSuId) c
            WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.NhanSuId = d.NhanSuId AND x.TrangThai = 1 AND x.Loai = 'CANHAN');
            SET @SoCap = @@ROWCOUNT;
            INSERT dbo.CL_CHAMNHANH_THE_HAN_LS (TheId, Loai, DuAnId, NhanSuId, HanhDong, HieuLucTuCu, HetHanCu, HieuLucTu, HetHan, LyDo, Nguoi)
            SELECT m.Id, 'CANHAN', @DuAnId, m.NhanSuId, CASE WHEN c.NhanSuId IS NOT NULL THEN N'CAPLAI' ELSE N'CAPMOI' END, c.HieuLucTu, c.HetHan, m.HieuLucTu, m.HetHan,
                   LEFT(ISNULL(@LyDoTH, CASE WHEN c.NhanSuId IS NOT NULL THEN N'Cấp lại thẻ' ELSE N'Cấp thẻ có hạn' END), 300), @u
            FROM @TcMoi m OUTER APPLY (SELECT TOP 1 NhanSuId, HieuLucTu, HetHan FROM @TcCu z WHERE z.NhanSuId = m.NhanSuId) c
            WHERE c.NhanSuId IS NOT NULL OR @TcCoHan = 1;
            UPDATE x SET DuAnId = @DuAnId FROM dbo.CL_CHAMNHANH_THE x JOIN @ds d ON d.NhanSuId = x.NhanSuId WHERE x.TrangThai = 1 AND x.Loai = 'CANHAN' AND ISNULL(x.DuAnId, '00000000-0000-0000-0000-000000000000') <> @DuAnId;
        END
        COMMIT;
        SELECT (SELECT @SoCap AS SoCap, @SoThuHoi AS SoThuHoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 06/12 THỜI HẠN QR: gia hạn / đặt / bỏ hạn mã điểm (Loai = DIEM) hoặc thẻ riêng (Loai = CANHAN + NhanSuIds); {Xem:1} = lịch sử ---------- */
    IF @iLenh = 'the-han'
    BEGIN
        DECLARE @HnLoai VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Loai'), 'DIEM'));
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Xem')), 0) = 1
        BEGIN
            SET @kq = (
                SELECT TOP 200 CONVERT(VARCHAR(16), l.ThoiGian, 120) AS ThoiGian, l.Loai, l.HanhDong, CAST(l.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen,
                       CONVERT(VARCHAR(10), l.HieuLucTuCu, 23) AS HieuLucTuCu, CONVERT(VARCHAR(10), l.HetHanCu, 23) AS HetHanCu,
                       CONVERT(VARCHAR(10), l.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), l.HetHan, 23) AS HetHan, l.LyDo, dbo.fn_CL_CHAMNHANH_TenNguoi(l.Nguoi) AS Nguoi
                FROM dbo.CL_CHAMNHANH_THE_HAN_LS l LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId
                WHERE l.DuAnId = @DuAnId AND (JSON_VALUE(@j, '$.Loai') IS NULL OR l.Loai = @HnLoai)
                  AND (TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId')) IS NULL OR l.NhanSuId = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId')))
                ORDER BY l.Id DESC FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        DECLARE @HnTu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HieuLucTu')), @HnDen DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HetHan')),
                @HnLyDo NVARCHAR(300) = LEFT(NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N''), 300);
        IF @HnLoai NOT IN ('DIEM', 'CANHAN') THROW 51357, N'Loại mã không hợp lệ.', 1;
        IF @HnLyDo IS NULL THROW 51357, N'Nhập lý do gia hạn / đổi thời hạn.', 1;
        IF @HnDen < @HnTu THROW 51357, N'Ngày hết hạn phải sau ngày bắt đầu hiệu lực.', 1;
        DECLARE @HnDs TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        IF @HnLoai = 'DIEM'
            INSERT @HnDs SELECT Id FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1;
        ELSE
            INSERT @HnDs SELECT x.Id FROM dbo.CL_CHAMNHANH_THE x
            WHERE x.Loai = 'CANHAN' AND x.TrangThai = 1
              AND x.NhanSuId IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.value) FROM OPENJSON(@j, '$.NhanSuIds') o)
              AND x.NhanSuId IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay));
        IF NOT EXISTS (SELECT 1 FROM @HnDs) THROW 51357, N'Không có mã / thẻ đang dùng để đổi thời hạn (tạo mã / thẻ trước).', 1;
        BEGIN TRAN;
        UPDATE x SET HieuLucTu = @HnTu, HetHan = @HnDen
        OUTPUT inserted.Id, inserted.Loai, ISNULL(inserted.DuAnId, @DuAnId), inserted.NhanSuId, N'GIAHAN', deleted.HieuLucTu, deleted.HetHan, inserted.HieuLucTu, inserted.HetHan, @HnLyDo, @u
        INTO dbo.CL_CHAMNHANH_THE_HAN_LS (TheId, Loai, DuAnId, NhanSuId, HanhDong, HieuLucTuCu, HetHanCu, HieuLucTu, HetHan, LyDo, Nguoi)
        FROM dbo.CL_CHAMNHANH_THE x JOIN @HnDs d ON d.Id = x.Id;
        DECLARE @HnSo INT = @@ROWCOUNT;
        COMMIT;
        SELECT (SELECT @HnSo AS SoMa, CONVERT(VARCHAR(10), @HnTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), @HnDen, 23) AS HetHan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- nhật ký chấm (kiểm soát gian lận) ---------- */
    IF @iLenh = 'log'
    BEGIN
        SET @kq = (
            SELECT TOP 300 l.Id, CONVERT(VARCHAR(19), l.ThoiGian, 120) AS ThoiGian, l.CachCham, l.KetQua, l.LyDo, COALESCE(t.HoTen, k.HoTen) AS HoTen, l.NhanSuId, l.Loai, CONVERT(VARCHAR(5), l.GioGhi, 108) AS GioGhi,
                   dbo.fn_CL_CHAMNHANH_TenNguoi(l.NguoiCham) + ISNULL(N' · ' + dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(l.NguoiCham, l.DuAnId, l.ThoiGian), N'') AS NguoiCham, l.LAT AS Lat, l.LON AS Lon, l.DoChinhXacM, l.KhoangCachM, l.NgoaiPhamVi, l.ThietBiLech, l.IP, l.ThietBi,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_ANH a WHERE a.LogId = l.Id) THEN 1 ELSE 0 END AS CoAnh
            FROM dbo.CL_CHAMNHANH_LOG l LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
            WHERE l.DuAnId = @DuAnId AND (l.Ngay = @Ngay OR (l.Ngay IS NULL AND CAST(l.ThoiGian AS DATE) = @Ngay))
            ORDER BY l.Id DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    ;THROW 51319, N'Lệnh không hợp lệ.', 1;
END

GO
