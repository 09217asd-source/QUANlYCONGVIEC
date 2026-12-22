/* ============================================================================
   Dashboard công việc — giờ theo người theo đặc tả giờ công (11/12/2026 tối, phiên thuvien-cv)
   Đặc tả ~/Documents/mau/new-cach tinh gio cong cho nhan vien.md mục 4: giờ ngày = giờ tự làm + Σ (giờ việc được duyệt − giờ người duyệt tự làm) ÷ số người duyệt.
   Bộ tính KPI (sp_DIEMTHANG_Tinh, $.tichLuy.gioDuyet100) đã theo công thức này; Dashboard (6 SP sp_QCV_TongQuan_*) mới cộng giờ tự làm
   → trưởng phòng / quản lý chỉ duyệt hiện gần 0 giờ, «thiếu giờ», lệch khối KPI. Sửa: hàm chung dbo.fn_QCV_GioDuyetChiaNgay + 5 SP bản 6.
   Sinh bởi dashboard_giocong_duyetchia_11-12_sinh.py từ định nghĩa đang chạy (DEV = PROD md5 trước sửa: CaNhan 092E703E, Phong 435B532F,
   DuAn 39905D3D, CongTy FDEC5680, DonVi 34BFBC59).
   ĐÃ CHẠY: DEV ✓ 11/12 tối (md5: fn E3A1B11D→4BD7F201 sau khi ghi dòng này, CaNhan C18EF3C8, Phong A20879D1, DuAn 12D307DE, CongTy CA45FC53, DonVi 85ABEEB5) — chạy được cả 5 SP; PROD đối chiếu chỉ đọc T11: phần duyệt chia = GioDuyetTichLuy KPI đã lưu (vietlq 168, hieutc 113, sontc 52)  ·  PROD ✓ 11/12 tối (chủ dự án «Chạy PROD»; md5 6/6 DEV = PROD; vietlq T11: 0,75 tự làm + 168 duyệt chia = KPI 168, hieutc 4,2 + 113, sontc 0,17 + 52; công ty T11 GioDat 2.044,9h)
   Phục hồi: chạy lại 5 tệp _saoluu_sp_QCV_TongQuan_<ten>_truoc_duyetchia_11-12.sql cạnh tệp này + DROP FUNCTION dbo.fn_QCV_GioDuyetChiaNgay;
   ============================================================================ */
CREATE OR ALTER FUNCTION dbo.fn_QCV_GioDuyetChiaNgay (@Tu date, @Den date)
RETURNS TABLE
AS
/* Phần giờ duyệt chia đều theo người × ngày × dự án — CÙNG NGUỒN bộ tính KPI (sp_DIEMTHANG_Tinh @duyet100):
   dbo.fn_CV_GioDuyetBQNgayDuAn (việc cấp lá, ÷ số người duyệt, bỏ giờ người duyệt tự làm, tự duyệt không cộng, duyệt gộp việc chính chỉ việc con chưa duyệt),
   chỉ việc thuộc dự án, trần mỗi ngày = Cấu hình chung NHAC_THIEUGIO.GioNgayQuanLy → GioNgay → 8 (chia lại theo tỷ lệ khi vượt). */
RETURN
WITH tr AS (SELECT ISNULL(NULLIF((SELECT TOP (1) COALESCE(TRY_CAST(JSON_VALUE(GiaTri, '$.GioNgayQuanLy') AS decimal(9,2)), TRY_CAST(JSON_VALUE(GiaTri, '$.GioNgay') AS decimal(9,2)))
                                  FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHAC_THIEUGIO'), 0), 8) TranNgay),
     g AS (SELECT TaiKhoanId, Ngay, DuAnId, CAST(GioBQ AS decimal(12,4)) Gio FROM dbo.fn_CV_GioDuyetBQNgayDuAn(@Tu, @Den) WHERE DuAnId IS NOT NULL),
     t AS (SELECT TaiKhoanId, Ngay, SUM(Gio) Tong FROM g GROUP BY TaiKhoanId, Ngay)
SELECT g.TaiKhoanId, g.Ngay, g.DuAnId, CAST(g.Gio * CASE WHEN t.Tong > tr.TranNgay AND tr.TranNgay > 0 THEN tr.TranNgay / t.Tong ELSE 1 END AS decimal(12,4)) Gio
FROM g JOIN t ON t.TaiKhoanId = g.TaiKhoanId AND t.Ngay = g.Ngay CROSS JOIN tr;

GO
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
   Bản 6 (11/12 tối, «dashboardcongviec — kiểm tra lại … theo mô tả»): giờ THEO NGƯỜI = giờ tự làm + phần giờ duyệt chia đều (đặc tả mục 4, dbo.fn_QCV_GioDuyetChiaNgay
     = cùng nguồn + trần ngày bộ tính KPI sp_DIEMTHANG_Tinh); tổng giờ thực hiện luỹ kế của nhóm vẫn là giờ làm thật. Tệp DOCUMENTS/CongViec/dashboard_giocong_duyetchia_11-12.sql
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
    SELECT TOP 1 @me = Id, @ten = Ten, @pbMe = PhongBanId, @anh = NULLIF(AnhDaiDien, N'') FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 50483, N'Không tìm thấy tài khoản.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE NguoiQuanLyId = @me AND ISNULL(IsDeleted, 0) = 0) THROW 50484, N'Bạn chưa quản lý nhân viên nào.', 1;

    SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) Ngay INTO #ngay FROM sys.all_objects a CROSS JOIN sys.all_objects b;
    DECLARE @ngayLam int = (SELECT COUNT(*) FROM #ngay WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(Ngay) lch WHERE lch.HeSo = 0));

    SELECT a.Id, a.UserName, a.NhanSuId, ISNULL(NULLIF(a.Ten, N''), a.UserName) Ten, a.ChucVuID INTO #ns
    FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND (a.NguoiQuanLyId = @me OR a.Id = @me);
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
           @ten Ten, REPLACE(@anh, '\', '/') AnhDaiDien, (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @pbMe) PhongBan, N'Trưởng phòng' VaiTro,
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
