/* khcp_lapnhanh_luong_06-12.sql — sp_DUAN_KHCP_LapNhanh thêm lệnh 'LUONG' (06/12/2026, kèm luong_duan_ghinhan_noisuy_06-12.sql)
   «Nhân công hưởng lương» cho Lập nhanh kế hoạch: nội suy giờ (đã ghi + bình quân 3 tháng × tháng còn lại) × đơn giá giờ bảng lương gần nhất, gộp theo chức vụ.
   Thêm tham số @iSoThangConLai (mặc định NULL, không đổi các lệnh MAU / DONG / CHAMCONG). Chỉ đọc.
   Bản trước: khcp_lapnhanh_06-12.sql (md5 F85B460051467371F227045D2D8DE182 DEV = PROD) — chạy lại tệp đó để phục hồi.
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 (md5 DEV = PROD) · bản gồm CTV (06/12 tối): DEV + PROD 06/12
*/
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHCP_LapNhanh
    @iLenh                VARCHAR(20) = 'MAU',
    @iDuAnId              UNIQUEIDENTIFIER = NULL,
    @iNguonDuAnId         UNIQUEIDENTIFIER = NULL,
    @iTaiKhoanId          UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iSoThangConLai       FLOAT = NULL      -- [06/12 LUONG] số tháng dự kiến còn lại; NULL → đến hết hiệu lực hợp đồng dự án (nếu có)
