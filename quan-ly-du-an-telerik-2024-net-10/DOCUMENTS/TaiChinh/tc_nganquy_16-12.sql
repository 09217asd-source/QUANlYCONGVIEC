/* 16/12/2026 — «Thu – Chi (New)» (/QuanLyThu/ThuChiMoi), chủ dự án «Thêm chức năng mới … làm như các tập đoàn lớn».
   sp_TC_NganQuy: CHỈ ĐỌC, dòng tiền cho tab «Dòng tiền». Không bảng mới, không ghi gì.
     @iLenh 'dongtien' {Nam}: { Thang:[{Thang, Thu, Chi}], Tuan:[{Tuan, TuNgay, DenNgay, ThuDuKien, ChiDuKien}], QuaHanThu, ChoChi, ChoDuyet }
       Thu thực   = đợt thanh toán hợp đồng đã thu (DUAN_QUANLYDUAN_DOTTHANHTOAN.DaThanhToan, NgayThucTe; bỏ đợt cấn trừ như fn_DUAN_ThucThu) + phiếu thu đã duyệt (TAICHINH_QUANLYTHU)
       Chi        = chi phí đã ghi nhận vào dự án (fn_DUAN_ChiPhiThucTe, TinhVao = 1) — cùng số tab «Tổng quan» của Quản lý chi
       Dự kiến thu theo tuần (13 tuần tới) = đợt chưa thu theo ngày dự kiến; đợt đã quá hạn nằm riêng ở QuaHanThu
       Dự kiến chi = phiếu tạm ứng / hoàn ứng / đề nghị thanh toán đã duyệt chưa chi (vw_TC_PhieuDuyet) — tuần đầu; ChoDuyet = phiếu đang chờ duyệt
     @iLenh 'thu-ds' {Nam}: [{Ngay, Nguon (DOT|PHIEU), Id, DuAnId, Ma, Ten, NoiDung, SoTien, SoHoaDon, Url}] — tiền đã thu trong năm (sổ thu chi)
   Phải thu / tiền ra / phải trả chi tiết: dùng lệnh sẵn có (sp_TC_Thu congno, sp_TC_Chi ds, sp_TC_DuyetPhieu ds) — không trùng nguồn số.
   Đã chạy: DEV 16/12/2026. PROD CHƯA.
   Phục hồi: DROP PROCEDURE dbo.sp_TC_NganQuy; */
SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_NganQuy
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = N'{}',
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @lenh VARCHAR(30) = LOWER(LTRIM(RTRIM(@iLenh)));
    IF @lenh NOT IN ('dongtien', 'thu-ds') THROW 52401, N'Chức năng không hợp lệ.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND ISNULL(IsDeleted, 0) = 0) THROW 52402, N'Không xác định được người dùng.', 1;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @nam INT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS INT), YEAR(@homNay));
    DECLARE @tu DATE = DATEFROMPARTS(@nam, 1, 1), @den DATE = DATEFROMPARTS(@nam, 12, 31);

    IF @lenh = 'thu-ds'
    BEGIN
        SELECT Json = ISNULL((SELECT * FROM (
            SELECT CONVERT(VARCHAR(10), d.NgayThucTe, 23) Ngay, 'DOT' Nguon, d.Id, d.DuAnId, a.MaDuAn Ma, a.TenDuAn Ten,
                   CONCAT(ISNULL(d.TenDot, N'Đợt ' + CAST(d.SoDot AS NVARCHAR(10))), ISNULL(N' · ' + NULLIF(d.GhiChu, N''), N'')) NoiDung,
                   CAST(ISNULL(d.SoTien, 0) * ISNULL(NULLIF(d.TyGia, 0), 1) AS DECIMAL(18, 0)) SoTien, d.SoHoaDon, CAST(NULL AS NVARCHAR(200)) Url
            FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = d.DuAnId AND ISNULL(a.IsDeleted, 0) = 0
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND d.DaThanhToan = 1 AND d.NgayThucTe >= @tu AND d.NgayThucTe < DATEADD(DAY, 1, @den) AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = d.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU')   -- như fn_DUAN_ThucThu: đợt cấn trừ không là tiền về
            UNION ALL
            SELECT CONVERT(VARCHAR(10), ISNULL(p.NgayChungTu, p.NgayTao), 23), 'PHIEU', p.Id, p.DuAnId, a.MaDuAn, a.TenDuAn,
                   CONCAT(N'Phiếu thu ', ISNULL(p.SoPhieu, N''), ISNULL(N' · ' + NULLIF(p.NoiDungThu, N''), ISNULL(N' · ' + NULLIF(p.LyDo, N''), N''))),
                   CAST(ISNULL(p.TongThu, 0) AS DECIMAL(18, 0)), NULL, CONCAT(N'/QuanLyThu/LapPhieu?id=', p.Id)
            FROM dbo.TAICHINH_QUANLYTHU p LEFT JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = p.DuAnId
            WHERE ISNULL(p.IsDeleted, 0) = 0 AND p.IsDuyet = 1 AND ISNULL(p.NgayChungTu, p.NgayTao) >= @tu AND ISNULL(p.NgayChungTu, p.NgayTao) < DATEADD(DAY, 1, @den)
        ) x ORDER BY x.Ngay DESC FOR JSON PATH), N'[]');
        RETURN;
    END
    -- tuần bắt đầu thứ Hai của tuần hiện tại
    DECLARE @dauTuan DATE = DATEADD(DAY, -((DATEPART(WEEKDAY, @homNay) + @@DATEFIRST - 2) % 7), @homNay);

    DECLARE @thang TABLE (Thang INT PRIMARY KEY, Thu DECIMAL(18, 0) NOT NULL DEFAULT 0, Chi DECIMAL(18, 0) NOT NULL DEFAULT 0);
    INSERT @thang (Thang) SELECT v.n FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12)) v(n);

    ;WITH t AS (
        SELECT MONTH(d.NgayThucTe) Th, ISNULL(d.SoTien, 0) * ISNULL(NULLIF(d.TyGia, 0), 1) SoTien
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND d.DaThanhToan = 1 AND d.NgayThucTe >= @tu AND d.NgayThucTe < DATEADD(DAY, 1, @den) AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = d.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU')   -- như fn_DUAN_ThucThu: đợt cấn trừ không là tiền về
        UNION ALL
        SELECT MONTH(ISNULL(p.NgayChungTu, p.NgayTao)), ISNULL(p.TongThu, 0)
        FROM dbo.TAICHINH_QUANLYTHU p
        WHERE ISNULL(p.IsDeleted, 0) = 0 AND p.IsDuyet = 1 AND ISNULL(p.NgayChungTu, p.NgayTao) >= @tu AND ISNULL(p.NgayChungTu, p.NgayTao) < DATEADD(DAY, 1, @den))
    UPDATE m SET Thu = x.S FROM @thang m JOIN (SELECT Th, SUM(SoTien) S FROM t GROUP BY Th) x ON x.Th = m.Thang;

    UPDATE m SET Chi = x.S
    FROM @thang m JOIN (SELECT MONTH(f.Ngay) Th, SUM(f.SoTien) S FROM dbo.fn_DUAN_ChiPhiThucTe(@tu, @den) f WHERE f.TinhVao = 1 GROUP BY MONTH(f.Ngay)) x ON x.Th = m.Thang
    OPTION (MAXRECURSION 400);

    DECLARE @tuan TABLE (Tuan INT PRIMARY KEY, TuNgay DATE, DenNgay DATE, ThuDuKien DECIMAL(18, 0) NOT NULL DEFAULT 0, ChiDuKien DECIMAL(18, 0) NOT NULL DEFAULT 0);
    INSERT @tuan (Tuan, TuNgay, DenNgay)
    SELECT v.n, DATEADD(WEEK, v.n - 1, @dauTuan), DATEADD(DAY, 6, DATEADD(WEEK, v.n - 1, @dauTuan))
    FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13)) v(n);

    -- đợt chưa thu: hạn = ngày dự kiến (thiếu thì ngày nghiệm thu dự kiến)
    DECLARE @dot TABLE (Han DATE, ConNo DECIMAL(18, 0));
    INSERT @dot (Han, ConNo)
    SELECT COALESCE(d.NgayDuKien, d.NgayNghiemThuDuKien), ISNULL(d.SoTien, 0) * ISNULL(NULLIF(d.TyGia, 0), 1)
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
    JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = d.DuAnId AND ISNULL(a.IsDeleted, 0) = 0
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.DaThanhToan, 0) = 0 AND ISNULL(d.SoTien, 0) > 0;

    UPDATE w SET ThuDuKien = ISNULL((SELECT SUM(ConNo) FROM @dot WHERE Han BETWEEN w.TuNgay AND w.DenNgay AND Han >= @homNay), 0) FROM @tuan w;

    -- hoàn ứng: chỉ phần công ty phải trả thêm, không phải tổng thực chi (như cột TienDeNghi của sp_TC_DuyetPhieu ds)
    DECLARE @choChi DECIMAL(18, 0) = ISNULL((SELECT SUM(CASE WHEN v.Loai = 'TT' THEN CASE WHEN tt.SoTienThanhToanTamUngDeNghi > 0 THEN tt.SoTienThanhToanTamUngDeNghi ELSE 0 END ELSE v.SoTien END) FROM dbo.vw_TC_PhieuDuyet v LEFT JOIN dbo.DM_QUANLYTHANHTOANTAMUNG tt ON v.Loai = 'TT' AND tt.Id = v.Id WHERE v.isDeleted = 0 AND v.IsDuyet = 1 AND ISNULL(v.DaChi, 0) = 0), 0);
    DECLARE @choDuyet DECIMAL(18, 0) = ISNULL((SELECT SUM(CASE WHEN v.Loai = 'TT' THEN CASE WHEN tt.SoTienThanhToanTamUngDeNghi > 0 THEN tt.SoTienThanhToanTamUngDeNghi ELSE 0 END ELSE v.SoTien END) FROM dbo.vw_TC_PhieuDuyet v LEFT JOIN dbo.DM_QUANLYTHANHTOANTAMUNG tt ON v.Loai = 'TT' AND tt.Id = v.Id WHERE v.isDeleted = 0 AND ISNULL(v.IsDuyet, 0) = 0 AND ISNULL(v.Level, 0) > 0), 0);
    UPDATE @tuan SET ChiDuKien = @choChi WHERE Tuan = 1;

    SELECT Json = (SELECT @nam AS Nam,
        Thang = (SELECT Thang, Thu, Chi FROM @thang ORDER BY Thang FOR JSON PATH),
        Tuan = (SELECT Tuan, CONVERT(VARCHAR(10), TuNgay, 23) TuNgay, CONVERT(VARCHAR(10), DenNgay, 23) DenNgay, ThuDuKien, ChiDuKien FROM @tuan ORDER BY Tuan FOR JSON PATH),
        QuaHanThu = ISNULL((SELECT SUM(ConNo) FROM @dot WHERE Han < @homNay), 0),
        KhongHanThu = ISNULL((SELECT SUM(ConNo) FROM @dot WHERE Han IS NULL), 0),
        ChoChi = @choChi, ChoDuyet = @choDuyet
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
END
GO
