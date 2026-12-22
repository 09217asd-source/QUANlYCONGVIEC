/* =====================================================================================================================
   10/12/2026 — TRUY THU CUỐI NĂM THEO ĐIỂM TRỪ KPI «THIẾU CHẤM CÔNG» (chủ dự án «Làm tiếp truy thu cuối năm theo điểm trừ KPI»;
   trước đó: «xem như trả tạm ứng … quyền duyệt vẫn là kế toán và ceo», «gợi ý truy thu trong cuối năm, tổng hợp theo trừ điểm kpi»).

   Nguyên tắc
   - Bảng lương các tháng đã chi GIỮ NGUYÊN. Truy thu là khoản riêng (coi như hoàn tạm ứng), chỉ GỢI Ý → kế toán duyệt → ceo duyệt.
   - Chỉ tháng đã chi (HR_LUONG_KY_CHITRA.TrangThai = 1), chỉ người BỊ TRỪ ĐIỂM THIEU_CHAMCONG trong điểm tháng (HR_DIEMTHANG),
     chỉ ngày «không chấm cả ngày» (V) đã xác nhận (fn_HR_ThieuChamCong_Ngay Tinh = 1). Ngày thiếu giờ ra (TR) không tính tiền.
   - Số ngày truy thu = MIN(số ngày V tính, điểm THIEU_CHAMCONG ÷ điểm mỗi ngày) → đúng bằng số ngày đã bị trừ KPI (đã qua trần).
   - Đơn giá ngày = (Lương theo ngày công + cơm trưa + xăng xe của bảng lương tháng đó) ÷ ngày công CHUẨN (thận trọng: nhiều dòng
     bảng lương để ngày công thực tế = 0). Số tiền làm tròn nghìn.
   - Kế toán (ceo hoặc quyền DUYỆT «Lương hàng tháng» payrollcontroller) duyệt / giảm (không tăng quá gợi ý) / bỏ — bắt buộc lý do khi
     giảm / bỏ / trả lại; ceo duyệt cuối. Lập lại gợi ý không đè dòng đã duyệt (ghi «gợi ý mới» để thấy lệch).
   - Mọi thao tác ghi lịch sử HR_TRUYTHU_CUOINAM_LS (trước/sau), phục hồi theo lần.
   - Thu thực tế: [bản 2, 10/12] TRỪ VÀO THƯỞNG CUỐI NĂM khi chốt thưởng năm (sp_THUONGNAM_Tinh, tệp truythu_tru_thuongnam_10-12.sql):
     số ceo đã duyệt trừ dần theo tháng vào thưởng người đó, ghi DaThu / ThuQua='THUONGNAM'; dòng đã trừ KHOÁ (không sửa / bỏ / trả lại / phục hồi).
     Phần thưởng không đủ = «còn nợ».
   - [bản 6, 10/12] TÊN HIỂN THỊ «NHẮC NHỞ CHẤM CÔNG» (chủ dự án: «tên truy thu: ghi nhắc nhở, để nhân viên có ý thức, cũng chưa chắc trừ,
     cảnh báo xem lại») — bảng/SP giữ tên cũ (HR_TRUYTHU_*), chỉ đổi chữ; GOIY báo chuông chính người đó mỗi người-tháng một lần
     (khoá NHACNHO_CC|Nam-Thang|TaiKhoanId, link «Công của tôi» đúng tháng).
   - [bản 7, 10/12] KHUYẾN KHÍCH CHUYÊN CẦN (chủ dự án: «chấm công đi làm mang tính chuyên cần, việc trừ hãy tính toán làm sao khuyến khích
     mọi người làm tốt»; chọn cả 4 cách). Tham số HT_CAUHINH_CHUNG «TRUYTHU_CUOINAM» (HanhDong CAUHINH / Cấu hình chung):
     · LanDauChiNhac (mặc định true): tháng ĐẦU TIÊN trong năm có ngày vắng chỉ nhắc, không tính tiền.
     · MienNgayDauNam (mặc định 3): miễn N ngày vắng đầu năm (tính từ các tháng sau tháng đầu, cộng dồn theo tháng).
     · TienBoGiamPhanTram (mặc định 50): mỗi tháng SAU tháng đó đủ chuyên cần (có bảng công, đã hết tháng, 0 ngày vắng) giảm P% số tiền tháng đó
       → 2 tháng tốt liền là về 0. Lập lại gợi ý cập nhật dòng chưa duyệt; dòng đã duyệt ghi «gợi ý mới» để kế toán giảm.
     · ThuongChuyenCan (mặc định 0 = chưa bật, chỉ ceo đổi qua CAUHINH) + ChuyenCanSoThangToiThieu (mặc định 6): cả năm không ngày vắng
       → cộng vào thưởng cuối năm (sp_THUONGNAM_Tinh, bảng HR_THUONGNAM_CHUYENCAN).
     SoTienGoc = số trước khuyến khích, GiamGhiChu = lý do giảm. Chuông báo cả người «chỉ nhắc» (SoNgayV > 0).
   - [bản 4, 10/12] KHẤU TRỪ KỲ LƯƠNG SAU (chủ dự án «Làm tiếp phần thu thực tế truy thu» + «thiết kế bổ sung trong cấu hình cho nhập:
     mặc định 90%»): HanhDong KHAUTRU {KyNam, KyThang} — còn nợ (ceo duyệt − đã thu) ghi vào HR_BANGLUONG_THANG.KhauTruKhac (+) / ThucLinh (−)
     của kỳ CHƯA duyệt / chưa chi, mỗi người tối đa TRẦN % thực lĩnh kỳ đó (HT_CAUHINH_CHUNG «TRUYTHU_CUOINAM».TranKhauTruPhanTram,
     mặc định 90, sửa ở Cấu hình chung hoặc nút Cấu hình trong popup — HanhDong CAUHINH); chạy lại cùng kỳ = gỡ rồi tính lại; HUYKHAUTRU gỡ cả kỳ.
     Thứ tự: thưởng cuối năm trước (phải chốt thưởng năm; ceo có thể bỏ qua BoQuaThuong). Chi tiết HR_TRUYTHU_KHAUTRU + lịch sử KHAUTRU / HUY_KHAUTRU.
     Kỳ đã duyệt (TrangThaiDuyet ≥ 2) / đã chi không đổi. DaTruThuong = phần trừ vào thưởng (sp_THUONGNAM_Tinh ghi).

   Cổng JSON qua Sổ lương (/Payroll/TncnApi): tt-ds {HanhDong: DS | LS} (Xem) · tt {HanhDong: GOIY | SUA | DUYET | BO | TRALAI | PHUCHOI}
   Đã chạy: DEV 10/12/2026 (đã thử GOIY/SUA/DUYET/BO/TRALAI/PHUCHOI/LS + chặn quyền, dữ liệu thử đã xoá). PROD 10/12/2026 ✓ (md5 3E2FEBFE khớp DEV, chưa ghi dòng nào); đo PROD chỉ đọc 10/12: 29 người-tháng, 65,9tr (T1 2,1 · T4 0,6 · T5 0,9 · T7 9,6 · T8 11,2 · T9 15,3 · T10 26,3).
   Bản 2 + bản 4 (khấu trừ kỳ lương sau, trần cấu hình 90%): DEV 10/12/2026 ✓ (thử KHAUTRU/chạy lại/trần 50%/HUYKHAUTRU/kỳ đã chi/kỳ đã duyệt/chưa chốt thưởng, bảng lương ThucLinh+KhauTruKhac trả lại đúng; dữ liệu thử đã xoá). PROD 10/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 52458983 khớp DEV; cấu hình 90% đã tạo; 0 dòng truy thu, chưa khấu trừ gì; sao lưu bản trước `_bk_sp_HR_TruyThu_CuoiNam_PROD_truoc_truythu_ban4_20261210.sql`).
   Bản 6 (tên «Nhắc nhở chấm công» + chuông báo nhân viên khi lập): DEV 10/12/2026 ✓ (1 chuông / người-tháng, lập lại không trùng, link /Home/Index?tab=congtoi&ngay=…; dữ liệu thử đã xoá). PROD 10/12/2026 ✓ (chủ dự án «Chạy PROD», md5 E89BB06F khớp DEV).
   Bản 7 (khuyến khích chuyên cần): DEV 10/12/2026 ✓ (đường ghi + chuông «chỉ nhắc» + CAUHINH quyền/giới hạn, dữ liệu thử đã xoá; đo PROD chỉ đọc: 29 dòng 14 người 65,9tr → 47,1tr, 15 dòng thành «chỉ nhắc»). PROD 10/12/2026 ✓ (md5 E89BB06F khớp DEV). Sao lưu PROD trước khi chạy: _bk_<SP>_PROD_truoc_nhacnho_ban6-7_20261210.sql (cùng thư mục).
   Phục hồi: DROP PROCEDURE dbo.sp_HR_TruyThu_CuoiNam; DROP TABLE dbo.HR_TRUYTHU_CUOINAM_LS; DROP TABLE dbo.HR_TRUYTHU_CUOINAM;
   ===================================================================================================================== */
