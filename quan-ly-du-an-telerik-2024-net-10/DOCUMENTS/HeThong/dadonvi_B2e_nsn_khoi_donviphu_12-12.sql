/* Đa đơn vị B2e — Quản lý nhanh: người làm ở ĐƠN VỊ PHỤ xếp thẻ khối (Chính thức / CTV / Thời vụ / Chưa xác định) theo loại NV ghi ở quan hệ đơn vị đó (12/12/2026)
   Chủ dự án 12/12 «Sửa thẻ khối theo loại ở đơn vị phụ». Khi lọc một đơn vị mà người đó có đơn vị chính khác: dùng HR_NHANSU_DONVI.LoaiNhanVienId của quan hệ đang hiệu lực
   (trống = theo hồ sơ). Áp cho thẻ đếm (sp_HR_NSN_Khoi_Dem), lọc theo thẻ / loại NV và cột Khoi (sp_HR_NSN_DanhSach). Không lọc đơn vị / người ở đơn vị chính = như cũ.
   Sinh từ định nghĩa B2d đang chạy (DEV = PROD: DanhSach 498C57D6, Khoi_Dem 715EF97B). Chỉ đọc, không đổi dữ liệu, không ảnh hưởng lương.
   Idempotent. Đã chạy: DEV 12/12/2026 (2 lần; md5 DanhSach 687FA996, Khoi_Dem 78A65001; 78 tổ hợp đơn vị × khối trước = sau; ca thử rollback đạt) · PROD 12/12/2026 (chủ dự án «Chạy PROD»; md5 PROD = DEV; 30 tổ hợp trước = sau; sao lưu _bk_B2e_DinhNghia_20261212).
   Phục hồi: chạy lại dadonvi_B2d_nsn_loc_quanhe_12-12.sql (bản B2d) hoặc định nghĩa trong _bk_B2e_DinhNghia_20261212. */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_B2e_DinhNghia_20261212') IS NULL
    SELECT o.name AS Ten, OBJECT_DEFINITION(o.object_id) AS DinhNghia, GETDATE() AS Luc INTO dbo._bk_B2e_DinhNghia_20261212
    FROM sys.objects o WHERE o.name IN ('sp_HR_NSN_DanhSach', 'sp_HR_NSN_Khoi_Dem');
