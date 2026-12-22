/* ============================================================================
   Ban Giám đốc: thẻ «nhân sự» = TẤT CẢ nhân viên công ty (11/12/2026 khuya — chủ dự án «7 nhân sự cũng chưa đúng» → «tất cả nhân viên của công ty»)
   sp_QCV_TongQuan_Phong: @bgd → #ns = mọi tài khoản đang hoạt động (cùng định nghĩa SoNhanSu của sp_QCV_TongQuan_CongTy) + không chặn «chưa quản lý ai».
   sp_QCV_TongQuan_DonVi: @bgd → #nv = mọi nhân viên trừ mình, nhãn «Nhân viên công ty (n)». Ban Giám đốc = dbo.fn_QCV_LaBanGiamDoc (Cấu hình chung).
   Sinh từ định nghĩa đang chạy (DEV = PROD). Phục hồi: _saoluu_qcv_tongquan_phong_donvi_truoc_bgd_nhansu_11-12.sql
   ============================================================================ */
/* ============================================================================
   sp_QCV_TongQuan_Phong — đầu thẻ đúng họ tên / chức vụ / phòng ban (11/12/2026 khuya, phiên Mô tả smartbee)
   Lỗi (chủ dự án «thông tin lấy chưa đúng»): tên = TAIKHOAN.Ten («Hiền»), vai trò cứng «Trưởng phòng», phòng ban theo tài khoản.
   Sửa: họ tên + phòng ban + chức vụ theo THONGTINNHANSU (TAIKHOAN.NhanSuId), thiếu mới dùng tài khoản; không có chức vụ → «Quản lý trực tiếp».
   Sinh từ định nghĩa đang chạy (DEV = PROD md5 83BB6311). Phục hồi: _saoluu_sp_QCV_TongQuan_Phong_truoc_hoten_11-12.sql
   ĐÃ CHẠY: xem ghi chú nangcap-mota-smartbee-1112.md (dòng này không đổi sau khi chạy để md5 hai bên khớp)
   ============================================================================ */
/* ============================================================================
   sp_QCV_TongQuan_Phong — bỏ tài khoản đã khoá khỏi «nhân sự phòng» (11/12/2026 tối, phiên Mô tả smartbee — demo menu PROD)
   Lỗi: Dashboard công việc › Việc đơn vị, ô chọn «Nhân viên tôi quản lý (6)» (sp_QCV_TongQuan_DonVi chỉ đếm TK đang hoạt động)
        nhưng thẻ đầu màn ghi «8 nhân sự» (= 6 + bạn + 1 tài khoản đã khoá, ví dụ hienltt có haota đã khoá).
   Sửa: #ns = bạn + nhân viên NguoiQuanLyId = bạn CÒN HOẠT ĐỘNG (IsActived) — cùng quy ước sp_QCV_TongQuan_DonVi; FE ghi «n nhân sự (gồm bạn)».
   Sinh từ định nghĩa đang chạy DEV (md5 trước EA8CAE20); chỉ đổi đúng một dòng.
   ĐÃ CHẠY: DEV ✓ 11/12 tối (md5 EA8CAE20 → DD881666; hienltt DEV 3 = 2 NV + bạn) · PROD ✓ 11/12 tối (chủ dự án «Chạy PROD 2 tệp SQL bước 1»; PROD trước EA8CAE20; hienltt PROD = 7); chạy lại cả hai bên sau khi ghi dòng này để md5 khớp
   Phục hồi: _saoluu_sp_QCV_TongQuan_Phong_truoc_botkkhoa_11-12.sql
   ============================================================================ */