IF OBJECT_ID('dbo.HR_TRUYTHU_CUOINAM') IS NULL
CREATE TABLE dbo.HR_TRUYTHU_CUOINAM (
    Id uniqueidentifier NOT NULL CONSTRAINT PK_HR_TRUYTHU_CUOINAM PRIMARY KEY DEFAULT NEWID(),
    Nam int NOT NULL, Thang int NOT NULL, TaiKhoanId uniqueidentifier NOT NULL, NhanSuId uniqueidentifier NULL, BangLuongId uniqueidentifier NULL,
    SoNgayV int NOT NULL DEFAULT 0,             -- ngày không chấm cả ngày đã xác nhận
    SoNgay decimal(6,2) NOT NULL DEFAULT 0,     -- ngày truy thu (= ngày đã bị trừ KPI)
    NgayDs nvarchar(200) NULL,                  -- các ngày (1,2,5…)
    DiemTru decimal(9,2) NULL,                  -- điểm THIEU_CHAMCONG tháng đó
    DonGia decimal(18,0) NOT NULL DEFAULT 0, SoTienGoiY decimal(18,0) NOT NULL DEFAULT 0,
    GoiYMoi decimal(18,0) NULL,                 -- lần lập lại gợi ý sau khi đã duyệt cho số khác
    SoTienDuyet decimal(18,0) NULL,
    TrangThai tinyint NOT NULL DEFAULT 0,       -- 0 gợi ý · 1 kế toán duyệt · 2 ceo duyệt · 9 bỏ
    LyDo nvarchar(1000) NULL,
    NguoiKT nvarchar(100) NULL, NgayKT datetime NULL, NguoiCeo nvarchar(100) NULL, NgayCeo datetime NULL,
    NgayTao datetime NOT NULL DEFAULT GETDATE(), NguoiTao nvarchar(100) NULL, NgaySua datetime NULL, NguoiSua nvarchar(100) NULL,
    CONSTRAINT UX_HR_TRUYTHU_CUOINAM UNIQUE (Nam, Thang, TaiKhoanId)
);
GO
IF OBJECT_ID('dbo.HR_TRUYTHU_CUOINAM_LS') IS NULL
CREATE TABLE dbo.HR_TRUYTHU_CUOINAM_LS (
    Id int IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_TRUYTHU_CUOINAM_LS PRIMARY KEY,
    TruyThuId uniqueidentifier NOT NULL, Nam int NOT NULL, Lan uniqueidentifier NOT NULL,
    HanhDong varchar(20) NOT NULL, TruocJson nvarchar(max) NULL, SauJson nvarchar(max) NULL, LyDo nvarchar(1000) NULL,
    Nguoi nvarchar(100) NULL, Luc datetime NOT NULL DEFAULT GETDATE()
);
GO
/* bản 2 (10/12): đã thu — trừ vào thưởng cuối năm */
IF COL_LENGTH('dbo.HR_TRUYTHU_CUOINAM', 'DaThu') IS NULL
    ALTER TABLE dbo.HR_TRUYTHU_CUOINAM ADD DaThu decimal(18,0) NULL, ThuQua varchar(20) NULL, NgayThu datetime NULL, NguoiThu nvarchar(100) NULL;
GO
/* bản 4 (10/12): phần trừ vào thưởng tách riêng + chi tiết khấu trừ kỳ lương sau + cấu hình trần (mặc định 90%) */
IF COL_LENGTH('dbo.HR_TRUYTHU_CUOINAM', 'DaTruThuong') IS NULL
    ALTER TABLE dbo.HR_TRUYTHU_CUOINAM ADD DaTruThuong decimal(18,0) NULL;
