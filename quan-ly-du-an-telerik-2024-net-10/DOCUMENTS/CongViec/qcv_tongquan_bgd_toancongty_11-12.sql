/* ============================================================================
   Ban Giám đốc xem tổng quan TOÀN CÔNG TY (11/12/2026 khuya, phiên Mô tả smartbee — chủ dự án «nếu Ban Giám đốc thì lấy cả công ty»)
   fn_QCV_LaBanGiamDoc: theo cấu hình «Ban Giám đốc» (Cấu hình chung, khoá BAN_GIAMDOC, chỉ CEO lưu); chưa cấu hình → phòng ban tên «Ban Giám đốc».
   sp_HT_CauHinhChung_Doc/Luu: thêm khoá BAN_GIAMDOC (danh sách tài khoản + cờ LaBanGiamDoc hiện tại; chỉ CEO lưu, mỗi lần lưu ghi nhật ký HT_CAUHINH_CHUNG_LS).
   4 thủ tục tổng quan (DonVi, CongTy, QLDA, DuAn) coi như @iToanCongTy = 1 — cùng cách ceo tự bật; chỉ đọc, không tạo quyền mới.
   PROD 11/12: ceo, admin, hienltt. Sinh từ định nghĩa đang chạy (DEV = PROD). Phục hồi: _saoluu_qcv_tongquan_4sp_truoc_bgd_11-12.sql
   ============================================================================ */
CREATE OR ALTER FUNCTION dbo.fn_QCV_LaBanGiamDoc (@iUserName varchar(256)) RETURNS bit AS
-- Ban Giám đốc = nhóm lãnh đạo cao nhất, cấu hình ở Cấu hình hệ thống › Cấu hình chung › «Ban Giám đốc» (khoá HT_CAUHINH_CHUNG 'BAN_GIAMDOC',
--   {"TaiKhoan":[Id…]} — CHỈ CEO lưu). Chưa cấu hình → mặc định: người thuộc phòng ban tên «Ban Giám đốc» (theo hồ sơ NS, thiếu theo tài khoản).
BEGIN
    DECLARE @cfg nvarchar(max) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'BAN_GIAMDOC' AND ISJSON(GiaTri) = 1);
    IF JSON_QUERY(@cfg, '$.TaiKhoan') IS NOT NULL
        RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN OPENJSON(@cfg, '$.TaiKhoan') j ON TRY_CAST(j.value AS uniqueidentifier) = a.Id
            WHERE a.UserName = @iUserName AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1) THEN 1 ELSE 0 END;
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
        JOIN dbo.DM_PHONGBAN p ON p.Id = ISNULL(t.PhongBanId, a.PhongBanId)
        WHERE a.UserName = @iUserName AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
          AND LTRIM(RTRIM(p.TenGoi)) COLLATE Latin1_General_CI_AI = N'Ban Giam Doc') THEN 1 ELSE 0 END;
END
GO

