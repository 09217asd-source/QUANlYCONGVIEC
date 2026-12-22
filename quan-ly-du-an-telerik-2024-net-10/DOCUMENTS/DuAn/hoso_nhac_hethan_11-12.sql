/* =====================================================================================================
   NHẮC HỒ SƠ DỰ ÁN SẮP HẾT HẠN / HẾT HẠN (11/12/2026) — đi kèm «Hạn sử dụng» Hồ sơ chung (hoso_hansudung_11-12.sql, chạy TRƯỚC)
   «Mô tả smartbee» 2.4 Kho lưu trữ hồ sơ: hồ sơ có hạn sử dụng → báo trước để gia hạn / thay thế.
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 DCB5411B DEV = PROD)
   dbo.sp_DUAN_HoSo_NhacHan — job NhacVanHanh (mỗi 30′) gọi:
     - Chỉ chạy từ 08:00 trở đi; mỗi dự án MỘT chuông / ngày / người nhận (Khoa NHACHANHS|<dự án>|yyyymmdd)
     - Mốc nhắc theo ngày còn lại tới HanSuDung (DUAN_HOSO_HAN, bỏ «vĩnh viễn»): còn 30 ngày · còn 7 ngày · hết hạn hôm nay
     - Người nhận: chủ trì dự án + người đặt / sửa hạn gần nhất (NguoiSua = UserName); không ai → ceo
     - Nội dung: số hồ sơ theo mốc + loại nguồn; link /HoSoDuAn/HoSoChung?tab=duan&duAnId=…
     - Tắt/bật: HT_CAUHINH_CHUNG Khoa HS_NHAC_HETHAN {"Bat":true} (mặc định bật)
   CHỈ GHI bảng chuông DUAN_THONGBAO_NHACVIEC. Phục hồi: DROP PROCEDURE dbo.sp_DUAN_HoSo_NhacHan;
     DELETE dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:nhac-hanhs'; DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'HS_NHAC_HETHAN';
   ===================================================================================================== */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'HS_NHAC_HETHAN')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('HS_NHAC_HETHAN', N'{"Bat":true}', N'Nhắc chủ trì + người đặt hạn khi hồ sơ dự án còn 30 ngày / 7 ngày / hết hạn hôm nay — sp_DUAN_HoSo_NhacHan', N'claude:mota-smartbee-1112', GETDATE());
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HoSo_NhacHan
    @iBayGio DATETIME = NULL,
    @iDuAnId UNIQUEIDENTIFIER = NULL      -- thử một dự án
