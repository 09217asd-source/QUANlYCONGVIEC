/* 15/12/2026 — ĐO SỬ DỤNG THEO ĐƠN VỊ — ĐỢT 1 (chỉ đo + xem, chưa tính phí)
   Thiết kế: DOCUMENTS/HeThong/ThietKe_DoLuong_SuDung_DonVi_ThuPhi_15-12.md (mục 3–5, 8).
   1. HT_DONVI_SUDUNG_NGAY   số đo theo ngày × đơn vị × chỉ số (chốt mỗi đêm, tính lại ngày = ghi đè đúng ngày đó)
      HT_DONVI_SUDUNG_NGUOI  người hoạt động theo ngày (để đếm người dùng tháng không trùng)
      HT_DONVI_SUDUNG_CHOT   ngày đã chốt (kho lưu trữ chỉ cất bảng Log năm cũ khi mọi ngày có nhật ký đã chốt)
      HT_DONVI_SUKIEN_DEM    bộ đếm sự kiện tốn phí ngoài (AI…) theo ngày × đơn vị
   2. sp_HT_DonVi_SuKien_Ghi  +1 sự kiện (đơn vị = đơn vị đang chọn của người gọi theo SESSION_CONTEXT, không có → tài khoản, không có → «Hệ thống»)
   3. sp_HT_DonVi_SuDung      @Lenh TINH | TINHTHIEU | TRANGTHAI | TONGQUAN | XUHUONG | NAMCHOT
   4. sp_HT_SuDung_Ghi (nhật ký mở màn) tự điền DonViId theo đơn vị đang chọn (trước 100 % NULL).
   5. SYS_MENU «cauhinhhethong_donvisudungcontroller» «Sử dụng theo đơn vị» nhóm Cấu hình hệ thống (Xem + Cập nhật = tính lại) — quyền mặc định vai trò ADMIN_TOANQUYEN.
   Đơn vị «không rõ» (job nền, tài khoản không đơn vị) = GUID rỗng → hiển thị «Hệ thống / không rõ».
   Đọc không RLS: BE/job gọi bằng kết nối không SESSION_CONTEXT (thấy mọi đơn vị). Không đổi dữ liệu nghiệp vụ.
   Code: BE/Helper/LuuTru/DonViSuDungApi.cs (+ job DonViSuDungJob), FE CauHinhHeThongController.DonViSuDung.cs + sb-donvisudung.js.
   Chạy lại được nhiều lần. Đã chạy: DEV 15/12/2026 (đã tính bù 845 ngày 2024-08-22 → 2026-12-14 trong 54 giây). PROD 15/12/2026 (chủ dự án «Chạy PROD»; md5 3/3 = DEV; tính bù 845 ngày trong 226 giây). */
SET NOCOUNT ON;
GO

IF OBJECT_ID('dbo.HT_DONVI_SUDUNG_NGAY') IS NULL
CREATE TABLE dbo.HT_DONVI_SUDUNG_NGAY (
    DonViId  UNIQUEIDENTIFIER NOT NULL,
    Ngay     DATE NOT NULL,
    MaChiSo  VARCHAR(30) NOT NULL,
    GiaTri   DECIMAL(19,2) NOT NULL,
    LucTinh  DATETIME NOT NULL CONSTRAINT DF_HT_DONVI_SUDUNG_NGAY_Luc DEFAULT GETDATE(),
    CONSTRAINT PK_HT_DONVI_SUDUNG_NGAY PRIMARY KEY (Ngay, DonViId, MaChiSo)
);
GO
IF OBJECT_ID('dbo.HT_DONVI_SUDUNG_NGUOI') IS NULL
CREATE TABLE dbo.HT_DONVI_SUDUNG_NGUOI (
    DonViId  UNIQUEIDENTIFIER NOT NULL,
    Ngay     DATE NOT NULL,
    UserName VARCHAR(100) NOT NULL,
    CONSTRAINT PK_HT_DONVI_SUDUNG_NGUOI PRIMARY KEY (Ngay, DonViId, UserName)
);
GO
IF OBJECT_ID('dbo.HT_DONVI_SUDUNG_CHOT') IS NULL
CREATE TABLE dbo.HT_DONVI_SUDUNG_CHOT (
    Ngay    DATE NOT NULL CONSTRAINT PK_HT_DONVI_SUDUNG_CHOT PRIMARY KEY,
    LucTinh DATETIME NOT NULL CONSTRAINT DF_HT_DONVI_SUDUNG_CHOT_Luc DEFAULT GETDATE()
);
GO
IF OBJECT_ID('dbo.HT_DONVI_SUKIEN_DEM') IS NULL
CREATE TABLE dbo.HT_DONVI_SUKIEN_DEM (
    DonViId UNIQUEIDENTIFIER NOT NULL,
    Ngay    DATE NOT NULL,
    Ma      VARCHAR(30) NOT NULL,
    SoLan   INT NOT NULL CONSTRAINT DF_HT_DONVI_SUKIEN_DEM_Lan DEFAULT 0,
    SoLuong BIGINT NOT NULL CONSTRAINT DF_HT_DONVI_SUKIEN_DEM_SL DEFAULT 0,
    CONSTRAINT PK_HT_DONVI_SUKIEN_DEM PRIMARY KEY (Ngay, DonViId, Ma)
);
GO

