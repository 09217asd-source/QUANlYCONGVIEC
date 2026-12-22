/* =====================================================================================
   04/12/2026 — «Dự án của tôi» (hình Drive #9/#10 «BC cá nhân-3/4»: DA chủ trì · DA có tham gia · DA đang duy trì,
   thẻ dự án có bắt đầu/kết thúc, thành viên, tiến độ giờ; «DA hoàn thành x/y»).
   SP MỚI chỉ đọc. Chạy giống hệt trên DEV và PROD.
   - Chủ trì   : DUAN_QUANLYDUAN.NguoiChuTriId = tài khoản
   - Tham gia  : có trong DUAN_QUANLYDUAN_PHANCONGNHANSU (NhanSuId = TAIKHOAN.Id) hoặc có việc NguoiThucHienId = tài khoản
   - Duy trì   : (chủ trì hoặc tham gia) VÀ dự án ở giai đoạn «Bảo trì» (DM_GIAIDOANDUAN.Ma = 'GD04') hoặc đang trong thời gian bảo hành
   - Hoàn thành: giai đoạn «Hoàn tất» (Ma = 'GD05') hoặc TienDo >= 100
   Mặc định là người đăng nhập; quản trị (fn_QCV_LaQuanTri) truyền TaiKhoanId để xem người khác.
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DuAnCuaToi
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Toi uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0),
            @Chon uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.TaiKhoanId') AS uniqueidentifier),
            @Hom date = CAST(GETDATE() AS date);
    DECLARE @Tk uniqueidentifier = CASE WHEN @Chon IS NOT NULL AND dbo.fn_QCV_LaQuanTri(@iUserName) = 1 THEN @Chon ELSE @Toi END;

    SELECT d.Id,
           LaChuTri = CAST(CASE WHEN d.NguoiChuTriId = @Tk THEN 1 ELSE 0 END AS bit),
           LaThanhVien = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = d.Id AND p.NhanSuId = @Tk AND ISNULL(p.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS bit),
           CoViec = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = d.Id AND c.NguoiThucHienId = @Tk AND ISNULL(c.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS bit)
    INTO #D
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND @Tk IS NOT NULL
      AND (d.NguoiChuTriId = @Tk
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = d.Id AND p.NhanSuId = @Tk AND ISNULL(p.IsDeleted, 0) = 0)
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = d.Id AND c.NguoiThucHienId = @Tk AND ISNULL(c.IsDeleted, 0) = 0));

    SELECT Id = CAST(d.Id AS varchar(36)), d.MaDuAn, d.TenDuAn,
           NhomVaiTro = CASE WHEN g.Ma = 'GD04' OR (d.BaoHanh_TuNgay <= @Hom AND d.BaoHanh_DenNgay >= @Hom) THEN 'DUYTRI'
                             WHEN x.LaChuTri = 1 THEN 'CHUTRI' ELSE 'THAMGIA' END,
           x.LaChuTri, x.LaThanhVien, x.CoViec,
           NgayBatDau = COALESCE(d.ThoiGianBatDau, d.NgayBatDau), NgayKetThuc = d.ThoiGianKetThuc,
           TienDo = ISNULL(d.TienDo, 0), GiaiDoan = g.TenGoi,
           HoanThanh = CAST(CASE WHEN ISNULL(g.Ma, '') = 'GD05' OR ISNULL(d.TienDo, 0) >= 100 THEN 1 ELSE 0 END AS bit),
           TreHan = CAST(CASE WHEN d.ThoiGianKetThuc < @Hom AND ISNULL(g.Ma, '') <> 'GD05' AND ISNULL(d.TienDo, 0) < 100 AND ISNULL(g.Ma, '') <> 'GD04' THEN 1 ELSE 0 END AS bit),
           ChuTri = NULLIF(LTRIM(ISNULL(ct.HoLot, N'') + N' ' + ISNULL(ct.Ten, N'')), N''),
           GioKeHoach = ISNULL(v.GioKH, 0), GioHoanThanh = ISNULL(v.GioXong, 0),
           SoViec = ISNULL(v.SoViec, 0), SoViecXong = ISNULL(v.SoXong, 0),
           SoViecCuaToi = ISNULL(v.SoCuaToi, 0), SoViecCuaToiXong = ISNULL(v.SoCuaToiXong, 0),
           SoThanhVien = ISNULL(tv.SoTv, 0), ThanhVien = tv.Ten
    INTO #KQ
    FROM #D x
    JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id
    LEFT JOIN dbo.DM_GIAIDOANDUAN g ON g.Id = d.GiaiDoanId
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = d.NguoiChuTriId
    OUTER APPLY (
        SELECT GioKH = SUM(CAST(ISNULL(c.GioCongDuKien, 0) AS float)),
               GioXong = SUM(CASE WHEN c.TrangThaiId = 6 THEN CAST(COALESCE(c.SoGioCong, c.SoGioThucTe, c.GioCongDuKien, 0) AS float) ELSE 0 END),
               SoViec = COUNT(*), SoXong = SUM(CASE WHEN c.TrangThaiId = 6 THEN 1 ELSE 0 END),
               SoCuaToi = SUM(CASE WHEN c.NguoiThucHienId = @Tk THEN 1 ELSE 0 END),
               SoCuaToiXong = SUM(CASE WHEN c.NguoiThucHienId = @Tk AND c.TrangThaiId = 6 THEN 1 ELSE 0 END)
        FROM dbo.DUAN_QUANLYCONGVIEC c
        WHERE c.DuAnId = d.Id AND ISNULL(c.IsDeleted, 0) = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)
    ) v
    OUTER APPLY (
        SELECT SoTv = COUNT(*),
               Ten = STRING_AGG(CAST(ISNULL(NULLIF(LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')), N''), t.UserName) AS nvarchar(max)), N'|')
        FROM (SELECT DISTINCT p.NhanSuId FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = d.Id AND ISNULL(p.IsDeleted, 0) = 0) p
        JOIN dbo.TAIKHOAN t ON t.Id = p.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
    ) tv;

    -- 0: dự án (đang chạy trước, mới nhất trước)
    SELECT * FROM #KQ ORDER BY HoanThanh, NgayKetThuc DESC, TenDuAn;
    -- 1: tổng hợp
    SELECT Tong = COUNT(*), HoanThanh = ISNULL(SUM(CAST(HoanThanh AS int)), 0),
           ChuTri = ISNULL(SUM(CASE WHEN NhomVaiTro = 'CHUTRI' THEN 1 ELSE 0 END), 0),
           ThamGia = ISNULL(SUM(CASE WHEN NhomVaiTro = 'THAMGIA' THEN 1 ELSE 0 END), 0),
           DuyTri = ISNULL(SUM(CASE WHEN NhomVaiTro = 'DUYTRI' THEN 1 ELSE 0 END), 0),
           TreHan = ISNULL(SUM(CAST(TreHan AS int)), 0),
           GioKeHoach = ISNULL(SUM(GioKeHoach), 0), GioHoanThanh = ISNULL(SUM(GioHoanThanh), 0)
    FROM #KQ;
    -- 2: người được xem
    SELECT TaiKhoanId = CAST(t.Id AS varchar(36)), t.UserName, HoTen = NULLIF(LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')), N'')
    FROM dbo.TAIKHOAN t WHERE t.Id = @Tk;
END
GO
