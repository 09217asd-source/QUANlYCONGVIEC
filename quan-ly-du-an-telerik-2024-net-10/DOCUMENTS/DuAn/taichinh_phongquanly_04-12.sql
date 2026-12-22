/* 04/12/2026 — Tài chính cá nhân › «Phòng quản lý» (hình Hiday «thể hiện cho các cá nhân (thực hiện + quản lý)»)
   Biểu đồ từng người trong phòng: Tổng việc kế hoạch (cột), việc đã hoàn thành (phần đậm), mức thu nhập (đường, triệu đồng).
   CHỈ ĐỌC. Chạy y hệt trên DEV và PROD (CREATE OR ALTER, không đụng bảng).
   @iXemThuNhap = 1 khi người xem có quyền xem tài chính người khác (BE quyết định) — không có thì ThuNhap = NULL.
   Việc = việc lá (không có việc con) giao cho người đó, hạn dự kiến trong năm; hoàn thành = TrangThaiId 6.
   Thu nhập = tổng TongThuNhap HR_BANGLUONG_THANG trong năm (cùng nguồn sp_TaiChinhCaNhan). */
CREATE OR ALTER PROCEDURE dbo.sp_TaiChinh_PhongQuanLy
    @iTaiKhoanId UNIQUEIDENTIFIER, @iNam INT, @iXemThuNhap BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Pb UNIQUEIDENTIFIER = (SELECT PhongBanId FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId);
    DECLARE @Tu DATE = DATEFROMPARTS(@iNam, 1, 1), @Den DATE = DATEFROMPARTS(@iNam, 12, 31);

    SELECT t.Id TaiKhoanId, t.UserName, NULLIF(LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')), N'') HoTen,
           v.ViecKH, v.ViecXong,
           CASE WHEN @iXemThuNhap = 1 OR t.Id = @iTaiKhoanId THEN l.ThuNhap END ThuNhap,
           CAST(CASE WHEN t.Id = @iTaiKhoanId THEN 1 ELSE 0 END AS BIT) LaToi
    INTO #n
    FROM dbo.TAIKHOAN t
    OUTER APPLY (SELECT COUNT(*) ViecKH, SUM(CASE WHEN c.TrangThaiId = 6 THEN 1 ELSE 0 END) ViecXong
                 FROM dbo.DUAN_QUANLYCONGVIEC c
                 WHERE c.NguoiThucHienId = t.Id AND ISNULL(c.IsDeleted, 0) = 0
                   AND CAST(c.DuKienDenNgay AS DATE) BETWEEN @Tu AND @Den
                   AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)) v
    OUTER APPLY (SELECT SUM(ISNULL(x.TongThuNhap, 0)) ThuNhap
                 FROM (SELECT b.TongThuNhap, ROW_NUMBER() OVER (PARTITION BY b.Thang ORDER BY b.NgayTao DESC) rn
                       FROM dbo.HR_BANGLUONG_THANG b
                       WHERE b.NhanSuId = (SELECT TOP 1 k.NhanSuId FROM dbo.fn_DUAN_TaiKhoanNhanSu() k WHERE k.TaiKhoanId = t.Id)
                         AND b.Nam = @iNam AND ISNULL(b.IsDeleted, 0) = 0) x WHERE x.rn = 1) l
    WHERE @Pb IS NOT NULL AND t.PhongBanId = @Pb AND ISNULL(t.IsDeleted, 0) = 0;

    SELECT (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @Pb) PhongBan, @iNam Nam, @iXemThuNhap XemThuNhap,
           (SELECT COUNT(*) FROM #n WHERE ViecKH > 0 OR ThuNhap > 0) SoNguoi;
    SELECT * FROM #n WHERE ViecKH > 0 OR ISNULL(ThuNhap, 0) > 0 OR LaToi = 1
    ORDER BY ViecKH DESC, UserName;
END
GO