AS
BEGIN
    SET NOCOUNT ON;
    -- dự án được xem (giống màn Chi phí: chỉ dự án được phân công khi không có quyền xem tất cả)
    DECLARE @xem TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY);
    IF ISNULL(@iChiDuAnDuocPhanCong, 0) = 1
        INSERT @xem SELECT DISTINCT p.DuAnId FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p
        WHERE p.NhanSuId = @iTaiKhoanId AND ISNULL(p.IsDeleted, 0) = 0 AND p.DuAnId IS NOT NULL;

    IF @iLenh = 'MAU'
    BEGIN
        DECLARE @loai NVARCHAR(100), @cdt NVARCHAR(100), @tinh NVARCHAR(100), @gt FLOAT;
        SELECT @loai = CONVERT(NVARCHAR(100), LoaiDuAnId), @cdt = CONVERT(NVARCHAR(100), ChuDauTuId), @tinh = CONVERT(NVARCHAR(100), TinhThanhId), @gt = TRY_CAST(GiaTriHD AS FLOAT)
        FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId;
        ;WITH kh AS (
            SELECT Id, DuAnId, PhienBan, TrangThai, TongChiPhiKeHoach, NgaySua,
                   ROW_NUMBER() OVER (PARTITION BY DuAnId ORDER BY PhienBan DESC, NgaySua DESC) rn
            FROM dbo.DUAN_KEHOACH_CHIPHI WHERE IsDeleted = 0)
        SELECT TOP (60)
            CAST(d.Id AS VARCHAR(36)) AS DuAnId, d.MaDuAn, LTRIM(RTRIM(d.TenDuAn)) AS TenDuAn, ld.TenGoi AS LoaiDuAn,
            kh.PhienBan, kh.TrangThai, ISNULL(t.Tong, 0) AS TongKeHoach, ISNULL(t.SoDong, 0) AS SoDong,
            TRY_CAST(d.GiaTriHD AS FLOAT) AS GiaTriHD, @gt AS GiaTriHDDangLap,
            CASE WHEN CONVERT(NVARCHAR(100), d.LoaiDuAnId) = @loai THEN 4 ELSE 0 END
          + CASE WHEN CONVERT(NVARCHAR(100), d.ChuDauTuId) = @cdt THEN 2 ELSE 0 END
          + CASE WHEN CONVERT(NVARCHAR(100), d.TinhThanhId) = @tinh THEN 1 ELSE 0 END AS DoGiong,
            CONVERT(VARCHAR(10), kh.NgaySua, 23) AS NgaySua
        FROM kh
        JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = kh.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
        LEFT JOIN dbo.DM_LOAIDUAN ld ON CONVERT(NVARCHAR(100), ld.Id) = CONVERT(NVARCHAR(100), d.LoaiDuAnId)
        OUTER APPLY (SELECT SUM(c.ThanhTien) Tong, COUNT(*) SoDong FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c WHERE c.KeHoachId = kh.Id AND c.IsDeleted = 0) t
        WHERE kh.rn = 1 AND (@iDuAnId IS NULL OR kh.DuAnId <> @iDuAnId) AND ISNULL(t.SoDong, 0) > 0
          AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR kh.DuAnId IN (SELECT DuAnId FROM @xem))
        ORDER BY DoGiong DESC, kh.NgaySua DESC;
        RETURN;
    END

    IF @iLenh = 'DONG'
    BEGIN
        IF @iNguonDuAnId IS NULL THROW 51811, N'Chọn dự án để chép kế hoạch.', 1;
        IF ISNULL(@iChiDuAnDuocPhanCong, 0) = 1 AND NOT EXISTS (SELECT 1 FROM @xem WHERE DuAnId = @iNguonDuAnId)
            THROW 51812, N'Bạn không được xem kế hoạch của dự án này.', 1;
        DECLARE @kh UNIQUEIDENTIFIER = (SELECT TOP (1) Id FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iNguonDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC, NgaySua DESC);
        SELECT CAST(c.NhomViecId AS VARCHAR(36)) AS NhomViecId, ISNULL(g.TenGoi, lc.TenGoi) AS TenNhomViec, g.Sort AS NhomViecSort,
               c.NoiDungChi, c.DVT, c.CachTinhId, c.SoLuong, c.ThoiGian, c.DonGia, c.ThanhTien, c.GhiChu, c.IsDauRa, c.HeSoQuyDoi,
               CAST(l.CongViecId AS VARCHAR(36)) AS CongViecId
        FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c
        LEFT JOIN dbo.DM_CONGVIECTRONGGIAIDOAN g ON g.Id = c.NhomViecId
        LEFT JOIN dbo.DM_LOAICONGVIEC lc ON lc.Id = c.NhomViecId
        LEFT JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = c.Id
        WHERE c.KeHoachId = @kh AND c.IsDeleted = 0
        ORDER BY ISNULL(g.Sort, 999), c.NgayTao;
        RETURN;
    END

    IF @iLenh = 'CHAMCONG'
    BEGIN
        IF @iDuAnId IS NULL THROW 51813, N'Chọn dự án trước.', 1;
        SELECT CAST(v.CongViecId AS VARCHAR(36)) AS CongViecId, LTRIM(RTRIM(dm.TenGoi)) AS TenGoi, dm.DinhMuc AS DVT,
               COUNT(DISTINCT c.NhanSuId) AS SoNguoi,
               ROUND(SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)) / 8.0, 1) AS NgayCong,
               SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS KhoiLuong,
               MAX(v.MucCong) AS MucCong,
               SUM(ISNULL(v.ThanhTien, 0)) AS ThanhTien,
               CONVERT(VARCHAR(10), MIN(c.NgayChamCong), 23) AS TuNgay, CONVERT(VARCHAR(10), MAX(c.NgayChamCong), 23) AS DenNgay
        FROM dbo.CHAMCONGNHANSUCHINHLY c
        JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0 AND v.CongViecId IS NOT NULL
        JOIN dbo.DM_CONGVIEC dm ON dm.Id = v.CongViecId
        WHERE c.DuAnId = @iDuAnId AND ISNULL(c.IsDeleted, 0) = 0
        GROUP BY v.CongViecId, dm.TenGoi, dm.DinhMuc
        ORDER BY SUM(ISNULL(v.ThanhTien, 0)) DESC;
        RETURN;
    END;

    /* [06/12/2026 luong_duan_ghinhan_noisuy] 'LUONG' — NHÂN CÔNG HƯỞNG LƯƠNG tham gia dự án, nội suy chi phí cho kế hoạch:
       người bảng lương chính thức + CTV (06/12 tối: theo chi lương hằng tháng; không khoán tháng / thời vụ) đã ghi giờ công vào dự án hoặc được phân công dự án;
       giờ = giờ đã ghi + giờ bình quân / tháng (3 tháng gần nhất) × số tháng còn lại; đơn giá giờ = (thu nhập − tạm ứng dự án + BH công ty 21,5%)
       ÷ (ngày công chuẩn × 8) của bảng lương gần nhất (như ước tính ghi nhận). Gộp theo chức vụ (không lộ lương từng người ra kế hoạch).
       BE chỉ cho người được xem lương (mức xem P&L = 2). */
    IF @iLenh = 'LUONG'
    BEGIN
        IF @iDuAnId IS NULL THROW 51813, N'Chọn dự án trước.', 1;
        DECLARE @hn DATE = CAST(GETDATE() AS DATE);
        DECLARE @bq1 DATE = DATEADD(DAY, -90, @hn);
        DECLARE @hd DATE = (SELECT MAX(h.HieuLuc_DenNgay) FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0);
        DECLARE @con FLOAT = COALESCE(@iSoThangConLai, CASE WHEN @hd > @hn THEN DATEDIFF(DAY, @hn, @hd) / 30.4 ELSE 0 END);
        IF @con < 0 SET @con = 0;
        SELECT NhanSuId, MAX(TaiKhoanId) TaiKhoanId, SUM(SoGio) Gio INTO #lnl_g1 FROM dbo.fn_DUAN_GioCong_ThongKe('2020-01-01', @hn) WHERE DuAnId = @iDuAnId AND NhanSuId IS NOT NULL GROUP BY NhanSuId;
        SELECT NhanSuId, SUM(SoGio) Gio INTO #lnl_g2 FROM dbo.fn_DUAN_GioCong_ThongKe(@bq1, @hn) WHERE DuAnId = @iDuAnId AND NhanSuId IS NOT NULL GROUP BY NhanSuId;
        SELECT DISTINCT m.NhanSuId INTO #lnl_pc FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p
        JOIN dbo.fn_DUAN_TaiKhoanNhanSu() m ON m.TaiKhoanId = p.NhanSuId
        WHERE p.DuAnId = @iDuAnId AND ISNULL(p.IsDeleted, 0) = 0 AND m.NhanSuId IS NOT NULL;
        SELECT n.NhanSuId, ISNULL(g1.Gio, 0) GioDaGhi, ISNULL(g2.Gio, 0) / 3.0 GioBQThang,
               CAST((ISNULL(b.TongThuNhap, 0) - ISNULL(b.PhuCapKhac, 0) + ROUND(ISNULL(b.TongBaoHiemNlD, 0) / 0.105 * 0.215, 0))
                    / (ISNULL(NULLIF(b.SoNgayCongChuan, 0), 22) * 8.0) AS DECIMAL(18,2)) DonGia,
               CASE WHEN lt.LoaiNhanVienId = 3 THEN N'Cộng tác viên — ' ELSE N'' END + ISNULL(cv.TenChucVu, N'Chưa gán chức vụ') ChucVu
        INTO #lnl
        FROM (SELECT NhanSuId FROM #lnl_g1 UNION SELECT NhanSuId FROM #lnl_pc) n
        LEFT JOIN #lnl_g1 g1 ON g1.NhanSuId = n.NhanSuId
        LEFT JOIN #lnl_g2 g2 ON g2.NhanSuId = n.NhanSuId
        CROSS APPLY (SELECT TOP (1) x.* FROM dbo.HR_BANGLUONG_THANG x WHERE x.NhanSuId = n.NhanSuId AND x.IsDeleted = 0
                     AND ISNULL(x.TongThuNhap, 0) - ISNULL(x.PhuCapKhac, 0) > 0 ORDER BY x.Nam DESC, x.Thang DESC) b
        OUTER APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(n.NhanSuId, @hn) lt
        LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
        LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = t.ChucVuId
        WHERE ISNULL(lt.LoaiNhanVienId, 1) NOT IN (8, 9);
        SELECT N'Nhân công hưởng lương — ' + ChucVu AS NoiDungChi, N'Giờ' AS DVT,
               COUNT(*) AS SoNguoi,
               ROUND(SUM(GioDaGhi + GioBQThang * @con), 1) AS TongGio,
               ROUND(SUM(GioDaGhi), 1) AS GioDaGhi,
               ROUND(SUM(GioBQThang * @con), 1) AS GioDuKien,
               CAST(ROUND(SUM((GioDaGhi + GioBQThang * @con) * DonGia) / NULLIF(SUM(GioDaGhi + GioBQThang * @con), 0), 0) AS DECIMAL(18,0)) AS DonGiaGio,
               CAST(ROUND(SUM((GioDaGhi + GioBQThang * @con) * DonGia), -3) AS DECIMAL(18,0)) AS ThanhTien,
               SUM(CASE WHEN GioDaGhi = 0 AND GioBQThang = 0 THEN 1 ELSE 0 END) AS ChuaCoGio,
               ROUND(@con, 1) AS SoThangConLai, CONVERT(VARCHAR(10), @hd, 23) AS HetHopDong
        FROM #lnl GROUP BY ChucVu
        ORDER BY SUM((GioDaGhi + GioBQThang * @con) * DonGia) DESC;
        RETURN;
    END;
    THROW 51810, N'Lệnh không hợp lệ.', 1;
END

GO
