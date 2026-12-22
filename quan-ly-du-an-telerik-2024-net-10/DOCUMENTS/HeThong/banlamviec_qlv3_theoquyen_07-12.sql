/* 07/12/2026 — Bàn làm việc: 4 khối «qlv-3» (Nhân sự–Tài sản · Khách hàng · Đào tạo · Quy trình nội bộ) hiện THEO QUYỀN XEM màn gốc, không còn chỉ quản trị.
   Sửa sp_HT_BanLamViec_Dashboard (CHỈ ĐỌC). Phục hồi: DOCUMENTS/HeThong/_saoluu_banlamviec_dashboard_truoc_qlv3_07-12.sql
   Đã chạy: DEV 07/12/2026 · PROD 07/12/2026 ✓ (chủ dự án «Chạy lên PROD»; PROD trước = bản sao lưu; md5 PROD = DEV 98C58B52466A1015E3705074D416F133; thử đọc: ceo/hienltt đủ 4 khối, tramttb theo quyền) */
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
   07/12/2026 (chủ dự án «có quyền gì chỉ hiện chức năng đó»): bộ 4–7 trả THEO QUYỀN XEM màn gốc (quyền hiệu lực dbo.fn_HT_QuyenHieuLuc_Ma, không tạo quyền mới),
     không còn chỉ quản trị: Nhân sự (Thông tin nhân sự) · Tài sản (Thông tin tài sản) · Khách hàng (Chủ đầu tư) · Đào tạo (Quyết định đào tạo hoặc Thông tin nhân sự)
     · Quy trình nội bộ (Thông tin nhân sự = khai báo tổ chức, hoặc Văn bản đến / đi). Bộ 0 thêm cờ XemNs/XemTs/XemKh/XemDt/XemQt; bộ 1–3 vẫn chỉ quản trị / Xem Dashboard tài chính.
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
    -- 07/12/2026: cờ từng khối bộ 4–7 theo quyền Xem màn gốc (quản trị: tất cả)
    DECLARE @XNs bit = CASE WHEN @QT = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'thongtinnhansucontroller') & 1 = 1 THEN 1 ELSE 0 END,
            @XTs bit = CASE WHEN @QT = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'thongtintaisancontroller') & 1 = 1 THEN 1 ELSE 0 END,
            @XKh bit = CASE WHEN @QT = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'chudautucontroller') & 1 = 1 THEN 1 ELSE 0 END,
            @XVb bit = CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'quanlyvanbandencontroller') & 1 = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'quanlyvanbandicontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @XDt bit = CASE WHEN @XNs = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'quyetdinhdaotaoboiduongcontroller') & 1 = 1 THEN 1 ELSE 0 END,
            @XQt bit = CASE WHEN @XNs = 1 OR @XVb = 1 THEN 1 ELSE 0 END;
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
    SELECT LaQuanTri = @QT, Nam = @Nam, Thang = @Thang, HomNay = @Hom, DenNgayChi = @DenChi, XemNs = @XNs, XemTs = @XTs, XemKh = @XKh, XemDt = @XDt, XemQt = @XQt;

    IF @QT = 0 AND @XNs = 0 AND @XTs = 0 AND @XKh = 0 AND @XDt = 0 AND @XQt = 0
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

    -- chi phí theo tháng (chỉ quản trị / xem Dashboard tài chính — người chỉ có quyền khối 4–7 nhận bộ 1–3 rỗng)
    CREATE TABLE #C (Muc varchar(2), T date, SoTien decimal(19, 0));
    IF @QT = 1
    BEGIN
    INSERT #C (Muc, T, SoTien)
    -- chi phí theo tháng của tháng trước năm chọn → cuối năm (đủ cho «tháng trước» của tháng 1)
    SELECT Muc = CASE WHEN f.Nguon = 'THOIVU' THEN 'NC' WHEN f.Nguon IN ('CONGTAC', 'DINHKY') THEN 'QL' ELSE 'VT' END,
           T = DATEFROMPARTS(YEAR(f.Ngay), MONTH(f.Ngay), 1), SoTien = CAST(f.SoTien AS decimal(19, 0))
    FROM dbo.fn_DUAN_ChiPhiThucTe(DATEADD(MONTH, -1, @Tu), @DenChi) f
    WHERE ISNULL(f.TinhVao, 1) = 1 AND f.Ngay IS NOT NULL;
    INSERT #C (Muc, T, SoTien)
    SELECT 'NC', DATEFROMPARTS(p.Nam, p.Thang, 1), CAST(p.ChiPhiPhanBo AS decimal(19, 0))
    FROM dbo.DUAN_PHANBO_CHIPHINHANSU p
    WHERE ISNULL(p.IsDeleted, 0) = 0 AND p.Thang BETWEEN 1 AND 12
      AND DATEFROMPARTS(p.Nam, p.Thang, 1) >= DATEADD(MONTH, -1, @Tu) AND DATEFROMPARTS(p.Nam, p.Thang, 1) <= @DenChi;
    END

    -- nhân sự còn làm hôm nay / ngày 01/01 của năm chọn (theo thời điểm)
    DECLARE @NgayNs date = CASE WHEN @Nam = YEAR(@Hom) THEN @Hom ELSE @Den END;
    SELECT n.Id, n.GioiTinhId, n.LoaiNhanVienId, Nay = a.CoLam, Dau = b.CoLam
    INTO #NS
    FROM dbo.THONGTINNHANSU n
    CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @NgayNs, @NgayNs) a
    CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @Tu, @Tu) b
    WHERE ISNULL(n.IsDeleted, 0) = 0 AND (@QT = 1 OR @XNs = 1);

    -- 1: ô số — giá trị hiện tại + giá trị so sánh (kỳ trước)
    IF @QT = 0
    BEGIN
        SELECT Ma = CAST(NULL AS varchar(10)) WHERE 1 = 0;                 -- 1
        SELECT Thang = CAST(NULL AS int) WHERE 1 = 0;                      -- 2
        SELECT GioiTinh = CAST(NULL AS nvarchar(20)) WHERE 1 = 0;          -- 3
    END
    ELSE
    BEGIN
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
    END

    -- 4: nhân sự – tài sản
    SELECT Nhom = 'TL', Ten = N'Trả lương (chính thức, thử việc, tập sự)', SoNguoi = COUNT(*), SoLuong = CAST(NULL AS decimal(19, 2)), NguyenGia = CAST(NULL AS decimal(19, 0)), SoHong = CAST(NULL AS int), Tt = 1
    FROM #NS WHERE Nay = 1 AND LoaiNhanVienId IN (1, 2, 4) AND @XNs = 1 HAVING @XNs = 1
    UNION ALL
    SELECT 'CTV', N'Cộng tác viên, khoán, thời vụ', COUNT(*), NULL, NULL, NULL, 2
    FROM #NS WHERE Nay = 1 AND LoaiNhanVienId IN (3, 5, 7, 8, 9) AND @XNs = 1 HAVING @XNs = 1
    UNION ALL
    SELECT 'KHAC', N'Không trả lương / chưa phân loại', COUNT(*), NULL, NULL, NULL, 3
    FROM #NS WHERE Nay = 1 AND (LoaiNhanVienId IS NULL OR LoaiNhanVienId NOT IN (1, 2, 3, 4, 5, 7, 8, 9)) AND @XNs = 1 HAVING @XNs = 1
    UNION ALL
    SELECT CASE WHEN ISNULL(t.IsCongCuDungCu, 0) = 1 THEN 'CCDC' ELSE 'TSCD' END,
           CASE WHEN ISNULL(t.IsCongCuDungCu, 0) = 1 THEN N'Công cụ - dụng cụ' ELSE N'Tài sản cố định' END,
           COUNT(*), SUM(CAST(ISNULL(t.SoLuong, 1) AS decimal(19, 2))), SUM(CAST(ISNULL(t.NguyenGia, 0) AS decimal(19, 0))),
           SUM(CASE WHEN ISNULL(t.TrangThaiId, 1) <> 1 THEN 1 ELSE 0 END), CASE WHEN ISNULL(t.IsCongCuDungCu, 0) = 1 THEN 5 ELSE 4 END
    FROM dbo.THONGTINTAISAN t WHERE ISNULL(t.IsDeleted, 0) = 0 AND @XTs = 1
    GROUP BY ISNULL(t.IsCongCuDungCu, 0)
    ORDER BY Tt;

    -- 5: khách hàng
    SELECT TongKH = (SELECT COUNT(*) FROM dbo.DM_CHUDAUTU WHERE ISNULL(IsDeleted, 0) = 0),
           KHMoi = (SELECT COUNT(*) FROM dbo.DM_CHUDAUTU WHERE ISNULL(IsDeleted, 0) = 0 AND NgayTao >= @Tu AND NgayTao < DATEADD(DAY, 1, @Den)),
           KHCoDuAn = (SELECT COUNT(DISTINCT d.ChuDauTuId) FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DM_GIAIDOANDUAN g ON g.Id = d.GiaiDoanId
                       WHERE ISNULL(d.IsDeleted, 0) = 0 AND d.ChuDauTuId IS NOT NULL AND ISNULL(g.Ma, '') <> 'GD05' AND ISNULL(d.TienDo, 0) < 100),
           ThucThu = CASE WHEN @QT = 0 THEN NULL ELSE ISNULL((SELECT SUM(CAST(t.SoTien AS decimal(19, 0))) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN t      -- như «Tổng hợp thu năm»
                      WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.DaThanhToan = 1 AND YEAR(COALESCE(t.NgayThucTe, t.NgayDuKien)) = @Nam), 0) END   -- tiền: chỉ quản trị / xem Dashboard tài chính
    WHERE @XKh = 1;

    -- 6: đào tạo trong năm
    SELECT SoQuyetDinh = COUNT(*),
           SoLuotNhanSu = (SELECT COUNT(*) FROM dbo.QUYETDINHDAOTAOBOIDUONG_NHANSU x JOIN dbo.NV_QUYETDINHDAOTAOBOIDUONG y ON y.Id = x.QuyetDinhId
                           WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(y.IsDeleted, 0) = 0 AND COALESCE(y.NgayQuyetDinh, y.TuNgay, y.NgayTao) >= @Tu AND COALESCE(y.NgayQuyetDinh, y.TuNgay, y.NgayTao) < DATEADD(DAY, 1, @Den)),
           KinhPhi = SUM(CAST(ISNULL(q.KinhPhi, 0) AS decimal(19, 0))),
           DangDienRa = SUM(CASE WHEN q.TuNgay <= @Hom AND (q.DenNgay IS NULL OR q.DenNgay >= @Hom) THEN 1 ELSE 0 END)
    FROM dbo.NV_QUYETDINHDAOTAOBOIDUONG q
    WHERE ISNULL(q.IsDeleted, 0) = 0 AND COALESCE(q.NgayQuyetDinh, q.TuNgay, q.NgayTao) >= @Tu AND COALESCE(q.NgayQuyetDinh, q.TuNgay, q.NgayTao) < DATEADD(DAY, 1, @Den)
    HAVING @XDt = 1;

    -- 7: quy trình nội bộ
    SELECT SoPhongBan = (SELECT COUNT(*) FROM dbo.DM_PHONGBAN WHERE ISNULL(IsDeleted, 0) = 0),
           SoTepToChuc = (SELECT COUNT(*) FROM dbo.KT_DINHKEM WHERE RefType = 'DONVI' AND ISNULL(IsDeleted, 0) = 0),
           VanBanDen = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYVANBAN v JOIN dbo.DM_LOAIVANBAN l ON l.Id = v.LoaiVanBanId
                        WHERE ISNULL(v.isDeleted, 0) = 0 AND l.TenGoi LIKE N'%đến%' AND COALESCE(v.NgayNhan, v.NgayPhatHanh, v.NgayTao) >= @Tu AND COALESCE(v.NgayNhan, v.NgayPhatHanh, v.NgayTao) < DATEADD(DAY, 1, @Den)),
           VanBanDi = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYVANBAN v JOIN dbo.DM_LOAIVANBAN l ON l.Id = v.LoaiVanBanId
                       WHERE ISNULL(v.isDeleted, 0) = 0 AND l.TenGoi LIKE N'%đi%' AND COALESCE(v.NgayPhatHanh, v.NgayNhan, v.NgayTao) >= @Tu AND COALESCE(v.NgayPhatHanh, v.NgayNhan, v.NgayTao) < DATEADD(DAY, 1, @Den)),
           SoHuongDan = (SELECT COUNT(*) FROM dbo.HETHONG_HUONGDAN WHERE ISNULL(IsDeleted, 0) = 0)
    WHERE @XQt = 1;
END
