/* =====================================================================================
   04/12/2026 — «Tình trạng công việc theo phòng ban» (hình Drive «smartbee NV 1 tong hop», «smartbee ban CN»):
   mỗi phòng: nhân sự (số lượng, %), công việc đang mở (khối lượng = số việc, %; giờ dự kiến), còn hạn / sắp trễ hạn / trễ hạn.
   + 1 dòng «Tôi» để so với phòng (giờ thực tế trong kỳ của tôi so với bình quân / cao nhất phòng).
   SP MỚI chỉ đọc. Chạy giống hệt trên DEV và PROD.
   Quy ước hạn (theo lưới Phân việc): trễ hạn = DuKienDenNgay < hôm nay; sắp trễ hạn = hôm nay hoặc ngày mai; còn lại = còn hạn.
   Việc đang mở = việc lá chưa hoàn thành (TrangThaiId <> 6). Phạm vi: quản trị thấy mọi phòng; người khác chỉ phòng của mình.
   @iJson: {TuNgay, DenNgay} — kỳ tính giờ thực tế (mặc định đầu tháng → hôm nay).
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TinhTrangPhongBan
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Hom date = CAST(GETDATE() AS date);
    DECLARE @Tu date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS date), DATEFROMPARTS(YEAR(@Hom), MONTH(@Hom), 1)),
            @Den date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS date), @Hom),
            @QT bit = dbo.fn_QCV_LaQuanTri(@iUserName);
    DECLARE @Toi uniqueidentifier, @PbToi uniqueidentifier;
    SELECT TOP 1 @Toi = Id, @PbToi = PhongBanId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;

    -- tài khoản đang hoạt động theo phòng (trong phạm vi được xem)
    SELECT t.Id, t.PhongBanId INTO #TK
    FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.PhongBanId IS NOT NULL
      AND (@QT = 1 OR t.PhongBanId = @PbToi);

    -- việc lá đang mở của người trong phạm vi
    SELECT tk.PhongBanId, c.NguoiThucHienId, Gio = CAST(ISNULL(c.GioCongDuKien, 0) AS float),
           Han = CASE WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) < @Hom THEN 'TRE'
                      WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) <= DATEADD(DAY, 1, @Hom) THEN 'SAP' ELSE 'CON' END
    INTO #V
    FROM dbo.DUAN_QUANLYCONGVIEC c
    JOIN #TK tk ON tk.Id = c.NguoiThucHienId
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0);

    -- giờ thực tế trong kỳ theo người (dòng chi tiết công việc — cùng nguồn Điều phối nguồn lực)
    SELECT tk.Id, tk.PhongBanId, Gio = SUM(CAST(ct.SoGioCong AS float))
    INTO #G
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    JOIN dbo.TAIKHOAN u ON u.UserName = ct.NguoiTao
    JOIN #TK tk ON tk.Id = u.Id
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0 AND ct.NgayHoanThanh >= @Tu AND ct.NgayHoanThanh < DATEADD(DAY, 1, @Den)
    GROUP BY tk.Id, tk.PhongBanId;

    DECLARE @TongNs float = NULLIF((SELECT COUNT(*) FROM #TK), 0), @TongViec float = NULLIF((SELECT COUNT(*) FROM #V), 0);

    -- 0: theo phòng
    SELECT PhongBanId = CAST(pb.Id AS varchar(36)), PhongBan = pb.TenGoi,
           SoNhanSu = n.Sl, PtNhanSu = ROUND(100.0 * n.Sl / @TongNs, 1),
           SoNguoiCoViec = ISNULL(v.SoNguoi, 0),
           SoViec = ISNULL(v.Sl, 0), PtViec = ROUND(100.0 * ISNULL(v.Sl, 0) / ISNULL(@TongViec, 1), 1), GioDuKien = ISNULL(v.Gio, 0),
           ConHan = ISNULL(v.Con, 0), SapTreHan = ISNULL(v.Sap, 0), TreHan = ISNULL(v.Tre, 0),
           GioThucTe = ISNULL(g.Gio, 0), GioBinhQuan = ROUND(ISNULL(g.Gio, 0) / n.Sl, 1)
    FROM (SELECT PhongBanId, Sl = COUNT(*) FROM #TK GROUP BY PhongBanId) n
    JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
    LEFT JOIN (SELECT PhongBanId, Sl = COUNT(*), SoNguoi = COUNT(DISTINCT NguoiThucHienId), Gio = SUM(Gio),
                      Con = SUM(CASE WHEN Han = 'CON' THEN 1 ELSE 0 END), Sap = SUM(CASE WHEN Han = 'SAP' THEN 1 ELSE 0 END), Tre = SUM(CASE WHEN Han = 'TRE' THEN 1 ELSE 0 END)
               FROM #V GROUP BY PhongBanId) v ON v.PhongBanId = n.PhongBanId
    LEFT JOIN (SELECT PhongBanId, Gio = SUM(Gio) FROM #G GROUP BY PhongBanId) g ON g.PhongBanId = n.PhongBanId
    ORDER BY ISNULL(v.Tre, 0) DESC, ISNULL(v.Sl, 0) DESC, pb.TenGoi;

    -- 1: tôi so với phòng (giờ thực tế trong kỳ)
    SELECT TuNgay = @Tu, DenNgay = @Den,
           PhongBan = (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @PbToi),
           GioCuaToi = ISNULL((SELECT Gio FROM #G WHERE Id = @Toi), 0),
           GioBinhQuanPhong = ROUND(ISNULL((SELECT SUM(Gio) FROM #G WHERE PhongBanId = @PbToi), 0) / NULLIF((SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE PhongBanId = @PbToi AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1), 0), 1),
           GioCaoNhatPhong = ISNULL((SELECT MAX(Gio) FROM #G WHERE PhongBanId = @PbToi), 0),
           ViecTreCuaToi = (SELECT COUNT(*) FROM #V WHERE NguoiThucHienId = @Toi AND Han = 'TRE'),
           ViecSapTreCuaToi = (SELECT COUNT(*) FROM #V WHERE NguoiThucHienId = @Toi AND Han = 'SAP');
END
GO