GO
/* 08/12/2026 — sp_HR_NSN_DanhSach: ô tìm nhanh còn tìm theo TÀI KHOẢN đăng nhập (TAIKHOAN.UserName, không dấu) + trả cột UserName để hiện dưới mỗi tên. Sao lưu: _saoluu_sp_HR_NSN_DanhSach_truoc_taikhoan_08-12.sql. DEV … · PROD … */
/* 04/12/2026 tối — Tìm KHÔNG DẤU ở Nhân sự › Quản lý nhanh: Vietnamese_CI_AI coi â ư ơ ă ê ô đ là chữ riêng («xuan» không ra «Xuân») → Latin1_General_CI_AI.
   Bản cũ: _saoluu_sp_HR_NSN_DanhSach_truoc_04-12.sql. Trạng thái: DEV …, PROD … */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DanhSach
    @iUserName VARCHAR(256), @iTim NVARCHAR(200) = NULL, @iDonViId UNIQUEIDENTIFIER = NULL, @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iTrangThai INT = 1, @iLoaiNV INT = NULL, @iThieuCot SYSNAME = NULL, @iLoi VARCHAR(20) = NULL,
    @iSapXep VARCHAR(20) = 'ten', @iTrang INT = 1, @iSoDong INT = 100, @iKhoi VARCHAR(10) = NULL, @iDuAnId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @iSoDong NOT BETWEEN 1 AND 500 SET @iSoDong = 100; IF ISNULL(@iTrang, 0) < 1 SET @iTrang = 1;
    DECLARE @tim NVARCHAR(210) = N'%' + NULLIF(LTRIM(RTRIM(@iTim)), N'') + N'%';
    IF @iThieuCot IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_TRUONG WHERE Cot = @iThieuCot) SET @iThieuCot = NULL;
    DECLARE @moc3 INT = YEAR(DATEADD(MONTH, -3, GETDATE())) * 100 + MONTH(DATEADD(MONTH, -3, GETDATE()));

    CREATE TABLE #ds (Id UNIQUEIDENTIFIER PRIMARY KEY);
    DECLARE @sql NVARCHAR(MAX) = N'
    INSERT #ds (Id)
    SELECT t.Id FROM dbo.THONGTINNHANSU t
    LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = t.PhongBanId
    OUTER APPLY (SELECT TOP 1 q.LoaiNhanVienId FROM dbo.HR_NHANSU_DONVI q WHERE @donVi IS NOT NULL AND (t.DonViId IS NULL OR t.DonViId <> @donVi) AND q.NhanSuId = t.Id AND q.DonViId = @donVi AND q.LoaiNhanVienId IS NOT NULL AND ISNULL(q.IsDeleted, 0) = 0 AND (q.DenNgay IS NULL OR q.DenNgay >= CAST(GETDATE() AS date)) ORDER BY q.TuNgay DESC) qh   -- 12/12 B2e: người ở đơn vị phụ xếp khối theo loại NV ghi ở quan hệ đơn vị đó
    WHERE ISNULL(t.IsDeleted, 0) = 0
      AND (@khoi IS NULL OR (@khoi = ''THOIVU'' AND COALESCE(qh.LoaiNhanVienId, t.LoaiNhanVienId) = 9) OR (@khoi = ''TRALUONG'' AND COALESCE(qh.LoaiNhanVienId, t.LoaiNhanVienId) IS NOT NULL AND COALESCE(qh.LoaiNhanVienId, t.LoaiNhanVienId) <> 9)
           OR (@khoi = ''CHINHTHUC'' AND COALESCE(qh.LoaiNhanVienId, t.LoaiNhanVienId) IN (1, 2, 4, 6)) OR (@khoi = ''CTV'' AND COALESCE(qh.LoaiNhanVienId, t.LoaiNhanVienId) IN (3, 5, 7, 8))
           OR (@khoi = ''CHUAXAC'' AND (COALESCE(qh.LoaiNhanVienId, t.LoaiNhanVienId) IS NULL
                OR (COALESCE(qh.LoaiNhanVienId, t.LoaiNhanVienId) <> 9 AND EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0))
                OR (COALESCE(qh.LoaiNhanVienId, t.LoaiNhanVienId) = 9 AND EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG l WHERE l.NhanSuId = t.Id AND ISNULL(l.IsDeleted, 0) = 0)))))
      -- người thuộc DỰ ÁN: được phân công (qua tài khoản) hoặc có chi trả thời vụ ở dự án đó
      AND (@duAn IS NULL OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN g WHERE g.NhanSuId = t.Id AND g.DuAnId = @duAn AND g.IsDeleted = 0)
                           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc JOIN dbo.TAIKHOAN k ON k.Id = pc.NhanSuId
                                    WHERE k.NhanSuId = t.Id AND pc.DuAnId = @duAn AND ISNULL(pc.IsDeleted, 0) = 0)
                           OR EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND c.DuAnId = @duAn AND ISNULL(c.IsDeleted, 0) = 0))
      AND (@trangThai IS NULL OR t.IsActived = @trangThai)
      AND (@donVi IS NULL OR t.DonViId = @donVi OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONVI q WHERE q.NhanSuId = t.Id AND q.DonViId = @donVi AND ISNULL(q.IsDeleted, 0) = 0 AND (q.DenNgay IS NULL OR q.DenNgay >= CAST(GETDATE() AS date))))   -- 12/12 B2d: cả người có quan hệ làm việc đang hiệu lực ở đơn vị này
      AND (@phong IS NULL OR t.PhongBanId = @phong)
      AND (@loaiNV IS NULL OR COALESCE(qh.LoaiNhanVienId, t.LoaiNhanVienId) = @loaiNV)
      AND (@tim IS NULL OR t.HoTen COLLATE Latin1_General_CI_AI LIKE @tim OR t.MaNhanSu COLLATE Latin1_General_CI_AI LIKE @tim
           OR t.CCCD LIKE @tim OR t.SoDienThoai LIKE @tim OR t.Email LIKE @tim OR t.TenGoiKhac COLLATE Latin1_General_CI_AI LIKE @tim
           OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.NhanSuId = t.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.UserName COLLATE Latin1_General_CI_AI LIKE @tim))
      AND (@loi IS NULL
           OR (@loi = ''THIEU_TT'' AND (NULLIF(LTRIM(RTRIM(t.MaNhanSu)), N'''') IS NULL OR NULLIF(LTRIM(RTRIM(t.HoTen)), N'''') IS NULL OR t.GioiTinhId IS NULL OR t.NgaySinh IS NULL OR NULLIF(LTRIM(RTRIM(t.CCCD)), N'''') IS NULL OR NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N'''') IS NULL OR t.DonViId IS NULL OR t.PhongBanId IS NULL))
           OR (@loi = ''THIEU_DV'' AND t.DonViId IS NULL)
           OR (@loi = ''THIEU_PB'' AND t.PhongBanId IS NULL)
           OR (@loi = ''PB_LECH'' AND p.DonViId <> t.DonViId)
           OR (@loi = ''PB_NGUNG'' AND (p.IsActived = 0 OR p.IsDeleted = 1))
           OR (@loi = ''TK_LECH'' AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.NhanSuId = t.Id AND ISNULL(k.IsDeleted, 0) = 0
                    AND (ISNULL(CAST(k.DonViId AS VARCHAR(36)), '''') <> ISNULL(CAST(t.DonViId AS VARCHAR(36)), '''')
                      OR ISNULL(CAST(k.PhongBanId AS VARCHAR(36)), '''') <> ISNULL(CAST(t.PhongBanId AS VARCHAR(36)), ''''))))
           OR (@loi = ''CX_CHUALOAI'' AND t.LoaiNhanVienId IS NULL)
           OR (@loi = ''SS_CCCD_DINHDANG'' AND (NULLIF(LTRIM(RTRIM(t.CCCD)), N'''') IS NOT NULL AND (LEN(NULLIF(LTRIM(RTRIM(t.CCCD)), N'''')) <> 12 OR NULLIF(LTRIM(RTRIM(t.CCCD)), N'''') LIKE ''%[^0-9]%'')))
           OR (@loi = ''SS_CCCD_TRUNG'' AND (NULLIF(LTRIM(RTRIM(t.CCCD)), N'''') IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU o WHERE ISNULL(o.IsDeleted, 0) = 0 AND o.Id <> t.Id AND LTRIM(RTRIM(o.CCCD)) = NULLIF(LTRIM(RTRIM(t.CCCD)), N''''))))
           OR (@loi = ''SS_LECH_CT'' AND (EXISTS (SELECT 1 FROM (SELECT TOP 1 c.CCCD, c.SoTaiKhoan FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.Nam DESC, c.Thang DESC) x WHERE (NULLIF(LTRIM(RTRIM(x.CCCD)), N'''') IS NOT NULL AND NULLIF(LTRIM(RTRIM(t.CCCD)), N'''') IS NOT NULL AND LTRIM(RTRIM(x.CCCD)) <> NULLIF(LTRIM(RTRIM(t.CCCD)), N'''')) OR (NULLIF(LTRIM(RTRIM(x.SoTaiKhoan)), N'''') IS NOT NULL AND NULLIF(LTRIM(RTRIM(t.SoTaiKhoan)), N'''') IS NOT NULL AND LTRIM(RTRIM(x.SoTaiKhoan)) <> LTRIM(RTRIM(t.SoTaiKhoan))))))
           OR (@loi = ''SS_LIENHE'' AND (((REPLACE(REPLACE(REPLACE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''''), '' '', ''''), ''.'', ''''), ''-'', '''')) IS NOT NULL AND (LEN(REPLACE(REPLACE(REPLACE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''''), '' '', ''''), ''.'', ''''), ''-'', '''')) <> 10 OR REPLACE(REPLACE(REPLACE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''''), '' '', ''''), ''.'', ''''), ''-'', '''') NOT LIKE ''0%'' OR REPLACE(REPLACE(REPLACE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''''), '' '', ''''), ''.'', ''''), ''-'', '''') LIKE ''%[^0-9]%'')) OR ((REPLACE(NULLIF(LTRIM(RTRIM(t.MaSoThueCaNhan)), N''''), ''-'', '''')) IS NOT NULL AND (LEN(REPLACE(NULLIF(LTRIM(RTRIM(t.MaSoThueCaNhan)), N''''), ''-'', '''')) NOT IN (10, 12, 13) OR REPLACE(NULLIF(LTRIM(RTRIM(t.MaSoThueCaNhan)), N''''), ''-'', '''') LIKE ''%[^0-9]%'')) OR (NULLIF(LTRIM(RTRIM(t.Email)), N'''') IS NOT NULL AND t.Email NOT LIKE ''%_@_%._%'')))
           OR (@loi = ''SS_NGAYSINH'' AND (t.NgaySinh IS NOT NULL AND (DATEDIFF(YEAR, t.NgaySinh, GETDATE()) < 15 OR DATEDIFF(YEAR, t.NgaySinh, GETDATE()) > 80)))
           OR (@loi = ''CX_TV_LECH'' AND t.LoaiNhanVienId <> 9 AND EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0))
           OR (@loi = ''CX_TL_LECH'' AND t.LoaiNhanVienId = 9 AND EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG l WHERE l.NhanSuId = t.Id AND ISNULL(l.IsDeleted, 0) = 0))
           OR (@loi = ''TV_THIEU_CCCD'' AND NULLIF(LTRIM(RTRIM(t.CCCD)), N'''') IS NULL)
           OR (@loi = ''TV_THIEU_NH'' AND (NULLIF(LTRIM(RTRIM(t.SoTaiKhoan)), N'''') IS NULL OR NULLIF(LTRIM(RTRIM(t.NganHang)), N'''') IS NULL))
           OR (@loi = ''TV_THIEU_MST'' AND NULLIF(LTRIM(RTRIM(t.MaSoThueCaNhan)), N'''') IS NULL AND NULLIF(LTRIM(RTRIM(t.CCCD)), N'''') IS NULL)
           OR (@loi = ''TV_CHUACHI_3T'' AND t.IsActived = 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.Nam * 100 + c.Thang > @moc3)))'
        + CASE WHEN @iThieuCot IS NULL THEN N'' ELSE N'
      AND NULLIF(LTRIM(RTRIM(CONVERT(NVARCHAR(MAX), t.' + QUOTENAME(@iThieuCot) + N'))), N'''') IS NULL' END;
    EXEC sp_executesql @sql, N'@trangThai INT, @donVi UNIQUEIDENTIFIER, @phong UNIQUEIDENTIFIER, @loaiNV INT, @tim NVARCHAR(210), @loi VARCHAR(20), @khoi VARCHAR(10), @moc3 INT, @duAn UNIQUEIDENTIFIER',
        @iTrangThai, @iDonViId, @iPhongBanId, @iLoaiNV, @tim, @iLoi, @iKhoi, @moc3, @iDuAnId;

    SELECT CAST(t.Id AS VARCHAR(36)) Id, t.MaNhanSu, t.HoTen, t.NgaySinh, t.GioiTinhId, t.CCCD, t.SoDienThoai, t.Email, tk.UserName,
           CAST(t.DonViId AS VARCHAR(36)) DonViId, dv.TenGoi DonVi, CAST(t.PhongBanId AS VARCHAR(36)) PhongBanId, pb.TenGoi PhongBan,
           cv.TenChucVu ChucVu, t.LoaiNhanVienId, t.IsActived, t.NgayVaoCty, t.HinhAnh, t.NgaySua,
           dd.Co SoCo, dd.Tong SoBatBuoc,
           CASE WHEN COALESCE(qh.LoaiNhanVienId, t.LoaiNhanVienId) IS NULL THEN 'CHUAXAC' WHEN COALESCE(qh.LoaiNhanVienId, t.LoaiNhanVienId) = 9 THEN 'THOIVU' WHEN COALESCE(qh.LoaiNhanVienId, t.LoaiNhanVienId) IN (1, 2, 4, 6) THEN 'CHINHTHUC' ELSE 'CTV' END Khoi,
           (SELECT COUNT(DISTINCT x2.DuAnId) FROM (SELECT pc.DuAnId FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc JOIN dbo.TAIKHOAN k ON k.Id = pc.NhanSuId WHERE k.NhanSuId = t.Id AND ISNULL(pc.IsDeleted, 0) = 0
                                                 UNION ALL SELECT c.DuAnId FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0
                                                 UNION ALL SELECT g.DuAnId FROM dbo.HR_NHANSU_DUAN g WHERE g.NhanSuId = t.Id AND g.IsDeleted = 0) x2) SoDuAn,
           tv.SoThang TV_SoThang, tv.TongThucNhan TV_TongThucNhan, tv.ThangGanNhat TV_ThangGanNhat, tvd.DuAn TV_DuAnGanNhat
    FROM #ds x JOIN dbo.THONGTINNHANSU t ON t.Id = x.Id
    OUTER APPLY (SELECT TOP 1 q.LoaiNhanVienId FROM dbo.HR_NHANSU_DONVI q WHERE @iDonViId IS NOT NULL AND (t.DonViId IS NULL OR t.DonViId <> @iDonViId) AND q.NhanSuId = t.Id AND q.DonViId = @iDonViId AND q.LoaiNhanVienId IS NOT NULL AND ISNULL(q.IsDeleted, 0) = 0 AND (q.DenNgay IS NULL OR q.DenNgay >= CAST(GETDATE() AS date)) ORDER BY q.TuNgay DESC) qh
    LEFT JOIN dbo.DM_DONVI dv ON dv.Id = t.DonViId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = t.ChucVuId
    CROSS APPLY (SELECT COUNT(*) Tong, SUM(CASE WHEN v IS NOT NULL THEN 1 ELSE 0 END) Co FROM (VALUES
        (NULLIF(t.MaNhanSu, N'')), (NULLIF(t.HoTen, N'')), (CAST(t.GioiTinhId AS NVARCHAR(10))), (CONVERT(NVARCHAR(10), t.NgaySinh, 23)),
        (NULLIF(t.CCCD, N'')), (NULLIF(t.SoDienThoai, N'')), (CAST(t.DonViId AS NVARCHAR(36))), (CAST(t.PhongBanId AS NVARCHAR(36)))) b (v)) dd
    OUTER APPLY (SELECT COUNT(DISTINCT c.Nam * 100 + c.Thang) SoThang, SUM(c.ThucNhan) TongThucNhan, MAX(c.Nam * 100 + c.Thang) ThangGanNhat
                 FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0) tv
    OUTER APPLY (SELECT TOP 1 d.MaDuAn DuAn FROM dbo.HR_THOIVU_CHITRA c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
                 WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.Nam DESC, c.Thang DESC) tvd
    OUTER APPLY (SELECT TOP 1 k.UserName FROM dbo.TAIKHOAN k WHERE k.NhanSuId = t.Id AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY ISNULL(k.IsActived, 0) DESC, k.NgayTao) tk
    ORDER BY CASE WHEN @iSapXep = 'ma' THEN t.MaNhanSu END, CASE WHEN @iSapXep = 'moi' THEN t.NgaySua END DESC,
             CASE WHEN @iSapXep = 'dodu' THEN dd.Co END, CASE WHEN @iSapXep = 'chigan' THEN tv.ThangGanNhat END DESC, t.HoTen, t.MaNhanSu
    OFFSET (@iTrang - 1) * @iSoDong ROWS FETCH NEXT @iSoDong ROWS ONLY;

    SELECT COUNT(*) Tong FROM #ds;
END
GO
/* ============================================================================
   sp_HR_NSN_Khoi_Dem theo đơn vị (11/12/2026 tối, phiên Mô tả smartbee — demo menu PROD)
   Lỗi: /ThongTinNhanSu › Quản lý nhanh tự lọc theo đơn vị của người đăng nhập («Lọc 1») nhưng thẻ khối đếm MỌI đơn vị
        → «Chính thức 15/18» mà danh sách 14 người (PROD: 14 ở HINOVA + 1 đơn vị khác).
   Sửa: tham số tuỳ chọn @iDonViId (NULL = như cũ), FE gửi đơn vị đang lọc. Sinh từ định nghĩa đang chạy (DEV = PROD md5 AF20CB92).
   ĐÃ CHẠY: DEV ✓ 11/12 tối (md5 AF20CB92 → 8FC9BD16; không tham số = số cũ) · PROD ✓ 11/12 tối (chủ dự án «Chạy PROD 2 tệp SQL bước 1»; PROD trước AF20CB92; HINOVA Chính thức 14); chạy lại cả hai bên sau khi ghi dòng này để md5 khớp
   Phục hồi: _saoluu_sp_HR_NSN_Khoi_Dem_truoc_donvi_11-12.sql
   ============================================================================ */
/* =====================================================================================================================
   03/12/2026 — NHÂN SỰ: khối «Nhân sự trả lương» TÁCH thành CHÍNH THỨC và CỘNG TÁC VIÊN (chỉ đọc, giữ nguyên dữ liệu)
   CHINHTHUC = LoaiNhanVienId 1 chính thức · 2 thử việc · 4 tập sự · 6 không trả lương (Ban giám đốc / cổ đông)
   CTV       = 3 cộng tác viên · 5 thực tập · 7 trả lương theo ngày · 8 khoán tháng
   THOIVU = 9; CHUAXAC = chưa có loại / lệch nguồn chi trả. @iKhoi 'TRALUONG' vẫn dùng được (= CHINHTHUC + CTV).
   CREATE OR ALTER — y hệt DEV + PROD.
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_Khoi_Dem
    @iDonViId UNIQUEIDENTIFIER = NULL   -- 11/12 tối: đếm theo cùng đơn vị màn đang lọc (NULL = mọi đơn vị, như cũ)
AS
BEGIN
    SET NOCOUNT ON;
    -- 03/12: khối trả lương tách CHÍNH THỨC (1 chính thức · 2 thử việc · 4 tập sự · 6 không trả lương) và CỘNG TÁC VIÊN (3 CTV · 5 thực tập · 7 theo ngày · 8 khoán tháng)
    -- 12/12 B2d/B2e: lọc đơn vị tính cả quan hệ làm việc ở đơn vị phụ; người ở đơn vị phụ xếp khối theo loại NV ghi ở quan hệ đó (trống = theo hồ sơ)
    ;WITH n AS (
        SELECT t.Id, t.IsActived, COALESCE(qh.LoaiNhanVienId, t.LoaiNhanVienId) L
        FROM dbo.THONGTINNHANSU t
        OUTER APPLY (SELECT TOP 1 q.LoaiNhanVienId FROM dbo.HR_NHANSU_DONVI q WHERE @iDonViId IS NOT NULL AND (t.DonViId IS NULL OR t.DonViId <> @iDonViId) AND q.NhanSuId = t.Id AND q.DonViId = @iDonViId AND q.LoaiNhanVienId IS NOT NULL AND ISNULL(q.IsDeleted, 0) = 0 AND (q.DenNgay IS NULL OR q.DenNgay >= CAST(GETDATE() AS date)) ORDER BY q.TuNgay DESC) qh
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND (@iDonViId IS NULL OR t.DonViId = @iDonViId OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONVI q WHERE q.NhanSuId = t.Id AND q.DonViId = @iDonViId AND ISNULL(q.IsDeleted, 0) = 0 AND (q.DenNgay IS NULL OR q.DenNgay >= CAST(GETDATE() AS date)))))
    SELECT CASE WHEN L = 9 THEN 'THOIVU' WHEN L IN (1, 2, 4, 6) THEN 'CHINHTHUC' ELSE 'CTV' END Khoi,
           COUNT(*) Tong, SUM(CASE WHEN IsActived = 1 THEN 1 ELSE 0 END) DangLam
    FROM n WHERE L IS NOT NULL
    GROUP BY CASE WHEN L = 9 THEN 'THOIVU' WHEN L IN (1, 2, 4, 6) THEN 'CHINHTHUC' ELSE 'CTV' END
    UNION ALL
    SELECT 'CHUAXAC', COUNT(*), SUM(CASE WHEN n.IsActived = 1 THEN 1 ELSE 0 END)
    FROM n WHERE n.L IS NULL
        OR (n.L <> 9 AND EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = n.Id AND ISNULL(c.IsDeleted, 0) = 0))
        OR (n.L = 9 AND EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG l WHERE l.NhanSuId = n.Id AND ISNULL(l.IsDeleted, 0) = 0));
END
GO