/* +1 sự kiện tốn phí ngoài. Gọi trong kết nối của người dùng (KetNoiSql.Tao mang SESSION_CONTEXT UserId) hoặc truyền @UserName. Không bao giờ ném lỗi. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_DonVi_SuKien_Ghi
    @Ma VARCHAR(30), @SoLuong BIGINT = 0, @UserName VARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @dv UNIQUEIDENTIFIER, @u UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, SESSION_CONTEXT(N'UserId'));
        IF @u IS NOT NULL
            SELECT TOP 1 @dv = d.DonViId FROM dbo.TAIKHOAN_DONVI d WHERE d.TaiKhoanId = @u AND d.IsDangChon = 1 AND d.IsActived = 1;
        IF @dv IS NULL AND @u IS NOT NULL SELECT @dv = t.DonViId FROM dbo.TAIKHOAN t WHERE t.Id = @u;
        IF @dv IS NULL AND @UserName IS NOT NULL SELECT TOP 1 @dv = t.DonViId FROM dbo.TAIKHOAN t WHERE t.UserName = @UserName;
        SET @dv = ISNULL(@dv, '00000000-0000-0000-0000-000000000000');
        DECLARE @ng DATE = CAST(GETDATE() AS DATE), @maSk VARCHAR(30) = UPPER(LTRIM(RTRIM(@Ma)));
        UPDATE dbo.HT_DONVI_SUKIEN_DEM SET SoLan = SoLan + 1, SoLuong = SoLuong + ISNULL(@SoLuong, 0)
        WHERE Ngay = @ng AND DonViId = @dv AND Ma = @maSk;
        IF @@ROWCOUNT = 0
            BEGIN TRY
                INSERT dbo.HT_DONVI_SUKIEN_DEM (DonViId, Ngay, Ma, SoLan, SoLuong) VALUES (@dv, @ng, @maSk, 1, ISNULL(@SoLuong, 0));
            END TRY
            BEGIN CATCH   -- hai lời gọi cùng lúc chèn trùng khoá → cộng vào dòng vừa có
                UPDATE dbo.HT_DONVI_SUKIEN_DEM SET SoLan = SoLan + 1, SoLuong = SoLuong + ISNULL(@SoLuong, 0)
                WHERE Ngay = @ng AND DonViId = @dv AND Ma = @maSk;
            END CATCH
    END TRY
    BEGIN CATCH END CATCH
END
GO

/* Nhật ký mở màn: thêm đơn vị đang chọn (giữ nguyên phần cũ). */
CREATE OR ALTER PROCEDURE dbo.sp_HT_SuDung_Ghi
    @UserName VARCHAR(256) = NULL, @DonViId UNIQUEIDENTIFIER = NULL,
    @Url NVARCHAR(400), @TieuDe NVARCHAR(400) = NULL, @IpAddress VARCHAR(64) = NULL
