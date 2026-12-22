/* ============================================================================
   Phân công người BÁO CÁO ĐỊNH KỲ + nhắc tự động hằng tuần (09/12/2026)
   Chủ dự án: mỗi dự án, người CHỦ TRÌ phân 1 người báo cáo định kỳ hàng tuần
   (nằm trong chức năng Phân công). Fallback: người được phân → quản lý chấm công
   → chủ trì. Mặc định thứ SÁU nhắc (thứ/giờ do chủ trì cấu hình theo từng dự án),
   nhắc đến khi có báo cáo TUẦN đủ; tuần nào thiếu cứ nhắc; định kỳ đến khi dự án kết thúc.

   Tái dùng hạ tầng sẵn có: báo cáo = DUAN_BAOCAO_TIENDO (Loai TUAN) ; nhắc = HT_HOATDONG
   Loai VIEC RefType 'DUAN_BAOCAO_NHAC' (FE dongNhacBC tự đóng khi gửi; nhãn tuần = ISO_WEEK/ISO_YEAR
   trùng FE tuanSo/namTuan). KHÔNG tạo quyền mới: cấu hình chỉ chủ trì / ceo (fn_DUAN_LaChuTri / fn_HT_LaCeo).

   CHẠY DEV TRƯỚC — kiểm md5 OBJECT_DEFINITION; PROD chỉ khi chủ dự án nói «Chạy PROD».
   Idempotent (IF NOT EXISTS / CREATE OR ALTER).  ĐÃ CHẠY: DEV [x] 09/12 · PROD [x] 09/12 (chủ dự án «Chạy PROD»; md5 khớp:
   fn E196460EFDB584A8A5B1FE2E6D638222 · sp_CauHinh 2D81CBC5C9DD4816BD3C9C6DB21FFAF5 · sp_NhacTuan FDCC1D41C31207C30AF3C39BCE9A9CCD)
   ============================================================================ */

