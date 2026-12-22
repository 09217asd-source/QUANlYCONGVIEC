/* =====================================================================================================================
   12/12/2026 — ĐỢT 6 «MỨC ĐỘ CHI TIẾT KHAI GIỜ THEO PHÒNG» (rà soát công việc theo bộ chuẩn + đối chiếu chấm công)
   Báo cáo: DOCUMENTS/DuAn/RaSoat_CongViec_BoChuan_ChamCong_12-12.md mục 5.5 + lộ trình Đợt 6.
   Đã chạy: DEV ✓ 12/12/2026 · PROD ✓ 12/12/2026 (chủ dự án «Chạy PROD»)

   CHỈ ĐỌC. Thẻ ở Bàn làm việc cho trưởng phòng / CEO: theo PHÒNG BAN, KHÔNG xếp hạng cá nhân, không trả tên người.
     • % giờ ở dòng ≤ 8 giờ (dòng gọn, dễ đối chiếu chấm công) · % việc có mã chuẩn (thư viện công việc) · số việc còn cần chọn mã
     • gợi ý xem lại còn mở / mục lớn còn mở (CV_NGOAILE, Đợt 3) · so với tháng trước
   Phạm vi = như Bảng giờ công tuần / sp_CV_NgoaiLe: toàn công ty (ceo, Duyệt-Xoá Quản lý chấm công, Xem Lương) hoặc người mình quản lý trực tiếp
   (NguoiQuanLyId tới 6 cấp) + chính mình. Không quản lý ai → báo lỗi 52720 (FE ẩn thẻ).
   Gọi qua sp_CV_NgoaiLe lệnh «nl-thephong» (BE đã định tuyến mọi lệnh nl-* sang sp_CV_NgoaiLe) — khối này sửa sp_CV_NgoaiLe chỉ thêm 1 nhánh chuyển tiếp.
   Phục hồi: DROP PROCEDURE dbo.sp_CV_KhaiGio_ThePhong; chạy lại khối sp_CV_NgoaiLe trong DOCUMENTS/DuAn/ngoaile_giocong_dot3_12-12.sql.
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_CV_KhaiGio_ThePhong
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}');
    IF ISJSON(@j) <> 1 SET @j = N'{}';
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @TkMe IS NULL THROW 52702, N'Cần đăng nhập tài khoản.', 1;

    DECLARE @ToanCty BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                     OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @Pv TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    IF @ToanCty = 1
        INSERT @Pv SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0;
    ELSE
    BEGIN
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Pv SELECT DISTINCT Id FROM cap OPTION (MAXRECURSION 10);
        IF NOT EXISTS (SELECT 1 FROM @Pv) THROW 52720, N'Thẻ này dành cho người quản lý trực tiếp / ban giám đốc.', 1;
        IF NOT EXISTS (SELECT 1 FROM @Pv WHERE Id = @TkMe) INSERT @Pv VALUES (@TkMe);
    END

    /* tháng: mặc định tháng trước (tháng đã đủ dữ liệu) */
    DECLARE @Thang CHAR(7) = NULLIF(JSON_VALUE(@j, '$.Thang'), '');
    DECLARE @d1 DATE = TRY_CONVERT(DATE, @Thang + '-01');
    IF @d1 IS NULL SET @d1 = DATEADD(MONTH, -1, DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1));
    DECLARE @d0 DATE = DATEADD(MONTH, -1, @d1), @d2 DATE = DATEADD(MONTH, 1, @d1);
    SET @Thang = CONVERT(CHAR(7), @d1, 126);
    DECLARE @ThangTruoc CHAR(7) = CONVERT(CHAR(7), @d0, 126);
    DECLARE @GioGop DECIMAL(9, 2) = ISNULL(TRY_CONVERT(DECIMAL(9, 2), JSON_VALUE((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CV_DOISOAT_GIOCONG'), '$.GioDongGop')), 8);

    /* dòng giờ việc cấp lá của người trong phạm vi, 2 tháng */
    CREATE TABLE #d (Thang CHAR(7), PbId UNIQUEIDENTIFIER, TkId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, Gio DECIMAL(9, 2));
    INSERT #d
    SELECT CONVERT(CHAR(7), ct.NgayHoanThanh, 126), t.PhongBanId, c.NguoiThucHienId, ct.CongViecId, CAST(ct.SoGioCong AS DECIMAL(9, 2))
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = ct.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
    JOIN @Pv p ON p.Id = c.NguoiThucHienId
    JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiThucHienId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ct.NgayHoanThanh >= @d0 AND ct.NgayHoanThanh < @d2
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = c.Id AND ISNULL(x.IsDeleted, 0) = 0);

    /* việc (theo tháng) có mã chuẩn: có nhãn thư viện, không phải GOM-00 / NGHI-00 / KHAC-00 và không còn «cần chọn» (C2) */
    CREATE TABLE #v (Thang CHAR(7), PbId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, CoMa BIT, CanChon BIT);
    INSERT #v
    SELECT v.Thang, v.PbId, v.CongViecId,
           CASE WHEN m.Ma IS NOT NULL AND m.Ma NOT IN ('GOM-00', 'NGHI-00', 'KHAC-00') AND ISNULL(m.PhanLoai, '') <> 'C2' THEN 1 ELSE 0 END,
           CASE WHEN m.Ma IS NULL OR m.Ma = 'KHAC-00' OR m.PhanLoai = 'C2' THEN 1 ELSE 0 END
    FROM (SELECT DISTINCT Thang, PbId, CongViecId FROM #d) v
    OUTER APPLY (SELECT TOP 1 mm.Ma, mm.PhanLoai FROM dbo.DUAN_CONGVIEC_MAUMA mm WHERE mm.CongViecId = v.CongViecId) m;

    CREATE TABLE #k (Thang CHAR(7), PbId UNIQUEIDENTIFIER, SoNguoi INT, TongGio DECIMAL(12, 2), GioDongNho DECIMAL(12, 2), SoDong INT, SoDongLon INT,
                     SoViec INT, SoViecCoMa INT, SoViecCanChon INT);
    INSERT #k
    SELECT d.Thang, d.PbId, COUNT(DISTINCT d.TkId), SUM(d.Gio), SUM(CASE WHEN d.Gio <= @GioGop THEN d.Gio ELSE 0 END), COUNT(*), SUM(CASE WHEN d.Gio > @GioGop THEN 1 ELSE 0 END),
           (SELECT COUNT(*) FROM #v v WHERE v.Thang = d.Thang AND ((v.PbId = d.PbId) OR (v.PbId IS NULL AND d.PbId IS NULL))),
           (SELECT SUM(CAST(v.CoMa AS INT)) FROM #v v WHERE v.Thang = d.Thang AND ((v.PbId = d.PbId) OR (v.PbId IS NULL AND d.PbId IS NULL))),
           (SELECT SUM(CAST(v.CanChon AS INT)) FROM #v v WHERE v.Thang = d.Thang AND ((v.PbId = d.PbId) OR (v.PbId IS NULL AND d.PbId IS NULL)))
    FROM #d d GROUP BY d.Thang, d.PbId;

    /* gợi ý (Đợt 3) của tháng đang xem, theo phòng người làm */
    CREATE TABLE #n (PbId UNIQUEIDENTIFIER, GoiYMo INT, LonMo INT, DaXl INT);
    IF OBJECT_ID('dbo.CV_NGOAILE') IS NOT NULL
        INSERT #n
        SELECT t.PhongBanId, SUM(CASE WHEN n.TrangThai = 'MO' AND n.Muc = 'GOIY' THEN 1 ELSE 0 END),
               SUM(CASE WHEN n.TrangThai IN ('MO', 'GIAITRINH') AND n.Muc = 'LON' THEN 1 ELSE 0 END),
               SUM(CASE WHEN n.TrangThai IN ('BOQUA', 'GIAITRINH', 'CHAPNHAN', 'DIEUCHINH') THEN 1 ELSE 0 END)
        FROM dbo.CV_NGOAILE n JOIN @Pv p ON p.Id = n.TkId JOIN dbo.TAIKHOAN t ON t.Id = n.TkId
        WHERE n.Thang = @Thang GROUP BY t.PhongBanId;

    SELECT (
        SELECT @Thang AS Thang, @ThangTruoc AS ThangTruoc, @ToanCty AS ToanCty, @GioGop AS GioGop,
               dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@d1), MONTH(@d1)) AS DaChiLuong,
               JSON_QUERY((SELECT
                   SUM(SoNguoi) AS SoNguoi, SUM(TongGio) AS TongGio,
                   CAST(100.0 * SUM(GioDongNho) / NULLIF(SUM(TongGio), 0) AS DECIMAL(5, 1)) AS PtGioDongNho,
                   CAST(100.0 * SUM(SoViecCoMa) / NULLIF(SUM(SoViec), 0) AS DECIMAL(5, 1)) AS PtViecCoMa,
                   SUM(SoViecCanChon) AS SoViecCanChon, SUM(SoDongLon) AS SoDongLon,
                   (SELECT SUM(GoiYMo) FROM #n) AS GoiYMo, (SELECT SUM(LonMo) FROM #n) AS LonMo,
                   (SELECT CAST(100.0 * SUM(GioDongNho) / NULLIF(SUM(TongGio), 0) AS DECIMAL(5, 1)) FROM #k WHERE Thang = @ThangTruoc) AS PtGioDongNhoTruoc,
                   (SELECT CAST(100.0 * SUM(SoViecCoMa) / NULLIF(SUM(SoViec), 0) AS DECIMAL(5, 1)) FROM #k WHERE Thang = @ThangTruoc) AS PtViecCoMaTruoc
                   FROM #k WHERE Thang = @Thang FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tong,
               JSON_QUERY(ISNULL((
                   SELECT ISNULL(pb.TenGoi, N'(chưa gán phòng ban)') AS PhongBan, k.SoNguoi, k.TongGio, k.SoDong, k.SoDongLon,
                          CAST(100.0 * k.GioDongNho / NULLIF(k.TongGio, 0) AS DECIMAL(5, 1)) AS PtGioDongNho,
                          k.SoViec, CAST(100.0 * k.SoViecCoMa / NULLIF(k.SoViec, 0) AS DECIMAL(5, 1)) AS PtViecCoMa, k.SoViecCanChon,
                          ISNULL(n.GoiYMo, 0) AS GoiYMo, ISNULL(n.LonMo, 0) AS LonMo, ISNULL(n.DaXl, 0) AS DaXl,
                          CAST(100.0 * kt.GioDongNho / NULLIF(kt.TongGio, 0) AS DECIMAL(5, 1)) AS PtGioDongNhoTruoc,
                          CAST(100.0 * kt.SoViecCoMa / NULLIF(kt.SoViec, 0) AS DECIMAL(5, 1)) AS PtViecCoMaTruoc
                   FROM #k k
                   LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = k.PbId
                   LEFT JOIN #n n ON (n.PbId = k.PbId) OR (n.PbId IS NULL AND k.PbId IS NULL)
                   LEFT JOIN #k kt ON kt.Thang = @ThangTruoc AND ((kt.PbId = k.PbId) OR (kt.PbId IS NULL AND k.PbId IS NULL))
                   WHERE k.Thang = @Thang
                   ORDER BY pb.TenGoi    -- theo tên phòng, KHÔNG xếp hạng
                   FOR JSON PATH), N'[]')) AS Phong
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* sp_CV_NgoaiLe: giữ nguyên bản Đợt 3, chỉ thêm nhánh «nl-thephong» chuyển sang sp_CV_KhaiGio_ThePhong */
CREATE OR ALTER PROCEDURE dbo.sp_CV_NgoaiLe
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}');
    IF ISJSON(@j) <> 1 SET @j = N'{}';
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @iLenh = 'nl-thephong'   -- 12/12 Đợt 6: thẻ mức độ chi tiết khai giờ theo phòng (DOCUMENTS/DuAn/khaigio_thephong_dot6_12-12.sql)
    BEGIN
        EXEC dbo.sp_CV_KhaiGio_ThePhong @iJson = @iJson, @iNguoi = @iNguoi;
        RETURN;
    END
    IF @iLenh NOT IN ('nl-toi', 'nl-phong', 'nl-xl', 'nl-phuchoi', 'nl-quet') THROW 52701, N'Lệnh gợi ý giờ công không hợp lệ.', 1;
    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @TkMe IS NULL THROW 52702, N'Cần đăng nhập tài khoản.', 1;

    /* phạm vi — như Bảng giờ công tuần (quyền sẵn có, không tạo quyền mới) */
    DECLARE @ToanCty BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                     OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @Pv TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    IF @ToanCty = 1
        INSERT @Pv SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND Id <> @TkMe;
    ELSE
    BEGIN
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Pv SELECT DISTINCT Id FROM cap WHERE Id <> @TkMe OPTION (MAXRECURSION 10);
    END
    DECLARE @CoPhong BIT = CASE WHEN EXISTS (SELECT 1 FROM @Pv) THEN 1 ELSE 0 END;

    IF @iLenh = 'nl-quet'
    BEGIN
        IF @ToanCty = 0 THROW 52703, N'Chỉ người xem toàn công ty mới quét lại được.', 1;
        DECLARE @qt DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @qd DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay'));
        IF @qt IS NULL SET @qt = DATEADD(DAY, -40, CAST(GETDATE() AS DATE));
        DECLARE @so INT;
        EXEC dbo.sp_CV_NgoaiLe_Quet @iTu = @qt, @iDen = @qd, @oSo = @so OUTPUT;
        SELECT (SELECT @so AS SoPhatHien FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    DECLARE @Thang CHAR(7) = NULLIF(JSON_VALUE(@j, '$.Thang'), ''), @TT VARCHAR(10) = ISNULL(NULLIF(JSON_VALUE(@j, '$.TrangThai'), ''), 'CAN');
    DECLARE @TkLoc UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TkId'));

    IF @iLenh IN ('nl-toi', 'nl-phong')
    BEGIN
        IF @iLenh = 'nl-phong' AND @CoPhong = 0 THROW 52704, N'Bạn chưa quản lý ai — mục này dành cho người quản lý trực tiếp.', 1;
        DECLARE @R TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @R
        SELECT n.Id FROM dbo.CV_NGOAILE n
        WHERE (   (@iLenh = 'nl-toi' AND n.TkId = @TkMe)
               OR (@iLenh = 'nl-phong' AND n.Muc = 'LON' AND n.TkId IN (SELECT Id FROM @Pv) AND (@TkLoc IS NULL OR n.TkId = @TkLoc)))
          AND (@Thang IS NULL OR n.Thang = @Thang)
          AND (   (@TT = 'CAN' AND (n.TrangThai = 'MO' OR (@iLenh = 'nl-phong' AND n.TrangThai = 'GIAITRINH')))
               OR (@TT = 'DAXL' AND n.TrangThai IN ('BOQUA', 'GIAITRINH', 'CHAPNHAN', 'DIEUCHINH'))
               OR (@TT = 'HET' AND n.TrangThai = 'HET')
               OR @TT = 'TATCA');
        SELECT (
            SELECT @iLenh AS Lenh, @CoPhong AS CoPhong, @ToanCty AS ToanCty,
                   JSON_QUERY((SELECT
                       (SELECT COUNT(*) FROM dbo.CV_NGOAILE WHERE TkId = @TkMe AND TrangThai = 'MO') AS ToiCan,
                       (SELECT COUNT(*) FROM dbo.CV_NGOAILE WHERE TkId = @TkMe AND TrangThai = 'MO' AND Muc = 'LON') AS ToiLon,
                       (SELECT COUNT(*) FROM dbo.CV_NGOAILE WHERE TkId = @TkMe AND TrangThai IN ('BOQUA', 'GIAITRINH', 'CHAPNHAN', 'DIEUCHINH')) AS ToiDaXl,
                       (SELECT COUNT(*) FROM dbo.CV_NGOAILE WHERE TkId = @TkMe AND TrangThai = 'HET') AS ToiHet,
                       CASE WHEN @CoPhong = 1 THEN (SELECT COUNT(*) FROM dbo.CV_NGOAILE WHERE Muc = 'LON' AND TrangThai IN ('MO', 'GIAITRINH') AND TkId IN (SELECT Id FROM @Pv)) END AS PhongCan,
                       CASE WHEN @CoPhong = 1 THEN (SELECT COUNT(DISTINCT TkId) FROM dbo.CV_NGOAILE WHERE Muc = 'LON' AND TrangThai IN ('MO', 'GIAITRINH') AND TkId IN (SELECT Id FROM @Pv)) END AS PhongNguoi
                       FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Dem,
                   JSON_QUERY(ISNULL((
                       SELECT TOP 500 CAST(n.Id AS VARCHAR(36)) AS Id, n.Loai, n.Muc, n.Thang, CONVERT(VARCHAR(10), n.Ngay, 23) AS Ngay, n.SoLieu, n.MoTa,
                              n.TrangThai, n.GhiChu, n.GioDieuChinh, n.NguoiXuLy, CONVERT(VARCHAR(16), n.NgayXuLy, 120) AS NgayXuLy, CAST(n.Lo AS VARCHAR(36)) AS Lo,
                              CAST(n.CongViecId AS VARCHAR(36)) AS CongViecId, c.TenCongViec, CAST(n.TkId AS VARCHAR(36)) AS TkId, t.UserName,
                              LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))) AS HoTen, pb.TenGoi AS PhongBan,
                              dbo.fn_HR_LUONG_KhoaChiTra(CAST(LEFT(n.Thang, 4) AS INT), CAST(RIGHT(n.Thang, 2) AS INT)) AS DaChiLuong,
                              CASE WHEN n.NguoiXuLy = @u THEN 1 ELSE 0 END AS CuaToiXl
                       FROM @R r JOIN dbo.CV_NGOAILE n ON n.Id = r.Id
                       JOIN dbo.TAIKHOAN t ON t.Id = n.TkId
                       LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
                       LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = n.CongViecId
                       ORDER BY CASE n.Muc WHEN 'LON' THEN 0 ELSE 1 END, n.Thang DESC, n.Ngay DESC, n.Loai
                       FOR JSON PATH), N'[]')) AS Dong,
                   (SELECT COUNT(*) FROM @R) AS Tong
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'nl-xl'
    BEGIN
        DECLARE @HD VARCHAR(12) = UPPER(ISNULL(JSON_VALUE(@j, '$.HanhDong'), '')),
                @GC NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.GhiChu'), N''))), N''),
                @Gio DECIMAL(9, 2) = TRY_CONVERT(DECIMAL(9, 2), JSON_VALUE(@j, '$.Gio'));
        IF @HD NOT IN ('BOQUA', 'GIAITRINH', 'CHAPNHAN', 'DIEUCHINH', 'MOLAI') THROW 52705, N'Thao tác không hợp lệ.', 1;
        DECLARE @Ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @Ds SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.DanhSach') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM @Ds) THROW 52706, N'Chưa chọn dòng nào.', 1;
        IF (SELECT COUNT(*) FROM @Ds) > 500 THROW 52707, N'Tối đa 500 dòng mỗi lần.', 1;
        IF EXISTS (SELECT 1 FROM @Ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.CV_NGOAILE n WHERE n.Id = d.Id)) THROW 52708, N'Có dòng không còn tồn tại — tải lại danh sách.', 1;
        IF @HD = 'GIAITRINH' AND @GC IS NULL THROW 52709, N'Ghi vài chữ giải thích (ví dụ: làm ở nhà khách hàng, quên chấm công…).', 1;
        IF @HD = 'DIEUCHINH' AND (@Gio IS NULL OR @Gio < 0 OR @GC IS NULL) THROW 52710, N'Điều chỉnh cần số giờ nên tính và lý do.', 1;
        IF @HD IN ('BOQUA', 'GIAITRINH')
           AND EXISTS (SELECT 1 FROM @Ds d JOIN dbo.CV_NGOAILE n ON n.Id = d.Id WHERE n.TkId <> @TkMe)
            THROW 52711, N'Chỉ người làm mới bấm «Không cần» / ghi giải thích cho gợi ý của mình.', 1;
        IF @HD = 'BOQUA' AND EXISTS (SELECT 1 FROM @Ds d JOIN dbo.CV_NGOAILE n ON n.Id = d.Id WHERE n.Muc = 'LON')
            THROW 52712, N'Mục cần trưởng phòng xem không bỏ qua được — hãy sửa giờ trong công việc hoặc ghi giải thích.', 1;
        IF @HD IN ('CHAPNHAN', 'DIEUCHINH')
           AND EXISTS (SELECT 1 FROM @Ds d JOIN dbo.CV_NGOAILE n ON n.Id = d.Id WHERE n.Muc <> 'LON' OR n.TkId = @TkMe OR n.TkId NOT IN (SELECT Id FROM @Pv))
            THROW 52713, N'Chỉ người quản lý trực tiếp mới xác nhận mục cần trưởng phòng xem của người khác (không tự xác nhận cho mình).', 1;
        IF @HD = 'MOLAI'
           AND EXISTS (SELECT 1 FROM @Ds d JOIN dbo.CV_NGOAILE n ON n.Id = d.Id
                       WHERE NOT (   (n.TkId = @TkMe AND n.TrangThai IN ('BOQUA', 'GIAITRINH'))
                                  OR (n.TkId IN (SELECT Id FROM @Pv) AND n.TrangThai IN ('CHAPNHAN', 'DIEUCHINH'))))
            THROW 52714, N'Chỉ mở lại được mục do bạn (hoặc người bạn quản lý) đã xử lý.', 1;
        DECLARE @Lo UNIQUEIDENTIFIER = NEWID(), @bg DATETIME = GETDATE();
        BEGIN TRAN;
        INSERT dbo.CV_NGOAILE_LS (NgoaiLeId, Lo, HanhDong, TrangThaiCu, TrangThaiMoi, GhiChuCu, GhiChuMoi, GioCu, GioMoi, NguoiXuLyCu, NgayXuLyCu, LoCu, Nguoi, Ngay)
        SELECT n.Id, @Lo, @HD, n.TrangThai,
               CASE @HD WHEN 'MOLAI' THEN CASE WHEN n.TrangThai IN ('CHAPNHAN', 'DIEUCHINH') AND n.GhiChu IS NOT NULL AND n.TkId <> @TkMe THEN 'GIAITRINH' ELSE 'MO' END ELSE @HD END,
               n.GhiChu, CASE WHEN @HD = 'MOLAI' OR @HD = 'BOQUA' THEN n.GhiChu ELSE ISNULL(@GC, n.GhiChu) END,
               n.GioDieuChinh, CASE WHEN @HD = 'DIEUCHINH' THEN @Gio WHEN @HD = 'MOLAI' THEN NULL ELSE n.GioDieuChinh END,
               n.NguoiXuLy, n.NgayXuLy, n.Lo, @u, @bg
        FROM @Ds d JOIN dbo.CV_NGOAILE n ON n.Id = d.Id;
        UPDATE n SET TrangThai = l.TrangThaiMoi, GhiChu = l.GhiChuMoi, GioDieuChinh = l.GioMoi,
                     NguoiXuLy = CASE WHEN @HD = 'MOLAI' THEN NULL ELSE @u END, NgayXuLy = CASE WHEN @HD = 'MOLAI' THEN NULL ELSE @bg END,
                     Lo = @Lo, NgayCapNhat = @bg
        FROM dbo.CV_NGOAILE n JOIN dbo.CV_NGOAILE_LS l ON l.NgoaiLeId = n.Id AND l.Lo = @Lo;
        DECLARE @soXl INT = @@ROWCOUNT;
        COMMIT;
        SELECT (SELECT @soXl AS SoDong, CAST(@Lo AS VARCHAR(36)) AS Lo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* nl-phuchoi: đưa các dòng của một lần xử lý về như trước — chỉ dòng chưa bị xử lý tiếp sau lần đó */
    DECLARE @LoPh UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Lo'));
    IF @LoPh IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.CV_NGOAILE_LS WHERE Lo = @LoPh) THROW 52715, N'Không tìm thấy lần xử lý.', 1;
    IF @ToanCty = 0 AND EXISTS (SELECT 1 FROM dbo.CV_NGOAILE_LS WHERE Lo = @LoPh AND Nguoi <> @u) THROW 52714, N'Chỉ người đã xử lý mới phục hồi được lần này.', 1;
    DECLARE @bg2 DATETIME = GETDATE(), @LoMoi UNIQUEIDENTIFIER = NEWID();
    BEGIN TRAN;
    INSERT dbo.CV_NGOAILE_LS (NgoaiLeId, Lo, HanhDong, TrangThaiCu, TrangThaiMoi, GhiChuCu, GhiChuMoi, GioCu, GioMoi, NguoiXuLyCu, NgayXuLyCu, LoCu, Nguoi, Ngay)
    SELECT n.Id, @LoMoi, 'PHUCHOI', n.TrangThai, l.TrangThaiCu, n.GhiChu, l.GhiChuCu, n.GioDieuChinh, l.GioCu, n.NguoiXuLy, n.NgayXuLy, n.Lo, @u, @bg2
    FROM dbo.CV_NGOAILE_LS l JOIN dbo.CV_NGOAILE n ON n.Id = l.NgoaiLeId AND n.Lo = @LoPh
    WHERE l.Lo = @LoPh AND l.DaPhucHoi = 0;
    UPDATE n SET TrangThai = l.TrangThaiCu, GhiChu = l.GhiChuCu, GioDieuChinh = l.GioCu, NguoiXuLy = l.NguoiXuLyCu, NgayXuLy = l.NgayXuLyCu,
                 Lo = l.LoCu, NgayCapNhat = @bg2
    FROM dbo.CV_NGOAILE n JOIN dbo.CV_NGOAILE_LS l ON l.NgoaiLeId = n.Id AND l.Lo = @LoPh AND l.DaPhucHoi = 0
    WHERE n.Lo = @LoPh;
    DECLARE @soPh INT = @@ROWCOUNT;
    UPDATE dbo.CV_NGOAILE_LS SET DaPhucHoi = 1 WHERE Lo = @LoPh;
    COMMIT;
    SELECT (SELECT @soPh AS SoPhucHoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

