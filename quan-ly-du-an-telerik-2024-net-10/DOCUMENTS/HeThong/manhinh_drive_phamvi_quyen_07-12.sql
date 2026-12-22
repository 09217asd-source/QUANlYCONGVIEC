/* =====================================================================================================================
   MÀN THIẾT KẾ DRIVE «SMARTBEE»: MỞ PHẠM VI TOÀN CÔNG TY THEO QUYỀN DÙNG CHUNG (07/12/2026)
   Chủ dự án: «hãy đảm bảo hiển thị đủ các màn hình theo link» (sau rà quyền hienltt theo thư mục Drive Smartbee).
   Trước: 3 màn chỉ quản trị (fn_QCV_LaQuanTri: ceo / vai trò Quản trị) thấy toàn công ty; người khác chỉ phòng / dự án của mình.
   Sau  : thêm điều kiện theo quyền hiệu lực (hàm mới fn_HT_QuyenHieuLuc_Ma — vai trò ∪ nhóm ∪ cấp thêm − hạn chế), không tạo quyền mới:
     • sp_QCV_TheoDoiPhanCong   (hình nhóm 38 «Theo dõi phân công · dự án»)      → Duyệt «Theo dõi dự án» (quanlyduancontroller & 16)
     • sp_QCV_DongGopThem        (hình nhóm 34 «Tổng hợp chi thưởng đóng góp thêm») → Xem «Lương hàng tháng» (payrollcontroller & 1)
     • sp_QCV_TinhTrangPhongBan  (hình nhóm 32 «Tình trạng công việc theo phòng ban») → Duyệt «Thông tin nhân sự» (thongtinnhansucontroller & 16)
   Chỉ đọc. Bản trước (md5 DEV = PROD: TheoDoiPhanCong cc845772, DongGopThem c8ed1d64, TinhTrangPhongBan 07d27dff):
     DOCUMENTS/HeThong/_saoluu_manhinh_drive_phamvi_truoc_07-12.sql (chạy lại để phục hồi; hàm mới để lại không hại).
   Đã chạy: DEV 07/12/2026 · PROD 07/12/2026 (chủ dự án «Chạy PROD cả hai») — md5 DEV = PROD: fn d2ad0a90, TheoDoiPhanCong ec043055, DongGopThem 34446f9d, TinhTrangPhongBan a29caf49
   ===================================================================================================================== */
CREATE OR ALTER FUNCTION dbo.fn_HT_QuyenHieuLuc_Ma (@UserName varchar(256), @Controller varchar(256))
RETURNS int
AS
BEGIN
    -- 07/12/2026: mã quyền hiệu lực (1 Xem · 2 Thêm · 4 Sửa · 8 Xoá · 16 Duyệt · 32 Thống kê) của một tài khoản trên một chức năng:
    -- vai trò chính ∪ nhóm quyền ∪ cấp thêm riêng, trừ hạn chế riêng (bỏ Xem = bỏ hết) — như sp_HT_UYQUYEN_QuyenHieuLuc, không tính uỷ quyền.
    -- Không phụ thuộc SYS_MENU. Chỉ đọc.
    DECLARE @Id uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @UserName AND ISNULL(IsDeleted, 0) = 0);
    IF @Id IS NULL RETURN 0;
    RETURN ISNULL((SELECT ((ISNULL(V.MaChinh, 0) | ISNULL(V.MaNhom, 0) | ISNULL(R.MaThem, 0)) & ~ISNULL(CASE WHEN R.MaBo & 1 = 1 THEN 63 ELSE R.MaBo END, 0)) & 63
                   FROM (SELECT ControllerName = @Controller) S
                   LEFT JOIN dbo.fn_HT_QuyenRieng_MaVaiTro(@Id) V ON V.ControllerName = S.ControllerName
                   LEFT JOIN dbo.HT_QUYEN_RIENG R ON R.TaiKhoanId = @Id AND R.ControllerName = S.ControllerName), 0);
