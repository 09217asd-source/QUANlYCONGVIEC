/* 11/12/2026 — «Mô tả smartbee» hình 45: Chấm công – Thu nhập › Tiền lương › NHẬP GIỜ CÔNG OT (+ hình 42 tab «Duyệt OT»).
   Trạng thái: DEV ✓ 11/12/2026 · PROD ✓ 11/12/2026 (chủ dự án «chạy PROD»; chỉ đọc, md5 DEV = PROD).
   CHỈ ĐỌC. CREATE OR ALTER, chạy lại được. Màn /Luong/GioOT → FE /Payroll/TncnApi/ot-ds (quyền xem phân hệ Lương) → BE ThueTncnService.
   Nguồn DUY NHẤT = luồng sẵn có của Quản lý công việc (không tạo bảng / luồng duyệt mới):
     · giờ OT = DUAN_QUANLYCONGVIEC_CHITIET.IsOT = 1 (việc con), người = người thực hiện việc chính, ngày = NgayHoanThanh (như Sổ lương
       sp_ThongKe_SoGioCongNhanVien / fn_CC_OT_TrangThai);
     · trạng thái: DUYET = việc con đã duyệt (CT.TrangThaiId = 6) + việc chính hoàn thành · CHO_CON = việc chính hoàn thành, việc con chưa duyệt
       (Sổ lương đã tính) · CHO_HT = việc chính chưa hoàn thành (Sổ lương chưa tính);
     · người xác nhận = người kiểm tra việc chính (NguoiKiemTraId); duyệt / sửa vẫn ở popup công việc (Duyệt việc con) — màn này chỉ hiện + mở việc;
     · đơn giá = OvertimeAmount của bảng lương tháng ÷ giờ OT Sổ lương đã tính (DUYET + CHO_CON) — chưa có bảng lương thì để trống.
   @ThamSo JSON: Nam, Thang (mặc định tháng này), PhongBanId, Nhom ('NS01'…'NS04'), TrangThai ('DUYET'|'CHO'), TkId. Trả 1 cột Json. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_OT_DanhSach
    @ThamSo NVARCHAR(MAX) = NULL, @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @nam INT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), YEAR(@homNay)),
            @thang INT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT), MONTH(@homNay)),
            @pb UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.PhongBanId') AS UNIQUEIDENTIFIER),
            @nhom VARCHAR(5) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.Nhom'))), ''),
            @tt VARCHAR(10) = NULLIF(UPPER(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.TrangThai')))), ''),
            @tk UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.TkId') AS UNIQUEIDENTIFIER);
    IF @thang NOT BETWEEN 1 AND 12 OR @nam NOT BETWEEN 2000 AND 2100 THROW 52301, N'Tháng không hợp lệ.', 1;
    IF @pb = '00000000-0000-0000-0000-000000000000' SET @pb = NULL;
    IF @tk = '00000000-0000-0000-0000-000000000000' SET @tk = NULL;
    DECLARE @tu DATE = DATEFROMPARTS(@nam, @thang, 1); DECLARE @den DATE = EOMONTH(@tu);

    /* ánh xạ loại → nhóm NS (dùng chung cấu hình Tổng quan nhân sự, như sp_HR_Luong_TongThuNhap) */
    DECLARE @map TABLE (Loai INT PRIMARY KEY, Nhom VARCHAR(5));
    DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NS_NHOM_TONGQUAN');
    IF ISJSON(@cfg) = 1
        INSERT @map (Loai, Nhom)
        SELECT DISTINCT TRY_CAST(v.value AS INT), g.[key] FROM OPENJSON(@cfg) g CROSS APPLY OPENJSON(g.value) v
        WHERE g.[key] IN ('NS01', 'NS02', 'NS03', 'NS04') AND TRY_CAST(v.value AS INT) IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM OPENJSON(@cfg) g2 CROSS APPLY OPENJSON(g2.value) v2 WHERE TRY_CAST(v2.value AS INT) = TRY_CAST(v.value AS INT) AND g2.[key] < g.[key]);
    IF NOT EXISTS (SELECT 1 FROM @map)
        INSERT @map VALUES (1, 'NS01'), (2, 'NS01'), (4, 'NS01'), (5, 'NS01'), (6, 'NS01'), (3, 'NS02'), (8, 'NS02'), (7, 'NS04'), (9, 'NS04');

    CREATE TABLE #D (ChiTietId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TkId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER NULL, Ngay DATE, Gio DECIMAL(7, 2),
                     TrangThai VARCHAR(10), NoiDung NVARCHAR(500), LyDo NVARCHAR(1000), TenCongViec NVARCHAR(1000), DuAnId UNIQUEIDENTIFIER NULL,
                     KiemTraId UNIQUEIDENTIFIER NULL, NgayDuyet DATETIME NULL);
    INSERT #D
    SELECT ct.Id, cv.Id, cv.NguoiThucHienId, NULL, CAST(ct.NgayHoanThanh AS DATE), CAST(ISNULL(ct.SoGioCong, 0) AS DECIMAL(7, 2)),
           CASE WHEN cv.TrangThaiId = 6 AND ct.TrangThaiId = 6 THEN 'DUYET' WHEN cv.TrangThaiId = 6 THEN 'CHO_CON' ELSE 'CHO_HT' END,
           LEFT(ct.TenCongViecCon, 500), LEFT(ct.LyDoOT, 1000), LEFT(cv.TenCongViec, 1000), cv.DuAnId, cv.NguoiKiemTraId,
           CASE WHEN ct.TrangThaiId = 6 THEN ct.NgaySua END
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId AND ISNULL(cv.IsDeleted, 0) = 0
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.IsOT = 1 AND ISNULL(ct.SoGioCong, 0) > 0
      AND ct.NgayHoanThanh >= @tu AND ct.NgayHoanThanh < DATEADD(DAY, 1, @den)
      AND cv.NguoiThucHienId IS NOT NULL AND (@tk IS NULL OR cv.NguoiThucHienId = @tk);

    /* tài khoản → hồ sơ: ưu tiên TAIKHOAN.NhanSuId, thiếu mới theo MaNV / UserName = MaNhanSu */
    UPDATE d SET NhanSuId = COALESCE(t.NhanSuId, (SELECT TOP 1 n.Id FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 0 AND n.MaNhanSu IN (t.MaNV, t.UserName)))
    FROM #D d JOIN dbo.TAIKHOAN t ON t.Id = d.TkId;

    CREATE TABLE #N (TkId UNIQUEIDENTIFIER PRIMARY KEY, NhanSuId UNIQUEIDENTIFIER NULL, HoTen NVARCHAR(300), UserName NVARCHAR(100), MaNhanSu NVARCHAR(100),
                     PhongBanId UNIQUEIDENTIFIER NULL, PhongBan NVARCHAR(300), Nhom VARCHAR(5), GioTinh DECIMAL(9, 2), OtTien DECIMAL(18, 0) NULL, DonGia DECIMAL(18, 0) NULL);
    INSERT #N (TkId, NhanSuId, HoTen, UserName, MaNhanSu, PhongBanId, PhongBan, Nhom, GioTinh)
    SELECT x.TkId, x.NhanSuId, COALESCE(n.HoTen, LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), t.UserName), t.UserName, n.MaNhanSu,
           COALESCE(n.PhongBanId, t.PhongBanId), pb.TenGoi, ISNULL(m.Nhom, 'KHAC'), x.GioTinh
    FROM (SELECT TkId, MAX(CAST(NhanSuId AS VARCHAR(36))) AS NsS, SUM(CASE WHEN TrangThai <> 'CHO_HT' THEN Gio ELSE 0 END) AS GioTinh FROM #D GROUP BY TkId) x0
    CROSS APPLY (SELECT x0.TkId, TRY_CAST(x0.NsS AS UNIQUEIDENTIFIER) AS NhanSuId, x0.GioTinh) x
    JOIN dbo.TAIKHOAN t ON t.Id = x.TkId
    LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = x.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = COALESCE(n.PhongBanId, t.PhongBanId)
    OUTER APPLY (SELECT TOP 1 l.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(x.NhanSuId, @den) l) lo
    LEFT JOIN @map m ON m.Loai = lo.LoaiNhanVienId;
    UPDATE nn SET OtTien = b.OvertimeAmount, DonGia = CASE WHEN nn.GioTinh > 0 AND ISNULL(b.OvertimeAmount, 0) > 0 THEN ROUND(b.OvertimeAmount / nn.GioTinh, 0) END
    FROM #N nn CROSS APPLY (SELECT TOP 1 bl.OvertimeAmount FROM dbo.HR_BANGLUONG_THANG bl WHERE bl.NhanSuId = nn.NhanSuId AND bl.Nam = @nam AND bl.Thang = @thang AND ISNULL(bl.IsDeleted, 0) = 0) b;

    /* lọc */
    DELETE nn FROM #N nn WHERE (@pb IS NOT NULL AND ISNULL(nn.PhongBanId, '00000000-0000-0000-0000-000000000000') <> @pb) OR (@nhom IS NOT NULL AND nn.Nhom <> @nhom);
    DELETE d FROM #D d WHERE NOT EXISTS (SELECT 1 FROM #N nn WHERE nn.TkId = d.TkId);
    DECLARE @dsPb NVARCHAR(MAX) = (SELECT DISTINCT Id = nn.PhongBanId, Ten = nn.PhongBan FROM #N nn WHERE nn.PhongBanId IS NOT NULL FOR JSON PATH);

    SELECT (SELECT Nam = @nam, Thang = @thang,
            Tong = JSON_QUERY((SELECT TongGio = ISNULL(SUM(d.Gio), 0),
                                      GioDuyet = ISNULL(SUM(CASE WHEN d.TrangThai = 'DUYET' THEN d.Gio END), 0),
                                      GioChoCon = ISNULL(SUM(CASE WHEN d.TrangThai = 'CHO_CON' THEN d.Gio END), 0),
                                      GioChoHt = ISNULL(SUM(CASE WHEN d.TrangThai = 'CHO_HT' THEN d.Gio END), 0),
                                      SoNguoi = COUNT(DISTINCT d.TkId), SoViec = COUNT(DISTINCT d.CongViecId),
                                      ChiPhi = ISNULL(SUM(CASE WHEN d.TrangThai <> 'CHO_HT' THEN d.Gio * nn.DonGia END), 0)
                               FROM #D d JOIN #N nn ON nn.TkId = d.TkId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            DsPhongBan = JSON_QUERY(ISNULL(@dsPb, '[]')),
            Ds = JSON_QUERY(ISNULL((SELECT d.ChiTietId, d.CongViecId, d.TkId, nn.HoTen, nn.UserName, nn.MaNhanSu, nn.Nhom, nn.PhongBan,
                                           da.MaDuAn, da.TenDuAn, d.TenCongViec, d.NoiDung, d.LyDo, Ngay = CONVERT(VARCHAR(10), d.Ngay, 23), d.Gio, d.TrangThai,
                                           NguoiXacNhan = LTRIM(RTRIM(ISNULL(kt.HoLot, N'') + N' ' + ISNULL(kt.Ten, N''))), NgayDuyet = CONVERT(VARCHAR(16), d.NgayDuyet, 120),
                                           nn.DonGia, ThanhTien = CASE WHEN d.TrangThai <> 'CHO_HT' THEN ROUND(d.Gio * nn.DonGia, 0) END
                                    FROM #D d JOIN #N nn ON nn.TkId = d.TkId
                                    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = d.DuAnId
                                    LEFT JOIN dbo.TAIKHOAN kt ON kt.Id = d.KiemTraId
                                    WHERE @tt IS NULL OR (@tt = 'DUYET' AND d.TrangThai = 'DUYET') OR (@tt = 'CHO' AND d.TrangThai <> 'DUYET')
                                    ORDER BY nn.HoTen, d.Ngay FOR JSON PATH), '[]'))
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
