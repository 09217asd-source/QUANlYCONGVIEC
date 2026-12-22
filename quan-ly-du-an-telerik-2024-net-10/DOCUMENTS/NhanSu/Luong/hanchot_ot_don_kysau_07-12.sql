/* 07/12/2026 — HẠN CHỐT CÔNG THÁNG + GIỜ OT DỒN KỲ SAU (luồng Người quản lý chấm công, mục 4)
   Yêu cầu chủ dự án: chốt bảng chấm công + OT tháng M trước hạn ngày 01 tháng M+1; chốt trễ → chỉ tính lương cơ bản (giữ nguyên
   lương theo ngày công VÀ phụ cấp — «không bỏ gì cả»), giờ OT tháng M dồn sang kỳ lương tháng M+1.
   - Cấu hình chung HT_CAUHINH_CHUNG khoá CC_HAN_CHOT = {"Bat":true,"HanNgay":1,"TuThang":"2026-12"} (sửa ở Cấu hình chung).
       HanNgay: hạn là HẾT ngày HanNgay của tháng sau (1 = hết ngày 01). TuThang: áp từ kỳ công này (tháng trước đó không xét).
   - dbo.fn_HR_CongThang_ChotTre(@TaiKhoanId, @Thang): «đã chốt» = HR_CONG_THANG.TrangThai >= 2 (Kế toán duyệt / ceo chốt),
       lúc chốt = COALESCE(NgayDuyet2, NgayChot). Trễ = chốt sau hạn, hoặc quá hạn mà chưa chốt (không có dòng = chưa chốt).
   - dbo.sp_HR_SOLUONG_GioCong (nguồn giờ OT duy nhất của Sổ lương — cột K + sheet Thống kê làm thêm giờ / PC THEM GIO):
       tháng M trễ → SoGioOT / SoGioCongOTWeekend của M = 0 (OtDonRa / OtCtDonRa ghi số dồn đi);
       tháng M cộng OT của các tháng liền trước bị trễ liên tiếp (tối đa 6 tháng, không trước TuThang) (OtDonVao / OtCtDonVao).
       GocOT / GocOTCT giữ số gốc thống kê + SoSua tăng 1 → Sổ lương kSong tự đổi cột K theo số dồn; tháng đã duyệt/chi (DuyetLuong >= 2)
       Sổ lương giữ số đã lưu (khoaLuu) — không đổi số tháng đã chi.
   Phục hồi: _saoluu_sp_HR_SOLUONG_GioCong_truoc_hanchot_07-12.sql (CREATE OR ALTER) + DELETE HT_CAUHINH_CHUNG WHERE Khoa = 'CC_HAN_CHOT'
       (hoặc tắt nhanh: GiaTri Bat=false) + DROP FUNCTION dbo.fn_HR_CongThang_ChotTre.
   Đã chạy: DEV 07/12 ✓ (thử 5 ca, kết quả T11/T12 hiện tại không đổi) · PROD 07/12 ✓ (chủ dự án «Chạy PROD»; md5 khớp: GioCong 472FFAF6…, fn CE00E687…; T11/T12 PROD không đổi số) */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_HAN_CHOT')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('CC_HAN_CHOT', N'{"Bat":true,"HanNgay":1,"TuThang":"2026-12"}',
            N'Hạn chốt bảng chấm công + OT tháng: hết ngày HanNgay tháng sau; chốt trễ → giờ OT dồn sang kỳ lương tháng sau (lương cơ bản, phụ cấp giữ nguyên). TuThang: áp từ kỳ công.',
            'claude:hanchot-0712', GETDATE());
