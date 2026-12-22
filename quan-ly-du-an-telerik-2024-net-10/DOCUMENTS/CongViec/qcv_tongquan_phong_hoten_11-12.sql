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
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE NguoiQuanLyId = @me AND ISNULL(IsDeleted, 0) = 0) THROW 50484, N'Bạn chưa quản lý nhân viên nào.', 1;

    SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) Ngay INTO #ngay FROM sys.all_objects a CROSS JOIN sys.all_objects b;
    DECLARE @ngayLam int = (SELECT COUNT(*) FROM #ngay WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(Ngay) lch WHERE lch.HeSo = 0));

    SELECT a.Id, a.UserName, a.NhanSuId, ISNULL(NULLIF(a.Ten, N''), a.UserName) Ten, a.ChucVuID INTO #ns
    FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND (a.Id = @me OR (a.NguoiQuanLyId = @me AND ISNULL(a.IsActived, 1) = 1));   -- 11/12 tối: bỏ tài khoản đã khoá, khớp «Nhân viên tôi quản lý (n)» của sp_QCV_TongQuan_DonVi (+ bạn)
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
