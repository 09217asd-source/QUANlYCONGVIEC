/* 14/12/2026 — TỔNG QUAN NHÂN SỰ (sp_HR_NhanSu_TongQuan): «Tổng chi NS» cùng cách Tổng thu nhập — chủ dự án «Sửa cho khớp» 14/12.
   Sinh từ định nghĩa sống PROD 14/12 (md5 EFA884CB, DEV = PROD), chỉ đổi CTE «luong» của khối chi phí nhân sự:
   trước: ThucLinh + TamUng + KhauTruKhac (gồm tạm ứng dự án, không gồm BH công ty đóng)
   nay:   TongThuNhap − PhuCapKhac (tạm ứng dự án) + BH công ty đóng (HR_CAUHINH_BAOHIEM tại cuối tháng) — như sp_HR_Luong_TongThuNhap.
   Lương khoán / CTV giữ nguyên. Trạng thái: DEV ✓ 14/12. PROD ✓ 14/12 (chủ dự án «Chạy PROD»; md5 DEV = PROD DDA73CAE tính cả dòng trạng thái cũ — chạy lại tệp này thì md5 đổi).
   Thử trên số PROD (thủ tục tạm #, chỉ đọc): «Tổng chi NS» mới = ChiNS Tổng thu nhập T8–T12 (317,7 / 363,5 / 363,1 / 320,0 / 286,0 tr), các trường khác không đổi.
   Phục hồi: DOCUMENTS/NhanSu/TongQuan/_bk_sp_HR_NhanSu_TongQuan_PROD_20261214.sql */

/* nhansu_tongquan_dieuchuyen_11-12.sql — Tổng quan nhân sự theo hình 31 «Mô tả smartbee»: khối Biến động thêm «Điều chuyển» (đổi phòng ban trong tháng);
   hình 32: danh sách nhân sự phòng thêm GioOT (công tăng thêm).
   Sinh từ định nghĩa sống sp_HR_NhanSu_TongQuan (DEV = PROD md5 3B110318 trước khi sửa) + 1 nhánh UNION ALL 'DIEUCHUYEN'. CHỈ ĐỌC.
   ĐÃ CHẠY: DEV 11/12 ✓ · PROD: CHƯA (chờ chủ dự án «chạy PROD»). Phục hồi: chạy lại định nghĩa cũ (bỏ nhánh DIEUCHUYEN). */
