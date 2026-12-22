/* 06/12/2026 — sp_DUAN_KHCP_TheoDoi 'CV' (so sánh kế hoạch ↔ chấm công theo công việc: «So với kế hoạch» Nhập nhanh sản lượng,
   màn Chi phí dự án, Xem dự án) lấy KHỐI LƯỢNG + SỐ CÔNG kế hoạch từ «Dự trù công việc» (DUAN_KEHOACH_CHIPHI_DUTRU) khi dự án có dự trù.
   Lý do: dòng kế hoạch nay sinh từ dự trù (số lượng = khối lượng, đơn giá = thành tiền ÷ khối lượng); công thức cũ đoán khối lượng từ
   đơn giá (≥ 20.000 = đơn giá công) sẽ sai với việc tính theo giờ. Không có dự trù → giữ công thức cũ.
   Nhiều dòng cùng công việc → chia theo tỷ lệ thành tiền như phần thực tế.
   Sửa TẠI CHỖ bằng REPLACE (SP nhiều phiên cùng sửa). Idempotent: đã có «DUAN_KEHOACH_CHIPHI_DUTRU» trong SP thì bỏ qua.
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 (chủ dự án: «… cập nhật cho những chức năng khác có liên quan»)
   Phục hồi: REPLACE ngược 3 chuỗi (khối cuối tệp). */
SET NOCOUNT ON;
DECLARE @s NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_DUAN_KHCP_TheoDoi'));
IF CHARINDEX(N'DUAN_KEHOACH_CHIPHI_DUTRU', @s) > 0
    PRINT N'Đã dùng dự trù — bỏ qua.';
ELSE
BEGIN
    DECLARE @tl NVARCHAR(200) = N'CASE WHEN ds.TongKHCV > 0 THEN ds.ThanhTien / ds.TongKHCV ELSE 1.0 / ds.SoDongCV END';
    DECLARE @a1 NVARCHAR(400) = N'               CASE WHEN ISNULL(ds.DonGia, 0) <= 0 OR ISNULL(ds.ThanhTien, 0) <= 0 THEN ds.SoLuongKH';
    DECLARE @a2 NVARCHAR(400) = N'               CASE WHEN ISNULL(ds.DonGia, 0) >= 20000 THEN ROUND(ISNULL(ds.ThanhTien, 0) / ds.DonGia, 2) END SoCongKH';
    DECLARE @a3 NVARCHAR(400) = N'        LEFT JOIN #tt tt ON tt.CongViecId = ds.CongViecId
        ORDER BY CASE WHEN ds.CongViecId IS NULL THEN 1 ELSE 0 END, ds.NoiDungChi;';
    IF CHARINDEX(@a1, @s) = 0 OR CHARINDEX(@a2, @s) = 0 OR CHARINDEX(@a3, @s) = 0 THROW 51993, N'Định nghĩa SP đã đổi — kiểm tay.', 1;
    SET @s = REPLACE(@s, @a1, N'               CASE WHEN dtr.SoO > 0 THEN dtr.KhoiLuong * ' + @tl + N'
                    WHEN ISNULL(ds.DonGia, 0) <= 0 OR ISNULL(ds.ThanhTien, 0) <= 0 THEN ds.SoLuongKH');
    SET @s = REPLACE(@s, @a2, N'               CASE WHEN dtr.SoO > 0 THEN ROUND(dtr.Cong * ' + @tl + N', 2)
                    WHEN ISNULL(ds.DonGia, 0) >= 20000 THEN ROUND(ISNULL(ds.ThanhTien, 0) / ds.DonGia, 2) END SoCongKH');
    SET @s = REPLACE(@s, @a3, N'        LEFT JOIN #tt tt ON tt.CongViecId = ds.CongViecId
        OUTER APPLY (SELECT COUNT(*) SoO, SUM(x.KhoiLuong) KhoiLuong, SUM(q.CongQuyDoi) Cong
                     FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU x
                     OUTER APPLY dbo.fn_DUAN_KHCP_DuTru_O(@iDuAnId, x.NhanSuId, x.CongViecId, x.KhoiLuong, x.DonGia, CAST(GETDATE() AS DATE)) q
                     WHERE x.DuAnId = @iDuAnId AND x.CongViecId = ds.CongViecId) dtr
        ORDER BY CASE WHEN ds.CongViecId IS NULL THEN 1 ELSE 0 END, ds.NoiDungChi;');
    DECLARE @q INT = CHARINDEX(N'PROCEDURE dbo.sp_DUAN_KHCP_TheoDoi', @s);
    DECLARE @p INT = @q - CHARINDEX(N'ETAERC', REVERSE(LEFT(@s, @q - 1))) - 5;
    SET @s = STUFF(@s, @p, @q - @p, N'CREATE OR ALTER ');
    EXEC sys.sp_executesql @s;
    PRINT N'Đã cho CV dùng khối lượng / số công dự trù.';
END
GO
/* ---- PHỤC HỒI: lấy định nghĩa hiện tại, REPLACE ngược 3 chuỗi mới → @a1/@a2/@a3 cũ ở trên, rồi CREATE OR ALTER như khối trên. */
