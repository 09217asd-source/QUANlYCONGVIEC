/* 01/12/2026 — TRUY VẾT / TRUY XUẤT THEO SỰ KIỆN NGÀY THAY ĐỔI
   1) sp_HR_BienDong_NhanSu (cầu nối bd-thang): mọi BIẾN ĐỘNG có hiệu lực trong kỳ + mọi lần SỬA dữ liệu đầu vào ghi trong kỳ:
      vào / nghỉ / chuyển công ty (đợt làm việc) · loại nhân viên · bậc lương, chức vụ, hệ số · chế độ lương E / cơm / xăng · đơn vị chi trả khác
      · mức lương cơ sở (toàn công ty) · vết hồ sơ (phòng ban, tài khoản…) · nhật ký sửa bảng tham số (ai sửa, trước → sau).
      → sheet «Biến động nhân sự» của Sổ lương.
   2) sp_HR_NhanSu_TaiNgay (cầu nối ns-taingay): ẢNH CHỤP mọi tham số tính lương của 1 nhân sự CÓ HIỆU LỰC TẠI NGÀY X
      (đợt làm việc, công ty, loại, chức vụ / bậc / hệ số, mức lương cơ sở, E / cơm / xăng, đơn vị chi trả, thâm niên).
      → tab «Lương hằng tháng» của hồ sơ (chọn ngày). PROD + DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_BienDong_NhanSu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT);
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 50601, N'Chọn kỳ (tháng/năm).', 1;
    DECLARE @Tu DATE = DATEFROMPARTS(@Nam, @Thang, 1); DECLARE @Den DATE = EOMONTH(@Tu); DECLARE @ym INT = @Nam * 100 + @Thang;
    DECLARE @ev TABLE (Ngay DATE, NhanSuId UNIQUEIDENTIFIER NULL, Nhom NVARCHAR(60), NoiDung NVARCHAR(1500), Nguon NVARCHAR(120), Nguoi NVARCHAR(256), LoaiSuKien VARCHAR(10));
    INSERT @ev SELECT d.TuNgay, d.NhanSuId, N'Đợt làm việc', N'Vào làm' + ISNULL(N' tại ' + LTRIM(RTRIM(v.TenGoi)), N'') + ISNULL(N' · ' + d.GhiChu, N''), d.Nguon, d.NguoiTao, 'HIEULUC'
    FROM dbo.HR_NHANSU_DOTLAMVIEC d LEFT JOIN dbo.DM_DONVI v ON v.Id = d.DonViId WHERE d.IsDeleted = 0 AND d.TuNgay BETWEEN @Tu AND @Den;
    INSERT @ev SELECT d.DenNgay, d.NhanSuId, N'Đợt làm việc', N'Nghỉ việc (ngày làm cuối)' + ISNULL(N' · ' + d.LyDoNghi, N''), d.Nguon, ISNULL(d.NguoiSua, d.NguoiTao), 'HIEULUC'
    FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.IsDeleted = 0 AND d.DenNgay BETWEEN @Tu AND @Den;
    INSERT @ev SELECT x.TuNgay, x.NhanSuId, N'Loại nhân viên',
        CASE x.LoaiNhanVienId WHEN 1 THEN N'Chính thức' WHEN 2 THEN N'Thử việc' WHEN 3 THEN N'Cộng tác viên' WHEN 4 THEN N'Tập sự' WHEN 5 THEN N'Thực tập' WHEN 6 THEN N'Không trả lương'
             WHEN 7 THEN N'Theo ngày' WHEN 8 THEN N'Khoán tháng' WHEN 9 THEN N'Thời vụ / khoán' ELSE N'?' END + ISNULL(N' · ' + x.GhiChu, N''), x.Nguon, x.NguoiTao, 'HIEULUC'
    FROM dbo.HR_NHANSU_DIENBIEN_LOAI x WHERE x.IsDeleted = 0 AND x.TuNgay BETWEEN @Tu AND @Den;
    INSERT @ev SELECT q.TuNgay, q.NhanSuId, N'Bậc lương / chức vụ',
        ISNULL(cv.TenChucVu + N' · ', N'') + ISNULL(N'bậc ' + q.BacLuongText + N' · ', N'') + N'hệ số ' + FORMAT(q.HeSoLuong, N'0.####') + ISNULL(N' × ' + FORMAT(q.MucLuongCoSo, N'#,##0') + N' = ' + FORMAT(q.MucLuongApDung, N'#,##0'), N''),
        N'Quá trình bậc lương', q.NguoiTao, 'HIEULUC'
    FROM dbo.HR_QUATRINH_BACLUONG q LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = q.ChucVuId WHERE ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay BETWEEN @Tu AND @Den;
    INSERT @ev SELECT t.TuNgay, t.NhanSuId, N'Chế độ lương',
        N'Lương CB (E) ' + ISNULL(FORMAT(t.LuongCB, N'#,##0'), N'—') + N' · cơm ' + ISNULL(FORMAT(t.MucComTruaNgay, N'#,##0'), N'—') + N'/ngày · xăng ' + ISNULL(FORMAT(t.TyLeXangXe * 100, N'0.#') + N'%', N'—') + ISNULL(N' · ' + t.GhiChu, N''),
        t.Nguon, ISNULL(t.NguoiSua, t.NguoiTao), 'HIEULUC'
    FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.TuNgay BETWEEN @Tu AND @Den;
    INSERT @ev SELECT DATEFROMPARTS(c.TuThang / 100, c.TuThang % 100, 1), c.NhanSuId, N'Đơn vị chi trả khác',
        N'Từ ' + RIGHT('0' + CAST(c.TuThang % 100 AS VARCHAR(2)), 2) + N'/' + CAST(c.TuThang / 100 AS VARCHAR(4)) + ISNULL(N' đến ' + RIGHT('0' + CAST(c.DenThang % 100 AS VARCHAR(2)), 2) + N'/' + CAST(c.DenThang / 100 AS VARCHAR(4)), N'') + N' do ' + ISNULL(LTRIM(RTRIM(v.TenGoi)), N'?') + N' chi trả' + ISNULL(N' · ' + c.GhiChu, N''),
        N'Đơn vị chi trả', c.NguoiTao, 'HIEULUC'
    FROM dbo.HR_LUONG_DONVI_CHITRA c LEFT JOIN dbo.DM_DONVI v ON v.Id = c.DonViId WHERE c.IsDeleted = 0 AND @ym BETWEEN c.TuThang AND ISNULL(c.DenThang, 999999) AND (c.TuThang = @ym OR c.DenThang = @ym);
    INSERT @ev SELECT m.TuNgay, NULL, N'Mức lương cơ sở', N'Mức lương cơ sở ' + FORMAT(m.MucLuongCoSo, N'#,##0') + ISNULL(N' · ' + m.CanCuPhapLy, N''), N'Toàn công ty', m.NguoiTao, 'HIEULUC'
    FROM dbo.HR_DM_MUCLUONG_COSO m WHERE ISNULL(m.IsDeleted, 0) = 0 AND m.TuNgay BETWEEN @Tu AND @Den;
    INSERT @ev SELECT l.NgayHieuLuc, l.NhanSuId, N'Hồ sơ', l.TenTruong + N': ' + ISNULL(l.HienThiCu, N'(trống)') + N' → ' + ISNULL(l.HienThiMoi, N'(trống)'), l.Nguon, l.NguoiSua, 'HIEULUC'
    FROM dbo.HR_NHANSU_LICHSU l WHERE l.Nguon <> N'khoitao' AND l.NgayHieuLuc BETWEEN @Tu AND @Den
      AND l.Truong NOT IN (N'LoaiNhanVienId', N'IsChamCong', N'NgayKetThucHopDong', N'IsActived');
    -- sửa dữ liệu đầu vào ghi trong kỳ (nhật ký trigger)
    INSERT @ev SELECT CAST(nk.LucSua AS DATE), nk.NhanSuId, N'Sửa dữ liệu',
        nk.TenBang + N': ' + CASE nk.HanhDong WHEN 'I' THEN N'thêm' WHEN 'U' THEN N'sửa' ELSE N'xoá' END + N' (lúc ' + CONVERT(NVARCHAR(16), nk.LucSua, 120) + N')',
        N'Nhật ký #' + CAST(nk.Id AS NVARCHAR(20)), nk.NguoiSua, 'SUA'
    FROM dbo.HR_NHATKY_THAMSO_LUONG nk WHERE nk.LucSua >= @Tu AND nk.LucSua < DATEADD(DAY, 1, @Den);
    SELECT (SELECT Nam = @Nam, Thang = @Thang,
        Dong = JSON_QUERY(ISNULL((SELECT Ngay = CONVERT(VARCHAR(10), e.Ngay, 23), e.NhanSuId, HoTen = ISNULL(n.HoTen, N'(Toàn công ty)'), n.MaNhanSu, e.Nhom, e.NoiDung, e.Nguon, e.Nguoi, e.LoaiSuKien
             FROM @ev e LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = e.NhanSuId ORDER BY e.Ngay, ISNULL(n.ThuTu, 1000000), n.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_TaiNgay
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Ns UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER), @Ngay DATE = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Ngay') AS DATE), CAST(GETDATE() AS DATE));
    DECLARE @ym INT = YEAR(@Ngay) * 100 + MONTH(@Ngay);
    SELECT (SELECT NhanSuId = @Ns, Ngay = CONVERT(VARCHAR(10), @Ngay, 23), n.HoTen, n.MaNhanSu,
        DangLam = lk.CoLam, DotTu = CONVERT(VARCHAR(10), lk.TuNgay, 23), DotDen = CONVERT(VARCHAR(10), lk.DenNgay, 23),
        CongTy = (SELECT LTRIM(RTRIM(v.TenGoi)) FROM dbo.DM_DONVI v WHERE v.Id = lk.DonViId),
        LoaiNhanVienId = lt.LoaiNhanVienId,
        TenLoai = CASE lt.LoaiNhanVienId WHEN 1 THEN N'Chính thức' WHEN 2 THEN N'Thử việc' WHEN 3 THEN N'Cộng tác viên' WHEN 4 THEN N'Tập sự' WHEN 5 THEN N'Thực tập' WHEN 6 THEN N'Không trả lương'
                       WHEN 7 THEN N'Theo ngày' WHEN 8 THEN N'Khoán tháng' WHEN 9 THEN N'Thời vụ / khoán' END,
        ChamCong = lt.IsChamCong,
        ChucVu = (SELECT TOP 1 cv.TenChucVu FROM dbo.HR_QUATRINH_BACLUONG q LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = q.ChucVuId WHERE q.NhanSuId = @Ns AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay <= @Ngay ORDER BY q.TuNgay DESC, q.NgayTao DESC),
        Bac = (SELECT TOP 1 q.BacLuongText FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = @Ns AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay <= @Ngay ORDER BY q.TuNgay DESC, q.NgayTao DESC),
        HeSo = (SELECT TOP 1 q.HeSoLuong FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = @Ns AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay <= @Ngay ORDER BY q.TuNgay DESC, q.NgayTao DESC),
        Lmin = (SELECT TOP 1 m.MucLuongCoSo FROM dbo.HR_DM_MUCLUONG_COSO m WHERE ISNULL(m.IsDeleted, 0) = 0 AND m.TuNgay <= @Ngay AND (m.DenNgay IS NULL OR m.DenNgay >= @Ngay) ORDER BY m.TuNgay DESC),
        LuongCB = ts.LuongCB, ComNgay = ts.MucComTruaNgay, TyLeXang = ts.TyLeXangXe, CheDoTu = CONVERT(VARCHAR(10), ts.TuNgay, 23),
        DonViChiTra = (SELECT TOP 1 LTRIM(RTRIM(v.TenGoi)) FROM dbo.HR_LUONG_DONVI_CHITRA c JOIN dbo.DM_DONVI v ON v.Id = c.DonViId WHERE c.NhanSuId = @Ns AND c.IsDeleted = 0 AND @ym BETWEEN c.TuThang AND ISNULL(c.DenThang, 999999)),
        ThamNienThang = (SELECT t.ThamNienThang FROM dbo.fn_HR_NhanSu_ThamNienThang(@Ns, @Ngay) t),
        PhongBanHienTai = (SELECT pb.TenGoi FROM dbo.DM_PHONGBAN pb WHERE pb.Id = n.PhongBanId),
        PhongBanTaiNgay = COALESCE((SELECT TOP 1 l.HienThiMoi FROM dbo.HR_NHANSU_LICHSU l WHERE l.NhanSuId = @Ns AND l.Truong = N'PhongBanId' AND l.NgayHieuLuc <= @Ngay ORDER BY l.NgayHieuLuc DESC, l.Id DESC),
                                   (SELECT pb.TenGoi FROM dbo.DM_PHONGBAN pb WHERE pb.Id = n.PhongBanId)),
        SoTaiKhoanTaiNgay = COALESCE((SELECT TOP 1 l.HienThiMoi FROM dbo.HR_NHANSU_LICHSU l WHERE l.NhanSuId = @Ns AND l.Truong = N'SoTaiKhoan' AND l.NgayHieuLuc <= @Ngay ORDER BY l.NgayHieuLuc DESC, l.Id DESC), n.SoTaiKhoan)
        FROM dbo.THONGTINNHANSU n
        CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @Ngay, @Ngay) lk
        OUTER APPLY (SELECT TOP 1 x.LoaiNhanVienId, x.IsChamCong FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @Ngay) x) lt
        OUTER APPLY (SELECT TOP 1 t.* FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = n.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.TuNgay <= @Ngay ORDER BY t.TuNgay DESC) ts
        WHERE n.Id = @Ns
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO
