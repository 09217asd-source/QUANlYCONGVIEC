/* =====================================================================================================================
   15/12/2026 — DỰ BÁO CÔNG VIỆC SẮP TỚI (Đợt 1: tầng số liệu thống kê, giải thích được) — chủ dự án dán «MỤC TIÊU NÂNG CẤP: TÍCH HỢP AI DỰ BÁO»
   Thiết kế: DOCUMENTS/CongViec/ThietKe_DuBao_CongViec_AI_15-12.md
   dbo.sp_QCV_DuBao (@iLenh, @iJson, @iNguoi → một chuỗi JSON) qua /ChamCongNhanVien/ChamNhanhApi/dbcv-* (BE tự chọn SP theo tiền tố):
     dbcv-tong  {SoTuan 1–4 (mặc định 4), PhongBanId?} — phạm vi giống «Bảng tải việc» (sp_QCV_ConLai 'nhom': ceo đơn vị / Duyệt-Xoá
                Quản lý chấm công / Xem Lương = toàn công ty; còn lại chính mình + cấp dưới 6 cấp theo TAIKHOAN.NguoiQuanLyId):
                · LichSu   16 tuần đã qua: giờ khai (OT riêng), số việc xong, số việc mới giao, số người khai
                · DuBao    N tuần tới: giờ dự kiến làm (nhịp trung bình có trọng số 8 tuần × ngày làm của tuần, trừ lễ + nghỉ phép đã duyệt),
                           khoảng thấp–cao (± độ lệch chuẩn tuần), năng lực (8 giờ × ngày làm), nhu cầu (giờ còn lại của việc mở đến hạn trong tuần,
                           việc chưa ước giờ dùng trung vị giờ thực tế việc đã xong của chính người đó → cờ «ước»), quá hạn dồn vào tuần 1
                · Nguoi    từng người: nhịp giờ/tuần, năng lực / nhu cầu N tuần, % tải, tỷ lệ xong đúng hạn 180 ngày, hệ số thực tế ÷ dự kiến, độ tin cậy, lý do
                · DuAn     8 dự án nhiều giờ nhất 8 tuần qua: nhịp / tuần + dự báo N tuần
                · RuiRo    tóm tắt số việc theo mức TRE đã quá hạn · DO / VANG / XANH nguy cơ trễ + 60 việc ưu tiên (điểm 0–100, lý do, độ tin cậy)
                · GoiY     gợi ý phân bổ: người quá tải ↔ người còn rảnh cùng phòng ban (chỉ gợi ý, không tự đổi)
     dbcv-uocgio {CongViecId? | MaMau? , NguoiId?} — gợi ý giờ dự kiến từ lịch sử: trung vị / P25 / P75 giờ thực tế việc đã xong cùng mã mẫu chuẩn,
                hệ số riêng của người (thực tế ÷ dự kiến), giờ chuẩn mẫu — kèm n mẫu + độ tin cậy.
   Đa đơn vị (chủ dự án 15/12 «dữ liệu của đơn vị nào thì đơn vị đó thấy»): mọi số chỉ tính trong đơn vị đang chọn
   (dbo.fn_DonViHienHanh() — SESSION_CONTEXT UserId do BE đặt qua KetNoiSql.Tao): người = có quan hệ TAIKHOAN_DONVI còn hiệu lực ở đơn vị đó,
   hoặc đang làm việc của đơn vị đó (phân công chéo); công việc / giờ khai = DUAN_QUANLYCONGVIEC.DonViId của đơn vị đó (kể cả tài khoản «xem tất cả»
   như ceo — muốn xem đơn vị khác thì chuyển đơn vị). Người chỉ xem việc của mình (không cấp dưới) thấy việc của mình ở mọi đơn vị.
   Không có ngữ cảnh đơn vị (chạy tay ngoài phần mềm) → không lọc.
   Nguyên tắc: CHỈ ĐỌC, không đổi công thức nghiệp vụ (giờ chuẩn, định mức, điểm KPI). Mọi số có Lý do + Độ tin cậy.
   Quyền: chức năng SYS_MENU «Công việc · Dự báo khối lượng & rủi ro» (quanlycongviec_dubaocontroller, Xem) — cấp sẵn vai trò nền (mọi người,
   phạm vi tự thu hẹp theo người xem); admin bật / tắt ở Phân quyền. Không có quyền → 52901.
   Đã chạy: DEV 15/12/2026 ✓ (md5 2D4EC6EE, 50 TK có Xem) · PROD 15/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 khớp, 72/72 TK có Xem sau khi chạy lại admin_toanquyen_nhom_13-12.sql); bản 2 lọc theo đơn vị đang chọn DEV + PROD ✓ 15/12 (md5 074A0186)
   PHỤC HỒI: DROP PROCEDURE dbo.sp_QCV_DuBao; DELETE dbo.PHANQUYEN WHERE ControllerName='quanlycongviec_dubaocontroller';
             DELETE dbo.SYS_MENU WHERE ControllerName='quanlycongviec_dubaocontroller';
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DuBao
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u VARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, ''))), @kq NVARCHAR(MAX);
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @TkMe IS NULL THROW 52900, N'Không xác định được tài khoản.', 1;
    IF dbo.fn_HT_LaCeoDonVi(@u) = 0 AND dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlycongviec_dubaocontroller') & 1 = 0
        THROW 52901, N'Bạn chưa được cấp chức năng «Công việc · Dự báo khối lượng & rủi ro».', 1;

    DECLARE @Dv UNIQUEIDENTIFIER = dbo.fn_DonViHienHanh();   -- đơn vị đang chọn; NULL = không lọc
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @DauTuan DATE = DATEADD(DAY, -((DATEPART(WEEKDAY, @HomNay) + @@DATEFIRST - 2) % 7), @HomNay);   -- Thứ Hai tuần này

    /* ======================= dbcv-uocgio ======================= */
    IF @iLenh = 'dbcv-uocgio'
    BEGIN
        DECLARE @cv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.CongViecId') AS UNIQUEIDENTIFIER);
        DECLARE @ma VARCHAR(50) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.MaMau'))), '');
        DECLARE @ng UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.NguoiId') AS UNIQUEIDENTIFIER);
        IF @ma IS NULL AND @cv IS NOT NULL SET @ma = (SELECT Ma FROM dbo.DUAN_CONGVIEC_MAUMA WHERE CongViecId = @cv);
        IF @ng IS NULL AND @cv IS NOT NULL SET @ng = (SELECT NguoiThucHienId FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @cv);
        CREATE TABLE #m (Id UNIQUEIDENTIFIER PRIMARY KEY, Gio FLOAT, DuKien FLOAT, NguoiId UNIQUEIDENTIFIER);
        INSERT #m
        SELECT v.Id, g.Gio, CAST(v.GioCongDuKien AS FLOAT), v.NguoiThucHienId
        FROM dbo.DUAN_QUANLYCONGVIEC v
        JOIN dbo.DUAN_CONGVIEC_MAUMA mm ON mm.CongViecId = v.Id AND mm.Ma = @ma
        CROSS APPLY (SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0) g
        WHERE @ma IS NOT NULL AND ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId = 6 AND v.NgayHoanThanh >= DATEADD(DAY, -365, @HomNay) AND g.Gio > 0
          AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0);
        DECLARE @n INT = (SELECT COUNT(*) FROM #m);
        DECLARE @p25 FLOAT, @p50 FLOAT, @p75 FLOAT;
        IF @n > 0
            SELECT TOP 1 @p25 = PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY Gio) OVER (), @p50 = PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY Gio) OVER (),
                         @p75 = PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY Gio) OVER () FROM #m;
        -- hệ số riêng của người: trung vị (thực tế ÷ dự kiến) việc lá đã xong 180 ngày
        DECLARE @hs FLOAT, @nhs INT;
        ;WITH r AS (SELECT g.Gio / CAST(v.GioCongDuKien AS FLOAT) Tl
                    FROM dbo.DUAN_QUANLYCONGVIEC v
                    CROSS APPLY (SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0) g
                    WHERE @ng IS NOT NULL AND v.NguoiThucHienId = @ng AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv) AND ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId = 6 AND v.GioCongDuKien > 0 AND g.Gio > 0
                      AND v.NgayHoanThanh >= DATEADD(DAY, -180, @HomNay))
        SELECT @nhs = COUNT(*) FROM r;
        IF @nhs >= 3
        BEGIN
            WITH r AS (SELECT g.Gio / CAST(v.GioCongDuKien AS FLOAT) Tl
                        FROM dbo.DUAN_QUANLYCONGVIEC v
                        CROSS APPLY (SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0) g
                        WHERE v.NguoiThucHienId = @ng AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv) AND ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId = 6 AND v.GioCongDuKien > 0 AND g.Gio > 0
                          AND v.NgayHoanThanh >= DATEADD(DAY, -180, @HomNay))
            SELECT TOP 1 @hs = PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY Tl) OVER () FROM r;
        END
        DECLARE @gc FLOAT = (SELECT TOP 1 CAST(GioChuan AS FLOAT) FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @ma);
        SELECT @kq = (SELECT MaMau = @ma, GioChuan = @gc, SoMau = @n, P25 = ROUND(@p25, 1), TrungVi = ROUND(@p50, 1), P75 = ROUND(@p75, 1),
                             HeSoNguoi = ROUND(@hs, 2), SoMauNguoi = @nhs,
                             GoiY = ROUND(COALESCE(@p50, @gc) * CASE WHEN @hs BETWEEN 0.5 AND 2 THEN @hs ELSE 1 END, 1),
                             DoTinCay = CASE WHEN @n >= 10 THEN 'CAO' WHEN @n >= 3 THEN 'VUA' ELSE 'THAP' END,
                             LyDo = CONCAT(CASE WHEN @n > 0 THEN CONCAT(N'Trung vị ', FORMAT(@p50, '0.#'), N' giờ của ', @n, N' việc cùng mẫu đã xong 12 tháng qua')
                                                WHEN @gc IS NOT NULL THEN CONCAT(N'Chưa có việc cùng mẫu đã xong — dùng giờ chuẩn mẫu ', FORMAT(@gc, '0.#'), N' giờ')
                                                ELSE N'Chưa đủ dữ liệu cùng mẫu' END,
                                           CASE WHEN @hs IS NOT NULL THEN CONCAT(N'; người này thường làm bằng ', FORMAT(@hs * 100, '0'), N'% giờ dự kiến (', @nhs, N' việc)') END)
                      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    IF @iLenh <> 'dbcv-tong' THROW 52902, N'Lệnh dự báo không hợp lệ.', 1;

    DECLARE @SoTuan INT = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.SoTuan') AS INT), 4);
    IF @SoTuan < 1 SET @SoTuan = 1; IF @SoTuan > 4 SET @SoTuan = 4;
    DECLARE @PbLoc UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.PhongBanId') AS UNIQUEIDENTIFIER);

    /* ---------- phạm vi (giống sp_QCV_ConLai 'nhom') ---------- */
    DECLARE @ToanCty BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                     OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;
    CREATE TABLE #pv (Id UNIQUEIDENTIFIER PRIMARY KEY, UserName VARCHAR(256), Ten NVARCHAR(300), PhongBanId UNIQUEIDENTIFIER);
    IF @ToanCty = 1
        INSERT #pv SELECT Id, UserName, Ten, PhongBanId FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1;
    ELSE
    BEGIN
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT #pv SELECT t.Id, t.UserName, t.Ten, t.PhongBanId FROM dbo.TAIKHOAN t
        WHERE ISNULL(t.IsActived, 1) = 1 AND (t.Id = @TkMe OR t.Id IN (SELECT Id FROM cap)) OPTION (MAXRECURSION 10);
    END
    -- chỉ xem việc của chính mình → thấy mọi việc của mình ở mọi đơn vị; còn lại: người thuộc đơn vị hoặc đang làm việc của đơn vị (phân công chéo)
    IF @ToanCty = 0 AND (SELECT COUNT(*) FROM #pv) <= 1 SET @Dv = NULL;
    IF @Dv IS NOT NULL
        DELETE p FROM #pv p
        WHERE NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = p.Id AND m.DonViId = @Dv AND m.IsActived = 1)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.NguoiThucHienId = p.Id AND v.DonViId = @Dv AND ISNULL(v.IsDeleted, 0) = 0
                          AND (ISNULL(v.TrangThaiId, 0) <> 6 OR v.NgayHoanThanh >= DATEADD(DAY, -180, @HomNay)));
    IF @PbLoc IS NOT NULL DELETE #pv WHERE ISNULL(PhongBanId, '00000000-0000-0000-0000-000000000000') <> @PbLoc;
    DECLARE @PhamVi VARCHAR(10) = CASE WHEN @ToanCty = 1 THEN 'TOANCTY' WHEN (SELECT COUNT(*) FROM #pv) > 1 THEN 'CAPDUOI' ELSE 'CANHAN' END;

    /* ---------- lịch tuần: 16 tuần qua + N tuần tới, ngày làm (T2–T6 trừ lễ) ---------- */
    CREATE TABLE #tu (K INT PRIMARY KEY, Tu DATE, Den DATE, NgayLam INT);
    ;WITH k AS (SELECT TOP (16 + @SoTuan) ROW_NUMBER() OVER (ORDER BY (SELECT 0)) - 17 AS K FROM sys.all_objects)
    INSERT #tu SELECT K, DATEADD(WEEK, K, @DauTuan), DATEADD(DAY, 6, DATEADD(WEEK, K, @DauTuan)), 0 FROM k;   -- K = -16..-1 đã qua, 0 = tuần này, 1.. tới
    CREATE TABLE #ngay (Ngay DATE PRIMARY KEY, K INT);
    INSERT #ngay SELECT d.Ngay, t.K FROM #tu t
    CROSS APPLY (SELECT TOP 7 DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 0)) - 1, t.Tu) Ngay FROM sys.all_objects) d
    WHERE (DATEPART(WEEKDAY, d.Ngay) + @@DATEFIRST - 2) % 7 < 5
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = d.Ngay AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1);
    UPDATE t SET NgayLam = (SELECT COUNT(*) FROM #ngay n WHERE n.K = t.K) FROM #tu t;
    -- tuần này: chỉ tính ngày làm còn lại từ hôm nay (dự báo phần còn lại của tuần)
    DECLARE @NgayConTuanNay INT = (SELECT COUNT(*) FROM #ngay WHERE K = 0 AND Ngay >= @HomNay);

    /* ---------- giờ khai lịch sử theo người × tuần ---------- */
    CREATE TABLE #gk (NguoiId UNIQUEIDENTIFIER, K INT, Gio FLOAT, GioOT FLOAT, PRIMARY KEY (NguoiId, K));
    INSERT #gk
    SELECT p.Id, t.K, SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)), SUM(CASE WHEN c.IsOT = 1 THEN CAST(ISNULL(c.SoGioCong, 0) AS FLOAT) ELSE 0 END)
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
    JOIN #pv p ON p.UserName = c.NguoiTao
    JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv)
    JOIN #tu t ON c.NgayHoanThanh >= t.Tu AND c.NgayHoanThanh < DATEADD(DAY, 1, t.Den) AND t.K < 0
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayHoanThanh >= DATEADD(WEEK, -16, @DauTuan) AND c.NgayHoanThanh < @DauTuan
    GROUP BY p.Id, t.K;

    /* nghỉ phép đã duyệt theo người × tuần tới (giờ) */
    CREATE TABLE #np (NguoiId UNIQUEIDENTIFIER, K INT, Gio FLOAT, PRIMARY KEY (NguoiId, K));
    INSERT #np
    SELECT z.UserId, z.K, SUM(z.Gio) FROM (
        SELECT np.UserId, n.K, n.Ngay,
               MAX(CASE WHEN CAST(np.TuNgay AS DATE) = CAST(np.DenNgay AS DATE) AND ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) BETWEEN 0.01 AND 7.99
                        THEN ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) ELSE 8 END) Gio
        FROM dbo.NS_NGHIPHEP np JOIN #ngay n ON n.K >= 0 AND n.Ngay >= @HomNay AND n.Ngay >= CAST(np.TuNgay AS DATE) AND n.Ngay <= CAST(np.DenNgay AS DATE)
        WHERE ISNULL(np.IsDeleted, 0) = 0 AND np.TrangThaiDuyetId = 2 AND np.UserId IN (SELECT Id FROM #pv)
        GROUP BY np.UserId, n.K, n.Ngay) z
    GROUP BY z.UserId, z.K;

    /* ---------- người: nhịp giờ / ngày làm (trọng số 8 tuần gần nhất: 8..1), độ lệch, đúng hạn, hệ số ---------- */
    CREATE TABLE #ng (Id UNIQUEIDENTIFIER PRIMARY KEY, SoTuanCo INT, NhipNgay FLOAT, LechTuan FLOAT, TbTuan FLOAT,
                      XongDung INT, XongTong INT, HeSo FLOAT, SoHeSo INT, TrungViViec FLOAT,
                      NangLuc FLOAT, NhuCau FLOAT, NhuCauUoc FLOAT, QuaHanGio FLOAT, SoQuaHan INT, TaiPt FLOAT);
    INSERT #ng (Id, SoTuanCo, NhipNgay, LechTuan, TbTuan)
    SELECT p.Id,
           (SELECT COUNT(*) FROM #gk g WHERE g.NguoiId = p.Id AND g.K BETWEEN -9 AND -2 AND g.Gio > 0),
           (SELECT SUM(ISNULL(g.Gio, 0) * (10 + t.K)) / NULLIF(SUM(CASE WHEN t.NgayLam > 0 THEN t.NgayLam * (10 + t.K) END), 0)
            FROM #tu t LEFT JOIN #gk g ON g.K = t.K AND g.NguoiId = p.Id WHERE t.K BETWEEN -9 AND -2),
           (SELECT STDEVP(ISNULL(g.Gio, 0)) FROM #tu t LEFT JOIN #gk g ON g.K = t.K AND g.NguoiId = p.Id WHERE t.K BETWEEN -9 AND -2),
           (SELECT AVG(ISNULL(g.Gio, 0)) FROM #tu t LEFT JOIN #gk g ON g.K = t.K AND g.NguoiId = p.Id WHERE t.K BETWEEN -9 AND -2)
    FROM #pv p;

    -- việc lá đã xong 180 ngày: đúng hạn + hệ số thực tế ÷ dự kiến + trung vị giờ / việc
    CREATE TABLE #xong (Id UNIQUEIDENTIFIER PRIMARY KEY, NguoiId UNIQUEIDENTIFIER, Dung BIT, Gio FLOAT, DuKien FLOAT);
    INSERT #xong
    SELECT v.Id, v.NguoiThucHienId, CASE WHEN CAST(v.NgayHoanThanh AS DATE) <= CAST(v.DuKienDenNgay AS DATE) THEN 1 ELSE 0 END, g.Gio, CAST(v.GioCongDuKien AS FLOAT)
    FROM dbo.DUAN_QUANLYCONGVIEC v
    JOIN #pv p ON p.Id = v.NguoiThucHienId
    OUTER APPLY (SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0) g
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId = 6 AND v.NgayHoanThanh >= DATEADD(DAY, -180, @HomNay) AND v.DuKienDenNgay IS NOT NULL
      AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0);
    UPDATE n SET XongDung = x.Dung, XongTong = x.Tong, SoHeSo = x.SoHs FROM #ng n
    JOIN (SELECT NguoiId, SUM(CAST(Dung AS INT)) Dung, COUNT(*) Tong, SUM(CASE WHEN DuKien > 0 AND Gio > 0 THEN 1 ELSE 0 END) SoHs FROM #xong GROUP BY NguoiId) x ON x.NguoiId = n.Id;
    UPDATE n SET HeSo = h.Hs FROM #ng n
    JOIN (SELECT DISTINCT NguoiId, PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY Gio / DuKien) OVER (PARTITION BY NguoiId) Hs FROM #xong WHERE DuKien > 0 AND Gio > 0) h ON h.NguoiId = n.Id
    WHERE n.SoHeSo >= 3;
    UPDATE n SET TrungViViec = h.Tv FROM #ng n
    JOIN (SELECT DISTINCT NguoiId, PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY Gio) OVER (PARTITION BY NguoiId) Tv FROM #xong WHERE Gio > 0) h ON h.NguoiId = n.Id;

    /* ---------- việc mở (lá) + giờ còn lại + tuần đến hạn ---------- */
    CREATE TABLE #v (Id UNIQUEIDENTIFIER PRIMARY KEY, NguoiId UNIQUEIDENTIFIER, Ten NVARCHAR(500), DuAnId UNIQUEIDENTIFIER, TrangThaiId INT,
                     TuNgay DATE, DenNgay DATE, GioDuKien FLOAT, TienDo FLOAT, GioDaKhai FLOAT, LanGhiCuoi DATE, LanCuoi DATE,
                     GioCon FLOAT, LaUoc BIT, K INT, PhanLam FLOAT, PhanTg FLOAT, Ton BIT,
                     Diem INT, Muc VARCHAR(5), LyDo NVARCHAR(1000), TinCay VARCHAR(5));
    INSERT #v (Id, NguoiId, Ten, DuAnId, TrangThaiId, TuNgay, DenNgay, GioDuKien, TienDo, LanCuoi)
    SELECT v.Id, v.NguoiThucHienId, LEFT(v.TenCongViec, 500), v.DuAnId, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
           CAST(v.GioCongDuKien AS FLOAT), CAST(v.TienDo AS FLOAT), CAST(ISNULL(v.NgaySua, v.NgayTao) AS DATE)
    FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #pv p ON p.Id = v.NguoiThucHienId
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6 AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0);
    ;WITH g AS (SELECT c.CongViecId, SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio, MAX(CAST(c.NgayHoanThanh AS DATE)) Lc
                FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #v ON #v.Id = c.CongViecId WHERE ISNULL(c.IsDeleted, 0) = 0 GROUP BY c.CongViecId)
    UPDATE v SET GioDaKhai = g.Gio, LanGhiCuoi = g.Lc FROM #v v JOIN g ON g.CongViecId = v.Id;
    UPDATE #v SET LanCuoi = CASE WHEN LanGhiCuoi > LanCuoi THEN LanGhiCuoi ELSE LanCuoi END;
    -- «tồn»: quá hạn và không động > 30 ngày (cùng quy tắc «Bảng tải việc») → để riêng (dọn ở «Việc của tôi còn»), không tính tải / rủi ro
    UPDATE #v SET Ton = CASE WHEN (DenNgay < @HomNay OR DenNgay IS NULL) AND LanCuoi < DATEADD(DAY, -30, @HomNay) THEN 1 ELSE 0 END;
    UPDATE v SET
        GioCon = CASE WHEN v.GioDuKien > 0 THEN CASE WHEN v.GioDuKien > ISNULL(v.GioDaKhai, 0) THEN v.GioDuKien - ISNULL(v.GioDaKhai, 0) ELSE 0 END
                      ELSE CASE WHEN n.TrungViViec > ISNULL(v.GioDaKhai, 0) THEN n.TrungViViec - ISNULL(v.GioDaKhai, 0) ELSE 0 END END,
        LaUoc = CASE WHEN ISNULL(v.GioDuKien, 0) > 0 THEN 0 ELSE 1 END,
        K = CASE WHEN v.DenNgay IS NULL THEN NULL WHEN v.DenNgay < @HomNay THEN 0 ELSE (SELECT t.K FROM #tu t WHERE t.K >= 0 AND v.DenNgay BETWEEN t.Tu AND t.Den) END,   -- quá hạn → tuần này; không hạn / ngoài khung → NULL (đếm riêng)
        PhanLam = CASE WHEN v.GioDuKien > 0 THEN ISNULL(v.GioDaKhai, 0) / v.GioDuKien WHEN v.TienDo IS NOT NULL THEN CASE WHEN v.TienDo > 1 THEN v.TienDo / 100 ELSE v.TienDo END END,
        PhanTg = CASE WHEN v.TuNgay IS NOT NULL AND v.DenNgay >= v.TuNgay THEN CAST(DATEDIFF(DAY, v.TuNgay, @HomNay) + 1 AS FLOAT) / (DATEDIFF(DAY, v.TuNgay, v.DenNgay) + 1) END
    FROM #v v LEFT JOIN #ng n ON n.Id = v.NguoiId;

    /* ---------- năng lực + nhu cầu từng người (N tuần) ---------- */
    UPDATE n SET
        NangLuc = (SELECT SUM(8.0 * CASE WHEN t.K = 0 THEN @NgayConTuanNay ELSE t.NgayLam END) FROM #tu t WHERE t.K BETWEEN 0 AND @SoTuan - 1)
                  - ISNULL((SELECT SUM(Gio) FROM #np WHERE NguoiId = n.Id AND K BETWEEN 0 AND @SoTuan - 1), 0),
        NhuCau = ISNULL((SELECT SUM(GioCon) FROM #v WHERE NguoiId = n.Id AND Ton = 0 AND K BETWEEN 0 AND @SoTuan - 1), 0),
        NhuCauUoc = ISNULL((SELECT SUM(GioCon) FROM #v WHERE NguoiId = n.Id AND Ton = 0 AND LaUoc = 1 AND K BETWEEN 0 AND @SoTuan - 1), 0),
        QuaHanGio = ISNULL((SELECT SUM(GioCon) FROM #v WHERE NguoiId = n.Id AND Ton = 0 AND DenNgay < @HomNay), 0),
        SoQuaHan = (SELECT COUNT(*) FROM #v WHERE NguoiId = n.Id AND Ton = 0 AND DenNgay < @HomNay)
    FROM #ng n;
    UPDATE #ng SET TaiPt = CASE WHEN NangLuc > 0 THEN 100.0 * NhuCau / NangLuc END;

    /* ---------- điểm rủi ro trễ hạn (0–100) — quy tắc cộng điểm, mỗi điểm một lý do ---------- */
    UPDATE v SET
        Diem = CASE WHEN x.S > 100 THEN 100 ELSE x.S END,
        LyDo = x.L,
        TinCay = CASE WHEN v.GioDuKien > 0 AND v.GioDaKhai > 0 THEN 'CAO' WHEN v.GioDuKien > 0 OR v.TienDo IS NOT NULL OR v.GioDaKhai > 0 THEN 'VUA' ELSE 'THAP' END
    FROM #v v LEFT JOIN #ng n ON n.Id = v.NguoiId
    CROSS APPLY (SELECT
        a1 = CASE WHEN v.DenNgay < @HomNay THEN 40 + CASE WHEN DATEDIFF(DAY, v.DenNgay, @HomNay) / 3 > 20 THEN 20 ELSE DATEDIFF(DAY, v.DenNgay, @HomNay) / 3 END ELSE 0 END,
        a2 = CASE WHEN v.DenNgay >= @HomNay AND v.PhanLam IS NOT NULL AND v.PhanTg > v.PhanLam THEN CAST(CASE WHEN (v.PhanTg - v.PhanLam) * 60 > 30 THEN 30 ELSE (v.PhanTg - v.PhanLam) * 60 END AS INT) ELSE 0 END,
        a3 = CASE WHEN v.DenNgay >= @HomNay AND DATEDIFF(DAY, @HomNay, v.DenNgay) <= 7 AND (v.LanGhiCuoi IS NULL OR v.LanGhiCuoi < DATEADD(DAY, -7, @HomNay)) THEN 15 ELSE 0 END,
        a4 = CASE WHEN n.TaiPt > 120 THEN 10 ELSE 0 END,
        a5 = CASE WHEN n.XongTong >= 5 AND n.XongDung * 1.0 / n.XongTong < 0.5 THEN CAST(10 * (1 - n.XongDung * 1.0 / n.XongTong) AS INT) ELSE 0 END,
        a6 = CASE WHEN v.DenNgay IS NULL THEN 10 ELSE 0 END) a
    CROSS APPLY (SELECT S = a.a1 + a.a2 + a.a3 + a.a4 + a.a5 + a.a6,
        L = CONCAT_WS(N'; ',
              CASE WHEN a.a1 > 0 THEN CONCAT(N'Đã quá hạn ', DATEDIFF(DAY, v.DenNgay, @HomNay), N' ngày') END,
              CASE WHEN a.a2 > 0 THEN CONCAT(N'Đã qua ', FORMAT(v.PhanTg * 100, '0'), N'% thời gian nhưng mới làm ', FORMAT(v.PhanLam * 100, '0'), N'%') END,
              CASE WHEN a.a3 > 0 THEN N'Còn ≤ 7 ngày mà 7 ngày qua chưa ghi giờ' END,
              CASE WHEN a.a4 > 0 THEN CONCAT(N'Người thực hiện đang tải ', FORMAT(n.TaiPt, '0'), N'% năng lực') END,
              CASE WHEN a.a5 > 0 THEN CONCAT(N'Tỷ lệ xong đúng hạn 6 tháng của người thực hiện ', FORMAT(n.XongDung * 100.0 / n.XongTong, '0'), N'%') END,
              CASE WHEN a.a6 > 0 THEN N'Chưa có hạn hoàn thành' END)) x
    WHERE v.Ton = 0 AND v.TrangThaiId NOT IN (4, 5);
    -- đã quá hạn = «TRE» (đã trễ, cần xử lý ngay); chưa đến hạn: điểm ≥ 70 đỏ, ≥ 40 vàng (nguy cơ trễ)
    UPDATE #v SET Muc = CASE WHEN DenNgay < @HomNay THEN 'TRE' WHEN Diem >= 70 THEN 'DO' WHEN Diem >= 40 THEN 'VANG' ELSE 'XANH' END WHERE Diem IS NOT NULL;

    /* ---------- người × tuần hiển thị: ngày làm + giờ nghỉ phép (tuần 1 gộp phần còn lại tuần này) ---------- */
    CREATE TABLE #nt (NguoiId UNIQUEIDENTIFIER, K INT, Nhip FLOAT, NgLam FLOAT, Nghi FLOAT, PRIMARY KEY (NguoiId, K));
    INSERT #nt
    SELECT n.Id, t.K, ISNULL(n.NhipNgay, 0), CASE WHEN t.K = 0 THEN @NgayConTuanNay ELSE t.NgayLam END,
           ISNULL((SELECT SUM(np.Gio) FROM #np np WHERE np.NguoiId = n.Id AND np.K = t.K), 0)
    FROM #ng n CROSS JOIN #tu t WHERE (n.NhipNgay > 0 OR n.NhuCau > 0) AND t.K BETWEEN 0 AND @SoTuan - 1;

    /* ---------- tổng hợp ---------- */
    DECLARE @NhipTong FLOAT = (SELECT SUM(ISNULL(NhipNgay, 0)) FROM #ng);
    DECLARE @LechTong FLOAT = (SELECT STDEVP(s) FROM (SELECT SUM(ISNULL(g.Gio, 0)) s FROM #tu t LEFT JOIN #gk g ON g.K = t.K WHERE t.K BETWEEN -9 AND -2 GROUP BY t.K) z);
    DECLARE @TbTong FLOAT = (SELECT AVG(s) FROM (SELECT SUM(ISNULL(g.Gio, 0)) s FROM #tu t LEFT JOIN #gk g ON g.K = t.K WHERE t.K BETWEEN -9 AND -2 GROUP BY t.K) z);
    DECLARE @DaoDong FLOAT = CASE WHEN @TbTong > 0 THEN @LechTong / @TbTong END;
    DECLARE @TinCayTong VARCHAR(5) = CASE WHEN @DaoDong IS NULL OR (SELECT COUNT(*) FROM #gk WHERE K BETWEEN -9 AND -2) < 8 THEN 'THAP' WHEN @DaoDong < 0.15 THEN 'CAO' WHEN @DaoDong < 0.30 THEN 'VUA' ELSE 'THAP' END;

    SELECT @kq = (SELECT
        PhamVi = @PhamVi, DonVi = (SELECT TenGoi FROM dbo.DM_DONVI WHERE Id = @Dv), HomNay = @HomNay, SoTuan = @SoTuan, SoNguoi = (SELECT COUNT(*) FROM #pv),
        TinCay = @TinCayTong,
        GiaiThich = CONCAT(N'Dự báo = nhịp giờ khai trung bình có trọng số 8 tuần trước tuần vừa qua (tuần gần nặng hơn; tuần vừa qua chưa dùng vì giờ thường còn khai bổ sung) × số ngày làm của tuần (trừ lễ, nghỉ phép đã duyệt). ',
                           N'Khoảng thấp–cao = ± độ lệch chuẩn giờ khai theo tuần', CASE WHEN @DaoDong IS NOT NULL THEN CONCAT(N' (dao động ', FORMAT(@DaoDong * 100, '0'), N'%)') END,
                           N'. Nhu cầu = giờ dự kiến còn lại của việc đến hạn; việc chưa ước giờ dùng trung vị giờ thực tế việc đã xong của chính người đó.'),
        LichSu = (SELECT Tuan = t.Tu, NgayLam = t.NgayLam, Gio = ROUND(ISNULL(SUM(g.Gio), 0), 1), GioOT = ROUND(ISNULL(SUM(g.GioOT), 0), 1),
                         SoNguoiKhai = COUNT(DISTINCT CASE WHEN g.Gio > 0 THEN g.NguoiId END),
                         Xong = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #pv p ON p.Id = v.NguoiThucHienId
                                 WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TrangThaiId = 6 AND v.NgayHoanThanh >= t.Tu AND v.NgayHoanThanh < DATEADD(DAY, 1, t.Den) AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv)),
                         Moi = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #pv p ON p.Id = v.NguoiThucHienId
                                WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.NgayTao >= t.Tu AND v.NgayTao < DATEADD(DAY, 1, t.Den) AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv))
                  FROM #tu t LEFT JOIN #gk g ON g.K = t.K WHERE t.K < 0 GROUP BY t.K, t.Tu, t.Den, t.NgayLam ORDER BY t.K FOR JSON PATH, INCLUDE_NULL_VALUES),
        DuBao = (SELECT Tuan = t.Tu, LaTuanNay = CAST(CASE WHEN t.K = 0 THEN 1 ELSE 0 END AS BIT), NgayLam = CASE WHEN t.K = 0 THEN @NgayConTuanNay ELSE t.NgayLam END,
                        Gio = ROUND(z.Gio, 1),
                        Thap = ROUND(CASE WHEN z.Gio - ISNULL(@LechTong, 0) < 0 THEN 0 ELSE z.Gio - ISNULL(@LechTong, 0) END, 1),
                        Cao = ROUND(z.Gio + ISNULL(@LechTong, 0), 1),
                        NangLuc = ROUND(z.NL, 1),
                        NhuCau = ROUND(ISNULL((SELECT SUM(GioCon) FROM #v WHERE Ton = 0 AND K = t.K), 0), 1),
                        NhuCauQuaHan = ROUND(ISNULL((SELECT SUM(GioCon) FROM #v WHERE Ton = 0 AND K = t.K AND DenNgay < @HomNay), 0), 1),
                        NhuCauUoc = ROUND(ISNULL((SELECT SUM(GioCon) FROM #v WHERE Ton = 0 AND K = t.K AND LaUoc = 1 AND NOT DenNgay < @HomNay), 0), 1),
                        SoViecDenHan = (SELECT COUNT(*) FROM #v WHERE Ton = 0 AND K = t.K AND DenNgay >= @HomNay)
                 FROM #tu t
                 CROSS APPLY (SELECT Gio = SUM(nt.Nhip * (nt.NgLam - nt.Nghi / 8.0)), NL = SUM(8.0 * nt.NgLam - nt.Nghi)
                              FROM #nt nt WHERE nt.K = t.K) z
                 WHERE t.K BETWEEN 0 AND @SoTuan - 1 ORDER BY t.K FOR JSON PATH, INCLUDE_NULL_VALUES),
        Nguoi = (SELECT p.UserName, HoTen = p.Ten, PhongBan = pb.TenGoi,
                        NhipTuan = ROUND(ISNULL(n.NhipNgay, 0) * 5, 1), TbTuan = ROUND(n.TbTuan, 1), SoTuanCo = n.SoTuanCo,
                        NangLuc = ROUND(n.NangLuc, 1), NhuCau = ROUND(n.NhuCau, 1), NhuCauUoc = ROUND(n.NhuCauUoc, 1),
                        QuaHanGio = ROUND(n.QuaHanGio, 1), SoQuaHan = n.SoQuaHan, TaiPt = ROUND(n.TaiPt, 0),
                        Muc = CASE WHEN ISNULL(n.SoTuanCo, 0) = 0 THEN 'KHONGKHAI' WHEN n.TaiPt > 120 THEN 'QUATAI' WHEN n.TaiPt >= 80 THEN 'DAY' WHEN n.TaiPt < 40 AND n.SoQuaHan = 0 THEN 'RANH' ELSE 'VUA' END,
                        DungHanPt = CASE WHEN n.XongTong > 0 THEN ROUND(100.0 * n.XongDung / n.XongTong, 0) END, XongTong = n.XongTong,
                        HeSo = ROUND(n.HeSo, 2),
                        RuiRoDo = (SELECT COUNT(*) FROM #v WHERE NguoiId = n.Id AND Muc = 'DO'), Tre = (SELECT COUNT(*) FROM #v WHERE NguoiId = n.Id AND Muc = 'TRE'),
                        TinCay = CASE WHEN n.SoTuanCo >= 6 AND n.LechTuan <= ISNULL(n.TbTuan, 0) * 0.3 THEN 'CAO' WHEN n.SoTuanCo >= 3 THEN 'VUA' ELSE 'THAP' END,
                        LyDo = CONCAT_WS(N'; ',
                                CASE WHEN ISNULL(n.SoTuanCo, 0) = 0 THEN N'8 tuần qua không khai giờ — kiểm tra việc còn giao cho người này' END,
                                CONCAT(N'Nhịp ', FORMAT(ISNULL(n.NhipNgay, 0) * 5, '0.#'), N' giờ/tuần (', n.SoTuanCo, N'/8 tuần có khai)'),
                                CASE WHEN n.NhuCauUoc > 0 THEN CONCAT(FORMAT(n.NhuCauUoc, '0.#'), N' giờ nhu cầu là ước (việc chưa có giờ dự kiến)') END,
                                CASE WHEN n.SoQuaHan > 0 THEN CONCAT(n.SoQuaHan, N' việc quá hạn còn ', FORMAT(n.QuaHanGio, '0.#'), N' giờ') END,
                                CASE WHEN n.HeSo IS NOT NULL AND (n.HeSo > 1.2 OR n.HeSo < 0.8) THEN CONCAT(N'Thường làm bằng ', FORMAT(n.HeSo * 100, '0'), N'% giờ dự kiến') END)
                 FROM #ng n JOIN #pv p ON p.Id = n.Id LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = p.PhongBanId
                 WHERE n.SoTuanCo > 0 OR n.NhuCau > 0 OR EXISTS (SELECT 1 FROM #v WHERE NguoiId = n.Id AND Ton = 0)
                 ORDER BY n.TaiPt DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
        DuAn = (SELECT TOP 8 DuAn = ISNULL(d.MaDuAn, N'(Không dự án)'), TenDuAn = d.TenDuAn,
                       Gio8Tuan = ROUND(x.Gio, 1), NhipTuan = ROUND(x.Gio / 8, 1),
                       DuBao = ROUND(x.Gio / 8 * @SoTuan, 1),
                       NhuCau = ROUND(ISNULL((SELECT SUM(GioCon) FROM #v WHERE Ton = 0 AND ISNULL(DuAnId, '00000000-0000-0000-0000-000000000000') = x.DuAnId AND K BETWEEN 0 AND @SoTuan - 1), 0), 1),
                       Tre = (SELECT COUNT(*) FROM #v WHERE Muc = 'TRE' AND ISNULL(DuAnId, '00000000-0000-0000-0000-000000000000') = x.DuAnId),
                       RuiRoDo = (SELECT COUNT(*) FROM #v WHERE Muc = 'DO' AND ISNULL(DuAnId, '00000000-0000-0000-0000-000000000000') = x.DuAnId)
                FROM (SELECT DuAnId = ISNULL(v.DuAnId, '00000000-0000-0000-0000-000000000000'), Gio = SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT))
                      FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #pv p ON p.UserName = c.NguoiTao
                      JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId
                      WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayHoanThanh >= DATEADD(WEEK, -8, @DauTuan) AND c.NgayHoanThanh < @DauTuan
                        AND (@Dv IS NULL OR ISNULL(v.DonViId, @Dv) = @Dv)
                      GROUP BY ISNULL(v.DuAnId, '00000000-0000-0000-0000-000000000000')) x
                LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
                ORDER BY x.Gio DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
        RuiRo = JSON_QUERY((SELECT Tre = SUM(CASE WHEN Muc = 'TRE' THEN 1 ELSE 0 END), Do = SUM(CASE WHEN Muc = 'DO' THEN 1 ELSE 0 END), Vang = SUM(CASE WHEN Muc = 'VANG' THEN 1 ELSE 0 END),
                        Xanh = SUM(CASE WHEN Muc = 'XANH' THEN 1 ELSE 0 END), ChoDuyet = SUM(CASE WHEN TrangThaiId IN (4, 5) AND Ton = 0 THEN 1 ELSE 0 END),
                        Ton = SUM(CAST(Ton AS INT)),
                        KhongHan = SUM(CASE WHEN Ton = 0 AND DenNgay IS NULL THEN 1 ELSE 0 END),
                        KhongHanGio = ROUND(SUM(CASE WHEN Ton = 0 AND DenNgay IS NULL THEN GioCon ELSE 0 END), 1),
                        Viec = (SELECT CongViecId = CAST(z.Id AS VARCHAR(36)), z.Ten, NguoiThucHien = p.Ten, DuAn = d.MaDuAn, HanHT = z.DenNgay,
                                       z.Diem, z.Muc, z.LyDo, z.TinCay, GioCon = ROUND(z.GioCon, 1), z.LaUoc
                                FROM (SELECT v.*, Hang = ROW_NUMBER() OVER (PARTITION BY v.Muc ORDER BY v.Diem DESC, v.DenNgay) FROM #v v WHERE v.Muc IN ('TRE', 'DO', 'VANG')) z   -- mỗi mức tối đa 60
                                JOIN #pv p ON p.Id = z.NguoiId LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = z.DuAnId
                                WHERE z.Hang <= 60 ORDER BY CASE z.Muc WHEN 'DO' THEN 0 WHEN 'VANG' THEN 1 ELSE 2 END, z.Diem DESC, z.DenNgay FOR JSON PATH, INCLUDE_NULL_VALUES)
                 FROM #v FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        GoiY = (SELECT TOP 10 Tu = a.UserNameA, TuTen = a.TenA, Sang = b.UserName, SangTen = b.Ten, PhongBan = a.PB,
                       GioCoTheChuyen = ROUND(CASE WHEN a.Du < b.Ranh THEN a.Du ELSE b.Ranh END, 1),
                       LyDo = CONCAT(a.TenA, N' tải ', FORMAT(a.TaiPt, '0'), N'% — ', b.Ten, N' tải ', FORMAT(b.TaiPt, '0'), N'% cùng phòng ', a.PB)
                FROM (SELECT UserNameA = p.UserName, TenA = p.Ten, p.PhongBanId, PB = pb.TenGoi, n.TaiPt, Du = n.NhuCau - n.NangLuc
                      FROM #ng n JOIN #pv p ON p.Id = n.Id LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = p.PhongBanId WHERE n.TaiPt > 120 AND n.SoTuanCo > 0) a
                CROSS APPLY (SELECT TOP 1 p2.UserName, p2.Ten, n2.TaiPt, Ranh = n2.NangLuc * 0.8 - n2.NhuCau
                             FROM #ng n2 JOIN #pv p2 ON p2.Id = n2.Id
                             WHERE p2.PhongBanId = a.PhongBanId AND n2.TaiPt < 50 AND n2.SoQuaHan = 0 AND n2.SoTuanCo >= 3
                             ORDER BY n2.TaiPt) b
                ORDER BY a.TaiPt DESC FOR JSON PATH, INCLUDE_NULL_VALUES)
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
    SELECT @kq;
END
GO

/* ---------- chức năng SYS_MENU (admin bật / tắt) + cấp sẵn vai trò nền ---------- */
DECLARE @Ma VARCHAR(200) = 'quanlycongviec_dubaocontroller';
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma)
BEGIN
    DECLARE @NhomQlcv UNIQUEIDENTIFIER = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'quanlycongviec_tongquancontroller' OR ControllerName = 'quanlycongvieccontroller' ORDER BY CASE WHEN ControllerName = 'quanlycongvieccontroller' THEN 0 ELSE 1 END);
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES (@Ma, 'quanlycongviec', 'dubao', N'Dự báo khối lượng & rủi ro', @NhomQlcv, 95, 1, 0, 0, 0, 0, 0, 1, 1);
END
DECLARE @TenNen NVARCHAR(200) = ISNULL((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHOMQUYEN_MACDINH'), N'Cá nhân (tối giản)');
DECLARE @Nen UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = @TenNen AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);
IF @Nen IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN WHERE VaiTroId = @Nen AND ControllerName = @Ma)
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    VALUES (NEWID(), @Nen, @Ma, 1, 0, 0, 0, 0, 0);
SELECT SysMenu = (SELECT COUNT(*) FROM dbo.SYS_MENU WHERE ControllerName = @Ma), VaiTroNen = (SELECT TenGoi FROM dbo.VAITRO WHERE Id = @Nen),
       CoXem = (SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND dbo.fn_HT_QuyenHieuLuc_Ma(UserName, @Ma) & 1 = 1);
GO