AS
BEGIN
    SET NOCOUNT ON;
    IF OBJECT_ID('dbo.DUAN_HOSO_HAN', 'U') IS NULL RETURN;
    IF ISNULL(TRY_CAST(JSON_VALUE((SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'HS_NHAC_HETHAN'), '$.Bat') AS BIT), 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    DECLARE @ngay DATE = CAST(@bg AS DATE);
    IF DATEPART(HOUR, @bg) < 8 RETURN;

    SELECT h.DuAnId, h.Nguon, h.NguoiSua, ConLai = DATEDIFF(DAY, @ngay, h.HanSuDung) INTO #h
    FROM dbo.DUAN_HOSO_HAN h
    JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = h.DuAnId AND ISNULL(da.IsDeleted, 0) = 0
    WHERE h.VinhVien = 0 AND h.HanSuDung IS NOT NULL AND DATEDIFF(DAY, @ngay, h.HanSuDung) IN (30, 7, 0)
      AND (@iDuAnId IS NULL OR h.DuAnId = @iDuAnId);
    IF NOT EXISTS (SELECT 1 FROM #h) RETURN;

    SELECT da.Id DuAnId, da.MaDuAn, da.NguoiChuTriId,
           Khoa = N'NHACHANHS|' + CAST(da.Id AS VARCHAR(36)) + N'|' + CONVERT(VARCHAR(8), @ngay, 112),
           N0 = (SELECT COUNT(*) FROM #h x WHERE x.DuAnId = da.Id AND x.ConLai = 0),
           N7 = (SELECT COUNT(*) FROM #h x WHERE x.DuAnId = da.Id AND x.ConLai = 7),
           N30 = (SELECT COUNT(*) FROM #h x WHERE x.DuAnId = da.Id AND x.ConLai = 30),
           Loai = (SELECT STRING_AGG(CAST(z.Ten AS NVARCHAR(MAX)), N', ') FROM (
                       SELECT DISTINCT Ten = CASE x.Nguon WHEN 'VANBAN' THEN N'văn bản' WHEN 'HOSODUAN' THEN N'hồ sơ dự án' WHEN 'PHAPLY' THEN N'hồ sơ pháp lý'
                                                          WHEN 'HOPDONG' THEN N'hợp đồng' WHEN 'PHULUC' THEN N'phụ lục' WHEN 'NGHIEMTHU' THEN N'nghiệm thu' ELSE N'hồ sơ quyết toán' END
                       FROM #h x WHERE x.DuAnId = da.Id) z)
    INTO #nd FROM dbo.DUAN_QUANLYDUAN da WHERE EXISTS (SELECT 1 FROM #h x WHERE x.DuAnId = da.Id);

    SELECT DISTINCT r.DuAnId, r.UserId INTO #den FROM (
        SELECT n.DuAnId, a.Id UserId FROM #nd n JOIN dbo.TAIKHOAN a ON a.Id = n.NguoiChuTriId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
        UNION ALL
        SELECT x.DuAnId, a.Id FROM #h x JOIN dbo.TAIKHOAN a ON a.UserName = x.NguoiSua AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1) r;
    INSERT #den SELECT n.DuAnId, (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0)
    FROM #nd n WHERE NOT EXISTS (SELECT 1 FROM #den x WHERE x.DuAnId = n.DuAnId);

    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', r.UserId, 'NHAC',
           LEFT(CASE WHEN n.N0 > 0 THEN CAST(n.N0 AS NVARCHAR(10)) + N' hồ sơ hết hạn hôm nay' ELSE N'Hồ sơ sắp hết hạn' END + N' · ' + ISNULL(n.MaDuAn, N''), 300),
           (SELECT Nd = N'Dự án ' + ISNULL(n.MaDuAn, N'') + N': '
                        + STUFF(CONCAT(CASE WHEN n.N0 > 0 THEN N'; ' + CAST(n.N0 AS NVARCHAR(10)) + N' hồ sơ hết hạn hôm nay' END,
                                       CASE WHEN n.N7 > 0 THEN N'; ' + CAST(n.N7 AS NVARCHAR(10)) + N' hồ sơ còn 7 ngày' END,
                                       CASE WHEN n.N30 > 0 THEN N'; ' + CAST(n.N30 AS NVARCHAR(10)) + N' hồ sơ còn 30 ngày' END), 1, 2, N'')
                        + N' (' + ISNULL(n.Loai, N'') + N'). Gia hạn hoặc thay hồ sơ mới ở Hồ sơ chung › lọc «Sắp hết hạn».',
                   Kieu = 'MOTLAN', Khoa = n.Khoa, Gui = CONVERT(VARCHAR(19), @bg, 120)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           N'/HoSoDuAn/HoSoChung?tab=duan&duAnId=' + LOWER(CAST(n.DuAnId AS VARCHAR(36))),
           CASE WHEN n.N0 > 0 THEN 'bad' ELSE 'warn' END, 0, 0, @bg, N'he-thong:nhac-hanhs', GETDATE()
    FROM #nd n JOIN #den r ON r.DuAnId = n.DuAnId
    WHERE r.UserId IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = r.UserId AND b.LoaiNhac = 'NHAC'
                      AND b.NguoiTao = N'he-thong:nhac-hanhs' AND b.NgayNhac >= @ngay AND JSON_VALUE(b.NoiDung, '$.Khoa') = n.Khoa);
    SELECT @@ROWCOUNT AS SoChuong;
END
GO
