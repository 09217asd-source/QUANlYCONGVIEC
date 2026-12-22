/* ============================================================================
   THƯ VIỆN CÔNG VIỆC CHUẨN — RÀ SOÁT TỰ ĐỘNG ĐỊNH KỲ + PHỤ TRÁCH KHỐI + OT (11/12/2026)
   Chạy SAU thuvien_congviec_chuan_11-12.sql (bản 2 — có cột ThuongOT, bảng người phụ trách, lệnh «rs…»). Kế hoạch đã duyệt 11/12 («Duyệt, chạy DEV»):
   - Mỗi khối (1–8) có người phụ trách (gợi ý theo người quản lý trực tiếp của phòng ban; admin/Hành chính xác nhận).
     Người phụ trách sửa được mẫu + từ khoá + xử lý đề xuất CỦA KHỐI MÌNH (không cần mã quyền mới — SP tự kiểm).
   - Job hằng ngày (NhacVanHanh, ~30′, chạy 1 lần/ngày sau 6 giờ):
       1) tự gán nhãn (GAN_NHAN) việc mới tạo 3 ngày gần nhất chưa có mã — chỉ bảng liên kết;
       2) mùng 1 mỗi tháng (hoặc khi quản trị bấm «Phân tích ngay»): phân tích cửa sổ ChuKy tháng gần nhất → đề xuất
          GIO (giờ chuẩn theo trung vị) · HESO (theo sao độ khó) · NGUNG (2 kỳ không ai dùng) · MAUMOI (cụm việc chưa khớp)
          · TUKHOA (người hay chọn tay mã mà từ khoá không bắt) · OT (tỷ lệ việc có khai OT);
       3) nhắc chuông: cuối kỳ → mọi khối có đề xuất; giữa kỳ → chỉ khối biến động (lệch mạnh / mẫu mới ≤ 60 ngày);
          khối không có đề xuất → không làm phiền; chưa xử lý quá NgayNhacLai → nhắc lại; quá NgayLeoThang → báo quản trị chung.
   - HỆ THỐNG KHÔNG TỰ ĐỔI MẪU: chỉ người phụ trách / quản trị bấm Chấp nhận mới ghi (lịch sử + phục hồi theo lần như sửa tay).
     Giờ chuẩn mới chỉ áp cho việc giao sau đó (MAUMA giữ GioChuanLuc) — không đổi giờ / OT / điểm / lương cũ.
   - OT: cờ DUAN_CONGVIEC_MAU.ThuongOT (chỉ nhắc khai OT ở việc con, KHÔNG tự tick) + đơn giá ước tính QCV_OT_UOCTINH (HT_CAUHINH_CHUNG).
   - Cấu hình HT_CAUHINH_CHUNG.TVCV_RASOAT {Bat, ChuKy(tháng), LechGio(%), SoViecToiThieu, CumToiThieu, TyLeOT(%), NgayNhacLai, NgayLeoThang}.
   Lệnh mới đi qua sp_DUAN_CongViecMau (@iLenh 'rs…' chuyển sang sp_DUAN_CongViecMau_RaSoat) → BE không đổi route.
   Mã lỗi 50480–50499.
   ĐÃ CHẠY: DEV 11/12/2026 ✓ (sp_DUAN_CongViecMau_RaSoat md5 2311F360 (bản 3: từ khoá đề xuất tăng phiên bản + lịch sử), sp_DUAN_CongViecMau_TuDong BB7C0B35, fn_DUAN_CongViecMau_Cum 3CA706BC; thử xong đã dọn dữ liệu thử)  ·  PROD ✓ 11/12/2026 (md5 khớp DEV)
   SỬA SAU TEST PROD 11/12 (fn_…Cum bỏ thẻ «[Dự án]»/«Duyệt hoàn thành:» đầu tên → md5 084DA9DB; _TuDong quản trị chung theo quyền HIỆU LỰC (nhóm + quyền riêng) → md5 6C4864BC): DEV ✓ · PROD ✓ 11/12 (md5 khớp; định nghĩa cũ PROD sao lưu ở _bk_prod_tvcv_rasoat_truoc_sua_20261211.sql — chạy tệp đó để phục hồi)
   Phục hồi:
     DROP PROCEDURE dbo.sp_DUAN_CongViecMau_TuDong, dbo.sp_DUAN_CongViecMau_RaSoat; DROP FUNCTION dbo.fn_DUAN_CongViecMau_Cum;
     DROP TABLE dbo.DUAN_CONGVIEC_MAU_DEXUAT, dbo.DUAN_CONGVIEC_MAU_RASOAT;
     DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa IN ('TVCV_RASOAT', 'TVCV_TUDONG');
     (cột ThuongOT, bảng người phụ trách DUAN_CONGVIEC_MAU_PHUTRACH, fn_DUAN_CongViecMau_PhuTrach và lệnh «rs…» của sp_DUAN_CongViecMau
      nằm trong thuvien_congviec_chuan_11-12.sql bản 2 — lệnh «rs…» báo lỗi khi SP rà soát đã xoá, các lệnh khác vẫn chạy.)
   ============================================================================ */
IF OBJECT_ID('dbo.DUAN_CONGVIEC_MAU_DEXUAT') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_MAU_DEXUAT (
    Id int IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Dot char(6) NOT NULL,                         -- yyyyMM lần phân tích gần nhất cập nhật đề xuất
    SoKhoi int NULL,                              -- NULL = chưa rõ khối (MAUMOI) → quản trị chung
    Loai varchar(10) NOT NULL,                    -- GIO · HESO · NGUNG · MAUMOI · TUKHOA · OT
    Ma nvarchar(30) NULL, Khoa nvarchar(200) NOT NULL,   -- khoá chống trùng trong Loai (Ma / cụm từ)
    GiaTriCu nvarchar(500) NULL, GiaTriMoi nvarchar(max) NULL,   -- GiaTriMoi: số / JSON (MAUMOI)
    SoLieu nvarchar(max) NULL, LyDo nvarchar(1000) NULL,
    MucDo tinyint NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_DX_MD DEFAULT 2,   -- 1 biến động mạnh · 2 thường
    CanNhac bit NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_DX_CN DEFAULT 0, NgayCanNhac datetime NULL,
    TrangThai varchar(10) NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_DX_TT DEFAULT 'CHO',   -- CHO · CHAPNHAN · BOQUA · TUHET
    NgayTao datetime NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_DX_Ngay DEFAULT GETDATE(), NgayCapNhat datetime NULL,
    NguoiXuLy varchar(256) NULL, NgayXuLy datetime NULL, GhiChu nvarchar(1000) NULL, KetQua nvarchar(500) NULL);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_CONGVIEC_MAU_DX_Khoa')
    CREATE INDEX IX_DUAN_CONGVIEC_MAU_DX_Khoa ON dbo.DUAN_CONGVIEC_MAU_DEXUAT (Loai, Khoa, TrangThai);
GO
IF OBJECT_ID('dbo.DUAN_CONGVIEC_MAU_RASOAT') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_MAU_RASOAT (
    Id int IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Dot char(6) NOT NULL, SoKhoi int NOT NULL, SoBoQua int NULL,
    Nguoi varchar(256) NULL, Ngay datetime NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_MAU_RS_Ngay DEFAULT GETDATE(), GhiChu nvarchar(1000) NULL);
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TVCV_RASOAT')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua)
    VALUES ('TVCV_RASOAT', N'{"Bat":1,"ChuKy":3,"LechGio":30,"SoViecToiThieu":10,"CumToiThieu":5,"TyLeOT":40,"NgayNhacLai":7,"NgayLeoThang":14}',
            N'Thư viện công việc chuẩn — rà soát tự động định kỳ', 'claude:thuvien-cv');
