/* Bản sao lưu định nghĩa PROD trước khi chạy luong_tongthunhap_tamungda_thoivu_14-12.sql — chạy tệp này để phục hồi. */
/* 06/12/2026 — CHẤM CÔNG – THU NHẬP › TỔNG THU NHẬP (phân hệ Lương)
   Màn: /Luong/TongThuNhap (FE /Payroll/TncnApi/tong-thu-nhap → BE api/thuetncn/tong-thu-nhap → ThueTncnService).
   CHỈ ĐỌC — không ghi dữ liệu. CREATE OR ALTER, chạy lại được. Chạy DEV trước; PROD chỉ khi chủ dự án nói rõ.
   Trạng thái: ĐÃ chạy DEV 06/12/2026. PROD: CHƯA (chờ chủ dự án «Ghi PROD»).

   Nguồn (MỘT nguồn với Tổng quan nhân sự / sp_HR_CHIPHI_NhanSuTheoPhong — không tính lại kiểu khác):
     · Người hưởng lương (loại tại cuối tháng 1/2/4): HR_BANGLUONG_THANG
         Tổng thu nhập = TongThuNhap · Thưởng = KpiAmount + ThuongKhac
         Thực nhận     = ThucLinh + TamUng (tạm ứng là phần đã nhận trước)
         Giảm trừ      = Tổng thu nhập − Thực nhận = BH người lao động (TongBaoHiemNlD) + Thuế TNCN (ThueTncn) + Khác (phần còn lại: KhauTruKhac…)
         BH công ty đóng = căn cứ đóng BH × tỷ lệ đơn vị (HR_CAUHINH_BAOHIEM áp dụng tại cuối tháng: BHXH + BHYT + BHTN + KPCĐ phần DV);
                           căn cứ = BhxhNlD ÷ TyLeBhxhNld (thiếu thì TongBaoHiemNlD ÷ tỷ lệ khấu trừ NLĐ).
     · Người khác (CTV, khoán, thời vụ…): HR_LUONGKHOAN_THANG — Tổng thu nhập = Thực nhận = ThanhTien + NgayNghiTangThem,
         bỏ dòng đã «chuyển gộp» vào bảng lương (HR_LUONG_CHUYENGOP) và người đã có bảng lương tháng đó (không đếm trùng).
     · Tổng chi cho nhân sự = Tổng thu nhập + BH công ty đóng.
     · Tổng chi công ty     = Tổng chi cho nhân sự + fn_DUAN_ChiPhiThucTe(TinhVao = 1) trừ tiền công thời vụ (THOIVU, tự chi «thoivu-chitra») như Tổng quan nhân sự.
     · Nhóm NS01–NS04      = ánh xạ LoaiNhanVienId tại cuối tháng (fn_HR_NhanSu_LoaiTaiNgay) theo HT_CAUHINH_CHUNG 'NS_NHOM_TONGQUAN'
                             (mặc định 1,2,4,5,6→NS01 · 3,8→NS02 · NS03 chưa có loại · 7,9→NS04) — cùng bảng ánh xạ với Tổng quan nhân sự.
     · Phòng ban           = phòng ban hiện tại trên hồ sơ (THONGTINNHANSU.PhongBanId).
   @ThamSo JSON: TuNgay, DenNgay (yyyy-MM-dd; lấy theo tháng chạm khoảng, tối đa 36 tháng; mặc định cả năm hiện tại),
                 DoiTuong ('NS01'…'NS04'/'KHAC'), PhongBanId, NhanSuId. Trả 1 cột Json. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_Luong_TongThuNhap
    @ThamSo NVARCHAR(MAX) = NULL, @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @tuN DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNgay') AS DATE),
            @denN DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.DenNgay') AS DATE),
            @dt VARCHAR(5) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.DoiTuong'))), ''),
            @pb UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.PhongBanId') AS UNIQUEIDENTIFIER),
            @ns UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER);
    IF @pb = '00000000-0000-0000-0000-000000000000' SET @pb = NULL;
    IF @ns = '00000000-0000-0000-0000-000000000000' SET @ns = NULL;
    IF @tuN IS NULL SET @tuN = DATEFROMPARTS(YEAR(@homNay), 1, 1);
    IF @denN IS NULL SET @denN = DATEFROMPARTS(YEAR(@tuN), 12, 31);
    IF @denN < @tuN BEGIN DECLARE @tmp DATE = @tuN; SET @tuN = @denN; SET @denN = @tmp; END;
    DECLARE @tu DATE = DATEFROMPARTS(YEAR(@tuN), MONTH(@tuN), 1);
    DECLARE @den DATE = EOMONTH(@denN);
    IF DATEDIFF(MONTH, @tu, @den) > 35 SET @den = EOMONTH(DATEADD(MONTH, 35, @tu));

    /* ---- 1. kỳ (tháng) ---- */
    CREATE TABLE #K (Nam INT, Thang INT, Tu DATE, Den DATE, PRIMARY KEY (Nam, Thang));
    ;WITH m AS (SELECT @tu Tu UNION ALL SELECT DATEADD(MONTH, 1, Tu) FROM m WHERE DATEADD(MONTH, 1, Tu) <= @den)
    INSERT #K SELECT YEAR(Tu), MONTH(Tu), Tu, EOMONTH(Tu) FROM m OPTION (MAXRECURSION 40);

    /* ---- 2. ánh xạ loại → nhóm (dùng chung cấu hình Tổng quan nhân sự) ---- */
    DECLARE @map TABLE (Loai INT PRIMARY KEY, Nhom VARCHAR(5));
    DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'NS_NHOM_TONGQUAN');
    IF ISJSON(@cfg) = 1
        INSERT @map (Loai, Nhom)
        SELECT DISTINCT TRY_CAST(v.value AS INT), g.[key] FROM OPENJSON(@cfg) g CROSS APPLY OPENJSON(g.value) v
        WHERE g.[key] IN ('NS01', 'NS02', 'NS03', 'NS04') AND TRY_CAST(v.value AS INT) IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM OPENJSON(@cfg) g2 CROSS APPLY OPENJSON(g2.value) v2 WHERE TRY_CAST(v2.value AS INT) = TRY_CAST(v.value AS INT) AND g2.[key] < g.[key]);
    IF NOT EXISTS (SELECT 1 FROM @map)
        INSERT @map VALUES (1, 'NS01'), (2, 'NS01'), (4, 'NS01'), (5, 'NS01'), (6, 'NS01'), (3, 'NS02'), (8, 'NS02'), (7, 'NS04'), (9, 'NS04');

    /* ---- 3. dòng thu nhập theo người × tháng ---- */
    CREATE TABLE #R (NhanSuId UNIQUEIDENTIFIER, Nam INT, Thang INT, Nguon VARCHAR(5), Loai INT NULL, Nhom VARCHAR(5) NULL,
                     ThuNhap DECIMAL(18, 0) DEFAULT 0, Thuong DECIMAL(18, 0) DEFAULT 0, BH DECIMAL(18, 0) DEFAULT 0, Thue DECIMAL(18, 0) DEFAULT 0,
                     Khac DECIMAL(18, 0) DEFAULT 0, ThucNhan DECIMAL(18, 0) DEFAULT 0, BhDn DECIMAL(18, 0) DEFAULT 0);
    -- bảng lương (loại tại cuối tháng 1/2/4 — như sp_HR_CHIPHI_NhanSuTheoPhong)
    INSERT #R (NhanSuId, Nam, Thang, Nguon, Loai, ThuNhap, Thuong, BH, Thue, ThucNhan, BhDn)
    SELECT b.NhanSuId, b.Nam, b.Thang, 'BL', ISNULL(lt.LoaiNhanVienId, 1),
           SUM(ISNULL(b.TongThuNhap, 0)), SUM(ISNULL(b.KpiAmount, 0) + ISNULL(b.ThuongKhac, 0)),
           SUM(ISNULL(b.TongBaoHiemNlD, 0)), SUM(ISNULL(b.ThueTncn, 0)), SUM(ISNULL(b.ThucLinh, 0) + ISNULL(b.TamUng, 0)),
           SUM(ROUND(CASE WHEN ISNULL(b.BhxhNlD, 0) > 0 AND ISNULL(ch.TyLeBhxhNld, 0) > 0 THEN b.BhxhNlD / ch.TyLeBhxhNld
                          WHEN ISNULL(b.TongBaoHiemNlD, 0) > 0 AND ISNULL(ch.TyLeNld, 0) > 0 THEN b.TongBaoHiemNlD / ch.TyLeNld ELSE 0 END * ISNULL(ch.TyLeDv, 0), 0))
    FROM dbo.HR_BANGLUONG_THANG b
    JOIN #K k ON k.Nam = b.Nam AND k.Thang = b.Thang
    CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(b.NhanSuId, k.Den) lt
    OUTER APPLY (SELECT TOP 1 c.TyLeBhxhNld,
                        TyLeNld = ISNULL(NULLIF(c.TyLeBhKhauTru, 0), ISNULL(c.TyLeBhxhNld, 0) + ISNULL(c.TyLeBhytNld, 0) + ISNULL(c.TyLeBhtnNld, 0)),
                        TyLeDv = ISNULL(c.TyLeBhxhDv, 0) + ISNULL(c.TyLeBhytDv, 0) + ISNULL(c.TyLeBhtnDv, 0) + ISNULL(c.TyLeKpcdDv, 0)
                 FROM dbo.HR_CAUHINH_BAOHIEM c
                 WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.IsActived, 1) = 1 AND c.TuNgay <= k.Den AND (c.DenNgay IS NULL OR c.DenNgay >= k.Den)
                 ORDER BY c.TuNgay DESC) ch
    WHERE ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(lt.LoaiNhanVienId, 1) IN (1, 2, 4)
    GROUP BY b.NhanSuId, b.Nam, b.Thang, ISNULL(lt.LoaiNhanVienId, 1);
    -- lương khoán / CTV / thời vụ (bỏ chuyển gộp, bỏ người đã có bảng lương tháng đó)
    INSERT #R (NhanSuId, Nam, Thang, Nguon, Loai, ThuNhap, ThucNhan)
    SELECT k2.NhanSuId, k2.Nam, k2.Thang, 'KHOAN', MAX(lt.LoaiNhanVienId),
           SUM(ISNULL(k2.ThanhTien, 0) + ISNULL(k2.NgayNghiTangThem, 0)), SUM(ISNULL(k2.ThanhTien, 0) + ISNULL(k2.NgayNghiTangThem, 0))
    FROM dbo.HR_LUONGKHOAN_THANG k2
    JOIN #K k ON k.Nam = k2.Nam AND k.Thang = k2.Thang
    OUTER APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(k2.NhanSuId, k.Den) lt
    WHERE ISNULL(k2.IsDeleted, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.KhoanId = k2.Id AND cg.IsDeleted = 0)
      AND NOT EXISTS (SELECT 1 FROM #R r WHERE r.NhanSuId = k2.NhanSuId AND r.Nam = k2.Nam AND r.Thang = k2.Thang)
    GROUP BY k2.NhanSuId, k2.Nam, k2.Thang;
    DELETE #R WHERE ThuNhap = 0 AND ThucNhan = 0;
    UPDATE r SET Loai = COALESCE(r.Loai, n.LoaiNhanVienId), Khac = r.ThuNhap - r.ThucNhan - r.BH - r.Thue
    FROM #R r LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = r.NhanSuId;
    UPDATE r SET Nhom = ISNULL(m.Nhom, 'KHAC') FROM #R r LEFT JOIN @map m ON m.Loai = r.Loai;

    /* ---- 4. người (nhóm = nhóm ở tháng gần nhất có thu nhập trong kỳ) + lọc ---- */
    SELECT n.Id, Ma = n.MaNhanSu, n.HoTen, n.PhongBanId, PhongBan = ISNULL(pb.TenGoi, N'(Chưa gán phòng)'),
           Nhom = (SELECT TOP 1 r.Nhom FROM #R r WHERE r.NhanSuId = n.Id ORDER BY r.Nam DESC, r.Thang DESC)
    INTO #N
    FROM dbo.THONGTINNHANSU n LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
    WHERE EXISTS (SELECT 1 FROM #R r WHERE r.NhanSuId = n.Id);
    -- dòng có nhân sự đã bị xoá khỏi danh mục vẫn tính (không mất tiền) — gom vào «(Chưa gán phòng)»
    INSERT #N (Id, Ma, HoTen, PhongBanId, PhongBan, Nhom)
    SELECT DISTINCT r.NhanSuId, NULL, N'(Không còn hồ sơ)', NULL, N'(Chưa gán phòng)', NULL FROM #R r WHERE NOT EXISTS (SELECT 1 FROM #N x WHERE x.Id = r.NhanSuId);
    UPDATE x SET Nhom = (SELECT TOP 1 r.Nhom FROM #R r WHERE r.NhanSuId = x.Id ORDER BY r.Nam DESC, r.Thang DESC) FROM #N x WHERE x.Nhom IS NULL;

    -- danh sách cho bộ lọc «Nhân sự» (trước khi lọc người, theo đối tượng + phòng)
    SELECT Id, Ma, HoTen INTO #DSN FROM #N WHERE (@dt IS NULL OR Nhom = @dt) AND (@pb IS NULL OR PhongBanId = @pb);

    -- chi nhân sự TOÀN công ty trong kỳ (mẫu số tỷ trọng, không phụ thuộc bộ lọc)
    DECLARE @chiNsCty DECIMAL(18, 0) = (SELECT SUM(ThuNhap + BhDn) FROM #R);

    -- áp lọc: đối tượng theo nhóm của từng tháng (người chuyển nhóm giữa kỳ chỉ tính phần tháng thuộc nhóm đã chọn)
    DELETE r FROM #R r JOIN #N n ON n.Id = r.NhanSuId
    WHERE (@dt IS NOT NULL AND r.Nhom <> @dt) OR (@pb IS NOT NULL AND ISNULL(n.PhongBanId, '00000000-0000-0000-0000-000000000000') <> @pb) OR (@ns IS NOT NULL AND r.NhanSuId <> @ns);

    /* ---- 5. tổng chi công ty (mẫu số tỷ trọng) ---- */
    DECLARE @chiKhac DECIMAL(18, 0) = (SELECT SUM(f.SoTien) FROM dbo.fn_DUAN_ChiPhiThucTe(@tu, @den) f
                                       WHERE f.TinhVao = 1 AND f.Nguon <> 'THOIVU'
                                         AND NOT (f.Nguon = 'TUCHI' AND EXISTS (SELECT 1 FROM dbo.DUAN_CHIPHI_TUCHI c WHERE CAST(c.Id AS VARCHAR(36)) = f.NguonId AND c.GhiChu = 'thoivu-chitra')));

    /* ---- 6. JSON ---- */
    SELECT (SELECT
        Ky = JSON_QUERY((SELECT Tu = CONVERT(VARCHAR(10), @tu, 120), Den = CONVERT(VARCHAR(10), @den, 120), SoThang = (SELECT COUNT(*) FROM #K),
                                DangLoc = CAST(CASE WHEN @dt IS NULL AND @pb IS NULL AND @ns IS NULL THEN 0 ELSE 1 END AS BIT)
                         FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
        Nhom = JSON_QUERY((SELECT Ma = g.Ma, Ten = g.Ten, Loai = (SELECT STRING_AGG(CAST(m.Loai AS VARCHAR(5)), ',') FROM @map m WHERE m.Nhom = g.Ma)
                           FROM (VALUES ('NS01', N'Cố định', 1), ('NS02', N'CTV thường xuyên', 2), ('NS03', N'Chuyên gia quản lý', 3), ('NS04', N'CTV chỉnh lý – Số hoá', 4), ('KHAC', N'Chưa phân loại', 5)) g(Ma, Ten, TT)
                           ORDER BY g.TT FOR JSON PATH)),
        Tong = JSON_QUERY((SELECT SoNguoi = COUNT(DISTINCT r.NhanSuId),
                                  NS01 = COUNT(DISTINCT CASE WHEN n.Nhom = 'NS01' THEN r.NhanSuId END),
                                  Khac = COUNT(DISTINCT CASE WHEN ISNULL(n.Nhom, 'KHAC') <> 'NS01' THEN r.NhanSuId END),
                                  NguoiThang = COUNT(*),
                                  ThuNhap = ISNULL(SUM(r.ThuNhap), 0), ThucNhan = ISNULL(SUM(r.ThucNhan), 0), Thuong = ISNULL(SUM(r.Thuong), 0),
                                  BH = ISNULL(SUM(r.BH), 0), Thue = ISNULL(SUM(r.Thue), 0), Khac2 = ISNULL(SUM(r.Khac), 0),
                                  GiamTru = ISNULL(SUM(r.ThuNhap - r.ThucNhan), 0), BhDn = ISNULL(SUM(r.BhDn), 0), ChiNS = ISNULL(SUM(r.ThuNhap + r.BhDn), 0),
                                  ChiNSCty = ISNULL(@chiNsCty, 0), ChiKhac = ISNULL(@chiKhac, 0)
                           FROM #R r LEFT JOIN #N n ON n.Id = r.NhanSuId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        TheoNhom = JSON_QUERY(ISNULL((
            SELECT Ma = r.Nhom, SoNguoi = COUNT(DISTINCT r.NhanSuId), NguoiThang = COUNT(*),
                   ThuNhap = SUM(r.ThuNhap), ThucNhan = SUM(r.ThucNhan), Thuong = SUM(r.Thuong), GiamTru = SUM(r.ThuNhap - r.ThucNhan), BhDn = SUM(r.BhDn), ChiNS = SUM(r.ThuNhap + r.BhDn)
            FROM #R r GROUP BY r.Nhom ORDER BY r.Nhom FOR JSON PATH), '[]')),
        TheoPhong = JSON_QUERY(ISNULL((
            SELECT PhongBanId = n.PhongBanId, Ten = n.PhongBan, SoNguoi = COUNT(DISTINCT r.NhanSuId), NguoiThang = COUNT(*),
                   ThuNhap = SUM(r.ThuNhap), ThucNhan = SUM(r.ThucNhan), Thuong = SUM(r.Thuong), GiamTru = SUM(r.ThuNhap - r.ThucNhan), BhDn = SUM(r.BhDn), ChiNS = SUM(r.ThuNhap + r.BhDn)
            FROM #R r JOIN #N n ON n.Id = r.NhanSuId
            GROUP BY n.PhongBanId, n.PhongBan
            ORDER BY CASE WHEN n.PhongBanId IS NULL THEN 1 ELSE 0 END, SUM(r.ThuNhap + r.BhDn) DESC FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        TheoThang = JSON_QUERY(ISNULL((
            SELECT k.Nam, k.Thang, SoNguoi = (SELECT COUNT(DISTINCT r.NhanSuId) FROM #R r WHERE r.Nam = k.Nam AND r.Thang = k.Thang),
                   ThuNhap = ISNULL((SELECT SUM(r.ThuNhap) FROM #R r WHERE r.Nam = k.Nam AND r.Thang = k.Thang), 0),
                   ThucNhan = ISNULL((SELECT SUM(r.ThucNhan) FROM #R r WHERE r.Nam = k.Nam AND r.Thang = k.Thang), 0),
                   ChiNS = ISNULL((SELECT SUM(r.ThuNhap + r.BhDn) FROM #R r WHERE r.Nam = k.Nam AND r.Thang = k.Thang), 0)
            FROM #K k ORDER BY k.Nam, k.Thang FOR JSON PATH), '[]')),
        CaNhan = JSON_QUERY(ISNULL((
            SELECT TOP 5000 n.Id, n.Ma, n.HoTen, n.PhongBanId, n.PhongBan, n.Nhom, SoThang = COUNT(*),
                   ThuNhap = SUM(r.ThuNhap), ThucNhan = SUM(r.ThucNhan), Thuong = SUM(r.Thuong), BH = SUM(r.BH), Thue = SUM(r.Thue), Khac = SUM(r.Khac),
                   GiamTru = SUM(r.ThuNhap - r.ThucNhan), BhDn = SUM(r.BhDn), ChiNS = SUM(r.ThuNhap + r.BhDn),
                   Nguon = STRING_AGG(r.Nguon, ',') WITHIN GROUP (ORDER BY r.Nguon)
            FROM #R r JOIN #N n ON n.Id = r.NhanSuId
            GROUP BY n.Id, n.Ma, n.HoTen, n.PhongBanId, n.PhongBan, n.Nhom
            ORDER BY SUM(r.ThuNhap) DESC, n.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        DsPhongBan = JSON_QUERY(ISNULL((SELECT Id, Ten = TenGoi FROM dbo.DM_PHONGBAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY TenGoi FOR JSON PATH), '[]')),
        DsNhanSu = JSON_QUERY(ISNULL((SELECT Id, Ma, HoTen FROM #DSN ORDER BY HoTen FOR JSON PATH), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END

GO