/* ============================================================================
   Tổng quan Việc của phòng — hình mẫu 1.1.4 «Tổng quan – Trưởng phòng» (Mô tả smartbee, 11/12/2026)
   Chủ dự án 11/12: «thiết kế phải theo cấu trúc như link gửi» + «các thành phần của các màn hình phải đầy đủ như thiết kế».
   Dashboard công việc › tab «Việc đơn vị» phạm vi «Nhân viên tôi quản lý». CHỈ ĐỌC; người = token. Không tạo quyền mới.
   Nhân sự phòng = tôi + tài khoản có NguoiQuanLyId = tôi (cùng quy ước sp_QCV_TongQuan_DonVi / điểm trưởng phòng).
   Trả CÙNG cấu trúc 8 bộ với sp_QCV_TongQuan_DuAn (giao diện dùng chung tqDuAn), bộ 1 thêm cột riêng phòng:
     1 đầu trang + thẻ (Loai = 'PHONG', SoDuAn, QuyPhong, QuyDaChia, ThuongToi, HsDuoi, NsChuaDat) · 2 hạng mục (dự án đã chọn; chưa chọn → hạng mục các dự án của phòng, tên kèm mã dự án)
     3 tình trạng việc · 4 giờ luỹ kế theo ngày · 5 hiệu suất nhân sự · 6 mốc (đợt thanh toán dự án đã chọn / các dự án của phòng) · 7 thưởng · 8 chốt định kỳ (số dự án đã chốt / tổng)
     9 lựa chọn lọc dự án
   Nguồn: việc + giờ của nhân sự phòng (DUAN_QUANLYCONGVIEC(_CHITIET)), hạng mục fn_QCV_ChotKy_Tinh, quỹ thưởng = phương án chi thưởng các dự án có người phòng (DUAN_CHITHUONG(_NGUOI)).
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 khớp DEV)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TongQuan_Phong;
   Bản 5 (11/12 khuya, chủ dự án «kiểm tra lại dashboardcongviec: cách tính số liệu không đúng công thức kpi và file mô tả» → «Theo file mô tả»):
     giờ chỉ tính VIỆC CẤP LÁ (việc chính có việc con không tính giờ — file mô tả mục 3, như sp_DIEMTHANG_Tinh $.laOnly);
     ngày làm việc / giờ chuẩn theo lịch công ty dbo.fn_CC_CongTy_LichNgay (bỏ Thứ 7, CN, ngày lễ). Điểm / giờ KPI: FE gọi DtApi cua-toi (bộ tính KPI).
     Bản 5: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   Bản 6 (11/12 tối, «dashboardcongviec — kiểm tra lại … theo mô tả»): giờ THEO NGƯỜI = giờ tự làm + phần giờ duyệt chia đều (đặc tả mục 4, dbo.fn_QCV_GioDuyetChiaNgay
     = cùng nguồn + trần ngày bộ tính KPI sp_DIEMTHANG_Tinh); tổng giờ thực hiện luỹ kế của nhóm vẫn là giờ làm thật. Tệp DOCUMENTS/CongViec/dashboard_giocong_duyetchia_11-12.sql
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_Phong
    @iUserName varchar(256), @iTuNgay date = NULL, @iDenNgay date = NULL, @iDuAnId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)), @den date = ISNULL(@iDenNgay, @nay);
    IF @den < @tu THROW 50481, N'Khoảng ngày không hợp lệ.', 1;
    IF DATEDIFF(DAY, @tu, @den) > 400 THROW 50482, N'Khoảng ngày tối đa 400 ngày.', 1;
    DECLARE @me uniqueidentifier, @ten nvarchar(256), @pbMe uniqueidentifier, @anh nvarchar(500);
    DECLARE @nsMe uniqueidentifier, @cvMe uniqueidentifier;
    SELECT TOP 1 @me = Id, @ten = Ten, @pbMe = PhongBanId, @anh = NULLIF(AnhDaiDien, N''), @nsMe = NhanSuId, @cvMe = ChucVuID FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    -- 11/12 khuya: đầu thẻ lấy họ tên / phòng ban / chức vụ theo hồ sơ nhân sự (thiếu mới dùng tài khoản) — trước ghi «Hiền» + cứng «Trưởng phòng»
    SELECT @ten = ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), @ten), @pbMe = ISNULL(t.PhongBanId, @pbMe), @cvMe = ISNULL(t.ChucVuId, @cvMe) FROM dbo.THONGTINNHANSU t WHERE t.Id = @nsMe;
    IF @me IS NULL THROW 50483, N'Không tìm thấy tài khoản.', 1;
    DECLARE @bgd bit = dbo.fn_QCV_LaBanGiamDoc(@iUserName);   -- 11/12 khuya: Ban Giám đốc → nhân sự = mọi nhân viên công ty (cùng định nghĩa sp_QCV_TongQuan_CongTy)
    IF @bgd = 0 AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE NguoiQuanLyId = @me AND ISNULL(IsDeleted, 0) = 0) THROW 50484, N'Bạn chưa quản lý nhân viên nào.', 1;

    SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) Ngay INTO #ngay FROM sys.all_objects a CROSS JOIN sys.all_objects b;
    DECLARE @ngayLam int = (SELECT COUNT(*) FROM #ngay WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(Ngay) lch WHERE lch.HeSo = 0));

    SELECT a.Id, a.UserName, a.NhanSuId, ISNULL(NULLIF(a.Ten, N''), a.UserName) Ten, a.ChucVuID INTO #ns
    FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND (a.Id = @me OR (ISNULL(a.IsActived, 1) = 1 AND (@bgd = 1 OR a.NguoiQuanLyId = @me)));   -- 11/12 tối: bỏ tài khoản đã khoá, khớp «Nhân viên tôi quản lý (n)» của sp_QCV_TongQuan_DonVi (+ bạn)
    /* việc của phòng trong kỳ: còn mở bắt đầu trước cuối kỳ hoặc hoàn thành trong kỳ */
    SELECT c.Id, c.DuAnId, c.TrangThaiId, c.DuKienDenNgay, ISNULL(c.NguoiThucHienId, c.AssignTo) Nguoi INTO #v
    FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #ns n ON n.Id = ISNULL(c.NguoiThucHienId, c.AssignTo)
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND (@iDuAnId IS NULL OR c.DuAnId = @iDuAnId)
      AND ISNULL(CAST(c.DuKienTuNgay AS date), @tu) <= @den AND (ISNULL(c.TrangThaiId, 0) <> 6 OR CAST(c.NgayHoanThanh AS date) BETWEEN @tu AND @den);
    SELECT ct.SoGioCong, ISNULL(ct.IsOT, 0) IsOT, ct.DuyetGio, ct.NguoiTao, CAST(ct.NgayHoanThanh AS date) Ngay, c.DuAnId INTO #g
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN #ns n ON n.UserName = ct.NguoiTao JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = ct.CongViecId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0) AND CAST(ct.NgayHoanThanh AS date) BETWEEN @tu AND @den
      AND (@iDuAnId IS NULL OR c.DuAnId = @iDuAnId);
    /* dự án của phòng = có việc / giờ của phòng trong kỳ (trước lọc dự án để làm danh sách chọn) */
    SELECT DISTINCT d.Id, d.MaDuAn, d.TenDuAn INTO #da FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND (EXISTS (SELECT 1 FROM #v v WHERE v.DuAnId = d.Id) OR EXISTS (SELECT 1 FROM #g g WHERE g.DuAnId = d.Id)
          OR (@iDuAnId IS NOT NULL AND d.Id = @iDuAnId));

    SELECT n.Id, n.UserName, n.NhanSuId, n.Ten, cv.TenChucVu ChucDanh, @ngayLam * 8 GioChuan,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 0), 0)
             + ISNULL((SELECT SUM(d.Gio) FROM dbo.fn_QCV_GioDuyetChiaNgay(@tu, @den) d WHERE d.TaiKhoanId = n.Id AND (@iDuAnId IS NULL OR d.DuAnId = @iDuAnId)), 0) GioDat,   -- bản 6: + giờ duyệt chia
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 1), 0) GioTang
    INTO #hs FROM #ns n LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ISNULL(t.ChucVuId, n.ChucVuID);

    SELECT d.MaDuAn, h.* INTO #hm FROM #da d CROSS APPLY dbo.fn_QCV_ChotKy_Tinh(d.Id, @tu, @den) h;
    DECLARE @tdThuc decimal(9,2) = (SELECT CAST(AVG(CASE WHEN KhoiLuongKH > 0 THEN CASE WHEN LuyKe >= KhoiLuongKH THEN 100.0 ELSE LuyKe * 100.0 / KhoiLuongKH END END) AS decimal(9,2)) FROM #hm);
    DECLARE @tdKH decimal(9,2) = (SELECT CAST(AVG(CASE WHEN KhoiLuongKH > 0 THEN CASE WHEN ChiTieuLuyKe >= KhoiLuongKH THEN 100.0 ELSE ChiTieuLuyKe * 100.0 / KhoiLuongKH END END) AS decimal(9,2)) FROM #hm);

    /* quỹ thưởng phòng = phương án chi thưởng mới nhất của các dự án phòng; đã chia = tiền đã dự kiến cho người */
    SELECT x.Id, x.DuAnId, COALESCE(NULLIF(x.QuyA, 0), dbo.fn_DUAN_ThucThu(x.DuAnId) * x.TyLeA / 100.0) Quy INTO #ct
    FROM #da d CROSS APPLY (SELECT TOP 1 c.* FROM dbo.DUAN_CHITHUONG c WHERE c.DuAnId = d.Id AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.NgayTao DESC) x;
    DECLARE @quy decimal(18,0) = (SELECT SUM(Quy) FROM #ct),
            @daChia decimal(18,0) = (SELECT SUM(ISNULL(n.SoTien, 0)) FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #ct c ON c.Id = n.ChiThuongId WHERE ISNULL(n.IsDeleted, 0) = 0),
            @thToi decimal(18,0) = (SELECT SUM(ISNULL(n.SoTien, 0)) FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #ct c ON c.Id = n.ChiThuongId WHERE ISNULL(n.IsDeleted, 0) = 0 AND n.TaiKhoanId = @me);
    DECLARE @da1 uniqueidentifier = CASE WHEN (SELECT COUNT(*) FROM #da) = 1 THEN (SELECT TOP 1 Id FROM #da) ELSE @iDuAnId END;
    DECLARE @kt date = (SELECT CAST(COALESCE(ThoiGianKetThuc, NgayBanGiao) AS date) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da1);

    /* 1. đầu trang + thẻ */
    SELECT 'PHONG' Loai, (SELECT MaDuAn FROM #da WHERE Id = @da1) MaDuAn, (SELECT TenDuAn FROM #da WHERE Id = @da1) TenDuAn,
           (SELECT CAST(COALESCE(NgayBatDau, ThoiGianBatDau) AS date) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da1) BatDau, @kt KetThuc, NULL LoaiDuAn, NULL TienDoNhap, @tu TuNgay, @den DenNgay,
           @ten Ten, REPLACE(@anh, '\', '/') AnhDaiDien, (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @pbMe) PhongBan, ISNULL((SELECT TenChucVu FROM dbo.DM_CHUCVU WHERE Id = @cvMe), N'Quản lý trực tiếp') VaiTro,
           (SELECT COUNT(*) FROM #hs) NhanSuKeHoach, (SELECT COUNT(*) FROM #hs WHERE GioDat + GioTang > 0) NhanSuHoatDong,
           (SELECT COUNT(*) FROM #v) TongViec, (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 6) HoanThanh,
           @tdThuc TienDo, @tdKH TienDoKH, (SELECT COUNT(*) FROM #hm) SoHangMuc,
           (SELECT SUM(GioDat) FROM #hs) GioDat, (SELECT COUNT(*) FROM #hs) * @ngayLam * 8 GioChuanKH, (SELECT SUM(GioTang) FROM #hs) GioTang,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE IsOT = 1 AND DuyetGio = 1), 0) GioTangDaDuyet,
           (SELECT COUNT(*) FROM #v WHERE ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) < @nay) QuaHan,
           (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 4) ChoXacNhan, (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 5) Loi,
           (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN #v v ON v.Id = b.CongViecId WHERE b.Loai = 'VUONGMAC' AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.Nhap, 0) = 0
                AND NULLIF(LTRIM(ISNULL(b.TraLoi, N'')), N'') IS NULL) VuongMac,
           (SELECT SUM(CASE WHEN GioChuan > GioDat THEN GioChuan - GioDat ELSE 0 END) FROM #hs) GioThieu, @ngayLam NgayLamKy,
           (SELECT COUNT(*) FROM (SELECT TOP (CASE WHEN @kt > @nay THEN DATEDIFF(DAY, @nay, @kt) ELSE 0 END) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)), @nay) x
                   FROM sys.all_objects a CROSS JOIN sys.all_objects b) z WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(z.x) lch WHERE lch.HeSo = 0)) NgayLamConLai,
           (SELECT COUNT(*) FROM #da) SoDuAn, @quy QuyPhong, @daChia QuyDaChia, @thToi ThuongToi,
           (SELECT COUNT(*) FROM #hs WHERE GioChuan > 0 AND GioDat < GioChuan) NsChuaDat,
           (SELECT COUNT(*) FROM #hs WHERE GioChuan > 0 AND (GioDat + GioTang) * 100.0 / GioChuan < 90) HsDuoi;

    /* 2. hạng mục */
    SELECT CAST(DmCongViecId AS varchar(36)) Id, Ma, CASE WHEN @da1 IS NULL THEN MaDuAn + N' · ' ELSE N'' END + TenGoi TenGoi, DonVi, Nguon, KhoiLuongKH, ChiTieuLuyKe, LuyKe, Dat
    FROM #hm ORDER BY MaDuAn, Ma, TenGoi;
    /* 3. tình trạng */
    SELECT Nhom, COUNT(*) SoViec FROM (SELECT CASE WHEN TrangThaiId = 6 THEN 'HT' WHEN CAST(DuKienDenNgay AS date) < @nay THEN 'QH' WHEN TrangThaiId = 3 THEN 'DL'
        WHEN TrangThaiId = 4 THEN 'CHO' WHEN TrangThaiId = 5 THEN 'LOI' ELSE 'GIAO' END Nhom FROM #v) x GROUP BY Nhom;
    /* 4. giờ luỹ kế */
    DECLARE @nKH int = (SELECT COUNT(*) FROM #hs);
    SELECT n.Ngay, @nKH * 8 * (SELECT COUNT(*) FROM #ngay m WHERE m.Ngay <= n.Ngay AND NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(m.Ngay) lch WHERE lch.HeSo = 0)) KeHoachLuyKe,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.Ngay <= n.Ngay), 0) ThucHienLuyKe FROM #ngay n ORDER BY n.Ngay;
    /* 5. hiệu suất nhân sự */
    SELECT CAST(Id AS varchar(36)) TaiKhoanId, CAST(NhanSuId AS varchar(36)) NhanSuId, UserName, Ten, ChucDanh, CAST(1 AS bit) KeHoach, GioChuan, GioDat,
           CASE WHEN GioChuan > GioDat THEN GioChuan - GioDat ELSE 0 END GioThieu, GioTang, GioDat + GioTang GioTong
    FROM #hs ORDER BY GioDat + GioTang DESC, Ten;
    /* 6. mốc: đợt thanh toán dự án đã chọn (hoặc các dự án của phòng, sắp tới trước) */
    SELECT TOP 6 x.SoDot, CASE WHEN @da1 IS NULL THEN d.MaDuAn + N' · ' ELSE N'' END + ISNULL(NULLIF(x.TenDot, N''), N'Đợt ' + CAST(x.SoDot AS nvarchar(10))) TenDot, x.MocDieuKien, x.TyLePhanTram,
           CAST(x.NgayDuKien AS date) NgayDuKien, CAST(COALESCE(x.NgayThucTe, x.NgayNghiemThu) AS date) NgayThucTe, CAST(ISNULL(x.DaThanhToan, 0) AS bit) DaThanhToan
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND (@da1 IS NULL OR x.DuAnId = @da1)
    ORDER BY CASE WHEN @da1 IS NULL THEN CASE WHEN ISNULL(x.DaThanhToan, 0) = 1 OR x.NgayThucTe IS NOT NULL THEN 1 ELSE 0 END ELSE 0 END, x.NgayDuKien, x.SoDot;
    /* 7. thưởng (cùng cột màn Leader) */
    SELECT @quy QuyThuong, CASE WHEN EXISTS (SELECT 1 FROM #ct) THEN 1 ELSE 0 END DaLapQuy, NULL TrangThaiQuy, CAST(0 AS decimal(18,2)) CongQuyDoiDuAn, CAST(0 AS decimal(18,2)) CongQuyDoiToi;
    /* 8. chốt định kỳ: số dự án phòng (có hạng mục) đã chốt kỳ hiện tại */
    SELECT l.LoaiKy, l.Ten, k.KyTu, CAST(NULL AS date) KyDen,
           (SELECT COUNT(DISTINCT c.DuAnId) FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.LoaiKy = l.LoaiKy AND c.KyTu = k.KyTu AND c.DuAnId IN (SELECT Id FROM #da)) DaChot,
           (SELECT COUNT(DISTINCT MaDuAn) FROM #hm) TongDuAn,
           CASE WHEN NOT EXISTS (SELECT 1 FROM #hm) THEN 'KHONG'
                WHEN (SELECT COUNT(DISTINCT c.DuAnId) FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.LoaiKy = l.LoaiKy AND c.KyTu = k.KyTu AND c.DuAnId IN (SELECT Id FROM #da)) >= (SELECT COUNT(DISTINCT MaDuAn) FROM #hm) THEN 'DA_CHOT'
                ELSE 'CHUA_DEN' END TrangThai
    FROM (VALUES ('TUAN', N'Cuối tuần', 1), ('THANG', N'Cuối tháng', 2), ('6THANG', N'6 tháng', 3), ('NAM', N'Cuối năm', 4)) l(LoaiKy, Ten, TT)
    CROSS APPLY (SELECT CASE l.LoaiKy WHEN 'TUAN' THEN DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @nay) % 7), @nay) WHEN 'THANG' THEN DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)
                                      WHEN '6THANG' THEN DATEFROMPARTS(YEAR(@nay), CASE WHEN MONTH(@nay) <= 6 THEN 1 ELSE 7 END, 1) ELSE DATEFROMPARTS(YEAR(@nay), 1, 1) END KyTu) k
    ORDER BY l.TT;
    /* 9. lựa chọn lọc dự án */
    SELECT CAST(Id AS varchar(36)) Id, MaDuAn + N' · ' + TenDuAn Ten FROM #da ORDER BY MaDuAn;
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
    DECLARE @bgdNv bit = dbo.fn_QCV_LaBanGiamDoc(@iUserName);   -- 11/12 khuya: Ban Giám đốc → «nhân viên tôi quản lý» = mọi nhân viên công ty
    SELECT a.Id, a.UserName INTO #nv FROM dbo.TAIKHOAN a WHERE (a.NguoiQuanLyId = @me OR (@bgdNv = 1 AND a.Id <> @me)) AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1;

    /* 0. phạm vi được phép (thứ tự mặc định: công ty → nhân viên tôi quản lý → dự án) */
    SELECT PhamVi, Ma, Ten, SoLuong INTO #pv FROM (
        SELECT 'CONGTY' PhamVi, CAST(NULL AS varchar(36)) Ma, N'Toàn công ty' Ten, NULL SoLuong, 1 TT WHERE @iToanCongTy = 1
        UNION ALL SELECT 'PHONG', NULL, CASE WHEN @bgdNv = 1 THEN N'Nhân viên công ty' ELSE N'Nhân viên tôi quản lý' END, (SELECT COUNT(*) FROM #nv), 2 WHERE EXISTS (SELECT 1 FROM #nv)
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