GO
/* Khoá cụm: 3 từ đầu của tên đã bỏ dấu (gom việc giống nhau) */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_CongViecMau_Cum (@ten nvarchar(1000))
RETURNS nvarchar(200)
AS
BEGIN
    /* 11/12 test PROD: bỏ thẻ dự án đứng đầu «[DTI Quốc gia] …», «(CCHC) …» — nếu không cụm chỉ là tên dự án */
    DECLARE @s nvarchar(1000) = LTRIM(RTRIM(ISNULL(@ten, N''))), @n int = 0;
    WHILE @n < 3 AND ((LEFT(@s, 1) = N'[' AND CHARINDEX(N']', @s) > 0) OR (LEFT(@s, 1) = N'(' AND CHARINDEX(N')', @s) > 0))
    BEGIN
        SET @s = LTRIM(SUBSTRING(@s, CHARINDEX(CASE LEFT(@s, 1) WHEN N'[' THEN N']' ELSE N')' END, @s) + 1, 1000));
        SET @s = LTRIM(CASE WHEN LEFT(@s, 1) IN (N'-', N':', N'–') THEN SUBSTRING(@s, 2, 1000) ELSE @s END);
        SET @n += 1;
    END
    DECLARE @t nvarchar(1000) = LTRIM(RTRIM(dbo.fn_DUAN_CongViecMau_BoDau(@s)));
    WHILE CHARINDEX(N'  ', @t) > 0 SET @t = REPLACE(@t, N'  ', N' ');
    /* tiền tố do hệ thống sinh khi duyệt («Duyệt hoàn thành: …») */
    IF @t LIKE N'duyet hoan thanh%' SET @t = LTRIM(SUBSTRING(@t, 17, 1000));
    ELSE IF @t LIKE N'duyet %' AND CHARINDEX(N':', LEFT(@ten, 30)) > 0 SET @t = LTRIM(SUBSTRING(@t, 6, 1000));
    SET @t = LTRIM(CASE WHEN LEFT(@t, 1) = N':' THEN SUBSTRING(@t, 2, 1000) ELSE @t END);
    DECLARE @p1 int = CHARINDEX(N' ', @t + N' '), @p2 int, @p3 int;
    SET @p2 = CHARINDEX(N' ', @t + N' ', @p1 + 1);
    IF @p2 = 0 RETURN NULL;
    SET @p3 = CHARINDEX(N' ', @t + N' ', @p2 + 1);
    IF @p3 = 0 RETURN NULL;
    DECLARE @k nvarchar(200) = LEFT(@t, @p3 - 1);
    RETURN CASE WHEN LEN(@k) >= 8 THEN @k END;
