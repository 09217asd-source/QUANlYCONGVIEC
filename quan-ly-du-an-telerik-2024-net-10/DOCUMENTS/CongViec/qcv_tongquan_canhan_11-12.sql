/* ============================================================================
   Tổng quan công việc «Của tôi» theo tháng (11/12/2026) — «Mô tả smartbee» 1.1 Tổng quan theo vai (cá nhân)
   Tab «Của tôi» màn Dashboard công việc (/DashBoardCongViec). Chỉ đọc; người = token (@iUserName).
   - Việc của tôi: NguoiThucHienId hoặc AssignTo = tài khoản; phạm vi tháng = còn mở và bắt đầu trước cuối tháng, hoặc hoàn thành trong tháng.
   - Giờ công chuẩn = số ngày T2–T6 trong tháng × 8 (Thứ 7 / CN nghỉ); giờ đã ghi = DUAN_QUANLYCONGVIEC_CHITIET do tôi ghi (trừ giờ bị trả lại);
     tăng thêm = phần vượt chuẩn; bình quân phòng = trung bình giờ đã ghi của người cùng phòng có ghi giờ trong tháng.
   - Công chuẩn theo khối lượng (DUAN_CONGVIEC_KHOILUONG, tệp qcv_khoiluong_baocao_11-12.sql) nếu có.
   ĐÃ CHẠY: DEV 11/12/2026 ✓ (bản 2 11/12: tăng thêm = giờ OT; bản 3: ước tính tiền OT)  ·  PROD 11/12/2026 ✓ (md5 khớp)
   Bản 4 (11/12 khuya, chủ dự án «thiết kế phải theo cấu trúc như link gửi, thành phần đầy đủ như thiết kế» — hình 1.1.1 Tổng quan Cá nhân):
     + đầu trang: chức vụ, phòng, ảnh đại diện, kỳ (đầu tháng → hôm nay / cuối tháng), giờ chuẩn TRONG KỲ, giờ thường (công chuẩn đạt), bình quân phòng 3 chỉ số
     + bộ 3 «Công việc của tôi» (bảng có tab), bộ 4 «Giờ công theo ngày» (chuẩn 8h T2–T6 / thực hiện). Thêm cột / bộ kết quả, không đổi cột cũ.
     Bản 4: DEV ✓ 11/12 · PROD 11/12 ✓ (md5 khớp 0C9F7CC5)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TongQuan_CaNhan;
   Bản 5 (11/12 khuya, chủ dự án «kiểm tra lại dashboardcongviec: cách tính số liệu không đúng công thức kpi và file mô tả» → «Theo file mô tả»):
     giờ chỉ tính VIỆC CẤP LÁ (việc chính có việc con không tính giờ — file mô tả mục 3, như sp_DIEMTHANG_Tinh $.laOnly);
     ngày làm việc / giờ chuẩn theo lịch công ty dbo.fn_CC_CongTy_LichNgay (bỏ Thứ 7, CN, ngày lễ). Điểm / giờ KPI: FE gọi DtApi cua-toi (bộ tính KPI).
     Bản 5: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_CaNhan
    @iUserName varchar(256), @iThang date = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @dau date = DATEFROMPARTS(YEAR(ISNULL(@iThang, GETDATE())), MONTH(ISNULL(@iThang, GETDATE())), 1);
    DECLARE @cuoi date = EOMONTH(@dau), @nay date = CAST(GETDATE() AS date);
    DECLARE @me uniqueidentifier, @pb uniqueidentifier, @ten nvarchar(256), @ns uniqueidentifier, @cvTk uniqueidentifier, @anh nvarchar(500);
    SELECT TOP 1 @me = Id, @pb = PhongBanId, @ten = Ten, @ns = NhanSuId, @cvTk = ChucVuID, @anh = NULLIF(AnhDaiDien, N'') FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 50421, N'Không tìm thấy tài khoản.', 1;

    DECLARE @ngayLam int = (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @dau, @cuoi) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @dau) d FROM sys.all_objects) n
                            WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(n.d) lch WHERE lch.HeSo = 0));
    /* bản 4: kỳ = đầu tháng → hôm nay (tháng đang chạy) / cuối tháng (tháng đã qua); tháng tương lai → cả tháng */
    DECLARE @den date = CASE WHEN @nay BETWEEN @dau AND @cuoi THEN @nay ELSE @cuoi END;
    SELECT TOP (DATEDIFF(DAY, @dau, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @dau) Ngay INTO #ngay FROM sys.all_objects;
    DECLARE @ngayLamKy int = (SELECT COUNT(*) FROM #ngay WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(Ngay) lch WHERE lch.HeSo = 0));
    DECLARE @chucVu nvarchar(256), @phong nvarchar(256);
    SELECT @chucVu = cv.TenChucVu, @anh = ISNULL(@anh, NULLIF(n.HinhAnh, N'')) FROM (SELECT 1 x) z
        LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = @ns LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ISNULL(n.ChucVuId, @cvTk);
    SELECT @phong = TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @pb;

    SELECT c.Id, c.DuAnId, c.TrangThaiId, c.DuKienDenNgay, c.NgayHoanThanh, c.GioCongDuKien, k.KhoiLuongKH * k.GioMoiDonVi GioChuanKL,
           c.TenCongViec, c.TienDo
    INTO #v
    FROM dbo.DUAN_QUANLYCONGVIEC c
    LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = c.Id
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND (c.NguoiThucHienId = @me OR c.AssignTo = @me)
      AND ((ISNULL(c.TrangThaiId, 0) <> 6 AND ISNULL(CAST(c.DuKienTuNgay AS date), @dau) <= @cuoi)
        OR (c.TrangThaiId = 6 AND CAST(c.NgayHoanThanh AS date) BETWEEN @dau AND @cuoi));

    SELECT ct.CongViecId, ct.SoGioCong, ct.IsOT, ct.DuyetGio, ct.NguoiTao
    INTO #g
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0)
      AND CAST(ct.NgayHoanThanh AS date) BETWEEN @dau AND @cuoi;

    DECLARE @gioToi decimal(9,2) = ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName), 0);
    DECLARE @bq decimal(9,2) = (SELECT AVG(t.Gio) FROM (SELECT g.NguoiTao, SUM(g.SoGioCong) Gio FROM #g g JOIN dbo.TAIKHOAN tk ON tk.UserName = g.NguoiTao
                                  WHERE @pb IS NOT NULL AND tk.PhongBanId = @pb AND ISNULL(tk.IsDeleted, 0) = 0 GROUP BY g.NguoiTao) t);

    /* bản 4: bình quân phòng theo 3 chỉ số của hình mẫu (người cùng phòng có ghi giờ trong kỳ) */
    DECLARE @bqThuong decimal(9,2), @bqOT decimal(9,2), @bqTong decimal(9,2);
    SELECT @bqThuong = AVG(t.Thuong), @bqOT = AVG(t.OT), @bqTong = AVG(t.Tong)
    FROM (SELECT g.NguoiTao, SUM(CASE WHEN ISNULL(g.IsOT, 0) = 0 THEN g.SoGioCong ELSE 0 END) Thuong, SUM(CASE WHEN g.IsOT = 1 THEN g.SoGioCong ELSE 0 END) OT, SUM(g.SoGioCong) Tong
          FROM #g g JOIN dbo.TAIKHOAN tk ON tk.UserName = g.NguoiTao
          WHERE @pb IS NOT NULL AND tk.PhongBanId = @pb AND ISNULL(tk.IsDeleted, 0) = 0 GROUP BY g.NguoiTao) t;

    DECLARE @dgOT decimal(18,0) = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(GiaTri, '$.DonGia') AS decimal(18,0)) FROM dbo.HT_CAUHINH_CHUNG
                                         WHERE Khoa = 'QCV_OT_UOCTINH' AND ISJSON(GiaTri) = 1), 80000);
    /* 1. thẻ số + giờ */
    SELECT @ten Ten, @dau Thang,
           COUNT(*) Tong,
           SUM(CASE WHEN v.TrangThaiId = 6 THEN 1 ELSE 0 END) HoanThanh,
           SUM(CASE WHEN v.TrangThaiId = 6 AND (v.DuKienDenNgay IS NULL OR CAST(v.NgayHoanThanh AS date) <= CAST(v.DuKienDenNgay AS date)) THEN 1 ELSE 0 END) DungHan,
           SUM(CASE WHEN v.TrangThaiId IN (1, 2, 3, 5) THEN 1 ELSE 0 END) DangLam,
           SUM(CASE WHEN v.TrangThaiId = 4 THEN 1 ELSE 0 END) ChoXacNhan,
           SUM(CASE WHEN ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay THEN 1 ELSE 0 END) QuaHan,
           @ngayLam * 8 GioChuan, @gioToi GioDaGhi,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName AND DuyetGio = 1), 0) GioDaDuyet,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName AND IsOT = 1), 0) GioOT,
           -- 11/12/2026 chủ dự án: «tăng thêm chính là OT» → giờ tăng thêm = giờ OT đã khai trong công việc (IsOT = 1, cùng nguồn Sổ lương / duyệt tăng ca)
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName AND IsOT = 1), 0) GioTangThem,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName AND IsOT = 1 AND DuyetGio = 1), 0) GioTangThemDaDuyet,
           -- 11/12/2026 chủ dự án: 80.000 đ/giờ = ƯỚC TÍNH tiền OT (không phải thưởng riêng; số chính thức ở Sổ lương).
           -- Đơn giá đổi ở HT_CAUHINH_CHUNG Khoa 'QCV_OT_UOCTINH' {"DonGia": …}; thiếu dòng = 80.000
           @dgOT DonGiaOTUocTinh,
           @bq BinhQuanPhong,
           CAST(SUM(ISNULL(v.GioChuanKL, 0)) AS decimal(9,2)) GioChuanKhoiLuong,
           -- bản 4
           @chucVu ChucVu, @phong PhongBan, REPLACE(@anh, '\', '/') AnhDaiDien, @dau TuNgay, @den DenNgay, @ngayLamKy * 8 GioChuanKy,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName AND ISNULL(IsOT, 0) = 0), 0) GioThuong,
           @bqThuong BqGioThuong, @bqOT BqGioTangThem, @bqTong BqGioTong
    FROM #v v;

    /* 2. theo dự án */
    SELECT CAST(v.DuAnId AS varchar(36)) DuAnId, ISNULL(d.TenDuAn, N'Không thuộc dự án') TenDuAn, d.MaDuAn,
           COUNT(*) SoViec, SUM(CASE WHEN v.TrangThaiId = 6 THEN 1 ELSE 0 END) HoanThanh,
           SUM(CASE WHEN ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay THEN 1 ELSE 0 END) QuaHan,
           CAST(SUM(ISNULL(v.GioChuanKL, v.GioCongDuKien)) AS decimal(9,2)) GioKH,
           CAST(ISNULL((SELECT SUM(g.SoGioCong) FROM #g g JOIN #v v2 ON v2.Id = g.CongViecId WHERE g.NguoiTao = @iUserName AND ISNULL(v2.DuAnId, '00000000-0000-0000-0000-000000000000') = ISNULL(v.DuAnId, '00000000-0000-0000-0000-000000000000')), 0) AS decimal(9,2)) GioDaGhi
    FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId
    GROUP BY v.DuAnId, d.TenDuAn, d.MaDuAn
    ORDER BY COUNT(*) DESC;

    /* 3. bản 4 — Công việc của tôi (bảng có tab Tất cả / Đang làm / Hoàn thành / Quá hạn): quá hạn trước, rồi theo hạn */
    SELECT CAST(v.Id AS varchar(36)) Id, v.TenCongViec, d.MaDuAn, d.TenDuAn, v.DuKienDenNgay HanHoanThanh, v.NgayHoanThanh,
           CASE WHEN v.TrangThaiId = 6 THEN 100 ELSE CAST(ISNULL(v.TienDo, 0) AS decimal(9,2)) END TienDo, v.TrangThaiId,
           CASE WHEN v.TrangThaiId = 6 THEN 'HT' WHEN CAST(v.DuKienDenNgay AS date) < @nay THEN 'QH' WHEN v.TrangThaiId = 4 THEN 'CHO' ELSE 'DL' END Nhom
    FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId
    ORDER BY CASE WHEN v.TrangThaiId <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay THEN 0 WHEN v.TrangThaiId = 6 THEN 2 ELSE 1 END, v.DuKienDenNgay;

    /* 4. bản 4 — Giờ công theo ngày trong kỳ: chuẩn 8h ngày T2–T6, thực hiện = giờ tôi ghi (gồm OT) */
    SELECT n.Ngay, CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(n.Ngay) lch WHERE lch.HeSo = 0) THEN 8 ELSE 0 END GioChuan,
           ISNULL((SELECT SUM(ct.SoGioCong) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0)
                   AND ct.NguoiTao = @iUserName AND CAST(ct.NgayHoanThanh AS date) = n.Ngay), 0) GioThucHien
    FROM #ngay n ORDER BY n.Ngay;
END
GO