END
GO
/* =====================================================================================
   04/12/2026 — «Theo dõi phân công» (hình Drive #180 THEO DOI PHAN CONG CV): mỗi dòng một dự án —
   tên DA, CĐT, tình trạng (đang làm / bảo hành / duy trì / hoàn tất), start/stop, R&D (chủ trì), coder chính,
   giờ công cả năm + từng tháng (giờ THỰC TẾ từ dòng chi tiết công việc, cùng nguồn màn Điều phối nguồn lực).
   SP MỚI chỉ đọc. Chạy giống hệt trên DEV và PROD.
   Phạm vi: quản trị (fn_QCV_LaQuanTri) thấy mọi dự án; người khác thấy dự án mình chủ trì / được phân công / có việc.
   @iJson: {Nam, TinhTrang: DANGLAM|BAOHANH|DUYTRI|HOANTAT|'' , CoGio: 1 = chỉ dự án có giờ trong năm}
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TheoDoiPhanCong
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Nam int = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS int), YEAR(GETDATE())),
            @Tt varchar(10) = UPPER(ISNULL(JSON_VALUE(@iJson, '$.TinhTrang'), '')),
            @CoGio bit = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.CoGio') AS bit), 0),
            @Toi uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0),
            @QT bit = CASE WHEN dbo.fn_QCV_LaQuanTri(@iUserName) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'quanlyduancontroller') & 16 = 16 THEN 1 ELSE 0 END,   -- 07/12: + quyền dùng chung (màn Drive)
            @Hom date = CAST(GETDATE() AS date);
    DECLARE @Tu date = DATEFROMPARTS(@Nam, 1, 1), @Den date = DATEFROMPARTS(@Nam + 1, 1, 1);

    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.ChuDauTuId, d.NguoiChuTriId,
           Bd = COALESCE(d.ThoiGianBatDau, d.NgayBatDau), Kt = d.ThoiGianKetThuc,
           TinhTrang = CASE WHEN ISNULL(g.Ma, '') = 'GD05' OR ISNULL(d.TienDo, 0) >= 100 THEN 'HOANTAT'
                            WHEN ISNULL(g.Ma, '') = 'GD04' THEN 'DUYTRI'
                            WHEN d.BaoHanh_TuNgay <= @Hom AND d.BaoHanh_DenNgay >= @Hom THEN 'BAOHANH'
                            ELSE 'DANGLAM' END
    INTO #D
    FROM dbo.DUAN_QUANLYDUAN d
    LEFT JOIN dbo.DM_GIAIDOANDUAN g ON g.Id = d.GiaiDoanId
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND (@QT = 1 OR d.NguoiChuTriId = @Toi
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = d.Id AND p.NhanSuId = @Toi AND ISNULL(p.IsDeleted, 0) = 0)
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = d.Id AND c.NguoiThucHienId = @Toi AND ISNULL(c.IsDeleted, 0) = 0));

    -- giờ thực tế trong năm theo dự án × người × tháng
    SELECT c.DuAnId, TaiKhoanId = tk.Id, Thang = MONTH(ct.NgayHoanThanh), Gio = SUM(CAST(ct.SoGioCong AS float))
    INTO #G
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = ct.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
    JOIN #D x ON x.Id = c.DuAnId
    JOIN dbo.TAIKHOAN tk ON tk.UserName = ct.NguoiTao
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0 AND ct.NgayHoanThanh >= @Tu AND ct.NgayHoanThanh < @Den
    GROUP BY c.DuAnId, tk.Id, MONTH(ct.NgayHoanThanh);

    SELECT Id = CAST(x.Id AS varchar(36)), x.MaDuAn, x.TenDuAn, ChuDauTu = cdt.TenToChuc, x.TinhTrang,
           NgayBatDau = x.Bd, NgayKetThuc = x.Kt,
           RnD = NULLIF(LTRIM(ISNULL(ct.HoLot, N'') + N' ' + ISNULL(ct.Ten, N'')), N''),
           CoderChinh = cc.Ten, GioCoderChinh = cc.Gio,
           SoNguoi = (SELECT COUNT(DISTINCT p.NhanSuId) FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = x.Id AND ISNULL(p.IsDeleted, 0) = 0),
           GioKeHoachNam = (SELECT SUM(CAST(ISNULL(c.GioCongDuKien, 0) AS float)) FROM dbo.DUAN_QUANLYCONGVIEC c
                            WHERE c.DuAnId = x.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.DuKienTuNgay >= @Tu AND c.DuKienTuNgay < @Den
                              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)),
           GioNam = ISNULL(t.Tong, 0),
           T1 = ISNULL(t.T1, 0), T2 = ISNULL(t.T2, 0), T3 = ISNULL(t.T3, 0), T4 = ISNULL(t.T4, 0), T5 = ISNULL(t.T5, 0), T6 = ISNULL(t.T6, 0),
           T7 = ISNULL(t.T7, 0), T8 = ISNULL(t.T8, 0), T9 = ISNULL(t.T9, 0), T10 = ISNULL(t.T10, 0), T11 = ISNULL(t.T11, 0), T12 = ISNULL(t.T12, 0)
    INTO #KQ
    FROM #D x
    LEFT JOIN dbo.DM_CHUDAUTU cdt ON cdt.Id = x.ChuDauTuId
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = x.NguoiChuTriId
    OUTER APPLY (SELECT TOP 1 Ten = ISNULL(NULLIF(LTRIM(ISNULL(t2.HoLot, N'') + N' ' + ISNULL(t2.Ten, N'')), N''), t2.UserName), Gio = SUM(g.Gio)
                 FROM #G g JOIN dbo.TAIKHOAN t2 ON t2.Id = g.TaiKhoanId WHERE g.DuAnId = x.Id
                 GROUP BY t2.Id, t2.HoLot, t2.Ten, t2.UserName ORDER BY SUM(g.Gio) DESC) cc
    OUTER APPLY (SELECT Tong = SUM(Gio),
                        T1 = SUM(CASE WHEN Thang = 1 THEN Gio END), T2 = SUM(CASE WHEN Thang = 2 THEN Gio END), T3 = SUM(CASE WHEN Thang = 3 THEN Gio END),
                        T4 = SUM(CASE WHEN Thang = 4 THEN Gio END), T5 = SUM(CASE WHEN Thang = 5 THEN Gio END), T6 = SUM(CASE WHEN Thang = 6 THEN Gio END),
                        T7 = SUM(CASE WHEN Thang = 7 THEN Gio END), T8 = SUM(CASE WHEN Thang = 8 THEN Gio END), T9 = SUM(CASE WHEN Thang = 9 THEN Gio END),
                        T10 = SUM(CASE WHEN Thang = 10 THEN Gio END), T11 = SUM(CASE WHEN Thang = 11 THEN Gio END), T12 = SUM(CASE WHEN Thang = 12 THEN Gio END)
                 FROM #G g WHERE g.DuAnId = x.Id) t
    WHERE (@Tt = '' OR x.TinhTrang = @Tt) AND (@CoGio = 0 OR ISNULL(t.Tong, 0) > 0);

    -- 0: dự án (nhiều giờ trước)
    SELECT * FROM #KQ ORDER BY GioNam DESC, TenDuAn;
    -- 1: tổng theo tình trạng (trên toàn phạm vi, không theo bộ lọc tình trạng) + tổng giờ từng tháng của danh sách
    SELECT DangLam = SUM(CASE WHEN TinhTrang = 'DANGLAM' THEN 1 ELSE 0 END), BaoHanh = SUM(CASE WHEN TinhTrang = 'BAOHANH' THEN 1 ELSE 0 END),
           DuyTri = SUM(CASE WHEN TinhTrang = 'DUYTRI' THEN 1 ELSE 0 END), HoanTat = SUM(CASE WHEN TinhTrang = 'HOANTAT' THEN 1 ELSE 0 END), Tong = COUNT(*)
    FROM #D;
    SELECT Nam = @Nam, GioNam = ISNULL(SUM(GioNam), 0), GioKeHoachNam = ISNULL(SUM(GioKeHoachNam), 0),
           T1 = SUM(T1), T2 = SUM(T2), T3 = SUM(T3), T4 = SUM(T4), T5 = SUM(T5), T6 = SUM(T6), T7 = SUM(T7), T8 = SUM(T8), T9 = SUM(T9), T10 = SUM(T10), T11 = SUM(T11), T12 = SUM(T12)
    FROM #KQ;
END
GO
/* =====================================================================================
   05/12/2026 (lượt 24 rà hình Drive) — «Tổng hợp chi thưởng đóng góp thêm» (hình «smartbee CN- THUONG.pdf», nhóm 34):
   mỗi nhân sự: phòng/nhóm · chi tiết giờ công (giờ chuẩn, giờ HT, giờ trễ hạn) · trách nhiệm % · sắp trễ hạn / trễ hạn (khối lượng, %).
   SP MỚI chỉ đọc — KHÔNG ghi gì. Cùng quy ước và phạm vi với sp_QCV_TinhTrangPhongBan (khối ngay trên, màn Thống kê công việc):
     - Giờ chuẩn   = 8h × số ngày làm việc T2–T6 trong kỳ (dbo.fn_DG_SoNgayLamViec — cùng cách «Đánh giá điểm & quỹ thưởng»).
     - Giờ HT      = giờ ghi ở dòng chi tiết công việc (SoGioCong) có ngày hoàn thành trong kỳ; % HT = Giờ HT / Giờ chuẩn.
     - Giờ trễ hạn = phần Giờ HT ghi SAU hạn (DuKienDenNgay) của việc.
     - Trách nhiệm % = (Giờ HT − Giờ trễ hạn) / Giờ HT — tỷ lệ giờ làm đúng hạn.
     - Sắp trễ / trễ hạn = việc lá đang mở (TrangThaiId <> 6): hạn hôm nay hoặc ngày mai / đã qua hạn; khối lượng = số việc, % trên số việc đang mở của người đó.
   Phạm vi: quản trị (fn_QCV_LaQuanTri) thấy mọi người; người khác chỉ người cùng phòng.
   @iJson: {TuNgay, DenNgay, PhongBanId?} (mặc định đầu tháng → hôm nay).
   Trạng thái chạy: DEV + PROD 05/12/2026 (PROD theo lệnh chủ dự án «Chạy lên PROD»)
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DongGopThem
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Hom date = CAST(GETDATE() AS date);
    DECLARE @Tu date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS date), DATEFROMPARTS(YEAR(@Hom), MONTH(@Hom), 1)),
            @Den date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS date), @Hom),
            @Pb uniqueidentifier = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.PhongBanId'), '') AS uniqueidentifier),
            @QT bit = CASE WHEN dbo.fn_QCV_LaQuanTri(@iUserName) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;   -- 07/12: + quyền dùng chung (màn Drive)
    IF @Den < @Tu BEGIN DECLARE @t date = @Tu; SET @Tu = @Den; SET @Den = @t; END
    DECLARE @PbToi uniqueidentifier = (SELECT TOP 1 PhongBanId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @GioChuan float = 8.0 * dbo.fn_DG_SoNgayLamViec(DATEADD(DAY, -1, @Tu), @Den);

    SELECT t.Id, t.UserName, t.PhongBanId, HoTen = LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, '')))
    INTO #TK
    FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.PhongBanId IS NOT NULL
      AND (@QT = 1 OR t.PhongBanId = @PbToi)
      AND (@Pb IS NULL OR t.PhongBanId = @Pb);

    -- giờ HT trong kỳ + phần ghi sau hạn của việc
    SELECT tk.Id, Gio = SUM(CAST(ct.SoGioCong AS float)),
           GioTre = SUM(CASE WHEN c.DuKienDenNgay IS NOT NULL AND CAST(ct.NgayHoanThanh AS date) > CAST(c.DuKienDenNgay AS date) THEN CAST(ct.SoGioCong AS float) ELSE 0 END)
    INTO #G
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    JOIN #TK tk ON tk.UserName = ct.NguoiTao
    LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = ct.CongViecId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0 AND ct.NgayHoanThanh >= @Tu AND ct.NgayHoanThanh < DATEADD(DAY, 1, @Den)
    GROUP BY tk.Id;

    -- việc lá đang mở
    SELECT c.NguoiThucHienId, Sl = COUNT(*),
           Sap = SUM(CASE WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) >= @Hom AND CAST(c.DuKienDenNgay AS date) <= DATEADD(DAY, 1, @Hom) THEN 1 ELSE 0 END),
           Tre = SUM(CASE WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) < @Hom THEN 1 ELSE 0 END)
    INTO #V
    FROM dbo.DUAN_QUANLYCONGVIEC c
    JOIN #TK tk ON tk.Id = c.NguoiThucHienId
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0)
    GROUP BY c.NguoiThucHienId;

    -- 0: theo nhân sự
    SELECT TaiKhoanId = CAST(tk.Id AS varchar(36)), tk.HoTen, tk.UserName, PhongBanId = CAST(tk.PhongBanId AS varchar(36)), PhongBan = pb.TenGoi,
           GioChuan = @GioChuan,
           GioHT = ROUND(ISNULL(g.Gio, 0), 1),
           PtHT = CASE WHEN @GioChuan > 0 THEN ROUND(100.0 * ISNULL(g.Gio, 0) / @GioChuan, 1) END,
           GioTreHan = ROUND(ISNULL(g.GioTre, 0), 1),
           TrachNhiem = CASE WHEN ISNULL(g.Gio, 0) > 0 THEN CAST(ROUND(100.0 * (g.Gio - g.GioTre) / g.Gio, 1) AS decimal(9,1)) END,
           SoViecMo = ISNULL(v.Sl, 0),
           SapTre = ISNULL(v.Sap, 0), PtSapTre = CASE WHEN ISNULL(v.Sl, 0) > 0 THEN CAST(ROUND(100.0 * v.Sap / v.Sl, 1) AS decimal(9,1)) END,
           Tre = ISNULL(v.Tre, 0),    PtTre    = CASE WHEN ISNULL(v.Sl, 0) > 0 THEN CAST(ROUND(100.0 * v.Tre / v.Sl, 1) AS decimal(9,1)) END
    FROM #TK tk
    JOIN dbo.DM_PHONGBAN pb ON pb.Id = tk.PhongBanId
    LEFT JOIN #G g ON g.Id = tk.Id
    LEFT JOIN #V v ON v.NguoiThucHienId = tk.Id
    ORDER BY pb.TenGoi, ISNULL(g.Gio, 0) DESC, tk.HoTen;

    -- 1: thông tin kỳ
    SELECT TuNgay = @Tu, DenNgay = @Den, GioChuan = @GioChuan, SoNgayLamViec = CAST(@GioChuan / 8 AS int), LaQuanTri = @QT;
END
GO
/* =====================================================================================
   04/12/2026 — «Tình trạng công việc theo phòng ban» (hình Drive «smartbee NV 1 tong hop», «smartbee ban CN»):
   mỗi phòng: nhân sự (số lượng, %), công việc đang mở (khối lượng = số việc, %; giờ dự kiến), còn hạn / sắp trễ hạn / trễ hạn.
   + 1 dòng «Tôi» để so với phòng (giờ thực tế trong kỳ của tôi so với bình quân / cao nhất phòng).
   SP MỚI chỉ đọc. Chạy giống hệt trên DEV và PROD.
   Quy ước hạn (theo lưới Phân việc): trễ hạn = DuKienDenNgay < hôm nay; sắp trễ hạn = hôm nay hoặc ngày mai; còn lại = còn hạn.
   Việc đang mở = việc lá chưa hoàn thành (TrangThaiId <> 6). Phạm vi: quản trị thấy mọi phòng; người khác chỉ phòng của mình.
   @iJson: {TuNgay, DenNgay} — kỳ tính giờ thực tế (mặc định đầu tháng → hôm nay).
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TinhTrangPhongBan
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Hom date = CAST(GETDATE() AS date);
    DECLARE @Tu date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS date), DATEFROMPARTS(YEAR(@Hom), MONTH(@Hom), 1)),
            @Den date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS date), @Hom),
            @QT bit = CASE WHEN dbo.fn_QCV_LaQuanTri(@iUserName) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'thongtinnhansucontroller') & 16 = 16 THEN 1 ELSE 0 END;   -- 07/12: + quyền dùng chung (màn Drive)
    DECLARE @Toi uniqueidentifier, @PbToi uniqueidentifier;
    SELECT TOP 1 @Toi = Id, @PbToi = PhongBanId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;

    -- tài khoản đang hoạt động theo phòng (trong phạm vi được xem)
    SELECT t.Id, t.PhongBanId INTO #TK
    FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.PhongBanId IS NOT NULL
      AND (@QT = 1 OR t.PhongBanId = @PbToi);

    -- việc lá đang mở của người trong phạm vi
    SELECT tk.PhongBanId, c.NguoiThucHienId, Gio = CAST(ISNULL(c.GioCongDuKien, 0) AS float),
           Han = CASE WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) < @Hom THEN 'TRE'
                      WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS date) <= DATEADD(DAY, 1, @Hom) THEN 'SAP' ELSE 'CON' END
    INTO #V
    FROM dbo.DUAN_QUANLYCONGVIEC c
    JOIN #TK tk ON tk.Id = c.NguoiThucHienId
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0);

    -- giờ thực tế trong kỳ theo người (dòng chi tiết công việc — cùng nguồn Điều phối nguồn lực)
    SELECT tk.Id, tk.PhongBanId, Gio = SUM(CAST(ct.SoGioCong AS float))
    INTO #G
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    JOIN dbo.TAIKHOAN u ON u.UserName = ct.NguoiTao
    JOIN #TK tk ON tk.Id = u.Id
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0 AND ct.NgayHoanThanh >= @Tu AND ct.NgayHoanThanh < DATEADD(DAY, 1, @Den)
    GROUP BY tk.Id, tk.PhongBanId;

    DECLARE @TongNs float = NULLIF((SELECT COUNT(*) FROM #TK), 0), @TongViec float = NULLIF((SELECT COUNT(*) FROM #V), 0);

    -- 0: theo phòng
    SELECT PhongBanId = CAST(pb.Id AS varchar(36)), PhongBan = pb.TenGoi,
           SoNhanSu = n.Sl, PtNhanSu = ROUND(100.0 * n.Sl / @TongNs, 1),
           SoNguoiCoViec = ISNULL(v.SoNguoi, 0),
           SoViec = ISNULL(v.Sl, 0), PtViec = ROUND(100.0 * ISNULL(v.Sl, 0) / ISNULL(@TongViec, 1), 1), GioDuKien = ISNULL(v.Gio, 0),
           ConHan = ISNULL(v.Con, 0), SapTreHan = ISNULL(v.Sap, 0), TreHan = ISNULL(v.Tre, 0),
           GioThucTe = ISNULL(g.Gio, 0), GioBinhQuan = ROUND(ISNULL(g.Gio, 0) / n.Sl, 1)
    FROM (SELECT PhongBanId, Sl = COUNT(*) FROM #TK GROUP BY PhongBanId) n
    JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
    LEFT JOIN (SELECT PhongBanId, Sl = COUNT(*), SoNguoi = COUNT(DISTINCT NguoiThucHienId), Gio = SUM(Gio),
                      Con = SUM(CASE WHEN Han = 'CON' THEN 1 ELSE 0 END), Sap = SUM(CASE WHEN Han = 'SAP' THEN 1 ELSE 0 END), Tre = SUM(CASE WHEN Han = 'TRE' THEN 1 ELSE 0 END)
               FROM #V GROUP BY PhongBanId) v ON v.PhongBanId = n.PhongBanId
    LEFT JOIN (SELECT PhongBanId, Gio = SUM(Gio) FROM #G GROUP BY PhongBanId) g ON g.PhongBanId = n.PhongBanId
    ORDER BY ISNULL(v.Tre, 0) DESC, ISNULL(v.Sl, 0) DESC, pb.TenGoi;

    -- 1: tôi so với phòng (giờ thực tế trong kỳ)
    SELECT TuNgay = @Tu, DenNgay = @Den,
           PhongBan = (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @PbToi),
           GioCuaToi = ISNULL((SELECT Gio FROM #G WHERE Id = @Toi), 0),
           GioBinhQuanPhong = ROUND(ISNULL((SELECT SUM(Gio) FROM #G WHERE PhongBanId = @PbToi), 0) / NULLIF((SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE PhongBanId = @PbToi AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1), 0), 1),
           GioCaoNhatPhong = ISNULL((SELECT MAX(Gio) FROM #G WHERE PhongBanId = @PbToi), 0),
           ViecTreCuaToi = (SELECT COUNT(*) FROM #V WHERE NguoiThucHienId = @Toi AND Han = 'TRE'),
           ViecSapTreCuaToi = (SELECT COUNT(*) FROM #V WHERE NguoiThucHienId = @Toi AND Han = 'SAP');
END
GO