END
GO
/* ==================== Job hằng ngày + phân tích đề xuất ==================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CongViecMau_TuDong
    @iBayGio datetime = NULL, @iPhanTichNgay bit = 0, @iNguoi varchar(256) = 'he-thong'
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Now datetime = ISNULL(@iBayGio, GETDATE()), @HomNay date = CAST(ISNULL(@iBayGio, GETDATE()) AS date);
    DECLARE @cfg nvarchar(max) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TVCV_RASOAT');
    IF ISJSON(ISNULL(@cfg, N'')) = 0 SET @cfg = N'{}';
    IF ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Bat') AS int), 1) = 0 AND @iPhanTichNgay = 0 BEGIN SELECT 0 Chay; RETURN; END
    DECLARE @chuKy int = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.ChuKy') AS int), 3),
            @lech decimal(9,2) = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.LechGio') AS decimal(9,2)), 30) / 100.0,
            @nMin int = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.SoViecToiThieu') AS int), 10),
            @cumMin int = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.CumToiThieu') AS int), 5),
            @tlOT decimal(9,2) = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.TyLeOT') AS decimal(9,2)), 40) / 100.0,
            @nhacLai int = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.NgayNhacLai') AS int), 7),
            @leoThang int = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.NgayLeoThang') AS int), 14);
    IF @chuKy NOT IN (1, 3, 6) SET @chuKy = 3;

    /* trạng thái job: {"Ngay":"yyyy-MM-dd","Dot":"yyyyMM"} */
    DECLARE @tt nvarchar(max) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TVCV_TUDONG');
    IF ISJSON(ISNULL(@tt, N'')) = 0 SET @tt = N'{}';
    IF @iPhanTichNgay = 0 AND (DATEPART(HOUR, @Now) < 6 OR JSON_VALUE(@tt, '$.Ngay') = CONVERT(char(10), @HomNay, 23))
    BEGIN SELECT 0 Chay; RETURN; END

    /* ---------- 1) tự gán nhãn việc mới (3 ngày gần nhất, chưa có mã) ---------- */
    IF @iPhanTichNgay = 0
    BEGIN
        DECLARE @jg nvarchar(200) = N'{"ChayThu":0,"TuNgay":"' + CONVERT(char(10), DATEADD(DAY, -3, @HomNay), 23) + N'"}';
        BEGIN TRY
            EXEC dbo.sp_DUAN_CongViecMau @iUserName = 'he-thong:tudong', @iLenh = 'gannhan', @iQuanTri = 1, @iDuLieu = @jg;
        END TRY BEGIN CATCH END CATCH
    END

    /* ---------- 2) phân tích đề xuất: mùng 1 hằng tháng (1 lần / tháng) hoặc khi bấm «Phân tích ngay» ---------- */
    DECLARE @dot char(6) = CONVERT(char(6), @HomNay, 112);
    DECLARE @cuoiKy bit = CASE WHEN (MONTH(@HomNay) - 1) % @chuKy = 0 THEN 1 ELSE 0 END;
    IF @iPhanTichNgay = 1 OR ISNULL(JSON_VALUE(@tt, '$.Dot'), '') <> @dot
    BEGIN
        DECLARE @den date = DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1);          -- hết tháng trước
        DECLARE @tu date = DATEADD(MONTH, -@chuKy, @den);
        IF @iPhanTichNgay = 1 SELECT @den = DATEADD(DAY, 1, @HomNay), @tu = DATEADD(MONTH, -@chuKy, DATEADD(DAY, 1, @HomNay));
        DECLARE @tu2 date = DATEADD(MONTH, -@chuKy, @tu);                                -- kỳ trước nữa (NGUNG)

        IF OBJECT_ID('tempdb..#v') IS NOT NULL DROP TABLE #v;
        SELECT a.Ma, a.Nguon, c.Id CongViecId, c.TenCongViec, c.NguoiThucHienId, c.NgayTao,
               g.Gio, CAST(CASE WHEN g.CoOT > 0 THEN 1 ELSE 0 END AS bit) CoOT, s.DoKho
        INTO #v
        FROM dbo.DUAN_CONGVIEC_MAUMA a
        JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = a.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
        OUTER APPLY (SELECT SUM(ct.SoGioCong) Gio, SUM(CASE WHEN ct.IsOT = 1 THEN 1 ELSE 0 END) CoOT
                     FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct WHERE ct.CongViecId = c.Id AND ISNULL(ct.IsDeleted, 0) = 0) g
        LEFT JOIN dbo.DUAN_CONGVIEC_SAO s ON s.CongViecId = c.Id
        WHERE c.NgayTao >= @tu AND c.NgayTao < @den;

        IF OBJECT_ID('tempdb..#m') IS NOT NULL DROP TABLE #m;
        SELECT m.Ma, m.TenGoi, m.GioChuan, m.HeSoKho, m.ThuongOT, m.NgayTao,
               TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int) SoKhoi,
               CAST(CASE WHEN m.NgayTao >= DATEADD(DAY, -60, @HomNay) THEN 1 ELSE 0 END AS bit) MauMoi,
               (SELECT COUNT(*) FROM #v v WHERE v.Ma = m.Ma) SoViec,
               (SELECT COUNT(*) FROM #v v WHERE v.Ma = m.Ma AND v.Gio > 0 AND v.Gio <= 16) SoCoGio,
               (SELECT COUNT(*) FROM #v v WHERE v.Ma = m.Ma AND v.Gio > 16) SoGop,   -- việc gộp nhiều ngày: không dùng để tính giờ chuẩn
               (SELECT COUNT(*) FROM #v v WHERE v.Ma = m.Ma AND v.CoOT = 1) SoOT,
               (SELECT COUNT(*) FROM #v v WHERE v.Ma = m.Ma AND v.DoKho BETWEEN 1 AND 5) SoSao,
               (SELECT AVG(CAST(v.DoKho AS decimal(9,2))) FROM #v v WHERE v.Ma = m.Ma AND v.DoKho BETWEEN 1 AND 5) SaoTB,
               (SELECT TOP 1 PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY v.Gio) OVER () FROM #v v WHERE v.Ma = m.Ma AND v.Gio > 0 AND v.Gio <= 16) TrungVi,
               (SELECT TOP 1 PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY v.Gio) OVER () FROM #v v WHERE v.Ma = m.Ma AND v.Gio > 0 AND v.Gio <= 16) P25,
               (SELECT TOP 1 PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY v.Gio) OVER () FROM #v v WHERE v.Ma = m.Ma AND v.Gio > 0 AND v.Gio <= 16) P75,
               (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = a.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
                WHERE a.Ma = m.Ma AND c.NgayTao >= @tu2 AND c.NgayTao < @den) SoViec2Ky
        INTO #m
        FROM dbo.DUAN_CONGVIEC_MAU m WHERE m.IsActived = 1 AND m.ChiNhan = 0;

        IF OBJECT_ID('tempdb..#dx') IS NOT NULL DROP TABLE #dx;
        CREATE TABLE #dx (SoKhoi int NULL, Loai varchar(10), Ma nvarchar(30) NULL, Khoa nvarchar(200), GiaTriCu nvarchar(500) NULL,
                          GiaTriMoi nvarchar(max) NULL, SoLieu nvarchar(max) NULL, LyDo nvarchar(1000) NULL, MucDo tinyint, MauMoi bit);

        /* GIO: trung vị giờ thực tế lệch giờ chuẩn quá ngưỡng (mẫu mới ≤ 60 ngày: đủ một nửa số việc tối thiểu) */
        INSERT #dx
        SELECT m.SoKhoi, 'GIO', m.Ma, m.Ma, CAST(m.GioChuan AS nvarchar(30)), CAST(x.Moi AS nvarchar(30)),
               (SELECT m.SoCoGio SoViec, m.SoGop SoViecGop, CAST(m.TrungVi AS decimal(9,2)) TrungVi, CAST(m.P25 AS decimal(9,2)) P25, CAST(m.P75 AS decimal(9,2)) P75 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               CONCAT(N'Giờ khai thực tế trung vị ', FORMAT(m.TrungVi, '0.##'), N' giờ (', m.SoCoGio, N' việc, phổ biến ', FORMAT(m.P25, '0.##'), N'–', FORMAT(m.P75, '0.##'),
                      N' giờ) lệch ', CAST(ROUND(ABS(m.TrungVi - m.GioChuan) * 100.0 / m.GioChuan, 0) AS int), N'% so với giờ chuẩn ', FORMAT(m.GioChuan, '0.##'), N' giờ.',
                      CASE WHEN m.SoGop > 0 THEN CONCAT(N' Không tính ', m.SoGop, N' việc gộp nhiều ngày (> 16 giờ).') ELSE N'' END),
               CASE WHEN ABS(m.TrungVi - m.GioChuan) / m.GioChuan > 2 * @lech THEN 1 ELSE 2 END, m.MauMoi
        FROM #m m
        CROSS APPLY (SELECT CAST(CASE WHEN ROUND(m.TrungVi * 2, 0) / 2 < 0.5 THEN 0.5 WHEN ROUND(m.TrungVi * 2, 0) / 2 > 8 THEN 8
                                      ELSE ROUND(m.TrungVi * 2, 0) / 2 END AS decimal(18,2)) Moi) x
        WHERE m.GioChuan > 0 AND m.TrungVi IS NOT NULL
          AND m.SoCoGio >= CASE WHEN m.MauMoi = 1 THEN (@nMin + 1) / 2 ELSE @nMin END
          AND ABS(m.TrungVi - m.GioChuan) / m.GioChuan > @lech AND x.Moi <> m.GioChuan;

        /* HESO: sao độ khó thực tế (1–5) ≠ hệ số mẫu (<3,5 → 1,0 · 3,5–4,4 → 1,2 · ≥4,5 → 1,5) */
        INSERT #dx
        SELECT m.SoKhoi, 'HESO', m.Ma, m.Ma, CAST(m.HeSoKho AS nvarchar(30)), CAST(x.Moi AS nvarchar(30)),
               (SELECT m.SoSao SoViec, CAST(m.SaoTB AS decimal(9,2)) SaoTB FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               CONCAT(N'Độ khó chấm thực tế trung bình ', FORMAT(m.SaoTB, '0.0'), N'★ (', m.SoSao, N' việc) — hợp hệ số ', FORMAT(x.Moi, '0.0#'),
                      N' hơn hệ số hiện tại ', FORMAT(m.HeSoKho, '0.0#'), N'.'), 2, m.MauMoi
        FROM #m m
        CROSS APPLY (SELECT CAST(CASE WHEN m.SaoTB >= 4.5 THEN 1.5 WHEN m.SaoTB >= 3.5 THEN 1.2 ELSE 1.0 END AS decimal(18,2)) Moi) x
        WHERE m.SoSao >= 5 AND x.Moi <> m.HeSoKho;

        /* NGUNG: mẫu đã có từ trước 2 kỳ mà 2 kỳ liền không ai dùng */
        INSERT #dx
        SELECT m.SoKhoi, 'NGUNG', m.Ma, m.Ma, N'Đang dùng', N'Ngừng', NULL,
               CONCAT(N'Không có việc nào dùng mẫu trong ', 2 * @chuKy, N' tháng gần nhất.'), 2, 0
        FROM #m m WHERE m.SoViec2Ky = 0 AND m.NgayTao < @tu2;

        /* OT: tỷ lệ việc có khai OT ở việc con */
        INSERT #dx
        SELECT m.SoKhoi, 'OT', m.Ma, m.Ma, CASE WHEN m.ThuongOT = 1 THEN N'1' ELSE N'0' END, CASE WHEN m.ThuongOT = 1 THEN N'0' ELSE N'1' END,
               (SELECT m.SoViec SoViec, m.SoOT SoOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               CONCAT(m.SoOT, N'/', m.SoViec, N' việc (', CAST(ROUND(m.SoOT * 100.0 / m.SoViec, 0) AS int), N'%) có khai OT — ',
                      CASE WHEN m.ThuongOT = 1 THEN N'nên bỏ cờ «Thường làm ngoài giờ».' ELSE N'nên bật cờ «Thường làm ngoài giờ» để nhắc khai OT.' END), 2, m.MauMoi
        FROM #m m
        WHERE m.SoViec >= @nMin
          AND ((m.ThuongOT = 0 AND m.SoOT * 1.0 / m.SoViec >= @tlOT) OR (m.ThuongOT = 1 AND m.SoOT * 1.0 / m.SoViec < @tlOT / 2));

        /* TUKHOA: việc chọn / gán tay một mã mà từ khoá không bắt đúng → thêm cụm từ khoá cho mã đó */
        INSERT #dx
        SELECT TOP 30 mm.SoKhoi, 'TUKHOA', z.Ma, z.Ma + N'|' + z.Cum, NULL, N'% ' + z.Cum + N' %',
               (SELECT z.SoViec SoViec, z.ViDu ViDu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               CONCAT(z.SoViec, N' việc người giao chọn mã ', z.Ma, N' có tên bắt đầu «', z.Cum, N'» nhưng từ khoá chưa nhận ra.'), 2, mm.MauMoi
        FROM (SELECT v.Ma, dbo.fn_DUAN_CongViecMau_Cum(v.TenCongViec) Cum, COUNT(*) SoViec, MAX(v.TenCongViec) ViDu
              FROM #v v
              OUTER APPLY (SELECT TOP 1 k.Ma FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA k
                           WHERE k.IsActived = 1 AND dbo.fn_DUAN_CongViecMau_BoDau(v.TenCongViec) LIKE k.Mau
                           ORDER BY k.UuTien, k.TinCay, LEN(k.Mau) DESC) kh
              WHERE v.Nguon IN ('TAO_MOI', 'NGUOI') AND ISNULL(kh.Ma, N'') <> v.Ma
                AND dbo.fn_DUAN_CongViecMau_Cum(v.TenCongViec) NOT LIKE N'ten cong viec%' AND dbo.fn_DUAN_CongViecMau_Cum(v.TenCongViec) NOT LIKE N'cong viec %'
              GROUP BY v.Ma, dbo.fn_DUAN_CongViecMau_Cum(v.TenCongViec)
              HAVING COUNT(*) >= 3 AND dbo.fn_DUAN_CongViecMau_Cum(v.TenCongViec) IS NOT NULL) z
        JOIN #m mm ON mm.Ma = z.Ma
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA k WHERE k.Ma = z.Ma AND k.IsActived = 1 AND k.Mau = N'% ' + z.Cum + N' %')
        ORDER BY z.SoViec DESC;

        /* MAUMOI: cụm việc nhân viên (không thời vụ) chưa khớp mẫu nào */
        IF OBJECT_ID('tempdb..#u') IS NOT NULL DROP TABLE #u;
        SELECT c.Id, c.TenCongViec, c.NguoiThucHienId, dbo.fn_DUAN_CongViecMau_Cum(c.TenCongViec) Cum, g.Gio
        INTO #u
        FROM dbo.DUAN_QUANLYCONGVIEC c
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiThucHienId
        LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId
        OUTER APPLY (SELECT SUM(ct.SoGioCong) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct WHERE ct.CongViecId = c.Id AND ISNULL(ct.IsDeleted, 0) = 0) g
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayTao >= @tu AND c.NgayTao < @den
          AND ISNULL(ns.LoaiNhanVienId, 0) NOT IN (7, 9)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAUMA a WHERE a.CongViecId = c.Id);
        DELETE #u WHERE Cum IS NULL OR Cum LIKE N'ten cong viec%' OR Cum LIKE N'cong viec %' OR Cum LIKE N'test%' OR Cum LIKE N'thu nghiem%'
                     OR Cum LIKE N'viec %' OR Cum LIKE N'% thang [0-9]%' OR Cum LIKE N'% tuan [0-9]%';   -- tên chung chung / gộp kỳ: không thành mẫu

        ;WITH cum AS (SELECT Cum, COUNT(*) SoViec, COUNT(DISTINCT NguoiThucHienId) SoNguoi FROM #u GROUP BY Cum HAVING COUNT(*) >= @cumMin)
        INSERT #dx
        SELECT TOP 20 kh.SoKhoi, 'MAUMOI', NULL, cu.Cum, NULL,
               (SELECT ten.TenCongViec TenGoi, kh.SoKhoi SoKhoi, gio.Gio GioChuan, CAST(1.0 AS decimal(9,2)) HeSoKho, N'% ' + cu.Cum + N' %' TuKhoa
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT cu.SoViec SoViec, cu.SoNguoi SoNguoi,
                       (SELECT TOP 5 u.TenCongViec FROM #u u WHERE u.Cum = cu.Cum GROUP BY u.TenCongViec ORDER BY COUNT(*) DESC FOR JSON PATH) ViDu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               CONCAT(cu.SoViec, N' việc của ', cu.SoNguoi, N' người bắt đầu «', cu.Cum, N'» chưa khớp mẫu nào — nên thêm đầu việc chuẩn.'),
               CASE WHEN cu.SoViec >= 2 * @cumMin THEN 1 ELSE 2 END, 0
        FROM cum cu
        OUTER APPLY (SELECT TOP 1 u.TenCongViec FROM #u u WHERE u.Cum = cu.Cum GROUP BY u.TenCongViec ORDER BY COUNT(*) DESC, LEN(u.TenCongViec)) ten
        OUTER APPLY (SELECT TOP 1 CAST(CASE WHEN ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY u.Gio) OVER () * 2, 0) / 2 > 8 THEN 8
                                            WHEN ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY u.Gio) OVER () * 2, 0) / 2 < 0.5 THEN 0.5
                                            ELSE ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY u.Gio) OVER () * 2, 0) / 2 END AS decimal(9,2)) Gio
                     FROM #u u WHERE u.Cum = cu.Cum AND u.Gio > 0) gio
        OUTER APPLY (SELECT TOP 1 TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int) SoKhoi
                     FROM dbo.DUAN_CONGVIEC_MAUMA a JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = a.CongViecId
                     JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = a.Ma AND m.ChiNhan = 0
                     WHERE c.NguoiThucHienId IN (SELECT u.NguoiThucHienId FROM #u u WHERE u.Cum = cu.Cum)
                     GROUP BY TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int) ORDER BY COUNT(*) DESC) kh
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA k WHERE k.IsActived = 1 AND N' ' + cu.Cum + N' ' LIKE k.Mau)
        ORDER BY cu.SoViec DESC;

        /* ghi: cập nhật đề xuất đang chờ cùng khoá · bỏ qua khoá vừa «Bỏ qua» trong 2 kỳ / vừa «Chấp nhận» trong 1 kỳ · đề xuất cũ hết điều kiện → TUHET */
        BEGIN TRAN;
        UPDATE d SET Dot = @dot, SoKhoi = x.SoKhoi, GiaTriCu = x.GiaTriCu, SoLieu = x.SoLieu, LyDo = x.LyDo, MucDo = x.MucDo,
                     NgayCapNhat = CASE WHEN ISNULL(d.GiaTriMoi, N'') <> ISNULL(x.GiaTriMoi, N'') THEN @Now ELSE d.NgayCapNhat END,
                     GiaTriMoi = x.GiaTriMoi,
                     CanNhac = CASE WHEN d.CanNhac = 1 OR @cuoiKy = 1 OR x.MucDo = 1 OR x.MauMoi = 1 THEN 1 ELSE 0 END,
                     NgayCanNhac = CASE WHEN d.CanNhac = 1 THEN d.NgayCanNhac WHEN @cuoiKy = 1 OR x.MucDo = 1 OR x.MauMoi = 1 THEN @Now END
        FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT d JOIN #dx x ON x.Loai = d.Loai AND x.Khoa = d.Khoa
        WHERE d.TrangThai = 'CHO';
        INSERT dbo.DUAN_CONGVIEC_MAU_DEXUAT (Dot, SoKhoi, Loai, Ma, Khoa, GiaTriCu, GiaTriMoi, SoLieu, LyDo, MucDo, CanNhac, NgayCanNhac, NgayTao, NgayCapNhat)
        SELECT @dot, x.SoKhoi, x.Loai, x.Ma, x.Khoa, x.GiaTriCu, x.GiaTriMoi, x.SoLieu, x.LyDo, x.MucDo,
               CASE WHEN @cuoiKy = 1 OR x.MucDo = 1 OR x.MauMoi = 1 THEN 1 ELSE 0 END,
               CASE WHEN @cuoiKy = 1 OR x.MucDo = 1 OR x.MauMoi = 1 THEN @Now END, @Now, @Now
        FROM #dx x
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT d WHERE d.Loai = x.Loai AND d.Khoa = x.Khoa
                          AND (d.TrangThai = 'CHO'
                               OR (d.TrangThai = 'BOQUA' AND d.NgayXuLy >= DATEADD(MONTH, -2 * @chuKy, @Now))
                               OR (d.TrangThai = 'CHAPNHAN' AND d.NgayXuLy >= DATEADD(MONTH, -@chuKy, @Now))));
        UPDATE d SET TrangThai = 'TUHET', NgayXuLy = @Now, NguoiXuLy = 'he-thong', GhiChu = N'Số liệu mới không còn đủ điều kiện đề xuất — tự đóng.'
        FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT d
        WHERE d.TrangThai = 'CHO' AND NOT EXISTS (SELECT 1 FROM #dx x WHERE x.Loai = d.Loai AND x.Khoa = d.Khoa);
        COMMIT;
    END

    /* ---------- 3) nhắc chuông (khối không có đề xuất cần nhắc → không làm phiền) ---------- */
    IF @iPhanTichNgay = 0
    BEGIN
        IF OBJECT_ID('tempdb..#qt') IS NOT NULL DROP TABLE #qt;
        SELECT DISTINCT t.Id UserId INTO #qt
        FROM dbo.TAIKHOAN t
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
          AND (t.UserName = 'admin'
               /* 11/12 test PROD: quyền HIỆU LỰC Thêm/Cập nhật màn Quy chế = vai trò chính + nhóm cộng dồn + cấp thêm riêng − thu hẹp riêng (như BE) */
               OR EXISTS (SELECT 1 FROM (SELECT v.MaChinh | v.MaNhom Ma FROM dbo.fn_HT_QuyenRieng_MaVaiTro(t.Id) v WHERE v.ControllerName = 'thongtinnhansu_quychekpicontroller'
                                         UNION ALL SELECT th.MaThem FROM dbo.fn_HT_QuyenRieng_Them(t.Id) th WHERE th.ControllerName = 'thongtinnhansu_quychekpicontroller') a
                          HAVING (MAX(a.Ma & 2) | MAX(a.Ma & 4))
                                 & ~ISNULL((SELECT MAX(b.MaBo) FROM dbo.fn_HT_QuyenRieng_Bo(t.Id) b WHERE b.ControllerName = 'thongtinnhansu_quychekpicontroller'), 0) <> 0));

        IF OBJECT_ID('tempdb..#nh') IS NOT NULL DROP TABLE #nh;
        ;WITH k AS (
            SELECT ISNULL(d.SoKhoi, 0) SoKhoi, COUNT(*) SoDX, MAX(ISNULL(d.NgayCapNhat, d.NgayTao)) MoiNhat, MIN(d.MucDo) MucDo
            FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT d WHERE d.TrangThai = 'CHO' AND d.CanNhac = 1 GROUP BY ISNULL(d.SoKhoi, 0))
        SELECT k.SoKhoi, k.SoDX, k.MoiNhat, k.MucDo, n.UserId,
               (SELECT TOP 1 m.Khoi FROM dbo.DUAN_CONGVIEC_MAU m WHERE TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int) = k.SoKhoi) TenKhoi
        INTO #nh
        FROM k
        CROSS APPLY (SELECT p.TaiKhoanId UserId FROM dbo.DUAN_CONGVIEC_MAU_PHUTRACH p
                     JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
                     WHERE p.SoKhoi = k.SoKhoi
                     UNION
                     SELECT q.UserId FROM #qt q                                  -- khối chưa có người phụ trách / chưa rõ khối
                     WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_PHUTRACH p JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId
                                       AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 WHERE p.SoKhoi = k.SoKhoi)) n;

        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', h.UserId, 'NHAC',
               LEFT(CONCAT(N'Thư viện công việc chuẩn: ', h.SoDX, N' đề xuất điều chỉnh — ', ISNULL(h.TenKhoi, N'chưa rõ khối')), 300),
               (SELECT Nd = LEFT(CONCAT(N'Hệ thống phân tích việc thực tế và đề xuất ', h.SoDX, N' điều chỉnh cho ', ISNULL(h.TenKhoi, N'các mẫu chưa rõ khối'),
                                        N'. Mở «Quy chế lương – thưởng & KPI › Thư viện công việc chuẩn › Đề xuất» để Chấp nhận / Sửa / Bỏ qua. Hệ thống không tự đổi mẫu.'), 1500),
                       Kieu = 'MOTLAN', Khoa = CONCAT('TVCV|', h.SoKhoi), Gui = 'he-thong' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               CONCAT('/ThongTinNhanSu/QuyCheKPI?tab=thuvien&rs=dx&khoi=', h.SoKhoi), CASE WHEN h.MucDo = 1 THEN 'bad' ELSE 'warn' END, 0, 0, @Now, 'he-thong', @Now
        FROM #nh h
        OUTER APPLY (SELECT MAX(n.NgayTao) Lan FROM dbo.DUAN_THONGBAO_NHACVIEC n
                     WHERE n.UserId = h.UserId AND n.NguoiTao = 'he-thong' AND n.NgayTao >= DATEADD(DAY, -120, @Now)
                       AND ISJSON(n.NoiDung) = 1 AND JSON_VALUE(n.NoiDung, '$.Khoa') = CONCAT('TVCV|', h.SoKhoi)) l
        WHERE l.Lan IS NULL OR h.MoiNhat > l.Lan OR l.Lan < DATEADD(DAY, -@nhacLai, @Now);

        /* leo thang: đề xuất cần nhắc quá NgayLeoThang chưa xử lý → báo quản trị chung (7 ngày / lần) */
        DECLARE @leo nvarchar(1000) = (SELECT STRING_AGG(CAST(CONCAT(ISNULL(x.TenKhoi, N'Chưa rõ khối'), N' (', x.So, N')') AS nvarchar(max)), N'; ')
            FROM (SELECT ISNULL(d.SoKhoi, 0) SoKhoi, COUNT(*) So,
                         (SELECT TOP 1 m.Khoi FROM dbo.DUAN_CONGVIEC_MAU m WHERE TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int) = d.SoKhoi) TenKhoi
                  FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT d
                  WHERE d.TrangThai = 'CHO' AND d.CanNhac = 1 AND d.NgayCanNhac < DATEADD(DAY, -@leoThang, @Now)
                  GROUP BY ISNULL(d.SoKhoi, 0), d.SoKhoi) x);
        IF @leo IS NOT NULL
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', q.UserId, 'NHAC',
                   N'Thư viện công việc chuẩn: đề xuất quá ' + CAST(@leoThang AS nvarchar(5)) + N' ngày chưa xử lý',
                   (SELECT Nd = LEFT(N'Người phụ trách chưa xử lý đề xuất điều chỉnh: ' + @leo + N'. Nhắc người phụ trách hoặc xử lý thay.', 1500),
                           Kieu = 'MOTLAN', Khoa = 'TVCV-LEO', Gui = 'he-thong' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   '/ThongTinNhanSu/QuyCheKPI?tab=thuvien&rs=tt', 'bad', 0, 0, @Now, 'he-thong', @Now
            FROM #qt q
            WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = q.UserId AND n.NguoiTao = 'he-thong'
                              AND n.NgayTao >= DATEADD(DAY, -7, @Now) AND ISJSON(n.NoiDung) = 1 AND JSON_VALUE(n.NoiDung, '$.Khoa') = 'TVCV-LEO');
    END

    /* lưu trạng thái job */
    DECLARE @ttMoi nvarchar(max) = CASE WHEN @iPhanTichNgay = 1
        THEN JSON_MODIFY(JSON_MODIFY(@tt, '$.PhanTichLuc', CONVERT(varchar(19), @Now, 120)), '$.PhanTichBoi', @iNguoi)
        ELSE JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(@tt, '$.Ngay', CONVERT(char(10), @HomNay, 23)), '$.Dot', @dot), '$.PhanTichLuc',
             CASE WHEN ISNULL(JSON_VALUE(@tt, '$.Dot'), '') <> @dot THEN CONVERT(varchar(19), @Now, 120) ELSE JSON_VALUE(@tt, '$.PhanTichLuc') END) END;
    UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @ttMoi, NgaySua = @Now, NguoiSua = @iNguoi WHERE Khoa = 'TVCV_TUDONG';
    IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua) VALUES ('TVCV_TUDONG', @ttMoi, N'Thư viện công việc chuẩn — trạng thái job tự động', @iNguoi);
    SELECT 1 Chay, (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT WHERE TrangThai = 'CHO') SoDeXuatCho;
