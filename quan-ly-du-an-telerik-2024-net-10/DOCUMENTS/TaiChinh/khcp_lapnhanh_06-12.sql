/* =====================================================================================
   06/12/2026 — LẬP KẾ HOẠCH KINH PHÍ NHANH (chủ dự án: «Bổ sung thêm lập kế hoạch kinh phí nhanh nhất cho người dùng»)
   Chỉ ĐỌC — điền sẵn dòng vào popup Lập/Sửa kế hoạch (PopupDetailNew, sb-kh-lapnhanh.js); người dùng xem lại rồi Lưu bằng
   đường lưu sẵn có (/KeHoachChiPhi/Post) → không ghi gì ở đây, không đổi quy trình duyệt.
   dbo.sp_DUAN_KHCP_LapNhanh @iLenh, @iDuAnId (dự án đang lập), @iNguonDuAnId (dự án chép), @iTaiKhoanId, @iChiDuAnDuocPhanCong
     'MAU'      — dự án đã có kế hoạch để chép, xếp theo độ giống dự án đang lập (cùng loại dự án 4, cùng chủ đầu tư 2,
                  cùng tỉnh 1) rồi mới nhất; kèm tổng, số dòng, giá trị HĐ (để quy đổi), tối đa 60.
     'DONG'     — các dòng kế hoạch mới nhất của @iNguonDuAnId (kèm tên + thứ tự nhóm việc).
     'CHAMCONG' — các công việc đã chấm công của @iDuAnId: số người, ngày công (giờ ÷ 8), khối lượng, mức công, thành tiền thực tế.
   Đọc theo quyền dự án như màn Chi phí (chỉ dự án được phân công khi @iChiDuAnDuocPhanCong = 1).
   Idempotent / CREATE OR ALTER.
   Đã chạy: DEV 06/12/2026 (thử 3 lệnh) · PROD 06/12/2026 (chủ dự án «Chạy PROD»; md5 khớp DEV F85B4600…)
   Gỡ: DROP PROCEDURE dbo.sp_DUAN_KHCP_LapNhanh;
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHCP_LapNhanh
    @iLenh                VARCHAR(20) = 'MAU',
    @iDuAnId              UNIQUEIDENTIFIER = NULL,
    @iNguonDuAnId         UNIQUEIDENTIFIER = NULL,
    @iTaiKhoanId          UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0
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
    THROW 51810, N'Lệnh không hợp lệ.', 1;
END
GO
