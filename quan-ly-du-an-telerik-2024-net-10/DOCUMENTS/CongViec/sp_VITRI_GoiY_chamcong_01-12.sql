/* ĐÃ CHẠY DEV + PROD 01/12/2026 (bản 2: "đã chấm công" theo đúng nguồn sp_DULIEUCHAMCONG_GetListPaging) — Popup công việc chỉ còn 3 vị trí, đều gắn với CHẤM CÔNG hôm nay:
   ① CONGTY  "Công ty (máy chấm công)": hôm nay ĐÃ CHẤM CÔNG (có dòng trong sp_DULIEUCHAMCONG_GetListPaging của chính mình)
              → dùng vị trí CÔNG TY của đơn vị mình (HT_VITRI_MACDINH Loai=CONGTY) = nơi đặt máy chấm công.
   ② HIENTRUONG "Nơi chấm công hôm nay": chấm công hiện trường (IsChamCongTaiHienTruong=1, có toạ độ — tham chiếu trên trang Quản lý chấm công).
   ③ HIENTAI do trình duyệt đo (không ở SP).
   Bản trước: _saoluu_sp_VITRI_GoiY_truoc_chamcong_01-12.sql. Giữ nguyên tập cột (Loai, Ten, LAT, LON, MoTa, CoSan, RefId) + bảng LaQuanTri. */
CREATE OR ALTER PROCEDURE dbo.sp_VITRI_GoiY @iUserName varchar(256), @iDuAnId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier, @dv uniqueidentifier;
    SELECT @me = t.Id, @dv = COALESCE(t.DonViId, pb.DonViId) FROM dbo.TAIKHOAN t LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
    WHERE t.UserName = @iUserName AND ISNULL(t.IsDeleted, 0) = 0;
    DECLARE @homNay date = CAST(GETDATE() AS date);

    -- ① Đã chấm công hôm nay = có dòng trong sp_DULIEUCHAMCONG_GetListPaging (CHAMCONG của chính mình, IsDeleted=0, NgayThang = hôm nay,
    --    tài khoản còn hoạt động) → vị trí CÔNG TY của đơn vị mình. Ưu tiên giờ của lượt chấm máy (không phải hiện trường) để hiển thị.
    --    (bản 01/12 sáng chỉ nhận lượt IsChamCongTaiHienTruong = 0 → sửa theo đúng nguồn sp_DULIEUCHAMCONG_GetListPaging)
    DECLARE @mayLuc datetime;
    SELECT TOP (1) @mayLuc = COALESCE(c.GioVao, c.GioRa, c.NgayThang)
    FROM dbo.CHAMCONG c
    JOIN dbo.TAIKHOAN tk ON tk.Id = c.NhanVienId AND tk.IsDeleted = 0 AND tk.IsActived = 1
    WHERE c.NhanVienId = @me AND c.IsDeleted = 0 AND DATEDIFF(DAY, c.NgayThang, GETDATE()) = 0
    ORDER BY ISNULL(c.IsChamCongTaiHienTruong, 0), COALESCE(c.GioVao, c.GioRa, c.NgayThang);
    DECLARE @ctTen nvarchar(500), @ctDiaChi nvarchar(1000), @ctLat decimal(12, 8), @ctLon decimal(12, 8);
    SELECT TOP (1) @ctTen = v.Ten, @ctDiaChi = v.DiaChi, @ctLat = v.LAT, @ctLon = v.LON FROM dbo.HT_VITRI_MACDINH v
    WHERE v.Loai = 'CONGTY' AND (v.DonViId = @dv OR (@dv IS NULL AND v.DonViId IS NULL)) ORDER BY v.NgaySua DESC;

    -- ② Chấm công hiện trường hôm nay (có toạ độ; ưu tiên lượt ra, mới nhất)
    ;WITH ht AS (
        SELECT TOP (1) COALESCE(c.LAT_RA, c.LAT) LAT, COALESCE(c.LON_RA, c.LON) LON,
               CASE WHEN c.LAT_RA IS NOT NULL THEN c.GioRa ELSE c.GioVao END Luc, c.GhiChu
        FROM dbo.CHAMCONG c
        WHERE c.NhanVienId = @me AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayThang AS date) = @homNay
          AND ISNULL(c.IsChamCongTaiHienTruong, 0) = 1 AND c.LAT IS NOT NULL
        ORDER BY c.NgayTao DESC
    )
    SELECT 'CONGTY' Loai,
           COALESCE(@ctTen, (SELECT TenGoi FROM dbo.DM_DONVI WHERE Id = @dv), N'Công ty') Ten,
           @ctLat LAT, @ctLon LON,
           CASE WHEN @mayLuc IS NULL THEN N'Hôm nay chưa chấm công'
                WHEN @ctLat IS NULL THEN N'Đã chấm công ' + CONVERT(varchar(5), @mayLuc, 108) + N' — đơn vị chưa có vị trí công ty'
                ELSE N'Đã chấm công ' + CONVERT(varchar(5), @mayLuc, 108) + ISNULL(N' · ' + @ctDiaChi, N'') END MoTa,
           CAST(CASE WHEN @mayLuc IS NOT NULL AND @ctLat IS NOT NULL THEN 1 ELSE 0 END AS bit) CoSan, @dv RefId
    UNION ALL
    SELECT 'HIENTRUONG', N'Nơi chấm công hôm nay', (SELECT LAT FROM ht), (SELECT LON FROM ht),
           COALESCE((SELECT N'Chấm công hiện trường ' + CONVERT(varchar(5), Luc, 108) + ISNULL(N' · ' + NULLIF(LTRIM(GhiChu), N''), N'') FROM ht), N'Hôm nay chưa chấm công hiện trường'),
           CAST(CASE WHEN EXISTS (SELECT 1 FROM ht) THEN 1 ELSE 0 END AS bit), NULL;

    SELECT dbo.fn_QCV_LaQuanTri(@iUserName) LaQuanTri;
END
