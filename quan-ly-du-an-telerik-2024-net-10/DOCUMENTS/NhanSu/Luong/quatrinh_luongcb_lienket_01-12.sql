/* 01/12/2026 — LIÊN KẾT «MỨC LƯƠNG (E)» sheet Lương chính thức ← «QUÁ TRÌNH THÂM NIÊN».
   Kiểm 159 dòng NS 3341 T1–T11/2026 (PROD): E đã trả = tham số lương người (HR_LUONG_THAMSO_NHANSU.LuongCB) hiệu lực cuối tháng ở 154 dòng
   (T1–T6 = hệ số × 4.960.000; từ T7 số thoả thuận 5,4tr / 5,7tr / 6,2tr / 6,5tr…); lệch: Bùi Hồng Hạnh T1–T4 (E = 0, chưa có quá trình),
   Lưu Tấn Tài T4 (dòng đã duyệt). Mức đóng (hệ số × Lmin) chỉ là căn cứ đóng bảo hiểm, KHÔNG phải số trả.
   → Bảng «Quá trình thâm niên» nay chia GIAI ĐOẠN theo mốc quá trình bậc + mốc đổi Lương CB; mỗi giai đoạn có «Lương CB (E)» (tham số, chưa có thì mức đóng).
     Sheet Lương chính thức: E tháng M = Lương CB (E) của giai đoạn hiệu lực cuối tháng M (dòng đã duyệt giữ số lưu).
   → Sửa «Lương CB (E)» ở Quá trình thâm niên hoặc sửa E ở Lương chính thức (chọn «ghi vào quá trình») = sp_HR_QuaTrinhThamNien_LuongCB (qt-luongcb):
     ghi tham số từ ngày đầu giai đoạn / đầu tháng, lưu bản gốc + người + ngày + lý do, phục hồi được. Các tháng đã lưu lệch → ô cam → «Kiểm tra liên kết» khắc phục.
   Mã NS hiển thị = TAIKHOAN.UserName, không có → MaNhanSu. PROD + DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_QuaTrinhThamNien
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT);
    DECLARE @cuoi DATE = EOMONTH(DATEFROMPARTS(@Nam, @Thang, 1));
    ;WITH Q AS
    (
        SELECT q.*, ROW_NUMBER() OVER (PARTITION BY q.NhanSuId, q.TuNgay ORDER BY q.NgayTao DESC) AS rnTrung
        FROM dbo.HR_QUATRINH_BACLUONG q WHERE ISNULL(q.IsDeleted, 0) = 0
    ),
    -- [01/12] mốc đổi LƯƠNG CB (E) trong tham số người: giai đoạn tách tại đây để mỗi dòng có đúng «Lương CB (E)» đang trả
    TS AS
    (
        SELECT t.NhanSuId, t.TuNgay, t.LuongCB, LAG(t.LuongCB) OVER (PARTITION BY t.NhanSuId ORDER BY t.TuNgay) AS Truoc,
               ROW_NUMBER() OVER (PARTITION BY t.NhanSuId ORDER BY t.TuNgay) AS rn
        FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB IS NOT NULL
    ),
    MOC AS
    (
        SELECT NhanSuId, TuNgay AS Tu FROM Q WHERE rnTrung = 1
        UNION SELECT NhanSuId, DATEADD(DAY, 1, DenNgay) FROM Q WHERE rnTrung = 1 AND DenNgay IS NOT NULL
        UNION SELECT NhanSuId, TuNgay FROM TS WHERE rn = 1 OR LuongCB <> Truoc
    ),
    GD AS
    (
        SELECT m.NhanSuId, m.Tu, Den = DATEADD(DAY, -1, LEAD(m.Tu) OVER (PARTITION BY m.NhanSuId ORDER BY m.Tu)) FROM MOC m
    ),
    NS AS
    (
        SELECT n.Id, n.HoTen, n.MaNhanSu, n.NgayVaoCty, MIN(GD.Tu) AS DauTien,
               ROW_NUMBER() OVER (ORDER BY MIN(GD.Tu), n.HoTen) AS STT
        FROM dbo.THONGTINNHANSU n JOIN GD ON GD.NhanSuId = n.Id
        WHERE ISNULL(n.IsDeleted, 0) = 0
          AND (EXISTS (SELECT 1 FROM Q WHERE Q.NhanSuId = n.Id AND Q.rnTrung = 1) OR EXISTS (SELECT 1 FROM TS WHERE TS.NhanSuId = n.Id))
        GROUP BY n.Id, n.HoTen, n.MaNhanSu, n.NgayVaoCty
    )
    SELECT (SELECT (
        SELECT
            NS.STT, NhanSuId = NS.Id, NS.HoTen, NS.MaNhanSu,
            MaNS = COALESCE((SELECT TOP 1 NULLIF(LTRIM(RTRIM(t.UserName)), N'') FROM dbo.TAIKHOAN t WHERE t.NhanSuId = NS.Id AND ISNULL(t.IsDeleted, 0) = 0 ORDER BY ISNULL(t.IsActived, 1) DESC, t.NgayTao), NS.MaNhanSu),
            DongDau = CAST(CASE WHEN ROW_NUMBER() OVER (PARTITION BY NS.Id ORDER BY GD.Tu) = 1 THEN 1 ELSE 0 END AS BIT),
            TuNgay = CONVERT(VARCHAR(10), GD.Tu, 23), DenNgay = CONVERT(VARCHAR(10), GD.Den, 23), QtTuNgay = CONVERT(VARCHAR(10), Q.TuNgay, 23),
            Id = Q.Id, ChucVuId = Q.ChucVuId, ChucVu = cv.TenChucVu,   -- chức vụ = DM_CHUCVU (danh mục hệ thống)
            ChucVuSheet = NULLIF(LTRIM(RTRIM(REPLACE(Q.LyDo, N'Theo sheet ÁP THÂM NIÊN 2026: ', N''))), N''),
            Bac = Q.BacSo, TongBac = Q.TongBac, HeSo = Q.HeSoLuong,
            Lmin = COALESCE(Q.MucLuongCoSo, ml.MucLuongCoSo),
            MucDong = COALESCE(Q.MucLuongApDung, ROUND(Q.HeSoLuong * COALESCE(Q.MucLuongCoSo, ml.MucLuongCoSo), 0)),
            HienHanh = CAST(CASE WHEN GD.Tu <= @cuoi AND (GD.Den IS NULL OR GD.Den >= @cuoi) THEN 1 ELSE 0 END AS BIT),
            TuongLai = CAST(CASE WHEN GD.Tu > @cuoi THEN 1 ELSE 0 END AS BIT),
            Bac2 = (SELECT CONVERT(VARCHAR(10), MIN(x.TuNgay), 23) FROM Q x WHERE x.NhanSuId = NS.Id AND x.rnTrung = 1 AND x.BacSo = 2),
            Bac3 = (SELECT CONVERT(VARCHAR(10), MIN(x.TuNgay), 23) FROM Q x WHERE x.NhanSuId = NS.Id AND x.rnTrung = 1 AND x.BacSo = 3),
            Bac4 = (SELECT CONVERT(VARCHAR(10), MIN(x.TuNgay), 23) FROM Q x WHERE x.NhanSuId = NS.Id AND x.rnTrung = 1 AND x.BacSo = 4),
            Bac5 = (SELECT CONVERT(VARCHAR(10), MIN(x.TuNgay), 23) FROM Q x WHERE x.NhanSuId = NS.Id AND x.rnTrung = 1 AND x.BacSo = 5),
            XetKeTiep = CONVERT(VARCHAR(10), Q.NgayDuKienTangBac, 23),
            ThamNienThang = COALESCE((SELECT t.ThamNienThang FROM dbo.fn_HR_NhanSu_ThamNienThang(NS.Id, @cuoi) t), DATEDIFF(MONTH, COALESCE(NS.NgayVaoCty, NS.DauTien), DATEADD(DAY, 1, @cuoi))),   -- cộng dồn các đợt làm việc
            -- Lương CB (E) của GIAI ĐOẠN = tham số người hiệu lực đầu giai đoạn; chưa có tham số → mức đóng (hệ số × Lmin). Sheet «Lương chính thức» lấy E từ đây.
            ComNgay = ts.MucComTruaNgay, TyLeXang = ts.TyLeXangXe,
            LuongCB = COALESCE(ts.LuongCB, COALESCE(Q.MucLuongApDung, ROUND(Q.HeSoLuong * COALESCE(Q.MucLuongCoSo, ml.MucLuongCoSo), 0))),
            LuongCBNguon = CASE WHEN ts.LuongCB IS NOT NULL THEN 'TS' WHEN Q.Id IS NOT NULL THEN 'MD' END, ThamSoTu = CONVERT(VARCHAR(10), ts.TuNgay, 23),
            -- [01/12] LƯƠNG THEO THANG BẢNG LƯƠNG: vị trí việc làm (thang) theo chức vụ của quá trình, không có thì chức vụ hồ sơ; bậc của quá trình (không có → 1);
            -- hệ số = Bậc 1 × (1 + tăng mỗi bậc)^(bậc−1) theo phiên bản thang hiệu lực đầu giai đoạn; mức = hệ số × mức lương tối thiểu tại ngày đó
            VTVLId = tg.VTVLId, TenVTVL = tg.TenVTVL, MaVTVL = tg.MaVTVL, BacThang = tg.Bac, HeSoThang = tg.HeSo, LminThang = tg.Lmin,
            LuongThang = CASE WHEN tg.HeSoChuan IS NOT NULL AND tg.Lmin IS NOT NULL THEN ROUND(tg.HeSoChuan * tg.Lmin, 0) END,
            LminLuat = dbo.fn_HR_MucLuongCoSo_TaiNgay(GD.Tu)   -- Lmin theo luật tại ngày (chỉ để ghi chú khi giai đoạn còn áp mức cũ)
        FROM NS
        JOIN GD ON GD.NhanSuId = NS.Id
        OUTER APPLY (SELECT TOP 1 x.* FROM Q x WHERE x.NhanSuId = NS.Id AND x.rnTrung = 1 AND x.TuNgay <= GD.Tu AND (x.DenNgay IS NULL OR x.DenNgay >= GD.Tu) ORDER BY x.TuNgay DESC) Q
        LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = Q.ChucVuId
        OUTER APPLY (SELECT TOP 1 m.MucLuongCoSo FROM dbo.HR_DM_MUCLUONG_COSO m WHERE ISNULL(m.IsDeleted, 0) = 0 AND m.TuNgay <= Q.TuNgay AND (m.DenNgay IS NULL OR m.DenNgay >= Q.TuNgay) ORDER BY m.TuNgay DESC) ml
        OUTER APPLY (SELECT TOP 1 t.MucComTruaNgay, t.TyLeXangXe, t.LuongCB, t.TuNgay FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = NS.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.TuNgay <= GD.Tu ORDER BY t.TuNgay DESC) ts
        OUTER APPLY (SELECT TOP 1 v.Id AS VTVLId, v.TenVTVL, v.MaVTVL FROM dbo.HR_DM_THANGBANG_LUONG_VTVL v
                     WHERE v.Id = COALESCE(Q.ThangBangLuongVTVLId, cv.ThangBangLuongVTVLId,
                                           (SELECT c2.ThangBangLuongVTVLId FROM dbo.THONGTINNHANSU n2 JOIN dbo.DM_CHUCVU c2 ON c2.Id = n2.ChucVuId WHERE n2.Id = NS.Id))) vt
        OUTER APPLY (SELECT VTVLId = vt.VTVLId, TenVTVL = vt.TenVTVL, MaVTVL = vt.MaVTVL, Bac = ISNULL(NULLIF(Q.BacSo, 0), 1),
                            HeSo = CAST(ROUND(dbo.fn_HR_HeSoThang(pb.Bac1, pb.Tang, pb.Tang3, ISNULL(NULLIF(Q.BacSo, 0), 1)), 4) AS DECIMAL(18,4)),
                            HeSoChuan = dbo.fn_HR_HeSoThang(pb.Bac1, pb.Tang, pb.Tang3, ISNULL(NULLIF(Q.BacSo, 0), 1)),
                            Lmin = COALESCE(NULLIF(Q.MucLuongCoSo, 0), dbo.fn_HR_MucLuongCoSo_TaiNgay(GD.Tu))   -- [01/12] Lmin ÁP DỤNG của giai đoạn diễn biến (thực tế chi)
                     FROM (SELECT TOP 1 Bac1 = COALESCE(p.Bac1, v2.Bac1, 1), Tang = COALESCE(p.MucTangMoiBac, v2.MucTangMoiBac, 0), Tang3 = p.MucTangTuBac3
                           FROM dbo.HR_DM_THANGBANG_LUONG_VTVL v2
                           OUTER APPLY (SELECT TOP 1 x.Bac1, x.MucTangMoiBac, x.MucTangTuBac3 FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN x WHERE x.VTVLId = v2.Id AND x.IsDeleted = 0 AND x.TuNgay <= GD.Tu ORDER BY x.TuNgay DESC) p
                           WHERE v2.Id = vt.VTVLId) pb) tg
        WHERE Q.Id IS NOT NULL OR ts.LuongCB IS NOT NULL
        ORDER BY NS.STT, GD.Tu
        FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dong,
        (SELECT c.Id, c.TenChucVu, CoThang = CAST(CASE WHEN c.ThangBangLuongVTVLId IS NULL THEN 0 ELSE 1 END AS BIT)
         FROM dbo.DM_CHUCVU c WHERE ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.TenChucVu FOR JSON PATH) AS ChucVu
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

IF OBJECT_ID('dbo.HR_QT_LUONGCB_LS') IS NULL
CREATE TABLE dbo.HR_QT_LUONGCB_LS (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_QT_LUONGCB_LS PRIMARY KEY DEFAULT NEWID(),
    NhanSuId UNIQUEIDENTIFIER NOT NULL, ThamSoId UNIQUEIDENTIFIER NOT NULL, TuNgay DATE NOT NULL,
    GocJson NVARCHAR(MAX) NULL,            -- NULL = dòng tham số thêm mới (phục hồi → ẩn)
    LuongCBGoc DECIMAL(18,2) NULL, LuongCBMoi DECIMAL(18,2) NULL, LyDo NVARCHAR(500) NOT NULL,
    NguoiSua NVARCHAR(100) NULL, NgaySua DATETIME NOT NULL DEFAULT GETDATE(),
    DaPhucHoi BIT NOT NULL DEFAULT 0, NguoiPhucHoi NVARCHAR(100) NULL, NgayPhucHoi DATETIME NULL);
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_QuaTrinhThamNien_LuongCB
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Ns UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER), @Tu DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNgay') AS DATE),
            @LCB DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.LuongCB') AS DECIMAL(18,2)), @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N''),
            @LsId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER), @TsId UNIQUEIDENTIFIER, @Goc NVARCHAR(MAX), @Cu DECIMAL(18,2);
    IF @HD = 'GHI'
    BEGIN
        IF @Ns IS NULL OR @Tu IS NULL OR @LCB IS NULL OR @LCB < 0 THROW 50801, N'Thiếu nhân sự, ngày áp dụng hoặc Lương CB (≥ 0).', 1;
        IF @LyDo IS NULL THROW 50802, N'Ghi lý do (để lưu vết).', 1;
        SELECT TOP (1) @TsId = Id, @Goc = (SELECT t.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Cu = LuongCB
        FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = @Ns AND t.TuNgay = @Tu AND ISNULL(t.IsDeleted, 0) = 0 ORDER BY t.NgayTao DESC;
        BEGIN TRAN;
        IF @TsId IS NOT NULL
            UPDATE dbo.HR_LUONG_THAMSO_NHANSU SET LuongCB = @LCB, NgaySua = GETDATE(), NguoiSua = @Nguoi,
                   GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + N'[Lương CB ' + FORMAT(ISNULL(@Cu, 0), 'N0') + N' → ' + FORMAT(@LCB, 'N0') + N': ' + @LyDo + N']', 500)
            WHERE Id = @TsId;
        ELSE
        BEGIN
            SET @TsId = NEWID();
            SELECT TOP (1) @Cu = t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = @Ns AND ISNULL(t.IsDeleted, 0) = 0 AND t.TuNgay < @Tu ORDER BY t.TuNgay DESC;
            INSERT dbo.HR_LUONG_THAMSO_NHANSU (Id, NhanSuId, TuNgay, LuongCB, MucComTruaNgay, TyLeXangXe, GhiChu, Nguon, NgayTao, NguoiTao, IsDeleted)
            SELECT @TsId, @Ns, @Tu, @LCB, c.MucComTruaNgay, c.TyLeXangXe, LEFT(N'Lương CB từ Quá trình thâm niên: ' + @LyDo, 500), N'qt-thamnien', GETDATE(), @Nguoi, 0
            FROM (SELECT 1 x) d
            OUTER APPLY (SELECT TOP (1) t.MucComTruaNgay, t.TyLeXangXe FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = @Ns AND ISNULL(t.IsDeleted, 0) = 0 AND t.TuNgay < @Tu ORDER BY t.TuNgay DESC) c;
            SET @Goc = NULL;
        END
        INSERT dbo.HR_QT_LUONGCB_LS (NhanSuId, ThamSoId, TuNgay, GocJson, LuongCBGoc, LuongCBMoi, LyDo, NguoiSua) VALUES (@Ns, @TsId, @Tu, @Goc, @Cu, @LCB, @LyDo, @Nguoi);
        COMMIT;
    END
    ELSE IF @HD = 'PHUCHOI'
    BEGIN
        SELECT @TsId = ThamSoId, @Goc = GocJson, @Ns = NhanSuId FROM dbo.HR_QT_LUONGCB_LS WHERE Id = @LsId AND DaPhucHoi = 0;
        IF @TsId IS NULL THROW 50811, N'Không tìm thấy lần sửa (hoặc đã phục hồi).', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_QT_LUONGCB_LS z JOIN dbo.HR_QT_LUONGCB_LS l ON l.Id = @LsId WHERE z.ThamSoId = l.ThamSoId AND z.DaPhucHoi = 0 AND z.NgaySua > l.NgaySua)
            THROW 50812, N'Có lần sửa mới hơn ở mốc này — phục hồi lần mới hơn trước.', 1;
        BEGIN TRAN;
        IF @Goc IS NULL UPDATE dbo.HR_LUONG_THAMSO_NHANSU SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @TsId;
        ELSE UPDATE dbo.HR_LUONG_THAMSO_NHANSU SET LuongCB = TRY_CAST(JSON_VALUE(@Goc, '$.LuongCB') AS DECIMAL(18,2)), GhiChu = JSON_VALUE(@Goc, '$.GhiChu'), NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @TsId;
        UPDATE dbo.HR_QT_LUONGCB_LS SET DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE Id = @LsId;
        COMMIT;
    END
    SELECT (SELECT NhanSuId = @Ns,
        Dong = JSON_QUERY(ISNULL((SELECT l.Id, l.NhanSuId, n.HoTen, TuNgay = CONVERT(VARCHAR(10), l.TuNgay, 23), l.LuongCBGoc, l.LuongCBMoi, Moi = CAST(CASE WHEN l.GocJson IS NULL THEN 1 ELSE 0 END AS BIT),
                                         l.LyDo, l.NguoiSua, NgaySua = CONVERT(VARCHAR(16), l.NgaySua, 120), l.DaPhucHoi, l.NguoiPhucHoi, NgayPhucHoi = CONVERT(VARCHAR(16), l.NgayPhucHoi, 120),
                                         LaMoiNhat = CAST(CASE WHEN l.DaPhucHoi = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_QT_LUONGCB_LS z WHERE z.ThamSoId = l.ThamSoId AND z.DaPhucHoi = 0 AND z.NgaySua > l.NgaySua) THEN 1 ELSE 0 END AS BIT)
                                  FROM dbo.HR_QT_LUONGCB_LS l JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId
                                  WHERE @Ns IS NULL OR l.NhanSuId = @Ns ORDER BY l.NgaySua DESC FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