END
GO
/* ==================== Lệnh giao diện rà soát (gọi qua sp_DUAN_CongViecMau @iLenh 'rs…') ==================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CongViecMau_RaSoat
    @iUserName varchar(256), @iLenh varchar(20), @iQuanTri bit = 0, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @j nvarchar(max) = ISNULL(@iDuLieu, N'{}');
    IF ISJSON(@j) = 0 THROW 50480, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @qt bit = ISNULL(@iQuanTri, 0), @Now datetime = GETDATE(), @dot char(6) = CONVERT(char(6), GETDATE(), 112);

    /* ---------- rstt: tình trạng rà soát từng khối + cấu hình + OT ---------- */
    IF @iLenh = 'rstt'
    BEGIN
        SELECT k.SoKhoi, k.Khoi TenKhoi, k.SoMau,
               (SELECT STRING_AGG(CAST(ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))), ''), t.UserName) AS nvarchar(max)), N', ')
                FROM dbo.DUAN_CONGVIEC_MAU_PHUTRACH p JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId WHERE p.SoKhoi = k.SoKhoi) PhuTrach,
               (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT d WHERE d.SoKhoi = k.SoKhoi AND d.TrangThai = 'CHO') SoCho,
               (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT d WHERE d.SoKhoi = k.SoKhoi AND d.TrangThai = 'CHO' AND d.CanNhac = 1) SoCanNhac,
               (SELECT MIN(d.NgayCanNhac) FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT d WHERE d.SoKhoi = k.SoKhoi AND d.TrangThai = 'CHO' AND d.CanNhac = 1) ChoTu,
               (SELECT MAX(r.Ngay) FROM dbo.DUAN_CONGVIEC_MAU_RASOAT r WHERE r.SoKhoi = k.SoKhoi) LanRaSoat,
               (SELECT MAX(l.Ngay) FROM dbo.DUAN_CONGVIEC_MAU_LS l JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Id = l.MauId
                WHERE TRY_CAST(LEFT(m.Khoi, CHARINDEX('.', m.Khoi + '.') - 1) AS int) = k.SoKhoi AND l.Nguoi NOT LIKE 'claude:%') LanDieuChinh,
               CAST(CASE WHEN @qt = 1 OR dbo.fn_DUAN_CongViecMau_PhuTrach(@iUserName, k.SoKhoi) = 1 THEN 1 ELSE 0 END AS bit) DuocSua
        FROM (SELECT TRY_CAST(LEFT(Khoi, CHARINDEX('.', Khoi + '.') - 1) AS int) SoKhoi, MIN(Khoi) Khoi, COUNT(*) SoMau
              FROM dbo.DUAN_CONGVIEC_MAU WHERE ChiNhan = 0 AND IsActived = 1
              GROUP BY TRY_CAST(LEFT(Khoi, CHARINDEX('.', Khoi + '.') - 1) AS int)) k
        ORDER BY k.SoKhoi;
        SELECT (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TVCV_RASOAT') CauHinh,
               (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TVCV_TUDONG') TrangThaiJob,
               (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'QCV_OT_UOCTINH') OtUocTinh,
               (SELECT NguoiSua + N' · ' + CONVERT(varchar(16), NgaySua, 120) FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'QCV_OT_UOCTINH') OtSuaLuc,
               (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT d WHERE d.TrangThai = 'CHO' AND d.SoKhoi IS NULL) SoChoChuaRoKhoi,
               @qt CoQuanTri;
        RETURN;
    END

    /* ---------- rsdx: danh sách đề xuất ($.SoKhoi, $.TrangThai = CHO mặc định / XONG) ---------- */
    IF @iLenh = 'rsdx'
    BEGIN
        DECLARE @k int = TRY_CAST(JSON_VALUE(@j, '$.SoKhoi') AS int), @trg varchar(10) = ISNULL(JSON_VALUE(@j, '$.TrangThai'), 'CHO');
        SELECT TOP 300 d.Id, d.Dot, d.SoKhoi, d.Loai, d.Ma, m.TenGoi, m.Khoi, m.GioChuan, m.HeSoKho, m.ThuongOT, m.Id MauId,
               d.GiaTriCu, d.GiaTriMoi, d.SoLieu, d.LyDo, d.MucDo, d.CanNhac, d.TrangThai, d.NgayTao, d.NgayCapNhat,
               d.NguoiXuLy, d.NgayXuLy, d.GhiChu, d.KetQua,
               CAST(CASE WHEN @qt = 1 OR (d.SoKhoi IS NOT NULL AND dbo.fn_DUAN_CongViecMau_PhuTrach(@iUserName, d.SoKhoi) = 1) THEN 1 ELSE 0 END AS bit) DuocSua
        FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT d LEFT JOIN dbo.DUAN_CONGVIEC_MAU m ON m.Ma = d.Ma
        WHERE (@k IS NULL OR ISNULL(d.SoKhoi, 0) = @k)
          AND ((@trg = 'CHO' AND d.TrangThai = 'CHO') OR (@trg <> 'CHO' AND d.TrangThai <> 'CHO'))
        ORDER BY CASE WHEN d.TrangThai = 'CHO' THEN 0 ELSE 1 END, d.MucDo, ISNULL(d.NgayXuLy, d.NgayTao) DESC, d.Id;
        RETURN;
    END

    /* ---------- rsxuly: Chấp nhận / Bỏ qua ($.Ids mảng hoặc $.Id; $.HanhDong; $.GiaTri = sửa rồi chấp nhận (một đề xuất); $.GhiChu) ---------- */
    IF @iLenh = 'rsxuly'
    BEGIN
        DECLARE @hd varchar(10) = JSON_VALUE(@j, '$.HanhDong'), @gc nvarchar(1000) = LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu'))),
                @gtSua nvarchar(max) = JSON_QUERY(@j, '$.GiaTri');
        IF @gtSua IS NULL SET @gtSua = JSON_VALUE(@j, '$.GiaTri');
        IF @hd NOT IN ('CHAPNHAN', 'BOQUA') THROW 50481, N'Chọn Chấp nhận hoặc Bỏ qua.', 1;
        DECLARE @ids TABLE (Id int PRIMARY KEY);
        INSERT @ids SELECT DISTINCT TRY_CAST(value AS int) FROM OPENJSON(@j, '$.Ids') WHERE TRY_CAST(value AS int) IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM @ids) AND TRY_CAST(JSON_VALUE(@j, '$.Id') AS int) IS NOT NULL INSERT @ids VALUES (TRY_CAST(JSON_VALUE(@j, '$.Id') AS int));
        IF NOT EXISTS (SELECT 1 FROM @ids) THROW 50482, N'Chưa chọn đề xuất.', 1;
        IF (SELECT COUNT(*) FROM @ids) > 1 SET @gtSua = NULL;
        IF EXISTS (SELECT 1 FROM @ids i LEFT JOIN dbo.DUAN_CONGVIEC_MAU_DEXUAT d ON d.Id = i.Id WHERE d.Id IS NULL OR d.TrangThai <> 'CHO')
            THROW 50483, N'Có đề xuất đã được xử lý hoặc không còn — tải lại danh sách.', 1;
        IF @qt = 0 AND EXISTS (SELECT 1 FROM @ids i JOIN dbo.DUAN_CONGVIEC_MAU_DEXUAT d ON d.Id = i.Id
                               WHERE d.SoKhoi IS NULL OR dbo.fn_DUAN_CongViecMau_PhuTrach(@iUserName, d.SoKhoi) = 0)
            THROW 50484, N'Bạn chỉ xử lý được đề xuất của khối mình phụ trách.', 1;

        BEGIN TRAN;
        IF @hd = 'BOQUA'
            UPDATE d SET TrangThai = 'BOQUA', NguoiXuLy = @iUserName, NgayXuLy = @Now, GhiChu = @gc
            FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT d JOIN @ids i ON i.Id = d.Id;
        ELSE
        BEGIN
            DECLARE @id int, @loai varchar(10), @ma nvarchar(30), @gt nvarchar(max), @kq nvarchar(500), @truoc nvarchar(max), @mauId int, @soKhoiDx int;
            DECLARE cx CURSOR LOCAL FAST_FORWARD FOR
                SELECT d.Id, d.Loai, d.Ma, ISNULL(@gtSua, d.GiaTriMoi), d.SoKhoi FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT d JOIN @ids i ON i.Id = d.Id;
            OPEN cx; FETCH NEXT FROM cx INTO @id, @loai, @ma, @gt, @soKhoiDx;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                SELECT @mauId = NULL, @truoc = NULL, @kq = NULL;
                SELECT @mauId = Id, @truoc = (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
                FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @ma;
                IF @loai IN ('GIO', 'HESO', 'NGUNG', 'OT', 'TUKHOA') AND @mauId IS NULL THROW 50485, N'Mẫu của đề xuất không còn trong thư viện.', 1;
                IF @loai = 'GIO'
                BEGIN
                    DECLARE @g decimal(18,2) = TRY_CAST(REPLACE(@gt, ',', '.') AS decimal(18,2));
                    IF @g IS NULL OR @g <= 0 OR @g > 8 THROW 50466, N'Giờ chuẩn phải > 0 và ≤ 8 giờ.', 1;
                    UPDATE dbo.DUAN_CONGVIEC_MAU SET GioChuan = @g, NgaySua = @Now, NguoiSua = @iUserName WHERE Id = @mauId;
                    SET @kq = N'Giờ chuẩn → ' + FORMAT(@g, '0.##');
                END
                ELSE IF @loai = 'HESO'
                BEGIN
                    DECLARE @h decimal(18,2) = TRY_CAST(REPLACE(@gt, ',', '.') AS decimal(18,2));
                    IF @h IS NULL OR @h < 1.0 OR @h > 1.5 THROW 50467, N'Hệ số độ khó trong khoảng 1,0 – 1,5.', 1;
                    UPDATE dbo.DUAN_CONGVIEC_MAU SET HeSoKho = @h, NgaySua = @Now, NguoiSua = @iUserName WHERE Id = @mauId;
                    SET @kq = N'Hệ số → ' + FORMAT(@h, '0.0#');
                END
                ELSE IF @loai = 'OT'
                BEGIN
                    UPDATE dbo.DUAN_CONGVIEC_MAU SET ThuongOT = CASE WHEN @gt IN ('1', 'true') THEN 1 ELSE 0 END, NgaySua = @Now, NguoiSua = @iUserName WHERE Id = @mauId;
                    SET @kq = CASE WHEN @gt IN ('1', 'true') THEN N'Bật «Thường làm ngoài giờ»' ELSE N'Bỏ «Thường làm ngoài giờ»' END;
                END
                ELSE IF @loai = 'NGUNG'
                BEGIN
                    UPDATE dbo.DUAN_CONGVIEC_MAU SET IsActived = 0, NgaySua = @Now, NguoiSua = @iUserName WHERE Id = @mauId;
                    INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, LyDo, Nguoi) VALUES (@mauId, @ma, 'NGUNG', N'Đề xuất tự động #' + CAST(@id AS nvarchar(10)), @iUserName);
                    SET @kq = N'Đã ngừng mẫu';
                END
                ELSE IF @loai = 'TUKHOA'
                BEGIN
                    DECLARE @tk nvarchar(100) = LEFT(@gt, 100);
                    IF @tk NOT LIKE N'[%]%[%]' SET @tk = N'%' + LTRIM(RTRIM(dbo.fn_DUAN_CongViecMau_BoDau(@tk))) + N'%';
                    IF LEN(REPLACE(REPLACE(@tk, N'%', N''), N' ', N'')) < 3 THROW 50486, N'Từ khoá quá ngắn.', 1;
                    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @ma AND IsActived = 1 AND Mau = @tk)
                    BEGIN
                        DECLARE @tkTr nvarchar(max) = (SELECT Mau FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @ma AND IsActived = 1 ORDER BY Id FOR JSON PATH);
                        INSERT dbo.DUAN_CONGVIEC_MAU_TUKHOA (Ma, Mau, UuTien, TinCay, NguoiSua, NgaySua)
                        SELECT @ma, @tk, ISNULL(MIN(UuTien), 400), 2, @iUserName, @Now FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @ma AND IsActived = 1;
                        UPDATE dbo.DUAN_CONGVIEC_MAU SET PhienBan = PhienBan + 1, NgaySua = @Now, NguoiSua = @iUserName WHERE Id = @mauId;   -- bản 3: phiên bản + lịch sử
                        INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
                        VALUES (@mauId, @ma, 'TUKHOA', @tkTr, (SELECT Mau FROM dbo.DUAN_CONGVIEC_MAU_TUKHOA WHERE Ma = @ma AND IsActived = 1 ORDER BY Id FOR JSON PATH),
                                N'Đề xuất tự động #' + CAST(@id AS nvarchar(10)) + ISNULL(N' — ' + @gc, N''), @iUserName);
                    END
                    SET @kq = N'Thêm từ khoá «' + LTRIM(RTRIM(REPLACE(@tk, N'%', N''))) + N'»';
                END
                ELSE IF @loai = 'MAUMOI'
                BEGIN
                    IF ISJSON(@gt) = 0 THROW 50487, N'Thiếu thông tin mẫu mới.', 1;
                    DECLARE @mm nvarchar(30) = UPPER(LTRIM(RTRIM(JSON_VALUE(@gt, '$.Ma')))), @sk int = TRY_CAST(JSON_VALUE(@gt, '$.SoKhoi') AS int),
                            @tn nvarchar(500) = LTRIM(RTRIM(JSON_VALUE(@gt, '$.TenGoi'))),
                            @gm decimal(18,2) = TRY_CAST(REPLACE(JSON_VALUE(@gt, '$.GioChuan'), ',', '.') AS decimal(18,2)),
                            @hm decimal(18,2) = ISNULL(TRY_CAST(REPLACE(JSON_VALUE(@gt, '$.HeSoKho'), ',', '.') AS decimal(18,2)), 1),
                            @dm nvarchar(max) = LTRIM(RTRIM(JSON_VALUE(@gt, '$.DoD'))), @km nvarchar(150), @tkm nvarchar(100) = JSON_VALUE(@gt, '$.TuKhoa');
                    SELECT @km = MIN(Khoi) FROM dbo.DUAN_CONGVIEC_MAU WHERE ChiNhan = 0 AND TRY_CAST(LEFT(Khoi, CHARINDEX('.', Khoi + '.') - 1) AS int) = @sk;
                    IF @km IS NULL THROW 50465, N'Chọn khối nghiệp vụ cho mẫu mới.', 1;
                    IF @qt = 0 AND dbo.fn_DUAN_CongViecMau_PhuTrach(@iUserName, @sk) = 0 THROW 50484, N'Bạn chỉ thêm mẫu vào khối mình phụ trách.', 1;
                    IF ISNULL(@mm, N'') = N'' OR @mm LIKE N'%[^A-Z0-9-]%' THROW 50468, N'Mã chỉ gồm chữ không dấu, số và dấu «-» (ví dụ DEV-08).', 1;
                    IF EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @mm) THROW 50469, N'Mã đã có trong thư viện.', 1;
                    IF ISNULL(@tn, N'') = N'' THROW 50464, N'Nhập tên đầu việc chuẩn.', 1;
                    IF @gm IS NULL OR @gm <= 0 OR @gm > 8 THROW 50466, N'Giờ chuẩn phải > 0 và ≤ 8 giờ.', 1;
                    IF @hm < 1.0 OR @hm > 1.5 THROW 50467, N'Hệ số độ khó trong khoảng 1,0 – 1,5.', 1;
                    INSERT dbo.DUAN_CONGVIEC_MAU (Ma, Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, NguoiTao, NgaySua, NguoiSua)
                    VALUES (@mm, @km, @tn, @gm, @hm, @dm, (SELECT ISNULL(MAX(Sort), 0) + 1 FROM dbo.DUAN_CONGVIEC_MAU WHERE Khoi = @km AND ChiNhan = 0), @iUserName, @Now, @iUserName);
                    SET @mauId = SCOPE_IDENTITY();
                    INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Sau, LyDo, Nguoi)
                    SELECT Id, Ma, 'TAO', (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                           N'Đề xuất tự động #' + CAST(@id AS nvarchar(10)), @iUserName FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId;
                    IF LEN(REPLACE(REPLACE(ISNULL(@tkm, N''), N'%', N''), N' ', N'')) >= 3
                        INSERT dbo.DUAN_CONGVIEC_MAU_TUKHOA (Ma, Mau, UuTien, TinCay, NguoiSua, NgaySua) VALUES (@mm, LEFT(@tkm, 100), 400, 2, @iUserName, @Now);
                    UPDATE dbo.DUAN_CONGVIEC_MAU_DEXUAT SET Ma = @mm, SoKhoi = @sk WHERE Id = @id;
                    SET @kq = N'Thêm mẫu ' + @mm;
                END
                IF @loai IN ('GIO', 'HESO', 'OT')
                    INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi)
                    SELECT Id, Ma, 'SUA', @truoc, (SELECT Khoi, TenGoi, GioChuan, HeSoKho, DoD, Sort, ThuongOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                           N'Đề xuất tự động #' + CAST(@id AS nvarchar(10)) + ISNULL(N' — ' + @gc, N''), @iUserName
                    FROM dbo.DUAN_CONGVIEC_MAU WHERE Id = @mauId;
                UPDATE dbo.DUAN_CONGVIEC_MAU_DEXUAT SET TrangThai = 'CHAPNHAN', NguoiXuLy = @iUserName, NgayXuLy = @Now, GhiChu = @gc, KetQua = @kq,
                       GiaTriMoi = CASE WHEN @gtSua IS NOT NULL THEN @gtSua ELSE GiaTriMoi END
                WHERE Id = @id;
                FETCH NEXT FROM cx INTO @id, @loai, @ma, @gt, @soKhoiDx;
            END
            CLOSE cx; DEALLOCATE cx;
        END
        COMMIT;
        SELECT d.Id, d.TrangThai, d.KetQua FROM dbo.DUAN_CONGVIEC_MAU_DEXUAT d JOIN @ids i ON i.Id = d.Id;
        RETURN;
    END

    /* ---------- rsdaras: «Đã rà soát kỳ này» cho một khối — đề xuất còn chờ của khối → Bỏ qua ---------- */
    IF @iLenh = 'rsdaras'
    BEGIN
        DECLARE @kr int = TRY_CAST(JSON_VALUE(@j, '$.SoKhoi') AS int), @gcr nvarchar(1000) = LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu'))), @nb int;
        IF @kr IS NULL THROW 50488, N'Chọn khối.', 1;
        IF @qt = 0 AND dbo.fn_DUAN_CongViecMau_PhuTrach(@iUserName, @kr) = 0 THROW 50484, N'Bạn chỉ xác nhận rà soát khối mình phụ trách.', 1;
        BEGIN TRAN;
        UPDATE dbo.DUAN_CONGVIEC_MAU_DEXUAT SET TrangThai = 'BOQUA', NguoiXuLy = @iUserName, NgayXuLy = @Now,
               GhiChu = ISNULL(@gcr + N' — ', N'') + N'Đã rà soát kỳ ' + RIGHT(@dot, 2) + N'/' + LEFT(@dot, 4) + N', giữ nguyên.'
        WHERE TrangThai = 'CHO' AND SoKhoi = @kr;
        SET @nb = @@ROWCOUNT;
        INSERT dbo.DUAN_CONGVIEC_MAU_RASOAT (Dot, SoKhoi, SoBoQua, Nguoi, GhiChu) VALUES (@dot, @kr, @nb, @iUserName, @gcr);
        COMMIT;
        SELECT @nb SoBoQua;
        RETURN;
    END

    /* ---------- rspt: người phụ trách từng khối + gợi ý (người duyệt mặc định của nhiều nhân viên nhất trong phòng ban hợp khối) ---------- */
    IF @iLenh = 'rspt'
    BEGIN
        IF OBJECT_ID('tempdb..#nv') IS NOT NULL DROP TABLE #nv;
        SELECT t.Id, dbo.fn_DUAN_CongViecMau_BoDau(pb.TenGoi) PB, dbo.fn_QCV_NguoiDuyetMacDinh(t.Id) QL
        INTO #nv
        FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId
        JOIN dbo.DM_PHONGBAN pb ON pb.Id = COALESCE(ns.PhongBanId, t.PhongBanId)
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND ISNULL(ns.LoaiNhanVienId, 0) NOT IN (7, 9);
        DECLARE @map TABLE (SoKhoi int, Mau nvarchar(50));
        INSERT @map VALUES (1, N'% du an %'), (1, N'%giam doc%'), (2, N'%ky thuat%'), (3, N'%ky thuat%'), (4, N'%ky thuat%'),
                           (5, N'% du an %'), (6, N'%chinh ly%'), (6, N'%so hoa%'), (7, N'%trien khai%'), (8, N'%hanh chinh%'), (8, N'%nhan su%'), (8, N'%ke toan%');
        ;WITH g AS (
            SELECT m.SoKhoi, n.QL, COUNT(DISTINCT n.Id) So, ROW_NUMBER() OVER (PARTITION BY m.SoKhoi ORDER BY COUNT(DISTINCT n.Id) DESC) Rn
            FROM @map m JOIN #nv n ON n.PB LIKE m.Mau
            JOIN dbo.TAIKHOAN q ON q.Id = n.QL AND ISNULL(q.IsDeleted, 0) = 0 AND ISNULL(q.IsActived, 1) = 1
            WHERE n.QL IS NOT NULL GROUP BY m.SoKhoi, n.QL)
        SELECT k.SoKhoi, k.Khoi TenKhoi,
               (SELECT CAST(p.TaiKhoanId AS varchar(36)) Id, t.UserName,
                       ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))), ''), t.UserName) HoTen
                FROM dbo.DUAN_CONGVIEC_MAU_PHUTRACH p JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId WHERE p.SoKhoi = k.SoKhoi FOR JSON PATH) PhuTrach,
               CAST(g.QL AS varchar(36)) GoiYId, gt.UserName GoiYUser,
               ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(gt.HoLot, '') + ' ' + ISNULL(gt.Ten, ''))), ''), gt.UserName) GoiYHoTen, g.So GoiYSoNhanVien
        FROM (SELECT TRY_CAST(LEFT(Khoi, CHARINDEX('.', Khoi + '.') - 1) AS int) SoKhoi, MIN(Khoi) Khoi
              FROM dbo.DUAN_CONGVIEC_MAU WHERE ChiNhan = 0 GROUP BY TRY_CAST(LEFT(Khoi, CHARINDEX('.', Khoi + '.') - 1) AS int)) k
        LEFT JOIN g ON g.SoKhoi = k.SoKhoi AND g.Rn = 1
        LEFT JOIN dbo.TAIKHOAN gt ON gt.Id = g.QL
        ORDER BY k.SoKhoi;
        RETURN;
    END

    /* ---------- rsnguoi: tìm tài khoản để chọn người phụ trách ---------- */
    IF @iLenh = 'rsnguoi'
    BEGIN
        DECLARE @tim nvarchar(200) = N'%' + LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Tim'), N''))) + N'%';
        SELECT TOP 20 CAST(t.Id AS varchar(36)) Id, t.UserName,
               ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))), ''), t.UserName) HoTen, pb.TenGoi PhongBan
        FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = COALESCE(ns.PhongBanId, t.PhongBanId)
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
          AND (t.UserName LIKE @tim COLLATE Latin1_General_CI_AI OR (ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, '')) LIKE @tim COLLATE Latin1_General_CI_AI)
        ORDER BY t.Ten, t.UserName;
        RETURN;
    END

    /* ---------- rsot: đơn giá ước tính tiền OT (đọc mở) ---------- */
    IF @iLenh = 'rsot'
    BEGIN
        SELECT (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'QCV_OT_UOCTINH') OtUocTinh, 80000 MacDinh;
        RETURN;
    END

    /* ================= Từ đây: chỉ quản trị thư viện ================= */
    IF @qt = 0 THROW 50489, N'Chỉ admin / Hành chính / người được phân quyền (Thêm/Cập nhật «Quy chế lương – thưởng & KPI») mới làm được thao tác này.', 1;

    /* ---------- rsptluu: đặt người phụ trách một khối ($.SoKhoi, $.DanhSach = mảng TaiKhoanId) ---------- */
    IF @iLenh = 'rsptluu'
    BEGIN
        DECLARE @kp int = TRY_CAST(JSON_VALUE(@j, '$.SoKhoi') AS int), @cuPT nvarchar(max), @moiPT nvarchar(max);
        IF @kp IS NULL THROW 50488, N'Chọn khối.', 1;
        DECLARE @ds TABLE (Id uniqueidentifier PRIMARY KEY);
        INSERT @ds SELECT DISTINCT t.Id FROM OPENJSON(@j, '$.DanhSach') x JOIN dbo.TAIKHOAN t ON t.Id = TRY_CAST(x.value AS uniqueidentifier)
        WHERE ISNULL(t.IsDeleted, 0) = 0;
        SELECT @cuPT = (SELECT t.UserName FROM dbo.DUAN_CONGVIEC_MAU_PHUTRACH p JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId WHERE p.SoKhoi = @kp FOR JSON PATH);
        BEGIN TRAN;
        DELETE dbo.DUAN_CONGVIEC_MAU_PHUTRACH WHERE SoKhoi = @kp AND TaiKhoanId NOT IN (SELECT Id FROM @ds);
        INSERT dbo.DUAN_CONGVIEC_MAU_PHUTRACH (SoKhoi, TaiKhoanId, NguoiGan) SELECT @kp, d.Id, @iUserName FROM @ds d
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_MAU_PHUTRACH p WHERE p.SoKhoi = @kp AND p.TaiKhoanId = d.Id);
        SELECT @moiPT = (SELECT t.UserName FROM dbo.DUAN_CONGVIEC_MAU_PHUTRACH p JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId WHERE p.SoKhoi = @kp FOR JSON PATH);
        IF ISNULL(@cuPT, N'') <> ISNULL(@moiPT, N'')
            INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, LyDo, Nguoi) VALUES (0, CONCAT('KHOI-', @kp), 'PHUTRACH', @cuPT, @moiPT, NULL, @iUserName);
        COMMIT;
        SELECT @kp SoKhoi, @moiPT PhuTrach;
        RETURN;
    END

    /* ---------- rschluu: cấu hình rà soát ---------- */
    IF @iLenh = 'rschluu'
    BEGIN
        DECLARE @c nvarchar(max) = JSON_QUERY(@j, '$.CauHinh'), @cCu nvarchar(max) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TVCV_RASOAT');
        IF @c IS NULL THROW 50480, N'Dữ liệu gửi lên không hợp lệ.', 1;
        DECLARE @ck int = TRY_CAST(JSON_VALUE(@c, '$.ChuKy') AS int), @lg int = TRY_CAST(JSON_VALUE(@c, '$.LechGio') AS int),
                @nm int = TRY_CAST(JSON_VALUE(@c, '$.SoViecToiThieu') AS int), @cm int = TRY_CAST(JSON_VALUE(@c, '$.CumToiThieu') AS int),
                @to int = TRY_CAST(JSON_VALUE(@c, '$.TyLeOT') AS int), @nl int = TRY_CAST(JSON_VALUE(@c, '$.NgayNhacLai') AS int),
                @lt int = TRY_CAST(JSON_VALUE(@c, '$.NgayLeoThang') AS int), @bat int = TRY_CAST(JSON_VALUE(@c, '$.Bat') AS int);
        IF @ck NOT IN (1, 3, 6) THROW 50490, N'Chu kỳ là 1, 3 hoặc 6 tháng.', 1;
        IF @lg NOT BETWEEN 10 AND 100 OR @to NOT BETWEEN 10 AND 100 THROW 50491, N'Ngưỡng lệch / tỷ lệ OT trong khoảng 10–100%.', 1;
        IF @nm NOT BETWEEN 3 AND 200 OR @cm NOT BETWEEN 3 AND 200 THROW 50492, N'Số việc tối thiểu trong khoảng 3–200.', 1;
        IF @nl NOT BETWEEN 1 AND 60 OR @lt NOT BETWEEN 2 AND 90 OR @lt < @nl THROW 50493, N'Ngày nhắc lại 1–60, ngày báo quản trị 2–90 và không nhỏ hơn ngày nhắc lại.', 1;
        DECLARE @cMoi nvarchar(400) = (SELECT CASE WHEN @bat = 0 THEN 0 ELSE 1 END Bat, @ck ChuKy, @lg LechGio, @nm SoViecToiThieu, @cm CumToiThieu,
                                              @to TyLeOT, @nl NgayNhacLai, @lt NgayLeoThang FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @cMoi, NguoiSua = @iUserName, NgaySua = @Now WHERE Khoa = 'TVCV_RASOAT';
        IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua) VALUES ('TVCV_RASOAT', @cMoi, N'Thư viện công việc chuẩn — rà soát tự động định kỳ', @iUserName);
        INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, Nguoi) VALUES (0, 'CAUHINH', 'CAUHINH', @cCu, @cMoi, @iUserName);
        SELECT @cMoi CauHinh;
        RETURN;
    END

    /* ---------- rsotluu: đơn giá ước tính tiền OT (Dashboard công việc › «Của tôi»; số chính thức ở Sổ lương) ---------- */
    IF @iLenh = 'rsotluu'
    BEGIN
        DECLARE @dg decimal(18,0) = TRY_CAST(JSON_VALUE(@j, '$.DonGia') AS decimal(18,0)), @otCu nvarchar(max) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'QCV_OT_UOCTINH');
        IF @dg IS NULL OR @dg < 0 OR @dg > 10000000 THROW 50494, N'Đơn giá là số từ 0 đến 10.000.000 đ/giờ.', 1;
        DECLARE @otMoi nvarchar(100) = (SELECT @dg DonGia FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @otMoi, NguoiSua = @iUserName, NgaySua = @Now WHERE Khoa = 'QCV_OT_UOCTINH';
        IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua) VALUES ('QCV_OT_UOCTINH', @otMoi, N'Đơn giá ước tính tiền OT (đ/giờ) — Dashboard công việc', @iUserName);
        INSERT dbo.DUAN_CONGVIEC_MAU_LS (MauId, Ma, ThaoTac, Truoc, Sau, Nguoi) VALUES (0, 'OT', 'CAUHINH', @otCu, @otMoi, @iUserName);
        SELECT @otMoi OtUocTinh;
        RETURN;
    END

    /* ---------- rsphantich: phân tích ngay (không chờ mùng 1) — không gửi chuông ---------- */
    IF @iLenh = 'rsphantich'
    BEGIN
        DECLARE @r TABLE (Chay int, SoDeXuatCho int);
        INSERT @r EXEC dbo.sp_DUAN_CongViecMau_TuDong @iPhanTichNgay = 1, @iNguoi = @iUserName;
        SELECT * FROM @r;
        RETURN;
    END;

    THROW 50480, N'Lệnh không hợp lệ.', 1;
END
GO
