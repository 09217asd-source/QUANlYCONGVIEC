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
    IF dbo.fn_HT_LaCeo(@iUserName) = 1 SET @iToanCongTy = 1;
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
