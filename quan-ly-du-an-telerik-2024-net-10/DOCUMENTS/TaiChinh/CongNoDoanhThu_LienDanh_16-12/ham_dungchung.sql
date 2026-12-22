/* 16/12/2026 — Công nợ · doanh thu nghiệm thu · liên danh (đặc tả «Cập nhật dự án 4 tab» II.4, IV.1.4)
   Sinh bằng sinh.py từ định nghĩa đang chạy; chỉ đổi cách TÍNH, không đổi bảng / dữ liệu.  DEV ✓ 16/12 · PROD ✓ 16/12 (xem README.md) */
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* Phần của công ty trong hợp đồng liên danh (0–1). Không phải liên danh / chưa khai phần công ty → 1 (như trước). */
CREATE OR ALTER FUNCTION dbo.fn_TC_TyLeCongTy (@DuAnId UNIQUEIDENTIFIER)
RETURNS FLOAT
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGTIN_BOSUNG WHERE DuAnId = @DuAnId AND LaLienDanh = 1) RETURN 1;
    DECLARE @hd FLOAT = (SELECT NULLIF(GiaTriHD, 0) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId), @gt FLOAT, @tl FLOAT;
    SELECT @gt = SUM(GiaTri), @tl = SUM(TyLe) FROM dbo.DUAN_LIENDANH WHERE DuAnId = @DuAnId AND LaCongTy = 1 AND ISNULL(IsDeleted, 0) = 0;
    DECLARE @r FLOAT = CASE WHEN @gt > 0 AND @hd > 0 THEN @gt / @hd WHEN @tl > 0 THEN @tl / 100.0 ELSE 1 END;
    RETURN CASE WHEN @r > 1 THEN 1 ELSE @r END;
END
GO
/* Đợt đã thành công nợ chưa: đã nghiệm thu, hoặc đã xuất hoá đơn / gửi hồ sơ / đề nghị thanh toán. Đến ngày kế hoạch KHÔNG đủ. */
CREATE OR ALTER FUNCTION dbo.fn_TC_DotPhatSinhNo (@DotId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d WHERE d.Id = @DotId
                               AND (d.NgayNghiemThu IS NOT NULL OR d.NgayXuatHoaDon IS NOT NULL OR NULLIF(LTRIM(d.SoHoaDon), N'') IS NOT NULL OR d.DeNghiThanhToanId IS NOT NULL))
                  OR EXISTS (SELECT 1 FROM dbo.TC_THU_THEODOI t WHERE t.DotThanhToanId = @DotId AND ISNULL(t.IsDeleted, 0) = 0 AND (t.NgayGuiHoSo IS NOT NULL OR t.NgayXuatHoaDon IS NOT NULL))
                THEN 1 ELSE 0 END;
END
GO
/* Doanh thu của một đợt (nguyên tệ, đã tính phần công ty nếu liên danh):
   - đợt lập ở «Giá trị hợp đồng» (có điều khoản hợp đồng): tạm ứng = 0; đợt thanh toán = giá trị NGHIỆM THU = hợp đồng × tỷ lệ đợt (không trừ thu hồi tạm ứng / giữ lại)
   - tạm ứng lập ở nơi khác: chỉ tính khi có ngày nghiệm thu · đợt khác: số tiền đợt như trước */
CREATE OR ALTER FUNCTION dbo.fn_TC_DotDoanhThu (@DotId UNIQUEIDENTIFIER)
RETURNS FLOAT
AS
BEGIN
    DECLARE @da UNIQUEIDENTIFIER, @st FLOAT;
    SELECT @da = d.DuAnId,
           @st = CASE WHEN d.LoaiDot = 1 AND (k.HopDongId IS NOT NULL OR d.NgayNghiemThu IS NULL) THEN 0
                      WHEN d.LoaiDot = 2 AND k.HopDongId IS NOT NULL AND d.SoDot BETWEEN 1 AND k.SoDot AND d.TyLePhanTram > 0 AND h.GiaTriHopDong > 0
                           THEN ROUND(h.GiaTriHopDong * d.TyLePhanTram / 100.0, 0)
                      ELSE ISNULL(d.SoTien, 0) END
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
    LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
    LEFT JOIN dbo.DUAN_HOPDONG_DIEUKHOAN_HD k ON k.HopDongId = d.HopDongId
    WHERE d.Id = @DotId;
    IF ISNULL(@st, 0) = 0 RETURN 0;
    DECLARE @tl FLOAT = dbo.fn_TC_TyLeCongTy(@da);
    RETURN CASE WHEN @tl = 1 THEN @st ELSE ROUND(@st * @tl, 0) END;
END
GO
/* Dự án đã khai đợt tạm ứng / thanh toán → doanh thu chỉ theo nghiệm thu, không lấy tiền đã thu thay thế. */
CREATE OR ALTER FUNCTION dbo.fn_TC_DuAnTheoNghiemThu (@DuAnId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 AND LoaiDot IN (1, 2)) THEN 1 ELSE 0 END;
END
GO
