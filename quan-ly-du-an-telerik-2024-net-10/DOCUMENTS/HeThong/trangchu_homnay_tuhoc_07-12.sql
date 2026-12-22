/* =====================================================================
   TRANG CHỦ «HÔM NAY» TỰ HỌC — lối tắt theo chức năng mỗi người dùng nhiều (07/12/2026, chủ dự án «Làm trang chủ Hôm nay tự học, DEV trước»)
   Chỉ ĐỌC nhật ký sẵn có HT_SUDUNG_LOG (theodoi_sudung_05-12.sql). Không bảng mới, không ghi dữ liệu.
   Điểm = Σ e^(−số ngày trước / 14) trong @Ngay ngày gần nhất → dùng nhiều VÀ gần đây lên trước, lâu không dùng tự trôi xuống.
   Gộp /x và /x/index; bỏ trang chủ, đăng nhập, nhật ký nhịp. Quyền KHÔNG xét ở đây — FE (/Home/BoCucApi/goiy) lọc theo quyền Xem như /Home/QuyenUrl.
   Ghim / ẩn gợi ý: lưu trong bố cục riêng HT_BOCUC_RIENG (LoiTat / AnGoiY) qua sp_HT_BoCuc RIENG_LUU sẵn có — không đổi SQL mẫu bố cục.
   Đã chạy: DEV ✓ 07/12/2026 · PROD ✓ 07/12/2026 (chủ dự án «Chạy PROD»; chỉ tạo SP đọc, không đổi dữ liệu)
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HT_SuDung_GoiY
    @UserName VARCHAR(256), @Ngay INT = 30, @Top INT = 16
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u VARCHAR(256) = LTRIM(RTRIM(ISNULL(@UserName, '')));
    IF @u = '' RETURN;
    IF @Ngay IS NULL OR @Ngay < 1 OR @Ngay > 180 SET @Ngay = 30;
    IF @Top IS NULL OR @Top < 1 OR @Top > 50 SET @Top = 16;
    DECLARE @Tu DATETIME = DATEADD(DAY, -@Ngay, GETDATE()), @Bay DATETIME = GETDATE();

    ;WITH L AS (
        SELECT U = CASE WHEN RIGHT(Url, 6) = N'/index' THEN LEFT(Url, LEN(Url) - 6) ELSE Url END,
               TieuDe, NgayGio
        FROM dbo.HT_SUDUNG_LOG
        WHERE UserName = @u AND NgayGio >= @Tu
    ), G AS (
        SELECT U, SoLan = COUNT(*), LanCuoi = MAX(NgayGio),
               Diem = SUM(EXP(-DATEDIFF(MINUTE, NgayGio, @Bay) / 1440.0 / 14.0))
        FROM L
        WHERE U LIKE N'/%' AND U NOT IN (N'/', N'/home', N'/xulycongviec') AND U NOT LIKE N'/account%' AND U NOT LIKE N'/error%'
        GROUP BY U
    )
    SELECT TOP (@Top) Url = G.U, G.SoLan, G.LanCuoi, Diem = CAST(G.Diem AS DECIMAL(12, 4)),
           TieuDe = (SELECT TOP 1 L2.TieuDe FROM L L2 WHERE L2.U = G.U AND L2.TieuDe IS NOT NULL ORDER BY L2.NgayGio DESC)
    FROM G
    ORDER BY G.Diem DESC, G.LanCuoi DESC;
END
GO
