/* sp_QCV_TongQuan_CaNhan — 11/12 khuya (chủ dự án: tab «Của tôi» «không cân đối», tên hiện «Hiền» / chữ tắt «HI»):
   đầu thẻ lấy họ tên + phòng ban từ hồ sơ nhân sự (THONGTINNHANSU) như sp_QCV_TongQuan_Phong; không có hồ sơ thì giữ TAIKHOAN.Ten / PhongBanId.
   Sinh từ định nghĩa PROD đang chạy. Sao lưu: _saoluu_sp_QCV_TongQuan_CaNhan_truoc_hoten_11-12.sql.
   Đã chạy: DEV 11/12 · PROD (chờ duyệt). */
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
    SELECT @chucVu = cv.TenChucVu, @anh = ISNULL(@anh, NULLIF(n.HinhAnh, N'')),
           @ten = ISNULL(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), @ten), @pb = ISNULL(n.PhongBanId, @pb)   -- 11/12 khuya: họ tên + phòng ban theo hồ sơ NS (như thẻ Trưởng phòng)
    FROM (SELECT 1 x) z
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
    /* bản 6: phần giờ duyệt chia đều (đặc tả mục 4) — của tôi theo ngày + của người cùng phòng */
    SELECT TaiKhoanId, Ngay, SUM(Gio) Gio INTO #gd FROM dbo.fn_QCV_GioDuyetChiaNgay(@dau, @cuoi) GROUP BY TaiKhoanId, Ngay;
    DECLARE @gioDuyet decimal(9,2) = ISNULL((SELECT SUM(Gio) FROM #gd WHERE TaiKhoanId = @me), 0);
    SELECT tk.Id, ISNULL(x.Thuong, 0) + ISNULL(y.Gio, 0) Thuong, ISNULL(x.OT, 0) OT, ISNULL(x.Thuong, 0) + ISNULL(x.OT, 0) + ISNULL(y.Gio, 0) Tong INTO #pb
    FROM dbo.TAIKHOAN tk
    LEFT JOIN (SELECT NguoiTao, SUM(CASE WHEN ISNULL(IsOT, 0) = 0 THEN SoGioCong ELSE 0 END) Thuong, SUM(CASE WHEN IsOT = 1 THEN SoGioCong ELSE 0 END) OT FROM #g GROUP BY NguoiTao) x ON x.NguoiTao = tk.UserName
    LEFT JOIN (SELECT TaiKhoanId, SUM(Gio) Gio FROM #gd GROUP BY TaiKhoanId) y ON y.TaiKhoanId = tk.Id
    WHERE @pb IS NOT NULL AND tk.PhongBanId = @pb AND ISNULL(tk.IsDeleted, 0) = 0 AND (x.NguoiTao IS NOT NULL OR y.TaiKhoanId IS NOT NULL);
    DECLARE @bq decimal(9,2) = (SELECT AVG(Tong) FROM #pb);   -- bản 6: gồm giờ duyệt chia

    /* bản 4: bình quân phòng theo 3 chỉ số của hình mẫu (người cùng phòng có ghi giờ trong kỳ) */
    DECLARE @bqThuong decimal(9,2), @bqOT decimal(9,2), @bqTong decimal(9,2);
    SELECT @bqThuong = AVG(Thuong), @bqOT = AVG(OT), @bqTong = AVG(Tong) FROM #pb;   -- bản 6: người cùng phòng có giờ tự làm hoặc giờ duyệt chia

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
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName AND ISNULL(IsOT, 0) = 0), 0) + @gioDuyet GioThuong,   -- bản 6: + giờ duyệt chia
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE NguoiTao = @iUserName AND ISNULL(IsOT, 0) = 0), 0) GioTuLam, @gioDuyet GioDuyetChia,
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
                   AND ct.NguoiTao = @iUserName AND CAST(ct.NgayHoanThanh AS date) = n.Ngay), 0) + ISNULL((SELECT SUM(Gio) FROM #gd WHERE TaiKhoanId = @me AND Ngay = n.Ngay), 0) GioThucHien,
           CAST(ISNULL((SELECT SUM(Gio) FROM #gd WHERE TaiKhoanId = @me AND Ngay = n.Ngay), 0) AS decimal(9,2)) GioDuyet   -- bản 6: thực hiện = tự làm + duyệt chia
    FROM #ngay n ORDER BY n.Ngay;
END

GO
