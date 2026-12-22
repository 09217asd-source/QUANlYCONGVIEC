/* =====================================================================================
   04/12/2026 — «Theo dõi phân công» (hình Drive #180 THEO DOI PHAN CONG CV): mỗi dòng một dự án —
   tên DA, CĐT, tình trạng (đang làm / bảo hành / duy trì / hoàn tất), start/stop, R&D (chủ trì), coder chính,
   giờ công cả năm + từng tháng (giờ THỰC TẾ từ dòng chi tiết công việc, cùng nguồn màn Điều phối nguồn lực).
   SP MỚI chỉ đọc. Chạy giống hệt trên DEV và PROD.
   Phạm vi: quản trị (fn_QCV_LaQuanTri) thấy mọi dự án; người khác thấy dự án mình chủ trì / được phân công / có việc.
   @iJson: {Nam, TinhTrang: DANGLAM|BAOHANH|DUYTRI|HOANTAT|'' , CoGio: 1 = chỉ dự án có giờ trong năm}
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TheoDoiPhanCong
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Nam int = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS int), YEAR(GETDATE())),
            @Tt varchar(10) = UPPER(ISNULL(JSON_VALUE(@iJson, '$.TinhTrang'), '')),
            @CoGio bit = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.CoGio') AS bit), 0),
            @Toi uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0),
            @QT bit = dbo.fn_QCV_LaQuanTri(@iUserName),
            @Hom date = CAST(GETDATE() AS date);
    DECLARE @Tu date = DATEFROMPARTS(@Nam, 1, 1), @Den date = DATEFROMPARTS(@Nam + 1, 1, 1);

    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.ChuDauTuId, d.NguoiChuTriId,
           Bd = COALESCE(d.ThoiGianBatDau, d.NgayBatDau), Kt = d.ThoiGianKetThuc,
           TinhTrang = CASE WHEN ISNULL(g.Ma, '') = 'GD05' OR ISNULL(d.TienDo, 0) >= 100 THEN 'HOANTAT'
                            WHEN ISNULL(g.Ma, '') = 'GD04' THEN 'DUYTRI'
                            WHEN d.BaoHanh_TuNgay <= @Hom AND d.BaoHanh_DenNgay >= @Hom THEN 'BAOHANH'
                            ELSE 'DANGLAM' END
    INTO #D
    FROM dbo.DUAN_QUANLYDUAN d
    LEFT JOIN dbo.DM_GIAIDOANDUAN g ON g.Id = d.GiaiDoanId
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND (@QT = 1 OR d.NguoiChuTriId = @Toi
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = d.Id AND p.NhanSuId = @Toi AND ISNULL(p.IsDeleted, 0) = 0)
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = d.Id AND c.NguoiThucHienId = @Toi AND ISNULL(c.IsDeleted, 0) = 0));

    -- giờ thực tế trong năm theo dự án × người × tháng
    SELECT c.DuAnId, TaiKhoanId = tk.Id, Thang = MONTH(ct.NgayHoanThanh), Gio = SUM(CAST(ct.SoGioCong AS float))
    INTO #G
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = ct.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
    JOIN #D x ON x.Id = c.DuAnId
    JOIN dbo.TAIKHOAN tk ON tk.UserName = ct.NguoiTao
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0 AND ct.NgayHoanThanh >= @Tu AND ct.NgayHoanThanh < @Den
    GROUP BY c.DuAnId, tk.Id, MONTH(ct.NgayHoanThanh);

    SELECT Id = CAST(x.Id AS varchar(36)), x.MaDuAn, x.TenDuAn, ChuDauTu = cdt.TenToChuc, x.TinhTrang,
           NgayBatDau = x.Bd, NgayKetThuc = x.Kt,
           RnD = NULLIF(LTRIM(ISNULL(ct.HoLot, N'') + N' ' + ISNULL(ct.Ten, N'')), N''),
           CoderChinh = cc.Ten, GioCoderChinh = cc.Gio,
           SoNguoi = (SELECT COUNT(DISTINCT p.NhanSuId) FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = x.Id AND ISNULL(p.IsDeleted, 0) = 0),
           GioKeHoachNam = (SELECT SUM(CAST(ISNULL(c.GioCongDuKien, 0) AS float)) FROM dbo.DUAN_QUANLYCONGVIEC c
                            WHERE c.DuAnId = x.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.DuKienTuNgay >= @Tu AND c.DuKienTuNgay < @Den
                              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)),
           GioNam = ISNULL(t.Tong, 0),
           T1 = ISNULL(t.T1, 0), T2 = ISNULL(t.T2, 0), T3 = ISNULL(t.T3, 0), T4 = ISNULL(t.T4, 0), T5 = ISNULL(t.T5, 0), T6 = ISNULL(t.T6, 0),
           T7 = ISNULL(t.T7, 0), T8 = ISNULL(t.T8, 0), T9 = ISNULL(t.T9, 0), T10 = ISNULL(t.T10, 0), T11 = ISNULL(t.T11, 0), T12 = ISNULL(t.T12, 0)
    INTO #KQ
    FROM #D x
    LEFT JOIN dbo.DM_CHUDAUTU cdt ON cdt.Id = x.ChuDauTuId
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = x.NguoiChuTriId
    OUTER APPLY (SELECT TOP 1 Ten = ISNULL(NULLIF(LTRIM(ISNULL(t2.HoLot, N'') + N' ' + ISNULL(t2.Ten, N'')), N''), t2.UserName), Gio = SUM(g.Gio)
                 FROM #G g JOIN dbo.TAIKHOAN t2 ON t2.Id = g.TaiKhoanId WHERE g.DuAnId = x.Id
                 GROUP BY t2.Id, t2.HoLot, t2.Ten, t2.UserName ORDER BY SUM(g.Gio) DESC) cc
    OUTER APPLY (SELECT Tong = SUM(Gio),
                        T1 = SUM(CASE WHEN Thang = 1 THEN Gio END), T2 = SUM(CASE WHEN Thang = 2 THEN Gio END), T3 = SUM(CASE WHEN Thang = 3 THEN Gio END),
                        T4 = SUM(CASE WHEN Thang = 4 THEN Gio END), T5 = SUM(CASE WHEN Thang = 5 THEN Gio END), T6 = SUM(CASE WHEN Thang = 6 THEN Gio END),
                        T7 = SUM(CASE WHEN Thang = 7 THEN Gio END), T8 = SUM(CASE WHEN Thang = 8 THEN Gio END), T9 = SUM(CASE WHEN Thang = 9 THEN Gio END),
                        T10 = SUM(CASE WHEN Thang = 10 THEN Gio END), T11 = SUM(CASE WHEN Thang = 11 THEN Gio END), T12 = SUM(CASE WHEN Thang = 12 THEN Gio END)
                 FROM #G g WHERE g.DuAnId = x.Id) t
    WHERE (@Tt = '' OR x.TinhTrang = @Tt) AND (@CoGio = 0 OR ISNULL(t.Tong, 0) > 0);

    -- 0: dự án (nhiều giờ trước)
    SELECT * FROM #KQ ORDER BY GioNam DESC, TenDuAn;
    -- 1: tổng theo tình trạng (trên toàn phạm vi, không theo bộ lọc tình trạng) + tổng giờ từng tháng của danh sách
    SELECT DangLam = SUM(CASE WHEN TinhTrang = 'DANGLAM' THEN 1 ELSE 0 END), BaoHanh = SUM(CASE WHEN TinhTrang = 'BAOHANH' THEN 1 ELSE 0 END),
           DuyTri = SUM(CASE WHEN TinhTrang = 'DUYTRI' THEN 1 ELSE 0 END), HoanTat = SUM(CASE WHEN TinhTrang = 'HOANTAT' THEN 1 ELSE 0 END), Tong = COUNT(*)
    FROM #D;
    SELECT Nam = @Nam, GioNam = ISNULL(SUM(GioNam), 0), GioKeHoachNam = ISNULL(SUM(GioKeHoachNam), 0),
           T1 = SUM(T1), T2 = SUM(T2), T3 = SUM(T3), T4 = SUM(T4), T5 = SUM(T5), T6 = SUM(T6), T7 = SUM(T7), T8 = SUM(T8), T9 = SUM(T9), T10 = SUM(T10), T11 = SUM(T11), T12 = SUM(T12)
    FROM #KQ;
END
GO
