/* 01/12/2026 — SỬA THANG BẢNG LƯƠNG → TỰ LAN SANG QUÁ TRÌNH BẬC, THAM SỐ NGƯỜI, BẢNG LƯƠNG; ĐÁNH DẤU + LỊCH SỬ TỪNG LẦN ĐỔI.
   Ô sửa được của sheet «Thang bảng lương»: «Bậc 1» (hệ số bậc 1) và «Tăng mỗi bậc» của dòng Hệ số. Mọi ô khác tự tính:
     hệ số bậc n = Bậc 1 × (1 + tăng mỗi bậc)^(n−1)   ·   mức lương bậc n = hệ số × mức lương tối thiểu (HR_DM_MUCLUONG_COSO) tại ngày.
   QUY LUẬT LAN (đã kiểm trên dữ liệu PROD 01/12):
     1. Quá trình bậc (HR_QUATRINH_BACLUONG) của vị trí đó, còn hiệu lực từ ngày áp dụng D: dòng «theo thang» (hệ số = hệ số thang cũ của bậc, lệch < 0,005)
        → hệ số mới = hệ số thang mới (làm tròn 2 số lẻ như hồ sơ); dòng có hệ số riêng (thoả thuận ÁP THÂM NIÊN) giữ nguyên,
        trừ khi chọn «áp cả hệ số riêng». Dòng bắt đầu trước D → tách: [cũ … D−1] giữ, [D …] hệ số mới. Mức áp dụng = hệ số × mức lương tối thiểu.
     2. Tham số người (HR_LUONG_THAMSO_NHANSU.LuongCB = cột E): dòng «suy ra từ hệ số» (LuongCB = hệ số × LTTV tại ngày của dòng) → tính lại;
        dòng là con số thực trả theo file (vd 6.200.000) → giữ. Dòng suy ra đang hiệu lực trước D → thêm dòng mới từ D.
     3. Bảng lương tháng (HR_BANGLUONG_THANG), các tháng có ngày cuối tháng trong [D, hết phiên bản], nhân sự loại 1/2/4 tại tháng:
        E = tham số người hiệu lực cuối tháng (không có → mức áp dụng của quá trình bậc). Dòng lưu đúng E cũ → tính lại
        E, F = E × (8% + 1,5% + 1%), H = E ÷ J5 × G, Tổng cộng (+ΔH), Thực lĩnh (+ΔH − ΔF). Dòng đã duyệt / chốt (TrangThaiDuyet ≥ 2) hoặc
        E lưu khác quy luật (chỉnh tay) → giữ, liệt kê để xem. Thuế TNCN không tự tính lại.
   Mỗi lần lưu = 1 dòng HR_TBL_LANDOI (lần thứ, cũ → mới, lý do, người, giờ) + chi tiết HR_TBL_LANDOI_CT từng ô đổi (cũ → mới) —
   Sổ lương tô đỏ các ô đó và rê chuột / bấm xem lịch sử. Cầu nối: tbl-ad (Ghi 0 = xem trước, 1 = lưu sau khi người dùng xác nhận) · tbl-ls (lịch sử, dấu).
   LỊCH SỬ + PHỤC HỒI: mỗi lần ghi người sửa (NguoiTao) + ngày giờ sửa (NgayTao); trước khi đổi chụp BẢN GỐC từng dòng (Loai GOC_*, cột GiaTriJson):
   phiên bản thang, giá trị VTVL, quá trình bậc, tham số, bảng lương; dòng thêm mới ghi MOI_*. sp_HR_ThangBangLuong_PhucHoi (tbl-ph) trả mọi số về
   bản gốc của lần đó (lần mới nhất chưa phục hồi của vị trí; dòng bảng lương đã duyệt giữ nguyên), ghi người + ngày phục hồi, lần đó thôi tô đỏ.
   PROD + DEV giống nhau. Chạy lại được. */
