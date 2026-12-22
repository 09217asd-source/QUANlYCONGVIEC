/* ============================================================================
   sp_QLDA_BaoCaoThongKe bản 2 — 13/12/2026 «Báo cáo tổng hợp» (Thống kê - Báo cáo): lệnh 'tonghop' thêm tập kết quả 3 «Văn bản đến hạn»
   (văn bản dự án có lượt luân chuyển chưa xử lý; hạn = ngày chuyển + Nhắc bổ sung › Văn bản sau … ngày; quá hạn / đến hạn trong 7 ngày).
   Sinh từ định nghĩa sống PROD (md5 F936DDEA… = DEV) + chèn khối 3; mọi phần khác giữ nguyên. Chỉ đọc. FE đọc Data[2] (sb-baocao-tonghop.js).
   ĐÃ CHẠY: DEV + PROD 13/12 ✓ (chủ dự án «Chạy PROD»; bản trước md5 F936DDEA… hai bên)
   PHỤC HỒI: _saoluu_sp_QLDA_BaoCaoThongKe_truoc_13-12.sql (bản trước, md5 F936DDEA8029CC8A6D3B43F12BB8F5F8)
   ============================================================================ */
/* ============================================================================
   QLDA › 05. Báo cáo & Thống kê — hình 26 (bổ sung) · 27 · 29 «Mô tả smartbee» (11/12/2026). CHỈ ĐỌC, không tạo bảng.
   @iLenh:
     'tonghop'  bổ sung tab Tổng hợp chung: số tệp hồ sơ / hồ sơ chưa hoàn thiện / hồ sơ sắp hết hạn theo dự án + mốc công việc 30 ngày tới
     'baocao'   danh sách báo cáo tiến độ (DUAN_BAOCAO_TIENDO) mọi dự án trong phạm vi + danh sách dự án để lọc / tạo báo cáo
     'thongke'  một dự án: tiến độ KH vs TT theo tháng, phân loại hồ sơ, chi phí / thu theo tháng, bảng chỉ tiêu KH / TT
   Phạm vi: @iToanBo (BE: XemToanBoDuAn) hoặc fn_DUAN_TrongPhamVi. Tiền chỉ khi @iXemTien (BE: CanViewProjectContract). ceo = toàn bộ.
   Nội dung báo cáo: @iXemBaoCao (BE: toàn bộ dự án hoặc quyền Xem «Tiến độ dự án»); không có → chỉ báo cáo của dự án mình chủ trì / mình lập.
   Báo cáo nháp (TrangThai 0) chỉ người lập thấy — như sp_DUAN_BaoCaoTienDo.
   Tệp hồ sơ: vw_HT_HOSO_TEP theo DuAnId, BỎ tệp cá nhân (CCCD, lương).
   ĐÃ CHẠY: DEV + PROD 11/12 ✓ (chủ dự án «Chạy PROD»)
   Phục hồi: DROP PROCEDURE dbo.sp_QLDA_BaoCaoThongKe;
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QLDA_BaoCaoThongKe
    @iUserName varchar(256), @iLenh varchar(20) = 'tonghop', @iToanBo bit = 0, @iXemTien bit = 0, @iXemBaoCao bit = 0,
    @iDuAnId uniqueidentifier = NULL, @iTuNgay date = NULL, @iDenNgay date = NULL,
    @iLoai varchar(20) = NULL, @iTrangThai varchar(10) = NULL, @iTuKhoa nvarchar(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), 1, 1)), @den date = ISNULL(@iDenNgay, DATEFROMPARTS(YEAR(@nay), 12, 31));
    IF @den < @tu THROW 50611, N'Khoảng ngày không hợp lệ.', 1;
    IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 OR dbo.fn_HT_CoChucNang(@iUserName, 'duan_moiduancontroller') = 1 SELECT @iToanBo = 1, @iXemTien = 1, @iXemBaoCao = 1;
    IF @iToanBo = 1 SET @iXemBaoCao = 1;
    SET @iLenh = LOWER(ISNULL(@iLenh, 'tonghop'));
    DECLARE @toi uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @k nvarchar(210) = N'%' + NULLIF(LTRIM(RTRIM(@iTuKhoa)), N'') + N'%';

    /* dự án trong phạm vi */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.NguoiChuTriId
    INTO #pv FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@iToanBo = 1 OR dbo.fn_DUAN_TrongPhamVi(@iUserName, d.Id) = 1)
      AND (@iDuAnId IS NULL OR d.Id = @iDuAnId);
    CREATE UNIQUE CLUSTERED INDEX ix ON #pv (Id);

    /* tệp hồ sơ của dự án, gom nhóm hiển thị (bỏ tệp cá nhân) */
    IF @iLenh IN ('tonghop', 'thongke')
        SELECT t.DuAnId,
               CASE WHEN t.Nguon IN ('VIEC', 'LOI', 'HOSO', 'YEUCAU') THEN N'Kỹ thuật – công việc'
                    WHEN t.Nguon IN ('DNTT', 'DNTTCT', 'TTTU', 'TTTUCT', 'TAMUNG', 'CHUNGTU', 'CHI', 'THU', 'CPCAY', 'CPTUCHI') THEN N'Tài chính – thanh toán'
                    WHEN t.Nguon = 'VANBAN' THEN N'Văn bản – pháp lý'
                    WHEN t.Nguon = 'CHAMCONG' THEN N'Chấm công hiện trường'
                    ELSE N'Khác' END Nhom
        INTO #tep FROM dbo.vw_HT_HOSO_TEP t JOIN #pv p ON p.Id = t.DuAnId
        WHERE ISNULL(t.Nguon, '') NOT IN ('CCCD', 'LUONGCT', 'KTLUONG');

    IF @iLenh = 'tonghop'
    BEGIN
        /* 1. số liệu hồ sơ theo dự án */
        SELECT CAST(p.Id AS varchar(36)) DuAnId,
               (SELECT COUNT(*) FROM #tep t WHERE t.DuAnId = p.Id) SoTep,
               (SELECT COUNT(*) FROM dbo.DUAN_HOSO_THEODOI h WHERE h.DuAnId = p.Id AND ISNULL(h.TrangThai, '') NOT IN ('HT')) HoSoChuaHT,
               (SELECT COUNT(*) FROM dbo.DUAN_HOSO_THEODOI h WHERE h.DuAnId = p.Id AND ISNULL(h.TrangThai, '') NOT IN ('HT') AND h.HanHoanThanh < @nay) HoSoQuaHan,
               (SELECT COUNT(*) FROM dbo.DUAN_HOSO_HAN h WHERE h.DuAnId = p.Id AND ISNULL(h.VinhVien, 0) = 0 AND h.HanSuDung BETWEEN @nay AND DATEADD(DAY, 30, @nay)) HoSoDenHan
        FROM #pv p;
        /* 2. mốc công việc 30 ngày tới (việc lá chưa hoàn thành) */
        SELECT TOP 40 CAST(c.Id AS varchar(36)) Id, c.TenCongViec, CAST(c.DuAnId AS varchar(36)) DuAnId, p.MaDuAn, p.TenDuAn,
               CAST(c.DuKienDenNgay AS date) Han, LTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, '')) NguoiThucHien
        FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #pv p ON p.Id = c.DuAnId
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiThucHienId
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6
          AND CAST(c.DuKienDenNgay AS date) BETWEEN @nay AND DATEADD(DAY, 30, @nay)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = c.Id AND ISNULL(x.IsDeleted, 0) = 0)
        ORDER BY c.DuKienDenNgay, p.MaDuAn;
        /* 3. 13/12/2026 «Báo cáo tổng hợp» — văn bản đến hạn: văn bản của dự án có lượt luân chuyển chưa xử lý (TrangThai < 2);
              hạn = ngày chuyển + «Nhắc bổ sung › Văn bản sau … ngày» (cùng định nghĩa nhắc sp_VB_LuanChuyen_GuiNhac); lấy văn bản quá hạn / đến hạn trong 7 ngày */
        IF OBJECT_ID('dbo.DUAN_QUANLYVANBAN_LUANCHUYEN', 'U') IS NOT NULL
        BEGIN
            DECLARE @vbSau int = ISNULL(dbo.fn_HT_NhacBoSung_So('$.VanBan.SauNgay', 3), 3);
            SELECT TOP 40 CAST(vb.Id AS varchar(36)) VanBanId, CAST(vb.DuAnId AS varchar(36)) DuAnId, p.MaDuAn, p.TenDuAn,
                   ISNULL(NULLIF(vb.SoVanBan, N''), LEFT(vb.NoiDung, 80)) Ten, MIN(DATEADD(DAY, @vbSau, CAST(ISNULL(lc.NgayChuyen, lc.NgayTao) AS date))) Han, COUNT(*) SoLuot
            FROM dbo.DUAN_QUANLYVANBAN vb JOIN #pv p ON p.Id = vb.DuAnId
            JOIN dbo.DUAN_QUANLYVANBAN_LUANCHUYEN lc ON lc.VanBanId = vb.Id AND ISNULL(lc.IsDeleted, 0) = 0 AND ISNULL(lc.TrangThai, 0) < 2
            WHERE ISNULL(vb.isDeleted, 0) = 0
            GROUP BY vb.Id, vb.DuAnId, p.MaDuAn, p.TenDuAn, vb.SoVanBan, vb.NoiDung
            HAVING MIN(DATEADD(DAY, @vbSau, CAST(ISNULL(lc.NgayChuyen, lc.NgayTao) AS date))) <= DATEADD(DAY, 7, @nay)
            ORDER BY Han, p.MaDuAn;
        END
        ELSE SELECT CAST(NULL AS varchar(36)) VanBanId, CAST(NULL AS varchar(36)) DuAnId, CAST(NULL AS nvarchar(50)) MaDuAn, CAST(NULL AS nvarchar(500)) TenDuAn,
                    CAST(NULL AS nvarchar(200)) Ten, CAST(NULL AS date) Han, 0 SoLuot WHERE 1 = 0;
        RETURN;
    END

    IF @iLenh = 'baocao'
    BEGIN
        SELECT TOP 500 CAST(b.Id AS varchar(36)) Id, CAST(b.DuAnId AS varchar(36)) DuAnId, p.MaDuAn, p.TenDuAn, ISNULL(b.Loai, 'TUAN') Loai,
               b.TuNgay, b.DenNgay, CAST(b.TienDo AS decimal(9, 1)) TienDo, b.DanhGia,
               CASE WHEN ISNULL(b.TrangThai, 1) = 0 THEN 'NHAP' WHEN b.NgayXem IS NULL THEN 'CHO' ELSE 'DAXEM' END TrangThai,
               b.NgayXem, COALESCE(NULLIF(LTRIM(ISNULL(tx.HoLot, '') + ' ' + ISNULL(tx.Ten, '')), ''), b.NguoiXem) NguoiXem,
               COALESCE(NULLIF(LTRIM(ISNULL(tt.HoLot, '') + ' ' + ISNULL(tt.Ten, '')), ''), b.NguoiTao) NguoiLap,
               ISNULL(b.NgaySua, b.NgayTao) NgayCapNhat, b.NoiDung, b.KhoKhan, b.KeHoachTiep, b.KhoiLuong
        FROM dbo.DUAN_BAOCAO_TIENDO b JOIN #pv p ON p.Id = b.DuAnId
        LEFT JOIN dbo.TAIKHOAN tt ON tt.UserName = b.NguoiTao AND ISNULL(tt.IsDeleted, 0) = 0
        LEFT JOIN dbo.TAIKHOAN tx ON tx.UserName = b.NguoiXem AND ISNULL(tx.IsDeleted, 0) = 0
        WHERE ISNULL(b.IsDeleted, 0) = 0
          AND (ISNULL(b.TrangThai, 1) <> 0 OR b.NguoiTao = @iUserName)
          AND (@iXemBaoCao = 1 OR p.NguoiChuTriId = @toi OR b.LeaderId = @toi OR b.NguoiTao = @iUserName)
          AND (@iLoai IS NULL OR ISNULL(b.Loai, 'TUAN') = @iLoai)
          AND ISNULL(b.TuNgay, CAST(b.NgayTao AS date)) <= @den AND ISNULL(b.DenNgay, CAST(b.NgayTao AS date)) >= @tu
          AND (@iTrangThai IS NULL OR @iTrangThai = CASE WHEN ISNULL(b.TrangThai, 1) = 0 THEN 'NHAP' WHEN b.NgayXem IS NULL THEN 'CHO' ELSE 'DAXEM' END)
          AND (@k IS NULL OR p.MaDuAn LIKE @k COLLATE Latin1_General_CI_AI OR p.TenDuAn LIKE @k COLLATE Latin1_General_CI_AI
               OR b.NoiDung LIKE @k COLLATE Latin1_General_CI_AI OR b.NguoiTao LIKE @k COLLATE Latin1_General_CI_AI)
        ORDER BY ISNULL(b.DenNgay, CAST(b.NgayTao AS date)) DESC, ISNULL(b.NgaySua, b.NgayTao) DESC;
        SELECT CAST(Id AS varchar(36)) Id, MaDuAn, TenDuAn FROM #pv ORDER BY MaDuAn;
        SELECT @iXemBaoCao XemBaoCao;
        RETURN;
    END

    IF @iLenh = 'thongke'
    BEGIN
        IF @iDuAnId IS NULL THROW 50612, N'Chọn dự án.', 1;
        IF NOT EXISTS (SELECT 1 FROM #pv) THROW 50613, N'Bạn không có quyền xem dự án này.', 1;
        IF DATEDIFF(MONTH, @tu, @den) > 35 THROW 50614, N'Khoảng thời gian tối đa 36 tháng.', 1;
        DECLARE @bd date, @kt date, @gthd decimal(18, 0), @tdNhap float;
        SELECT @bd = CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date), @kt = CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date),
               @gthd = CAST(ISNULL(d.GiaTriHD, 0) AS decimal(18, 0)), @tdNhap = ISNULL(d.TienDo, 0)
        FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @iDuAnId;

        /* việc lá của dự án */
        SELECT c.Id, CAST(c.NgayHoanThanh AS date) Xong, ISNULL(c.TrangThaiId, 0) TrangThaiId, c.NguoiThucHienId,
               CAST(COALESCE(c.ThucTeTuNgay, c.DuKienTuNgay, c.NgayTao) AS date) Tu, CAST(COALESCE(c.ThucTeDenNgay, c.NgayHoanThanh, c.DuKienDenNgay, c.NgayTao) AS date) Den
        INTO #cv FROM dbo.DUAN_QUANLYCONGVIEC c
        WHERE c.DuAnId = @iDuAnId AND ISNULL(c.IsDeleted, 0) = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = c.Id AND ISNULL(x.IsDeleted, 0) = 0);
        DECLARE @tongCv int = (SELECT COUNT(*) FROM #cv);

        /* tháng trong khoảng */
        ;WITH m AS (SELECT DATEFROMPARTS(YEAR(@tu), MONTH(@tu), 1) T UNION ALL SELECT DATEADD(MONTH, 1, T) FROM m WHERE DATEADD(MONTH, 1, T) <= @den)
        SELECT T, CASE WHEN EOMONTH(T) > @den THEN @den ELSE EOMONTH(T) END C INTO #m FROM m OPTION (MAXRECURSION 40);

        CREATE TABLE #cp (Ngay date, SoTien decimal(18, 0));
        IF @iXemTien = 1
            INSERT #cp SELECT f.Ngay, f.SoTien FROM dbo.fn_DUAN_ChiPhiThucTe(@tu, @den) f WHERE f.DuAnId = @iDuAnId AND ISNULL(f.TinhVao, 1) = 1;

        /* 1. thông tin */
        SELECT CAST(p.Id AS varchar(36)) Id, p.MaDuAn, p.TenDuAn, @bd BatDau, @kt KetThuc, CASE WHEN @iXemTien = 1 THEN @gthd END GiaTriHD, @iXemTien XemTien, @tongCv SoViec
        FROM #pv p;

        /* 2. theo tháng */
        SELECT m.T Thang,
               CAST(CASE WHEN @kt IS NULL OR @bd IS NULL OR @kt <= @bd THEN NULL WHEN m.C >= @kt THEN 100.0 WHEN m.C <= @bd THEN 0.0
                         ELSE 100.0 * DATEDIFF(DAY, @bd, m.C) / DATEDIFF(DAY, @bd, @kt) END AS decimal(9, 1)) KeHoach,
               (SELECT TOP 1 CAST(r.TienDo AS decimal(9, 1)) FROM dbo.DUAN_BAOCAO_TIENDO r
                 WHERE r.DuAnId = @iDuAnId AND ISNULL(r.IsDeleted, 0) = 0 AND ISNULL(r.TrangThai, 1) <> 0 AND r.TienDo IS NOT NULL
                   AND ISNULL(r.DenNgay, CAST(r.NgayTao AS date)) <= m.C ORDER BY ISNULL(r.DenNgay, r.NgayTao) DESC, r.NgayTao DESC) TienDoBaoCao,
               CAST(CASE WHEN @tongCv = 0 THEN NULL ELSE 100.0 * (SELECT COUNT(*) FROM #cv c WHERE c.TrangThaiId = 6 AND ISNULL(c.Xong, c.Den) <= m.C) / @tongCv END AS decimal(9, 1)) TienDoCongViec,
               CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Ngay BETWEEN m.T AND m.C), 0) END ChiPhi,
               CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0
                                                     AND CAST(x.NgayDuKien AS date) BETWEEN m.T AND m.C), 0) END ThuKeHoach,
               CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0
                                                     AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1) AND CAST(COALESCE(x.NgayThucTe, x.NgayDuKien) AS date) BETWEEN m.T AND m.C), 0)
                                          + ISNULL((SELECT SUM(ISNULL(q.TongThu, 0)) FROM dbo.TAICHINH_QUANLYTHU q WHERE q.DuAnId = @iDuAnId AND ISNULL(q.IsDeleted, 0) = 0
                                                     AND CAST(COALESCE(q.NgayChungTu, q.NgayTao) AS date) BETWEEN m.T AND m.C), 0) END ThucThu
        FROM #m m ORDER BY m.T;

        /* 3. phân loại hồ sơ */
        SELECT Nhom, COUNT(*) SoTep FROM #tep GROUP BY Nhom ORDER BY COUNT(*) DESC;

        /* 4. chỉ tiêu KH / TT trong khoảng */
        DECLARE @tdTT decimal(9, 1) = (SELECT TOP 1 CAST(r.TienDo AS decimal(9, 1)) FROM dbo.DUAN_BAOCAO_TIENDO r
                                        WHERE r.DuAnId = @iDuAnId AND ISNULL(r.IsDeleted, 0) = 0 AND ISNULL(r.TrangThai, 1) <> 0 AND r.TienDo IS NOT NULL
                                          AND ISNULL(r.DenNgay, CAST(r.NgayTao AS date)) <= @den ORDER BY ISNULL(r.DenNgay, r.NgayTao) DESC, r.NgayTao DESC);
        IF @tdTT IS NULL AND @tongCv > 0 SET @tdTT = CAST(100.0 * (SELECT COUNT(*) FROM #cv WHERE TrangThaiId = 6 AND ISNULL(Xong, Den) <= @den) / @tongCv AS decimal(9, 1));
        IF @tdTT IS NULL SET @tdTT = @tdNhap;
        DECLARE @mocTD date = CASE WHEN @den > @nay THEN @nay ELSE @den END;
        DECLARE @tdKH decimal(9, 1) = CASE WHEN @kt IS NULL OR @bd IS NULL OR @kt <= @bd THEN NULL WHEN @mocTD >= @kt THEN 100.0 WHEN @mocTD <= @bd THEN 0.0
                                           ELSE 100.0 * DATEDIFF(DAY, @bd, @mocTD) / DATEDIFF(DAY, @bd, @kt) END;
        DECLARE @dtTT decimal(18, 0), @cpKH decimal(18, 0), @cpTT decimal(18, 0);
        IF @iXemTien = 1
        BEGIN
            SELECT @dtTT = ISNULL(SUM(ISNULL(d.SoTien, 0) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1)), 0)
            FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
            WHERE d.DuAnId = @iDuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) BETWEEN @tu AND @den;
            SELECT TOP 1 @cpKH = CAST(k.TongChiPhiKeHoach AS decimal(18, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI k
            WHERE k.DuAnId = @iDuAnId AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY k.NgayTao DESC;
            SELECT @cpTT = ISNULL(SUM(SoTien), 0) FROM #cp;
        END
        DECLARE @ct TABLE (Thu int, Ma varchar(10), ChiTieu nvarchar(100), DonVi nvarchar(20), KeHoach decimal(18, 1), ThucTe decimal(18, 1));
        INSERT @ct VALUES (1, 'TIENDO', N'Tiến độ', N'%', @tdKH, @tdTT);
        IF @iXemTien = 1
            INSERT @ct VALUES (2, 'DOANHTHU', N'Doanh thu (nghiệm thu)', N'đ', NULLIF(@gthd, 0), @dtTT),
                              (3, 'CHIPHI', N'Chi phí', N'đ', @cpKH, @cpTT),
                              (4, 'LOINHUAN', N'Lợi nhuận', N'đ', NULLIF(@gthd, 0) - @cpKH, @dtTT - @cpTT);
        INSERT @ct VALUES
            (5, 'NHANSU', N'Nhân sự (phân công · có làm việc trong kỳ)', N'người',
                (SELECT COUNT(DISTINCT NhanSuId) FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0),
                (SELECT COUNT(DISTINCT NguoiThucHienId) FROM #cv WHERE NguoiThucHienId IS NOT NULL AND Tu <= @den AND Den >= @tu)),
            (6, 'LAODONG', N'Lao động chấm công trong kỳ', N'người', NULL,
                (SELECT COUNT(DISTINCT NhanSuId) FROM dbo.CHAMCONGNHANSUCHINHLY WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0 AND CAST(NgayChamCong AS date) BETWEEN @tu AND @den)),
            (7, 'TAISAN', N'Máy móc, tài sản đang ở dự án', N'cái', NULL,
                (SELECT COUNT(*) FROM dbo.THONGTINTAISAN WHERE DuAnHienTaiId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0)),
            (8, 'CONGVIEC', N'Công việc hoàn thành / tổng', N'việc', @tongCv,
                (SELECT COUNT(*) FROM #cv WHERE TrangThaiId = 6));
        SELECT Ma, ChiTieu, DonVi, KeHoach, ThucTe FROM @ct ORDER BY Thu;
        RETURN;
    END
    ;THROW 50610, N'Lệnh không hợp lệ.', 1;
END
GO