SET NOCOUNT ON;
GO
/* 1) BẢNG CẤU HÌNH báo cáo định kỳ theo dự án (per dự án, 1 dòng) + lịch sử */
IF OBJECT_ID('dbo.DUAN_BAOCAO_CAUHINH', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_BAOCAO_CAUHINH (
        Id            uniqueidentifier NOT NULL CONSTRAINT PK_DUAN_BAOCAO_CAUHINH PRIMARY KEY DEFAULT NEWID(),
        DuAnId        uniqueidentifier NOT NULL,
        NguoiBaoCaoId uniqueidentifier NULL,                 -- TAIKHOAN.Id người được chủ trì phân báo cáo (NULL = theo fallback)
        ThuNhac       tinyint NOT NULL CONSTRAINT DF_DUAN_BAOCAO_CAUHINH_Thu DEFAULT 6,   -- 2=T2..6=T6, 7=T7, 1=CN (mặc định T6)
        GioNhac       tinyint NOT NULL CONSTRAINT DF_DUAN_BAOCAO_CAUHINH_Gio DEFAULT 8,   -- giờ trong ngày 0..23
        Bat           bit NOT NULL CONSTRAINT DF_DUAN_BAOCAO_CAUHINH_Bat DEFAULT 1,       -- 1 bật nhắc, 0 tắt
        NgaySua       datetime NULL,
        NguoiSua      varchar(256) NULL,
        CONSTRAINT UQ_DUAN_BAOCAO_CAUHINH_DuAn UNIQUE (DuAnId)
    );
END
GO
IF OBJECT_ID('dbo.DUAN_BAOCAO_CAUHINH_LS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_BAOCAO_CAUHINH_LS (
        Id            uniqueidentifier NOT NULL CONSTRAINT PK_DUAN_BAOCAO_CAUHINH_LS PRIMARY KEY DEFAULT NEWID(),
        DuAnId        uniqueidentifier NOT NULL,
        NguoiBaoCaoId uniqueidentifier NULL,
        ThuNhac       tinyint NULL,
        GioNhac       tinyint NULL,
        Bat           bit NULL,
        HanhDong      varchar(20) NULL,       -- LUU
        NgayGhi       datetime NOT NULL CONSTRAINT DF_DUAN_BAOCAO_CAUHINH_LS_Ngay DEFAULT GETDATE(),
        NguoiGhi      varchar(256) NULL
    );
END
GO

/* 2) FUNCTION — người PHỤ TRÁCH báo cáo đã GIẢI chuỗi fallback (trả TAIKHOAN.Id):
      người được phân (còn hiệu lực) → 1 quản lý chấm công có tài khoản → chủ trì */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_BaoCao_NguoiPhuTrach (@DuAnId uniqueidentifier)
RETURNS uniqueidentifier
AS
BEGIN
    DECLARE @Nguoi uniqueidentifier;

    -- (1) người được chủ trì phân, nếu tài khoản còn hiệu lực
    SELECT @Nguoi = c.NguoiBaoCaoId
    FROM dbo.DUAN_BAOCAO_CAUHINH c
    JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiBaoCaoId AND ISNULL(t.IsDeleted, 0) = 0
    WHERE c.DuAnId = @DuAnId AND c.NguoiBaoCaoId IS NOT NULL;
    IF @Nguoi IS NOT NULL RETURN @Nguoi;

    -- (2) một quản lý chấm công CÓ TÀI KHOẢN (Quyen có bit chấm/điểm danh = 2), sớm nhất
    SELECT TOP 1 @Nguoi = t.Id
    FROM dbo.CL_CHAMNHANH_QUANLY q
    JOIN dbo.TAIKHOAN t ON t.NhanSuId = q.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
    WHERE q.DuAnId = @DuAnId AND q.TrangThai = 1 AND (q.Quyen & 2) > 0
    ORDER BY q.NgayCap;
    IF @Nguoi IS NOT NULL RETURN @Nguoi;

    -- (3) người chủ trì dự án
    SELECT @Nguoi = NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
    RETURN @Nguoi;
END
GO

/* 3) SP CẤU HÌNH — DOC (đọc + ứng viên) / LUU (chỉ chủ trì / ceo).
      @iJson: { DuAnId, NguoiBaoCaoId?, ThuNhac?, GioNhac?, Bat? } */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_BaoCao_CauHinh
    @iUserName varchar(256),
    @iThaoTac  varchar(20),
    @iJson     nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @DuAnId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier);
    IF @DuAnId IS NULL BEGIN RAISERROR(N'Thiếu DuAnId.', 16, 1); RETURN; END

    DECLARE @LaChuTri bit = ISNULL(dbo.fn_DUAN_LaChuTri(@iUserName, @DuAnId), 0),
            @LaCeo    bit = ISNULL(dbo.fn_HT_LaCeo(@iUserName), 0);
    DECLARE @CoSua bit = CASE WHEN @LaChuTri = 1 OR @LaCeo = 1 THEN 1 ELSE 0 END;

    IF @iThaoTac = 'LUU'
    BEGIN
        IF @CoSua = 0 BEGIN RAISERROR(N'Chỉ người chủ trì dự án hoặc CEO được cấu hình người báo cáo.', 16, 1); RETURN; END

        DECLARE @NguoiBC uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.NguoiBaoCaoId') AS uniqueidentifier),
                @Thu tinyint = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.ThuNhac') AS tinyint), 6),
                @Gio tinyint = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.GioNhac') AS tinyint), 8),
                @Bat bit     = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Bat') AS bit), 1);
        IF @Thu NOT IN (1,2,3,4,5,6,7) SET @Thu = 6;
        IF @Gio > 23 SET @Gio = 8;

        IF EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_CAUHINH WHERE DuAnId = @DuAnId)
            UPDATE dbo.DUAN_BAOCAO_CAUHINH
               SET NguoiBaoCaoId = @NguoiBC, ThuNhac = @Thu, GioNhac = @Gio, Bat = @Bat,
                   NgaySua = GETDATE(), NguoiSua = @iUserName
             WHERE DuAnId = @DuAnId;
        ELSE
            INSERT dbo.DUAN_BAOCAO_CAUHINH (DuAnId, NguoiBaoCaoId, ThuNhac, GioNhac, Bat, NgaySua, NguoiSua)
            VALUES (@DuAnId, @NguoiBC, @Thu, @Gio, @Bat, GETDATE(), @iUserName);

        INSERT dbo.DUAN_BAOCAO_CAUHINH_LS (DuAnId, NguoiBaoCaoId, ThuNhac, GioNhac, Bat, HanhDong, NguoiGhi)
        VALUES (@DuAnId, @NguoiBC, @Thu, @Gio, @Bat, 'LUU', @iUserName);
    END

    -- DOC (luôn trả về sau khi đọc/ghi)
    DECLARE @PhuTrach uniqueidentifier = dbo.fn_DUAN_BaoCao_NguoiPhuTrach(@DuAnId);
    SELECT TOP 1
           @DuAnId AS DuAnId, c.NguoiBaoCaoId,
           (SELECT TOP 1 ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot,N'')+N' '+ISNULL(t.Ten,N''))),N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = c.NguoiBaoCaoId) AS NguoiBaoCaoTen,
           ISNULL(c.ThuNhac, 6) AS ThuNhac, ISNULL(c.GioNhac, 8) AS GioNhac, ISNULL(c.Bat, 1) AS Bat,
           @CoSua AS CoSua,
           @PhuTrach AS NguoiPhuTrachId,
           (SELECT TOP 1 ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot,N'')+N' '+ISNULL(t.Ten,N''))),N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = @PhuTrach) AS NguoiPhuTrachTen,
           CASE WHEN c.NguoiBaoCaoId IS NOT NULL THEN 'PHANCONG'
                WHEN @PhuTrach = (SELECT NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId) THEN 'CHUTRI'
                ELSE 'CHAMCONG' END AS Nguon
    FROM (SELECT @DuAnId AS DuAnId) d
    LEFT JOIN dbo.DUAN_BAOCAO_CAUHINH c ON c.DuAnId = d.DuAnId;

    -- ứng viên có thể chọn làm người báo cáo (chủ trì + quản lý chấm công + thành viên dự án) — tài khoản còn hiệu lực
    SELECT DISTINCT Tk AS Id, Ten, Vai FROM (
        SELECT t.Id AS Tk, ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot,N'')+N' '+ISNULL(t.Ten,N''))),N''), t.UserName) AS Ten, N'Chủ trì' AS Vai, 1 AS Uu
        FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId AND ISNULL(t.IsDeleted,0)=0
        WHERE d.Id = @DuAnId
        UNION ALL
        SELECT t.Id, ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot,N'')+N' '+ISNULL(t.Ten,N''))),N''), t.UserName), N'Quản lý chấm công', 2
        FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN t ON t.NhanSuId = q.NhanSuId AND ISNULL(t.IsDeleted,0)=0
        WHERE q.DuAnId = @DuAnId AND q.TrangThai = 1 AND (q.Quyen & 2) > 0
        UNION ALL
        SELECT t.Id, ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot,N'')+N' '+ISNULL(t.Ten,N''))),N''), t.UserName), N'Thành viên', 3
        FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p JOIN dbo.TAIKHOAN t ON t.Id = p.NhanSuId AND ISNULL(t.IsDeleted,0)=0
        WHERE p.DuAnId = @DuAnId AND ISNULL(p.IsDeleted,0)=0
    ) x
    ORDER BY Vai;
