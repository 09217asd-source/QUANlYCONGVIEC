/* =====================================================================================================================
   BÀN LÀM VIỆC: SỐ TÀI CHÍNH TOÀN CÔNG TY THEO QUYỀN XEM «DASHBOARD TÀI CHÍNH» (07/12/2026)
   Chủ dự án: «kiểm tra lại quyền của bà hienltt … theo những màn hình thiết kế (Drive Smartbee) … nếu thiếu thì bổ sung quyền và chức năng».
   Vướng: thẻ chi năm theo khoản mục / giải ngân – thu theo quý / khách hàng thanh toán + «Tổng quan công ty» (hình nhóm 1, 16) chỉ trả khi
          fn_QCV_LaQuanTri (ceo hoặc vai trò Quản trị) → người làm tài chính (vd hienltt, vai trò Nhân viên cơ bản + nhóm Tài chính – Kế toán) không thấy.
   Sửa: thêm cờ @TC = quản trị HOẶC có quyền XEM dashboardtaichinhcontroller (quyền hiệu lực: fn_HT_QuyenRieng_MaVaiTro vai trò ∪ nhóm ∪ cấp thêm HT_QUYEN_RIENG, trừ hạn chế — không phụ thuộc SYS_MENU).
        sp_HT_BanLamViec_TongHop: bộ 1, 3, 4, 11 theo @TC; trả thêm cột XemTaiChinh ở bộ 0. Việc / lịch / nghỉ / ô số toàn công ty vẫn theo @QT.
        sp_HT_BanLamViec_Dashboard: @QT mở cho người xem Dashboard tài chính (cả bảng chỉ đọc). FE sb-banlamviec.js đọc XemTaiChinh.
   Chỉ đọc, không ghi dữ liệu. Bản trước: DOCUMENTS/HeThong/_saoluu_banlamviec_truoc_07-12.sql (md5 TongHop 4bd7944f, Dashboard 9584e650 — DEV = PROD).
   Đã chạy: DEV 07/12/2026 · PROD 07/12/2026 (chủ dự án «Chạy PROD») — md5 TongHop 7a8f4926, Dashboard 9383e650 DEV = PROD. Mở thêm trên PROD: hienltt, vietlq, sontc, hailq, hieutc (có Xem Dashboard tài chính)
   ===================================================================================================================== */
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
    -- 07/12/2026: số tài chính toàn công ty (chi theo khoản mục, giải ngân / thu theo quý, khách hàng thanh toán, tổng quan công ty) còn mở cho người có quyền
    -- XEM «Dashboard tài chính» (quyền dùng chung, hình Drive nhóm 1/16). Việc / lịch / nghỉ / ô số toàn công ty vẫn chỉ quản trị (@QT).
    DECLARE @TC bit = CAST(CASE WHEN @QT = 1 OR EXISTS (SELECT 1 FROM (SELECT Ma = (ISNULL(V.MaChinh, 0) | ISNULL(V.MaNhom, 0) | ISNULL(R.MaThem, 0)) & ~ISNULL(CASE WHEN R.MaBo & 1 = 1 THEN 63 ELSE R.MaBo END, 0)
                          FROM (SELECT ControllerName = 'dashboardtaichinhcontroller') S
                          LEFT JOIN dbo.fn_HT_QuyenRieng_MaVaiTro(@Toi) V ON V.ControllerName = S.ControllerName
                          LEFT JOIN dbo.HT_QUYEN_RIENG R ON R.TaiKhoanId = @Toi AND R.ControllerName = S.ControllerName) x WHERE x.Ma & 1 = 1) THEN 1 ELSE 0 END AS bit);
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
    SELECT QuanTri = @QT, XemTaiChinh = @TC, Nam = @Nam, Thang = @Thang, HomNay = @Hom, DenNgayChi = @DenChi;

    -- 1: chi theo khoản mục (quản trị / xem Dashboard tài chính)
    IF @TC = 1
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
    FROM (VALUES (1), (2), (3), (4)) q(Quy) WHERE @TC = 1 ORDER BY q.Quy;

    -- 4: thu theo quý (quản trị): đợt thanh toán hợp đồng
    SELECT q.Quy,
           KeHoach = ISNULL((SELECT SUM(CAST(d.SoTien AS decimal(19, 0))) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
                             WHERE ISNULL(d.IsDeleted, 0) = 0 AND YEAR(d.NgayDuKien) = @Nam AND DATEPART(QUARTER, d.NgayDuKien) = q.Quy), 0),
           ThucThu = ISNULL((SELECT SUM(CAST(d.SoTien AS decimal(19, 0))) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
                             WHERE ISNULL(d.IsDeleted, 0) = 0 AND d.DaThanhToan = 1
                               AND YEAR(COALESCE(d.NgayThucTe, d.NgayDuKien)) = @Nam AND DATEPART(QUARTER, COALESCE(d.NgayThucTe, d.NgayDuKien)) = q.Quy), 0)
    FROM (VALUES (1), (2), (3), (4)) q(Quy) WHERE @TC = 1 ORDER BY q.Quy;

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
    WHERE @TC = 1 AND ISNULL(d.IsDeleted, 0) = 0 AND COALESCE(d.NgayThucTe, d.NgayDuKien) IS NOT NULL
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
/* =====================================================================================
   05/12/2026 (lượt 27 rà hình Drive, nhóm 16 — hình «Desktop - 3-4», «Group 1000001454» Dashboard):
   khối «Tổng quan công ty» trên BÀN LÀM VIỆC: 4 ô số có % so với kỳ trước · «Bảng so sánh chi phí» 12 tháng theo 3 nhóm · «Chi tiết nhân sự» nam/nữ.
   SP MỚI CHỈ ĐỌC — không ghi gì. Số toàn công ty CHỈ trả khi quản trị (dbo.fn_QCV_LaQuanTri), người khác nhận LaQuanTri = 0 và các bộ rỗng.
   Dùng lại nguồn có sẵn, cùng cách tính với sp_HT_BanLamViec_TongHop bộ 1 («Tổng hợp chi năm»):
     · Chi phí : dbo.fn_DUAN_ChiPhiThucTe (một nguồn, TinhVao = 1) + DUAN_PHANBO_CHIPHINHANSU (lương phân bổ theo giờ công)
                 NC = lương phân bổ + tiền công thời vụ · QL = tạm ứng công tác + chi định kỳ · VT = còn lại (vật tư, SXC)
     · Nhân sự : hồ sơ THONGTINNHANSU «còn làm tại ngày» theo dbo.fn_HR_NhanSu_LamTrongKy (nguồn duy nhất, theo thời điểm — hôm nay / 01/01);
                 giới tính THONGTINNHANSU.GioiTinhId (0 Nam · 1 Nữ · 2 Khác · NULL chưa khai)
     · Dự án   : DUAN_QUANLYDUAN chưa xoá; giá trị = GiaTriHD
   So sánh: nhân sự / dự án / giá trị DA so với ĐẦU NĂM (tạo trước 01/01); chi trong kỳ = tháng chọn so với tháng trước.
   @iJson: {Nam, Thang} (mặc định năm / tháng hiện tại).
   Bổ sung lượt 28 (05/12, hình «smartbee N- 1 qlv-3» Bàn làm việc): bộ 4–7 — Nhân sự – Tài sản · Quản lý khách hàng · Quản lý đào tạo · Quy trình nội bộ
     · 4 Nhân sự – tài sản : người còn làm theo nhóm (trả lương: loại 1 chính thức, 2 thử việc, 4 tập sự · CTV / khoán / thời vụ: 3, 5, 7, 8, 9 · khác),
                             tài sản cố định / công cụ dụng cụ theo hồ sơ tài sản THONGTINTAISAN (IsCongCuDungCu): số hồ sơ, số lượng, tổng nguyên giá, số hỏng / lỗi
     · 5 Khách hàng        : DM_CHUDAUTU — tổng, mới trong năm, có dự án đang thực hiện; doanh thu = thực thu năm theo đợt thanh toán hợp đồng (như thẻ «Tổng hợp thu năm»)
     · 6 Đào tạo           : NV_QUYETDINHDAOTAOBOIDUONG trong năm (theo NgayQuyetDinh) — số quyết định, số lượt nhân sự, kinh phí
     · 7 Quy trình nội bộ  : phòng ban (sơ đồ tổ chức), tệp đính kèm khai báo tổ chức (GPKD / điều lệ — KT_DINHKEM RefType DONVI),
                             văn bản đến / đi trong năm (DUAN_QUANLYVANBAN), tài liệu hướng dẫn (HETHONG_HUONGDAN)
   Trạng thái chạy: bản lượt 27 (bộ 0–3) DEV + PROD 05/12/2026 (PROD theo lệnh «Chạy lên PROD»); bản bổ sung lượt 28 (bộ 4–7) DEV + PROD 05/12/2026 (PROD theo lệnh «Chạy lên PROD»)
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HT_BanLamViec_Dashboard
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Hom date = CAST(GETDATE() AS date), @QT bit = dbo.fn_QCV_LaQuanTri(@iUserName);
    -- 07/12/2026: «Tổng quan công ty» (hình Drive nhóm 16) mở cả cho người có quyền XEM «Dashboard tài chính» (quyền dùng chung, không tạo quyền mới)
    DECLARE @ToiDb uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @QT = 0 SET @QT = CAST(CASE WHEN 0 = 1 OR EXISTS (SELECT 1 FROM (SELECT Ma = (ISNULL(V.MaChinh, 0) | ISNULL(V.MaNhom, 0) | ISNULL(R.MaThem, 0)) & ~ISNULL(CASE WHEN R.MaBo & 1 = 1 THEN 63 ELSE R.MaBo END, 0)
                          FROM (SELECT ControllerName = 'dashboardtaichinhcontroller') S
                          LEFT JOIN dbo.fn_HT_QuyenRieng_MaVaiTro(@ToiDb) V ON V.ControllerName = S.ControllerName
                          LEFT JOIN dbo.HT_QUYEN_RIENG R ON R.TaiKhoanId = @ToiDb AND R.ControllerName = S.ControllerName) x WHERE x.Ma & 1 = 1) THEN 1 ELSE 0 END AS bit);
    DECLARE @Nam int = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS int), YEAR(@Hom)),
            @Thang int = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Thang') AS int), MONTH(@Hom));
    IF @Nam < 2000 OR @Nam > 2100 SET @Nam = YEAR(@Hom);
    IF @Thang < 1 OR @Thang > 12 SET @Thang = MONTH(@Hom);
    DECLARE @Tu date = DATEFROMPARTS(@Nam, 1, 1), @Den date = DATEFROMPARTS(@Nam, 12, 31);
    DECLARE @DenChi date = CASE WHEN @Den > @Hom THEN @Hom ELSE @Den END;
    DECLARE @T1 date = DATEFROMPARTS(@Nam, @Thang, 1);
    DECLARE @TT1 date = DATEADD(MONTH, -1, @T1);              -- đầu tháng trước

    -- 0: đầu
    SELECT LaQuanTri = @QT, Nam = @Nam, Thang = @Thang, HomNay = @Hom, DenNgayChi = @DenChi;

    IF @QT = 0
    BEGIN
        SELECT Ma = CAST(NULL AS varchar(10)) WHERE 1 = 0;                 -- 1
        SELECT Thang = CAST(NULL AS int) WHERE 1 = 0;                      -- 2
        SELECT GioiTinh = CAST(NULL AS nvarchar(20)) WHERE 1 = 0;          -- 3
        SELECT Nhom = CAST(NULL AS varchar(10)) WHERE 1 = 0;               -- 4
        SELECT TongKH = CAST(NULL AS int) WHERE 1 = 0;                     -- 5
        SELECT SoQuyetDinh = CAST(NULL AS int) WHERE 1 = 0;                -- 6
        SELECT SoPhongBan = CAST(NULL AS int) WHERE 1 = 0;                 -- 7
        RETURN;
    END

    -- chi phí theo tháng của tháng trước năm chọn → cuối năm (đủ cho «tháng trước» của tháng 1)
    SELECT Muc = CASE WHEN f.Nguon = 'THOIVU' THEN 'NC' WHEN f.Nguon IN ('CONGTAC', 'DINHKY') THEN 'QL' ELSE 'VT' END,
           T = DATEFROMPARTS(YEAR(f.Ngay), MONTH(f.Ngay), 1), SoTien = CAST(f.SoTien AS decimal(19, 0))
    INTO #C
    FROM dbo.fn_DUAN_ChiPhiThucTe(DATEADD(MONTH, -1, @Tu), @DenChi) f
    WHERE ISNULL(f.TinhVao, 1) = 1 AND f.Ngay IS NOT NULL;
    INSERT #C (Muc, T, SoTien)
    SELECT 'NC', DATEFROMPARTS(p.Nam, p.Thang, 1), CAST(p.ChiPhiPhanBo AS decimal(19, 0))
    FROM dbo.DUAN_PHANBO_CHIPHINHANSU p
    WHERE ISNULL(p.IsDeleted, 0) = 0 AND p.Thang BETWEEN 1 AND 12
      AND DATEFROMPARTS(p.Nam, p.Thang, 1) >= DATEADD(MONTH, -1, @Tu) AND DATEFROMPARTS(p.Nam, p.Thang, 1) <= @DenChi;

    -- nhân sự còn làm hôm nay / ngày 01/01 của năm chọn (theo thời điểm)
    DECLARE @NgayNs date = CASE WHEN @Nam = YEAR(@Hom) THEN @Hom ELSE @Den END;
    SELECT n.Id, n.GioiTinhId, n.LoaiNhanVienId, Nay = a.CoLam, Dau = b.CoLam
    INTO #NS
    FROM dbo.THONGTINNHANSU n
    CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @NgayNs, @NgayNs) a
    CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @Tu, @Tu) b
    WHERE ISNULL(n.IsDeleted, 0) = 0;

    -- 1: ô số — giá trị hiện tại + giá trị so sánh (kỳ trước)
    DECLARE @NsNay int = (SELECT COUNT(*) FROM #NS WHERE Nay = 1);
    DECLARE @NsDau int = (SELECT COUNT(*) FROM #NS WHERE Dau = 1);
    SELECT Ma = 'NS', Ten = N'Tổng nhân sự', DonVi = N'người', GiaTri = CAST(@NsNay AS decimal(19, 0)), SoSanh = CAST(@NsDau AS decimal(19, 0)), SoVoi = N'đầu năm', Tt = 1
    UNION ALL
    SELECT 'DA', N'Tổng số dự án', N'dự án', COUNT(*), SUM(CASE WHEN d.NgayTao < @Tu THEN 1 ELSE 0 END), N'đầu năm', 2
    FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0
    UNION ALL
    SELECT 'GT', N'Tổng giá trị dự án', N'đồng', ISNULL(SUM(CAST(d.GiaTriHD AS decimal(19, 0))), 0),
           ISNULL(SUM(CASE WHEN d.NgayTao < @Tu THEN CAST(d.GiaTriHD AS decimal(19, 0)) END), 0), N'đầu năm', 3
    FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0
    UNION ALL
    SELECT 'CHI', N'Tổng chi trong kỳ', N'đồng · T' + CAST(@Thang AS nvarchar(2)) + N'/' + CAST(@Nam AS nvarchar(4)),
           ISNULL((SELECT SUM(SoTien) FROM #C WHERE T = @T1), 0), ISNULL((SELECT SUM(SoTien) FROM #C WHERE T = @TT1), 0), N'tháng trước', 4
    ORDER BY Tt;

    -- 2: chi phí 12 tháng của năm theo 3 nhóm (tháng chưa tới = 0)
    SELECT Thang = m.n,
           NC = ISNULL(SUM(CASE WHEN c.Muc = 'NC' THEN c.SoTien END), 0),
           VT = ISNULL(SUM(CASE WHEN c.Muc = 'VT' THEN c.SoTien END), 0),
           QL = ISNULL(SUM(CASE WHEN c.Muc = 'QL' THEN c.SoTien END), 0)
    FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12)) m(n)
    LEFT JOIN #C c ON c.T = DATEFROMPARTS(@Nam, m.n, 1)
    GROUP BY m.n ORDER BY m.n;

    -- 3: nhân sự còn làm theo giới tính (cùng số với ô «Tổng nhân sự»)
    SELECT GioiTinh = CASE GioiTinhId WHEN 0 THEN N'Nam' WHEN 1 THEN N'Nữ' WHEN 2 THEN N'Khác' ELSE N'Chưa khai' END, SoNguoi = COUNT(*)
    FROM #NS WHERE Nay = 1
    GROUP BY GioiTinhId ORDER BY ISNULL(GioiTinhId, 9);

    -- 4: nhân sự – tài sản
    SELECT Nhom = 'TL', Ten = N'Trả lương (chính thức, thử việc, tập sự)', SoNguoi = COUNT(*), SoLuong = CAST(NULL AS decimal(19, 2)), NguyenGia = CAST(NULL AS decimal(19, 0)), SoHong = CAST(NULL AS int), Tt = 1
    FROM #NS WHERE Nay = 1 AND LoaiNhanVienId IN (1, 2, 4)
    UNION ALL
    SELECT 'CTV', N'Cộng tác viên, khoán, thời vụ', COUNT(*), NULL, NULL, NULL, 2
    FROM #NS WHERE Nay = 1 AND LoaiNhanVienId IN (3, 5, 7, 8, 9)
    UNION ALL
    SELECT 'KHAC', N'Không trả lương / chưa phân loại', COUNT(*), NULL, NULL, NULL, 3
    FROM #NS WHERE Nay = 1 AND (LoaiNhanVienId IS NULL OR LoaiNhanVienId NOT IN (1, 2, 3, 4, 5, 7, 8, 9))
    UNION ALL
    SELECT CASE WHEN ISNULL(t.IsCongCuDungCu, 0) = 1 THEN 'CCDC' ELSE 'TSCD' END,
           CASE WHEN ISNULL(t.IsCongCuDungCu, 0) = 1 THEN N'Công cụ - dụng cụ' ELSE N'Tài sản cố định' END,
           COUNT(*), SUM(CAST(ISNULL(t.SoLuong, 1) AS decimal(19, 2))), SUM(CAST(ISNULL(t.NguyenGia, 0) AS decimal(19, 0))),
           SUM(CASE WHEN ISNULL(t.TrangThaiId, 1) <> 1 THEN 1 ELSE 0 END), CASE WHEN ISNULL(t.IsCongCuDungCu, 0) = 1 THEN 5 ELSE 4 END
    FROM dbo.THONGTINTAISAN t WHERE ISNULL(t.IsDeleted, 0) = 0
    GROUP BY ISNULL(t.IsCongCuDungCu, 0)
    ORDER BY Tt;

    -- 5: khách hàng
    SELECT TongKH = (SELECT COUNT(*) FROM dbo.DM_CHUDAUTU WHERE ISNULL(IsDeleted, 0) = 0),
           KHMoi = (SELECT COUNT(*) FROM dbo.DM_CHUDAUTU WHERE ISNULL(IsDeleted, 0) = 0 AND NgayTao >= @Tu AND NgayTao < DATEADD(DAY, 1, @Den)),
           KHCoDuAn = (SELECT COUNT(DISTINCT d.ChuDauTuId) FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DM_GIAIDOANDUAN g ON g.Id = d.GiaiDoanId
                       WHERE ISNULL(d.IsDeleted, 0) = 0 AND d.ChuDauTuId IS NOT NULL AND ISNULL(g.Ma, '') <> 'GD05' AND ISNULL(d.TienDo, 0) < 100),
           ThucThu = ISNULL((SELECT SUM(CAST(t.SoTien AS decimal(19, 0))) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN t      -- như «Tổng hợp thu năm»
                      WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.DaThanhToan = 1 AND YEAR(COALESCE(t.NgayThucTe, t.NgayDuKien)) = @Nam), 0);

    -- 6: đào tạo trong năm
    SELECT SoQuyetDinh = COUNT(*),
           SoLuotNhanSu = (SELECT COUNT(*) FROM dbo.QUYETDINHDAOTAOBOIDUONG_NHANSU x JOIN dbo.NV_QUYETDINHDAOTAOBOIDUONG y ON y.Id = x.QuyetDinhId
                           WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(y.IsDeleted, 0) = 0 AND COALESCE(y.NgayQuyetDinh, y.TuNgay, y.NgayTao) >= @Tu AND COALESCE(y.NgayQuyetDinh, y.TuNgay, y.NgayTao) < DATEADD(DAY, 1, @Den)),
           KinhPhi = SUM(CAST(ISNULL(q.KinhPhi, 0) AS decimal(19, 0))),
           DangDienRa = SUM(CASE WHEN q.TuNgay <= @Hom AND (q.DenNgay IS NULL OR q.DenNgay >= @Hom) THEN 1 ELSE 0 END)
    FROM dbo.NV_QUYETDINHDAOTAOBOIDUONG q
    WHERE ISNULL(q.IsDeleted, 0) = 0 AND COALESCE(q.NgayQuyetDinh, q.TuNgay, q.NgayTao) >= @Tu AND COALESCE(q.NgayQuyetDinh, q.TuNgay, q.NgayTao) < DATEADD(DAY, 1, @Den);

    -- 7: quy trình nội bộ
    SELECT SoPhongBan = (SELECT COUNT(*) FROM dbo.DM_PHONGBAN WHERE ISNULL(IsDeleted, 0) = 0),
           SoTepToChuc = (SELECT COUNT(*) FROM dbo.KT_DINHKEM WHERE RefType = 'DONVI' AND ISNULL(IsDeleted, 0) = 0),
           VanBanDen = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYVANBAN v JOIN dbo.DM_LOAIVANBAN l ON l.Id = v.LoaiVanBanId
                        WHERE ISNULL(v.isDeleted, 0) = 0 AND l.TenGoi LIKE N'%đến%' AND COALESCE(v.NgayNhan, v.NgayPhatHanh, v.NgayTao) >= @Tu AND COALESCE(v.NgayNhan, v.NgayPhatHanh, v.NgayTao) < DATEADD(DAY, 1, @Den)),
           VanBanDi = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYVANBAN v JOIN dbo.DM_LOAIVANBAN l ON l.Id = v.LoaiVanBanId
                       WHERE ISNULL(v.isDeleted, 0) = 0 AND l.TenGoi LIKE N'%đi%' AND COALESCE(v.NgayPhatHanh, v.NgayNhan, v.NgayTao) >= @Tu AND COALESCE(v.NgayPhatHanh, v.NgayNhan, v.NgayTao) < DATEADD(DAY, 1, @Den)),
           SoHuongDan = (SELECT COUNT(*) FROM dbo.HETHONG_HUONGDAN WHERE ISNULL(IsDeleted, 0) = 0);
END
GO
