/* =====================================================================================================
   «Kết quả công việc» (/ThongKeKetQuaCongViec/Index, Xem theo Năm) — thiết kế lại 11/12/2026 khuya
   Chủ dự án: «thiết kế lại, chỉ lấy nhân viên công ty đang trả lương và có tài khoản, còn làm».

   NGƯỜI (cùng chuẩn «Thống kê công việc» sp_QCV_GioDuyetChia_TheoNguoi + BE LocNguoiTraLuong):
   - Có tài khoản còn dùng (TAIKHOAN chưa xoá, đang hoạt động) GẮN hồ sơ nhân sự (TAIKHOAN.NhanSuId).
   - Đang trả lương: có trong bảng lương tháng (HR_BANGLUONG_THANG) / lương khoán (HR_LUONGKHOAN_THANG) / chứng từ trả lương
     (HR_TRALUONG_THANG) trong 3 tháng gần nhất tính tới ngày xét.
   - Còn làm tại ngày xét (dbo.fn_HR_NhanSu_LamTrongKy); ngày xét = hôm nay (năm hiện tại) hoặc 31/12 (năm đã qua).
   - Bỏ loại «Không lương» (LoaiNhanVienId 6) và phòng Ban Giám Đốc.
   - Danh sách loại trừ của ceo (QCV_THONGKE_LOAITRU): «Luôn ẩn» thắng mọi điều kiện, «Luôn hiện» thì giữ (vẫn phải có tài khoản).
   - Một nhân sự nhiều tài khoản → một dòng (cộng giờ các tài khoản).
   GIỜ (cùng nguồn KPI / Dashboard công việc, thay cách cũ lấy theo NgaySua + cộng cả việc cha):
   - Giờ tự làm (bản 2, 12/12) = giờ công khai từng ngày của việc cấp lá (CHITIET.SoGioCong theo NgayHoanThanh, nhập hộ thuộc người thực hiện) — cùng KPI GioGoc.
   - + Giờ duyệt chia (dbo.fn_QCV_GioDuyetChiaNgay: giờ việc được duyệt ÷ số người duyệt, trần 8h/ngày) — để người quản lý không hiện 0h.
   Cột đầu ra giữ nguyên (Id, NguoiThucHien, Thang1..12, TongSoGioNam) → không cần deploy BE.

   Đã chạy bản 1: DEV + PROD 11/12/2026 khuya ✓. Bản 2 (nguồn giờ = giờ công khai từng ngày, khớp KPI): DEV + PROD 12/12 ✓ (chủ dự án «Chạy PROD»; md5 DEV = PROD).
   Phục hồi bản 1: DOCUMENTS/DuAn/_saoluu_sp_DUAN_THONGKEKETQUACONGVIEC_ThongKeKetQuaCongViec_ban1_11-12.sql
   Phục hồi: DOCUMENTS/DuAn/_saoluu_sp_DUAN_THONGKEKETQUACONGVIEC_ThongKeKetQuaCongViec_truoc_11-12.sql
   ===================================================================================================== */
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_THONGKEKETQUACONGVIEC_ThongKeKetQuaCongViec]
    @CurrentYear INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @tu date = DATEFROMPARTS(@CurrentYear, 1, 1), @den date = DATEFROMPARTS(@CurrentYear, 12, 31);
    DECLARE @homNay date = CAST(GETDATE() AS date);
    DECLARE @ngayXet date = CASE WHEN @homNay < @den THEN @homNay ELSE @den END;
    IF @ngayXet < @tu SET @ngayXet = @tu;
    DECLARE @kyXet int = YEAR(@ngayXet) * 12 + MONTH(@ngayXet);

    -- Nhân sự đang trả lương (3 kỳ gần nhất tới ngày xét)
    SELECT DISTINCT x.NhanSuId INTO #tra
    FROM (
        SELECT b.NhanSuId, b.Nam, b.Thang FROM dbo.HR_BANGLUONG_THANG b WHERE ISNULL(b.IsDeleted, 0) = 0
        UNION ALL SELECT k.NhanSuId, k.Nam, k.Thang FROM dbo.HR_LUONGKHOAN_THANG k WHERE ISNULL(k.IsDeleted, 0) = 0
        UNION ALL SELECT t.NhanSuId, t.Nam, t.Thang FROM dbo.HR_TRALUONG_THANG t WHERE ISNULL(t.IsDeleted, 0) = 0
    ) x
    WHERE x.NhanSuId IS NOT NULL AND x.Nam * 12 + x.Thang BETWEEN @kyXet - 3 AND @kyXet;

    -- Tài khoản được thống kê
    SELECT t.Id TaiKhoanId, n.Id NhanSuId,
           LTRIM(RTRIM(n.HoTen)) TenNs, LTRIM(RTRIM(CONCAT(t.HoLot, ' ', t.Ten))) TenTk
    INTO #tk
    FROM dbo.TAIKHOAN t
    JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0
    LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = n.PhongBanId
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 0) = 1
      AND NOT EXISTS (SELECT 1 FROM dbo.QCV_THONGKE_LOAITRU l WHERE l.IsDeleted = 0 AND l.Loai = 'AN' AND (l.TaiKhoanId = t.Id OR l.NhanSuId = n.Id))
      AND (
            EXISTS (SELECT 1 FROM dbo.QCV_THONGKE_LOAITRU l WHERE l.IsDeleted = 0 AND l.Loai = 'HIEN' AND (l.TaiKhoanId = t.Id OR l.NhanSuId = n.Id))
            OR (    ISNULL(n.LoaiNhanVienId, 0) <> 6
                AND ISNULL(p.TenGoi, N'') NOT LIKE N'%Ban Giám Đốc%'
                AND EXISTS (SELECT 1 FROM #tra r WHERE r.NhanSuId = n.Id)
                AND ISNULL((SELECT l.CoLam FROM dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @ngayXet, @ngayXet) l), 1) = 1)
          );

    -- Bản 2 (12/12): cấu hình KPI tại cuối kỳ — chỉ việc cấp lá ($.laOnly) + giờ người duyệt mặc định NHẬP HỘ thuộc người thực hiện ($.tichLuy.gioDuyet100 / truongPhong)
    DECLARE @js nvarchar(max) = (SELECT TOP (1) ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(@den));
    DECLARE @laOnly bit = CASE WHEN JSON_VALUE(@js, '$.laOnly') = 'true' THEN 1 ELSE 0 END;
    DECLARE @nhapHo bit = CASE WHEN JSON_VALUE(@js, '$.tichLuy.gioDuyet100') = 'true' OR JSON_VALUE(@js, '$.tichLuy.truongPhong.bat') = 'true' THEN 1 ELSE 0 END;
    CREATE TABLE #nh (TaiKhoanId uniqueidentifier PRIMARY KEY, QL uniqueidentifier);
    IF @nhapHo = 1
        INSERT INTO #nh (TaiKhoanId, QL)
        SELECT x.Id, dbo.fn_QCV_NguoiDuyetMacDinh(x.Id) FROM (
            SELECT DISTINCT c.NguoiThucHienId Id FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.SoGioCong, 0) > 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < DATEADD(DAY, 1, @den) AND c.NguoiThucHienId IS NOT NULL) x;
    DELETE FROM #nh WHERE QL IS NULL OR QL = TaiKhoanId;

    -- Giờ theo tài khoản × tháng: tự làm (việc cấp lá, ngày làm thực tế) + duyệt chia
    SELECT g.TaiKhoanId, g.Thang, SUM(g.Gio) Gio
    INTO #gio
    FROM (
        -- Bản 2 (12/12): giờ tự làm = giờ công đã khai từng ngày (DUAN_QUANLYCONGVIEC_CHITIET.SoGioCong theo NgayHoanThanh) — CÙNG NGUỒN KPI (HR_DIEMTHANG GioGoc)
        --   + Thống kê số giờ công; bản 1 cộng cả việc vào tháng/tuần BẮT ĐẦU việc → việc kéo dài lệch tháng (PROD T10: 9/27 người lệch KPI).
        SELECT CASE WHEN nh.QL IS NOT NULL THEN c.NguoiThucHienId ELSE e.Id END TaiKhoanId, MONTH(d.NgayHoanThanh) Thang, CAST(d.SoGioCong AS float) Gio
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d
        JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
        JOIN dbo.TAIKHOAN e ON e.UserName = d.NguoiTao AND ISNULL(e.IsDeleted, 0) = 0
        LEFT JOIN #nh nh ON nh.TaiKhoanId = c.NguoiThucHienId AND nh.QL = e.Id
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.SoGioCong, 0) > 0
          AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < DATEADD(DAY, 1, @den)
          AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC K2 WHERE K2.ParentId = c.Id AND ISNULL(K2.IsDeleted, 0) = 0))
        UNION ALL
        SELECT d.TaiKhoanId, MONTH(d.Ngay), CAST(d.Gio AS float)
        FROM dbo.fn_QCV_GioDuyetChiaNgay(@tu, @den) d
    ) g
    WHERE g.TaiKhoanId IN (SELECT TaiKhoanId FROM #tk)
    GROUP BY g.TaiKhoanId, g.Thang;

    -- Một dòng / nhân sự
    ;WITH ns AS (
        SELECT k.NhanSuId,
               MIN(CAST(k.TaiKhoanId AS varchar(36))) IdChinh,
               MAX(NULLIF(k.TenNs, '')) TenNs, MAX(NULLIF(k.TenTk, '')) TenTk
        FROM #tk k GROUP BY k.NhanSuId
    )
    SELECT CAST(ns.IdChinh AS uniqueidentifier) AS Id,
           ISNULL(ns.TenNs, ns.TenTk) AS NguoiThucHien,
           SUM(CASE WHEN g.Thang = 1 THEN g.Gio ELSE 0 END) Thang1,  SUM(CASE WHEN g.Thang = 2 THEN g.Gio ELSE 0 END) Thang2,
           SUM(CASE WHEN g.Thang = 3 THEN g.Gio ELSE 0 END) Thang3,  SUM(CASE WHEN g.Thang = 4 THEN g.Gio ELSE 0 END) Thang4,
           SUM(CASE WHEN g.Thang = 5 THEN g.Gio ELSE 0 END) Thang5,  SUM(CASE WHEN g.Thang = 6 THEN g.Gio ELSE 0 END) Thang6,
           SUM(CASE WHEN g.Thang = 7 THEN g.Gio ELSE 0 END) Thang7,  SUM(CASE WHEN g.Thang = 8 THEN g.Gio ELSE 0 END) Thang8,
           SUM(CASE WHEN g.Thang = 9 THEN g.Gio ELSE 0 END) Thang9,  SUM(CASE WHEN g.Thang = 10 THEN g.Gio ELSE 0 END) Thang10,
           SUM(CASE WHEN g.Thang = 11 THEN g.Gio ELSE 0 END) Thang11, SUM(CASE WHEN g.Thang = 12 THEN g.Gio ELSE 0 END) Thang12,
           SUM(ISNULL(g.Gio, 0)) TongSoGioNam
    FROM ns
    JOIN #tk k ON k.NhanSuId = ns.NhanSuId
    LEFT JOIN #gio g ON g.TaiKhoanId = k.TaiKhoanId
    GROUP BY ns.IdChinh, ns.TenNs, ns.TenTk
    ORDER BY TongSoGioNam DESC;
END;
GO
