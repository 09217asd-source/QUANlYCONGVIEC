/* qlda_dadong_14-12: dự án đã kết thúc (DaDong) không xếp «Chưa có HĐ» → NGHIEMTHU (hoặc BAOHANH nếu còn hạn bảo hành). Phục hồi: _truoc_dadong_sp_QLDA_DanhSach_<DEV|PROD>.sql */
/* qlda_noibo_14-12: dự án Kế toán đánh dấu nội bộ (DUAN_QUANTRI_CO.LaNoiBo) → DAUTU. Phục hồi: _truoc_noibo_sp_QLDA_DanhSach_<DEV|PROD>.sql */
/* qlda_baotri_14-12: TrangThaiDuAnId 3/4 (bảo hành / duy trì) → giai đoạn BAOHANH + không tính quá hạn. Phục hồi: _truoc_baotri_<SP>_<DEV|PROD>.sql */

/* ============================================================================
   QLDA › 02. Thông tin dự án — danh sách theo hình 20 «Mô tả smartbee» (11/12/2026), đầu màn /QuanLyDuAn/Index. CHỈ ĐỌC.
   Mỗi dòng 1 dự án trong phạm vi + khoảng ngày (dự án giao với [@tu, @den], hoặc còn mở): mã, số HĐ, tên, CĐT, giá trị HĐ,
   thời gian, tiến độ + trạng thái (Đúng / Sắp trễ / Trễ — cùng quy tắc sp_QLDA_TongQuan), doanh thu / chi phí / LN / thực thu / thực chi.
   Giai đoạn (dữ liệu GiaiDoanDuAnId chưa dùng → suy từ dữ liệu sẵn có):
     DAUTU   Đầu tư – Phát triển = dự án nội bộ (không có chủ đầu tư)
     CHUAHD  Chưa có HĐ          = giá trị HĐ = 0 và chưa có hợp đồng
     BAOHANH Bảo hành – Duy trì  = đã nghiệm thu / kết thúc mà còn hạn bảo hành, hoặc hợp đồng thuê bao (ChuKyThueBaoThang > 0)
     NGHIEMTHU Đã nghiệm thu     = có ngày nghiệm thu hoặc trạng thái Kết thúc
     DANGTH  Đang thực hiện      = còn lại
   Tiền chỉ trả khi @iXemTien = 1 (BE: CanViewProjectContract). Phạm vi: @iToanBo (BE: XemToanBoDuAn) hoặc fn_DUAN_TrongPhamVi.
   Bản 2 (11/12): phòng ban phụ trách ưu tiên DUAN_QUANLYDUAN_THONGTINTHEM (chạy SAU qlda_thongtinthem_11-12.sql).
   ĐÃ CHẠY: bản 1 DEV + PROD 11/12 (md5 2313D899)  ·  bản 2: DEV + PROD 11/12 ✓ (chủ dự án «Chạy PROD»)
   Phục hồi: DROP PROCEDURE dbo.sp_QLDA_DanhSach;
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QLDA_DanhSach
    @iUserName varchar(256), @iTuNgay date = NULL, @iDenNgay date = NULL, @iToanBo bit = 0, @iXemTien bit = 0,
    @iTuKhoa nvarchar(200) = NULL, @iPhongBanId uniqueidentifier = NULL, @iNguoiPhuTrachId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), 1, 1)), @den date = ISNULL(@iDenNgay, DATEFROMPARTS(YEAR(@nay), 12, 31));
    IF @den < @tu THROW 50611, N'Khoảng ngày không hợp lệ.', 1;
    IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 OR dbo.fn_HT_CoChucNang(@iUserName, 'duan_moiduancontroller') = 1 SELECT @iToanBo = 1, @iXemTien = 1;
    DECLARE @k nvarchar(210) = N'%' + NULLIF(LTRIM(RTRIM(@iTuKhoa)), N'') + N'%';

    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.NguoiChuTriId, COALESCE(tt.PhongBanId, ct.PhongBanId) PhongBanId,
           LTRIM(ISNULL(ct.HoLot, '') + ' ' + ISNULL(ct.Ten, '')) NguoiPhuTrach,
           COALESCE(NULLIF(c.TenToChuc, N''), NULLIF(c.TenDayDu, N''), NULLIF(d.ChuDauTu, N'')) ChuDauTu,
           (SELECT TOP 1 NULLIF(h.SoHopDong, N'') FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayKy DESC) SoHopDong,
           CAST(ISNULL(d.GiaTriHD, 0) AS decimal(18, 0)) GiaTriHD, ISNULL(d.TienDo, 0) TienDoNhap,
           CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
           CAST(CASE WHEN ISNULL(d.TrangThaiDuAnId, 0) = 6 OR (ISNULL(d.TrangThaiDuAnId, 0) NOT BETWEEN 1 AND 7 AND ISNULL(d.IsActived, 1) = 0) THEN 1 ELSE 0 END AS bit) DaDong,
           CAST(d.HoanThanh_NgayNghiemThu AS date) NgayNghiemThu,
           COALESCE(CAST(d.BaoHanh_DenNgay AS date), (SELECT MAX(CAST(h.BaoHanh_DenNgay AS date)) FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0)) HetBaoHanh,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS bit) CoHD,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0 AND ISNULL(h.ChuKyThueBaoThang, 0) > 0) THEN 1 ELSE 0 END AS bit) ThueBao,
           CAST(CASE WHEN (d.ChuDauTuId IS NULL AND NULLIF(LTRIM(RTRIM(d.ChuDauTu)), N'') IS NULL)
                     OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO qn /* 14/12 cờ nội bộ Kế toán */ WHERE qn.DuAnId = d.Id AND ISNULL(qn.LaNoiBo, 0) = 1) THEN 1 ELSE 0 END AS bit) NoiBo,
           CAST(CASE WHEN d.TrangThaiDuAnId IN (3, 4) THEN 1 ELSE 0 END AS bit) BaoTri   -- 14/12 bảo hành / duy trì
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN d
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = d.NguoiChuTriId
    LEFT JOIN dbo.DM_CHUDAUTU c ON c.Id = d.ChuDauTuId
    LEFT JOIN dbo.DUAN_QUANLYDUAN_THONGTINTHEM tt ON tt.DuAnId = d.Id   -- bản 2: phòng ban phụ trách khai ở «Thêm dự án mới»
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND (@iToanBo = 1 OR dbo.fn_DUAN_TrongPhamVi(@iUserName, d.Id) = 1)
      AND (@iPhongBanId IS NULL OR COALESCE(tt.PhongBanId, ct.PhongBanId) = @iPhongBanId)
      AND (@iNguoiPhuTrachId IS NULL OR d.NguoiChuTriId = @iNguoiPhuTrachId)
      AND (@k IS NULL OR d.MaDuAn LIKE @k COLLATE Latin1_General_CI_AI OR d.TenDuAn LIKE @k COLLATE Latin1_General_CI_AI OR d.ChuDauTu LIKE @k COLLATE Latin1_General_CI_AI
           OR c.TenToChuc LIKE @k COLLATE Latin1_General_CI_AI
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0 AND h.SoHopDong LIKE @k COLLATE Latin1_General_CI_AI));
    /* khoảng ngày: giao [@tu,@den] hoặc còn mở đã bắt đầu trước @den */
    DELETE #da WHERE NOT ((BatDau IS NULL OR BatDau <= @den) AND (DaDong = 0 OR KetThuc IS NULL OR KetThuc >= @tu));

    SELECT a.*, CAST(ISNULL(b.TienDo, a.TienDoNhap) AS decimal(9, 1)) TienDo,
           CAST(CASE WHEN a.KetThuc IS NULL OR a.BatDau IS NULL OR a.KetThuc <= a.BatDau THEN NULL WHEN @nay >= a.KetThuc THEN 100.0 WHEN @nay <= a.BatDau THEN 0.0
                     ELSE 100.0 * DATEDIFF(DAY, a.BatDau, @nay) / DATEDIFF(DAY, a.BatDau, a.KetThuc) END AS decimal(9, 1)) KeHoach
    INTO #r FROM #da a
    OUTER APPLY (SELECT TOP 1 CAST(r.TienDo AS decimal(9, 1)) TienDo FROM dbo.DUAN_BAOCAO_TIENDO r
                 WHERE r.DuAnId = a.Id AND ISNULL(r.IsDeleted, 0) = 0 AND r.TienDo IS NOT NULL ORDER BY ISNULL(r.DenNgay, r.NgayTao) DESC, r.NgayTao DESC) b;
    ALTER TABLE #r ADD TrangThai varchar(10), GiaiDoan varchar(10);
    UPDATE #r SET
        TrangThai = CASE WHEN DaDong = 1 OR TienDo >= 100 THEN 'XONG'
                         WHEN BaoTri = 1 THEN 'DUNG'
                         WHEN KetThuc IS NOT NULL AND KetThuc < @nay THEN 'TRE'
                         WHEN (KeHoach IS NOT NULL AND TienDo + 10 < KeHoach) OR (KetThuc IS NOT NULL AND KetThuc <= DATEADD(DAY, 14, @nay)) THEN 'SAP'
                         ELSE 'DUNG' END,
        GiaiDoan = CASE WHEN BaoTri = 1 THEN 'BAOHANH'
                        WHEN NoiBo = 1 THEN 'DAUTU'
                        WHEN DaDong = 1 THEN CASE WHEN HetBaoHanh >= @nay THEN 'BAOHANH' ELSE 'NGHIEMTHU' END   -- 14/12 đã kết thúc / ngừng: không còn «Chưa có HĐ»
                        WHEN GiaTriHD = 0 AND CoHD = 0 THEN 'CHUAHD'
                        WHEN ThueBao = 1 OR ((NgayNghiemThu IS NOT NULL OR DaDong = 1) AND HetBaoHanh >= @nay) THEN 'BAOHANH'
                        WHEN NgayNghiemThu IS NOT NULL OR DaDong = 1 THEN 'NGHIEMTHU'
                        ELSE 'DANGTH' END;

    CREATE TABLE #t (DuAnId uniqueidentifier PRIMARY KEY, DoanhThu decimal(18, 0), ChiPhi decimal(18, 0), ThucThu decimal(18, 0), ThucChi decimal(18, 0));
    IF @iXemTien = 1
    BEGIN
        INSERT #t (DuAnId) SELECT Id FROM #r;
        UPDATE t SET DoanhThu = x.S FROM #t t CROSS APPLY (SELECT SUM(ISNULL(d.SoTien, 0) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1)) S
            FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
            WHERE d.DuAnId = t.DuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) BETWEEN @tu AND @den) x;
        UPDATE t SET ChiPhi = x.S, ThucChi = x.M FROM #t t JOIN (SELECT f.DuAnId, SUM(f.SoTien) S, SUM(CASE WHEN f.Nguon IN ('GHINHAN', 'DINHKY', 'THUCHIEN') THEN 0 ELSE f.SoTien END) M
            FROM dbo.fn_DUAN_ChiPhiThucTe(@tu, @den) f WHERE ISNULL(f.TinhVao, 1) = 1 GROUP BY f.DuAnId) x ON x.DuAnId = t.DuAnId;
        UPDATE t SET ThucThu = ISNULL((SELECT SUM(ISNULL(q.TongThu, 0)) FROM dbo.TAICHINH_QUANLYTHU q WHERE q.DuAnId = t.DuAnId AND ISNULL(q.IsDeleted, 0) = 0
                                         AND CAST(COALESCE(q.NgayChungTu, q.NgayTao) AS date) BETWEEN @tu AND @den), 0)
                         + ISNULL((SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = t.DuAnId AND ISNULL(x.IsDeleted, 0) = 0
                                   AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1) AND CAST(COALESCE(x.NgayThucTe, x.NgayDuKien, @den) AS date) BETWEEN @tu AND @den
                                   AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC k WHERE k.DotThanhToanId = x.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.Loai = 'CANTRU')), 0)
        FROM #t t;
    END

    SELECT CAST(r.Id AS varchar(36)) Id, r.MaDuAn, r.TenDuAn, r.SoHopDong, r.ChuDauTu, r.NguoiPhuTrach, CAST(r.NguoiChuTriId AS varchar(36)) NguoiChuTriId,
           CASE WHEN @iXemTien = 1 THEN r.GiaTriHD END GiaTriHD, r.BatDau, r.KetThuc, r.TienDo, r.KeHoach, r.TrangThai, r.GiaiDoan,
           ISNULL(t.DoanhThu, CASE WHEN @iXemTien = 1 THEN 0 END) DoanhThu, ISNULL(t.ChiPhi, CASE WHEN @iXemTien = 1 THEN 0 END) ChiPhi,
           ISNULL(t.ThucThu, CASE WHEN @iXemTien = 1 THEN 0 END) ThucThu, ISNULL(t.ThucChi, CASE WHEN @iXemTien = 1 THEN 0 END) ThucChi,
           @iXemTien XemTien
    FROM #r r LEFT JOIN #t t ON t.DuAnId = r.Id
    ORDER BY CASE r.TrangThai WHEN 'TRE' THEN 0 WHEN 'SAP' THEN 1 WHEN 'DUNG' THEN 2 ELSE 3 END, r.KetThuc, r.MaDuAn;

    SELECT CAST(Id AS varchar(36)) Id, TenGoi FROM dbo.DM_PHONGBAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY TenGoi;
    SELECT DISTINCT CAST(t.Id AS varchar(36)) Id, LTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, '')) Ten
    FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@iToanBo = 1 OR dbo.fn_DUAN_TrongPhamVi(@iUserName, d.Id) = 1)
    ORDER BY Ten;
END
