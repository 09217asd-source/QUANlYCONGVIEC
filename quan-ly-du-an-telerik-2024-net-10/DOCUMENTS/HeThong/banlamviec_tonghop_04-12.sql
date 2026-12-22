/* =====================================================================================
   04/12/2026 — BÀN LÀM VIỆC: các thẻ tổng hợp còn thiếu theo hình Drive (nhóm 1: «TỔNG HỢP CHI NĂM», «TH CÔNG VIỆC NĂM»,
   «TỔNG HỢP GIẢI NGÂN DỰ ÁN NĂM», «TỔNG HỢP THU NĂM», Dashboard «DỰ ÁN ĐANG THỰC HIỆN / CÔNG VIỆC ĐANG THỰC HIỆN / LỊCH CÔNG TÁC / lịch tháng»).
   SP MỚI CHỈ ĐỌC. Chạy giống hệt trên DEV và PROD. Không thêm quyền: số liệu tài chính toàn công ty CHỈ trả khi quản trị (fn_QCV_LaQuanTri),
   việc / lịch công tác: quản trị = toàn công ty, người khác = của chính mình.
   Nguồn (dùng lại, không tính riêng):
     · Chi theo khoản mục  : fn_DUAN_ChiPhiThucTe (một nguồn chi phí, TinhVao=1) + DUAN_PHANBO_CHIPHINHANSU (lương phân bổ theo giờ công)
         Nhân công = lương phân bổ + tiền công thời vụ · Quản lý = tạm ứng công tác + chi định kỳ · Vật tư, SXC = còn lại (tự chi, phiếu chi, đề nghị TT, ghi nhận, thực hiện)
       Kế hoạch = DUAN_KEHOACH_CHIPHI phiên bản mới nhất mỗi dự án (TongChiPhiKeHoach)
     · Giải ngân           : DUAN_QUANLYDUAN_GIAINGAN theo quý / DUAN_QUANLYDUAN_KEHOACHVON năm (QLDA 360 phase 3)
     · Thu                 : đợt thanh toán hợp đồng — kế hoạch theo NgayDuKien, thực thu (DaThanhToan) theo NgayThucTe
     · Công việc theo quý  : việc lá có hạn trong quý — đã hoàn thành / tổng
   Bổ sung (cùng ngày): bộ 8–11 theo mẫu «Managerin» — ô số, việc theo trạng thái, nghỉ hôm nay, khách hàng thanh toán gần đây (8 và 11 chỉ đủ số khi quản trị); bộ 12 — việc trong tuần (dòng thời gian).
   @iJson: {Nam, Thang (lịch tháng; mặc định tháng hiện tại)}
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HT_BanLamViec_TongHop
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Hom date = CAST(GETDATE() AS date),
            @QT bit = dbo.fn_QCV_LaQuanTri(@iUserName),
            @Toi uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @Nam int = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS int), YEAR(@Hom)),
            @Thang int = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Thang') AS int), MONTH(@Hom));
    IF @Nam < 2000 OR @Nam > 2100 SET @Nam = YEAR(@Hom);
    IF @Thang < 1 OR @Thang > 12 SET @Thang = MONTH(@Hom);
    DECLARE @Tu date = DATEFROMPARTS(@Nam, 1, 1), @Den date = DATEFROMPARTS(@Nam, 12, 31);
    DECLARE @DenChi date = CASE WHEN @Den > @Hom THEN @Hom ELSE @Den END;
    DECLARE @T1 date = DATEFROMPARTS(@Nam, @Thang, 1);
    DECLARE @T2 date = EOMONTH(@T1);
    DECLARE @Tuan1 date = DATEADD(DAY, -((DATEPART(WEEKDAY, @Hom) + @@DATEFIRST - 2) % 7), @Hom);   -- thứ Hai tuần này

    -- 0: đầu
    SELECT QuanTri = @QT, Nam = @Nam, Thang = @Thang, HomNay = @Hom, DenNgayChi = @DenChi;

    -- 1: chi theo khoản mục (quản trị)
    IF @QT = 1
    BEGIN
        ;WITH c AS (
            SELECT Muc = CASE WHEN f.Nguon = 'THOIVU' THEN 'NC' WHEN f.Nguon IN ('CONGTAC', 'DINHKY') THEN 'QL' ELSE 'VT' END, f.SoTien
            FROM dbo.fn_DUAN_ChiPhiThucTe(@Tu, @DenChi) f WHERE ISNULL(f.TinhVao, 1) = 1
            UNION ALL
            SELECT 'NC', p.ChiPhiPhanBo FROM dbo.DUAN_PHANBO_CHIPHINHANSU p
            WHERE ISNULL(p.IsDeleted, 0) = 0 AND p.Nam = @Nam AND DATEFROMPARTS(p.Nam, p.Thang, 1) <= @DenChi)
        SELECT m.Muc, m.Ten, SoTien = ISNULL((SELECT SUM(CAST(c.SoTien AS decimal(19, 0))) FROM c WHERE c.Muc = m.Muc), 0),
               KeHoach = (SELECT SUM(CAST(k.TongChiPhiKeHoach AS decimal(19, 0))) FROM dbo.DUAN_KEHOACH_CHIPHI k
                          WHERE ISNULL(k.IsDeleted, 0) = 0
                            AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI k2 WHERE k2.DuAnId = k.DuAnId AND ISNULL(k2.IsDeleted, 0) = 0
                                            AND (ISNULL(k2.PhienBan, 0) > ISNULL(k.PhienBan, 0) OR (ISNULL(k2.PhienBan, 0) = ISNULL(k.PhienBan, 0) AND k2.NgayTao > k.NgayTao))))
        FROM (VALUES ('NC', N'Nhân công', 1), ('VT', N'Vật tư, SXC', 2), ('QL', N'Quản lý', 3)) m(Muc, Ten, Tt)
        ORDER BY m.Tt;
    END
    ELSE SELECT Muc = CAST(NULL AS varchar(2)), Ten = CAST(NULL AS nvarchar(20)), SoTien = CAST(NULL AS decimal(19, 0)), KeHoach = CAST(NULL AS decimal(19, 0)) WHERE 1 = 0;

    -- 2: công việc theo quý (việc lá có hạn trong năm)
    SELECT q.Quy,
           Tong = COUNT(c.Id),
           Xong = SUM(CASE WHEN c.TrangThaiId = 6 THEN 1 ELSE 0 END),
           Tre = SUM(CASE WHEN ISNULL(c.TrangThaiId, 0) <> 6 AND CAST(c.DuKienDenNgay AS date) < @Hom THEN 1 ELSE 0 END)
    FROM (VALUES (1), (2), (3), (4)) q(Quy)
    LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c
           ON ISNULL(c.IsDeleted, 0) = 0 AND c.DuKienDenNgay IS NOT NULL
          AND YEAR(c.DuKienDenNgay) = @Nam AND DATEPART(QUARTER, c.DuKienDenNgay) = q.Quy
          AND (@QT = 1 OR c.NguoiThucHienId = @Toi)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)
    GROUP BY q.Quy ORDER BY q.Quy;

    -- 3: giải ngân theo quý (quản trị)
    SELECT q.Quy,
           GiaiNgan = ISNULL((SELECT SUM(CAST(g.SoTien AS decimal(19, 0))) FROM dbo.DUAN_QUANLYDUAN_GIAINGAN g
                              WHERE ISNULL(g.IsDeleted, 0) = 0 AND YEAR(g.NgayGiaiNgan) = @Nam AND DATEPART(QUARTER, g.NgayGiaiNgan) = q.Quy), 0),
           KeHoachVon = ISNULL((SELECT SUM(CAST(v.SoVonKeHoach AS decimal(19, 0))) FROM dbo.DUAN_QUANLYDUAN_KEHOACHVON v
                                WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.Nam = @Nam), 0)
    FROM (VALUES (1), (2), (3), (4)) q(Quy) WHERE @QT = 1 ORDER BY q.Quy;

    -- 4: thu theo quý (quản trị): đợt thanh toán hợp đồng
    SELECT q.Quy,
           KeHoach = ISNULL((SELECT SUM(CAST(d.SoTien AS decimal(19, 0))) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
                             WHERE ISNULL(d.IsDeleted, 0) = 0 AND YEAR(d.NgayDuKien) = @Nam AND DATEPART(QUARTER, d.NgayDuKien) = q.Quy), 0),
           ThucThu = ISNULL((SELECT SUM(CAST(d.SoTien AS decimal(19, 0))) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
                             WHERE ISNULL(d.IsDeleted, 0) = 0 AND d.DaThanhToan = 1
                               AND YEAR(COALESCE(d.NgayThucTe, d.NgayDuKien)) = @Nam AND DATEPART(QUARTER, COALESCE(d.NgayThucTe, d.NgayDuKien)) = q.Quy), 0)
    FROM (VALUES (1), (2), (3), (4)) q(Quy) WHERE @QT = 1 ORDER BY q.Quy;

    -- 5: dự án / việc đang thực hiện (của tôi; quản trị: toàn công ty)
    ;WITH v AS (
        SELECT c.Id, c.DuAnId, c.TrangThaiId, c.DuKienDenNgay, c.NgayHoanThanh,
               Gio = COALESCE(NULLIF(c.SoGioCong, 0), NULLIF(c.SoGioThucTe, 0), c.GioCongDuKien, 0)
        FROM dbo.DUAN_QUANLYCONGVIEC c
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND (@QT = 1 OR c.NguoiThucHienId = @Toi)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)
          AND (ISNULL(c.TrangThaiId, 0) <> 6 OR CAST(c.NgayHoanThanh AS date) >= DATEADD(DAY, -30, @Hom)))
    SELECT SoDuAn = (SELECT COUNT(DISTINCT DuAnId) FROM v WHERE ISNULL(TrangThaiId, 0) <> 6 AND DuAnId IS NOT NULL),
           Tong = COUNT(*),
           DangLam = SUM(CASE WHEN ISNULL(TrangThaiId, 0) <> 6 THEN 1 ELSE 0 END),
           Xong = SUM(CASE WHEN TrangThaiId = 6 THEN 1 ELSE 0 END),
           Tre = SUM(CASE WHEN ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) < @Hom THEN 1 ELSE 0 END),
           GioTuan = ISNULL(SUM(CASE WHEN TrangThaiId = 6 AND CAST(NgayHoanThanh AS date) BETWEEN @Tuan1 AND @Hom THEN CAST(Gio AS float) END), 0),
           GioChuan = CASE WHEN @QT = 1 THEN NULL ELSE 40 END,
           SapHan = (SELECT MIN(CAST(DuKienDenNgay AS date)) FROM v WHERE ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) >= @Hom)
    FROM v;

    -- 6: công việc đang thực hiện (5 việc gần hạn nhất của tôi — quản trị cũng chỉ việc của mình cho gọn)
    SELECT TOP 5 Id = CAST(c.Id AS varchar(36)), c.TenCongViec, da.MaDuAn, Han = CAST(c.DuKienDenNgay AS date), c.TrangThaiId,
           SoViecCon = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0),
           Tre = CASE WHEN CAST(c.DuKienDenNgay AS date) < @Hom THEN 1 ELSE 0 END
    FROM dbo.DUAN_QUANLYCONGVIEC c
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NguoiThucHienId = @Toi AND ISNULL(c.TrangThaiId, 0) <> 6
    ORDER BY CASE WHEN c.DuKienDenNgay IS NULL THEN 1 ELSE 0 END, c.DuKienDenNgay, c.TenCongViec;

    -- 7: lịch công tác trong tháng (quản trị: tất cả; khác: lịch có mình trong thành phần hoặc mình tạo)
    SELECT TOP 200 Id = CAST(l.Id AS varchar(36)), Ngay = CAST(l.ThoiGianDi AS date), Gio = FORMAT(l.ThoiGianDi, 'HH:mm'),
           Ve = CAST(l.ThoiGianVe AS date), l.NoiDung, l.DiaDiem, da.MaDuAn
    FROM dbo.DANGKYLICHCONGTAC l
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = l.DuAnId
    WHERE ISNULL(l.IsDeleted, 0) = 0
      AND CAST(l.ThoiGianDi AS date) <= @T2 AND CAST(ISNULL(l.ThoiGianVe, l.ThoiGianDi) AS date) >= @T1
      AND (@QT = 1 OR EXISTS (SELECT 1 FROM dbo.DANGKYLICHCONGTAC_THANHPHAN t WHERE t.LienKetID = l.Id AND t.ThanhPhanId = @Toi)
           OR EXISTS (SELECT 1 FROM dbo.DANGKYLICHCONGTAC_THANHPHAN t JOIN dbo.TAIKHOAN a ON a.Id = @Toi WHERE t.LienKetID = l.Id AND t.ThanhPhanId = a.NhanSuId))
    ORDER BY l.ThoiGianDi;
    /* ===== 8–11 (04/12/2026, mẫu «Managerin» Dashboard): ô số tổng quan · việc theo trạng thái · nghỉ hôm nay · khách hàng thanh toán gần đây ===== */
    -- 8: ô số (quản trị: toàn công ty; khác: của mình — khách hàng / nhân sự để NULL)
    SELECT SoDuAn = CASE WHEN @QT = 1 THEN (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DM_GIAIDOANDUAN g ON g.Id = d.GiaiDoanId
                                            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(g.Ma, '') <> 'GD05' AND ISNULL(d.TienDo, 0) < 100)
                         ELSE (SELECT COUNT(DISTINCT c.DuAnId) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NguoiThucHienId = @Toi AND ISNULL(c.TrangThaiId, 0) <> 6) END,
           SoKhachHang = CASE WHEN @QT = 1 THEN (SELECT COUNT(*) FROM dbo.DM_CHUDAUTU WHERE ISNULL(IsDeleted, 0) = 0) END,
           SoViecMo = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6 AND (@QT = 1 OR c.NguoiThucHienId = @Toi)
                         AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)),
           SoNhanSu = CASE WHEN @QT = 1 THEN (SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1) END;

    -- 9: công việc theo trạng thái (việc lá đang mở + hoàn thành trong năm; quản trị: toàn công ty, khác: của mình)
    SELECT TrangThaiId = ISNULL(c.TrangThaiId, 1), Ten = ISNULL(t.TenTrangThai, N'Mới tạo'), SoViec = COUNT(*),
           QuaHan = SUM(CASE WHEN ISNULL(c.TrangThaiId, 0) <> 6 AND CAST(c.DuKienDenNgay AS date) < @Hom THEN 1 ELSE 0 END)
    FROM dbo.DUAN_QUANLYCONGVIEC c LEFT JOIN dbo.DM_TRANGTHAI t ON t.Id = c.TrangThaiId
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND (@QT = 1 OR c.NguoiThucHienId = @Toi)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)
      AND (ISNULL(c.TrangThaiId, 0) <> 6 OR YEAR(c.NgayHoanThanh) = @Nam)
    GROUP BY ISNULL(c.TrangThaiId, 1), ISNULL(t.TenTrangThai, N'Mới tạo'), t.ThuTu ORDER BY ISNULL(t.ThuTu, 0);

    -- 10: nghỉ hôm nay (đơn đã gửi: chờ duyệt / đã duyệt). Quản trị: toàn công ty; khác: cùng phòng ban
    SELECT TOP 30 HoTen = NULLIF(LTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N'')), N''), a.UserName, PhongBan = pb.TenGoi, LoaiPhep = lp.TenGoi,
           TuNgay = CAST(n.TuNgay AS date), DenNgay = CAST(n.DenNgay AS date), n.TrangThaiDuyetId
    FROM dbo.NS_NGHIPHEP n JOIN dbo.TAIKHOAN a ON a.Id = n.UserId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId LEFT JOIN dbo.DM_LOAIPHEP lp ON lp.Id = n.LoaiPhepId
    WHERE ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (1, 2) AND CAST(n.TuNgay AS date) <= @Hom AND CAST(n.DenNgay AS date) >= @Hom
      AND (@QT = 1 OR a.PhongBanId = (SELECT PhongBanId FROM dbo.TAIKHOAN WHERE Id = @Toi))
    ORDER BY n.TrangThaiDuyetId, a.Ten;

    -- 11: khách hàng thanh toán gần đây (quản trị): đợt thanh toán hợp đồng
    SELECT TOP 8 KhachHang = COALESCE(NULLIF(cd.TenToChuc, N''), NULLIF(da.ChuDauTu, N''), N'(chưa gắn khách hàng)'), da.MaDuAn, d.TenDot, d.SoDot,
           SoTien = CAST(d.SoTien AS decimal(19, 0)), Ngay = CAST(COALESCE(d.NgayThucTe, d.NgayDuKien) AS date), DaThanhToan = CAST(ISNULL(d.DaThanhToan, 0) AS bit),
           QuaHan = CAST(CASE WHEN ISNULL(d.DaThanhToan, 0) = 0 AND d.NgayDuKien < @Hom THEN 1 ELSE 0 END AS bit), DuAnId = CAST(da.Id AS varchar(36))
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
    JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = d.DuAnId
    LEFT JOIN dbo.DM_CHUDAUTU cd ON cd.Id = da.ChuDauTuId
    WHERE @QT = 1 AND ISNULL(d.IsDeleted, 0) = 0 AND COALESCE(d.NgayThucTe, d.NgayDuKien) IS NOT NULL
    ORDER BY CASE WHEN ISNULL(d.DaThanhToan, 0) = 0 AND d.NgayDuKien < @Hom THEN 0 ELSE 1 END, ABS(DATEDIFF(DAY, @Hom, COALESCE(d.NgayThucTe, d.NgayDuKien)));
    -- 12: việc trong tuần (dòng thời gian Thứ 2 → CN; hình «BC cá nhân-3/4/5»): việc lá của tôi có hạn trong tuần hoặc hoàn thành trong tuần
    DECLARE @CuoiTuan date = DATEADD(DAY, 6, @Tuan1);
    SELECT TOP 80 Id = CAST(c.Id AS varchar(36)), c.TenCongViec, da.MaDuAn, NhomViec = p.TenCongViec,
           Ngay = CASE WHEN c.TrangThaiId = 6 AND CAST(c.NgayHoanThanh AS date) BETWEEN @Tuan1 AND @CuoiTuan THEN CAST(c.NgayHoanThanh AS date) ELSE CAST(c.DuKienDenNgay AS date) END,
           TinhTrang = CASE WHEN c.TrangThaiId = 6 THEN 'XONG'
                            WHEN CAST(c.DuKienDenNgay AS date) < @Hom THEN 'TRE'
                            WHEN CAST(c.DuKienDenNgay AS date) <= DATEADD(DAY, 1, @Hom) THEN 'SAP' ELSE 'DANG' END
    FROM dbo.DUAN_QUANLYCONGVIEC c
    LEFT JOIN dbo.DUAN_QUANLYCONGVIEC p ON p.Id = c.ParentId
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NguoiThucHienId = @Toi
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)
      AND (   (c.TrangThaiId = 6 AND CAST(c.NgayHoanThanh AS date) BETWEEN @Tuan1 AND @CuoiTuan)
           OR (ISNULL(c.TrangThaiId, 0) <> 6 AND CAST(c.DuKienDenNgay AS date) BETWEEN @Tuan1 AND @CuoiTuan))
    ORDER BY 5, c.TenCongViec;
END
GO
