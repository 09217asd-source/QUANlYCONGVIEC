/* =====================================================================================================
   «Giao việc» — màn mới theo «Mô tả smartbee» mục 1.3 (12/12/2026, chủ dự án «Viết chức năng mới và cập nhật lại menu;
   chức năng cũ đặt tên khác: Xử lý công việc»). Quản lý giao cho cấp dưới các việc ĐÃ LẬP KẾ HOẠCH ở thông tin dự án.
   ĐÃ CHẠY: DEV 12/12/2026 ✓ · PROD 12/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 sp_QCV_GiaoViec EEEF0954 = DEV; sao lưu sp_QCV_KHOILUONG PROD trước khi chèn: _saoluu_sp_QCV_KHOILUONG_PROD_truoc_giaoviec_12-12.sql)

   dbo.sp_QCV_GiaoViec — CHỈ ĐỌC. Gọi qua sp_QCV_KHOILUONG (lệnh 'gv-ds', BE/endpoint /QuanLyCongViec/KhoiLuong sẵn có → không cần deploy BE).
     @iDuLieu {TuNgay, DenNgay}
     Bộ 0 Dau     : khoảng ngày, khả năng / người (ngày T2–T6 × 8h), cờ thẩm quyền giao việc (fn_QCV_CoThamQuyenGiaoViec)
     Bộ 1 DuAn    : dự án phụ trách = chưa kết thúc và (ceo / Ban Giám đốc → mọi dự án; còn lại fn_QCV_ChotKy_CoQuyen = chủ trì ·
                    người báo cáo · quản lý chấm công · QLDA khi dự án không ai phụ trách) và (có dự trù công việc hoặc có việc trong kỳ)
     Bộ 2 KeHoach : dòng kế hoạch = dự trù công việc (DUAN_KEHOACH_CHIPHI_DUTRU, bỏ khoản CHI PHÍ) qua fn_QCV_ChotKy_Tinh (cùng nguồn
                    Chốt việc định kỳ / Báo cáo nhanh); Công KH = SL KH × giờ / đơn vị (nhập giờ: 1; nhập khối lượng: 8 ÷ định mức ngày);
                    Đã giao = giờ các việc QLCV cùng dự án gắn mục (DUAN_CONGVIEC_KHOILUONG.DmCongViecId; việc chưa gắn mà TRÙNG TÊN
                    công việc danh mục cũng tính); Đã thực hiện = luỹ kế chấm công / báo cáo × giờ / đơn vị
     Bộ 3 Viec    : việc QLCV của các dự án trên, dự kiến giao nhau với kỳ hoặc còn mở mà đã quá hạn (thẻ số + bảng việc từng mục)
     Bộ 4 NhanSu  : người thực hiện các việc trên — giờ đã giao trong kỳ (mọi dự án, như lệnh khanang) / khả năng
   Không tạo quyền mới, không ghi dữ liệu. Idempotent (CREATE OR ALTER).
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_GiaoViec; + chạy lại khối sp_QCV_KHOILUONG bản trước (bỏ dòng 'gv-%').
   ===================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_GiaoViec
    @iUserName varchar(256), @iLenh varchar(20), @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @iLenh <> 'gv-ds' THROW 50480, N'Lệnh không hợp lệ.', 1;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 50481, N'Không tìm thấy tài khoản.', 1;
    DECLARE @nay date = CAST(GETDATE() AS date),
            @tu date = TRY_CAST(JSON_VALUE(@iDuLieu, '$.TuNgay') AS date),
            @den date = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DenNgay') AS date),
            @tat bit = CASE WHEN dbo.fn_HT_LaCeo(@iUserName) = 1 OR dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 THEN 1 ELSE 0 END;
    IF @tu IS NULL SET @tu = DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1);
    IF @den IS NULL OR @den < @tu SET @den = EOMONTH(@tu);
    IF DATEDIFF(DAY, @tu, @den) > 366 SET @den = DATEADD(DAY, 366, @tu);
    DECLARE @ngayLam int = (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) d FROM sys.all_objects a CROSS JOIN (SELECT TOP 2 1 x FROM sys.all_objects) b) n
                            WHERE (DATEDIFF(DAY, '19000101', n.d) % 7) < 5);   -- 1900-01-01 là Thứ 2; T7 / CN nghỉ

    /* dự án phụ trách */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.TrangThaiDuAnId, d.NguoiChuTriId,
           CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = d.Id) THEN 1 ELSE 0 END AS bit) CoKeHoach
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND NOT (ISNULL(d.TrangThaiDuAnId, 0) = 6 OR ((d.TrangThaiDuAnId IS NULL OR d.TrangThaiDuAnId < 1 OR d.TrangThaiDuAnId > 7) AND ISNULL(d.IsActived, 0) = 0))
      AND (@tat = 1 OR dbo.fn_QCV_ChotKy_CoQuyen(d.Id, @iUserName) = 1);

    /* việc QLCV của các dự án đó trong kỳ (hoặc còn mở mà đã quá hạn) */
    SELECT c.Id, c.DuAnId, c.TenCongViec, ISNULL(c.NguoiThucHienId, c.AssignTo) NguoiId, c.TrangThaiId, c.DuKienTuNgay, c.DuKienDenNgay,
           CAST(ISNULL(c.GioCongDuKien, 0) AS float) GioDuKien, c.TienDo, c.NgayHoanThanh, c.IsXacNhan, c.ParentId,
           kl.DmCongViecId, CAST(kl.KhoiLuongKH * kl.GioMoiDonVi AS float) GioChuan
    INTO #v
    FROM dbo.DUAN_QUANLYCONGVIEC c
    JOIN #da a ON a.Id = c.DuAnId
    LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG kl ON kl.CongViecId = c.Id
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.NguoiThucHienId, c.AssignTo) IS NOT NULL
      AND (    (CAST(ISNULL(c.DuKienTuNgay, c.NgayTao) AS date) <= @den AND CAST(ISNULL(c.DuKienDenNgay, ISNULL(c.DuKienTuNgay, c.NgayTao)) AS date) >= @tu)
           OR (ISNULL(c.TrangThaiId, 0) <> 6 AND CAST(c.DuKienDenNgay AS date) < @tu));

    /* dòng kế hoạch (dự trù công việc) */
    SELECT a.Id DuAnId, t.DmCongViecId, t.Ma, t.TenGoi, t.DonVi, t.KhoiLuongKH, t.LuyKe,
           CAST(CASE WHEN x.Nhap = 'GIO' THEN 1.0 WHEN dm.DonVi > 0 THEN 8.0 / dm.DonVi END AS float) GioMoiDonVi
    INTO #kh
    FROM #da a
    CROSS APPLY dbo.fn_QCV_ChotKy_Tinh(a.Id, ISNULL(a.BatDau, '20000101'), @nay) t
    JOIN dbo.DM_CONGVIEC dm ON dm.Id = t.DmCongViecId
    CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(t.DmCongViecId) x
    WHERE a.CoKeHoach = 1;

    /* việc chưa gắn mục mà trùng tên công việc danh mục của kế hoạch dự án → coi như giao theo mục đó */
    UPDATE v SET DmCongViecId = k.DmCongViecId
    FROM #v v JOIN #kh k ON k.DuAnId = v.DuAnId AND LTRIM(RTRIM(v.TenCongViec)) = LTRIM(RTRIM(k.TenGoi)) COLLATE Latin1_General_CI_AI
    WHERE v.DmCongViecId IS NULL;

    /* đã giao theo mục: mọi việc của dự án gắn mục (không chỉ việc trong kỳ) */
    SELECT c.DuAnId, ISNULL(kl.DmCongViecId, k2.DmCongViecId) DmCongViecId,
           SUM(CASE WHEN kl.KhoiLuongKH > 0 AND kl.GioMoiDonVi > 0 THEN kl.KhoiLuongKH * kl.GioMoiDonVi ELSE ISNULL(c.GioCongDuKien, 0) END) GioGiao,
           COUNT(*) SoViec, MAX(CAST(c.DuKienDenNgay AS date)) Han,
           SUM(CASE WHEN ISNULL(c.TrangThaiId, 0) <> 6 AND CAST(c.DuKienDenNgay AS date) < @nay THEN 1 ELSE 0 END) QuaHan,
           SUM(CASE WHEN c.TrangThaiId = 6 THEN 1 ELSE 0 END) Xong
    INTO #giao
    FROM dbo.DUAN_QUANLYCONGVIEC c
    JOIN #da a ON a.Id = c.DuAnId AND a.CoKeHoach = 1
    LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG kl ON kl.CongViecId = c.Id
    OUTER APPLY (SELECT TOP 1 k.DmCongViecId FROM #kh k WHERE kl.DmCongViecId IS NULL AND k.DuAnId = c.DuAnId
                 AND LTRIM(RTRIM(c.TenCongViec)) = LTRIM(RTRIM(k.TenGoi)) COLLATE Latin1_General_CI_AI) k2
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.NguoiThucHienId, c.AssignTo) IS NOT NULL AND ISNULL(kl.DmCongViecId, k2.DmCongViecId) IS NOT NULL
    GROUP BY c.DuAnId, ISNULL(kl.DmCongViecId, k2.DmCongViecId);

    /* 0 Đầu */
    SELECT @tu TuNgay, @den DenNgay, @ngayLam * 8 KhaNang, @nay HomNay, @tat ToanCongTy, dbo.fn_QCV_CoThamQuyenGiaoViec(@me) CoThamQuyen;

    /* 1 Dự án (chỉ dự án có kế hoạch hoặc có việc trong kỳ) */
    SELECT CAST(a.Id AS varchar(36)) Id, a.MaDuAn, a.TenDuAn, a.TrangThaiDuAnId,
           CASE a.TrangThaiDuAnId WHEN 1 THEN N'Đang lập hồ sơ' WHEN 2 THEN N'Đang triển khai' WHEN 3 THEN N'Đang bảo hành' WHEN 4 THEN N'Đang duy trì'
                WHEN 5 THEN N'Quá hạn' WHEN 7 THEN N'Chưa xác định thời gian' ELSE N'Đang triển khai' END TenTrangThai,
           LTRIM(CONCAT(ct.HoLot, N' ', ct.Ten)) ChuTri, a.BatDau, a.KetThuc, a.CoKeHoach,
           CAST(CASE WHEN a.NguoiChuTriId = @me THEN 1 ELSE 0 END AS bit) LaChuTri
    FROM #da a LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = a.NguoiChuTriId
    WHERE (a.CoKeHoach = 1 OR EXISTS (SELECT 1 FROM #v v WHERE v.DuAnId = a.Id))
    ORDER BY a.CoKeHoach DESC, a.TenDuAn;

    /* 2 Dòng kế hoạch */
    SELECT CAST(k.DuAnId AS varchar(36)) DuAnId, CAST(k.DmCongViecId AS varchar(36)) DmCongViecId, k.Ma, k.TenGoi, k.DonVi,
           k.KhoiLuongKH SlKh, k.GioMoiDonVi,
           CAST(k.KhoiLuongKH * k.GioMoiDonVi AS decimal(18,2)) CongKh,
           CAST(ISNULL(g.GioGiao, 0) AS decimal(18,2)) DaGiao,
           CAST(k.LuyKe * ISNULL(k.GioMoiDonVi, 0) AS decimal(18,2)) DaThucHien,
           k.LuyKe,
           CAST(CASE WHEN k.KhoiLuongKH > 0 THEN k.LuyKe * 100.0 / k.KhoiLuongKH END AS decimal(9,1)) TienDo,
           ISNULL(g.Han, a.KetThuc) Han, ISNULL(g.SoViec, 0) SoViec, ISNULL(g.QuaHan, 0) SoQuaHan, ISNULL(g.Xong, 0) SoXong,
           CASE WHEN k.KhoiLuongKH > 0 AND k.LuyKe + 0.0005 >= k.KhoiLuongKH THEN 'HT'
                WHEN ISNULL(g.QuaHan, 0) > 0 OR (ISNULL(g.Han, a.KetThuc) < @nay) THEN 'QH'
                WHEN ISNULL(g.SoViec, 0) > 0 OR k.LuyKe > 0 THEN 'DL'
                ELSE 'CHUA' END TrangThai
    FROM #kh k JOIN #da a ON a.Id = k.DuAnId
    LEFT JOIN #giao g ON g.DuAnId = k.DuAnId AND g.DmCongViecId = k.DmCongViecId
    ORDER BY k.DuAnId, k.Ma, k.TenGoi;

    /* 3 Việc trong kỳ */
    SELECT CAST(v.Id AS varchar(36)) Id, CAST(v.DuAnId AS varchar(36)) DuAnId, CAST(v.DmCongViecId AS varchar(36)) DmCongViecId, v.TenCongViec,
           CAST(v.NguoiId AS varchar(36)) NguoiId, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) NguoiThucHien, v.TrangThaiId,
           v.DuKienTuNgay, v.DuKienDenNgay, v.GioDuKien, v.GioChuan, v.TienDo, v.NgayHoanThanh,
           CAST(CASE WHEN ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay THEN 1 ELSE 0 END AS bit) QuaHan
    FROM #v v LEFT JOIN dbo.TAIKHOAN t ON t.Id = v.NguoiId
    ORDER BY v.DuKienDenNgay;

    /* 4 Khả năng phân bổ nhân sự — giờ dự kiến các việc chưa xong (mọi dự án) chia đều theo ngày, phần rơi vào kỳ */
    SELECT CAST(t.Id AS varchar(36)) NguoiId, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, t.Ten,
           REPLACE(NULLIF(t.AnhDaiDien, N''), '\', '/') AnhDaiDien, pb.TenGoi PhongBan, @ngayLam * 8 KhaNang,
           CAST(ISNULL(SUM(CASE WHEN c.Id IS NULL THEN 0 ELSE c.GioCongDuKien * (DATEDIFF(DAY, CASE WHEN CAST(c.DuKienTuNgay AS date) > @tu THEN CAST(c.DuKienTuNgay AS date) ELSE @tu END,
                CASE WHEN CAST(c.DuKienDenNgay AS date) < @den THEN CAST(c.DuKienDenNgay AS date) ELSE @den END) + 1) * 1.0
                / (DATEDIFF(DAY, CAST(c.DuKienTuNgay AS date), CAST(c.DuKienDenNgay AS date)) + 1) END), 0) AS decimal(9,1)) DaGiao,
           COUNT(c.Id) SoViec
    FROM (SELECT DISTINCT NguoiId FROM #v) n
    JOIN dbo.TAIKHOAN t ON t.Id = n.NguoiId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
    LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.NguoiThucHienId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6
         AND c.GioCongDuKien > 0 AND c.DuKienTuNgay IS NOT NULL AND c.DuKienDenNgay IS NOT NULL AND c.DuKienDenNgay >= c.DuKienTuNgay
         AND CAST(c.DuKienTuNgay AS date) <= @den AND CAST(c.DuKienDenNgay AS date) >= @tu
    GROUP BY t.Id, t.HoLot, t.Ten, t.AnhDaiDien, pb.TenGoi;
END
GO

/* sp_QCV_KHOILUONG: chèn MỘT dòng chuyển lệnh 'gv-%' vào định nghĩa ĐANG CHẠY (không ghi đè dòng phiên khác thêm, vd 'gvm-%' popup Giao việc mới).
   Idempotent: đã có dòng thì bỏ qua. Chèn ngay sau dòng 'bcn-%'. */
DECLARE @d nvarchar(max) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_QCV_KHOILUONG')),
        @moc nvarchar(200) = N'IF @iLenh LIKE ''bcn-%'' BEGIN EXEC dbo.sp_DUAN_BaoCaoNhanh @iUserName, @iLenh, @iCongViecId, @iDuLieu; RETURN; END',
        @them nvarchar(400) = NCHAR(13) + NCHAR(10) + N'    /* 12/12/2026: màn «Giao việc» (Mô tả smartbee 1.3) — chỉ đọc, quyền theo dự án phụ trách trong sp_QCV_GiaoViec */'
                            + NCHAR(13) + NCHAR(10) + N'    IF @iLenh LIKE ''gv-%'' BEGIN EXEC dbo.sp_QCV_GiaoViec @iUserName, @iLenh, @iDuLieu; RETURN; END';
IF @d IS NULL THROW 50490, N'Chưa có sp_QCV_KHOILUONG.', 1;
IF CHARINDEX(N'''gv-%''', @d) = 0
BEGIN
    IF CHARINDEX(@moc, @d) = 0 THROW 50491, N'Không thấy dòng bcn-% để chèn sau — kiểm tra định nghĩa sp_QCV_KHOILUONG.', 1;
    SET @d = STUFF(@d, CHARINDEX(@moc, @d) + LEN(@moc), 0, @them);
    SET @d = STUFF(@d, PATINDEX(N'%CREATE%PROCEDURE%', @d), CHARINDEX(N'PROCEDURE', @d) + 9 - PATINDEX(N'%CREATE%PROCEDURE%', @d), N'CREATE OR ALTER PROCEDURE');
    EXEC (@d);
END
GO
