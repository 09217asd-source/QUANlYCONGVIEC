/* 01/12/2026 — BẢNG CHUNG «QUÁ TRÌNH THÂM NIÊN» (bố cục sheet ÁP THÂM NIÊN 2026), thay 3 sheet trùng nghĩa:
   «Xếp lương theo thang bậc» · «Quá trình lương & thâm niên» · «ÁP THÂM NIÊN».
   Mỗi nhân viên: các dòng quá trình (HR_QUATRINH_BACLUONG, nạp từ sheet ÁP THÂM NIÊN 2026 — nguồn chức vụ & bậc mới nhất):
     Từ tháng · Đến tháng · Chức vụ/vị trí · Bậc đóng × Lmin (bậc/tổng × hệ số × mức lương cơ sở tại thời điểm) · Mức đóng
     Xét tăng thâm niên: ngày lên Bậc 2..5 · Thâm niên đến kỳ · cơm / % xăng / lương CB (E) đang dùng tại kỳ.
   Lmin = HR_DM_MUCLUONG_COSO có hiệu lực tại «từ tháng» của dòng. Cầu nối /Payroll/TncnApi/qt-thamnien. Chỉ đọc. PROD + DEV. */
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
    NS AS
    (
        SELECT n.Id, n.HoTen, n.MaNhanSu, n.NgayVaoCty, MIN(Q.TuNgay) AS DauTien,
               ROW_NUMBER() OVER (ORDER BY MIN(Q.TuNgay), n.HoTen) AS STT
        FROM dbo.THONGTINNHANSU n JOIN Q ON Q.NhanSuId = n.Id AND Q.rnTrung = 1
        WHERE ISNULL(n.IsDeleted, 0) = 0
        GROUP BY n.Id, n.HoTen, n.MaNhanSu, n.NgayVaoCty
    )
    SELECT (SELECT (
        SELECT
            NS.STT, NhanSuId = NS.Id, NS.HoTen, NS.MaNhanSu,
            DongDau = CAST(CASE WHEN ROW_NUMBER() OVER (PARTITION BY NS.Id ORDER BY Q.TuNgay) = 1 THEN 1 ELSE 0 END AS BIT),
            TuNgay = CONVERT(VARCHAR(10), Q.TuNgay, 23), DenNgay = CONVERT(VARCHAR(10), Q.DenNgay, 23),
            Id = Q.Id, ChucVuId = Q.ChucVuId, ChucVu = cv.TenChucVu,   -- chức vụ = DM_CHUCVU (danh mục hệ thống)
            ChucVuSheet = NULLIF(LTRIM(RTRIM(REPLACE(Q.LyDo, N'Theo sheet ÁP THÂM NIÊN 2026: ', N''))), N''),
            Bac = Q.BacSo, TongBac = Q.TongBac, HeSo = Q.HeSoLuong,
            Lmin = COALESCE(Q.MucLuongCoSo, ml.MucLuongCoSo),
            MucDong = COALESCE(Q.MucLuongApDung, ROUND(Q.HeSoLuong * COALESCE(Q.MucLuongCoSo, ml.MucLuongCoSo), 0)),
            HienHanh = CAST(CASE WHEN Q.TuNgay <= @cuoi AND (Q.DenNgay IS NULL OR Q.DenNgay >= @cuoi) THEN 1 ELSE 0 END AS BIT),
            TuongLai = CAST(CASE WHEN Q.TuNgay > @cuoi THEN 1 ELSE 0 END AS BIT),
            Bac2 = (SELECT CONVERT(VARCHAR(10), MIN(x.TuNgay), 23) FROM Q x WHERE x.NhanSuId = NS.Id AND x.rnTrung = 1 AND x.BacSo = 2),
            Bac3 = (SELECT CONVERT(VARCHAR(10), MIN(x.TuNgay), 23) FROM Q x WHERE x.NhanSuId = NS.Id AND x.rnTrung = 1 AND x.BacSo = 3),
            Bac4 = (SELECT CONVERT(VARCHAR(10), MIN(x.TuNgay), 23) FROM Q x WHERE x.NhanSuId = NS.Id AND x.rnTrung = 1 AND x.BacSo = 4),
            Bac5 = (SELECT CONVERT(VARCHAR(10), MIN(x.TuNgay), 23) FROM Q x WHERE x.NhanSuId = NS.Id AND x.rnTrung = 1 AND x.BacSo = 5),
            XetKeTiep = CONVERT(VARCHAR(10), Q.NgayDuKienTangBac, 23),
            ThamNienThang = COALESCE((SELECT t.ThamNienThang FROM dbo.fn_HR_NhanSu_ThamNienThang(NS.Id, @cuoi) t), DATEDIFF(MONTH, COALESCE(NS.NgayVaoCty, NS.DauTien), DATEADD(DAY, 1, @cuoi))),   -- cộng dồn các đợt làm việc
            ComNgay = ts.MucComTruaNgay, TyLeXang = ts.TyLeXangXe, LuongCB = ts.LuongCB
        FROM NS
        JOIN Q ON Q.NhanSuId = NS.Id AND Q.rnTrung = 1
        LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = Q.ChucVuId
        OUTER APPLY (SELECT TOP 1 m.MucLuongCoSo FROM dbo.HR_DM_MUCLUONG_COSO m WHERE ISNULL(m.IsDeleted, 0) = 0 AND m.TuNgay <= Q.TuNgay AND (m.DenNgay IS NULL OR m.DenNgay >= Q.TuNgay) ORDER BY m.TuNgay DESC) ml
        OUTER APPLY (SELECT TOP 1 t.MucComTruaNgay, t.TyLeXangXe, t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = NS.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.TuNgay <= @cuoi ORDER BY t.TuNgay DESC) ts
        ORDER BY NS.STT, Q.TuNgay
        FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dong,
        (SELECT c.Id, c.TenChucVu, CoThang = CAST(CASE WHEN c.ThangBangLuongVTVLId IS NULL THEN 0 ELSE 1 END AS BIT)
         FROM dbo.DM_CHUCVU c WHERE ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.TenChucVu FOR JSON PATH) AS ChucVu
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* Gắn chức vụ của một dòng quá trình với DM_CHUCVU (chọn trong ô «Chức vụ» của sheet; cầu nối qt-chucvu).
   Cập nhật luôn thang (VTVL) theo chức vụ để công thức lương dò đúng ngạch bậc. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_QuaTrinhThamNien_ChucVu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER), @Cv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.ChucVuId') AS UNIQUEIDENTIFIER);
    IF NOT EXISTS (SELECT 1 FROM dbo.HR_QUATRINH_BACLUONG WHERE Id = @Id AND ISNULL(IsDeleted, 0) = 0) THROW 50011, N'Không tìm thấy dòng quá trình.', 1;
    IF @Cv IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_CHUCVU WHERE Id = @Cv AND ISNULL(IsDeleted, 0) = 0) THROW 50012, N'Chức vụ không có trong danh mục.', 1;
    UPDATE q SET ChucVuId = @Cv, ThangBangLuongVTVLId = COALESCE(c.ThangBangLuongVTVLId, q.ThangBangLuongVTVLId), NgaySua = GETDATE(), NguoiSua = @Nguoi
    FROM dbo.HR_QUATRINH_BACLUONG q LEFT JOIN dbo.DM_CHUCVU c ON c.Id = @Cv WHERE q.Id = @Id;
    SELECT (SELECT Ok = CAST(1 AS BIT), Id = @Id, ChucVuId = @Cv FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* NHẬP DỮ LIỆU SHEET «ÁP THÂM NIÊN 2026» (nút «Nhập Excel» trên bảng Quá trình thâm niên của Sổ lương; cầu nối qt-nhap).
   FE đọc tệp .xlsx (cột A STT · B Họ tên · C Từ tháng · D Đến tháng · E Chức vụ · F «bậc/tổng x hệ số x Lmin» · G Mức đóng · H..K Bậc 2..5 · L ghi chú)
   và gửi {Ghi:0|1, Dong:[{Ten, QT:[{Tu,Den,ChucVu,Bac,TongBac,HeSo,Lmin,MucDong}], TangBac:[{Bac,Ngay}]}]}.
   Mỗi người khớp đúng 1 hồ sơ (họ tên không dấu): ẩn quá trình cũ (IsDeleted=1, giữ lại) → ghi quá trình theo sheet:
     đến ngày = từ ngày dòng sau − 1; Lmin thiếu → HR_DM_MUCLUONG_COSO tại từ ngày; hệ số thiếu → mức đóng ÷ Lmin, không có thì kế thừa dòng trước;
     bậc / tổng bậc / chức vụ thiếu → kế thừa; ngày dự kiến tăng bậc = mốc «Bậc n» kế tiếp trong sheet.
   Ghi=0: chạy thử, trả báo cáo, không ghi. Sao lưu lần đầu _bk_quatrinh_apthamnien_20261201. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_QuaTrinhThamNien_Nhap
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Ghi BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Ghi') AS BIT), 0);
    DECLARE @P TABLE (i INT PRIMARY KEY, Ten NVARCHAR(200), NhanSuId UNIQUEIDENTIFIER NULL, SoHoSo INT, QT NVARCHAR(MAX), TB NVARCHAR(MAX));
    INSERT @P (i, Ten, QT, TB, SoHoSo)
    SELECT CAST(p.[key] AS INT), LTRIM(RTRIM(JSON_VALUE(p.value, '$.Ten'))), JSON_QUERY(p.value, '$.QT'), JSON_QUERY(p.value, '$.TangBac'), 0
    FROM OPENJSON(@ThamSo, '$.Dong') p;
    UPDATE p SET SoHoSo = x.n, NhanSuId = CASE WHEN x.n = 1 THEN x.Id END
    FROM @P p CROSS APPLY (SELECT COUNT(*) n, MAX(CAST(n.Id AS CHAR(36))) Id FROM dbo.THONGTINNHANSU n
                           WHERE ISNULL(n.IsDeleted, 0) = 0 AND LTRIM(RTRIM(n.HoTen)) COLLATE Latin1_General_CI_AI = p.Ten COLLATE Latin1_General_CI_AI) x;
    DECLARE @CV TABLE (Ten NVARCHAR(200), Alias NVARCHAR(200));   -- tên chức vụ trong sheet ↔ danh mục
    INSERT @CV VALUES (N'TP. HCTH', N'Trưởng phòng HCTH'), (N'Phụ trách triển khai', N'Leader'), (N'Nhân viên hành chính', N'Nhân viên HC'),
                      (N'TP. Kỹ thuật', N'Trưởng phòng kỹ thuật'), (N'PTGĐ. Kỹ thuật', N'Phó Tổng Giám đốc');
    CREATE TABLE #R (i INT, n INT, Tu DATE, Den DATE, HeSo DECIMAL(10,4), Lmin DECIMAL(18,2), Bac INT, TongBac INT, ChucVuTen NVARCHAR(200), ChucVuId UNIQUEIDENTIFIER, VTVLId UNIQUEIDENTIFIER, KeTiep DATE, MucDong DECIMAL(18,2));
    INSERT #R (i, n, Tu, Den, HeSo, Lmin, Bac, TongBac, ChucVuTen, MucDong)
    SELECT p.i, ROW_NUMBER() OVER (PARTITION BY p.i ORDER BY TRY_CAST(JSON_VALUE(q.value, '$.Tu') AS DATE)),
           TRY_CAST(JSON_VALUE(q.value, '$.Tu') AS DATE), TRY_CAST(JSON_VALUE(q.value, '$.Den') AS DATE),
           TRY_CAST(JSON_VALUE(q.value, '$.HeSo') AS DECIMAL(10,4)), TRY_CAST(JSON_VALUE(q.value, '$.Lmin') AS DECIMAL(18,2)),
           TRY_CAST(JSON_VALUE(q.value, '$.Bac') AS INT), TRY_CAST(JSON_VALUE(q.value, '$.TongBac') AS INT),
           NULLIF(LTRIM(RTRIM(JSON_VALUE(q.value, '$.ChucVu'))), N''), TRY_CAST(JSON_VALUE(q.value, '$.MucDong') AS DECIMAL(18,2))
    FROM @P p CROSS APPLY OPENJSON(p.QT) q WHERE p.NhanSuId IS NOT NULL AND TRY_CAST(JSON_VALUE(q.value, '$.Tu') AS DATE) IS NOT NULL;
    -- đến ngày = dòng sau − 1
    UPDATE r SET Den = DATEADD(DAY, -1, s.Tu) FROM #R r JOIN #R s ON s.i = r.i AND s.n = r.n + 1;
    UPDATE #R SET Den = NULL WHERE Den < Tu;
    UPDATE r SET Lmin = (SELECT TOP 1 m.MucLuongCoSo FROM dbo.HR_DM_MUCLUONG_COSO m WHERE ISNULL(m.IsDeleted, 0) = 0 AND m.TuNgay <= r.Tu AND (m.DenNgay IS NULL OR m.DenNgay >= r.Tu) ORDER BY m.TuNgay DESC)
    FROM #R r WHERE r.Lmin IS NULL;
    UPDATE #R SET HeSo = ROUND(MucDong / Lmin, 4) WHERE HeSo IS NULL AND MucDong > 0 AND Lmin > 0;
    -- kế thừa hệ số / bậc / tổng bậc / chức vụ từ dòng trước (theo thứ tự)
    DECLARE @k INT = 1, @max INT = (SELECT MAX(n) FROM #R);
    WHILE @k <= ISNULL(@max, 0)
    BEGIN
        UPDATE r SET HeSo = COALESCE(r.HeSo, t.HeSo), Bac = COALESCE(r.Bac, t.Bac), TongBac = COALESCE(r.TongBac, t.TongBac), ChucVuTen = COALESCE(r.ChucVuTen, t.ChucVuTen)
        FROM #R r JOIN #R t ON t.i = r.i AND t.n = r.n - 1 WHERE r.n = @k;
        SET @k += 1;
    END
    UPDATE #R SET TongBac = 9 WHERE TongBac IS NULL;
    UPDATE r SET ChucVuId = cv.Id, VTVLId = cv.ThangBangLuongVTVLId
    FROM #R r OUTER APPLY (
        SELECT TOP 1 c.Id, c.ThangBangLuongVTVLId FROM dbo.DM_CHUCVU c
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND r.ChucVuTen IS NOT NULL
          AND (c.TenChucVu COLLATE Latin1_General_CI_AI = COALESCE((SELECT a.Alias FROM @CV a WHERE a.Ten COLLATE Latin1_General_CI_AI = r.ChucVuTen COLLATE Latin1_General_CI_AI), r.ChucVuTen) COLLATE Latin1_General_CI_AI
               OR r.ChucVuTen COLLATE Latin1_General_CI_AI LIKE N'%' + c.TenChucVu + N'%' COLLATE Latin1_General_CI_AI)
        ORDER BY CASE WHEN c.TenChucVu COLLATE Latin1_General_CI_AI = COALESCE((SELECT a.Alias FROM @CV a WHERE a.Ten COLLATE Latin1_General_CI_AI = r.ChucVuTen COLLATE Latin1_General_CI_AI), r.ChucVuTen) COLLATE Latin1_General_CI_AI THEN 0 ELSE 1 END, LEN(c.TenChucVu) DESC) cv;
    UPDATE r SET KeTiep = (SELECT MIN(TRY_CAST(JSON_VALUE(t.value, '$.Ngay') AS DATE)) FROM @P p CROSS APPLY OPENJSON(p.TB) t WHERE p.i = r.i AND TRY_CAST(JSON_VALUE(t.value, '$.Ngay') AS DATE) > r.Tu)
    FROM #R r;

    IF @Ghi = 1
    BEGIN
        IF OBJECT_ID('dbo._bk_quatrinh_apthamnien_20261201') IS NULL SELECT * INTO dbo._bk_quatrinh_apthamnien_20261201 FROM dbo.HR_QUATRINH_BACLUONG;
        BEGIN TRAN;
        UPDATE q SET IsDeleted = 1, NguoiSua = ISNULL(@Nguoi, N'apthamnien-2026'), NgaySua = GETDATE()
        FROM dbo.HR_QUATRINH_BACLUONG q JOIN @P p ON p.NhanSuId = q.NhanSuId
        WHERE ISNULL(q.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM #R r WHERE r.i = p.i);
        INSERT dbo.HR_QUATRINH_BACLUONG (Id, NhanSuId, TuNgay, DenNgay, BacLuong, HeSoLuong, MucLuongCoSo, MucLuongApDung, LoaiDieuChinh, LyDo, NgayTao, NguoiTao, IsActived, IsDeleted,
                                         BacLuongText, BacSo, TongBac, ThangBangLuongVTVLId, NgayDuKienTangBac, ChucVuId, TrangThai)
        SELECT NEWID(), p.NhanSuId, r.Tu, r.Den, r.Bac, r.HeSo, r.Lmin, ROUND(r.HeSo * r.Lmin, 0), 1,
               LEFT(N'Theo sheet ÁP THÂM NIÊN 2026: ' + ISNULL(r.ChucVuTen, N''), 450), GETDATE(), ISNULL(@Nguoi, N'apthamnien-2026'), 1, 0,
               CASE WHEN r.Bac IS NOT NULL THEN CONCAT(r.Bac, '/', r.TongBac) END, r.Bac, r.TongBac, r.VTVLId, r.KeTiep, r.ChucVuId, 1
        FROM #R r JOIN @P p ON p.i = r.i;
        COMMIT;
    END
    SELECT (SELECT Ghi = @Ghi,
        SoNguoi = (SELECT COUNT(*) FROM @P), SoKhop = (SELECT COUNT(DISTINCT i) FROM #R), SoDong = (SELECT COUNT(*) FROM #R),
        Nguoi = JSON_QUERY((SELECT p.Ten, p.SoHoSo,
                    TrangThai = CASE WHEN p.SoHoSo = 0 THEN N'Không có hồ sơ' WHEN p.SoHoSo > 1 THEN N'Trùng họ tên — chưa nạp' WHEN NOT EXISTS (SELECT 1 FROM #R r WHERE r.i = p.i) THEN N'Không có dòng quá trình' ELSE N'OK' END,
                    SoDong = (SELECT COUNT(*) FROM #R r WHERE r.i = p.i),
                    SoDongCu = (SELECT COUNT(*) FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = p.NhanSuId AND ISNULL(q.IsDeleted, 0) = 0),
                    MoiNhat = (SELECT TOP 1 CONCAT(CONVERT(VARCHAR(10), r.Tu, 103), N' · ', r.ChucVuTen, N' · bậc ', r.Bac, '/', r.TongBac, N' × ', r.HeSo, N' × ', FORMAT(r.Lmin, 'N0', 'vi-VN'),
                                   CASE WHEN r.ChucVuId IS NULL THEN N' · chức vụ chưa khớp danh mục' ELSE N'' END) FROM #R r WHERE r.i = p.i ORDER BY r.n DESC)
                FROM @P p ORDER BY p.i FOR JSON PATH, INCLUDE_NULL_VALUES))
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