/* ============================================================================
   Tổng quan «Việc đơn vị» theo vai (11/12/2026) — «Mô tả smartbee» 1.1 (leader / QLDA / trưởng phòng / BGĐ: tab thứ hai cạnh «Của tôi»)
   Tab «Việc đơn vị» màn Dashboard công việc (/DashBoardCongViec). CHỈ ĐỌC; người = token (@iUserName). Không tạo quyền mới.
   Phạm vi người này được xem (tự suy, không chọn tay ngoài các phạm vi được phép):
     CONGTY — @iToanCongTy = 1 (BE: CEO / toàn quyền Quản lý dự án = HasFullProjectControl) → mọi việc; kèm tiến độ mọi dự án (vai QLDA / BGĐ)
     PHONG  — có nhân viên quản lý trực tiếp (TAIKHOAN.NguoiQuanLyId = tôi, cùng nguồn công thức điểm trưởng phòng) → việc của họ + của tôi
     DUAN   — dự án tôi chủ trì (NguoiChuTriId) hoặc quản lý chấm công còn hiệu lực (CL_CHAMNHANH_QUANLY) → việc thuộc các dự án đó
              (@iMa = một dự án trong số đó; NULL = gộp mọi dự án của tôi)
   Cùng quy ước tab «Của tôi» (sp_QCV_TongQuan_CaNhan): việc trong tháng = còn mở và bắt đầu trước cuối tháng, hoặc hoàn thành trong tháng;
   giờ = DUAN_QUANLYCONGVIEC_CHITIET trong tháng (trừ giờ bị trả lại); tăng thêm = giờ OT đã khai (IsOT = 1); giờ chuẩn = ngày T2–T6 × 8 / người.
   Kết quả: 0 phạm vi được phép · 1 thẻ số · 2 theo người · 3 theo dự án
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 DEV = PROD 3239AD1D)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TongQuan_DonVi;
   Bản 5 (11/12 khuya, chủ dự án «kiểm tra lại dashboardcongviec: cách tính số liệu không đúng công thức kpi và file mô tả» → «Theo file mô tả»):
     giờ chỉ tính VIỆC CẤP LÁ (việc chính có việc con không tính giờ — file mô tả mục 3, như sp_DIEMTHANG_Tinh $.laOnly);
     ngày làm việc / giờ chuẩn theo lịch công ty dbo.fn_CC_CongTy_LichNgay (bỏ Thứ 7, CN, ngày lễ). Điểm / giờ KPI: FE gọi DtApi cua-toi (bộ tính KPI).
     Bản 5: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   Bản 6 (11/12 tối, «dashboardcongviec — kiểm tra lại … theo mô tả»): giờ THEO NGƯỜI = giờ tự làm + phần giờ duyệt chia đều (đặc tả mục 4, dbo.fn_QCV_GioDuyetChiaNgay
     = cùng nguồn + trần ngày bộ tính KPI sp_DIEMTHANG_Tinh); tổng giờ thực hiện luỹ kế của nhóm vẫn là giờ làm thật. Tệp DOCUMENTS/CongViec/dashboard_giocong_duyetchia_11-12.sql
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_DonVi
    @iUserName varchar(256), @iThang date = NULL, @iPhamVi varchar(10) = NULL, @iMa uniqueidentifier = NULL, @iToanCongTy bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @dau date = DATEFROMPARTS(YEAR(ISNULL(@iThang, GETDATE())), MONTH(ISNULL(@iThang, GETDATE())), 1);
    DECLARE @cuoi date = EOMONTH(@dau), @nay date = CAST(GETDATE() AS date);
    DECLARE @me uniqueidentifier, @nsMe uniqueidentifier;
    SELECT TOP 1 @me = Id, @nsMe = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 50431, N'Không tìm thấy tài khoản.', 1;
    IF dbo.fn_HT_LaCeo(@iUserName) = 1 SET @iToanCongTy = 1; IF dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 SET @iToanCongTy = 1;   -- 11/12 khuya: Ban Giám đốc = toàn công ty
    DECLARE @ngayLam int = (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @dau, @cuoi) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @dau) d FROM sys.all_objects) n
                            WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(n.d) lch WHERE lch.HeSo = 0));

    /* dự án của tôi (chủ trì ∪ quản lý chấm công còn hiệu lực), chưa xoá */
    SELECT DISTINCT d.Id DuAnId, d.MaDuAn, d.TenDuAn INTO #daToi
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND (d.NguoiChuTriId = @me
           OR (@nsMe IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = d.Id AND q.NhanSuId = @nsMe AND q.TrangThai = 1
                                             AND ISNULL(CAST(q.HieuLucTu AS date), '19000101') <= @cuoi AND ISNULL(CAST(q.HetHan AS date), '99991231') >= @dau)));
    /* nhân viên tôi quản lý trực tiếp */
    SELECT a.Id, a.UserName INTO #nv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @me AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1;

    /* 0. phạm vi được phép (thứ tự mặc định: công ty → nhân viên tôi quản lý → dự án) */
    SELECT PhamVi, Ma, Ten, SoLuong INTO #pv FROM (
        SELECT 'CONGTY' PhamVi, CAST(NULL AS varchar(36)) Ma, N'Toàn công ty' Ten, NULL SoLuong, 1 TT WHERE @iToanCongTy = 1
        UNION ALL SELECT 'PHONG', NULL, N'Nhân viên tôi quản lý', (SELECT COUNT(*) FROM #nv), 2 WHERE EXISTS (SELECT 1 FROM #nv)
        UNION ALL SELECT 'DUAN', NULL, N'Mọi dự án của tôi', (SELECT COUNT(*) FROM #daToi), 3 WHERE EXISTS (SELECT 1 FROM #daToi)
        UNION ALL SELECT 'DUAN', CAST(DuAnId AS varchar(36)), ISNULL(MaDuAn + N' — ', N'') + ISNULL(TenDuAn, N''), NULL, 4 FROM #daToi) x;
    SELECT PhamVi, Ma, Ten, SoLuong FROM #pv ORDER BY CASE PhamVi WHEN 'CONGTY' THEN 1 WHEN 'PHONG' THEN 2 ELSE 3 END, CASE WHEN Ma IS NULL THEN 0 ELSE 1 END, Ten;
    IF NOT EXISTS (SELECT 1 FROM #pv) RETURN;

    SET @iPhamVi = UPPER(NULLIF(@iPhamVi, ''));
    IF @iPhamVi IS NULL OR NOT EXISTS (SELECT 1 FROM #pv WHERE PhamVi = @iPhamVi)
        SELECT TOP 1 @iPhamVi = PhamVi, @iMa = NULL FROM #pv ORDER BY CASE PhamVi WHEN 'CONGTY' THEN 1 WHEN 'PHONG' THEN 2 ELSE 3 END;
    IF @iPhamVi <> 'DUAN' OR NOT EXISTS (SELECT 1 FROM #daToi WHERE DuAnId = @iMa) SET @iMa = CASE WHEN @iPhamVi = 'DUAN' AND EXISTS (SELECT 1 FROM #daToi WHERE DuAnId = @iMa) THEN @iMa END;

    /* việc trong phạm vi */
    SELECT c.Id, c.DuAnId, c.TrangThaiId, c.DuKienDenNgay, c.NgayHoanThanh, c.GioCongDuKien, Nguoi = ISNULL(c.NguoiThucHienId, c.AssignTo),
           k.KhoiLuongKH * k.GioMoiDonVi GioChuanKL
    INTO #v
    FROM dbo.DUAN_QUANLYCONGVIEC c
    LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = c.Id
    WHERE ISNULL(c.IsDeleted, 0) = 0
      AND ((ISNULL(c.TrangThaiId, 0) <> 6 AND ISNULL(CAST(c.DuKienTuNgay AS date), @dau) <= @cuoi)
        OR (c.TrangThaiId = 6 AND CAST(c.NgayHoanThanh AS date) BETWEEN @dau AND @cuoi))
      AND (@iPhamVi = 'CONGTY'
           OR (@iPhamVi = 'PHONG' AND (ISNULL(c.NguoiThucHienId, c.AssignTo) = @me OR EXISTS (SELECT 1 FROM #nv n WHERE n.Id = ISNULL(c.NguoiThucHienId, c.AssignTo))))
           OR (@iPhamVi = 'DUAN' AND EXISTS (SELECT 1 FROM #daToi d WHERE d.DuAnId = c.DuAnId AND (@iMa IS NULL OR d.DuAnId = @iMa))));

    /* giờ trong tháng thuộc phạm vi */
    SELECT ct.CongViecId, ct.SoGioCong, ct.IsOT, ct.DuyetGio, ct.NguoiTao
    INTO #g
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0)
      AND CAST(ct.NgayHoanThanh AS date) BETWEEN @dau AND @cuoi
      AND (@iPhamVi = 'CONGTY'
           OR (@iPhamVi = 'PHONG' AND (ct.NguoiTao = @iUserName OR EXISTS (SELECT 1 FROM #nv n WHERE n.UserName = ct.NguoiTao)))
           OR (@iPhamVi = 'DUAN' AND EXISTS (SELECT 1 FROM #v v WHERE v.Id = ct.CongViecId)));

    /* người trong phạm vi = có việc hoặc có giờ (PHONG: cả người chưa có gì) */
    SELECT DISTINCT a.Id, a.UserName, a.Ten, a.PhongBanId INTO #ng
    FROM dbo.TAIKHOAN a
    WHERE ISNULL(a.IsDeleted, 0) = 0
      AND (EXISTS (SELECT 1 FROM #v v WHERE v.Nguoi = a.Id) OR EXISTS (SELECT 1 FROM #g g WHERE g.NguoiTao = a.UserName)
           OR (@iPhamVi = 'PHONG' AND (a.Id = @me OR EXISTS (SELECT 1 FROM #nv n WHERE n.Id = a.Id))));

    /* 1. thẻ số */
    SELECT @iPhamVi PhamVi, CAST(@iMa AS varchar(36)) Ma, @dau Thang,
           (SELECT COUNT(*) FROM #ng) SoNguoi,
           COUNT(v.Id) Tong,
           SUM(CASE WHEN v.TrangThaiId = 6 THEN 1 ELSE 0 END) HoanThanh,
           SUM(CASE WHEN v.TrangThaiId = 6 AND (v.DuKienDenNgay IS NULL OR CAST(v.NgayHoanThanh AS date) <= CAST(v.DuKienDenNgay AS date)) THEN 1 ELSE 0 END) DungHan,
           SUM(CASE WHEN v.TrangThaiId IN (1, 2, 3, 5) THEN 1 ELSE 0 END) DangLam,
           SUM(CASE WHEN v.TrangThaiId = 4 THEN 1 ELSE 0 END) ChoXacNhan,
           SUM(CASE WHEN ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay THEN 1 ELSE 0 END) QuaHan,
           @ngayLam * 8 GioChuanNguoi,
           ISNULL((SELECT SUM(SoGioCong) FROM #g), 0) GioDaGhi,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE DuyetGio = 1), 0) GioDaDuyet,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE IsOT = 1), 0) GioTangThem,
           CAST(SUM(ISNULL(v.GioChuanKL, 0)) AS decimal(12,2)) GioChuanKhoiLuong
    FROM (SELECT 1 x) z LEFT JOIN #v v ON 1 = 1;

    /* 2. theo người */
    SELECT CAST(n.Id AS varchar(36)) TaiKhoanId, n.UserName, ISNULL(NULLIF(n.Ten, N''), n.UserName) Ten, pb.TenGoi PhongBan,
           (SELECT COUNT(*) FROM #v v WHERE v.Nguoi = n.Id) SoViec,
           (SELECT COUNT(*) FROM #v v WHERE v.Nguoi = n.Id AND v.TrangThaiId = 6) HoanThanh,
           (SELECT COUNT(*) FROM #v v WHERE v.Nguoi = n.Id AND v.TrangThaiId = 4) ChoXacNhan,
           (SELECT COUNT(*) FROM #v v WHERE v.Nguoi = n.Id AND ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay) QuaHan,
           ISNULL((SELECT SUM(g.SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName), 0) GioDaGhi,
           ISNULL((SELECT SUM(g.SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.DuyetGio = 1), 0) GioDaDuyet,
           CAST(ISNULL((SELECT SUM(d.Gio) FROM dbo.fn_QCV_GioDuyetChiaNgay(@dau, @cuoi) d WHERE d.TaiKhoanId = n.Id), 0) AS decimal(9,2)) GioDuyetChia,   -- bản 6 (đặc tả mục 4)
           ISNULL((SELECT SUM(g.SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 1), 0) GioTangThem,
           @ngayLam * 8 GioChuan
    FROM #ng n LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
    ORDER BY (SELECT COUNT(*) FROM #v v WHERE v.Nguoi = n.Id AND ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay) DESC, Ten;

    /* 3. theo dự án (tiến độ dự án = DUAN_QUANLYDUAN.TienDo) */
    SELECT CAST(v.DuAnId AS varchar(36)) DuAnId, ISNULL(d.TenDuAn, N'Không thuộc dự án') TenDuAn, d.MaDuAn, d.TienDo, d.NgayBanGiao,
           COUNT(*) SoViec, SUM(CASE WHEN v.TrangThaiId = 6 THEN 1 ELSE 0 END) HoanThanh,
           SUM(CASE WHEN ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay THEN 1 ELSE 0 END) QuaHan,
           CAST(SUM(ISNULL(v.GioChuanKL, v.GioCongDuKien)) AS decimal(12,2)) GioKH,
           CAST(ISNULL((SELECT SUM(g.SoGioCong) FROM #g g JOIN #v v2 ON v2.Id = g.CongViecId
                        WHERE ISNULL(v2.DuAnId, '00000000-0000-0000-0000-000000000000') = ISNULL(v.DuAnId, '00000000-0000-0000-0000-000000000000')), 0) AS decimal(12,2)) GioDaGhi
    FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId
    GROUP BY v.DuAnId, d.TenDuAn, d.MaDuAn, d.TienDo, d.NgayBanGiao
    ORDER BY SUM(CASE WHEN ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay THEN 1 ELSE 0 END) DESC, COUNT(*) DESC;
END

GO

/* ============================================================================
   Tổng quan Việc toàn công ty — hình mẫu 1.1.5 «Tổng quan – Toàn công ty (Ban Giám đốc)» (Mô tả smartbee, 11/12/2026)
   Chủ dự án 11/12: «thiết kế phải theo cấu trúc như link gửi» + «các thành phần của các màn hình phải đầy đủ như thiết kế».
   CHỈ ĐỌC; chỉ người toàn quyền dự án (@iToanCongTy = 1, BE truyền QuanLyDuAnController.HasFullProjectControl). Không tạo quyền mới.
   Phần dự án (tiến độ các dự án, vấn đề cần chỉ đạo, báo cáo Leader) dùng lại sp_QCV_TongQuan_QLDA; thủ tục này trả phần còn lại:
     1 đầu trang: SoNhanSu, SoPhongBan, TongViec, HoanThanh, QuaHan, GioKH, GioDat, GioTang, GioThieu, NgayLamKy
     2 hiệu quả theo phòng ban: PhongBanId, PhongBan, NS, GioKH, GioDat, GioThieu, GioTang (người không phòng ban → «Chưa gán phòng ban»)
     3 lợi nhuận & quỹ thưởng: ThucThu, ChiPhi, LoiNhuan (luỹ kế các dự án), QuyThuong (phương án chi thưởng mới nhất mỗi dự án), DaChia
     4 phân bổ quỹ thưởng theo phòng ban: PhongBan, SoTien (DUAN_CHITHUONG_NGUOI.SoTien theo phòng ban người nhận)
   Nhân sự = tài khoản còn hoạt động (IsActived ≠ 0, chưa xoá); giờ = DUAN_QUANLYCONGVIEC_CHITIET (không tính giờ bị từ chối);
   việc trong kỳ = còn mở bắt đầu trước cuối kỳ hoặc hoàn thành trong kỳ (như sp_QCV_TongQuan_Phong).
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 khớp DEV)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TongQuan_CongTy;
   Bản 5 (11/12 khuya, chủ dự án «kiểm tra lại dashboardcongviec: cách tính số liệu không đúng công thức kpi và file mô tả» → «Theo file mô tả»):
     giờ chỉ tính VIỆC CẤP LÁ (việc chính có việc con không tính giờ — file mô tả mục 3, như sp_DIEMTHANG_Tinh $.laOnly);
     ngày làm việc / giờ chuẩn theo lịch công ty dbo.fn_CC_CongTy_LichNgay (bỏ Thứ 7, CN, ngày lễ). Điểm / giờ KPI: FE gọi DtApi cua-toi (bộ tính KPI).
     Bản 5: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   Bản 6 (11/12 tối, «dashboardcongviec — kiểm tra lại … theo mô tả»): giờ THEO NGƯỜI = giờ tự làm + phần giờ duyệt chia đều (đặc tả mục 4, dbo.fn_QCV_GioDuyetChiaNgay
     = cùng nguồn + trần ngày bộ tính KPI sp_DIEMTHANG_Tinh); tổng giờ thực hiện luỹ kế của nhóm vẫn là giờ làm thật. Tệp DOCUMENTS/CongViec/dashboard_giocong_duyetchia_11-12.sql
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_CongTy
    @iUserName varchar(256), @iTuNgay date = NULL, @iDenNgay date = NULL, @iToanCongTy bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    IF dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 SET @iToanCongTy = 1;   -- 11/12 khuya: Ban Giám đốc = toàn công ty
    IF ISNULL(@iToanCongTy, 0) = 0 THROW 50491, N'Chỉ Ban Giám đốc / người toàn quyền dự án xem được tổng quan toàn công ty.', 1;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)), @den date = ISNULL(@iDenNgay, @nay);
    IF @den < @tu THROW 50492, N'Khoảng ngày không hợp lệ.', 1;
    IF DATEDIFF(DAY, @tu, @den) > 400 THROW 50493, N'Khoảng ngày tối đa 400 ngày.', 1;

    DECLARE @ngayLam int = (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) Ngay
                                                  FROM sys.all_objects a CROSS JOIN sys.all_objects b) z WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(z.Ngay) lch WHERE lch.HeSo = 0));

    SELECT a.Id, a.UserName, a.PhongBanId INTO #ns FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1;
    SELECT ct.NguoiTao, SUM(CASE WHEN ISNULL(ct.IsOT, 0) = 0 THEN ct.SoGioCong ELSE 0 END) GioDat, SUM(CASE WHEN ISNULL(ct.IsOT, 0) = 1 THEN ct.SoGioCong ELSE 0 END) GioTang INTO #g
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0) AND CAST(ct.NgayHoanThanh AS date) BETWEEN @tu AND @den
    GROUP BY ct.NguoiTao;
    SELECT n.Id, n.PhongBanId, @ngayLam * 8 GioKH, ISNULL(g.GioDat, 0) + ISNULL(d.Gio, 0) GioDat, ISNULL(g.GioTang, 0) GioTang INTO #hs   -- bản 6: + giờ duyệt chia
    FROM #ns n LEFT JOIN #g g ON g.NguoiTao = n.UserName
    LEFT JOIN (SELECT TaiKhoanId, SUM(Gio) Gio FROM dbo.fn_QCV_GioDuyetChiaNgay(@tu, @den) GROUP BY TaiKhoanId) d ON d.TaiKhoanId = n.Id;

    SELECT c.TrangThaiId, c.DuKienDenNgay INTO #v FROM dbo.DUAN_QUANLYCONGVIEC c
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(CAST(c.DuKienTuNgay AS date), @tu) <= @den
      AND (ISNULL(c.TrangThaiId, 0) <> 6 OR CAST(c.NgayHoanThanh AS date) BETWEEN @tu AND @den);

    /* 1. đầu trang */
    SELECT (SELECT COUNT(*) FROM #hs) SoNhanSu, (SELECT COUNT(DISTINCT PhongBanId) FROM #hs WHERE PhongBanId IS NOT NULL) SoPhongBan,
           (SELECT COUNT(*) FROM #v) TongViec, (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 6) HoanThanh,
           (SELECT COUNT(*) FROM #v WHERE ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) < @nay) QuaHan,
           (SELECT SUM(GioKH) FROM #hs) GioKH, (SELECT SUM(GioDat) FROM #hs) GioDat, (SELECT SUM(GioTang) FROM #hs) GioTang,
           (SELECT SUM(CASE WHEN GioKH > GioDat THEN GioKH - GioDat ELSE 0 END) FROM #hs) GioThieu, @ngayLam NgayLamKy, @tu TuNgay, @den DenNgay;

    /* 2. hiệu quả theo phòng ban */
    SELECT CAST(h.PhongBanId AS varchar(36)) PhongBanId, ISNULL(p.TenGoi, N'Chưa gán phòng ban') PhongBan, COUNT(*) NS, SUM(h.GioKH) GioKH, SUM(h.GioDat) GioDat,
           SUM(CASE WHEN h.GioKH > h.GioDat THEN h.GioKH - h.GioDat ELSE 0 END) GioThieu, SUM(h.GioTang) GioTang
    FROM #hs h LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = h.PhongBanId
    GROUP BY h.PhongBanId, p.TenGoi
    ORDER BY CASE WHEN h.PhongBanId IS NULL THEN 1 ELSE 0 END, SUM(h.GioDat + h.GioTang) * 1.0 / NULLIF(SUM(h.GioKH), 0) DESC;

    /* 3. lợi nhuận & quỹ thưởng (luỹ kế các dự án chưa xoá) */
    SELECT d.Id INTO #da FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0;
    SELECT x.Id, COALESCE(NULLIF(x.QuyA, 0), dbo.fn_DUAN_ThucThu(x.DuAnId) * x.TyLeA / 100.0) Quy INTO #ct
    FROM #da d CROSS APPLY (SELECT TOP 1 c.* FROM dbo.DUAN_CHITHUONG c WHERE c.DuAnId = d.Id AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.NgayTao DESC) x;
    DECLARE @thu decimal(18,0) = (SELECT SUM(dbo.fn_DUAN_ThucThu(Id)) FROM #da),
            @chi decimal(18,0) = (SELECT SUM(f.SoTien) FROM dbo.fn_DUAN_ChiPhiThucTe('20000101', @den) f JOIN #da d ON d.Id = f.DuAnId WHERE ISNULL(f.TinhVao, 1) = 1 AND ISNULL(f.NghiTrung, 0) = 0);
    SELECT @thu ThucThu, @chi ChiPhi, ISNULL(@thu, 0) - ISNULL(@chi, 0) LoiNhuan, (SELECT SUM(Quy) FROM #ct) QuyThuong,
           (SELECT SUM(ISNULL(n.SoTien, 0)) FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #ct c ON c.Id = n.ChiThuongId WHERE ISNULL(n.IsDeleted, 0) = 0) DaChia;

    /* 4. phân bổ quỹ thưởng theo phòng ban người nhận */
    SELECT ISNULL(p.TenGoi, N'Chưa gán phòng ban') PhongBan, SUM(ISNULL(n.SoTien, 0)) SoTien
    FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #ct c ON c.Id = n.ChiThuongId LEFT JOIN dbo.TAIKHOAN a ON a.Id = n.TaiKhoanId LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = a.PhongBanId
    WHERE ISNULL(n.IsDeleted, 0) = 0
    GROUP BY p.TenGoi HAVING SUM(ISNULL(n.SoTien, 0)) > 0 ORDER BY SUM(ISNULL(n.SoTien, 0)) DESC;
END

GO
/* ============================================================================
   Tổng quan việc các dự án — hình mẫu 1.1.3 «Tổng quan – Quản lý dự án (QLDA)» (Mô tả smartbee, 11/12/2026)
   Chủ dự án 11/12: «thiết kế phải theo cấu trúc như link gửi» + «các thành phần của các màn hình phải đầy đủ như thiết kế».
   Dashboard công việc › tab «Việc đơn vị» khi chọn phạm vi «Toàn công ty» / nhiều dự án. CHỈ ĐỌC; người = token. Không tạo quyền mới.
   Phạm vi dự án: @iToanCongTy = 1 (BE: CEO / toàn quyền Quản lý dự án; ceo tự bật) → mọi dự án đang triển khai;
                  ngược lại dự án tôi chủ trì ∪ quản lý chấm công còn hiệu lực.
   Đang triển khai = không xoá, không kết thúc (cùng quy ước combobox CHUAKETTHUC: TrangThaiDuAnId = 6, hoặc chưa có trạng thái mà IsActived = 0 là kết thúc).
   Nguồn (dùng lại):
     - % kế hoạch tới hôm nay + % thực hiện theo hạng mục: fn_QCV_ChotKy_Tinh (cùng tab Chốt định kỳ / màn Leader)
     - Leader báo cáo %: báo cáo tiến độ đã gửi mới nhất DUAN_BAOCAO_TIENDO (TrangThai = 1); QLDA xác nhận % = báo cáo mới nhất đã xem (NgayXem)
     - giờ: DUAN_QUANLYCONGVIEC_CHITIET (việc của dự án, trừ giờ bị trả lại; OT = tăng thêm) + chấm công dự án CHAMCONGNHANSUCHINHLY_CONGVIEC
     - nhân sự (không trùng lặp): phân công (tài khoản → hồ sơ) ∪ NHANSUCHINHLY; công chuẩn = người × ngày T2–T6 trong kỳ × 8
     - vấn đề cần chỉ đạo: vướng mắc chưa trả lời (DUAN_CONGVIEC_BAOCAO VUONGMAC) + khó khăn trong báo cáo tiến độ chưa xem
   Kết quả: 1 đầu trang + thẻ số · 2 danh sách dự án · 3 vấn đề cần chỉ đạo · 4 lựa chọn lọc (loại dự án) · 5 lựa chọn lọc (Leader) · 6 Leader chưa gửi báo cáo hôm nay
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 khớp DEV)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TongQuan_QLDA;
   Bản 5 (11/12 khuya, chủ dự án «kiểm tra lại dashboardcongviec: cách tính số liệu không đúng công thức kpi và file mô tả» → «Theo file mô tả»):
     giờ chỉ tính VIỆC CẤP LÁ (việc chính có việc con không tính giờ — file mô tả mục 3, như sp_DIEMTHANG_Tinh $.laOnly);
     ngày làm việc / giờ chuẩn theo lịch công ty dbo.fn_CC_CongTy_LichNgay (bỏ Thứ 7, CN, ngày lễ). Điểm / giờ KPI: FE gọi DtApi cua-toi (bộ tính KPI).
     Bản 5: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_QLDA
    @iUserName varchar(256), @iTuNgay date = NULL, @iDenNgay date = NULL, @iToanCongTy bit = 0,
    @iLoaiDuAnId uniqueidentifier = NULL, @iDuAnId uniqueidentifier = NULL, @iLeaderId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)), @den date = ISNULL(@iDenNgay, @nay);
    IF @den < @tu THROW 50471, N'Khoảng ngày không hợp lệ.', 1;
    IF DATEDIFF(DAY, @tu, @den) > 400 THROW 50472, N'Khoảng ngày tối đa 400 ngày.', 1;
    DECLARE @me uniqueidentifier, @nsMe uniqueidentifier, @ten nvarchar(256), @pbMe uniqueidentifier, @cvTk uniqueidentifier, @anh nvarchar(500);
    SELECT TOP 1 @me = Id, @nsMe = NhanSuId, @ten = Ten, @pbMe = PhongBanId, @cvTk = ChucVuID, @anh = NULLIF(AnhDaiDien, N'')
    FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 50473, N'Không tìm thấy tài khoản.', 1;
    IF dbo.fn_HT_LaCeo(@iUserName) = 1 SET @iToanCongTy = 1; IF dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 SET @iToanCongTy = 1;   -- 11/12 khuya: Ban Giám đốc = toàn công ty
    DECLARE @ngayLam int = (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) x
                            FROM sys.all_objects a CROSS JOIN sys.all_objects b) z WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(z.x) lch WHERE lch.HeSo = 0));

    /* phạm vi (trước lọc) */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.LoaiDuAnId, d.NguoiChuTriId, d.TienDo TienDoNhap,
           CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc
    INTO #pv FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND NOT (ISNULL(d.TrangThaiDuAnId, 0) = 6 OR ((d.TrangThaiDuAnId IS NULL OR d.TrangThaiDuAnId < 1 OR d.TrangThaiDuAnId > 7) AND ISNULL(d.IsActived, 0) = 0))
      AND (@iToanCongTy = 1 OR d.NguoiChuTriId = @me
           OR (@nsMe IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = d.Id AND q.NhanSuId = @nsMe AND q.TrangThai = 1
                   AND ISNULL(CAST(q.HieuLucTu AS date), '19000101') <= @den AND ISNULL(CAST(q.HetHan AS date), '99991231') >= @tu)));
    /* lọc */
    SELECT * INTO #da FROM #pv p
    WHERE (@iLoaiDuAnId IS NULL OR p.LoaiDuAnId = @iLoaiDuAnId) AND (@iDuAnId IS NULL OR p.Id = @iDuAnId) AND (@iLeaderId IS NULL OR p.NguoiChuTriId = @iLeaderId);

    /* việc + giờ */
    SELECT c.Id, c.DuAnId, c.TrangThaiId, c.DuKienDenNgay INTO #v FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #da d ON d.Id = c.DuAnId WHERE ISNULL(c.IsDeleted, 0) = 0;
    SELECT v.DuAnId, ct.NguoiTao, ct.SoGioCong, ISNULL(ct.IsOT, 0) IsOT, ct.NgayTao INTO #g
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN #v v ON v.Id = ct.CongViecId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0) AND CAST(ct.NgayHoanThanh AS date) BETWEEN @tu AND @den;
    SELECT c.DuAnId, c.NhanSuId, SUM(ISNULL(x.TGian, 0)) Gio, SUM(ISNULL(x.OT_TGian, 0)) GioOT, MAX(c.NgayTao) NgayTao INTO #gc
    FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN #da d ON d.Id = c.DuAnId JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC x ON x.ChamCongId = c.Id AND ISNULL(x.IsDeleted, 0) = 0
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS date) BETWEEN @tu AND @den
    GROUP BY c.DuAnId, c.NhanSuId;

    /* nhân sự không trùng lặp: khoá = hồ sơ nhân sự (tài khoản chưa gắn hồ sơ → khoá theo tài khoản) */
    SELECT DISTINCT d.Id DuAnId, COALESCE(a.NhanSuId, a.Id) K INTO #ns
    FROM #da d JOIN dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p ON p.DuAnId = d.Id AND ISNULL(p.IsDeleted, 0) = 0 JOIN dbo.TAIKHOAN a ON a.Id = p.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
    UNION SELECT d.Id, n.NhanSuId FROM #da d JOIN dbo.NHANSUCHINHLY n ON n.DuAnId = d.Id AND ISNULL(n.IsDeleted, 0) = 0 WHERE n.NhanSuId IS NOT NULL;

    /* báo cáo tiến độ Leader */
    SELECT d.Id DuAnId, bc.TienDo TdLeader, bc.NgayTao NgayBaoCao, xn.TienDo TdXacNhan
    INTO #bc FROM #da d
    OUTER APPLY (SELECT TOP 1 b.TienDo, b.NgayTao FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND b.TienDo IS NOT NULL ORDER BY b.NgayTao DESC) bc
    OUTER APPLY (SELECT TOP 1 b.TienDo FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND b.NgayXem IS NOT NULL AND b.TienDo IS NOT NULL ORDER BY b.NgayTao DESC) xn;

    /* % kế hoạch / thực hiện theo hạng mục (luỹ kế tới @den) */
    SELECT d.Id DuAnId,
           CAST(AVG(CASE WHEN h.KhoiLuongKH > 0 THEN CASE WHEN h.ChiTieuLuyKe >= h.KhoiLuongKH THEN 100.0 ELSE h.ChiTieuLuyKe * 100.0 / h.KhoiLuongKH END END) AS decimal(9,2)) TdKH,
           CAST(AVG(CASE WHEN h.KhoiLuongKH > 0 THEN CASE WHEN h.LuyKe >= h.KhoiLuongKH THEN 100.0 ELSE h.LuyKe * 100.0 / h.KhoiLuongKH END END) AS decimal(9,2)) TdThuc
    INTO #td FROM #da d CROSS APPLY dbo.fn_QCV_ChotKy_Tinh(d.Id, @tu, @den) h GROUP BY d.Id;

    /* danh sách dự án */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.LoaiDuAnId, ld.TenGoi LoaiDuAn, d.NguoiChuTriId LeaderId, ISNULL(NULLIF(lt.Ten, N''), lt.UserName) Leader, REPLACE(NULLIF(lt.AnhDaiDien, N''), '\', '/') LeaderAnh,
           d.BatDau, d.KetThuc, td.TdKH, td.TdThuc, bc.TdLeader, bc.TdXacNhan, d.TienDoNhap,
           (SELECT COUNT(*) FROM #v v WHERE v.DuAnId = d.Id) TongViec, (SELECT COUNT(*) FROM #v v WHERE v.DuAnId = d.Id AND v.TrangThaiId = 6) HoanThanh,
           (SELECT COUNT(*) FROM #v v WHERE v.DuAnId = d.Id AND ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay) QuaHan,
           (SELECT COUNT(*) FROM #ns n WHERE n.DuAnId = d.Id) NhanSu,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.DuAnId = d.Id), 0) + ISNULL((SELECT SUM(Gio + GioOT) FROM #gc g WHERE g.DuAnId = d.Id), 0) Gio,
           (SELECT MAX(x) FROM (VALUES (bc.NgayBaoCao), ((SELECT MAX(NgayTao) FROM #g g WHERE g.DuAnId = d.Id)), ((SELECT MAX(NgayTao) FROM #gc g WHERE g.DuAnId = d.Id))) t(x)) CapNhat
    INTO #ds FROM #da d LEFT JOIN #td td ON td.DuAnId = d.Id LEFT JOIN #bc bc ON bc.DuAnId = d.Id
    LEFT JOIN dbo.TAIKHOAN lt ON lt.Id = d.NguoiChuTriId LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = d.LoaiDuAnId;

    /* vấn đề cần chỉ đạo */
    SELECT TOP 50 * INTO #vd FROM (
        SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn, b.NoiDung, b.NgayTao, CAST(b.CongViecId AS varchar(36)) CongViecId, 'VUONGMAC' Nguon
        FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN #v v ON v.Id = b.CongViecId JOIN #da d ON d.Id = v.DuAnId
        WHERE b.Loai = 'VUONGMAC' AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.Nhap, 0) = 0 AND NULLIF(LTRIM(ISNULL(b.TraLoi, N'')), N'') IS NULL
        UNION ALL
        SELECT d.Id, d.MaDuAn, d.TenDuAn, b.KhoKhan, b.NgayTao, NULL, 'BAOCAO'
        FROM dbo.DUAN_BAOCAO_TIENDO b JOIN #da d ON d.Id = b.DuAnId
        WHERE ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND b.NgayXem IS NULL AND NULLIF(LTRIM(ISNULL(b.KhoKhan, N'')), N'') IS NOT NULL) x
    ORDER BY NgayTao;

    DECLARE @nsKhac int = (SELECT COUNT(DISTINCT K) FROM #ns);
    /* Leader cần báo cáo = chủ trì các dự án trong lọc; đã gửi hôm nay = có báo cáo tiến độ đã gửi tạo hôm nay */
    SELECT DISTINCT d.NguoiChuTriId LeaderId INTO #ld FROM #da d WHERE d.NguoiChuTriId IS NOT NULL;

    /* 1. đầu trang + thẻ số */
    SELECT @ten Ten, REPLACE(@anh, '\', '/') AnhDaiDien, (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @pbMe) PhongBan,
           (SELECT TOP 1 cv.TenChucVu FROM dbo.THONGTINNHANSU t JOIN dbo.DM_CHUCVU cv ON cv.Id = t.ChucVuId WHERE t.Id = @nsMe) ChucVu,
           CASE WHEN @iToanCongTy = 1 THEN N'Quản lý dự án toàn công ty' ELSE N'Dự án tôi phụ trách' END PhamVi, @iToanCongTy ToanCongTy,
           @tu TuNgay, @den DenNgay, @ngayLam NgayLamKy,
           (SELECT COUNT(*) FROM #da) SoDuAn, (SELECT COUNT(*) FROM #ld) SoLeader, @nsKhac SoNhanSu,
           (SELECT COUNT(*) FROM #v) TongViec, (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 6) HoanThanh,
           (SELECT COUNT(*) FROM #v WHERE ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) < @nay) QuaHan,
           @nsKhac * @ngayLam * 8 GioChuanKH,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE IsOT = 0), 0) + ISNULL((SELECT SUM(Gio) FROM #gc), 0) GioDat,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE IsOT = 1), 0) + ISNULL((SELECT SUM(GioOT) FROM #gc), 0) GioTang,
           (SELECT COUNT(*) FROM #ld l WHERE EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b JOIN #da d ON d.Id = b.DuAnId
                WHERE d.NguoiChuTriId = l.LeaderId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND CAST(b.NgayTao AS date) = @nay)) LeaderDaGui;

    /* 2. danh sách dự án */
    SELECT CAST(Id AS varchar(36)) Id, MaDuAn, TenDuAn, LoaiDuAn, CAST(LeaderId AS varchar(36)) LeaderId, Leader, LeaderAnh, BatDau, KetThuc,
           TdKH, TdThuc, TdLeader, TdXacNhan, TienDoNhap, TongViec, HoanThanh, QuaHan, NhanSu, Gio, CapNhat
    FROM #ds ORDER BY CASE WHEN TdKH IS NULL THEN 1 ELSE 0 END, COALESCE(TdLeader, TdThuc, 0) - ISNULL(TdKH, 0), MaDuAn;

    /* 3. vấn đề cần chỉ đạo */
    SELECT CAST(DuAnId AS varchar(36)) DuAnId, MaDuAn, TenDuAn, NoiDung, NgayTao, CongViecId, Nguon, DATEDIFF(DAY, NgayTao, GETDATE()) SoNgay FROM #vd ORDER BY NgayTao;

    /* 4–5. lựa chọn lọc (theo phạm vi, trước lọc) */
    SELECT DISTINCT CAST(ld.Id AS varchar(36)) Id, ld.TenGoi Ten FROM #pv p JOIN dbo.DM_LOAIDUAN ld ON ld.Id = p.LoaiDuAnId ORDER BY Ten;
    SELECT DISTINCT CAST(a.Id AS varchar(36)) Id, ISNULL(NULLIF(a.Ten, N''), a.UserName) Ten FROM #pv p JOIN dbo.TAIKHOAN a ON a.Id = p.NguoiChuTriId ORDER BY Ten;

    /* 6. Leader chưa gửi báo cáo hôm nay */
    SELECT ISNULL(NULLIF(a.Ten, N''), a.UserName) Ten FROM #ld l JOIN dbo.TAIKHOAN a ON a.Id = l.LeaderId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b JOIN #da d ON d.Id = b.DuAnId
                      WHERE d.NguoiChuTriId = l.LeaderId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND CAST(b.NgayTao AS date) = @nay)
    ORDER BY 1;
END

GO

/* ============================================================================
   Tổng quan «Việc của dự án» — hình mẫu 1.1.2 «Tổng quan – Leader dự án» (Mô tả smartbee, 11/12/2026)
   Chủ dự án 11/12: «thiết kế phải theo cấu trúc như link gửi» + «các thành phần của các màn hình phải đầy đủ như thiết kế».
   Dashboard công việc › tab «Việc đơn vị» khi chọn MỘT dự án. CHỈ ĐỌC; người = token. Không tạo quyền mới.
   Được xem: chủ trì / quản lý chấm công còn hiệu lực của dự án, hoặc @iToanCongTy = 1 (BE: CEO / toàn quyền Quản lý dự án; ceo tự bật).
   Nguồn (dùng lại, không tính lại kiểu khác):
     - hạng mục kế hoạch + khối lượng luỹ kế + chỉ tiêu tới hôm nay: fn_QCV_ChotKy_Tinh (cùng số tab Chốt định kỳ)
     - giờ công = HAI nguồn cộng theo người (không trùng: một bên theo tài khoản, một bên theo hồ sơ người lao động):
         · giờ ghi trong công việc của dự án DUAN_QUANLYCONGVIEC_CHITIET (trừ giờ bị trả lại), tăng thêm = giờ OT đã khai (cùng quy ước tab Của tôi)
         · chấm công dự án (người lao động / thời vụ) CHAMCONGNHANSUCHINHLY_CONGVIEC: TGian = giờ thường, OT_TGian = giờ tăng thêm
     - nhân sự kế hoạch: phân công DUAN_QUANLYDUAN_PHANCONGNHANSU (TAIKHOAN.Id) ∪ nhân sự dự án NHANSUCHINHLY (THONGTINNHANSU.Id); công chuẩn người = ngày T2–T6 trong kỳ × 8
     - mốc: DUAN_QUANLYDUAN_DOTTHANHTOAN + ngày bàn giao; vướng mắc: DUAN_CONGVIEC_BAOCAO (VUONGMAC chưa trả lời)
     - thưởng dự án: DUAN_CHITHUONG (QuyA hoặc thực thu × TyLeA) + công quy đổi = giờ × mức phức tạp (DUAN_CHITHUONG_NGUOI, thiếu → fn_DUAN_MucPhucTapMacDinh)
     - chốt định kỳ: DUAN_CONGVIEC_CHOTKY (tuần / tháng / 6 tháng / năm)
   Chốt định kỳ: DA_CHOT kỳ hiện tại đã chốt · CHUA_DEN kỳ trước đã chốt (hoặc dự án chưa bắt đầu) · TRE kỳ trước chưa chốt · KHONG chưa có hạng mục kế hoạch
   Kết quả: 1 đầu trang + thẻ số · 2 hạng mục · 3 tình trạng việc · 4 giờ luỹ kế theo ngày · 5 hiệu suất nhân sự · 6 mốc · 7 thưởng · 8 chốt định kỳ
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 khớp DEV)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TongQuan_DuAn;
   Bản 5 (11/12 khuya, chủ dự án «kiểm tra lại dashboardcongviec: cách tính số liệu không đúng công thức kpi và file mô tả» → «Theo file mô tả»):
     giờ chỉ tính VIỆC CẤP LÁ (việc chính có việc con không tính giờ — file mô tả mục 3, như sp_DIEMTHANG_Tinh $.laOnly);
     ngày làm việc / giờ chuẩn theo lịch công ty dbo.fn_CC_CongTy_LichNgay (bỏ Thứ 7, CN, ngày lễ). Điểm / giờ KPI: FE gọi DtApi cua-toi (bộ tính KPI).
     Bản 5: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   Bản 6 (11/12 tối, «dashboardcongviec — kiểm tra lại … theo mô tả»): giờ THEO NGƯỜI = giờ tự làm + phần giờ duyệt chia đều (đặc tả mục 4, dbo.fn_QCV_GioDuyetChiaNgay
     = cùng nguồn + trần ngày bộ tính KPI sp_DIEMTHANG_Tinh); tổng giờ thực hiện luỹ kế của nhóm vẫn là giờ làm thật. Tệp DOCUMENTS/CongViec/dashboard_giocong_duyetchia_11-12.sql
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_DuAn
    @iUserName varchar(256), @iDuAnId uniqueidentifier, @iTuNgay date = NULL, @iDenNgay date = NULL, @iToanCongTy bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)), @den date = ISNULL(@iDenNgay, @nay);
    IF @den < @tu THROW 50461, N'Khoảng ngày không hợp lệ.', 1;
    IF DATEDIFF(DAY, @tu, @den) > 400 THROW 50462, N'Khoảng ngày tối đa 400 ngày.', 1;
    DECLARE @me uniqueidentifier, @nsMe uniqueidentifier, @ten nvarchar(256), @pbMe uniqueidentifier, @cvTk uniqueidentifier, @anh nvarchar(500);
    SELECT TOP 1 @me = Id, @nsMe = NhanSuId, @ten = Ten, @pbMe = PhongBanId, @cvTk = ChucVuID, @anh = NULLIF(AnhDaiDien, N'')
    FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 50463, N'Không tìm thấy tài khoản.', 1;
    IF dbo.fn_HT_LaCeo(@iUserName) = 1 SET @iToanCongTy = 1; IF dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 SET @iToanCongTy = 1;   -- 11/12 khuya: Ban Giám đốc = toàn công ty
    DECLARE @chuTri bit = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND NguoiChuTriId = @me) THEN 1 ELSE 0 END;
    DECLARE @qlcc bit = CASE WHEN @nsMe IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = @iDuAnId AND q.NhanSuId = @nsMe AND q.TrangThai = 1
                              AND ISNULL(CAST(q.HieuLucTu AS date), '19000101') <= @den AND ISNULL(CAST(q.HetHan AS date), '99991231') >= @tu) THEN 1 ELSE 0 END;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0)
       OR (@iToanCongTy = 0 AND @chuTri = 0 AND @qlcc = 0)
        THROW 50464, N'Không tìm thấy dự án hoặc bạn không phụ trách dự án này.', 1;

    SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) Ngay INTO #ngay FROM sys.all_objects a CROSS JOIN sys.all_objects b;
    DECLARE @ngayLam int = (SELECT COUNT(*) FROM #ngay WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(Ngay) lch WHERE lch.HeSo = 0));

    /* việc của dự án (mọi việc chưa xoá) */
    SELECT c.Id, c.TrangThaiId, c.DuKienDenNgay, c.NgayHoanThanh, Nguoi = ISNULL(c.NguoiThucHienId, c.AssignTo)
    INTO #v FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = @iDuAnId AND ISNULL(c.IsDeleted, 0) = 0;
    /* giờ trong kỳ — nguồn 1: giờ ghi trong công việc của dự án (theo tài khoản) */
    SELECT ct.CongViecId, ct.SoGioCong, ISNULL(ct.IsOT, 0) IsOT, ct.DuyetGio, ct.NguoiTao, CAST(ct.NgayHoanThanh AS date) Ngay
    INTO #g FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN #v v ON v.Id = ct.CongViecId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0) AND CAST(ct.NgayHoanThanh AS date) BETWEEN @tu AND @den;
    /* nguồn 2: chấm công dự án (theo hồ sơ người lao động) */
    SELECT c.NhanSuId, CAST(c.NgayChamCong AS date) Ngay, SUM(ISNULL(x.TGian, 0)) Gio, SUM(ISNULL(x.OT_TGian, 0)) GioOT
    INTO #gc FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC x ON x.ChamCongId = c.Id AND ISNULL(x.IsDeleted, 0) = 0
    WHERE c.DuAnId = @iDuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS date) BETWEEN @tu AND @den
    GROUP BY c.NhanSuId, CAST(c.NgayChamCong AS date);
    /* nhân sự: tài khoản (phân công / có giờ công việc) + hồ sơ người lao động (nhân sự dự án / có chấm công) — gộp khi tài khoản trỏ cùng hồ sơ */
    CREATE TABLE #ns (TkId uniqueidentifier NULL, UserName varchar(256) NULL, NsId uniqueidentifier NULL, Ten nvarchar(256) NULL, CvId uniqueidentifier NULL, KeHoach bit NOT NULL);
    INSERT #ns SELECT a.Id, a.UserName, a.NhanSuId, a.Ten, a.ChucVuID,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @iDuAnId AND p.NhanSuId = a.Id AND ISNULL(p.IsDeleted, 0) = 0) THEN 1 ELSE 0 END
    FROM dbo.TAIKHOAN a
    WHERE ISNULL(a.IsDeleted, 0) = 0
      AND (EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @iDuAnId AND p.NhanSuId = a.Id AND ISNULL(p.IsDeleted, 0) = 0)
           OR EXISTS (SELECT 1 FROM #g g WHERE g.NguoiTao = a.UserName));
    INSERT #ns SELECT NULL, NULL, t.Id, t.HoTen, t.ChucVuId,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @iDuAnId AND n.NhanSuId = t.Id AND ISNULL(n.IsDeleted, 0) = 0) THEN 1 ELSE 0 END
    FROM dbo.THONGTINNHANSU t
    WHERE (EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @iDuAnId AND n.NhanSuId = t.Id AND ISNULL(n.IsDeleted, 0) = 0) OR EXISTS (SELECT 1 FROM #gc g WHERE g.NhanSuId = t.Id))
      AND NOT EXISTS (SELECT 1 FROM #ns x WHERE x.NsId = t.Id);
    UPDATE x SET KeHoach = 1 FROM #ns x WHERE x.TkId IS NOT NULL AND x.KeHoach = 0
      AND EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @iDuAnId AND n.NhanSuId = x.NsId AND ISNULL(n.IsDeleted, 0) = 0);
    SELECT n.TkId Id, n.UserName, n.NsId, ISNULL(NULLIF(n.Ten, N''), n.UserName) Ten, n.KeHoach, cv.TenChucVu ChucDanh,
           @ngayLam * 8 GioChuan,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 0), 0) + ISNULL((SELECT SUM(Gio) FROM #gc g WHERE g.NhanSuId = n.NsId), 0)
             + ISNULL((SELECT SUM(d.Gio) FROM dbo.fn_QCV_GioDuyetChiaNgay(@tu, @den) d WHERE n.TkId IS NOT NULL AND d.TaiKhoanId = n.TkId AND d.DuAnId = @iDuAnId), 0) GioDat,   -- bản 6: + giờ duyệt chia
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 1), 0) + ISNULL((SELECT SUM(GioOT) FROM #gc g WHERE g.NhanSuId = n.NsId), 0) GioTang
    INTO #hs FROM #ns n LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NsId LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ISNULL(t.ChucVuId, n.CvId);

    /* hạng mục kế hoạch (cùng nguồn Chốt định kỳ): kỳ = từ ngày bắt đầu dự án tới @den để có luỹ kế + chỉ tiêu luỹ kế tới @den */
    SELECT * INTO #hm FROM dbo.fn_QCV_ChotKy_Tinh(@iDuAnId, @tu, @den);
    DECLARE @tdThuc decimal(9,2) = (SELECT CAST(AVG(CASE WHEN KhoiLuongKH > 0 THEN CASE WHEN LuyKe >= KhoiLuongKH THEN 100.0 ELSE LuyKe * 100.0 / KhoiLuongKH END END) AS decimal(9,2)) FROM #hm);
    DECLARE @tdKH decimal(9,2) = (SELECT CAST(AVG(CASE WHEN KhoiLuongKH > 0 THEN CASE WHEN ChiTieuLuyKe >= KhoiLuongKH THEN 100.0 ELSE ChiTieuLuyKe * 100.0 / KhoiLuongKH END END) AS decimal(9,2)) FROM #hm);

    DECLARE @quaHan int = (SELECT COUNT(*) FROM #v WHERE ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) < @nay);
    DECLARE @cho int = (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 4), @loi int = (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 5);
    DECLARE @vm int = (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN #v v ON v.Id = b.CongViecId
                       WHERE b.Loai = 'VUONGMAC' AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.Nhap, 0) = 0 AND NULLIF(LTRIM(ISNULL(b.TraLoi, N'')), N'') IS NULL);

    /* 1. đầu trang + thẻ số */
    SELECT d.MaDuAn, d.TenDuAn, CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
           ld.TenGoi LoaiDuAn, d.TienDo TienDoNhap, @tu TuNgay, @den DenNgay,
           @ten Ten, REPLACE(@anh, '\', '/') AnhDaiDien, (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @pbMe) PhongBan,
           CASE WHEN @chuTri = 1 THEN N'Chủ trì dự án' WHEN @qlcc = 1 THEN N'Quản lý chấm công dự án' ELSE N'Lãnh đạo' END VaiTro,
           (SELECT COUNT(*) FROM #hs WHERE KeHoach = 1) NhanSuKeHoach,
           (SELECT COUNT(*) FROM #hs h WHERE h.KeHoach = 1 AND (h.GioDat + h.GioTang > 0 OR EXISTS (SELECT 1 FROM #v v WHERE v.Nguoi = h.Id AND ISNULL(v.TrangThaiId, 0) <> 6))) NhanSuHoatDong,
           (SELECT COUNT(*) FROM #v) TongViec, (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 6) HoanThanh,
           @tdThuc TienDo, @tdKH TienDoKH, (SELECT COUNT(*) FROM #hm) SoHangMuc,
           (SELECT SUM(GioDat) FROM #hs) GioDat, (SELECT COUNT(*) FROM #hs WHERE KeHoach = 1) * @ngayLam * 8 GioChuanKH,
           (SELECT SUM(GioTang) FROM #hs) GioTang, ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE IsOT = 1 AND DuyetGio = 1), 0) GioTangDaDuyet,   -- chỉ giờ OT khai trong công việc có duyệt
           @quaHan QuaHan, @cho ChoXacNhan, @loi Loi, @vm VuongMac,
           (SELECT SUM(CASE WHEN GioChuan > GioDat THEN GioChuan - GioDat ELSE 0 END) FROM #hs WHERE KeHoach = 1) GioThieu,
           @ngayLam NgayLamKy,
           (SELECT COUNT(*) FROM (SELECT TOP (CASE WHEN COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) > @nay THEN DATEDIFF(DAY, @nay, COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao)) ELSE 0 END)
                   DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)), @nay) x FROM sys.all_objects a CROSS JOIN sys.all_objects b) z WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(z.x) lch WHERE lch.HeSo = 0)) NgayLamConLai
    FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = d.LoaiDuAnId
    WHERE d.Id = @iDuAnId;

    /* 2. hạng mục kế hoạch */
    SELECT CAST(DmCongViecId AS varchar(36)) Id, Ma, TenGoi, DonVi, Nguon, KhoiLuongKH, ChiTieuLuyKe, LuyKe, Dat FROM #hm ORDER BY Ma, TenGoi;

    /* 3. tình trạng công việc (quá hạn tách riêng, ưu tiên trước trạng thái) */
    SELECT Nhom, COUNT(*) SoViec FROM (
        SELECT CASE WHEN TrangThaiId = 6 THEN 'HT' WHEN CAST(DuKienDenNgay AS date) < @nay THEN 'QH' WHEN TrangThaiId = 3 THEN 'DL'
                    WHEN TrangThaiId = 4 THEN 'CHO' WHEN TrangThaiId = 5 THEN 'LOI' ELSE 'GIAO' END Nhom FROM #v) x GROUP BY Nhom;

    /* 4. giờ công luỹ kế theo ngày: kế hoạch = người phân công × 8 / ngày T2–T6, thực hiện = giờ ghi (gồm OT) */
    DECLARE @nKH int = (SELECT COUNT(*) FROM #hs WHERE KeHoach = 1);
    SELECT n.Ngay,
           @nKH * 8 * (SELECT COUNT(*) FROM #ngay m WHERE m.Ngay <= n.Ngay AND NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(m.Ngay) lch WHERE lch.HeSo = 0)) KeHoachLuyKe,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.Ngay <= n.Ngay), 0) + ISNULL((SELECT SUM(Gio + GioOT) FROM #gc g WHERE g.Ngay <= n.Ngay), 0) ThucHienLuyKe
    FROM #ngay n ORDER BY n.Ngay;

    /* 5. hiệu suất nhân sự dự án */
    SELECT CAST(Id AS varchar(36)) TaiKhoanId, CAST(NsId AS varchar(36)) NhanSuId, UserName, Ten, ChucDanh, KeHoach, GioChuan, GioDat,
           CASE WHEN GioChuan > GioDat THEN GioChuan - GioDat ELSE 0 END GioThieu, GioTang, GioDat + GioTang GioTong
    FROM #hs ORDER BY KeHoach DESC, GioDat + GioTang DESC, Ten;

    /* 6. mốc thực hiện: đợt thanh toán + bàn giao */
    SELECT SoDot, ISNULL(NULLIF(TenDot, N''), N'Đợt ' + CAST(SoDot AS nvarchar(10))) TenDot, MocDieuKien, TyLePhanTram, CAST(NgayDuKien AS date) NgayDuKien,
           CAST(COALESCE(NgayThucTe, NgayNghiemThu) AS date) NgayThucTe, CAST(ISNULL(DaThanhToan, 0) AS bit) DaThanhToan
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0 ORDER BY SoDot, NgayDuKien;

    /* 7. thưởng dự án (dự kiến): quỹ = phương án chi thưởng đã lập; công quy đổi = giờ (mọi thời điểm) × mức phức tạp */
    DECLARE @quy decimal(18,0), @ctId uniqueidentifier, @ctTT int;
    SELECT TOP 1 @ctId = Id, @ctTT = TrangThai, @quy = COALESCE(NULLIF(QuyA, 0), dbo.fn_DUAN_ThucThu(@iDuAnId) * TyLeA / 100.0)
    FROM dbo.DUAN_CHITHUONG WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao DESC;
    SELECT ct.NguoiTao, SUM(ct.SoGioCong) Gio INTO #gAll FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN #v v ON v.Id = ct.CongViecId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0) GROUP BY ct.NguoiTao;
    SELECT g.NguoiTao, g.Gio * COALESCE(cn.MucPhucTap, dbo.fn_DUAN_MucPhucTapMacDinh(cv.TenChucVu)) QuyDoi INTO #qd
    FROM #gAll g JOIN dbo.TAIKHOAN a ON a.UserName = g.NguoiTao AND ISNULL(a.IsDeleted, 0) = 0
    LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ISNULL(t.ChucVuId, a.ChucVuID)
    OUTER APPLY (SELECT TOP 1 x.MucPhucTap FROM dbo.DUAN_CHITHUONG_NGUOI x WHERE x.ChiThuongId = @ctId AND x.TaiKhoanId = a.Id AND ISNULL(x.IsDeleted, 0) = 0) cn;
    SELECT @quy QuyThuong, CASE WHEN @ctId IS NULL THEN 0 ELSE 1 END DaLapQuy, @ctTT TrangThaiQuy,
           CAST(ISNULL((SELECT SUM(QuyDoi) FROM #qd), 0) AS decimal(18,2)) CongQuyDoiDuAn,
           CAST(ISNULL((SELECT SUM(QuyDoi) FROM #qd WHERE NguoiTao = @iUserName), 0) AS decimal(18,2)) CongQuyDoiToi;

    /* 8. chốt định kỳ: kỳ hiện tại đã chốt? / kỳ trước đã chốt? */
    SELECT l.LoaiKy, l.Ten, k.KyTu, k.KyDen,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @iDuAnId AND c.LoaiKy = l.LoaiKy AND c.KyTu = k.KyTu) THEN 'DA_CHOT'
                WHEN NOT EXISTS (SELECT 1 FROM #hm) THEN 'KHONG'   -- dự án chưa có hạng mục kế hoạch → không có chỉ tiêu để chốt
                WHEN p.TruocDen < (SELECT CAST(COALESCE(NgayBatDau, ThoiGianBatDau) AS date) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId)
                  OR EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @iDuAnId AND c.LoaiKy = l.LoaiKy AND c.KyTu = p.TruocTu) THEN 'CHUA_DEN'
                ELSE 'TRE' END TrangThai
    FROM (VALUES ('TUAN', N'Cuối tuần', 1), ('THANG', N'Cuối tháng', 2), ('6THANG', N'6 tháng', 3), ('NAM', N'Cuối năm', 4)) l(LoaiKy, Ten, TT)
    CROSS APPLY (SELECT CASE l.LoaiKy WHEN 'TUAN' THEN DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @nay) % 7), @nay)
                                      WHEN 'THANG' THEN DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)
                                      WHEN '6THANG' THEN DATEFROMPARTS(YEAR(@nay), CASE WHEN MONTH(@nay) <= 6 THEN 1 ELSE 7 END, 1)
                                      ELSE DATEFROMPARTS(YEAR(@nay), 1, 1) END KyTu) k0
    CROSS APPLY (SELECT k0.KyTu, CASE l.LoaiKy WHEN 'TUAN' THEN DATEADD(DAY, 6, k0.KyTu) WHEN 'THANG' THEN EOMONTH(k0.KyTu)
                                              WHEN '6THANG' THEN DATEADD(DAY, -1, DATEADD(MONTH, 6, k0.KyTu)) ELSE DATEFROMPARTS(YEAR(@nay), 12, 31) END KyDen) k
    CROSS APPLY (SELECT CASE l.LoaiKy WHEN 'TUAN' THEN DATEADD(DAY, -7, k.KyTu) WHEN 'THANG' THEN DATEADD(MONTH, -1, k.KyTu)
                                      WHEN '6THANG' THEN DATEADD(MONTH, -6, k.KyTu) ELSE DATEADD(YEAR, -1, k.KyTu) END TruocTu, DATEADD(DAY, -1, k.KyTu) TruocDen) p
    ORDER BY l.TT;
END

GO
/* bảng nhật ký cấu hình chung (tạo trước để SP hợp lệ) */
IF OBJECT_ID('dbo.HT_CAUHINH_CHUNG_LS') IS NULL
    CREATE TABLE dbo.HT_CAUHINH_CHUNG_LS (Id bigint IDENTITY PRIMARY KEY, Khoa varchar(100) NOT NULL, GiaTriCu nvarchar(max) NULL, GiaTriMoi nvarchar(max) NULL, NguoiSua varchar(256) NULL, NgaySua datetime NOT NULL DEFAULT GETDATE());
GO
/* ---------- cấu hình chung: thêm danh sách tài khoản cho TC_CHUACHI; chỉ ceo được lưu TC_CHUACHI ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_CauHinhChung_Doc
    @iKhoa VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Khoa, GiaTri, MoTa, NguoiSua, NgaySua FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa;
    -- danh sách tài khoản (để chọn loại trừ / chọn người theo dõi) — gọn: tên, tài khoản, phòng ban, có email
    IF @iKhoa IN ('NHAC_NGAYTRUOC', 'TC_CHUACHI')
        SELECT t.Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, pb.TenGoi PhongBan,
               CAST(CASE WHEN NULLIF(LTRIM(t.Email), '') IS NOT NULL THEN 1 ELSE 0 END AS BIT) CoEmail
        FROM dbo.TAIKHOAN t LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 ORDER BY pb.TenGoi, t.Ten;
    -- 11/12 khuya: Ban Giám đốc (nhóm lãnh đạo cao nhất) — mọi tài khoản đang hoạt động + phòng ban theo hồ sơ NS + đang là BGĐ
    IF @iKhoa = 'BAN_GIAMDOC'
        SELECT a.Id, a.UserName, ISNULL(NULLIF(LTRIM(RTRIM(ns.HoTen)), N''), LTRIM(CONCAT(a.HoLot, N' ', a.Ten))) HoTen, pb.TenGoi PhongBan,
               CAST(dbo.fn_QCV_LaBanGiamDoc(a.UserName) AS bit) LaBanGiamDoc
        FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = a.NhanSuId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ISNULL(ns.PhongBanId, a.PhongBanId)
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
        ORDER BY CASE WHEN dbo.fn_QCV_LaBanGiamDoc(a.UserName) = 1 THEN 0 ELSE 1 END, pb.TenGoi, a.Ten;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_CauHinhChung_Luu
    @iUserName VARCHAR(256), @iKhoa VARCHAR(100), @iGiaTri NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISJSON(@iGiaTri) = 0 THROW 51701, N'Giá trị cấu hình không hợp lệ.', 1;
    IF @iKhoa = 'TC_CHUACHI' AND ISNULL(@iUserName, '') <> 'ceo'
        THROW 51702, N'Chỉ CEO được uỷ quyền người theo dõi khoản chưa chi.', 1;
    -- 11/12 khuya: Ban Giám đốc quyết định ai xem tổng quan toàn công ty → chỉ CEO (fn_HT_LaCeo) lưu, phải còn ít nhất 1 người, ghi nhật ký
    IF @iKhoa = 'BAN_GIAMDOC'
    BEGIN
        IF dbo.fn_HT_LaCeo(@iUserName) = 0 THROW 51703, N'Chỉ CEO được cấu hình Ban Giám đốc.', 1;
        IF NOT EXISTS (SELECT 1 FROM OPENJSON(@iGiaTri, '$.TaiKhoan') j JOIN dbo.TAIKHOAN a ON a.Id = TRY_CAST(j.value AS uniqueidentifier) WHERE ISNULL(a.IsDeleted, 0) = 0)
            THROW 51704, N'Ban Giám đốc phải có ít nhất một người.', 1;
        IF OBJECT_ID('dbo.HT_CAUHINH_CHUNG_LS') IS NULL
            CREATE TABLE dbo.HT_CAUHINH_CHUNG_LS (Id bigint IDENTITY PRIMARY KEY, Khoa varchar(100) NOT NULL, GiaTriCu nvarchar(max) NULL, GiaTriMoi nvarchar(max) NULL, NguoiSua varchar(256) NULL, NgaySua datetime NOT NULL DEFAULT GETDATE());
        INSERT dbo.HT_CAUHINH_CHUNG_LS (Khoa, GiaTriCu, GiaTriMoi, NguoiSua) SELECT @iKhoa, (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa), @iGiaTri, @iUserName;
    END
    UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @iGiaTri, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Khoa = @iKhoa;
    IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, NguoiSua) VALUES (@iKhoa, @iGiaTri, @iUserName);
    SELECT Khoa, GiaTri, NgaySua FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa;
END
GO