AS
BEGIN
  SET NOCOUNT ON;
  IF @Url IS NULL OR LTRIM(RTRIM(@Url)) = N'' RETURN;
  -- bỏ qua tài nguyên tĩnh / nhịp nền
  IF @Url LIKE N'%/account/%' OR @Url LIKE N'%onlineheartbeat%' OR @Url LIKE N'%/thongbao/%'
     OR @Url LIKE N'%.js' OR @Url LIKE N'%.css' OR @Url LIKE N'%.png' OR @Url LIKE N'%.woff%' RETURN;
  -- 15/12/2026 đo sử dụng theo đơn vị: đơn vị đang chọn của người dùng (trước đây cột này luôn NULL)
  IF @DonViId IS NULL
  BEGIN
    DECLARE @u UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, SESSION_CONTEXT(N'UserId'));
    IF @u IS NOT NULL SELECT TOP 1 @DonViId = d.DonViId FROM dbo.TAIKHOAN_DONVI d WHERE d.TaiKhoanId = @u AND d.IsDangChon = 1 AND d.IsActived = 1;
    IF @DonViId IS NULL AND NULLIF(LTRIM(RTRIM(@UserName)), N'') IS NOT NULL
      SELECT TOP 1 @DonViId = d.DonViId FROM dbo.TAIKHOAN t JOIN dbo.TAIKHOAN_DONVI d ON d.TaiKhoanId = t.Id AND d.IsDangChon = 1 AND d.IsActived = 1
      WHERE t.UserName = LTRIM(RTRIM(@UserName));
    IF @DonViId IS NULL AND NULLIF(LTRIM(RTRIM(@UserName)), N'') IS NOT NULL
      SELECT TOP 1 @DonViId = t.DonViId FROM dbo.TAIKHOAN t WHERE t.UserName = LTRIM(RTRIM(@UserName));
  END
  INSERT dbo.HT_SUDUNG_LOG (UserName, DonViId, Url, TieuDe, NgayGio, IpAddress)
  VALUES (NULLIF(LTRIM(RTRIM(@UserName)),N''), @DonViId, LOWER(LTRIM(RTRIM(@Url))), NULLIF(LTRIM(RTRIM(@TieuDe)),N''), GETDATE(), @IpAddress);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HT_DonVi_SuDung
    @Lenh     VARCHAR(20),
    @Ngay     DATE = NULL,          -- TINH: ngày cần tính (mặc định hôm qua)
    @Thang    CHAR(7) = NULL,       -- TONGQUAN / XUHUONG: 'yyyy-MM' (mặc định tháng này)
    @Nam      INT = NULL,           -- NAMCHOT
    @SoNgay   INT = 31,             -- TINHTHIEU: tối đa số ngày mỗi lần
    @Im       BIT = 0               -- TINH: 1 = không trả kết quả (gọi từ TINHTHIEU)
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
    IF @Lenh IN ('TONGQUAN', 'XUHUONG')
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

    ;THROW 51900, N'Lệnh không hợp lệ (TINH | TINHTHIEU | TRANGTHAI | NAMCHOT | TONGQUAN | XUHUONG).', 1;
END
GO

/* ---------- Chức năng «Sử dụng theo đơn vị» (nhóm Cấu hình hệ thống, ngay sau «Kho lưu trữ & Hiệu năng máy chủ») ---------- */
INSERT INTO dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT 'cauhinhhethong_donvisudungcontroller', 'cauhinhhethong', 'donvisudung', N'Sử dụng theo đơn vị',
       g.NhomQuyenId, ISNULL(k.Sort, ISNULL(g.Sort, 0) + 2) + 1, 1, 0, 1, 0, 0, 0, 1, 1
FROM dbo.SYS_MENU g
LEFT JOIN dbo.SYS_MENU k ON k.ControllerName = 'cauhinhhethong_kholuutrucontroller'
WHERE g.ControllerName = 'cauhinhhethongcontroller'
  AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = 'cauhinhhethong_donvisudungcontroller');

INSERT dbo.PHANQUYEN (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT V.Id, 'cauhinhhethong_donvisudungcontroller', 1, 1, 1, 1, 1, 1
FROM dbo.VAITRO V
WHERE V.Ma = 'ADMIN_TOANQUYEN'
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN P WHERE P.VaiTroId = V.Id AND P.ControllerName = 'cauhinhhethong_donvisudungcontroller');
GO

SELECT m.ControllerName, m.TenGoi, m.Sort, m.CoXem, m.CoCapNhat,
       (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.ControllerName = m.ControllerName) AS SoDongPhanQuyen,
       OBJECT_ID('dbo.HT_DONVI_SUDUNG_NGAY') AS BangNgay, OBJECT_ID('dbo.HT_DONVI_SUKIEN_DEM') AS BangDem
FROM dbo.SYS_MENU m WHERE m.ControllerName = 'cauhinhhethong_donvisudungcontroller';

/* ===== PHỤC HỒI =====
DELETE FROM dbo.PHANQUYEN WHERE ControllerName = 'cauhinhhethong_donvisudungcontroller';
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'cauhinhhethong_donvisudungcontroller';
DELETE FROM dbo.SYS_MENU  WHERE ControllerName = 'cauhinhhethong_donvisudungcontroller';
DROP PROCEDURE IF EXISTS dbo.sp_HT_DonVi_SuDung; DROP PROCEDURE IF EXISTS dbo.sp_HT_DonVi_SuKien_Ghi;
DROP TABLE IF EXISTS dbo.HT_DONVI_SUDUNG_NGAY, dbo.HT_DONVI_SUDUNG_NGUOI, dbo.HT_DONVI_SUDUNG_CHOT, dbo.HT_DONVI_SUKIEN_DEM;
-- sp_HT_SuDung_Ghi: chạy lại khối CREATE trong DOCUMENTS/HeThong/theodoi_sudung_05-12.sql (bản trước, md5 837DDDFF…)
*/
