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
    WHERE ISNULL(t.IsDeleted, 0) = 0
      AND (@khoi IS NULL OR (@khoi = ''THOIVU'' AND t.LoaiNhanVienId = 9) OR (@khoi = ''TRALUONG'' AND t.LoaiNhanVienId IS NOT NULL AND t.LoaiNhanVienId <> 9)
           OR (@khoi = ''CHINHTHUC'' AND t.LoaiNhanVienId IN (1, 2, 4, 6)) OR (@khoi = ''CTV'' AND t.LoaiNhanVienId IN (3, 5, 7, 8))
           OR (@khoi = ''CHUAXAC'' AND (t.LoaiNhanVienId IS NULL
                OR (t.LoaiNhanVienId <> 9 AND EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0))
                OR (t.LoaiNhanVienId = 9 AND EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG l WHERE l.NhanSuId = t.Id AND ISNULL(l.IsDeleted, 0) = 0)))))
      -- người thuộc DỰ ÁN: được phân công (qua tài khoản) hoặc có chi trả thời vụ ở dự án đó
      AND (@duAn IS NULL OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN g WHERE g.NhanSuId = t.Id AND g.DuAnId = @duAn AND g.IsDeleted = 0)
                           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc JOIN dbo.TAIKHOAN k ON k.Id = pc.NhanSuId
                                    WHERE k.NhanSuId = t.Id AND pc.DuAnId = @duAn AND ISNULL(pc.IsDeleted, 0) = 0)
                           OR EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND c.DuAnId = @duAn AND ISNULL(c.IsDeleted, 0) = 0))
      AND (@trangThai IS NULL OR t.IsActived = @trangThai)
      AND (@donVi IS NULL OR t.DonViId = @donVi)
      AND (@phong IS NULL OR t.PhongBanId = @phong)
      AND (@loaiNV IS NULL OR t.LoaiNhanVienId = @loaiNV)
      AND (@tim IS NULL OR t.HoTen COLLATE Latin1_General_CI_AI LIKE @tim OR t.MaNhanSu COLLATE Latin1_General_CI_AI LIKE @tim
           OR t.CCCD LIKE @tim OR t.SoDienThoai LIKE @tim OR t.Email LIKE @tim OR t.TenGoiKhac COLLATE Latin1_General_CI_AI LIKE @tim
           OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.NhanSuId = t.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.UserName COLLATE Latin1_General_CI_AI LIKE @tim))
      AND (@loi IS NULL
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
           CASE WHEN t.LoaiNhanVienId IS NULL THEN 'CHUAXAC' WHEN t.LoaiNhanVienId = 9 THEN 'THOIVU' WHEN t.LoaiNhanVienId IN (1, 2, 4, 6) THEN 'CHINHTHUC' ELSE 'CTV' END Khoi,
           (SELECT COUNT(DISTINCT x2.DuAnId) FROM (SELECT pc.DuAnId FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc JOIN dbo.TAIKHOAN k ON k.Id = pc.NhanSuId WHERE k.NhanSuId = t.Id AND ISNULL(pc.IsDeleted, 0) = 0
                                                 UNION ALL SELECT c.DuAnId FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0
                                                 UNION ALL SELECT g.DuAnId FROM dbo.HR_NHANSU_DUAN g WHERE g.NhanSuId = t.Id AND g.IsDeleted = 0) x2) SoDuAn,
           tv.SoThang TV_SoThang, tv.TongThucNhan TV_TongThucNhan, tv.ThangGanNhat TV_ThangGanNhat, tvd.DuAn TV_DuAnGanNhat
    FROM #ds x JOIN dbo.THONGTINNHANSU t ON t.Id = x.Id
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
