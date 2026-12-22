/* ĐÃ CHẠY PROD + DEV 01/12/2026 — Vị trí "Công ty" trong popup công việc = ĐƠN VỊ của chính người đăng nhập (không phải phòng ban, không lấy đơn vị khác).
   sp_VITRI_GoiY (gợi ý khi lưu) + sp_VITRI_Luu (đặt bằng vị trí hiện tại). Bản trước: _saoluu_sp_VITRI_GoiY_truoc_01-12.sql, _saoluu_sp_VITRI_Luu_truoc_01-12.sql */
CREATE OR ALTER PROCEDURE dbo.sp_VITRI_GoiY @iUserName varchar(256), @iDuAnId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier, @dv uniqueidentifier, @kh uniqueidentifier;
    -- 01/12/2026: "Công ty" = ĐƠN VỊ của chính người đăng nhập (TAIKHOAN.DonViId; trống thì lấy đơn vị của phòng ban) — không phải phòng ban, không lấy đơn vị khác
    SELECT @me = t.Id, @dv = COALESCE(t.DonViId, pb.DonViId) FROM dbo.TAIKHOAN t LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
    WHERE t.UserName = @iUserName AND ISNULL(t.IsDeleted, 0) = 0;
    SELECT @kh = ChuDauTuId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId;
    DECLARE @homNay date = CAST(GETDATE() AS date);
    ;WITH ct AS (
        SELECT TOP (1) v.Ten, v.DiaChi, v.LAT, v.LON FROM dbo.HT_VITRI_MACDINH v
        WHERE v.Loai = 'CONGTY' AND (v.DonViId = @dv OR (@dv IS NULL AND v.DonViId IS NULL)) ORDER BY v.NgaySua DESC   -- chỉ đơn vị của tôi (trước: đơn vị khác cũng lấy)
    ), ht AS (
        SELECT TOP (1) c.IsChamCongTaiHienTruong, COALESCE(c.LAT_RA, c.LAT) LAT, COALESCE(c.LON_RA, c.LON) LON,
               CASE WHEN c.LAT_RA IS NOT NULL THEN c.GioRa ELSE c.GioVao END Luc
        FROM dbo.CHAMCONG c
        WHERE c.NhanVienId = @me AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayThang AS date) = @homNay AND c.LAT IS NOT NULL
        ORDER BY ISNULL(c.IsChamCongTaiHienTruong, 0) DESC, c.NgayTao DESC
    )
    SELECT 'KHACHHANG' Loai, COALESCE(v.Ten, k.TenToChuc) Ten, v.LAT, v.LON, COALESCE(v.DiaChi, k.DiaChi) MoTa, CAST(CASE WHEN v.LAT IS NULL THEN 0 ELSE 1 END AS bit) CoSan, k.Id RefId
    FROM dbo.DM_CHUDAUTU k LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'KHACHHANG' AND v.RefId = k.Id WHERE k.Id = @kh
    UNION ALL
    SELECT 'DUAN', COALESCE(v.Ten, a.TenDuAn), v.LAT, v.LON, COALESCE(v.DiaChi, a.DieuKienTrienKhai_DiaChi), CAST(CASE WHEN v.LAT IS NULL THEN 0 ELSE 1 END AS bit), a.Id
    FROM dbo.DUAN_QUANLYDUAN a LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'DUAN' AND v.RefId = a.Id WHERE a.Id = @iDuAnId
    UNION ALL
    SELECT 'CONGTY', COALESCE((SELECT TOP 1 Ten FROM ct), (SELECT TenGoi FROM dbo.DM_DONVI WHERE Id = @dv), N'Công ty'),
           (SELECT LAT FROM ct), (SELECT LON FROM ct), (SELECT DiaChi FROM ct), CAST(CASE WHEN EXISTS (SELECT 1 FROM ct) THEN 1 ELSE 0 END AS bit), @dv
    UNION ALL
    SELECT 'HIENTRUONG', N'Hiện trường', (SELECT LAT FROM ht), (SELECT LON FROM ht),
           (SELECT CASE WHEN IsChamCongTaiHienTruong = 1 THEN N'Chấm công hiện trường ' ELSE N'Chấm công ' END + CONVERT(varchar(5), Luc, 108) FROM ht),
           CAST(CASE WHEN EXISTS (SELECT 1 FROM ht) THEN 1 ELSE 0 END AS bit), NULL
    UNION ALL
    SELECT 'NHA', N'Nhà', v.LAT, v.LON, v.DiaChi, CAST(CASE WHEN v.Id IS NULL THEN 0 ELSE 1 END AS bit), @me
    FROM (SELECT 1 x) d LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'NHA' AND v.TaiKhoanId = @me;

    SELECT dbo.fn_QCV_LaQuanTri(@iUserName) LaQuanTri;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_VITRI_Luu
    @iUserName varchar(256), @iLoai varchar(10), @iLAT decimal(12, 8), @iLON decimal(12, 8),
    @iTen nvarchar(200) = NULL, @iDiaChi nvarchar(500) = NULL, @iBanKinhM int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier, @dv uniqueidentifier;
    -- 01/12/2026: đơn vị của người đặt (TAIKHOAN.DonViId; trống thì đơn vị của phòng ban)
    SELECT @me = t.Id, @dv = COALESCE(t.DonViId, pb.DonViId) FROM dbo.TAIKHOAN t LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
    WHERE t.UserName = @iUserName AND ISNULL(t.IsDeleted, 0) = 0;
    IF @me IS NULL THROW 50001, N'Không xác định được tài khoản.', 1;
    IF @iLoai NOT IN ('CONGTY', 'NHA') THROW 50002, N'Loại vị trí không hợp lệ.', 1;
    IF @iLAT IS NULL OR @iLON IS NULL OR ABS(@iLAT) > 90 OR ABS(@iLON) > 180 OR (@iLAT = 0 AND @iLON = 0) THROW 50003, N'Toạ độ không hợp lệ.', 1;
    -- 01/12/2026: vị trí CÔNG TY dùng chung theo đơn vị — AI CŨNG ĐƯỢC đặt/cập nhật (trước: chỉ CEO/quản trị); người sửa cuối lưu ở NguoiSua/NgaySua.
    IF @iLoai = 'NHA'
        MERGE dbo.HT_VITRI_MACDINH t USING (SELECT @me TaiKhoanId) s ON t.Loai = 'NHA' AND t.TaiKhoanId = s.TaiKhoanId
        WHEN MATCHED THEN UPDATE SET LAT = @iLAT, LON = @iLON, Ten = ISNULL(@iTen, t.Ten), DiaChi = ISNULL(@iDiaChi, t.DiaChi), NgaySua = GETDATE(), NguoiSua = @iUserName
        WHEN NOT MATCHED THEN INSERT (Loai, TaiKhoanId, Ten, DiaChi, LAT, LON, NguoiSua) VALUES ('NHA', @me, ISNULL(@iTen, N'Nhà'), @iDiaChi, @iLAT, @iLON, @iUserName);
    ELSE
        MERGE dbo.HT_VITRI_MACDINH t USING (SELECT @dv DonViId) s ON t.Loai = 'CONGTY' AND ((t.DonViId = s.DonViId) OR (t.DonViId IS NULL AND s.DonViId IS NULL))
        WHEN MATCHED THEN UPDATE SET LAT = @iLAT, LON = @iLON, Ten = ISNULL(@iTen, t.Ten), DiaChi = ISNULL(@iDiaChi, t.DiaChi), BanKinhM = ISNULL(@iBanKinhM, t.BanKinhM), NgaySua = GETDATE(), NguoiSua = @iUserName
        WHEN NOT MATCHED THEN INSERT (Loai, DonViId, Ten, DiaChi, LAT, LON, BanKinhM, NguoiSua)
             VALUES ('CONGTY', @dv, COALESCE(@iTen, (SELECT TenGoi FROM dbo.DM_DONVI WHERE Id = @dv), N'Công ty'), @iDiaChi, @iLAT, @iLON, ISNULL(@iBanKinhM, 200), @iUserName);
    EXEC dbo.sp_VITRI_GoiY @iUserName;
END
GO