GO
IF OBJECT_ID('dbo.HR_TRUYTHU_KHAUTRU') IS NULL
CREATE TABLE dbo.HR_TRUYTHU_KHAUTRU (
    Id int IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_TRUYTHU_KHAUTRU PRIMARY KEY,
    TruyThuId uniqueidentifier NOT NULL, Nam int NOT NULL,            -- năm truy thu
    KyNam int NOT NULL, KyThang int NOT NULL, BangLuongId uniqueidentifier NOT NULL,
    SoTien decimal(18,0) NOT NULL, TranPhanTram decimal(5,2) NULL,
    TrangThai tinyint NOT NULL DEFAULT 1,                              -- 1 hiệu lực · 0 đã gỡ
    NgayTao datetime NOT NULL DEFAULT GETDATE(), NguoiTao nvarchar(100) NULL, NgayHuy datetime NULL, NguoiHuy nvarchar(100) NULL
);
GO
/* bản 7 (10/12): số trước khuyến khích chuyên cần + lý do giảm */
IF COL_LENGTH('dbo.HR_TRUYTHU_CUOINAM', 'SoTienGoc') IS NULL
    ALTER TABLE dbo.HR_TRUYTHU_CUOINAM ADD SoTienGoc decimal(18,0) NULL, GiamGhiChu nvarchar(400) NULL;
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TRUYTHU_CUOINAM')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, NguoiSua) VALUES ('TRUYTHU_CUOINAM', N'{"TranKhauTruPhanTram":90}', 'claude:truythu-1012');
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_TruyThu_CuoiNam
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF ISJSON(@ThamSo) = 0 SET @ThamSo = N'{}';
    DECLARE @HD VARCHAR(12) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Nam INT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), YEAR(GETDATE())),
            @U NVARCHAR(100) = NULLIF(LTRIM(RTRIM(@Nguoi)), N''),
            @LyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N'');
    DECLARE @LaCeo BIT = ISNULL(dbo.fn_HT_LaCeo(@U), 0);
    DECLARE @LaKt BIT = CASE WHEN @LaCeo = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@U, 'payrollcontroller') & 16 <> 0 THEN 1 ELSE 0 END;
    DECLARE @Xem BIT = CASE WHEN @LaKt = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@U, 'payrollcontroller') & 1 <> 0 THEN 1 ELSE 0 END;
    IF @Xem = 0 THROW 51950, N'Bạn chưa có quyền xem Lương.', 1;
    DECLARE @Lan UNIQUEIDENTIFIER = NEWID();
    DECLARE @Ids TABLE (Id uniqueidentifier PRIMARY KEY);
    INSERT INTO @Ids SELECT DISTINCT TRY_CAST(value AS uniqueidentifier) FROM OPENJSON(@ThamSo, '$.Ids') WHERE TRY_CAST(value AS uniqueidentifier) IS NOT NULL;
    IF TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS uniqueidentifier) IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @Ids)
        INSERT INTO @Ids VALUES (TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS uniqueidentifier));

    DECLARE @Tran decimal(5,2) = ISNULL(TRY_CAST(JSON_VALUE((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TRUYTHU_CUOINAM'), '$.TranKhauTruPhanTram') AS decimal(5,2)), 90);
    IF @Tran <= 0 OR @Tran > 100 SET @Tran = 90;
    -- bản 7: khuyến khích chuyên cần
    DECLARE @cfgK nvarchar(max) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TRUYTHU_CUOINAM');
    IF ISJSON(@cfgK) = 0 SET @cfgK = N'{}';
    DECLARE @LanDau bit = CASE WHEN JSON_VALUE(@cfgK, '$.LanDauChiNhac') = 'false' THEN 0 ELSE 1 END,
            @Mien int = ISNULL(TRY_CAST(JSON_VALUE(@cfgK, '$.MienNgayDauNam') AS int), 3),
            @GiamTB decimal(5,2) = ISNULL(TRY_CAST(JSON_VALUE(@cfgK, '$.TienBoGiamPhanTram') AS decimal(5,2)), 50),
            @ThuongCC decimal(18,0) = ISNULL(TRY_CAST(JSON_VALUE(@cfgK, '$.ThuongChuyenCan') AS decimal(18,0)), 0),
            @MinThangCC int = ISNULL(TRY_CAST(JSON_VALUE(@cfgK, '$.ChuyenCanSoThangToiThieu') AS int), 6);
    IF @Mien < 0 OR @Mien > 60 SET @Mien = 3;
    IF @GiamTB < 0 OR @GiamTB > 100 SET @GiamTB = 50;
    IF @ThuongCC < 0 SET @ThuongCC = 0;
    IF @MinThangCC < 1 OR @MinThangCC > 12 SET @MinThangCC = 6;
    -- bản 2: dòng đã trừ vào thưởng cuối năm thì khoá
    IF @HD IN ('SUA', 'BO', 'TRALAI') AND EXISTS (SELECT 1 FROM dbo.HR_TRUYTHU_CUOINAM r JOIN @Ids i ON i.Id = r.Id WHERE ISNULL(r.DaThu, 0) > 0)
        THROW 51958, N'Dòng đã trừ vào thưởng cuối năm — không đổi được.', 1;

    /* ---------- GOIY: lập / cập nhật gợi ý cả năm (chỉ kế toán / ceo) ---------- */
    IF @HD = 'GOIY'
    BEGIN
        IF @LaKt = 0 THROW 51951, N'Chỉ kế toán (quyền Duyệt Lương) hoặc ceo lập nhắc nhở chấm công.', 1;
        CREATE TABLE #g (Thang int, TaiKhoanId uniqueidentifier, NhanSuId uniqueidentifier, BangLuongId uniqueidentifier, SoNgayV int, SoNgay decimal(6,2),
                         NgayDs nvarchar(200), DiemTru decimal(9,2), DonGia decimal(18,0), SoTien decimal(18,0),
                         SoTienGoc decimal(18,0) NULL, GiamGhiChu nvarchar(400) NULL);
        DECLARE @t INT = 1, @dmn decimal(9,2);
        WHILE @t <= 12
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.HR_LUONG_KY_CHITRA WHERE Nam = @Nam AND Thang = @t AND TrangThai = 1)
            BEGIN
                SET @dmn = NULL;
                SELECT @dmn = NULLIF(DiemMoiNgay, 0) FROM dbo.fn_HR_ThieuChamCong_MucTru(DATEFROMPARTS(@Nam, @t, 1));
                IF @dmn IS NOT NULL
                INSERT INTO #g (Thang, TaiKhoanId, NhanSuId, BangLuongId, SoNgayV, SoNgay, NgayDs, DiemTru, DonGia, SoTien)
                SELECT @t, v.TaiKhoanId, v.NhanSuId, bl.Id, v.SoV, n.SoNgay, v.NgayDs, tc.Diem, dg.DonGia, ROUND(n.SoNgay * dg.DonGia, -3)
                FROM (SELECT TaiKhoanId, MAX(CAST(NhanSuId AS varchar(36))) NhanSuIdS, SUM(CASE WHEN Ma = 'V' THEN 1 ELSE 0 END) SoV,
                             STRING_AGG(CASE WHEN Ma = 'V' THEN CAST(DAY(Ngay) AS varchar(2)) END, ',') WITHIN GROUP (ORDER BY Ngay) NgayDs,
                             TRY_CAST(MAX(CAST(NhanSuId AS varchar(36))) AS uniqueidentifier) NhanSuId
                      FROM dbo.fn_HR_ThieuChamCong_Ngay(@Nam, @t) WHERE Tinh = 1 GROUP BY TaiKhoanId) v
                JOIN dbo.HR_DIEMTHANG d ON d.TaiKhoanId = v.TaiKhoanId AND d.Nam = @Nam AND d.Thang = @t
                CROSS APPLY (SELECT SUM(ISNULL(x.Diem, 0)) Diem FROM OPENJSON(d.ChiTietJson, '$.TieuChi') WITH (Nhom varchar(10) '$.Nhom', Ma varchar(50) '$.Ma', Diem decimal(9,2) '$.Diem') x
                             WHERE x.Nhom = 'TRU' AND x.Ma = 'THIEU_CHAMCONG') tc
                JOIN dbo.HR_BANGLUONG_THANG bl ON bl.NhanSuId = v.NhanSuId AND bl.Nam = @Nam AND bl.Thang = @t AND ISNULL(bl.IsDeleted, 0) = 0
                CROSS APPLY (SELECT CAST(ROUND((ISNULL(bl.LuongTheoNgayCong, 0) + ISNULL(bl.PhuCapAnTrua, 0) + ISNULL(bl.PhuCapXangXe, 0))
                                    / ISNULL(NULLIF(bl.SoNgayCongChuan, 0), 26), 0) AS decimal(18,0)) DonGia) dg
                CROSS APPLY (SELECT CAST(CASE WHEN v.SoV < FLOOR(tc.Diem / @dmn) THEN v.SoV ELSE FLOOR(tc.Diem / @dmn) END AS decimal(6,2)) SoNgay) n
                WHERE ISJSON(d.ChiTietJson) = 1 AND v.SoV > 0 AND ISNULL(tc.Diem, 0) > 0 AND n.SoNgay > 0 AND dg.DonGia > 0;
            END
            SET @t += 1;
        END;
        /* bản 7: khuyến khích chuyên cần — #cc = tháng đã hết có bảng công, số ngày vắng (V) đã xác nhận của từng người */
        UPDATE #g SET SoTienGoc = SoTien;
        CREATE TABLE #cc (TaiKhoanId uniqueidentifier, Thang int, SoV int, PRIMARY KEY (TaiKhoanId, Thang));
        SET @t = 1;
        WHILE @t <= 12 AND EXISTS (SELECT 1 FROM #g)
        BEGIN
            IF EOMONTH(DATEFROMPARTS(@Nam, @t, 1)) < CAST(GETDATE() AS date)
                INSERT INTO #cc (TaiKhoanId, Thang, SoV)
                SELECT c.TaiKhoanId, @t, ISNULL(MAX(v.SoV), 0)
                FROM dbo.HR_CONG_THANG c
                LEFT JOIN (SELECT TaiKhoanId, COUNT(*) SoV FROM dbo.fn_HR_ThieuChamCong_Ngay(@Nam, @t) WHERE Tinh = 1 AND Ma = 'V' GROUP BY TaiKhoanId) v ON v.TaiKhoanId = c.TaiKhoanId
                WHERE c.Thang = DATEFROMPARTS(@Nam, @t, 1) AND c.TaiKhoanId IN (SELECT TaiKhoanId FROM #g)
                GROUP BY c.TaiKhoanId;
            SET @t += 1;
        END;
        -- 1) lần đầu trong năm có ngày vắng → chỉ nhắc
        IF @LanDau = 1
            UPDATE g SET SoNgay = 0, GiamGhiChu = N'Lần đầu trong năm — chỉ nhắc'
            FROM #g g
            WHERE g.Thang = (SELECT MIN(x.Thang) FROM (SELECT Thang FROM #g g2 WHERE g2.TaiKhoanId = g.TaiKhoanId
                                                      UNION SELECT Thang FROM #cc c WHERE c.TaiKhoanId = g.TaiKhoanId AND c.SoV > 0) x);
        -- 2) miễn N ngày vắng đầu năm (cộng dồn theo tháng)
        IF @Mien > 0
        BEGIN
            ;WITH m AS (SELECT g.*, SUM(g.SoNgay) OVER (PARTITION BY g.TaiKhoanId ORDER BY g.Thang ROWS UNBOUNDED PRECEDING) LuyKe FROM #g g)
            UPDATE m SET GiamGhiChu = CONCAT(GiamGhiChu + N'; ', N'miễn ', FORMAT(CASE WHEN LuyKe <= @Mien THEN SoNgay ELSE @Mien - (LuyKe - SoNgay) END, '0.##'), N' ngày đầu năm'),
                         SoNgay = SoNgay - CASE WHEN LuyKe <= @Mien THEN SoNgay ELSE @Mien - (LuyKe - SoNgay) END
            WHERE SoNgay > 0 AND LuyKe - SoNgay < @Mien;
        END
        -- 3) tiến bộ: mỗi tháng sau đủ chuyên cần giảm @GiamTB %
        UPDATE g SET SoTien = ROUND(g.SoNgay * g.DonGia * CASE WHEN 1 - @GiamTB / 100.0 * k.SoThang > 0 THEN 1 - @GiamTB / 100.0 * k.SoThang ELSE 0 END, -3),
                     GiamGhiChu = CASE WHEN k.SoThang > 0 AND g.SoNgay > 0 AND @GiamTB > 0
                                       THEN CONCAT(g.GiamGhiChu + N'; ', k.SoThang, N' tháng sau đủ chuyên cần −',
                                                   FORMAT(CASE WHEN @GiamTB * k.SoThang > 100 THEN 100 ELSE @GiamTB * k.SoThang END, '0.##'), N'%')
                                       ELSE g.GiamGhiChu END
        FROM #g g CROSS APPLY (SELECT COUNT(*) SoThang FROM #cc c WHERE c.TaiKhoanId = g.TaiKhoanId AND c.Thang > g.Thang AND c.SoV = 0) k;
        DECLARE @dsMoi TABLE (Id uniqueidentifier PRIMARY KEY);
        BEGIN TRAN;
        -- dòng gợi ý (0) → cập nhật số; dòng đã duyệt / bỏ → chỉ ghi gợi ý mới nếu lệch
        INSERT INTO dbo.HR_TRUYTHU_CUOINAM_LS (TruyThuId, Nam, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT r.Id, @Nam, @Lan, 'GOIY',
               (SELECT r.SoNgay, r.DonGia, r.SoTienGoiY, r.TrangThai, r.SoTienDuyet, r.LyDo, r.GoiYMoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT g.SoNgay, g.DonGia, SoTienGoiY = CASE WHEN r.TrangThai = 0 THEN g.SoTien ELSE r.SoTienGoiY END, r.TrangThai, r.SoTienDuyet, r.LyDo,
                       GoiYMoi = CASE WHEN r.TrangThai = 0 THEN NULL ELSE g.SoTien END FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), N'Lập lại gợi ý', @U
        FROM dbo.HR_TRUYTHU_CUOINAM r JOIN #g g ON g.Thang = r.Thang AND g.TaiKhoanId = r.TaiKhoanId
        WHERE r.Nam = @Nam AND (r.SoTienGoiY <> g.SoTien OR r.SoNgay <> g.SoNgay OR r.DonGia <> g.DonGia) AND NOT (r.TrangThai <> 0 AND ISNULL(r.GoiYMoi, -1) = g.SoTien);
        UPDATE r SET SoNgayV = g.SoNgayV, NgayDs = g.NgayDs, DiemTru = g.DiemTru, BangLuongId = g.BangLuongId, SoTienGoc = g.SoTienGoc, GiamGhiChu = g.GiamGhiChu,
                     SoNgay = CASE WHEN r.TrangThai = 0 THEN g.SoNgay ELSE r.SoNgay END, DonGia = CASE WHEN r.TrangThai = 0 THEN g.DonGia ELSE r.DonGia END,
                     SoTienGoiY = CASE WHEN r.TrangThai = 0 THEN g.SoTien ELSE r.SoTienGoiY END,
                     GoiYMoi = CASE WHEN r.TrangThai = 0 OR g.SoTien = r.SoTienGoiY THEN NULL ELSE g.SoTien END, NgaySua = GETDATE(), NguoiSua = @U
        FROM dbo.HR_TRUYTHU_CUOINAM r JOIN #g g ON g.Thang = r.Thang AND g.TaiKhoanId = r.TaiKhoanId WHERE r.Nam = @Nam;
        INSERT INTO dbo.HR_TRUYTHU_CUOINAM (Nam, Thang, TaiKhoanId, NhanSuId, BangLuongId, SoNgayV, SoNgay, NgayDs, DiemTru, DonGia, SoTienGoiY, TrangThai, NguoiTao, SoTienGoc, GiamGhiChu)
        OUTPUT inserted.Id INTO @dsMoi (Id)
        SELECT @Nam, g.Thang, g.TaiKhoanId, g.NhanSuId, g.BangLuongId, g.SoNgayV, g.SoNgay, g.NgayDs, g.DiemTru, g.DonGia, g.SoTien, 0, @U, g.SoTienGoc, g.GiamGhiChu
        FROM #g g WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_TRUYTHU_CUOINAM r WHERE r.Nam = @Nam AND r.Thang = g.Thang AND r.TaiKhoanId = g.TaiKhoanId);
        INSERT INTO dbo.HR_TRUYTHU_CUOINAM_LS (TruyThuId, Nam, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT r.Id, @Nam, @Lan, 'GOIY', NULL, (SELECT r.SoNgay, r.DonGia, r.SoTienGoiY, r.TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), N'Gợi ý mới', @U
        FROM dbo.HR_TRUYTHU_CUOINAM r JOIN @dsMoi m ON m.Id = r.Id;
        -- gợi ý không còn căn cứ (trưởng phòng đã sửa X / bỏ trừ điểm): dòng gợi ý (0) xoá, dòng đã duyệt ghi gợi ý mới = 0
        INSERT INTO dbo.HR_TRUYTHU_CUOINAM_LS (TruyThuId, Nam, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT r.Id, @Nam, @Lan, CASE WHEN r.TrangThai = 0 THEN 'XOA' ELSE 'GOIY' END,
               (SELECT r.Thang, CAST(r.TaiKhoanId AS varchar(36)) TaiKhoanId, r.SoNgay, r.DonGia, r.SoTienGoiY, r.TrangThai, r.SoTienDuyet FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               NULL, N'Hết căn cứ (không còn ngày bị trừ điểm)', @U
        FROM dbo.HR_TRUYTHU_CUOINAM r
        WHERE r.Nam = @Nam AND r.TrangThai IN (0, 1, 2) AND ISNULL(r.GoiYMoi, -1) <> 0 AND NOT EXISTS (SELECT 1 FROM #g g WHERE g.Thang = r.Thang AND g.TaiKhoanId = r.TaiKhoanId);
        UPDATE r SET GoiYMoi = 0, NgaySua = GETDATE(), NguoiSua = @U FROM dbo.HR_TRUYTHU_CUOINAM r
        WHERE r.Nam = @Nam AND r.TrangThai IN (1, 2) AND NOT EXISTS (SELECT 1 FROM #g g WHERE g.Thang = r.Thang AND g.TaiKhoanId = r.TaiKhoanId);
        DELETE r FROM dbo.HR_TRUYTHU_CUOINAM r
        WHERE r.Nam = @Nam AND r.TrangThai = 0 AND NOT EXISTS (SELECT 1 FROM #g g WHERE g.Thang = r.Thang AND g.TaiKhoanId = r.TaiKhoanId);
        /* bản 6 (10/12, chủ dự án «ghi nhắc nhở, để nhân viên có ý thức, cũng chưa chắc trừ, cảnh báo xem lại»): báo chuông chính người đó
           khi kế toán lập nhắc nhở — mỗi người mỗi tháng một lần (khoá NHACNHO_CC|Nam-Thang|TaiKhoanId, đã báo thì không báo lại). */
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', r.TaiKhoanId, 'NHAC',
               LEFT(CONCAT(N'⚠ Nhắc nhở chấm công tháng ', r.Thang, N'/', r.Nam), 300),
               (SELECT Nd = CONCAT(N'Tháng ', r.Thang, N'/', r.Nam, N' bạn có ', r.SoNgayV, N' ngày không chấm công',
                                   CASE WHEN r.NgayDs IS NOT NULL THEN CONCAT(N' (ngày ', r.NgayDs, N')') END,
                                   N' nên bị trừ điểm KPI. Đây là nhắc nhở để bạn xem lại — CHƯA CHẮC TRỪ. ',
                                   CASE WHEN ISNULL(r.SoTienGoiY, 0) = 0
                                        THEN CONCAT(N'Lần này CHỈ NHẮC, không tính tiền', CASE WHEN r.GiamGhiChu IS NOT NULL THEN CONCAT(N' (', r.GiamGhiChu, N')') END, N'. ')
                                        ELSE CONCAT(N'Nếu đến cuối năm vẫn còn, có thể trừ tối đa ', FORMAT(r.SoTienGoiY, 'N0', 'vi-VN'), N'đ vào thưởng cuối năm / kỳ lương sau',
                                                    CASE WHEN @GiamTB > 0 THEN CONCAT(N'; mỗi tháng sau bạn chấm công đầy đủ, số này giảm ', FORMAT(@GiamTB, '0.##'), N'%') END, N'. ') END,
                                   CASE WHEN @ThuongCC > 0 THEN CONCAT(N'Cả năm chấm công đầy đủ được thưởng chuyên cần ', FORMAT(@ThuongCC, 'N0', 'vi-VN'), N'đ. ') END,
                                   N'Nếu sai (quên chấm, công tác, làm từ xa…) hãy gửi bổ sung công ở «Công của tôi» hoặc báo trưởng phòng.'),
                       Kieu = 'MOTLAN', Khoa = CONCAT('NHACNHO_CC|', r.Nam, '-', r.Thang, '|', CAST(r.TaiKhoanId AS varchar(36)))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               CONCAT('/Home/Index?tab=congtoi&ngay=', CONVERT(varchar(10), DATEFROMPARTS(r.Nam, r.Thang, 1), 23)), 'warn', 0, 0, GETDATE(), @U, GETDATE()
        FROM dbo.HR_TRUYTHU_CUOINAM r
        WHERE r.Nam = @Nam AND r.TrangThai IN (0, 1, 2) AND ISNULL(r.SoNgayV, 0) > 0 AND r.TaiKhoanId IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = r.TaiKhoanId AND n.LoaiNhac = 'NHAC' AND ISJSON(n.NoiDung) = 1
                          AND JSON_VALUE(n.NoiDung, '$.Khoa') = CONCAT('NHACNHO_CC|', r.Nam, '-', r.Thang, '|', CAST(r.TaiKhoanId AS varchar(36))));
        COMMIT;
        SET @HD = 'DS';
    END

    /* ---------- SUA: kế toán giảm số (không vượt gợi ý), bắt buộc lý do ---------- */
    ELSE IF @HD = 'SUA'
    BEGIN
        DECLARE @SoTien decimal(18,0) = TRY_CAST(JSON_VALUE(@ThamSo, '$.SoTien') AS decimal(18,0));
        IF @LaKt = 0 THROW 51951, N'Chỉ kế toán (quyền Duyệt Lương) hoặc ceo sửa số nhắc nhở.', 1;
        IF @SoTien IS NULL OR @SoTien < 0 THROW 51952, N'Số tiền không hợp lệ.', 1;
        IF @LyDo IS NULL THROW 51953, N'Ghi lý do khi sửa số nhắc nhở.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_TRUYTHU_CUOINAM r JOIN @Ids i ON i.Id = r.Id WHERE @SoTien > r.SoTienGoiY) THROW 51954, N'Chỉ được giảm, không vượt số gợi ý.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_TRUYTHU_CUOINAM r JOIN @Ids i ON i.Id = r.Id WHERE r.TrangThai = 9 OR (r.TrangThai = 2 AND @LaCeo = 0))
            THROW 51955, N'Dòng đã bỏ hoặc ceo đã duyệt — trả lại trước khi sửa.', 1;
        BEGIN TRAN;
        INSERT INTO dbo.HR_TRUYTHU_CUOINAM_LS (TruyThuId, Nam, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT r.Id, r.Nam, @Lan, 'SUA', (SELECT r.TrangThai, r.SoTienDuyet, r.LyDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT r.TrangThai, SoTienDuyet = @SoTien, LyDo = @LyDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @U
        FROM dbo.HR_TRUYTHU_CUOINAM r JOIN @Ids i ON i.Id = r.Id;
        UPDATE r SET SoTienDuyet = @SoTien, LyDo = @LyDo, NgaySua = GETDATE(), NguoiSua = @U FROM dbo.HR_TRUYTHU_CUOINAM r JOIN @Ids i ON i.Id = r.Id;
        COMMIT; SET @HD = 'DS';
    END

    /* ---------- DUYET: kế toán 0 → 1; ceo 0/1 → 2 ---------- */
    ELSE IF @HD = 'DUYET'
    BEGIN
        IF @LaKt = 0 THROW 51951, N'Chỉ kế toán (quyền Duyệt Lương) hoặc ceo duyệt nhắc nhở chấm công.', 1;
        DECLARE @Den TINYINT = CASE WHEN @LaCeo = 1 THEN 2 ELSE 1 END;
        BEGIN TRAN;
        INSERT INTO dbo.HR_TRUYTHU_CUOINAM_LS (TruyThuId, Nam, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT r.Id, r.Nam, @Lan, CASE WHEN @Den = 2 THEN 'DUYET_CEO' ELSE 'DUYET_KT' END,
               (SELECT r.TrangThai, r.SoTienDuyet, r.LyDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT TrangThai = @Den, SoTienDuyet = ISNULL(r.SoTienDuyet, r.SoTienGoiY), r.LyDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @U
        FROM dbo.HR_TRUYTHU_CUOINAM r JOIN @Ids i ON i.Id = r.Id WHERE r.TrangThai < @Den AND r.TrangThai <> 9;
        UPDATE r SET TrangThai = @Den, SoTienDuyet = ISNULL(r.SoTienDuyet, r.SoTienGoiY),
                     NguoiKT = CASE WHEN r.NguoiKT IS NULL THEN @U ELSE r.NguoiKT END, NgayKT = CASE WHEN r.NgayKT IS NULL THEN GETDATE() ELSE r.NgayKT END,
                     NguoiCeo = CASE WHEN @Den = 2 THEN @U ELSE r.NguoiCeo END, NgayCeo = CASE WHEN @Den = 2 THEN GETDATE() ELSE r.NgayCeo END,
                     NgaySua = GETDATE(), NguoiSua = @U
        FROM dbo.HR_TRUYTHU_CUOINAM r JOIN @Ids i ON i.Id = r.Id WHERE r.TrangThai < @Den AND r.TrangThai <> 9;
        COMMIT; SET @HD = 'DS';
    END

    /* ---------- BO / TRALAI ---------- */
    ELSE IF @HD IN ('BO', 'TRALAI')
    BEGIN
        IF @LaKt = 0 THROW 51951, N'Chỉ kế toán (quyền Duyệt Lương) hoặc ceo.', 1;
        IF @LyDo IS NULL THROW 51953, N'Ghi lý do.', 1;
        IF @LaCeo = 0 AND EXISTS (SELECT 1 FROM dbo.HR_TRUYTHU_CUOINAM r JOIN @Ids i ON i.Id = r.Id WHERE r.TrangThai IN (2, 9) AND NOT (@HD = 'TRALAI' AND r.TrangThai = 9 AND r.NguoiCeo IS NULL))
            THROW 51955, N'Dòng ceo đã duyệt / đã bỏ do ceo — chỉ ceo đổi được.', 1;
        DECLARE @Moi TINYINT = CASE WHEN @HD = 'BO' THEN 9 ELSE 0 END;
        BEGIN TRAN;
        INSERT INTO dbo.HR_TRUYTHU_CUOINAM_LS (TruyThuId, Nam, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT r.Id, r.Nam, @Lan, @HD, (SELECT r.TrangThai, r.SoTienDuyet, r.LyDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT TrangThai = @Moi, SoTienDuyet = CASE WHEN @HD = 'TRALAI' THEN NULL ELSE r.SoTienDuyet END, LyDo = @LyDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @U
        FROM dbo.HR_TRUYTHU_CUOINAM r JOIN @Ids i ON i.Id = r.Id WHERE r.TrangThai <> @Moi;
        UPDATE r SET TrangThai = @Moi, LyDo = @LyDo, SoTienDuyet = CASE WHEN @HD = 'TRALAI' THEN NULL ELSE r.SoTienDuyet END,
                     NguoiKT = CASE WHEN @HD = 'TRALAI' THEN NULL ELSE r.NguoiKT END, NgayKT = CASE WHEN @HD = 'TRALAI' THEN NULL ELSE r.NgayKT END,
                     NguoiCeo = CASE WHEN @HD = 'TRALAI' THEN NULL WHEN @LaCeo = 1 THEN @U ELSE r.NguoiCeo END,
                     NgayCeo = CASE WHEN @HD = 'TRALAI' THEN NULL WHEN @LaCeo = 1 THEN GETDATE() ELSE r.NgayCeo END,
                     NgaySua = GETDATE(), NguoiSua = @U
        FROM dbo.HR_TRUYTHU_CUOINAM r JOIN @Ids i ON i.Id = r.Id WHERE r.TrangThai <> @Moi;
        COMMIT; SET @HD = 'DS';
    END

    /* ---------- PHUCHOI {LsId}: trả dòng về trạng thái TRƯỚC lần đó (ghi thêm một lần mới) ---------- */
    ELSE IF @HD = 'PHUCHOI'
    BEGIN
        IF @LaKt = 0 THROW 51951, N'Chỉ kế toán (quyền Duyệt Lương) hoặc ceo phục hồi.', 1;
        DECLARE @LsId INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.LsId') AS INT), @Tr NVARCHAR(MAX), @TtId uniqueidentifier;
        SELECT @Tr = TruocJson, @TtId = TruyThuId FROM dbo.HR_TRUYTHU_CUOINAM_LS WHERE Id = @LsId AND HanhDong IN ('SUA', 'DUYET_KT', 'DUYET_CEO', 'BO', 'TRALAI', 'PHUCHOI');
        IF @Tr IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.HR_TRUYTHU_CUOINAM WHERE Id = @TtId) THROW 51956, N'Không phục hồi được lần này.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_TRUYTHU_CUOINAM WHERE Id = @TtId AND ISNULL(DaThu, 0) > 0) THROW 51958, N'Dòng đã trừ vào thưởng cuối năm — không đổi được.', 1;
        DECLARE @ttTr TINYINT = TRY_CAST(JSON_VALUE(@Tr, '$.TrangThai') AS TINYINT);
        IF @LaCeo = 0 AND (@ttTr = 2 OR EXISTS (SELECT 1 FROM dbo.HR_TRUYTHU_CUOINAM WHERE Id = @TtId AND TrangThai = 2)) THROW 51955, N'Liên quan bước ceo đã duyệt — chỉ ceo phục hồi.', 1;
        BEGIN TRAN;
        INSERT INTO dbo.HR_TRUYTHU_CUOINAM_LS (TruyThuId, Nam, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT r.Id, r.Nam, @Lan, 'PHUCHOI', (SELECT r.TrangThai, r.SoTienDuyet, r.LyDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Tr,
               ISNULL(@LyDo, N'Phục hồi về trước lần #' + CAST(@LsId AS varchar(12))), @U
        FROM dbo.HR_TRUYTHU_CUOINAM r WHERE r.Id = @TtId;
        UPDATE dbo.HR_TRUYTHU_CUOINAM SET TrangThai = ISNULL(@ttTr, 0), SoTienDuyet = TRY_CAST(JSON_VALUE(@Tr, '$.SoTienDuyet') AS decimal(18,0)),
               LyDo = JSON_VALUE(@Tr, '$.LyDo'), NgaySua = GETDATE(), NguoiSua = @U WHERE Id = @TtId;
        COMMIT; SET @HD = 'DS';
    END

    /* ---------- bản 4: CAUHINH {TranPhanTram} — trần khấu trừ mỗi kỳ (% thực lĩnh), mặc định 90 ---------- */
    ELSE IF @HD = 'CAUHINH'
    BEGIN
        IF @LaKt = 0 THROW 51951, N'Chỉ kế toán (quyền Duyệt Lương) hoặc ceo.', 1;
        DECLARE @TranMoi decimal(5,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.TranPhanTram') AS decimal(5,2));
        IF JSON_VALUE(@ThamSo, '$.TranPhanTram') IS NOT NULL AND (@TranMoi IS NULL OR @TranMoi <= 0 OR @TranMoi > 100) THROW 51959, N'Trần khấu trừ phải lớn hơn 0 và không quá 100%.', 1;
        DECLARE @cfg nvarchar(max) = ISNULL((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TRUYTHU_CUOINAM'), N'{}');
        IF ISJSON(@cfg) = 0 SET @cfg = N'{}';
        IF @TranMoi IS NOT NULL SET @cfg = JSON_MODIFY(@cfg, '$.TranKhauTruPhanTram', @TranMoi);
        -- bản 7: tham số khuyến khích chuyên cần (khoá nào gửi thì đổi khoá đó)
        DECLARE @v1 nvarchar(50) = JSON_VALUE(@ThamSo, '$.LanDauChiNhac'), @v2 int = TRY_CAST(JSON_VALUE(@ThamSo, '$.MienNgayDauNam') AS int),
                @v3 decimal(5,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.TienBoGiamPhanTram') AS decimal(5,2)),
                @v4 decimal(18,0) = TRY_CAST(JSON_VALUE(@ThamSo, '$.ThuongChuyenCan') AS decimal(18,0)), @v5 int = TRY_CAST(JSON_VALUE(@ThamSo, '$.ChuyenCanSoThangToiThieu') AS int);
        IF JSON_VALUE(@ThamSo, '$.MienNgayDauNam') IS NOT NULL AND (@v2 IS NULL OR @v2 < 0 OR @v2 > 60) THROW 51964, N'Số ngày miễn đầu năm từ 0 đến 60.', 1;
        IF JSON_VALUE(@ThamSo, '$.TienBoGiamPhanTram') IS NOT NULL AND (@v3 IS NULL OR @v3 < 0 OR @v3 > 100) THROW 51965, N'Tỷ lệ giảm khi tiến bộ từ 0 đến 100%.', 1;
        IF JSON_VALUE(@ThamSo, '$.ChuyenCanSoThangToiThieu') IS NOT NULL AND (@v5 IS NULL OR @v5 < 1 OR @v5 > 12) THROW 51966, N'Số tháng tối thiểu để xét chuyên cần từ 1 đến 12.', 1;
        IF JSON_VALUE(@ThamSo, '$.ThuongChuyenCan') IS NOT NULL AND (@v4 IS NULL OR @v4 < 0) THROW 51967, N'Mức thưởng chuyên cần không hợp lệ.', 1;
        IF JSON_VALUE(@ThamSo, '$.ThuongChuyenCan') IS NOT NULL AND @v4 <> @ThuongCC AND @LaCeo = 0 THROW 51968, N'Chỉ ceo đặt mức thưởng chuyên cần.', 1;
        IF @v1 IN ('true', 'false') SET @cfg = JSON_MODIFY(@cfg, '$.LanDauChiNhac', CAST(CASE WHEN @v1 = 'true' THEN 1 ELSE 0 END AS bit));
        IF @v2 IS NOT NULL SET @cfg = JSON_MODIFY(@cfg, '$.MienNgayDauNam', @v2);
        IF @v3 IS NOT NULL SET @cfg = JSON_MODIFY(@cfg, '$.TienBoGiamPhanTram', @v3);
        IF @v4 IS NOT NULL SET @cfg = JSON_MODIFY(@cfg, '$.ThuongChuyenCan', @v4);
        IF @v5 IS NOT NULL SET @cfg = JSON_MODIFY(@cfg, '$.ChuyenCanSoThangToiThieu', @v5);
        UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @cfg, NguoiSua = @U, NgaySua = GETDATE() WHERE Khoa = 'TRUYTHU_CUOINAM';
        IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, NguoiSua) VALUES ('TRUYTHU_CUOINAM', @cfg, @U);
        SET @Tran = ISNULL(@TranMoi, @Tran); SET @HD = 'DS';
        SELECT @LanDau = CASE WHEN @v1 = 'false' THEN 0 WHEN @v1 = 'true' THEN 1 ELSE @LanDau END, @Mien = ISNULL(@v2, @Mien), @GiamTB = ISNULL(@v3, @GiamTB),
               @ThuongCC = ISNULL(@v4, @ThuongCC), @MinThangCC = ISNULL(@v5, @MinThangCC);
    END

    /* ---------- bản 4: KHAUTRU {KyNam, KyThang[, BoQuaThuong]} · HUYKHAUTRU {KyNam, KyThang} — khấu trừ còn nợ vào kỳ lương sau ---------- */
    ELSE IF @HD IN ('KHAUTRU', 'HUYKHAUTRU')
    BEGIN
        IF @LaKt = 0 THROW 51951, N'Chỉ kế toán (quyền Duyệt Lương) hoặc ceo khấu trừ.', 1;
        DECLARE @KyNam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.KyNam') AS INT), @KyThang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.KyThang') AS INT);
        IF @KyNam IS NULL OR ISNULL(@KyThang, 0) NOT BETWEEN 1 AND 12 THROW 51960, N'Chọn kỳ lương khấu trừ.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_LUONG_KY_CHITRA WHERE Nam = @KyNam AND Thang = @KyThang AND TrangThai = 1) THROW 51962, N'Kỳ lương này đã chi — không đổi số.', 1;
        IF @HD = 'KHAUTRU' AND NOT EXISTS (SELECT 1 FROM dbo.HR_THUONGNAM_QUY WHERE Nam = @Nam AND TrangThai = 1)
           AND NOT (@LaCeo = 1 AND ISNULL(JSON_VALUE(@ThamSo, '$.BoQuaThuong'), '') = 'true')
            THROW 51961, N'Chưa chốt thưởng cuối năm — số nhắc nhở đã duyệt trừ vào thưởng trước. Chỉ ceo được khấu trừ không chờ thưởng.', 1;
        SELECT k.Id, k.TruyThuId, k.BangLuongId, k.SoTien INTO #go
        FROM dbo.HR_TRUYTHU_KHAUTRU k JOIN dbo.HR_BANGLUONG_THANG b ON b.Id = k.BangLuongId
        WHERE k.Nam = @Nam AND k.KyNam = @KyNam AND k.KyThang = @KyThang AND k.TrangThai = 1 AND ISNULL(b.TrangThaiDuyet, 0) < 2;
        IF @HD = 'HUYKHAUTRU' AND NOT EXISTS (SELECT 1 FROM #go) THROW 51963, N'Kỳ này không có khấu trừ nhắc nhở chấm công nào gỡ được (đã duyệt / đã chi thì giữ nguyên).', 1;
        BEGIN TRAN;
        -- gỡ khấu trừ cũ của kỳ (chạy lại = tính lại theo số mới)
        INSERT INTO dbo.HR_TRUYTHU_CUOINAM_LS (TruyThuId, Nam, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT r.Id, @Nam, @Lan, 'HUY_KHAUTRU', (SELECT r.TrangThai, r.SoTienDuyet, r.DaThu, KyNam = @KyNam, KyThang = @KyThang, KhauTru = x.SoTien FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT r.TrangThai, r.SoTienDuyet, DaThu = ISNULL(r.DaThu, 0) - x.SoTien FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               ISNULL(@LyDo, N'Gỡ khấu trừ kỳ ' + CAST(@KyThang AS varchar(2)) + '/' + CAST(@KyNam AS varchar(4)) + CASE WHEN @HD = 'KHAUTRU' THEN N' để tính lại' ELSE N'' END), @U
        FROM dbo.HR_TRUYTHU_CUOINAM r JOIN (SELECT TruyThuId, SUM(SoTien) SoTien FROM #go GROUP BY TruyThuId) x ON x.TruyThuId = r.Id;
        UPDATE b SET KhauTruKhac = ISNULL(b.KhauTruKhac, 0) - x.SoTien, ThucLinh = ISNULL(b.ThucLinh, 0) + x.SoTien
        FROM dbo.HR_BANGLUONG_THANG b JOIN (SELECT BangLuongId, SUM(SoTien) SoTien FROM #go GROUP BY BangLuongId) x ON x.BangLuongId = b.Id;
        UPDATE r SET DaThu = NULLIF(ISNULL(r.DaThu, 0) - x.SoTien, 0), NgaySua = GETDATE(), NguoiSua = @U
        FROM dbo.HR_TRUYTHU_CUOINAM r JOIN (SELECT TruyThuId, SUM(SoTien) SoTien FROM #go GROUP BY TruyThuId) x ON x.TruyThuId = r.Id;
        UPDATE k SET TrangThai = 0, NgayHuy = GETDATE(), NguoiHuy = @U FROM dbo.HR_TRUYTHU_KHAUTRU k JOIN #go g ON g.Id = k.Id;
        IF @HD = 'KHAUTRU'
        BEGIN
            SELECT r.TaiKhoanId, TRY_CAST(MAX(CAST(r.NhanSuId AS varchar(36))) AS uniqueidentifier) NhanSuId, SUM(r.SoTienDuyet - ISNULL(r.DaThu, 0)) ConLai
            INTO #no FROM dbo.HR_TRUYTHU_CUOINAM r
            WHERE r.Nam = @Nam AND r.TrangThai = 2 AND r.SoTienDuyet - ISNULL(r.DaThu, 0) > 0 AND r.Nam * 12 + r.Thang < @KyNam * 12 + @KyThang
            GROUP BY r.TaiKhoanId;
            SELECT n.TaiKhoanId, b.Id BangLuongId,
                   CASE WHEN n.ConLai < FLOOR(ISNULL(b.ThucLinh, 0) * @Tran / 100.0 / 1000) * 1000 THEN n.ConLai ELSE FLOOR(ISNULL(b.ThucLinh, 0) * @Tran / 100.0 / 1000) * 1000 END Tru
            INTO #kt FROM #no n
            CROSS APPLY (SELECT TOP 1 b.Id, b.ThucLinh FROM dbo.HR_BANGLUONG_THANG b
                         WHERE b.NhanSuId = n.NhanSuId AND b.Nam = @KyNam AND b.Thang = @KyThang AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.TrangThaiDuyet, 0) < 2
                         ORDER BY b.NgayTao DESC) b;
            DELETE #kt WHERE Tru <= 0;
            SELECT r.Id TruyThuId, k.BangLuongId, r.SoTienDuyet - ISNULL(r.DaThu, 0) ConLai,
                   SUM(r.SoTienDuyet - ISNULL(r.DaThu, 0)) OVER (PARTITION BY r.TaiKhoanId ORDER BY r.Thang ROWS UNBOUNDED PRECEDING) LuyKe, k.Tru
            INTO #pk FROM dbo.HR_TRUYTHU_CUOINAM r JOIN #kt k ON k.TaiKhoanId = r.TaiKhoanId
            WHERE r.Nam = @Nam AND r.TrangThai = 2 AND r.SoTienDuyet - ISNULL(r.DaThu, 0) > 0 AND r.Nam * 12 + r.Thang < @KyNam * 12 + @KyThang;
            UPDATE #pk SET Tru = CASE WHEN Tru - (LuyKe - ConLai) <= 0 THEN 0 WHEN Tru - (LuyKe - ConLai) < ConLai THEN Tru - (LuyKe - ConLai) ELSE ConLai END;
            DELETE #pk WHERE Tru <= 0;
            INSERT INTO dbo.HR_TRUYTHU_KHAUTRU (TruyThuId, Nam, KyNam, KyThang, BangLuongId, SoTien, TranPhanTram, NguoiTao)
            SELECT TruyThuId, @Nam, @KyNam, @KyThang, BangLuongId, Tru, @Tran, @U FROM #pk;
            INSERT INTO dbo.HR_TRUYTHU_CUOINAM_LS (TruyThuId, Nam, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
            SELECT r.Id, @Nam, @Lan, 'KHAUTRU', (SELECT r.TrangThai, r.SoTienDuyet, r.DaThu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   (SELECT r.TrangThai, r.SoTienDuyet, DaThu = ISNULL(r.DaThu, 0) + p.Tru, KyNam = @KyNam, KyThang = @KyThang, KhauTru = p.Tru FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'Khấu trừ kỳ lương ' + CAST(@KyThang AS varchar(2)) + '/' + CAST(@KyNam AS varchar(4)) + N' (trần ' + CAST(CAST(@Tran AS float) AS varchar(8)) + N'% thực lĩnh)', @U
            FROM dbo.HR_TRUYTHU_CUOINAM r JOIN #pk p ON p.TruyThuId = r.Id;
            UPDATE b SET KhauTruKhac = ISNULL(b.KhauTruKhac, 0) + x.SoTien, ThucLinh = ISNULL(b.ThucLinh, 0) - x.SoTien
            FROM dbo.HR_BANGLUONG_THANG b JOIN (SELECT BangLuongId, SUM(Tru) SoTien FROM #pk GROUP BY BangLuongId) x ON x.BangLuongId = b.Id;
            UPDATE r SET DaThu = ISNULL(r.DaThu, 0) + p.Tru, ThuQua = CASE WHEN ISNULL(r.DaTruThuong, 0) > 0 THEN 'THUONGNAM+KHAUTRU' ELSE 'KHAUTRU' END,
                         NgayThu = GETDATE(), NguoiThu = @U, NgaySua = GETDATE(), NguoiSua = @U
            FROM dbo.HR_TRUYTHU_CUOINAM r JOIN #pk p ON p.TruyThuId = r.Id;
        END
        COMMIT; SET @HD = 'DS';
    END

    /* ---------- LS ---------- */
    IF @HD = 'LS'
    BEGIN
        SELECT (SELECT l.Id, CAST(l.TruyThuId AS varchar(36)) TruyThuId, l.HanhDong, l.TruocJson, l.SauJson, l.LyDo, l.Nguoi,
                       CONVERT(varchar(16), l.Luc, 120) Luc, r.Thang, LTRIM(RTRIM(ISNULL(t.HoLot, '') + N' ' + ISNULL(t.Ten, ''))) HoTen
                FROM dbo.HR_TRUYTHU_CUOINAM_LS l LEFT JOIN dbo.HR_TRUYTHU_CUOINAM r ON r.Id = l.TruyThuId LEFT JOIN dbo.TAIKHOAN t ON t.Id = r.TaiKhoanId
                WHERE l.Nam = @Nam AND (NOT EXISTS (SELECT 1 FROM @Ids) OR l.TruyThuId IN (SELECT Id FROM @Ids))
                ORDER BY l.Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    /* ---------- DS ---------- */
    IF @HD <> 'DS' THROW 51957, N'Thao tác không hợp lệ.', 1;
    SELECT (SELECT @Nam Nam, @LaKt LaKeToan, @LaCeo LaCeo,
                   (SELECT STRING_AGG(CAST(Thang AS varchar(2)), ',') FROM dbo.HR_LUONG_KY_CHITRA WHERE Nam = @Nam AND TrangThai = 1) ThangDaChi,
                   CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_THUONGNAM_QUY WHERE Nam = @Nam AND TrangThai = 1) THEN 1 ELSE 0 END AS bit) DaChotThuong,
                   @Tran TranPhanTram,
                   KhuyenKhich = JSON_QUERY((SELECT @LanDau LanDauChiNhac, @Mien MienNgayDauNam, @GiamTB TienBoGiamPhanTram, @ThuongCC ThuongChuyenCan,
                                                    @MinThangCC ChuyenCanSoThangToiThieu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                   -- kỳ gợi ý khấu trừ: kỳ sớm nhất sau các tháng truy thu, có bảng lương chưa duyệt và chưa chi
                   KyGoiY = JSON_QUERY((SELECT TOP 1 b.Nam, b.Thang FROM dbo.HR_BANGLUONG_THANG b
                                        WHERE ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.TrangThaiDuyet, 0) < 2 AND b.Nam * 12 + b.Thang > @Nam * 12 + ISNULL((SELECT MAX(Thang) FROM dbo.HR_TRUYTHU_CUOINAM WHERE Nam = @Nam), 0)
                                          AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_KY_CHITRA c WHERE c.Nam = b.Nam AND c.Thang = b.Thang AND c.TrangThai = 1)
                                        GROUP BY b.Nam, b.Thang ORDER BY b.Nam, b.Thang FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                   KyKhauTru = (SELECT k.KyNam, k.KyThang, COUNT(DISTINCT r.TaiKhoanId) SoNguoi, SUM(k.SoTien) SoTien,
                                       CAST(MIN(CASE WHEN ISNULL(b.TrangThaiDuyet, 0) < 2 THEN 1 ELSE 0 END) AS bit) GoDuoc,
                                       SUM(CASE WHEN ISNULL(b.KhauTruKhac, 0) < k.SoTien THEN 1 ELSE 0 END) LechBangLuong
                                FROM dbo.HR_TRUYTHU_KHAUTRU k JOIN dbo.HR_TRUYTHU_CUOINAM r ON r.Id = k.TruyThuId LEFT JOIN dbo.HR_BANGLUONG_THANG b ON b.Id = k.BangLuongId
                                WHERE k.Nam = @Nam AND k.TrangThai = 1 GROUP BY k.KyNam, k.KyThang ORDER BY k.KyNam, k.KyThang FOR JSON PATH),
                   Dong = (SELECT CAST(r.Id AS varchar(36)) Id, r.Thang, CAST(r.TaiKhoanId AS varchar(36)) TaiKhoanId, t.UserName,
                                  LTRIM(RTRIM(ISNULL(t.HoLot, '') + N' ' + ISNULL(t.Ten, ''))) HoTen, pb.TenGoi PhongBan,
                                  r.SoNgayV, r.SoNgay, r.NgayDs, r.DiemTru, r.DonGia, r.SoTienGoiY, r.GoiYMoi, r.SoTienDuyet, r.TrangThai, r.LyDo,
                                  r.NguoiKT, CONVERT(varchar(16), r.NgayKT, 120) NgayKT, r.NguoiCeo, CONVERT(varchar(16), r.NgayCeo, 120) NgayCeo,
                                  r.DaThu, r.ThuQua, CONVERT(varchar(16), r.NgayThu, 120) NgayThu, r.NguoiThu, r.DaTruThuong, r.SoTienGoc, r.GiamGhiChu,
                                  (SELECT SUM(k.SoTien) FROM dbo.HR_TRUYTHU_KHAUTRU k WHERE k.TruyThuId = r.Id AND k.TrangThai = 1) DaKhauTru,
                                  (SELECT STRING_AGG(CAST(k.KyThang AS varchar(2)) + '/' + CAST(k.KyNam AS varchar(4)), ', ') FROM dbo.HR_TRUYTHU_KHAUTRU k WHERE k.TruyThuId = r.Id AND k.TrangThai = 1) KyKhauTruDs
                           FROM dbo.HR_TRUYTHU_CUOINAM r JOIN dbo.TAIKHOAN t ON t.Id = r.TaiKhoanId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
                           WHERE r.Nam = @Nam ORDER BY HoTen, r.Thang FOR JSON PATH)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO
