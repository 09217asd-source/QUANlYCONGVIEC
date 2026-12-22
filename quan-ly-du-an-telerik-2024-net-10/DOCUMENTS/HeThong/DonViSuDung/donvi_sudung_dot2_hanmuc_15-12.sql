/* 15/12/2026 — ĐO SỬ DỤNG THEO ĐƠN VỊ — ĐỢT 2: HẠN MỨC THÁNG + CẢNH BÁO 80 / 100 % + ĐẾM TIN TELEGRAM / ZALO
   Thiết kế: DOCUMENTS/HeThong/ThietKe_DoLuong_SuDung_DonVi_ThuPhi_15-12.md (mục 5, 8, 11). Chạy SAU donvi_sudung_dot1_15-12.sql.
   1. HT_DONVI_HANMUC (+ _LS lịch sử): hạn mức tháng theo đơn vị × chỉ số, ngưỡng cảnh báo (mặc định 80 %). Chưa có giá / phí (Đợt 3 chờ 7 câu).
   2. sp_HT_DonVi_SuDung bản 2 (thay bản Đợt 1): + TELEGRAM_TIN (tin đã gửi, đơn vị người nhận) + ZALO_TIN (tin OA gửi đi, đơn vị người gửi);
      TONGQUAN thêm bảng hạn mức; lệnh HANMUC_LUU / HANMUC_LS / CANHBAO.
   3. CANHBAO: chạm ngưỡng / vượt 100 % → chuông (sp_HT_Nhac_Gui, chống trùng mỗi đơn vị × chỉ số × tháng × mức) cho mọi tài khoản có quyền Xem
      chức năng «Sử dụng theo đơn vị» (admin phân công ở Phân quyền). CHỈ CẢNH BÁO, KHÔNG CHẶN. Job đêm gọi sau khi chốt; lưu hạn mức gọi ngay.
   4. ceo được cấp thêm riêng quyền Xem chức năng này (HT_QUYEN_RIENG.MaThem |= 1) để nhận cảnh báo — admin bỏ được ở Phân quyền.
   5. Tính lại 3 ngày gần nhất để có số tin Telegram (hàng đợi Telegram bắt đầu từ 13/12/2026).
   Chạy lại được nhiều lần. Đã chạy: DEV 15/12/2026 (thử đặt hạn mức → 4 chuông đúng, chạy lại 0 chuông; đã dọn). PROD 15/12/2026 (chủ dự án «Chạy PROD»; md5 3/3 = DEV; người nhận cảnh báo admin, ceo, hieutc; 161 tin Telegram đã đếm; chưa đặt hạn mức nào). */
SET NOCOUNT ON;
GO

IF OBJECT_ID('dbo.HT_DONVI_HANMUC') IS NULL
CREATE TABLE dbo.HT_DONVI_HANMUC (
    DonViId        UNIQUEIDENTIFIER NOT NULL,
    MaChiSo        VARCHAR(30) NOT NULL,
    HanMuc         DECIMAL(19,2) NOT NULL,
    NguongCanhBao  INT NOT NULL CONSTRAINT DF_HT_DONVI_HANMUC_Nguong DEFAULT 80,
    GhiChu         NVARCHAR(500) NULL,
    NguoiSua       NVARCHAR(256) NULL,
    NgaySua        DATETIME NOT NULL CONSTRAINT DF_HT_DONVI_HANMUC_Ngay DEFAULT GETDATE(),
    CONSTRAINT PK_HT_DONVI_HANMUC PRIMARY KEY (DonViId, MaChiSo)
);
GO
IF OBJECT_ID('dbo.HT_DONVI_HANMUC_LS') IS NULL
CREATE TABLE dbo.HT_DONVI_HANMUC_LS (
    Id             BIGINT IDENTITY(1,1) CONSTRAINT PK_HT_DONVI_HANMUC_LS PRIMARY KEY,
    DonViId        UNIQUEIDENTIFIER NOT NULL,
    MaChiSo        VARCHAR(30) NOT NULL,
    HanMucCu       DECIMAL(19,2) NULL,
    HanMucMoi      DECIMAL(19,2) NULL,
    NguongCanhBao  INT NULL,
    GhiChu         NVARCHAR(500) NULL,
    NguoiSua       NVARCHAR(256) NULL,
    NgaySua        DATETIME NOT NULL CONSTRAINT DF_HT_DONVI_HANMUC_LS_Ngay DEFAULT GETDATE()
);
GO

CREATE OR ALTER PROCEDURE dbo.sp_HT_DonVi_SuDung
    @Lenh     VARCHAR(20),
    @Ngay     DATE = NULL,          -- TINH: ngày cần tính (mặc định hôm qua)
    @Thang    CHAR(7) = NULL,       -- TONGQUAN / XUHUONG: 'yyyy-MM' (mặc định tháng này)
    @Nam      INT = NULL,           -- NAMCHOT
    @SoNgay   INT = 31,             -- TINHTHIEU: tối đa số ngày mỗi lần
    @Im       BIT = 0,              -- TINH: 1 = không trả kết quả (gọi từ TINHTHIEU)
    @DuLieu   NVARCHAR(MAX) = NULL, -- HANMUC_LUU: {DonViId, MaChiSo, HanMuc (trống/0 = bỏ), Nguong, GhiChu}
    @Nguoi    NVARCHAR(256) = NULL  -- HANMUC_LUU: người sửa
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    SET @Lenh = UPPER(LTRIM(RTRIM(@Lenh)));

    /* ---------- TINH: một ngày ---------- */
    IF @Lenh = 'TINH'
    BEGIN
        SET @Ngay = ISNULL(@Ngay, DATEADD(DAY, -1, @homNay));
        IF @Ngay > @homNay BEGIN; THROW 51901, N'Không tính được ngày trong tương lai.', 1; END
        DECLARE @d0 DATETIME = CAST(@Ngay AS DATETIME), @d1 DATETIME = DATEADD(DAY, 1, CAST(@Ngay AS DATETIME));

        DECLARE @tk TABLE (UserName VARCHAR(100) NOT NULL PRIMARY KEY, DonViId UNIQUEIDENTIFIER NULL);
        INSERT @tk SELECT LEFT(UserName, 100), MAX(CAST(DonViId AS CHAR(36))) FROM dbo.TAIKHOAN WHERE UserName IS NOT NULL GROUP BY LEFT(UserName, 100);

        DECLARE @kq TABLE (DonViId UNIQUEIDENTIFIER NOT NULL, MaChiSo VARCHAR(30) NOT NULL, GiaTri DECIMAL(19,2) NOT NULL, PRIMARY KEY (DonViId, MaChiSo));
        DECLARE @ng TABLE (DonViId UNIQUEIDENTIFIER NOT NULL, UserName VARCHAR(100) NOT NULL, PRIMARY KEY (DonViId, UserName));

        /* nhật ký gọi API (bảng Log — mỗi lời gọi BE) */
        SELECT COALESCE(l.DonViId, t.DonViId, @rong) AS DonViId, NULLIF(LTRIM(RTRIM(l.UserName)), '') AS UserName, l.[Level], l.[Date]
        INTO #l
        FROM dbo.[Log] l LEFT JOIN @tk t ON t.UserName = l.UserName
        WHERE l.[Date] >= @d0 AND l.[Date] < @d1;

        INSERT @kq SELECT DonViId, 'LUOT_API', COUNT(*) FROM #l GROUP BY DonViId;
        INSERT @kq SELECT DonViId, 'LOI', COUNT(*) FROM #l WHERE [Level] = 'ERROR' GROUP BY DonViId;
        INSERT @kq SELECT DonViId, 'DONG_THOI_MAX', MAX(n)
        FROM (SELECT DonViId, DATEDIFF(MINUTE, @d0, [Date]) / 15 AS o, COUNT(DISTINCT UserName) AS n FROM #l WHERE UserName IS NOT NULL GROUP BY DonViId, DATEDIFF(MINUTE, @d0, [Date]) / 15) x
        GROUP BY DonViId;
        INSERT @ng SELECT DISTINCT DonViId, LEFT(UserName, 100) FROM #l WHERE UserName IS NOT NULL;

        /* nhật ký mở màn (Theo dõi sử dụng) */
        SELECT COALESCE(s.DonViId, t.DonViId, @rong) AS DonViId, NULLIF(LTRIM(RTRIM(s.UserName)), '') AS UserName
        INTO #s
        FROM dbo.HT_SUDUNG_LOG s LEFT JOIN @tk t ON t.UserName = LEFT(s.UserName, 100)
        WHERE s.NgayGio >= @d0 AND s.NgayGio < @d1;
        INSERT @kq SELECT DonViId, 'LUOT_MO_MAN', COUNT(*) FROM #s GROUP BY DonViId;
        INSERT @ng SELECT DISTINCT s.DonViId, LEFT(s.UserName, 100) FROM #s s
        WHERE s.UserName IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @ng n WHERE n.DonViId = s.DonViId AND n.UserName = LEFT(s.UserName, 100));
        INSERT @kq SELECT DonViId, 'NGUOI_HOATDONG', COUNT(*) FROM @ng GROUP BY DonViId;

        /* quy mô (luỹ kế tới cuối ngày) */
        INSERT @kq SELECT ISNULL(DonViId, @rong), 'TK_HOATDONG', COUNT(*) FROM dbo.TAIKHOAN
        WHERE IsActived = 1 AND ISNULL(IsDeleted, 0) = 0 AND (NgayTao IS NULL OR NgayTao < @d1) GROUP BY ISNULL(DonViId, @rong);
        INSERT @kq SELECT ISNULL(DonViId, @rong), 'HOSO_NS', COUNT(*) FROM dbo.THONGTINNHANSU
        WHERE ISNULL(IsDeleted, 0) = 0 AND (NgayTao IS NULL OR NgayTao < @d1) GROUP BY ISNULL(DonViId, @rong);
        INSERT @kq SELECT ISNULL(DonViId, @rong), 'DUAN', COUNT(*) FROM dbo.DUAN_QUANLYDUAN
        WHERE ISNULL(IsDeleted, 0) = 0 AND (NgayTao IS NULL OR NgayTao < @d1) GROUP BY ISNULL(DonViId, @rong);
        INSERT @kq SELECT ISNULL(DonViId, @rong), 'CONGVIEC', COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC
        WHERE ISNULL(IsDeleted, 0) = 0 AND (NgayTao IS NULL OR NgayTao < @d1) GROUP BY ISNULL(DonViId, @rong);
        INSERT @kq SELECT ISNULL(a.DonViId, @rong), 'CHAMCONG_DONG', COUNT(*) FROM dbo.CHAMCONGNHANSUCHINHLY c LEFT JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = c.DuAnId
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND (c.NgayTao IS NULL OR c.NgayTao < @d1) GROUP BY ISNULL(a.DonViId, @rong);

        /* tệp: gắn dự án → đơn vị dự án; khác → đơn vị người tải lên */
        SELECT COALESCE(a.DonViId, t.DonViId, @rong) AS DonViId, CAST(ISNULL(f.DoLon, 0) AS FLOAT) AS DoLon
        INTO #f
        FROM dbo.vw_HT_HOSO_TEP f
        LEFT JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = f.DuAnId
        LEFT JOIN @tk t ON t.UserName = LEFT(f.NguoiTao, 100)
        WHERE f.NgayTao IS NULL OR f.NgayTao < @d1;
        INSERT @kq SELECT DonViId, 'TEP_SO', COUNT(*) FROM #f GROUP BY DonViId;
        INSERT @kq SELECT DonViId, 'TEP_MB', CAST(SUM(DoLon) / 1048576.0 AS DECIMAL(19,2)) FROM #f GROUP BY DonViId;

        /* tin nhắn gửi đi (Đợt 2): Telegram tính cho đơn vị người nhận, Zalo OA cho đơn vị người gửi */
        IF OBJECT_ID('dbo.HT_TELEGRAM_HANGDOI') IS NOT NULL
            INSERT @kq SELECT COALESCE(t.DonViId, @rong), 'TELEGRAM_TIN', COUNT(*) FROM dbo.HT_TELEGRAM_HANGDOI h LEFT JOIN dbo.TAIKHOAN t ON t.Id = h.RecipientUserId
            WHERE h.TrangThai = 'DAGUI' AND h.GuiLuc >= @d0 AND h.GuiLuc < @d1 GROUP BY COALESCE(t.DonViId, @rong);
        IF OBJECT_ID('dbo.HT_ZALO_TINNHAN') IS NOT NULL
            INSERT @kq SELECT COALESCE(t.DonViId, @rong), 'ZALO_TIN', COUNT(*) FROM dbo.HT_ZALO_TINNHAN z LEFT JOIN dbo.TAIKHOAN t ON t.Id = z.NguoiGuiId
            WHERE z.Huong = 'OUT' AND z.NgayTao >= @d0 AND z.NgayTao < @d1 GROUP BY COALESCE(t.DonViId, @rong);

        /* sự kiện tốn phí ngoài (AI…) */
        INSERT @kq SELECT DonViId, LEFT(Ma + '_LUOT', 30), SUM(SoLan) FROM dbo.HT_DONVI_SUKIEN_DEM WHERE Ngay = @Ngay GROUP BY DonViId, Ma;
        INSERT @kq SELECT DonViId, LEFT(Ma + '_SL', 30), SUM(SoLuong) FROM dbo.HT_DONVI_SUKIEN_DEM WHERE Ngay = @Ngay AND SoLuong <> 0 GROUP BY DonViId, Ma;

        BEGIN TRAN;
            DELETE dbo.HT_DONVI_SUDUNG_NGAY WHERE Ngay = @Ngay;
            INSERT dbo.HT_DONVI_SUDUNG_NGAY (DonViId, Ngay, MaChiSo, GiaTri) SELECT DonViId, @Ngay, MaChiSo, GiaTri FROM @kq WHERE GiaTri <> 0;
            DELETE dbo.HT_DONVI_SUDUNG_NGUOI WHERE Ngay = @Ngay;
            INSERT dbo.HT_DONVI_SUDUNG_NGUOI (DonViId, Ngay, UserName) SELECT DonViId, @Ngay, UserName FROM @ng;
            IF @Ngay < @homNay   -- hôm nay còn chạy → chưa chốt
            BEGIN
                UPDATE dbo.HT_DONVI_SUDUNG_CHOT SET LucTinh = GETDATE() WHERE Ngay = @Ngay;
                IF @@ROWCOUNT = 0 INSERT dbo.HT_DONVI_SUDUNG_CHOT (Ngay) VALUES (@Ngay);
            END
        COMMIT;
        DROP TABLE #l; DROP TABLE #s; DROP TABLE #f;
        IF @Im = 0 SELECT @Ngay AS Ngay, (SELECT COUNT(*) FROM @kq WHERE GiaTri <> 0) AS SoChiSo;
        RETURN;
    END

    /* ---------- TINHTHIEU: tính bù các ngày có dữ liệu mà chưa chốt (cũ → mới), tối đa @SoNgay ngày ---------- */
    IF @Lenh = 'TINHTHIEU'
    BEGIN
        DECLARE @tu DATE = (SELECT MIN(x) FROM (SELECT CAST(MIN([Date]) AS DATE) AS x FROM dbo.[Log] UNION ALL SELECT CAST(MIN(NgayGio) AS DATE) FROM dbo.HT_SUDUNG_LOG) z);
        DECLARE @den DATE = DATEADD(DAY, -1, @homNay);
        DECLARE @ds TABLE (Ngay DATE PRIMARY KEY);
        IF @tu IS NOT NULL
            WITH n AS (SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1 AS i FROM sys.all_objects a CROSS JOIN sys.all_objects b)
            INSERT @ds SELECT DATEADD(DAY, i, @tu) FROM n
            WHERE DATEADD(DAY, i, @tu) <= @den AND NOT EXISTS (SELECT 1 FROM dbo.HT_DONVI_SUDUNG_CHOT c WHERE c.Ngay = DATEADD(DAY, i, @tu));
        DECLARE @con INT = (SELECT COUNT(*) FROM @ds), @lam INT = 0, @x DATE;
        WHILE @lam < ISNULL(@SoNgay, 31)
        BEGIN
            SELECT @x = MIN(Ngay) FROM @ds; IF @x IS NULL BREAK;
            EXEC dbo.sp_HT_DonVi_SuDung @Lenh = 'TINH', @Ngay = @x, @Im = 1;
            DELETE @ds WHERE Ngay = @x; SET @lam += 1;
        END
        SELECT @lam AS DaTinh, @con - @lam AS ConLai;
        RETURN;
    END

    /* ---------- TRANGTHAI ---------- */
    IF @Lenh = 'TRANGTHAI'
    BEGIN
        SELECT (SELECT COUNT(*) FROM dbo.HT_DONVI_SUDUNG_CHOT) AS SoNgayChot,
               (SELECT MIN(Ngay) FROM dbo.HT_DONVI_SUDUNG_CHOT) AS TuNgay,
               (SELECT MAX(Ngay) FROM dbo.HT_DONVI_SUDUNG_CHOT) AS DenNgay,
               (SELECT MAX(LucTinh) FROM dbo.HT_DONVI_SUDUNG_CHOT) AS LanTinhCuoi;
        RETURN;
    END

    /* ---------- NAMCHOT: năm @Nam còn bao nhiêu ngày có nhật ký API chưa chốt (kho lưu trữ dùng trước khi cất Log) ---------- */
    IF @Lenh = 'NAMCHOT'
    BEGIN
        SELECT COUNT(*) AS SoNgayChuaChot
        FROM (SELECT DISTINCT CAST([Date] AS DATE) AS Ngay FROM dbo.[Log]
              WHERE [Date] >= DATEFROMPARTS(@Nam, 1, 1) AND [Date] < DATEFROMPARTS(@Nam + 1, 1, 1)) d
        WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_DONVI_SUDUNG_CHOT c WHERE c.Ngay = d.Ngay);
        RETURN;
    END

    /* gộp tháng: dòng chảy cộng dồn, quy mô lấy ngày cuối có số, đồng thời lấy lớn nhất, người dùng tháng đếm không trùng */
    /* ---------- HANMUC_LUU (Đợt 2): đặt / bỏ hạn mức tháng một chỉ số của một đơn vị — lịch sử HT_DONVI_HANMUC_LS ---------- */
    IF @Lenh = 'HANMUC_LUU'
    BEGIN
        DECLARE @hDv UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@DuLieu, '$.DonViId')),
                @hMa VARCHAR(30) = UPPER(JSON_VALUE(@DuLieu, '$.MaChiSo')),
                @hMuc DECIMAL(19,2) = TRY_CONVERT(DECIMAL(19,2), JSON_VALUE(@DuLieu, '$.HanMuc')),
                @hNg INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@DuLieu, '$.Nguong')), 80),
                @hGhi NVARCHAR(500) = LEFT(JSON_VALUE(@DuLieu, '$.GhiChu'), 500);
        IF @hDv IS NULL OR @hDv = @rong OR NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @hDv) BEGIN; THROW 51902, N'Chọn đơn vị.', 1; END
        IF @hMa NOT IN ('TK_HOATDONG','NGUOI_THANG','LUOT_API','LUOT_MO_MAN','TEP_MB','HOSO_NS','DUAN','AI_LUOT','AI_SL','TELEGRAM_TIN','ZALO_TIN') BEGIN; THROW 51903, N'Chỉ số không đặt hạn mức được.', 1; END
        IF @hNg < 10 OR @hNg > 100 BEGIN; THROW 51904, N'Ngưỡng cảnh báo từ 10 đến 100 %.', 1; END
        DECLARE @cu DECIMAL(19,2) = (SELECT HanMuc FROM dbo.HT_DONVI_HANMUC WHERE DonViId = @hDv AND MaChiSo = @hMa);
        BEGIN TRAN;
            IF ISNULL(@hMuc, 0) <= 0
                DELETE dbo.HT_DONVI_HANMUC WHERE DonViId = @hDv AND MaChiSo = @hMa;
            ELSE
            BEGIN
                UPDATE dbo.HT_DONVI_HANMUC SET HanMuc = @hMuc, NguongCanhBao = @hNg, GhiChu = @hGhi, NguoiSua = @Nguoi, NgaySua = GETDATE()
                WHERE DonViId = @hDv AND MaChiSo = @hMa;
                IF @@ROWCOUNT = 0
                    INSERT dbo.HT_DONVI_HANMUC (DonViId, MaChiSo, HanMuc, NguongCanhBao, GhiChu, NguoiSua, NgaySua) VALUES (@hDv, @hMa, @hMuc, @hNg, @hGhi, @Nguoi, GETDATE());
            END
            INSERT dbo.HT_DONVI_HANMUC_LS (DonViId, MaChiSo, HanMucCu, HanMucMoi, NguongCanhBao, GhiChu, NguoiSua) VALUES (@hDv, @hMa, @cu, NULLIF(@hMuc, 0), @hNg, @hGhi, @Nguoi);
        COMMIT;
        SELECT @hDv AS DonViId, @hMa AS MaChiSo, NULLIF(@hMuc, 0) AS HanMuc;
        RETURN;
    END

    IF @Lenh = 'HANMUC_LS'
    BEGIN
        SELECT TOP 200 l.Id, l.DonViId, d.TenGoi AS TenDonVi, l.MaChiSo, l.HanMucCu, l.HanMucMoi, l.NguongCanhBao, l.GhiChu, l.NguoiSua, l.NgaySua
        FROM dbo.HT_DONVI_HANMUC_LS l LEFT JOIN dbo.DM_DONVI d ON d.Id = l.DonViId ORDER BY l.Id DESC;
        RETURN;
    END

    IF @Lenh IN ('TONGQUAN', 'XUHUONG', 'CANHBAO')
    BEGIN
        DECLARE @t1 DATE = ISNULL(TRY_CONVERT(DATE, @Thang + '-01'), DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1));
        DECLARE @tTu DATE = CASE WHEN @Lenh = 'XUHUONG' THEN DATEADD(MONTH, -11, @t1) ELSE DATEADD(MONTH, -1, @t1) END;
        DECLARE @tDen DATE = DATEADD(MONTH, 1, @t1);

        SELECT DonViId, DATEFROMPARTS(YEAR(Ngay), MONTH(Ngay), 1) AS Thang, MaChiSo,
               CASE WHEN MaChiSo IN ('TK_HOATDONG','HOSO_NS','DUAN','CONGVIEC','CHAMCONG_DONG','TEP_SO','TEP_MB') THEN 'CUOI'
                    WHEN MaChiSo = 'DONG_THOI_MAX' THEN 'MAX' ELSE 'TONG' END AS CachGop,
               Ngay, GiaTri
        INTO #n
        FROM dbo.HT_DONVI_SUDUNG_NGAY WHERE Ngay >= @tTu AND Ngay < @tDen;

        SELECT DonViId, Thang, MaChiSo, SUM(GiaTri) AS GiaTri INTO #g FROM #n WHERE CachGop = 'TONG' GROUP BY DonViId, Thang, MaChiSo;
        INSERT #g SELECT DonViId, Thang, MaChiSo, MAX(GiaTri) FROM #n WHERE CachGop = 'MAX' GROUP BY DonViId, Thang, MaChiSo;
        INSERT #g SELECT n.DonViId, n.Thang, n.MaChiSo, n.GiaTri FROM #n n
        WHERE n.CachGop = 'CUOI' AND n.Ngay = (SELECT MAX(m.Ngay) FROM #n m WHERE m.Thang = n.Thang AND m.MaChiSo = n.MaChiSo);
        INSERT #g SELECT DonViId, DATEFROMPARTS(YEAR(Ngay), MONTH(Ngay), 1), 'NGUOI_THANG', COUNT(DISTINCT UserName)
        FROM dbo.HT_DONVI_SUDUNG_NGUOI WHERE Ngay >= @tTu AND Ngay < @tDen GROUP BY DonViId, DATEFROMPARTS(YEAR(Ngay), MONTH(Ngay), 1);
        INSERT #g SELECT DonViId, DATEFROMPARTS(YEAR(Ngay), MONTH(Ngay), 1), 'SO_NGAY_DUNG', COUNT(DISTINCT Ngay)
        FROM dbo.HT_DONVI_SUDUNG_NGUOI WHERE Ngay >= @tTu AND Ngay < @tDen GROUP BY DonViId, DATEFROMPARTS(YEAR(Ngay), MONTH(Ngay), 1);

        DECLARE @dvs TABLE (DonViId UNIQUEIDENTIFIER PRIMARY KEY, TenDonVi NVARCHAR(500), DaXoa BIT);
        INSERT @dvs SELECT Id, TenGoi, CAST(ISNULL(IsDeleted, 0) AS BIT) FROM dbo.DM_DONVI;
        INSERT @dvs SELECT DISTINCT g.DonViId, CASE WHEN g.DonViId = @rong THEN N'Hệ thống / không rõ đơn vị' ELSE N'(đơn vị không còn trong danh mục)' END, 0
        FROM #g g WHERE NOT EXISTS (SELECT 1 FROM @dvs d WHERE d.DonViId = g.DonViId);

        IF @Lenh = 'TONGQUAN'
        BEGIN
            -- 1. đơn vị (gồm cả đơn vị chưa có số đo, trừ đơn vị đã xoá không có số)
            SELECT d.DonViId, d.TenDonVi, d.DaXoa,
                   CASE WHEN d.DonViId = @rong THEN 1 ELSE 0 END AS LaHeThong
            FROM @dvs d
            WHERE d.DaXoa = 0 OR EXISTS (SELECT 1 FROM #g g WHERE g.DonViId = d.DonViId)
            ORDER BY CASE WHEN d.DonViId = @rong THEN 1 ELSE 0 END, d.TenDonVi;
            -- 2. số đo tháng này + tháng trước
            SELECT g.DonViId, CASE WHEN g.Thang = @t1 THEN 'NAY' ELSE 'TRUOC' END AS Ky, g.MaChiSo, g.GiaTri
            FROM #g g ORDER BY g.DonViId, g.MaChiSo;
            -- 3. trạng thái chốt
            SELECT @t1 AS Thang, (SELECT MAX(Ngay) FROM dbo.HT_DONVI_SUDUNG_CHOT) AS DenNgay,
                   (SELECT MAX(LucTinh) FROM dbo.HT_DONVI_SUDUNG_CHOT) AS LanTinhCuoi,
                   (SELECT COUNT(*) FROM dbo.HT_DONVI_SUDUNG_CHOT) AS SoNgayChot;
            -- 4. hạn mức tháng (Đợt 2)
            SELECT h.DonViId, h.MaChiSo, h.HanMuc, h.NguongCanhBao, h.GhiChu, h.NguoiSua, h.NgaySua FROM dbo.HT_DONVI_HANMUC h ORDER BY h.DonViId, h.MaChiSo;
        END
        ELSE IF @Lenh = 'CANHBAO'
        BEGIN
            /* chạm ngưỡng (mặc định 80 %) / vượt 100 % hạn mức tháng → chuông người có quyền Xem chức năng (admin phân công).
               Chỉ báo, KHÔNG chặn. Mỗi (đơn vị, chỉ số, tháng, mức) một lần — chống trùng theo Khoa trong sp_HT_Nhac_Gui. */
            SELECT h.DonViId, h.MaChiSo, h.HanMuc, h.NguongCanhBao, g.GiaTri, CAST(g.GiaTri * 100.0 / h.HanMuc AS DECIMAL(9,1)) AS Pt
            INTO #v
            FROM dbo.HT_DONVI_HANMUC h JOIN #g g ON g.DonViId = h.DonViId AND g.MaChiSo = h.MaChiSo AND g.Thang = @t1
            WHERE h.HanMuc > 0 AND g.GiaTri * 100.0 >= h.HanMuc * h.NguongCanhBao;
            CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo VARCHAR(20), Khoa NVARCHAR(300));
            INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
            SELECT q.TaiKhoanId,
                   (CASE WHEN v.Pt >= 100 THEN N'Vượt hạn mức: ' ELSE N'Sắp chạm hạn mức: ' END) + LTRIM(RTRIM(ISNULL(d.TenDonVi, N''))),
                   c.Ten + N' tháng ' + CONVERT(VARCHAR(7), @t1, 126) + N': ' + FORMAT(v.GiaTri, 'N0', 'vi-VN') + N' / ' + FORMAT(v.HanMuc, 'N0', 'vi-VN')
                     + N' (' + FORMAT(v.Pt, 'N1', 'vi-VN') + N' %). Chỉ cảnh báo, không chặn — xem «Sử dụng theo đơn vị».',
                   N'/CauHinhHeThong/DonViSuDung', CASE WHEN v.Pt >= 100 THEN 'bad' ELSE 'warn' END,
                   N'DVSD|' + CAST(v.DonViId AS NVARCHAR(36)) + N'|' + v.MaChiSo + N'|' + CONVERT(VARCHAR(7), @t1, 126) + N'|' + CASE WHEN v.Pt >= 100 THEN N'100' ELSE CAST(v.NguongCanhBao AS NVARCHAR(5)) END
            FROM #v v
            JOIN @dvs d ON d.DonViId = v.DonViId
            JOIN (VALUES ('TK_HOATDONG', N'Tài khoản hoạt động'), ('NGUOI_THANG', N'Người dùng trong tháng'), ('LUOT_API', N'Lượt dùng'), ('LUOT_MO_MAN', N'Lượt mở màn'),
                         ('TEP_MB', N'Dung lượng tệp (MB)'), ('HOSO_NS', N'Hồ sơ nhân sự'), ('DUAN', N'Dự án'), ('AI_LUOT', N'Lượt AI'), ('AI_SL', N'Token AI'),
                         ('TELEGRAM_TIN', N'Tin Telegram'), ('ZALO_TIN', N'Tin Zalo')) c(Ma, Ten) ON c.Ma = v.MaChiSo
            CROSS JOIN (SELECT DISTINCT TaiKhoanId FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) WHERE ControllerName = 'cauhinhhethong_donvisudungcontroller' AND Ma & 1 = 1) q;
            EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'donvisudung', @iLoaiNhac = N'NHAC';
            DROP TABLE #v; DROP TABLE #NhacGui;
        END
        ELSE
        BEGIN
            SELECT d.DonViId, d.TenDonVi FROM @dvs d WHERE EXISTS (SELECT 1 FROM #g g WHERE g.DonViId = d.DonViId)
            ORDER BY CASE WHEN d.DonViId = @rong THEN 1 ELSE 0 END, d.TenDonVi;
            SELECT g.DonViId, CONVERT(CHAR(7), g.Thang, 126) AS Thang, g.MaChiSo, g.GiaTri FROM #g g ORDER BY g.Thang, g.DonViId, g.MaChiSo;
        END
        DROP TABLE #n; DROP TABLE #g;
        RETURN;
    END

    ;THROW 51900, N'Lệnh không hợp lệ (TINH | TINHTHIEU | TRANGTHAI | NAMCHOT | TONGQUAN | XUHUONG | CANHBAO | HANMUC_LUU | HANMUC_LS).', 1;
END
GO

/* ceo nhận cảnh báo: cấp thêm riêng quyền Xem (giữ mọi bit khác) */
UPDATE r SET MaThem = ISNULL(r.MaThem, 0) | 1, NgaySua = GETDATE(), NguoiSua = 'admin'
FROM dbo.HT_QUYEN_RIENG r JOIN dbo.TAIKHOAN t ON t.Id = r.TaiKhoanId
WHERE t.UserName = 'ceo' AND r.ControllerName = 'cauhinhhethong_donvisudungcontroller' AND ISNULL(r.MaThem, 0) & 1 = 0;
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, LyDo, NguoiSua, NgaySua)
SELECT t.Id, 'cauhinhhethong_donvisudungcontroller', 0, 1, N'15/12/2026 Sử dụng theo đơn vị Đợt 2 — ceo nhận cảnh báo hạn mức (admin bỏ được)', 'admin', GETDATE()
FROM dbo.TAIKHOAN t
WHERE t.UserName = 'ceo' AND ISNULL(t.IsDeleted, 0) = 0
  AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG r WHERE r.TaiKhoanId = t.Id AND r.ControllerName = 'cauhinhhethong_donvisudungcontroller');
GO

/* tính lại 3 ngày gần nhất (thêm số tin Telegram / Zalo) */
DECLARE @x DATE = DATEADD(DAY, -3, CAST(GETDATE() AS DATE));
WHILE @x < CAST(GETDATE() AS DATE)
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.HT_DONVI_SUDUNG_CHOT WHERE Ngay = @x) EXEC dbo.sp_HT_DonVi_SuDung @Lenh = 'TINH', @Ngay = @x, @Im = 1;
    SET @x = DATEADD(DAY, 1, @x);
END
GO

SELECT OBJECT_ID('dbo.HT_DONVI_HANMUC') AS BangHanMuc,
       (SELECT STRING_AGG(UserName, ',') FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) WHERE ControllerName = 'cauhinhhethong_donvisudungcontroller' AND Ma & 1 = 1) AS NguoiNhanCanhBao,
       (SELECT SUM(GiaTri) FROM dbo.HT_DONVI_SUDUNG_NGAY WHERE MaChiSo = 'TELEGRAM_TIN') AS TinTelegram;

/* ===== PHỤC HỒI =====
-- thủ tục: chạy lại khối CREATE OR ALTER sp_HT_DonVi_SuDung trong donvi_sudung_dot1_15-12.sql (bản 1)
DELETE r FROM dbo.HT_QUYEN_RIENG r JOIN dbo.TAIKHOAN t ON t.Id = r.TaiKhoanId WHERE t.UserName = 'ceo' AND r.ControllerName = 'cauhinhhethong_donvisudungcontroller';
DELETE dbo.HT_DONVI_SUDUNG_NGAY WHERE MaChiSo IN ('TELEGRAM_TIN', 'ZALO_TIN');
DROP TABLE IF EXISTS dbo.HT_DONVI_HANMUC, dbo.HT_DONVI_HANMUC_LS;
*/
