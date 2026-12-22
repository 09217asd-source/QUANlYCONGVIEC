/* =====================================================================================
   04/12/2026 — «Diễn biến công việc» (hình Drive «smartbee ban CN», «smartbee ban TP-QL-GĐ»): việc đang mở chia 3 tab
   Còn hạn / Sắp trễ hạn / Trễ hạn, mỗi việc một thanh diễn biến (đã trôi bao nhiêu thời gian từ bắt đầu tới hạn).
   SP MỚI chỉ đọc. Chạy giống hệt trên DEV và PROD.
   Quy ước hạn như lưới Phân việc / sp_QCV_TinhTrangPhongBan: trễ = hạn trước hôm nay; sắp trễ = hạn hôm nay hoặc ngày mai; còn lại = còn hạn.
   @iJson: {TaiKhoanId (quản trị xem người khác), PhamVi: 'TOI' | 'PHONG' (phòng của người được xem — chỉ quản trị)}
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DienBienViec
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Hom date = CAST(GETDATE() AS date),
            @QT bit = dbo.fn_QCV_LaQuanTri(@iUserName),
            @Toi uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0),
            @Chon uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.TaiKhoanId') AS uniqueidentifier),
            @PhamVi varchar(10) = UPPER(ISNULL(JSON_VALUE(@iJson, '$.PhamVi'), 'TOI'));
    DECLARE @Tk uniqueidentifier = CASE WHEN @Chon IS NOT NULL AND @QT = 1 THEN @Chon ELSE @Toi END;
    IF @QT = 0 SET @PhamVi = 'TOI';
    DECLARE @Pb uniqueidentifier = (SELECT PhongBanId FROM dbo.TAIKHOAN WHERE Id = @Tk);

    SELECT Id = CAST(c.Id AS varchar(36)), c.TenCongViec, DuAnId = CAST(c.DuAnId AS varchar(36)), da.TenDuAn, da.MaDuAn,
           NguoiThucHien = NULLIF(LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')), N''),
           BatDau = CAST(COALESCE(c.DuKienTuNgay, c.NgayTao) AS date), Han = CAST(c.DuKienDenNgay AS date),
           TienDo = ISNULL(c.TienDo, 0), GioDuKien = c.GioCongDuKien, c.TrangThaiId,
           Nhom = CASE WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) < @Hom THEN 'TRE'
                       WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) <= DATEADD(DAY, 1, @Hom) THEN 'SAP' ELSE 'CON' END,
           SoNgayTre = CASE WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) < @Hom THEN DATEDIFF(DAY, CAST(c.DuKienDenNgay AS date), @Hom) ELSE 0 END,
           -- % thời gian đã trôi (0..100+; > 100 = quá hạn)
           PtThoiGian = CASE WHEN c.DuKienDenNgay IS NULL THEN NULL
                             WHEN DATEDIFF(DAY, CAST(COALESCE(c.DuKienTuNgay, c.NgayTao) AS date), CAST(c.DuKienDenNgay AS date)) <= 0 THEN CASE WHEN CAST(c.DuKienDenNgay AS date) < @Hom THEN 150 ELSE 100 END
                             ELSE ROUND(100.0 * DATEDIFF(DAY, CAST(COALESCE(c.DuKienTuNgay, c.NgayTao) AS date), @Hom)
                                        / DATEDIFF(DAY, CAST(COALESCE(c.DuKienTuNgay, c.NgayTao) AS date), CAST(c.DuKienDenNgay AS date)), 0) END
    INTO #V
    FROM dbo.DUAN_QUANLYCONGVIEC c
    JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiThucHienId
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6
      AND (c.NguoiThucHienId = @Tk OR (@PhamVi = 'PHONG' AND @Pb IS NOT NULL AND t.PhongBanId = @Pb AND ISNULL(t.IsDeleted, 0) = 0))
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0);

    -- 0: việc (trễ nhiều nhất trước, rồi hạn gần nhất)
    SELECT TOP 2000 * FROM #V ORDER BY CASE Nhom WHEN 'TRE' THEN 0 WHEN 'SAP' THEN 1 ELSE 2 END, SoNgayTre DESC, Han, TenCongViec;
    -- 1: đếm
    SELECT ConHan = SUM(CASE WHEN Nhom = 'CON' THEN 1 ELSE 0 END), SapTreHan = SUM(CASE WHEN Nhom = 'SAP' THEN 1 ELSE 0 END),
           TreHan = SUM(CASE WHEN Nhom = 'TRE' THEN 1 ELSE 0 END), Tong = COUNT(*), PhamVi = @PhamVi,
           PhongBan = (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @Pb),
           Nguoi = (SELECT NULLIF(LTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N'')), N'') FROM dbo.TAIKHOAN WHERE Id = @Tk)
    FROM #V;
END
GO
