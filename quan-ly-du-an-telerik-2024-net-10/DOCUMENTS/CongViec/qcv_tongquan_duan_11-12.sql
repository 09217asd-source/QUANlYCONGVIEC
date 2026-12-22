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
    IF dbo.fn_HT_LaCeo(@iUserName) = 1 SET @iToanCongTy = 1;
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
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 0), 0) + ISNULL((SELECT SUM(Gio) FROM #gc g WHERE g.NhanSuId = n.NsId), 0) GioDat,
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