IF OBJECT_ID('dbo.HR_TBL_LANDOI') IS NULL
CREATE TABLE dbo.HR_TBL_LANDOI (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_TBL_LANDOI PRIMARY KEY DEFAULT NEWID(),
    SoLan INT NOT NULL, VTVLId UNIQUEIDENTIFIER NOT NULL, TuNgay DATE NOT NULL, DenNgay DATE NULL,
    Bac1Cu DECIMAL(18,4) NULL, TangCu DECIMAL(18,4) NULL, SoBacCu INT NULL,
    Bac1Moi DECIMAL(18,4) NULL, TangMoi DECIMAL(18,4) NULL, SoBacMoi INT NULL,
    CaHeSoRieng BIT NOT NULL DEFAULT 0, GhiChu NVARCHAR(500) NULL,
    SoQuaTrinh INT NULL, SoThamSo INT NULL, SoBangLuong INT NULL,
    NguoiTao NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.HR_TBL_LANDOI_CT') IS NULL
BEGIN
    CREATE TABLE dbo.HR_TBL_LANDOI_CT (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_TBL_LANDOI_CT PRIMARY KEY,
        LanDoiId UNIQUEIDENTIFIER NOT NULL, Loai VARCHAR(10) NOT NULL,          -- QTBL · THAMSO · BL
        RefId UNIQUEIDENTIFIER NULL, NhanSuId UNIQUEIDENTIFIER NULL, Nam INT NULL, Thang INT NULL,
        Truong VARCHAR(40) NOT NULL, GiaTriCu DECIMAL(18,4) NULL, GiaTriMoi DECIMAL(18,4) NULL);
    CREATE INDEX IX_HR_TBL_LANDOI_CT_KY ON dbo.HR_TBL_LANDOI_CT (Nam, Thang) INCLUDE (NhanSuId, Truong, LanDoiId);
    CREATE INDEX IX_HR_TBL_LANDOI_CT_LAN ON dbo.HR_TBL_LANDOI_CT (LanDoiId);
END
GO
IF COL_LENGTH('dbo.HR_TBL_LANDOI_CT', 'GiaTriJson') IS NULL ALTER TABLE dbo.HR_TBL_LANDOI_CT ADD GiaTriJson NVARCHAR(MAX) NULL;   -- bản gốc cả dòng (phục hồi)
IF COL_LENGTH('dbo.HR_TBL_LANDOI', 'DaPhucHoi') IS NULL ALTER TABLE dbo.HR_TBL_LANDOI ADD DaPhucHoi BIT NOT NULL CONSTRAINT DF_HR_TBL_LANDOI_PH DEFAULT 0, NguoiPhucHoi NVARCHAR(100) NULL, NgayPhucHoi DATETIME NULL, GhiChuPhucHoi NVARCHAR(500) NULL;
GO
CREATE OR ALTER FUNCTION dbo.fn_HR_MucLuongCoSo_TaiNgay (@d DATE) RETURNS DECIMAL(18,2)
AS
BEGIN
    RETURN (SELECT TOP (1) ISNULL(m.MucLuongCoSo, 0) FROM dbo.HR_DM_MUCLUONG_COSO m
            WHERE ISNULL(m.IsDeleted, 0) = 0 AND ISNULL(m.IsActived, 1) = 1 AND CONVERT(DATE, m.TuNgay) <= @d AND (m.DenNgay IS NULL OR CONVERT(DATE, m.DenNgay) >= @d)
            ORDER BY m.TuNgay DESC, m.NgayTao DESC);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_ThangBangLuong_ApDung
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @V UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.VTVLId') AS UNIQUEIDENTIFIER), @D DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNgay') AS DATE),
            @B1 DECIMAL(18,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.Bac1') AS DECIMAL(18,4)), @R DECIMAL(18,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.MucTangMoiBac') AS DECIMAL(18,4)),
            @N INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.SoBacLuong') AS INT), @GC NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.GhiChu'))), N''),
            @Ghi BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Ghi') AS BIT), 0), @Rieng BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.CaHeSoRieng') AS BIT), 0),
            -- [01/12] ChiThang = 1: chỉ đổi THANG (mức sàn tham chiếu) — không lan sang hệ số người / tham số / bảng lương (lương thoả thuận giữ nguyên); vẫn lưu bản gốc, phục hồi được
            @ChiThang BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.ChiThang') AS BIT), 0);
    IF @V IS NULL OR @D IS NULL OR ISNULL(@B1, 0) <= 0 OR @R IS NULL OR @R < 0 OR ISNULL(@N, 0) NOT BETWEEN 1 AND 20
        THROW 50001, N'Nhập vị trí, ngày áp dụng, hệ số bậc 1 (> 0), mức tăng mỗi bậc (≥ 0) và số bậc (1–20).', 1;
    IF @Ghi = 1 AND @GC IS NULL THROW 50003, N'Ghi lý do thay đổi thang bảng lương (để lưu vết).', 1;

    -- thang cũ tại D + hết hiệu lực của phiên bản mới (trước phiên bản kế tiếp)
    DECLARE @B1c DECIMAL(18,4), @Rc DECIMAL(18,4), @Nc INT, @T3 DECIMAL(18,4), @Ten NVARCHAR(300) = (SELECT TenVTVL FROM dbo.HR_DM_THANGBANG_LUONG_VTVL WHERE Id = @V);
    SELECT TOP (1) @B1c = Bac1, @Rc = MucTangMoiBac, @Nc = SoBacLuong, @T3 = MucTangTuBac3 FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN WHERE VTVLId = @V AND IsDeleted = 0 AND TuNgay <= @D ORDER BY TuNgay DESC;   -- [01/12] giữ % tăng từ bậc 3 của giai đoạn
    IF @B1c IS NULL SELECT @B1c = ISNULL(Bac1, 1), @Rc = ISNULL(MucTangMoiBac, 0), @Nc = ISNULL(NULLIF(SoBacLuong, 0), 9) FROM dbo.HR_DM_THANGBANG_LUONG_VTVL WHERE Id = @V;
    IF @Ten IS NULL THROW 50004, N'Không tìm thấy vị trí việc làm.', 1;
    DECLARE @DEnd DATE = (SELECT MIN(DATEADD(DAY, -1, TuNgay)) FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN WHERE VTVLId = @V AND IsDeleted = 0 AND TuNgay > @D);
    DECLARE @Het DATE = ISNULL(@DEnd, '9999-12-31'), @MlD DECIMAL(18,2) = ISNULL(dbo.fn_HR_MucLuongCoSo_TaiNgay(@D), 0);

    /* 1. Quá trình bậc */
    CREATE TABLE #Q (Id UNIQUEIDENTIFIER PRIMARY KEY, NhanSuId UNIQUEIDENTIFIER, HoTen NVARCHAR(300), TuNgay DATE, DenNgay DATE, BacSo INT,
                     HsCu DECIMAL(18,4), HsThangCu DECIMAL(18,4), HsMoi DECIMAL(18,4), MucCu DECIMAL(18,2), MlcsMoi DECIMAL(18,2), MucMoi DECIMAL(18,2),
                     TheoThang BIT, ApDung BIT, Tach BIT, CoDuoi BIT, IdMoi UNIQUEIDENTIFIER DEFAULT NEWID(), IdDuoi UNIQUEIDENTIFIER DEFAULT NEWID());
    INSERT #Q (Id, NhanSuId, HoTen, TuNgay, DenNgay, BacSo, HsCu, HsThangCu, HsMoi, MucCu, MlcsMoi, MucMoi, TheoThang, ApDung, Tach, CoDuoi)
    SELECT q.Id, q.NhanSuId, n.HoTen, q.TuNgay, q.DenNgay, q.BacSo, q.HeSoLuong,
           ROUND(dbo.fn_HR_HeSoThang(@B1c, @Rc, @T3, q.BacSo), 2), ROUND(dbo.fn_HR_HeSoThang(@B1, @R, @T3, q.BacSo), 2),
           q.MucLuongApDung, CASE WHEN q.TuNgay < @D THEN @MlD ELSE ISNULL(NULLIF(q.MucLuongCoSo, 0), dbo.fn_HR_MucLuongCoSo_TaiNgay(q.TuNgay)) END, 0,
           0, 0, CASE WHEN q.TuNgay < @D THEN 1 ELSE 0 END, CASE WHEN @DEnd IS NOT NULL AND (q.DenNgay IS NULL OR q.DenNgay > @DEnd) THEN 1 ELSE 0 END
    FROM dbo.HR_QUATRINH_BACLUONG q
    JOIN dbo.THONGTINNHANSU n ON n.Id = q.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0
    LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = q.ChucVuId
    WHERE ISNULL(q.IsDeleted, 0) = 0 AND COALESCE(q.ThangBangLuongVTVLId, cv.ThangBangLuongVTVLId) = @V AND ISNULL(q.BacSo, 0) BETWEEN 1 AND @N
      AND (q.DenNgay IS NULL OR q.DenNgay >= @D) AND q.TuNgay <= @Het;
    UPDATE #Q SET TheoThang = CASE WHEN ABS(ISNULL(HsCu, 0) - HsThangCu) < 0.005 THEN 1 ELSE 0 END, MucMoi = ROUND(HsMoi * MlcsMoi, 0);
    UPDATE #Q SET ApDung = CASE WHEN @ChiThang = 0 AND (TheoThang = 1 OR @Rieng = 1) AND HsMoi <> ISNULL(HsCu, 0) THEN 1 ELSE 0 END;

    /* hệ số / mức áp dụng tại ngày, trước & sau khi đổi (chỉ người có dòng áp dụng) */
    CREATE TABLE #P (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT #P SELECT DISTINCT NhanSuId FROM #Q WHERE ApDung = 1;

    /* 2. Tham số người: dòng hiện có (đánh dấu suy ra từ hệ số) + dòng mới từ D */
    CREATE TABLE #T (Id UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, TuNgay DATE, LuongCBCu DECIMAL(18,2), LuongCBMoi DECIMAL(18,2), SuyRa BIT, Moi BIT, Doi BIT);
    INSERT #T (Id, NhanSuId, TuNgay, LuongCBCu, LuongCBMoi, SuyRa, Moi, Doi)
    SELECT t.Id, t.NhanSuId, t.TuNgay, t.LuongCB, t.LuongCB,
           CASE WHEN t.LuongCB IS NOT NULL AND ABS(t.LuongCB - ROUND(ISNULL(hc.HeSoLuong, 0) * ISNULL(dbo.fn_HR_MucLuongCoSo_TaiNgay(t.TuNgay), 0), 0)) < 1 THEN 1 ELSE 0 END, 0, 0
    FROM dbo.HR_LUONG_THAMSO_NHANSU t JOIN #P p ON p.NhanSuId = t.NhanSuId
    OUTER APPLY (SELECT TOP (1) x.HeSoLuong FROM dbo.HR_QUATRINH_BACLUONG x WHERE x.NhanSuId = t.NhanSuId AND ISNULL(x.IsDeleted, 0) = 0 AND x.TuNgay <= t.TuNgay
                 AND (x.DenNgay IS NULL OR x.DenNgay >= t.TuNgay) ORDER BY x.TuNgay DESC) hc
    WHERE ISNULL(t.IsDeleted, 0) = 0;
    -- hệ số mới tại ngày d của người p: dòng quá trình áp dụng phủ d (d ≥ D) → HsMoi
    UPDATE t SET LuongCBMoi = ROUND(q.HsMoi * ISNULL(dbo.fn_HR_MucLuongCoSo_TaiNgay(t.TuNgay), 0), 0), Doi = 1
    FROM #T t CROSS APPLY (SELECT TOP (1) q.HsMoi FROM #Q q WHERE q.ApDung = 1 AND q.NhanSuId = t.NhanSuId AND t.TuNgay >= q.TuNgay AND (q.DenNgay IS NULL OR t.TuNgay <= q.DenNgay) ORDER BY q.TuNgay DESC) q
    WHERE t.SuyRa = 1 AND t.TuNgay BETWEEN @D AND @Het;
    INSERT #T (Id, NhanSuId, TuNgay, LuongCBCu, LuongCBMoi, SuyRa, Moi, Doi)
    SELECT NEWID(), t.NhanSuId, @D, NULL, ROUND(q.HsMoi * @MlD, 0), 1, 1, 1
    FROM #T t
    CROSS APPLY (SELECT TOP (1) q.HsMoi FROM #Q q WHERE q.ApDung = 1 AND q.NhanSuId = t.NhanSuId AND @D >= q.TuNgay AND (q.DenNgay IS NULL OR @D <= q.DenNgay) ORDER BY q.TuNgay DESC) q
    WHERE t.Moi = 0 AND t.SuyRa = 1 AND t.TuNgay < @D
      AND t.TuNgay = (SELECT MAX(z.TuNgay) FROM #T z WHERE z.NhanSuId = t.NhanSuId AND z.Moi = 0 AND z.TuNgay <= @D)   -- dòng đang hiệu lực tại D
      AND NOT EXISTS (SELECT 1 FROM #T z WHERE z.NhanSuId = t.NhanSuId AND z.TuNgay = @D);
    UPDATE #T SET Doi = 0 WHERE Moi = 0 AND Doi = 1 AND LuongCBMoi = LuongCBCu;

    /* 3. Bảng lương các tháng trong phạm vi */
    CREATE TABLE #B (Id UNIQUEIDENTIFIER PRIMARY KEY, NhanSuId UNIQUEIDENTIFIER, HoTen NVARCHAR(300), Nam INT, Thang INT, Duyet INT, Loai INT,
                     ELuu DECIMAL(18,2), ECu DECIMAL(18,2), EMoi DECIMAL(18,2), J5 DECIMAL(18,4), G DECIMAL(18,4),
                     HCu DECIMAL(18,2), FCu DECIMAL(18,2), TCCu DECIMAL(18,2), TLCu DECIMAL(18,2), HMoi DECIMAL(18,2), FMoi DECIMAL(18,2),
                     BhxhM DECIMAL(18,2), BhytM DECIMAL(18,2), BhtnM DECIMAL(18,2), TrangThai VARCHAR(10));
    INSERT #B (Id, NhanSuId, HoTen, Nam, Thang, Duyet, Loai, ELuu, ECu, EMoi, J5, G, HCu, FCu, TCCu, TLCu, TrangThai)
    SELECT b.Id, b.NhanSuId, n.HoTen, b.Nam, b.Thang, ISNULL(b.TrangThaiDuyet, 0), lt.LoaiNhanVienId, b.LuongTinhLuong,
           COALESCE(tc.LuongCB, qc.MucLuongApDung), COALESCE(tm.LuongCBMoi, qm.MucMoi, qc.MucLuongApDung),
           ISNULL(b.SoNgayCongChuan, 0), ISNULL(b.SoNgayCongThucTe, 0), ISNULL(b.LuongTheoNgayCong, 0), ISNULL(b.TongBaoHiemNlD, 0), ISNULL(b.TongThuNhap, 0), ISNULL(b.ThucLinh, 0), ''
    FROM dbo.HR_BANGLUONG_THANG b JOIN #P p ON p.NhanSuId = b.NhanSuId
    JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
    CROSS APPLY (SELECT EOMONTH(DATEFROMPARTS(b.Nam, b.Thang, 1)) AS Cuoi) k
    OUTER APPLY (SELECT TOP (1) x.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(b.NhanSuId, k.Cuoi) x) lt
    OUTER APPLY (SELECT TOP (1) t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = b.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0 AND t.TuNgay <= k.Cuoi ORDER BY t.TuNgay DESC) tc
    OUTER APPLY (SELECT TOP (1) t.LuongCBMoi FROM #T t WHERE t.NhanSuId = b.NhanSuId AND t.TuNgay <= k.Cuoi ORDER BY t.TuNgay DESC) tm
    OUTER APPLY (SELECT TOP (1) x.MucLuongApDung FROM dbo.HR_QUATRINH_BACLUONG x WHERE x.NhanSuId = b.NhanSuId AND ISNULL(x.IsDeleted, 0) = 0 AND x.TuNgay <= k.Cuoi
                 AND (x.DenNgay IS NULL OR x.DenNgay >= k.Cuoi) ORDER BY x.TuNgay DESC) qc
    OUTER APPLY (SELECT TOP (1) q.MucMoi FROM #Q q WHERE q.ApDung = 1 AND q.NhanSuId = b.NhanSuId AND k.Cuoi >= @D AND k.Cuoi >= q.TuNgay AND (q.DenNgay IS NULL OR k.Cuoi <= q.DenNgay) ORDER BY q.TuNgay DESC) qm
    WHERE ISNULL(b.IsDeleted, 0) = 0 AND k.Cuoi BETWEEN @D AND @Het;
    DELETE #B WHERE ISNULL(EMoi, -1) = ISNULL(ECu, -1);
    UPDATE #B SET TrangThai = CASE WHEN ISNULL(Loai, 1) NOT IN (1, 2, 4) THEN 'loai' WHEN Duyet >= 2 OR dbo.fn_HR_LUONG_KhoaChiTra(Nam, Thang) = 1 THEN 'khoa' WHEN ABS(ISNULL(ELuu, 0) - ISNULL(ECu, 0)) >= 1 THEN 'tay' ELSE 'doi' END;
    UPDATE #B SET BhxhM = ROUND(EMoi * 0.08, 0), BhytM = ROUND(EMoi * 0.015, 0), BhtnM = ROUND(EMoi * 0.01, 0),
                  HMoi = CASE WHEN J5 > 0 THEN ROUND(EMoi / J5 * G, 0) ELSE EMoi END
    WHERE TrangThai = 'doi';
    UPDATE #B SET FMoi = BhxhM + BhytM + BhtnM WHERE TrangThai = 'doi';

    DECLARE @LanId UNIQUEIDENTIFIER = NULL, @SoLan INT = NULL;
    IF @Ghi = 1
    BEGIN
        SET @LanId = NEWID();
        BEGIN TRAN;
        SET @SoLan = 1 + (SELECT COUNT(*) FROM dbo.HR_TBL_LANDOI WITH (UPDLOCK, HOLDLOCK) WHERE VTVLId = @V);
        -- BẢN GỐC để phục hồi (trước mọi thay đổi)
        DECLARE @PbId UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.HR_TBL_LANDOI_CT (LanDoiId, Loai, RefId, Truong, GiaTriJson)
        SELECT @LanId, 'GOC_VTVL', v.Id, '*', (SELECT v.Bac1, v.MucTangMoiBac, v.SoBacLuong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) FROM dbo.HR_DM_THANGBANG_LUONG_VTVL v WHERE v.Id = @V
        UNION ALL SELECT @LanId, 'GOC_PB', p.Id, '*', (SELECT p.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN p
                  WHERE p.VTVLId = @V AND p.IsDeleted = 0 AND (p.TuNgay = @D OR p.Id = (SELECT TOP 1 x.Id FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN x WHERE x.VTVLId = @V AND x.IsDeleted = 0 AND x.TuNgay < @D ORDER BY x.TuNgay DESC))
        UNION ALL SELECT @LanId, 'GOC_QTBL', x.Id, '*', (SELECT x.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) FROM dbo.HR_QUATRINH_BACLUONG x JOIN #Q q ON q.Id = x.Id WHERE q.ApDung = 1
        UNION ALL SELECT @LanId, 'GOC_TS', t.Id, '*', (SELECT t.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) FROM dbo.HR_LUONG_THAMSO_NHANSU t JOIN #T z ON z.Id = t.Id WHERE z.Moi = 0 AND z.Doi = 1
        UNION ALL SELECT @LanId, 'GOC_BL', b.Id, '*', (SELECT b.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) FROM dbo.HR_BANGLUONG_THANG b JOIN #B z ON z.Id = b.Id WHERE z.TrangThai = 'doi'
        UNION ALL SELECT @LanId, 'MOI_QTBL', q.IdMoi, '*', NULL FROM #Q q WHERE q.ApDung = 1 AND q.Tach = 1
        UNION ALL SELECT @LanId, 'MOI_QTBL', q.IdDuoi, '*', NULL FROM #Q q WHERE q.ApDung = 1 AND q.CoDuoi = 1
        UNION ALL SELECT @LanId, 'MOI_TS', z.Id, '*', NULL FROM #T z WHERE z.Moi = 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN WHERE VTVLId = @V AND TuNgay = @D AND IsDeleted = 0)
            INSERT dbo.HR_TBL_LANDOI_CT (LanDoiId, Loai, RefId, Truong) VALUES (@LanId, 'MOI_PB', @PbId, '*');
        -- phiên bản thang (giống sp_HR_ThangBangLuong_CapNhat)
        IF EXISTS (SELECT 1 FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN WHERE VTVLId = @V AND TuNgay = @D AND IsDeleted = 0)
            UPDATE dbo.HR_DM_THANGBANG_LUONG_PHIENBAN SET Bac1 = @B1, MucTangMoiBac = @R, SoBacLuong = @N, GhiChu = @GC, NguoiTao = @Nguoi, NgayTao = GETDATE()
            WHERE VTVLId = @V AND TuNgay = @D AND IsDeleted = 0;
        ELSE
            INSERT dbo.HR_DM_THANGBANG_LUONG_PHIENBAN (Id, VTVLId, TuNgay, DenNgay, Bac1, MucTangMoiBac, SoBacLuong, MucTangTuBac3, GhiChu, NguoiTao)
            VALUES (@PbId, @V, @D, @DEnd, @B1, @R, @N, @T3, @GC, @Nguoi);
        UPDATE p SET p.DenNgay = DATEADD(DAY, -1, @D) FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN p
        WHERE p.Id = (SELECT TOP 1 x.Id FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN x WHERE x.VTVLId = @V AND x.IsDeleted = 0 AND x.TuNgay < @D ORDER BY x.TuNgay DESC);
        UPDATE v SET v.Bac1 = p.Bac1, v.MucTangMoiBac = p.MucTangMoiBac, v.SoBacLuong = p.SoBacLuong, v.NgaySua = GETDATE(), v.NguoiSua = @Nguoi
        FROM dbo.HR_DM_THANGBANG_LUONG_VTVL v
        CROSS APPLY (SELECT TOP 1 * FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN x WHERE x.VTVLId = v.Id AND x.IsDeleted = 0 AND x.TuNgay <= CAST(GETDATE() AS DATE) ORDER BY x.TuNgay DESC) p
        WHERE v.Id = @V;

        -- quá trình bậc: dòng nằm trọn trong phạm vi → sửa tại chỗ; dòng bắt đầu trước D → khép D−1 + thêm đoạn mới; dòng kéo quá phạm vi → thêm đoạn đuôi giữ hệ số cũ
        DECLARE @Lydo NVARCHAR(500) = LEFT(N'Thang bảng lương đổi từ ' + CONVERT(VARCHAR(10), @D, 103) + N' (lần ' + CAST(@SoLan AS NVARCHAR(10)) + N'): ' + @GC, 500);
        INSERT dbo.HR_QUATRINH_BACLUONG (Id, NhanSuId, TuNgay, DenNgay, BacLuong, HeSoLuong, MucLuongCoSo, MucLuongApDung, LoaiDieuChinh, LyDo, NgayTao, NguoiTao, IsActived, IsDeleted,
               CongThucLuongId, LoaiCongThuc, TenCongThuc, BacLuongText, BacSo, TongBac, BacLuongId, NgachLuongId, ThangBangLuongVTVLId, NgayDuKienTangBac, TuDongTang, TrangThai, ChucVuId)
        SELECT q.IdDuoi, x.NhanSuId, DATEADD(DAY, 1, @DEnd), x.DenNgay, x.BacLuong, x.HeSoLuong, x.MucLuongCoSo, x.MucLuongApDung, x.LoaiDieuChinh, x.LyDo, GETDATE(), @Nguoi, x.IsActived, 0,
               x.CongThucLuongId, x.LoaiCongThuc, x.TenCongThuc, x.BacLuongText, x.BacSo, x.TongBac, x.BacLuongId, x.NgachLuongId, x.ThangBangLuongVTVLId, x.NgayDuKienTangBac, x.TuDongTang, x.TrangThai, x.ChucVuId
        FROM dbo.HR_QUATRINH_BACLUONG x JOIN #Q q ON q.Id = x.Id WHERE q.ApDung = 1 AND q.CoDuoi = 1;
        INSERT dbo.HR_QUATRINH_BACLUONG (Id, NhanSuId, TuNgay, DenNgay, BacLuong, HeSoLuong, MucLuongCoSo, MucLuongApDung, LoaiDieuChinh, LyDo, NgayTao, NguoiTao, IsActived, IsDeleted,
               CongThucLuongId, LoaiCongThuc, TenCongThuc, BacLuongText, BacSo, TongBac, BacLuongId, NgachLuongId, ThangBangLuongVTVLId, NgayDuKienTangBac, TuDongTang, TrangThai, ChucVuId)
        SELECT q.IdMoi, x.NhanSuId, @D, CASE WHEN q.CoDuoi = 1 THEN @DEnd ELSE x.DenNgay END, x.BacLuong, q.HsMoi, q.MlcsMoi, q.MucMoi, x.LoaiDieuChinh, @Lydo, GETDATE(), @Nguoi, x.IsActived, 0,
               x.CongThucLuongId, x.LoaiCongThuc, x.TenCongThuc, x.BacLuongText, x.BacSo, x.TongBac, x.BacLuongId, x.NgachLuongId, x.ThangBangLuongVTVLId, x.NgayDuKienTangBac, x.TuDongTang, x.TrangThai, x.ChucVuId
        FROM dbo.HR_QUATRINH_BACLUONG x JOIN #Q q ON q.Id = x.Id WHERE q.ApDung = 1 AND q.Tach = 1;
        UPDATE x SET x.DenNgay = DATEADD(DAY, -1, @D), x.NgaySua = GETDATE(), x.NguoiSua = @Nguoi
        FROM dbo.HR_QUATRINH_BACLUONG x JOIN #Q q ON q.Id = x.Id WHERE q.ApDung = 1 AND q.Tach = 1;
        UPDATE x SET x.HeSoLuong = q.HsMoi, x.MucLuongCoSo = q.MlcsMoi, x.MucLuongApDung = q.MucMoi, x.DenNgay = CASE WHEN q.CoDuoi = 1 THEN @DEnd ELSE x.DenNgay END,
                     x.LyDo = @Lydo, x.NgaySua = GETDATE(), x.NguoiSua = @Nguoi
        FROM dbo.HR_QUATRINH_BACLUONG x JOIN #Q q ON q.Id = x.Id WHERE q.ApDung = 1 AND q.Tach = 0;

        -- tham số người
        UPDATE t SET t.LuongCB = x.LuongCBMoi, t.NgaySua = GETDATE(), t.NguoiSua = @Nguoi,
                     t.GhiChu = LEFT(ISNULL(t.GhiChu + N' · ', N'') + N'[thang lần ' + CAST(@SoLan AS NVARCHAR(10)) + N': ' + FORMAT(x.LuongCBCu, 'N0') + N' → ' + FORMAT(x.LuongCBMoi, 'N0') + N']', 500)
        FROM dbo.HR_LUONG_THAMSO_NHANSU t JOIN #T x ON x.Id = t.Id WHERE x.Moi = 0 AND x.Doi = 1;
        INSERT dbo.HR_LUONG_THAMSO_NHANSU (Id, NhanSuId, TuNgay, LuongCB, MucComTruaNgay, TyLeXangXe, GhiChu, Nguon, NgayTao, NguoiTao, IsDeleted)
        SELECT x.Id, x.NhanSuId, x.TuNgay, x.LuongCBMoi, c.MucComTruaNgay, c.TyLeXangXe, LEFT(@Lydo, 500), N'thangbangluong', GETDATE(), @Nguoi, 0
        FROM #T x
        OUTER APPLY (SELECT TOP (1) t.MucComTruaNgay, t.TyLeXangXe FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = x.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0 AND t.TuNgay < x.TuNgay ORDER BY t.TuNgay DESC) c
        WHERE x.Moi = 1;

        -- bảng lương
        UPDATE b SET b.LuongTinhLuong = x.EMoi, b.LuongHopDong = CASE WHEN b.LuongHopDong = x.ELuu THEN x.EMoi ELSE b.LuongHopDong END,
                     b.LuongTheoNgayCong = x.HMoi, b.BhxhNlD = x.BhxhM, b.BhytNlD = x.BhytM, b.BhtnNlD = x.BhtnM, b.TongBaoHiemNlD = x.FMoi,
                     b.TongThuNhap = ISNULL(b.TongThuNhap, 0) + (x.HMoi - x.HCu), b.ThucLinh = ISNULL(b.ThucLinh, 0) + (x.HMoi - x.HCu) - (x.FMoi - x.FCu),
                     b.NgaySua = GETDATE(), b.NguoiSua = @Nguoi
        FROM dbo.HR_BANGLUONG_THANG b JOIN #B x ON x.Id = b.Id WHERE x.TrangThai = 'doi';

        -- lịch sử
        INSERT dbo.HR_TBL_LANDOI (Id, SoLan, VTVLId, TuNgay, DenNgay, Bac1Cu, TangCu, SoBacCu, Bac1Moi, TangMoi, SoBacMoi, CaHeSoRieng, GhiChu, SoQuaTrinh, SoThamSo, SoBangLuong, NguoiTao)
        VALUES (@LanId, @SoLan, @V, @D, @DEnd, @B1c, @Rc, @Nc, @B1, @R, @N, @Rieng, @GC,
                (SELECT COUNT(*) FROM #Q WHERE ApDung = 1), (SELECT COUNT(*) FROM #T WHERE Doi = 1), (SELECT COUNT(*) FROM #B WHERE TrangThai = 'doi'), @Nguoi);
        INSERT dbo.HR_TBL_LANDOI_CT (LanDoiId, Loai, RefId, NhanSuId, Nam, Thang, Truong, GiaTriCu, GiaTriMoi)
        SELECT @LanId, 'QTBL', Id, NhanSuId, NULL, NULL, 'HeSoLuong', HsCu, HsMoi FROM #Q WHERE ApDung = 1
        UNION ALL SELECT @LanId, 'THAMSO', Id, NhanSuId, YEAR(TuNgay), MONTH(TuNgay), 'LuongCB', LuongCBCu, LuongCBMoi FROM #T WHERE Doi = 1
        UNION ALL SELECT @LanId, 'BL', x.Id, x.NhanSuId, x.Nam, x.Thang, v.Truong, v.Cu, v.Moi
        FROM #B x CROSS APPLY (VALUES ('E', x.ECu, x.EMoi), ('F', x.FCu, x.FMoi), ('H', x.HCu - x.FCu, x.HMoi - x.FMoi),
                                      ('M', NULL, x.HMoi - x.HCu - (x.FMoi - x.FCu)), ('Q', x.TLCu, x.TLCu + (x.HMoi - x.HCu) - (x.FMoi - x.FCu))) v (Truong, Cu, Moi)
        WHERE x.TrangThai = 'doi';
        COMMIT;
    END

    SELECT (SELECT Ghi = @Ghi, LanDoiId = @LanId, SoLan = @SoLan, VTVLId = @V, TenVTVL = @Ten, TuNgay = CONVERT(VARCHAR(10), @D, 23), DenNgay = CONVERT(VARCHAR(10), @DEnd, 23),
                   Cu = JSON_QUERY((SELECT Bac1 = @B1c, MucTangMoiBac = @Rc, SoBacLuong = @Nc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                   Moi = JSON_QUERY((SELECT Bac1 = @B1, MucTangMoiBac = @R, SoBacLuong = @N FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                   Bac = JSON_QUERY(ISNULL((SELECT Bac = s.n, HsCu = CAST(ROUND(@B1c * POWER(1 + CAST(@Rc AS FLOAT), s.n - 1), 4) AS DECIMAL(18,4)),
                                                   HsMoi = CAST(ROUND(@B1 * POWER(1 + CAST(@R AS FLOAT), s.n - 1), 4) AS DECIMAL(18,4)),
                                                   MucCu = CAST(ROUND(@MlD * ROUND(@B1c * POWER(1 + CAST(@Rc AS FLOAT), s.n - 1), 4), 0) AS DECIMAL(18,0)),
                                                   MucMoi = CAST(ROUND(@MlD * ROUND(@B1 * POWER(1 + CAST(@R AS FLOAT), s.n - 1), 4), 0) AS DECIMAL(18,0))
                                            FROM (SELECT TOP (CASE WHEN @N > @Nc THEN @N ELSE @Nc END) n = ROW_NUMBER() OVER (ORDER BY (SELECT 1)) FROM sys.all_objects) s FOR JSON PATH), '[]')),
                   QuaTrinh = JSON_QUERY(ISNULL((SELECT HoTen, NhanSuId, TuNgay = CONVERT(VARCHAR(10), TuNgay, 23), DenNgay = CONVERT(VARCHAR(10), DenNgay, 23), BacSo, HsCu, HsThangCu, HsMoi, MucCu, MucMoi, TheoThang, ApDung, Tach
                                                FROM #Q ORDER BY ApDung DESC, HoTen, TuNgay FOR JSON PATH), '[]')),
                   ThamSo = JSON_QUERY(ISNULL((SELECT n.HoTen, t.NhanSuId, TuNgay = CONVERT(VARCHAR(10), t.TuNgay, 23), t.LuongCBCu, t.LuongCBMoi, t.Moi
                                              FROM #T t JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId WHERE t.Doi = 1 ORDER BY n.HoTen, t.TuNgay FOR JSON PATH), '[]')),
                   BangLuong = JSON_QUERY(ISNULL((SELECT HoTen, NhanSuId, Nam, Thang, TrangThai, ELuu, ECu, EMoi, FCu, FMoi, HCu = HCu - FCu, HMoi = HMoi - FMoi, TLCu,
                                                         TLMoi = CASE WHEN TrangThai = 'doi' THEN TLCu + (HMoi - HCu) - (FMoi - FCu) END
                                                  FROM #B ORDER BY HoTen, Nam, Thang FOR JSON PATH), '[]'))
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
/* Lịch sử + dấu: {Nam, Thang} → các ô bảng lương tháng đó đã đổi do thang (lần mới nhất mỗi ô) + danh sách lần đổi (đánh dấu sheet thang);
   {LanDoiId} → chi tiết một lần; {VTVLId} → các lần của một vị trí. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_ThangBangLuong_LichSu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Lan UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.LanDoiId') AS UNIQUEIDENTIFIER), @V UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.VTVLId') AS UNIQUEIDENTIFIER);
    SELECT (SELECT
        Lan = JSON_QUERY(ISNULL((SELECT l.Id, l.SoLan, l.VTVLId, v.TenVTVL, TuNgay = CONVERT(VARCHAR(10), l.TuNgay, 23), DenNgay = CONVERT(VARCHAR(10), l.DenNgay, 23),
                                        l.Bac1Cu, l.TangCu, l.SoBacCu, l.Bac1Moi, l.TangMoi, l.SoBacMoi, l.CaHeSoRieng, l.GhiChu, l.SoQuaTrinh, l.SoThamSo, l.SoBangLuong,
                                        l.NguoiTao, NgayTao = CONVERT(VARCHAR(16), l.NgayTao, 120),
                                        l.DaPhucHoi, l.NguoiPhucHoi, NgayPhucHoi = CONVERT(VARCHAR(16), l.NgayPhucHoi, 120), l.GhiChuPhucHoi,
                                        LaMoiNhat = CAST(CASE WHEN l.DaPhucHoi = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_TBL_LANDOI z WHERE z.VTVLId = l.VTVLId AND z.DaPhucHoi = 0 AND z.NgayTao > l.NgayTao) THEN 1 ELSE 0 END AS BIT)
                                 FROM dbo.HR_TBL_LANDOI l LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id = l.VTVLId
                                 WHERE (@V IS NULL OR l.VTVLId = @V) AND (@Lan IS NULL OR l.Id = @Lan) ORDER BY l.NgayTao DESC FOR JSON PATH), '[]')),
        Dau = JSON_QUERY(ISNULL((SELECT c.NhanSuId, c.Truong, c.GiaTriCu, c.GiaTriMoi, l.SoLan, LanDoiId = l.Id, v.TenVTVL, TuNgay = CONVERT(VARCHAR(10), l.TuNgay, 23), l.GhiChu,
                                        l.NguoiTao, NgayTao = CONVERT(VARCHAR(16), l.NgayTao, 120),
                                        SoLanO = (SELECT COUNT(*) FROM dbo.HR_TBL_LANDOI_CT z WHERE z.Loai = 'BL' AND z.NhanSuId = c.NhanSuId AND z.Nam = c.Nam AND z.Thang = c.Thang AND z.Truong = c.Truong)
                                 FROM dbo.HR_TBL_LANDOI_CT c JOIN dbo.HR_TBL_LANDOI l ON l.Id = c.LanDoiId LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id = l.VTVLId
                                 WHERE @Nam IS NOT NULL AND c.Loai = 'BL' AND c.Nam = @Nam AND c.Thang = @Thang AND l.DaPhucHoi = 0
                                   AND c.Id = (SELECT MAX(z.Id) FROM dbo.HR_TBL_LANDOI_CT z JOIN dbo.HR_TBL_LANDOI zl ON zl.Id = z.LanDoiId AND zl.DaPhucHoi = 0 WHERE z.Loai = 'BL' AND z.NhanSuId = c.NhanSuId AND z.Nam = c.Nam AND z.Thang = c.Thang AND z.Truong = c.Truong)
                                 FOR JSON PATH), '[]')),
        ChiTiet = JSON_QUERY(ISNULL((SELECT c.Loai, c.NhanSuId, n.HoTen, c.Nam, c.Thang, c.Truong, c.GiaTriCu, c.GiaTriMoi
                                     FROM dbo.HR_TBL_LANDOI_CT c LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = c.NhanSuId
                                     WHERE @Lan IS NOT NULL AND c.LanDoiId = @Lan AND c.Loai IN ('QTBL', 'THAMSO', 'BL') ORDER BY c.Loai, n.HoTen, c.Nam, c.Thang, c.Id FOR JSON PATH), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
/* PHỤC HỒI một lần đổi thang: {LanDoiId, GhiChu} — trả phiên bản thang, VTVL, quá trình bậc, tham số, bảng lương về BẢN GỐC; dòng thêm mới → ẩn.
   Chỉ phục hồi lần mới nhất chưa phục hồi của vị trí (phục hồi lần sau trước). Dòng bảng lương nay đã duyệt (≥ 2) → giữ, báo lại.
   Ghi người phục hồi + ngày giờ phục hồi + lý do vào HR_TBL_LANDOI. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_ThangBangLuong_PhucHoi
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Lan UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.LanDoiId') AS UNIQUEIDENTIFIER), @GC NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.GhiChu'))), N''), @V UNIQUEIDENTIFIER;
    SELECT @V = VTVLId FROM dbo.HR_TBL_LANDOI WHERE Id = @Lan;
    IF @V IS NULL THROW 50601, N'Không tìm thấy lần đổi.', 1;
    IF EXISTS (SELECT 1 FROM dbo.HR_TBL_LANDOI WHERE Id = @Lan AND DaPhucHoi = 1) THROW 50602, N'Lần này đã được phục hồi.', 1;
    IF EXISTS (SELECT 1 FROM dbo.HR_TBL_LANDOI z JOIN dbo.HR_TBL_LANDOI l ON l.Id = @Lan WHERE z.VTVLId = @V AND z.DaPhucHoi = 0 AND z.NgayTao > l.NgayTao)
        THROW 50603, N'Có lần đổi mới hơn của thang này — phục hồi lần mới hơn trước.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.HR_TBL_LANDOI_CT WHERE LanDoiId = @Lan AND Loai LIKE 'GOC[_]%') THROW 50604, N'Lần này không có bản gốc để phục hồi (lưu trước khi có chức năng phục hồi).', 1;
    DECLARE @Giu INT = (SELECT COUNT(*) FROM dbo.HR_TBL_LANDOI_CT c JOIN dbo.HR_BANGLUONG_THANG b ON b.Id = c.RefId WHERE c.LanDoiId = @Lan AND c.Loai = 'GOC_BL' AND ISNULL(b.TrangThaiDuyet, 0) >= 2);
    BEGIN TRAN;
    -- phiên bản thang + giá trị hiện hành VTVL
    UPDATE p SET p.Bac1 = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.Bac1') AS DECIMAL(18,4)), p.MucTangMoiBac = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.MucTangMoiBac') AS DECIMAL(18,4)),
                 p.SoBacLuong = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.SoBacLuong') AS INT), p.DenNgay = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.DenNgay') AS DATE),
                 p.GhiChu = JSON_VALUE(c.GiaTriJson, '$.GhiChu'), p.NguoiTao = JSON_VALUE(c.GiaTriJson, '$.NguoiTao'), p.NgayTao = ISNULL(TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.NgayTao') AS DATETIME), p.NgayTao)
    FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN p JOIN dbo.HR_TBL_LANDOI_CT c ON c.RefId = p.Id AND c.LanDoiId = @Lan AND c.Loai = 'GOC_PB';
    UPDATE p SET p.IsDeleted = 1 FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN p JOIN dbo.HR_TBL_LANDOI_CT c ON c.RefId = p.Id AND c.LanDoiId = @Lan AND c.Loai = 'MOI_PB';
    UPDATE v SET v.Bac1 = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.Bac1') AS DECIMAL(18,4)), v.MucTangMoiBac = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.MucTangMoiBac') AS DECIMAL(18,4)),
                 v.SoBacLuong = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.SoBacLuong') AS INT), v.NgaySua = GETDATE(), v.NguoiSua = @Nguoi
    FROM dbo.HR_DM_THANGBANG_LUONG_VTVL v JOIN dbo.HR_TBL_LANDOI_CT c ON c.RefId = v.Id AND c.LanDoiId = @Lan AND c.Loai = 'GOC_VTVL';
    -- quá trình bậc
    UPDATE q SET q.TuNgay = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.TuNgay') AS DATE), q.DenNgay = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.DenNgay') AS DATE),
                 q.HeSoLuong = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.HeSoLuong') AS DECIMAL(18,4)), q.MucLuongCoSo = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.MucLuongCoSo') AS DECIMAL(18,2)),
                 q.MucLuongApDung = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.MucLuongApDung') AS DECIMAL(18,2)), q.LyDo = JSON_VALUE(c.GiaTriJson, '$.LyDo'), q.IsDeleted = 0,
                 q.NgaySua = GETDATE(), q.NguoiSua = @Nguoi
    FROM dbo.HR_QUATRINH_BACLUONG q JOIN dbo.HR_TBL_LANDOI_CT c ON c.RefId = q.Id AND c.LanDoiId = @Lan AND c.Loai = 'GOC_QTBL';
    UPDATE q SET q.IsDeleted = 1, q.NgaySua = GETDATE(), q.NguoiSua = @Nguoi FROM dbo.HR_QUATRINH_BACLUONG q JOIN dbo.HR_TBL_LANDOI_CT c ON c.RefId = q.Id AND c.LanDoiId = @Lan AND c.Loai = 'MOI_QTBL';
    -- tham số người
    UPDATE t SET t.LuongCB = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.LuongCB') AS DECIMAL(18,2)), t.GhiChu = JSON_VALUE(c.GiaTriJson, '$.GhiChu'), t.NgaySua = GETDATE(), t.NguoiSua = @Nguoi
    FROM dbo.HR_LUONG_THAMSO_NHANSU t JOIN dbo.HR_TBL_LANDOI_CT c ON c.RefId = t.Id AND c.LanDoiId = @Lan AND c.Loai = 'GOC_TS';
    UPDATE t SET t.IsDeleted = 1, t.NgaySua = GETDATE(), t.NguoiSua = @Nguoi FROM dbo.HR_LUONG_THAMSO_NHANSU t JOIN dbo.HR_TBL_LANDOI_CT c ON c.RefId = t.Id AND c.LanDoiId = @Lan AND c.Loai = 'MOI_TS';
    -- bảng lương (chưa duyệt)
    UPDATE b SET b.LuongTinhLuong = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.LuongTinhLuong') AS DECIMAL(18,2)), b.LuongHopDong = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.LuongHopDong') AS DECIMAL(18,2)),
                 b.LuongTheoNgayCong = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.LuongTheoNgayCong') AS DECIMAL(18,2)), b.BhxhNlD = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.BhxhNlD') AS DECIMAL(18,2)),
                 b.BhytNlD = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.BhytNlD') AS DECIMAL(18,2)), b.BhtnNlD = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.BhtnNlD') AS DECIMAL(18,2)),
                 b.TongBaoHiemNlD = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.TongBaoHiemNlD') AS DECIMAL(18,2)), b.TongThuNhap = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.TongThuNhap') AS DECIMAL(18,2)),
                 b.ThucLinh = TRY_CAST(JSON_VALUE(c.GiaTriJson, '$.ThucLinh') AS DECIMAL(18,2)), b.NgaySua = GETDATE(), b.NguoiSua = @Nguoi
    FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.HR_TBL_LANDOI_CT c ON c.RefId = b.Id AND c.LanDoiId = @Lan AND c.Loai = 'GOC_BL'
    WHERE ISNULL(b.TrangThaiDuyet, 0) < 2 AND dbo.fn_HR_LUONG_KhoaChiTra(b.Nam, b.Thang) = 0;   -- [01/12] tháng đã chi trả: giữ số thực tế
    UPDATE dbo.HR_TBL_LANDOI SET DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE(), GhiChuPhucHoi = @GC WHERE Id = @Lan;
    COMMIT;
    SELECT (SELECT LanDoiId = @Lan, DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = CONVERT(VARCHAR(16), GETDATE(), 120), SoBangLuongGiu = @Giu
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