END
GO

/* 4) SP JOB — nhắc TUẦN tự động (gọi hằng giờ bởi ChuaChiScheduler, guard BaoCaoTuan:Bat).
      Mỗi dự án đang thực hiện + Bat=1: nếu đã tới thời điểm nhắc (thứ/giờ) của TUẦN hiện tại,
      chưa có báo cáo TUẦN tuần này, và chưa có lời nhắc tuần này đang mở → tạo HT_HOATDONG VIEC
      giao người phụ trách (fn_DUAN_BaoCao_NguoiPhuTrach). Chống trùng theo TieuDe tuần.  */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_BaoCao_NhacTuan
    @iBayGio datetime = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now datetime = ISNULL(@iBayGio, GETDATE());
    DECLARE @Today date = CAST(@Now AS date);
    -- thứ Hai đầu tuần (độc lập @@DATEFIRST): 0=T2..6=CN
    DECLARE @Dow int = (DATEPART(WEEKDAY, @Today) + @@DATEFIRST - 2) % 7;
    DECLARE @Monday date = DATEADD(DAY, -@Dow, @Today);
    DECLARE @Label varchar(20) = CAST(DATEPART(ISO_WEEK, @Monday) AS varchar(2)) + '/' + CAST(YEAR(DATEADD(DAY, 3, @Monday)) AS varchar(4));
    DECLARE @TieuDe nvarchar(300) = N'Lập báo cáo tuần ' + @Label;
    DECLARE @HanXuLy datetime = DATEADD(DAY, 6, CAST(@Monday AS datetime));   -- cuối tuần (CN)

    ;WITH da AS (
        SELECT d.Id AS DuAnId, d.MaDuAn, d.TenDuAn,
               ISNULL(c.ThuNhac, 6) AS ThuNhac, ISNULL(c.GioNhac, 8) AS GioNhac
        FROM dbo.DUAN_QUANLYDUAN d
        LEFT JOIN dbo.DUAN_BAOCAO_CAUHINH c ON c.DuAnId = d.Id
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND ISNULL(c.Bat, 1) = 1
          AND ISNULL(d.TrangThaiDuAnId, 0) <> 6                 -- 6 = Hoàn thành
          AND (d.ThoiGianKetThuc IS NULL OR d.ThoiGianKetThuc >= @Today)   -- chưa kết thúc
    )
    INSERT dbo.HT_HOATDONG (RefType, RefId, RefTen, RefUrl, Loai, TieuDe, NoiDung, HanXuLy, NguoiDuocGiaoId, TrangThai, NgayTao, NguoiTao)
    SELECT 'DUAN_BAOCAO_NHAC', da.DuAnId,
           LEFT(ISNULL(da.MaDuAn + N' · ', N'') + ISNULL(da.TenDuAn, N''), 500),
           '/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(da.DuAnId AS varchar(36))) + '&tab=baocao',
           'VIEC', @TieuDe,
           N'Dự án chưa có báo cáo tuần ' + @Label + N'. Mở dự án › tab «Báo cáo & Thống kê» để lập và gửi báo cáo.',
           @HanXuLy, dbo.fn_DUAN_BaoCao_NguoiPhuTrach(da.DuAnId), 1, @Now, N'[hệ thống]'
    FROM da
    WHERE dbo.fn_DUAN_BaoCao_NguoiPhuTrach(da.DuAnId) IS NOT NULL
      -- đã tới thời điểm nhắc của tuần này (thứ + giờ cấu hình)
      AND @Now >= DATEADD(HOUR, da.GioNhac, DATEADD(DAY, CASE WHEN da.ThuNhac = 1 THEN 6 ELSE da.ThuNhac - 2 END, CAST(@Monday AS datetime)))
      -- chưa có báo cáo TUẦN tuần này (Loai TUAN hoặc cũ NULL, đã gửi)
      AND NOT EXISTS (
            SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b
            WHERE b.DuAnId = da.DuAnId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1
              AND ISNULL(b.Loai, 'TUAN') = 'TUAN'
              AND ISNULL(b.DenNgay, CAST(b.NgayTao AS date)) >= @Monday)
      -- chưa có lời nhắc tuần này đang mở (chống trùng)
      AND NOT EXISTS (
            SELECT 1 FROM dbo.HT_HOATDONG h
            WHERE h.RefType = 'DUAN_BAOCAO_NHAC' AND h.RefId = da.DuAnId
              AND h.Loai = 'VIEC' AND ISNULL(h.IsDeleted, 0) = 0 AND h.TrangThai = 1
              AND h.TieuDe = @TieuDe);

    SELECT @@ROWCOUNT AS SoNhacMoi, @Label AS Tuan;
END
GO