/* 06/12/2026 — TỔNG QUAN NHÂN SỰ (toàn công ty / đơn vị / một phòng ban) theo tháng
   Màn: /ThongTinNhanSu/TongQuanNhanSu (FE G3Api "ns-tongquan" → BE api/nhansu3/ns-tongquan → GiaiDoan3Service.NhanSuTongQuan).
   CHỈ ĐỌC — không ghi dữ liệu. CREATE OR ALTER, chạy lại được. Chạy DEV trước; PROD chỉ khi chủ dự án nói rõ.
   Trạng thái: DEV 06/12/2026 (chưa chạy PROD).

   Nguồn (dùng lại, KHÔNG tự tính lại kiểu khác):
     · Còn làm tại kỳ         : fn_HR_NhanSu_LamTrongKy (đợt làm việc) — kỳ này và kỳ trước → Tăng mới / Giảm.
     · Loại NV tại cuối kỳ    : fn_HR_NhanSu_LoaiTaiNgay (point-in-time, HR_NHANSU_DIENBIEN_LOAI) → nhóm NS01–NS04.
     · Nhóm NS01–NS04         : bảng ánh xạ loại → nhóm. Mặc định 1,2,4,5,6 → NS01 (cố định) · 3,8 → NS02 (CTV thường xuyên)
                                · (không loại nào) → NS03 (chuyên gia) · 7,9 → NS04 (CTV chỉnh lý – số hoá) · trống → KHAC.
                                Sửa được không cần sửa SP: HT_CAUHINH_CHUNG Khoa 'NS_NHOM_TONGQUAN', GiaTri {"NS01":[1,2,4,5,6],"NS02":[3,8],"NS03":[],"NS04":[7,9]}.
     · Giờ công hoàn thành    : fn_DUAN_GioCong_ThongKe (= trang «Thống kê số giờ công», cùng nguồn phân bổ chi phí dự án).
     · Giờ công trễ           : giờ chi tiết của công việc hoàn thành (TrangThaiId 6) có ngày hoàn thành chi tiết > hạn công việc (DuKienDenNgay).
     · KPI                    : HR_DIEMTHANG.Diem (điểm tháng 100 ±) — trung bình người có điểm.
     · Chi phí nhân sự        : y cách sp_HR_CHIPHI_NhanSuTheoPhong — loại tại tháng 1/2/4: ThucLinh + TamUng + KhauTruKhac (bảng lương);
                                loại khác: lương khoán ThanhTien + NgayNghiTangThem (trừ khoản «chuyển gộp» HR_LUONG_CHUYENGOP), gồm cả thời vụ (loại 9).
     · Tổng chi phí           : chi phí nhân sự + fn_DUAN_ChiPhiThucTe(TinhVao=1) trừ tiền công thời vụ (THOIVU, tự chi «thoivu-chitra») để không đếm trùng.
     · Đi trễ                 : CHAMCONG giờ vào sớm nhất/ngày > giờ bắt đầu ca + 15' (như bảng công sp_HR_CongThang_TongHop), vào sau giờ kết thúc ca = quên chấm vào, không tính; vắng = người chấm công (IsChamCong tại ngày) đang làm, không có bản ghi ngày T2–T6.
     · Vị trí việc làm        : kế hoạch = DM_PHONGBAN.SoLuongDinhBien (như sp_HR_VITRIVIECLAM_GetTree), thực tế = NS01 đang làm.
     · Đào tạo                : QUYETDINHDAOTAOBOIDUONG_NHANSU × NV_QUYETDINHDAOTAOBOIDUONG giao năm của kỳ.
     · Thay đổi khác          : HR_NHANSU_CHUYENNHOM trong kỳ (chưa hoàn tác).
     · Điều chuyển (11/12)    : HR_NHANSU_LICHSU Truong 'PhongBanId' đổi phòng có hiệu lực trong kỳ → BienDong Loai 'DIEUCHUYEN'.
     · Công tăng thêm (11/12) : DanhSach.GioOT = fn_CC_OT_CongViec (giờ OT khai trong công việc, cùng Sổ lương) qua TAIKHOAN.NhanSuId.
   @ThamSo JSON: Nam, Thang (mặc định tháng hiện tại), DonViId, PhongBanId (có → trả DanhSach + GioTuan + ViTri), DanhSach (1 = trả danh sách cả khi không chọn phòng). */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_TongQuan
    @ThamSo NVARCHAR(MAX) = NULL, @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT),
            @thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @dv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.DonViId') AS UNIQUEIDENTIFIER),
            @pb UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.PhongBanId') AS UNIQUEIDENTIFIER),
            @layDs BIT = CASE WHEN JSON_VALUE(@ThamSo, '$.DanhSach') IN ('1', 'true') THEN 1 ELSE 0 END,
            @homNay DATE = CAST(GETDATE() AS DATE);
    IF @dv = '00000000-0000-0000-0000-000000000000' SET @dv = NULL;
    IF @pb = '00000000-0000-0000-0000-000000000000' SET @pb = NULL;
    IF @nam IS NULL OR @nam < 2000 OR @nam > 2100 SET @nam = YEAR(@homNay);
    IF @thang IS NULL OR @thang NOT BETWEEN 1 AND 12 SET @thang = MONTH(@homNay);
    IF @pb IS NOT NULL SET @layDs = 1;
    DECLARE @tu DATE = DATEFROMPARTS(@nam, @thang, 1);
    DECLARE @den DATE = EOMONTH(@tu), @tuT DATE = DATEADD(MONTH, -1, @tu);
    DECLARE @denT DATE = EOMONTH(@tuT), @namT INT = YEAR(@tuT), @thangT INT = MONTH(@tuT);
    DECLARE @ngayDD DATE = CASE WHEN @homNay < @den THEN @homNay ELSE @den END;   -- ngày điểm danh: hôm nay (tháng hiện tại) hoặc cuối kỳ
    IF @ngayDD < @tu SET @ngayDD = @tu;
    DECLARE @laNgayLam BIT = CASE WHEN DATEDIFF(DAY, '19000101', @ngayDD) % 7 < 5 THEN 1 ELSE 0 END;   -- 1900-01-01 là thứ Hai

    /* ---- 1. ánh xạ loại → nhóm ---- */
    DECLARE @map TABLE (Loai INT PRIMARY KEY, Nhom VARCHAR(5));
    DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'NS_NHOM_TONGQUAN');
    IF ISJSON(@cfg) = 1
        INSERT @map (Loai, Nhom)
        SELECT DISTINCT TRY_CAST(v.value AS INT), g.[key] FROM OPENJSON(@cfg) g CROSS APPLY OPENJSON(g.value) v
        WHERE g.[key] IN ('NS01', 'NS02', 'NS03', 'NS04') AND TRY_CAST(v.value AS INT) IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM OPENJSON(@cfg) g2 CROSS APPLY OPENJSON(g2.value) v2 WHERE TRY_CAST(v2.value AS INT) = TRY_CAST(v.value AS INT) AND g2.[key] < g.[key]);
    IF NOT EXISTS (SELECT 1 FROM @map)
        INSERT @map VALUES (1, 'NS01'), (2, 'NS01'), (4, 'NS01'), (5, 'NS01'), (6, 'NS01'), (3, 'NS02'), (8, 'NS02'), (7, 'NS04'), (9, 'NS04');

    /* ---- 2. nhân sự: còn làm kỳ này / kỳ trước, loại & nhóm tại cuối kỳ (TOÀN CÔNG TY; InPV = trong phạm vi lọc) ---- */
    CREATE TABLE #N (Id UNIQUEIDENTIFIER PRIMARY KEY, Ma NVARCHAR(100), HoTen NVARCHAR(300), Anh NVARCHAR(500), DonViId UNIQUEIDENTIFIER, PhongBanId UNIQUEIDENTIFIER,
                     ChucVu NVARCHAR(500), Lam BIT, LamT BIT, Loai INT, LoaiT INT, Nhom VARCHAR(5), NhomT VARCHAR(5), ChamCong BIT, InPV BIT, TaiKhoanId UNIQUEIDENTIFIER);
    INSERT #N (Id, Ma, HoTen, Anh, DonViId, PhongBanId, ChucVu, Lam, LamT, Loai, LoaiT, ChamCong, InPV)
    SELECT n.Id, n.MaNhanSu, n.HoTen, REPLACE(NULLIF(LTRIM(RTRIM(n.HinhAnh)), N''), N'\', N'/'), n.DonViId, n.PhongBanId, cv.TenChucVu,
           k.CoLam, kt.CoLam, COALESCE(lt.LoaiNhanVienId, n.LoaiNhanVienId), COALESCE(lt2.LoaiNhanVienId, n.LoaiNhanVienId), ISNULL(lt.IsChamCong, n.IsChamCong),
           CASE WHEN (@dv IS NULL OR n.DonViId = @dv) AND (@pb IS NULL OR n.PhongBanId = @pb) THEN 1 ELSE 0 END
    FROM dbo.THONGTINNHANSU n
    LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
    CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @tu, @den) k
    CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @tuT, @denT) kt
    OUTER APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @den) lt
    OUTER APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @denT) lt2
    WHERE ISNULL(n.IsDeleted, 0) = 0 AND (k.CoLam = 1 OR kt.CoLam = 1);
    UPDATE x SET Nhom = ISNULL(m.Nhom, 'KHAC'), NhomT = ISNULL(m2.Nhom, 'KHAC') FROM #N x LEFT JOIN @map m ON m.Loai = x.Loai LEFT JOIN @map m2 ON m2.Loai = x.LoaiT;
    -- tài khoản của nhân sự (TAIKHOAN.NhanSuId → MaNV = MaNhanSu → ánh xạ chung)
    SELECT tk.TaiKhoanId, tk.NhanSuId INTO #TK FROM dbo.fn_DUAN_TaiKhoanNhanSu() tk WHERE tk.NhanSuId IS NOT NULL;
    INSERT #TK SELECT t.Id, t.NhanSuId FROM dbo.TAIKHOAN t WHERE t.IsDeleted = 0 AND t.NhanSuId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #TK x WHERE x.TaiKhoanId = t.Id);
    UPDATE x SET TaiKhoanId = (SELECT TOP 1 t.TaiKhoanId FROM #TK t WHERE t.NhanSuId = x.Id), Anh = ISNULL(x.Anh, (SELECT TOP 1 REPLACE(NULLIF(a.AnhDaiDien, N''), N'\', N'/') FROM dbo.TAIKHOAN a JOIN #TK t ON t.TaiKhoanId = a.Id WHERE t.NhanSuId = x.Id AND a.AnhDaiDien NOT LIKE N'%no-image%'))
    FROM #N x;

    /* ---- 3. số liệu theo người (kỳ này: K = 0, kỳ trước: K = 1) ---- */
    CREATE TABLE #S (NhanSuId UNIQUEIDENTIFIER, K TINYINT, Gio DECIMAL(18, 2) DEFAULT 0, GioTre DECIMAL(18, 2) DEFAULT 0, Kpi DECIMAL(9, 2) NULL, XepLoai VARCHAR(5) NULL,
                     ChiPhi DECIMAL(18, 0) DEFAULT 0, DiTre INT DEFAULT 0, PhutTre INT DEFAULT 0, DaoTao INT DEFAULT 0, PRIMARY KEY (NhanSuId, K));
    INSERT #S (NhanSuId, K) SELECT Id, 0 FROM #N UNION ALL SELECT Id, 1 FROM #N;
    -- giờ công hoàn thành
    UPDATE s SET Gio = g.SoGio FROM #S s JOIN (SELECT NhanSuId, SUM(SoGio) SoGio FROM dbo.fn_DUAN_GioCong_ThongKe(@tu, @den) WHERE NhanSuId IS NOT NULL GROUP BY NhanSuId) g ON g.NhanSuId = s.NhanSuId WHERE s.K = 0;
    UPDATE s SET Gio = g.SoGio FROM #S s JOIN (SELECT NhanSuId, SUM(SoGio) SoGio FROM dbo.fn_DUAN_GioCong_ThongKe(@tuT, @denT) WHERE NhanSuId IS NOT NULL GROUP BY NhanSuId) g ON g.NhanSuId = s.NhanSuId WHERE s.K = 1;
    -- giờ công trễ hạn
    ;WITH tre AS (
        SELECT t.NhanSuId, K = CASE WHEN CT.NgayHoanThanh >= @tu THEN 0 ELSE 1 END, Gio = SUM(ISNULL(CT.SoGioCong, 0))
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId
        JOIN #TK t ON t.TaiKhoanId = CV.NguoiThucHienId
        WHERE ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.IsDeleted, 0) = 0 AND ISNULL(CV.TrangThaiId, 0) = 6 AND CV.DuKienDenNgay IS NOT NULL
          AND CT.NgayHoanThanh >= @tuT AND CT.NgayHoanThanh < DATEADD(DAY, 1, @den) AND CAST(CT.NgayHoanThanh AS DATE) > CAST(CV.DuKienDenNgay AS DATE)
        GROUP BY t.NhanSuId, CASE WHEN CT.NgayHoanThanh >= @tu THEN 0 ELSE 1 END)
    UPDATE s SET GioTre = tre.Gio FROM #S s JOIN tre ON tre.NhanSuId = s.NhanSuId AND tre.K = s.K;
    -- KPI (điểm tháng)
    UPDATE s SET Kpi = d.Diem, XepLoai = d.XepLoai
    FROM #S s CROSS APPLY (SELECT TOP 1 h.Diem, h.XepLoai FROM dbo.HR_DIEMTHANG h JOIN #TK t ON t.TaiKhoanId = h.TaiKhoanId
                           WHERE t.NhanSuId = s.NhanSuId AND h.Nam = CASE s.K WHEN 0 THEN @nam ELSE @namT END AND h.Thang = CASE s.K WHEN 0 THEN @thang ELSE @thangT END AND h.Diem IS NOT NULL
                           ORDER BY h.PhienBan DESC, h.NgayTinh DESC) d;
    -- chi phí nhân sự (cách sp_HR_CHIPHI_NhanSuTheoPhong, gộp cả thời vụ)
    ;WITH ky AS (SELECT 0 K, @nam Nam, @thang Thang, @den Den UNION ALL SELECT 1, @namT, @thangT, @denT),
          luong AS (SELECT b.NhanSuId, ky.K, Tien = SUM(ISNULL(b.TongThuNhap, 0) - ISNULL(b.PhuCapKhac, 0)
                        + ROUND(CASE WHEN ISNULL(b.BhxhNlD, 0) > 0 AND ISNULL(ch.TyLeBhxhNld, 0) > 0 THEN b.BhxhNlD / ch.TyLeBhxhNld
                                     WHEN ISNULL(b.TongBaoHiemNlD, 0) > 0 AND ISNULL(ch.TyLeNld, 0) > 0 THEN b.TongBaoHiemNlD / ch.TyLeNld ELSE 0 END * ISNULL(ch.TyLeDv, 0), 0))
        -- [14/12] cùng cách sp_HR_Luong_TongThuNhap (Chi cho nhân sự = Tổng thu nhập + BH công ty đóng); tạm ứng dự án (PhuCapKhac) không phải chi nhân sự
                    FROM dbo.HR_BANGLUONG_THANG b JOIN ky ON ky.Nam = b.Nam AND ky.Thang = b.Thang
                    CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(b.NhanSuId, ky.Den) lt
        OUTER APPLY (SELECT TOP 1 c.TyLeBhxhNld,
                            TyLeNld = ISNULL(NULLIF(c.TyLeBhKhauTru, 0), ISNULL(c.TyLeBhxhNld, 0) + ISNULL(c.TyLeBhytNld, 0) + ISNULL(c.TyLeBhtnNld, 0)),
                            TyLeDv = ISNULL(c.TyLeBhxhDv, 0) + ISNULL(c.TyLeBhytDv, 0) + ISNULL(c.TyLeBhtnDv, 0) + ISNULL(c.TyLeKpcdDv, 0)
                     FROM dbo.HR_CAUHINH_BAOHIEM c
                     WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.IsActived, 1) = 1 AND c.TuNgay <= ky.Den AND (c.DenNgay IS NULL OR c.DenNgay >= ky.Den)
                     ORDER BY c.TuNgay DESC) ch
                    WHERE ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(lt.LoaiNhanVienId, 1) IN (1, 2, 4)
                    GROUP BY b.NhanSuId, ky.K),
          khoan AS (SELECT k.NhanSuId, ky.K, Tien = SUM(ISNULL(k.ThanhTien, 0) + ISNULL(k.NgayNghiTangThem, 0))
                    FROM dbo.HR_LUONGKHOAN_THANG k JOIN ky ON ky.Nam = k.Nam AND ky.Thang = k.Thang
                    WHERE ISNULL(k.IsDeleted, 0) = 0
                      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_CHUYENGOP cg WHERE cg.KhoanId = k.Id AND cg.IsDeleted = 0)
                      AND NOT EXISTS (SELECT 1 FROM luong l WHERE l.NhanSuId = k.NhanSuId AND l.K = ky.K)
                    GROUP BY k.NhanSuId, ky.K),
          tong AS (SELECT NhanSuId, K, Tien FROM luong UNION ALL SELECT NhanSuId, K, Tien FROM khoan)
    SELECT NhanSuId, K, Tien = SUM(Tien) INTO #CP FROM tong GROUP BY NhanSuId, K;
    UPDATE s SET ChiPhi = c.Tien FROM #S s JOIN #CP c ON c.NhanSuId = s.NhanSuId AND c.K = s.K;
    -- đi trễ trong tháng (giờ vào sớm nhất mỗi ngày so giờ bắt đầu ca)
    -- cùng quy tắc bảng công (sp_HR_CongThang_TongHop): muộn khi vào sau giờ bắt đầu ca + 15 phút, phút muộn tính từ giờ bắt đầu;
    -- giờ «vào» từ giờ kết thúc ca trở đi là quên chấm vào (chỉ có lượt về) → không tính đi trễ
    DECLARE @caBd TIME, @caKt TIME;
    SELECT TOP 1 @caBd = ThoiGianBatDau, @caKt = ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
    SELECT @caBd = ISNULL(@caBd, '08:00'), @caKt = ISNULL(@caKt, '17:15');
    SELECT t.NhanSuId, Ngay = CAST(c.NgayThang AS DATE), GioVao = MIN(c.GioVao), BatDau = ISNULL(MIN(ca.ThoiGianBatDau), @caBd), KetThuc = ISNULL(MIN(ca.ThoiGianKetThuc), @caKt)
    INTO #CC
    FROM dbo.CHAMCONG c JOIN #TK t ON t.TaiKhoanId = c.NhanVienId
    LEFT JOIN dbo.DM_CALAMVIEC ca ON ca.Id = c.CaLamViecId
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= @tuT AND c.NgayThang < DATEADD(DAY, 1, @den)
    GROUP BY t.NhanSuId, CAST(c.NgayThang AS DATE);
    ALTER TABLE #CC ADD PhutTre INT NULL;
    UPDATE #CC SET PhutTre = CASE WHEN GioVao IS NOT NULL AND CAST(GioVao AS TIME) > DATEADD(MINUTE, 15, BatDau) AND CAST(GioVao AS TIME) < KetThuc
                                  THEN DATEDIFF(MINUTE, BatDau, CAST(GioVao AS TIME)) ELSE 0 END;
    -- 06/12/2026: ngày đi / về công tác đã duyệt không tính đi trễ
    UPDATE c SET PhutTre = 0 FROM #CC c
    WHERE c.PhutTre > 0 AND EXISTS (SELECT 1 FROM #TK t CROSS APPLY dbo.fn_CC_DangKyNgay(t.TaiKhoanId, c.Ngay) x WHERE t.NhanSuId = c.NhanSuId AND x.Loai = 'CONGTAC' AND x.NgayDiVe = 1);
    UPDATE s SET DiTre = x.Lan, PhutTre = x.Phut
    FROM #S s JOIN (SELECT NhanSuId, K = CASE WHEN Ngay >= @tu THEN 0 ELSE 1 END, Lan = SUM(CASE WHEN PhutTre > 0 THEN 1 ELSE 0 END), Phut = SUM(PhutTre)
                    FROM #CC GROUP BY NhanSuId, CASE WHEN Ngay >= @tu THEN 0 ELSE 1 END) x ON x.NhanSuId = s.NhanSuId AND x.K = s.K;
    -- đào tạo trong năm của kỳ
    UPDATE s SET DaoTao = x.So
    FROM #S s JOIN (SELECT dn.NhanSuId, So = COUNT(DISTINCT q.Id) FROM dbo.QUYETDINHDAOTAOBOIDUONG_NHANSU dn JOIN dbo.NV_QUYETDINHDAOTAOBOIDUONG q ON q.Id = dn.QuyetDinhId
                    WHERE ISNULL(dn.IsDeleted, 0) = 0 AND ISNULL(q.IsDeleted, 0) = 0
                      AND ISNULL(q.TuNgay, q.NgayQuyetDinh) <= DATEFROMPARTS(@nam, 12, 31) AND ISNULL(q.DenNgay, ISNULL(q.TuNgay, q.NgayQuyetDinh)) >= DATEFROMPARTS(@nam, 1, 1)
                    GROUP BY dn.NhanSuId) x ON x.NhanSuId = s.NhanSuId
    WHERE s.K = 0;

    /* ---- 4. tổng chi phí (mẫu số «chiếm %») ---- */
    DECLARE @chiKhac DECIMAL(18, 0) = (SELECT SUM(f.SoTien) FROM dbo.fn_DUAN_ChiPhiThucTe(@tu, @den) f
                                       WHERE f.TinhVao = 1 AND f.Nguon <> 'THOIVU'
                                         AND NOT (f.Nguon = 'TUCHI' AND EXISTS (SELECT 1 FROM dbo.DUAN_CHIPHI_TUCHI c WHERE CAST(c.Id AS VARCHAR(36)) = f.NguonId AND c.GhiChu = 'thoivu-chitra')));

    /* ---- 5. bảng gộp theo người (kỳ này) ---- */
    SELECT n.*, s.Gio, s.GioTre, s.Kpi, s.XepLoai, s.ChiPhi, s.DiTre, s.PhutTre, s.DaoTao,
           Tang = CAST(CASE WHEN n.Lam = 1 AND ISNULL(n.LamT, 0) = 0 THEN 1 ELSE 0 END AS BIT),
           Giam = CAST(CASE WHEN ISNULL(n.Lam, 0) = 0 AND n.LamT = 1 THEN 1 ELSE 0 END AS BIT),
           TreHomNay = (SELECT TOP 1 c.PhutTre FROM #CC c WHERE c.NhanSuId = n.Id AND c.Ngay = @ngayDD AND c.PhutTre > 0),
           Vang = CAST(CASE WHEN @laNgayLam = 1 AND n.Lam = 1 AND n.ChamCong = 1 AND n.Nhom IN ('NS01', 'NS02') AND NOT EXISTS (SELECT 1 FROM #CC c WHERE c.NhanSuId = n.Id AND c.Ngay = @ngayDD) THEN 1 ELSE 0 END AS BIT)
    INTO #P FROM #N n JOIN #S s ON s.NhanSuId = n.Id AND s.K = 0;
    SELECT n.Id, n.InPV, n.PhongBanId, n.LamT, n.NhomT, s.Gio, s.GioTre, s.Kpi, s.ChiPhi INTO #PT FROM #N n JOIN #S s ON s.NhanSuId = n.Id AND s.K = 1;
    -- chuyển nhóm trong kỳ
    SELECT c.NhanSuId, c.LoaiCu, c.LoaiMoi, c.NgayChuyen INTO #CN FROM dbo.HR_NHANSU_CHUYENNHOM c
    WHERE ISNULL(c.DaHoanTac, 0) = 0 AND c.NgayChuyen BETWEEN @tu AND @den;

    /* ---- 6. JSON ---- */
    SELECT (SELECT
        Ky = JSON_QUERY((SELECT Nam = @nam, Thang = @thang, Tu = CONVERT(VARCHAR(10), @tu, 120), Den = CONVERT(VARCHAR(10), @den, 120),
                                NgayDiemDanh = CONVERT(VARCHAR(10), @ngayDD, 120), LaNgayLam = @laNgayLam, NamTruoc = @namT, ThangTruoc = @thangT
                         FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
        PhamVi = JSON_QUERY((SELECT DonViId = @dv, PhongBanId = @pb,
                                    TenDonVi = (SELECT TenGoi FROM dbo.DM_DONVI WHERE Id = @dv), TenPhongBan = (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @pb)
                             FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        Nhom = JSON_QUERY((SELECT Ma = g.Ma, Ten = g.Ten, Loai = (SELECT STRING_AGG(CAST(m.Loai AS VARCHAR(5)), ',') FROM @map m WHERE m.Nhom = g.Ma)
                           FROM (VALUES ('NS01', N'Cố định', 1), ('NS02', N'CTV thường xuyên', 2), ('NS03', N'Chuyên gia quản lý', 3), ('NS04', N'CTV chỉnh lý – Số hoá', 4), ('KHAC', N'Chưa phân loại', 5)) g(Ma, Ten, TT)
                           ORDER BY g.TT FOR JSON PATH)),
        -- tổng trong phạm vi (kỳ này)
        Tong = JSON_QUERY((SELECT Tong = SUM(CASE WHEN Lam = 1 THEN 1 ELSE 0 END),
                                  NS01 = SUM(CASE WHEN Lam = 1 AND Nhom = 'NS01' THEN 1 ELSE 0 END), NS02 = SUM(CASE WHEN Lam = 1 AND Nhom = 'NS02' THEN 1 ELSE 0 END),
                                  NS03 = SUM(CASE WHEN Lam = 1 AND Nhom = 'NS03' THEN 1 ELSE 0 END), NS04 = SUM(CASE WHEN Lam = 1 AND Nhom = 'NS04' THEN 1 ELSE 0 END),
                                  KHAC = SUM(CASE WHEN Lam = 1 AND Nhom = 'KHAC' THEN 1 ELSE 0 END),
                                  Tang = SUM(CAST(Tang AS INT)), Giam = SUM(CAST(Giam AS INT)),
                                  Gio = ISNULL(SUM(Gio), 0), GioTre = ISNULL(SUM(GioTre), 0), ChiPhi = ISNULL(SUM(ChiPhi), 0),
                                  ChiNS01 = SUM(CASE WHEN Nhom = 'NS01' THEN ChiPhi ELSE 0 END), ChiNS02 = SUM(CASE WHEN Nhom = 'NS02' THEN ChiPhi ELSE 0 END),
                                  ChiNS03 = SUM(CASE WHEN Nhom = 'NS03' THEN ChiPhi ELSE 0 END), ChiNS04 = SUM(CASE WHEN Nhom = 'NS04' THEN ChiPhi ELSE 0 END),
                                  ChiKHAC = SUM(CASE WHEN Nhom = 'KHAC' THEN ChiPhi ELSE 0 END),
                                  Kpi = CAST(AVG(CASE WHEN Lam = 1 THEN Kpi END) AS DECIMAL(9, 2)), SoKpi = COUNT(CASE WHEN Lam = 1 THEN Kpi END),
                                  SoCoGio = SUM(CASE WHEN Gio > 0 THEN 1 ELSE 0 END),
                                  DiTre = SUM(DiTre), PhutTre = SUM(PhutTre), DaoTao = SUM(CASE WHEN DaoTao > 0 THEN 1 ELSE 0 END), LuotDaoTao = SUM(DaoTao),
                                  TreHomNay = SUM(CASE WHEN TreHomNay > 0 THEN 1 ELSE 0 END), Vang = SUM(CAST(Vang AS INT)),
                                  ChuyenNhom = (SELECT COUNT(*) FROM #CN c JOIN #N x ON x.Id = c.NhanSuId WHERE x.InPV = 1),
                                  DinhBien = (SELECT SUM(pb.SoLuongDinhBien) FROM dbo.DM_PHONGBAN pb WHERE ISNULL(pb.IsDeleted, 0) = 0 AND ISNULL(pb.IsActived, 1) = 1
                                                AND (@pb IS NULL OR pb.Id = @pb) AND (@dv IS NULL OR pb.DonViId = @dv))
                           FROM #P WHERE InPV = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        Truoc = JSON_QUERY((SELECT Tong = SUM(CASE WHEN LamT = 1 THEN 1 ELSE 0 END), NS01 = SUM(CASE WHEN LamT = 1 AND NhomT = 'NS01' THEN 1 ELSE 0 END),
                                   Khac = SUM(CASE WHEN LamT = 1 AND NhomT <> 'NS01' THEN 1 ELSE 0 END),
                                   Gio = ISNULL(SUM(Gio), 0), GioTre = ISNULL(SUM(GioTre), 0), ChiPhi = ISNULL(SUM(ChiPhi), 0),
                                   Kpi = CAST(AVG(CASE WHEN LamT = 1 THEN Kpi END) AS DECIMAL(9, 2)), SoCoGio = SUM(CASE WHEN Gio > 0 THEN 1 ELSE 0 END)
                            FROM #PT WHERE InPV = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        -- toàn công ty (để so sánh khi xem đơn vị / phòng)
        Cty = JSON_QUERY((SELECT Tong = SUM(CASE WHEN Lam = 1 THEN 1 ELSE 0 END), Gio = ISNULL(SUM(Gio), 0), GioTre = ISNULL(SUM(GioTre), 0), ChiPhi = ISNULL(SUM(ChiPhi), 0),
                                 Kpi = CAST(AVG(CASE WHEN Lam = 1 THEN Kpi END) AS DECIMAL(9, 2)), TongChiPhi = ISNULL(SUM(ChiPhi), 0) + ISNULL(@chiKhac, 0),
                                 ChiKhac = ISNULL(@chiKhac, 0)
                          FROM #P FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        CtyTruoc = JSON_QUERY((SELECT Kpi = CAST(AVG(CASE WHEN LamT = 1 THEN Kpi END) AS DECIMAL(9, 2)) FROM #PT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        -- theo phòng ban (trong phạm vi)
        TheoPhong = JSON_QUERY(ISNULL((
            SELECT PhongBanId = p.PhongBanId, Ten = ISNULL(pb.TenGoi, N'(Chưa gán phòng)'), DonVi = dv.TenGoi, DinhBien = MAX(pb.SoLuongDinhBien),
                   Tong = SUM(CASE WHEN p.Lam = 1 THEN 1 ELSE 0 END),
                   NS01 = SUM(CASE WHEN p.Lam = 1 AND p.Nhom = 'NS01' THEN 1 ELSE 0 END), NS02 = SUM(CASE WHEN p.Lam = 1 AND p.Nhom = 'NS02' THEN 1 ELSE 0 END),
                   NS03 = SUM(CASE WHEN p.Lam = 1 AND p.Nhom = 'NS03' THEN 1 ELSE 0 END), NS04 = SUM(CASE WHEN p.Lam = 1 AND p.Nhom = 'NS04' THEN 1 ELSE 0 END),
                   KHAC = SUM(CASE WHEN p.Lam = 1 AND p.Nhom = 'KHAC' THEN 1 ELSE 0 END),
                   Tang = SUM(CAST(p.Tang AS INT)), Giam = SUM(CAST(p.Giam AS INT)),
                   Gio = ISNULL(SUM(p.Gio), 0), GioTre = ISNULL(SUM(p.GioTre), 0), ChiPhi = ISNULL(SUM(p.ChiPhi), 0),
                   ChiNS01 = SUM(CASE WHEN p.Nhom = 'NS01' THEN p.ChiPhi ELSE 0 END), ChiNS02 = SUM(CASE WHEN p.Nhom = 'NS02' THEN p.ChiPhi ELSE 0 END),
                   ChiNS03 = SUM(CASE WHEN p.Nhom = 'NS03' THEN p.ChiPhi ELSE 0 END), ChiNS04 = SUM(CASE WHEN p.Nhom = 'NS04' THEN p.ChiPhi ELSE 0 END),
                   ChiKHAC = SUM(CASE WHEN p.Nhom = 'KHAC' THEN p.ChiPhi ELSE 0 END),
                   Kpi = CAST(AVG(CASE WHEN p.Lam = 1 THEN p.Kpi END) AS DECIMAL(9, 2)), SoKpi = COUNT(CASE WHEN p.Lam = 1 THEN p.Kpi END),
                   KpiA = SUM(CASE WHEN p.Lam = 1 AND p.XepLoai = 'A' THEN 1 ELSE 0 END), KpiD = SUM(CASE WHEN p.Lam = 1 AND p.XepLoai IN ('D', 'E', 'F') THEN 1 ELSE 0 END),
                   SoCoGio = SUM(CASE WHEN p.Gio > 0 THEN 1 ELSE 0 END),
                   DiTre = SUM(p.DiTre), PhutTre = SUM(p.PhutTre), DaoTao = SUM(CASE WHEN p.DaoTao > 0 THEN 1 ELSE 0 END), LuotDaoTao = SUM(p.DaoTao),
                   Vang = SUM(CAST(p.Vang AS INT)), TreHomNay = SUM(CASE WHEN p.TreHomNay > 0 THEN 1 ELSE 0 END),
                   ChuyenNhom = (SELECT COUNT(*) FROM #CN c JOIN #N x ON x.Id = c.NhanSuId WHERE x.InPV = 1 AND ((x.PhongBanId = p.PhongBanId) OR (x.PhongBanId IS NULL AND p.PhongBanId IS NULL)))
            FROM #P p LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = p.PhongBanId LEFT JOIN dbo.DM_DONVI dv ON dv.Id = pb.DonViId
            WHERE p.InPV = 1
            GROUP BY p.PhongBanId, pb.TenGoi, dv.TenGoi
            ORDER BY CASE WHEN p.PhongBanId IS NULL THEN 1 ELSE 0 END, SUM(CASE WHEN p.Lam = 1 THEN 1 ELSE 0 END) DESC, pb.TenGoi
            FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        -- nhân sự xuất sắc: giờ công hoàn thành cao nhất (đang làm, trong phạm vi)
        XuatSac = JSON_QUERY((SELECT TOP 1 p.Id, p.Ma, p.HoTen, p.Anh, PhongBan = pb.TenGoi, p.Gio, p.Kpi FROM #P p LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = p.PhongBanId
                              WHERE p.InPV = 1 AND p.Lam = 1 AND p.Gio > 0 ORDER BY p.Gio DESC, p.Kpi DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        TreHomNay = JSON_QUERY(ISNULL((SELECT TOP 20 p.Id, p.HoTen, p.Anh, Phut = p.TreHomNay FROM #P p WHERE p.InPV = 1 AND p.TreHomNay > 0 ORDER BY p.TreHomNay DESC FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        VangHomNay = JSON_QUERY(ISNULL((SELECT TOP 50 p.Id, p.HoTen, p.Anh, PhongBan = pb.TenGoi FROM #P p LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = p.PhongBanId
                                        WHERE p.InPV = 1 AND p.Vang = 1 ORDER BY p.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        TreNhieuNhat = JSON_QUERY((SELECT TOP 1 p.Id, p.HoTen, p.Anh, SoLan = p.DiTre, Phut = p.PhutTre FROM #P p WHERE p.InPV = 1 AND p.PhutTre > 0 ORDER BY p.PhutTre DESC, p.DiTre DESC
                                   FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        -- biến động trong kỳ: tăng / giảm / chuyển nhóm
        BienDong = JSON_QUERY(ISNULL((
            SELECT TOP 300 x.Loai, x.Id, x.Ma, x.HoTen, x.Anh, PhongBan = pb.TenGoi, x.Ngay, x.ChiTiet FROM (
                SELECT Loai = 'TANG', p.Id, p.Ma, p.HoTen, p.Anh, p.PhongBanId,
                       Ngay = CONVERT(VARCHAR(10), (SELECT MIN(d.TuNgay) FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = p.Id AND d.IsDeleted = 0 AND d.TuNgay BETWEEN @tu AND @den), 120),
                       ChiTiet = p.Nhom
                FROM #P p WHERE p.InPV = 1 AND p.Tang = 1
                UNION ALL
                SELECT 'GIAM', p.Id, p.Ma, p.HoTen, p.Anh, p.PhongBanId,
                       CONVERT(VARCHAR(10), (SELECT MAX(d.DenNgay) FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = p.Id AND d.IsDeleted = 0 AND d.DenNgay BETWEEN @tuT AND @den), 120),
                       (SELECT TOP 1 d.LyDoNghi FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = p.Id AND d.IsDeleted = 0 AND d.DenNgay IS NOT NULL ORDER BY d.DenNgay DESC)
                FROM #P p WHERE p.InPV = 1 AND p.Giam = 1
                UNION ALL
                SELECT 'CHUYEN', n.Id, n.Ma, n.HoTen, n.Anh, n.PhongBanId, CONVERT(VARCHAR(10), c.NgayChuyen, 120),
                       CONCAT(ISNULL(mc.Nhom, 'KHAC'), N' → ', ISNULL(mm.Nhom, 'KHAC'))
                FROM #CN c JOIN #N n ON n.Id = c.NhanSuId LEFT JOIN @map mc ON mc.Loai = c.LoaiCu LEFT JOIN @map mm ON mm.Loai = c.LoaiMoi
                WHERE n.InPV = 1
                UNION ALL   -- 11/12/2026: điều chuyển phòng ban trong kỳ (lịch sử phòng ban hồ sơ HR_NHANSU_LICHSU)
                SELECT 'DIEUCHUYEN', n.Id, n.Ma, n.HoTen, n.Anh, n.PhongBanId, CONVERT(VARCHAR(10), l.NgayHieuLuc, 120),
                       CONCAT(ISNULL(l.HienThiCu, N'?'), N' → ', ISNULL(l.HienThiMoi, N'?'))
                FROM dbo.HR_NHANSU_LICHSU l JOIN #N n ON n.Id = l.NhanSuId
                WHERE n.InPV = 1 AND l.Truong = 'PhongBanId' AND l.GiaTriCu IS NOT NULL AND ISNULL(l.GiaTriMoi, '') <> l.GiaTriCu
                  AND l.NgayHieuLuc BETWEEN @tu AND @den) x
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = x.PhongBanId
            ORDER BY x.Loai DESC, x.Ngay DESC, x.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        -- KPI 6 tháng (phạm vi theo phòng hiện tại của hồ sơ) + toàn công ty
        KpiXuHuong = JSON_QUERY(ISNULL((
            SELECT m.Nam, m.Thang,
                   Kpi = CAST((SELECT AVG(h.Diem) FROM dbo.HR_DIEMTHANG h JOIN #TK t ON t.TaiKhoanId = h.TaiKhoanId JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
                               WHERE h.Nam = m.Nam AND h.Thang = m.Thang AND h.Diem IS NOT NULL AND (@dv IS NULL OR n.DonViId = @dv) AND (@pb IS NULL OR n.PhongBanId = @pb)) AS DECIMAL(9, 2)),
                   KpiCty = CAST((SELECT AVG(h.Diem) FROM dbo.HR_DIEMTHANG h WHERE h.Nam = m.Nam AND h.Thang = m.Thang AND h.Diem IS NOT NULL) AS DECIMAL(9, 2))
            FROM (SELECT Nam = YEAR(DATEADD(MONTH, -v.i, @tu)), Thang = MONTH(DATEADD(MONTH, -v.i, @tu)), v.i FROM (VALUES (5), (4), (3), (2), (1), (0)) v(i)) m
            ORDER BY m.i DESC FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        -- giờ công theo tuần trong tháng (tuần 1 = ngày 1–7 …)
        GioTuan = JSON_QUERY(CASE WHEN @layDs = 1 THEN ISNULL((
            SELECT w.Tuan, Tu = CONVERT(VARCHAR(10), w.Tu, 120), Den = CONVERT(VARCHAR(10), w.Den, 120),
                   Gio = ISNULL((SELECT SUM(g.SoGio) FROM dbo.fn_DUAN_GioCong_ThongKe(w.Tu, w.Den) g JOIN #N n ON n.Id = g.NhanSuId WHERE n.InPV = 1), 0)
            FROM (SELECT Tuan = v.i + 1, Tu = DATEADD(DAY, v.i * 7, @tu), Den = CASE WHEN DATEADD(DAY, v.i * 7 + 6, @tu) > @den THEN @den ELSE DATEADD(DAY, v.i * 7 + 6, @tu) END
                  FROM (VALUES (0), (1), (2), (3), (4)) v(i) WHERE DATEADD(DAY, v.i * 7, @tu) <= @den) w
            ORDER BY w.Tuan FOR JSON PATH, INCLUDE_NULL_VALUES), '[]') END),
        -- vị trí việc làm (chức vụ) trong phạm vi
        ViTri = JSON_QUERY(CASE WHEN @layDs = 1 THEN ISNULL((
            SELECT ChucVu = ISNULL(p.ChucVu, N'(Chưa gán chức vụ)'), So = COUNT(*), NS01 = SUM(CASE WHEN p.Nhom = 'NS01' THEN 1 ELSE 0 END)
            FROM #P p WHERE p.InPV = 1 AND p.Lam = 1 GROUP BY ISNULL(p.ChucVu, N'(Chưa gán chức vụ)') ORDER BY COUNT(*) DESC FOR JSON PATH, INCLUDE_NULL_VALUES), '[]') END),
        -- danh sách nhân sự (khi chọn phòng / yêu cầu)
        DanhSach = JSON_QUERY(CASE WHEN @layDs = 1 THEN ISNULL((
            SELECT TOP 5000 p.Id, p.Ma, p.HoTen, p.Anh, p.Nhom, p.Loai, p.ChucVu, PhongBan = pb.TenGoi,
                   TrangThai = CASE WHEN p.Giam = 1 THEN 'NGHI' WHEN p.Tang = 1 THEN 'MOI' ELSE 'LAM' END,
                   p.Gio, p.GioTre, p.Kpi, p.XepLoai, p.ChiPhi, p.DiTre, p.PhutTre, p.DaoTao, TreHomNay = ISNULL(p.TreHomNay, 0), p.Vang,
                   GioOT = (SELECT SUM(o.GioOT) FROM dbo.fn_CC_OT_CongViec(@tu, @den) o JOIN dbo.TAIKHOAN t ON t.Id = o.TkId WHERE t.NhanSuId = p.Id)   -- 11/12: công tăng thêm = giờ OT khai trong công việc (cùng Sổ lương)
            FROM #P p LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = p.PhongBanId
            WHERE p.InPV = 1
            ORDER BY p.Giam, CASE p.Nhom WHEN 'NS01' THEN 1 WHEN 'NS02' THEN 2 WHEN 'NS03' THEN 3 WHEN 'NS04' THEN 4 ELSE 5 END, p.Gio DESC, p.HoTen
            FOR JSON PATH, INCLUDE_NULL_VALUES), '[]') END),
        -- danh mục cho bộ lọc
        DsDonVi = JSON_QUERY(ISNULL((SELECT Id, Ten = TenGoi FROM dbo.DM_DONVI WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ISNULL(IsDefault, 0) DESC, TenGoi FOR JSON PATH), '[]')),
        DsPhongBan = JSON_QUERY(ISNULL((SELECT Id, Ten = TenGoi, DonViId FROM dbo.DM_PHONGBAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY TenGoi FOR JSON PATH), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO
