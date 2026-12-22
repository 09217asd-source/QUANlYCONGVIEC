/* =====================================================================================
   04/12/2026 — «Công việc theo dự án» (hình «BC cá nhân-5»: lưới nhóm theo dự án — Công việc · Ngày bắt đầu · kết thúc · hoàn thành ·
   Phân công · Phụ trách · SL · Giờ công · %; bộ lọc Tháng này / Quý này / Năm nay + Việc của tôi / Tôi chủ trì / Việc cả phòng).
   SP MỚI CHỈ ĐỌC. Chạy giống hệt trên DEV và PROD. Quyền: XEM «Báo cáo công việc cá nhân» (BE).
   @iJson: {TuNgay, DenNgay, PhamVi: TOI (việc tôi thực hiện) | CHUTRI (việc của dự án tôi chủ trì) | PHONG (việc của người cùng phòng), TaiKhoanId (quản trị xem người khác)}
   Lấy việc lá có hạn hoặc hoàn thành trong kỳ. Phân công = người giao (NguoiTao); Phụ trách = người thực hiện; SL = số lượt cập nhật kết quả (việc con / việc lá = 1).
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_BaoCaoViecTheoDuAn
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Hom date = CAST(GETDATE() AS date), @QT bit = dbo.fn_QCV_LaQuanTri(@iUserName),
            @Toi uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0),
            @Chon uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.TaiKhoanId') AS uniqueidentifier),
            @PhamVi varchar(10) = UPPER(ISNULL(NULLIF(JSON_VALUE(@iJson, '$.PhamVi'), ''), 'TOI'));
    DECLARE @Tu date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS date), DATEFROMPARTS(YEAR(@Hom), MONTH(@Hom), 1)),
            @Den date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS date), EOMONTH(@Hom));
    DECLARE @Tk uniqueidentifier = CASE WHEN @Chon IS NOT NULL AND @QT = 1 THEN @Chon ELSE @Toi END;
    DECLARE @Pb uniqueidentifier = (SELECT PhongBanId FROM dbo.TAIKHOAN WHERE Id = @Tk);
    IF @PhamVi NOT IN ('TOI', 'CHUTRI', 'PHONG') SET @PhamVi = 'TOI';

    SELECT TOP 3000 Id = CAST(c.Id AS varchar(36)), c.TenCongViec, DuAnId = CAST(c.DuAnId AS varchar(36)),
           DuAn = ISNULL(da.TenDuAn, N'(Không thuộc dự án)') + ISNULL(N' [' + NULLIF(da.MaDuAn, N'') + N']', N''),
           NgayBatDau = CAST(COALESCE(c.DuKienTuNgay, c.NgayTao) AS date), NgayKetThuc = CAST(c.DuKienDenNgay AS date), NgayHoanThanh = CAST(c.NgayHoanThanh AS date),
           PhanCong = COALESCE(NULLIF(LTRIM(ISNULL(g.HoLot, N'') + N' ' + ISNULL(g.Ten, N'')), N''), c.NguoiTao),
           PhuTrach = NULLIF(LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')), N''),
           SL = 1, GioCong = CAST(COALESCE(NULLIF(c.SoGioCong, 0), NULLIF(c.SoGioThucTe, 0), c.GioCongDuKien, 0) AS float),
           PhanTram = CAST(CASE WHEN c.TrangThaiId = 6 THEN 100 ELSE ISNULL(c.TienDo, 0) END AS float),
           TinhTrang = CASE WHEN c.TrangThaiId = 6 THEN 'XONG' WHEN CAST(c.DuKienDenNgay AS date) < @Hom THEN 'TRE'
                            WHEN CAST(c.DuKienDenNgay AS date) <= DATEADD(DAY, 1, @Hom) THEN 'SAP' ELSE 'DANG' END
    FROM dbo.DUAN_QUANLYCONGVIEC c
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId
    LEFT JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiThucHienId
    LEFT JOIN dbo.TAIKHOAN g ON g.UserName = c.NguoiTao AND ISNULL(g.IsDeleted, 0) = 0
    WHERE ISNULL(c.IsDeleted, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)
      AND (   (c.TrangThaiId = 6 AND CAST(c.NgayHoanThanh AS date) BETWEEN @Tu AND @Den)
           OR (ISNULL(c.TrangThaiId, 0) <> 6 AND CAST(c.DuKienDenNgay AS date) BETWEEN @Tu AND @Den))
      AND (   (@PhamVi = 'TOI' AND c.NguoiThucHienId = @Tk)
           OR (@PhamVi = 'CHUTRI' AND da.NguoiChuTriId = @Tk)
           OR (@PhamVi = 'PHONG' AND @Pb IS NOT NULL AND t.PhongBanId = @Pb AND (@QT = 1 OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN m WHERE m.Id = @Toi AND m.PhongBanId = @Pb))))
    ORDER BY DuAn, CAST(COALESCE(c.DuKienTuNgay, c.NgayTao) AS date), c.TenCongViec;
    SELECT TuNgay = @Tu, DenNgay = @Den, PhamVi = @PhamVi, PhongBan = (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @Pb),
           Nguoi = (SELECT NULLIF(LTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N'')), N'') FROM dbo.TAIKHOAN WHERE Id = @Tk);
END
GO
