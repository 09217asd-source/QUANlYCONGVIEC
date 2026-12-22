/* =====================================================================================
   04/12/2026 — «Chi tiết công việc theo nhóm việc» (hình Drive «smartbee NV 2 chi tiet», «smartbee NV-CN- chi tiet»):
   - Theo dự án ({DuAnId}): nhóm việc (việc cha → «nhóm công việc» trong giai đoạn → giai đoạn) → từng việc lá; nhân sự chính (người thực hiện) / hỗ trợ (người kiểm tra);
     khối lượng (giờ dự kiến) và %; tình trạng hoàn thành / còn hạn / sắp trễ hạn / trễ hạn.
   - Theo cá nhân ({TaiKhoanId?, TuNgay, DenNgay}): việc của người (việc hoàn thành trong kỳ + việc đang mở) gộp theo nhóm việc.
   SP MỚI chỉ đọc. Chạy giống hệt trên DEV và PROD. Quy ước hạn như sp_QCV_DienBienViec.
   Phạm vi: theo dự án — quản trị, hoặc người chủ trì / được phân công / có việc trong dự án; theo cá nhân — chính mình, quản trị chọn người khác.
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_ChiTietNhomViec
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Hom date = CAST(GETDATE() AS date),
            @QT bit = dbo.fn_QCV_LaQuanTri(@iUserName),
            @Toi uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0),
            @DuAn uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier),
            @Chon uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.TaiKhoanId') AS uniqueidentifier);
    DECLARE @Tu date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS date), DATEFROMPARTS(YEAR(@Hom), MONTH(@Hom), 1)),
            @Den date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS date), @Hom);
    DECLARE @Tk uniqueidentifier = CASE WHEN @Chon IS NOT NULL AND @QT = 1 THEN @Chon ELSE @Toi END;

    IF @DuAn IS NOT NULL AND @QT = 0
       AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAn AND d.NguoiChuTriId = @Toi)
       AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @DuAn AND p.NhanSuId = @Toi AND ISNULL(p.IsDeleted, 0) = 0)
       AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = @DuAn AND c.NguoiThucHienId = @Toi AND ISNULL(c.IsDeleted, 0) = 0)
    BEGIN ;THROW 51401, N'Bạn không tham gia dự án này.', 1; END

    SELECT Id = CAST(c.Id AS varchar(36)), c.TenCongViec,
           NhomId = CAST(COALESCE(c.ParentId, c.CongViecGiaiDoanId, c.GiaiDoanId) AS varchar(36)),
           NhomViec = COALESCE(NULLIF(LTRIM(p.TenCongViec), N''), NULLIF(LTRIM(m.TenGoi), N''), NULLIF(LTRIM(gd.TenGoi), N''), N'(Chưa phân nhóm)'),
           DuAnId = CAST(c.DuAnId AS varchar(36)), da.TenDuAn,
           Chinh = NULLIF(LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')), N''), ChinhUser = t.UserName,
           HoTro = NULLIF(LTRIM(ISNULL(k.HoLot, N'') + N' ' + ISNULL(k.Ten, N'')), N''),
           KhoiLuong = CAST(ISNULL(c.GioCongDuKien, 0) AS float),
           Han = CAST(c.DuKienDenNgay AS date), NgayHoanThanh = CAST(c.NgayHoanThanh AS date),
           TinhTrang = CASE WHEN c.TrangThaiId = 6 THEN 'XONG'
                            WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) < @Hom THEN 'TRE'
                            WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) <= DATEADD(DAY, 1, @Hom) THEN 'SAP' ELSE 'CON' END
    INTO #V
    FROM dbo.DUAN_QUANLYCONGVIEC c
    LEFT JOIN dbo.DUAN_QUANLYCONGVIEC p ON p.Id = c.ParentId
    LEFT JOIN dbo.DM_CONGVIECTRONGGIAIDOAN m ON m.Id = c.CongViecGiaiDoanId
    LEFT JOIN dbo.DM_GIAIDOANDUAN gd ON gd.Id = c.GiaiDoanId
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId
    LEFT JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiThucHienId
    LEFT JOIN dbo.TAIKHOAN k ON k.Id = c.NguoiKiemTraId
    WHERE ISNULL(c.IsDeleted, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)
      AND (   (@DuAn IS NOT NULL AND c.DuAnId = @DuAn)
           OR (@DuAn IS NULL AND c.NguoiThucHienId = @Tk
               AND (ISNULL(c.TrangThaiId, 0) <> 6 OR (CAST(c.NgayHoanThanh AS date) BETWEEN @Tu AND @Den))));

    DECLARE @Tong float = NULLIF((SELECT SUM(KhoiLuong) FROM #V), 0);

    -- 0: việc (theo nhóm)
    SELECT v.*, Pt = ROUND(100.0 * v.KhoiLuong / ISNULL(@Tong, 1), 1) FROM #V v ORDER BY v.NhomViec, CASE v.TinhTrang WHEN 'TRE' THEN 0 WHEN 'SAP' THEN 1 WHEN 'CON' THEN 2 ELSE 3 END, v.TenCongViec;
    -- 1: theo nhóm việc × tình trạng (khối lượng giờ, %, số việc)
    SELECT NhomViec, SoViec = COUNT(*), KhoiLuong = SUM(KhoiLuong), Pt = ROUND(100.0 * SUM(KhoiLuong) / ISNULL(@Tong, 1), 1),
           NguoiChinh = (SELECT TOP 1 x.Chinh FROM #V x WHERE x.NhomViec = v.NhomViec AND x.Chinh IS NOT NULL GROUP BY x.Chinh ORDER BY SUM(x.KhoiLuong) DESC, COUNT(*) DESC),
           XongKl = SUM(CASE WHEN TinhTrang = 'XONG' THEN KhoiLuong ELSE 0 END), XongSo = SUM(CASE WHEN TinhTrang = 'XONG' THEN 1 ELSE 0 END),
           ConKl = SUM(CASE WHEN TinhTrang = 'CON' THEN KhoiLuong ELSE 0 END), ConSo = SUM(CASE WHEN TinhTrang = 'CON' THEN 1 ELSE 0 END),
           SapKl = SUM(CASE WHEN TinhTrang = 'SAP' THEN KhoiLuong ELSE 0 END), SapSo = SUM(CASE WHEN TinhTrang = 'SAP' THEN 1 ELSE 0 END),
           TreKl = SUM(CASE WHEN TinhTrang = 'TRE' THEN KhoiLuong ELSE 0 END), TreSo = SUM(CASE WHEN TinhTrang = 'TRE' THEN 1 ELSE 0 END)
    FROM #V v GROUP BY NhomViec ORDER BY SUM(KhoiLuong) DESC, NhomViec;
    -- 2: đầu
    SELECT TuNgay = @Tu, DenNgay = @Den, TongKhoiLuong = ISNULL(@Tong, 0), SoViec = (SELECT COUNT(*) FROM #V),
           TenDuAn = (SELECT TenDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAn),
           TienDoDuAn = (SELECT TienDo FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAn),
           Nguoi = CASE WHEN @DuAn IS NULL THEN (SELECT NULLIF(LTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N'')), N'') FROM dbo.TAIKHOAN WHERE Id = @Tk) END;
END
GO