GO
CREATE OR ALTER FUNCTION dbo.fn_HR_CongThang_ChotTre (@TaiKhoanId UNIQUEIDENTIFIER, @Thang DATE)
RETURNS TABLE
AS RETURN
WITH cf AS (
    SELECT Bat     = ISNULL(TRY_CAST(JSON_VALUE(c.GiaTri, '$.Bat') AS BIT), 0),
           HanNgay = CASE WHEN TRY_CAST(JSON_VALUE(c.GiaTri, '$.HanNgay') AS INT) BETWEEN 1 AND 28 THEN TRY_CAST(JSON_VALUE(c.GiaTri, '$.HanNgay') AS INT) ELSE 1 END,
           TuThang = TRY_CAST(JSON_VALUE(c.GiaTri, '$.TuThang') + '-01' AS DATE),
           Thang1  = DATEFROMPARTS(YEAR(@Thang), MONTH(@Thang), 1)
    FROM (SELECT GiaTri = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_HAN_CHOT')) c),
h AS (
    SELECT cf.*, ApDung = CASE WHEN cf.Bat = 1 AND cf.TuThang IS NOT NULL AND cf.Thang1 >= cf.TuThang THEN 1 ELSE 0 END,
           HanChot = DATEADD(DAY, cf.HanNgay - 1, DATEADD(MONTH, 1, cf.Thang1)),     -- ngày hạn (hết ngày này)
           HetHan  = DATEADD(DAY, cf.HanNgay, DATEADD(MONTH, 1, cf.Thang1)),         -- từ lúc này là trễ
           ChotLuc = (SELECT TOP 1 CASE WHEN t.TrangThai >= 2 THEN COALESCE(t.NgayDuyet2, t.NgayChot) END
                      FROM dbo.HR_CONG_THANG t WHERE t.TaiKhoanId = @TaiKhoanId AND t.Thang = cf.Thang1)
    FROM cf)
SELECT ApDung, HanChot = CAST(HanChot AS DATE), HetHan, ChotLuc,
       ChotTre = CAST(CASE WHEN ApDung = 0 OR @TaiKhoanId IS NULL THEN 0
                           WHEN ChotLuc IS NOT NULL THEN CASE WHEN ChotLuc >= HetHan THEN 1 ELSE 0 END
                           WHEN GETDATE() >= HetHan THEN 1 ELSE 0 END AS BIT)
FROM h;
GO
/* 01/12/2026 — Sổ lương: sheet «Thống kê giờ công» và «Thống kê làm thêm giờ» lấy ĐÚNG hàm hệ thống sp_ThongKe_SoGioCongNhanVien
   (EXEC sp_ThongKe_SoGioCongNhanVien @iTuNgay = đầu tháng, @iDenNgay = cuối tháng, @iDonViId = đơn vị đang lọc, @iPhongBanId = NULL).
   Số đã sửa trên trang thống kê (HR_GIOCONG_DIEUCHINH: SoGioCong / SoGioOT / SoGioCongOTWeekend / SoNgayChamCong, IsHieuLuc = 1) được áp,
   kèm số gốc để hiện «đã sửa». Cột như file lương (sheet ThongKeGioCong):
     Ngày làm = giờ công ÷ 8 · Giờ công · OT ngày thường · OT cuối tuần · Ngày chấm công · Lệch = ngày làm − ngày chấm công · nghỉ phép (ngày).
   07/12/2026 — hạn chốt công tháng (CC_HAN_CHOT, fn_HR_CongThang_ChotTre): tháng chốt trễ → OT về 0, dồn sang kỳ sau
     (OtDonRa/OtCtDonRa · OtDonVao/OtCtDonVao/SoThangDonVao · ChotTre · HanChot); giờ công, ngày công, phụ cấp không đổi.
   Cầu nối /Payroll/TncnApi/gc-tk (đọc). PROD + DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_GioCong
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @DonVi UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.DonViId') AS UNIQUEIDENTIFIER);
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 50301, N'Chọn kỳ (tháng/năm).', 1;
    DECLARE @Tu DATETIME = DATEFROMPARTS(@Nam, @Thang, 1); DECLARE @Den DATETIME = EOMONTH(@Tu);
    CREATE TABLE #g (STT BIGINT NULL, UserName NVARCHAR(256) NULL, HoTen NVARCHAR(500) NULL, TenPhongBan NVARCHAR(500) NULL,
                     SoGioCong FLOAT NULL, SoGioOT FLOAT NULL, SoGioCongOTWeekend FLOAT NULL, SoNgayChamCong FLOAT NULL,
                     TongGioHuongLuong FLOAT NULL, TongGioKhongHuongLuong FLOAT NULL, TongSoGioCongTieuChuan FLOAT NULL, TongSoNgayCongTieuChuan FLOAT NULL);
    INSERT #g EXEC dbo.sp_ThongKe_SoGioCongNhanVien @iTuNgay = @Tu, @iDenNgay = @Den, @iDonViId = @DonVi, @iPhongBanId = NULL;
    ;WITH dc AS (SELECT d.UserName, d.Cot, d.GiaTriMoi, ROW_NUMBER() OVER (PARTITION BY d.UserName, d.Cot ORDER BY d.Id DESC) rn
                 FROM dbo.HR_GIOCONG_DIEUCHINH d WHERE d.Nam = @Nam AND d.Thang = @Thang AND d.IsHieuLuc = 1 AND d.Loai = 'SUA' AND d.ChiTietId IS NULL)
    SELECT g.*,
           Gio = COALESCE((SELECT TOP 1 GiaTriMoi FROM dc WHERE dc.UserName = g.UserName AND dc.Cot = 'SoGioCong' AND rn = 1), g.SoGioCong),
           OT = COALESCE((SELECT TOP 1 GiaTriMoi FROM dc WHERE dc.UserName = g.UserName AND dc.Cot = 'SoGioOT' AND rn = 1), g.SoGioOT),
           OTCT = COALESCE((SELECT TOP 1 GiaTriMoi FROM dc WHERE dc.UserName = g.UserName AND dc.Cot = 'SoGioCongOTWeekend' AND rn = 1), g.SoGioCongOTWeekend),
           NgayCC = COALESCE((SELECT TOP 1 GiaTriMoi FROM dc WHERE dc.UserName = g.UserName AND dc.Cot = 'SoNgayChamCong' AND rn = 1), g.SoNgayChamCong),
           SoSua = (SELECT COUNT(*) FROM dc WHERE dc.UserName = g.UserName AND rn = 1),
           TkId = (SELECT TOP 1 t.Id FROM dbo.TAIKHOAN t WHERE t.UserName = g.UserName ORDER BY ISNULL(t.IsDeleted, 0)),
           ChotTre = CAST(0 AS BIT), HanChot = CAST(NULL AS DATE),
           OtDonRa = CAST(0 AS FLOAT), OtCtDonRa = CAST(0 AS FLOAT), OtDonVao = CAST(0 AS FLOAT), OtCtDonVao = CAST(0 AS FLOAT),
           SoThangDonVao = 0, ConChuoi = CAST(1 AS BIT)
    INTO #x FROM #g g;

    /* Tháng này chốt trễ → OT dồn đi */
    UPDATE x SET ChotTre = f.ChotTre, HanChot = CASE WHEN f.ApDung = 1 THEN f.HanChot END,
                 OtDonRa = CASE WHEN f.ChotTre = 1 THEN ISNULL(x.OT, 0) ELSE 0 END,
                 OtCtDonRa = CASE WHEN f.ChotTre = 1 THEN ISNULL(x.OTCT, 0) ELSE 0 END
    FROM #x x CROSS APPLY dbo.fn_HR_CongThang_ChotTre(x.TkId, @Tu) f;

    /* Cộng OT dồn từ các tháng liền trước bị chốt trễ liên tiếp (tối đa 6 tháng) */
    DECLARE @TuThang DATE = (SELECT TOP 1 TRY_CAST(JSON_VALUE(GiaTri, '$.TuThang') + '-01' AS DATE) FROM dbo.HT_CAUHINH_CHUNG
                             WHERE Khoa = 'CC_HAN_CHOT' AND ISNULL(TRY_CAST(JSON_VALUE(GiaTri, '$.Bat') AS BIT), 0) = 1);
    DECLARE @k INT = 1, @Mk DATETIME, @MkDen DATETIME, @NamK INT, @ThangK INT;
    CREATE TABLE #p (STT BIGINT NULL, UserName NVARCHAR(256) NULL, HoTen NVARCHAR(500) NULL, TenPhongBan NVARCHAR(500) NULL,
                     SoGioCong FLOAT NULL, SoGioOT FLOAT NULL, SoGioCongOTWeekend FLOAT NULL, SoNgayChamCong FLOAT NULL,
                     TongGioHuongLuong FLOAT NULL, TongGioKhongHuongLuong FLOAT NULL, TongSoGioCongTieuChuan FLOAT NULL, TongSoNgayCongTieuChuan FLOAT NULL);
    WHILE @TuThang IS NOT NULL AND @k <= 6
    BEGIN
        SET @Mk = DATEADD(MONTH, -@k, @Tu);
        IF @Mk < @TuThang BREAK;
        UPDATE x SET ConChuoi = 0 FROM #x x OUTER APPLY dbo.fn_HR_CongThang_ChotTre(x.TkId, @Mk) f
        WHERE x.ConChuoi = 1 AND ISNULL(f.ChotTre, 0) = 0;
        IF NOT EXISTS (SELECT 1 FROM #x WHERE ConChuoi = 1) BREAK;
        SELECT @MkDen = EOMONTH(@Mk), @NamK = YEAR(@Mk), @ThangK = MONTH(@Mk);
        TRUNCATE TABLE #p;
        INSERT #p EXEC dbo.sp_ThongKe_SoGioCongNhanVien @iTuNgay = @Mk, @iDenNgay = @MkDen, @iDonViId = @DonVi, @iPhongBanId = NULL;
        ;WITH dc AS (SELECT d.UserName, d.Cot, d.GiaTriMoi, ROW_NUMBER() OVER (PARTITION BY d.UserName, d.Cot ORDER BY d.Id DESC) rn
                     FROM dbo.HR_GIOCONG_DIEUCHINH d WHERE d.Nam = @NamK AND d.Thang = @ThangK AND d.IsHieuLuc = 1 AND d.Loai = 'SUA' AND d.ChiTietId IS NULL),
             p AS (SELECT p.UserName,
                          OT = ISNULL(COALESCE((SELECT TOP 1 GiaTriMoi FROM dc WHERE dc.UserName = p.UserName AND dc.Cot = 'SoGioOT' AND rn = 1), p.SoGioOT), 0),
                          OTCT = ISNULL(COALESCE((SELECT TOP 1 GiaTriMoi FROM dc WHERE dc.UserName = p.UserName AND dc.Cot = 'SoGioCongOTWeekend' AND rn = 1), p.SoGioCongOTWeekend), 0)
                   FROM #p p)
        UPDATE x SET OtDonVao = x.OtDonVao + p.OT, OtCtDonVao = x.OtCtDonVao + p.OTCT,
                     SoThangDonVao = x.SoThangDonVao + CASE WHEN p.OT + p.OTCT > 0 THEN 1 ELSE 0 END
        FROM #x x JOIN p ON p.UserName = x.UserName WHERE x.ConChuoi = 1;
        SET @k += 1;
    END

    SELECT (SELECT Nam = @Nam, Thang = @Thang, DonViId = @DonVi,
        Dong = JSON_QUERY(ISNULL((
            SELECT STT, UserName, HoTen, TenPhongBan,
                   SoGioCong = Gio, SoGioOT = ISNULL(OT, 0) - OtDonRa + OtDonVao, SoGioCongOTWeekend = ISNULL(OTCT, 0) - OtCtDonRa + OtCtDonVao, SoNgayChamCong = NgayCC,
                   TongSoNgayLamViec = ROUND(ISNULL(Gio, 0) / 8.0, 2), TongSoGioCongTieuChuan = Gio,
                   LechNgaySoVoiMayChamCong = ROUND(ISNULL(Gio, 0) / 8.0, 2) - ISNULL(NgayCC, 0),
                   TongNgayHuongLuong = ROUND(ISNULL(TongGioHuongLuong, 0) / 8.0, 2), TongNgayKhongHuongLuong = ROUND(ISNULL(TongGioKhongHuongLuong, 0) / 8.0, 2),
                   GioTieuChuanThang = TongSoGioCongTieuChuan, NgayTieuChuanThang = TongSoNgayCongTieuChuan,
                   GocGio = SoGioCong, GocOT = SoGioOT, GocOTCT = SoGioCongOTWeekend, GocNgayCC = SoNgayChamCong,
                   SoSua = SoSua + CASE WHEN OtDonRa + OtCtDonRa + OtDonVao + OtCtDonVao <> 0 THEN 1 ELSE 0 END,
                   ChotTre, HanChot, OtTruocDon = OT, OtCtTruocDon = OTCT,
                   OtDonRa, OtCtDonRa, OtDonVao, OtCtDonVao, SoThangDonVao
            FROM #x ORDER BY STT FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
