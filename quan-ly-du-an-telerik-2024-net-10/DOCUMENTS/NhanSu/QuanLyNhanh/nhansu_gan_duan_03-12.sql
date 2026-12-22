/* =====================================================================================================================
   03/12/2026 — NHÂN SỰ ↔ DỰ ÁN: GẮN TRỰC TIẾP HỒ SƠ VÀO DỰ ÁN (không cần tài khoản)
   Bảng phân công DUAN_QUANLYDUAN_PHANCONGNHANSU gắn theo TÀI KHOẢN — chủ yếu nhân viên công ty; nhân sự ngoài (thời vụ, CTV…)
   thường không có tài khoản → gắn trực tiếp hồ sơ ↔ dự án ở bảng mới HR_NHANSU_DUAN (KHÔNG sửa dữ liệu cũ).
   Người thuộc dự án = gắn trực tiếp ∪ phân công qua tài khoản ∪ có chi trả thời vụ ở dự án.
   sp_HR_NSN_DuAn_Gan / sp_HR_NSN_DuAn_Bo (xoá mềm, gắn lại = phục hồi) · sp_HR_NSN_DuAn_CuaNguoi (dự án của 1 người + nguồn).
   CREATE OR ALTER / IF NOT EXISTS — y hệt DEV + PROD.
   ===================================================================================================================== */
IF OBJECT_ID('dbo.HR_NHANSU_DUAN') IS NULL
CREATE TABLE dbo.HR_NHANSU_DUAN (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_NHANSU_DUAN PRIMARY KEY DEFAULT NEWID(),
    NhanSuId UNIQUEIDENTIFIER NOT NULL, DuAnId UNIQUEIDENTIFIER NOT NULL,
    TuNgay DATE NULL, DenNgay DATE NULL, GhiChu NVARCHAR(500) NULL,
    NguoiTao VARCHAR(256) NOT NULL, NgayTao DATETIME NOT NULL DEFAULT GETDATE(),
    IsDeleted BIT NOT NULL DEFAULT 0, NguoiXoa VARCHAR(256) NULL, NgayXoa DATETIME NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_HR_NHANSU_DUAN' AND object_id = OBJECT_ID('dbo.HR_NHANSU_DUAN'))
    CREATE UNIQUE INDEX UX_HR_NHANSU_DUAN ON dbo.HR_NHANSU_DUAN (NhanSuId, DuAnId) WHERE IsDeleted = 0;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_NHANSU_DUAN_DuAn' AND object_id = OBJECT_ID('dbo.HR_NHANSU_DUAN'))
    CREATE INDEX IX_HR_NHANSU_DUAN_DuAn ON dbo.HR_NHANSU_DUAN (DuAnId) WHERE IsDeleted = 0;
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DuAn_Gan
    @iUserName VARCHAR(256), @iIds NVARCHAR(MAX), @iDuAnId UNIQUEIDENTIFIER, @iGhiChu NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 52131, N'Dự án không tồn tại hoặc đã xoá.', 1;
    DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ds SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(@iIds, ',') WHERE TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) IS NOT NULL;
    DELETE d FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = d.Id AND ISNULL(t.IsDeleted, 0) = 0);
    IF NOT EXISTS (SELECT 1 FROM @ds) THROW 52132, N'Chưa chọn nhân sự.', 1;
    IF (SELECT COUNT(*) FROM @ds) > 2000 THROW 52133, N'Mỗi lần gắn tối đa 2.000 người.', 1;
    INSERT dbo.HR_NHANSU_DUAN (NhanSuId, DuAnId, TuNgay, GhiChu, NguoiTao)
    SELECT d.Id, @iDuAnId, CAST(GETDATE() AS DATE), @iGhiChu, @iUserName FROM @ds d
    WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN g WHERE g.NhanSuId = d.Id AND g.DuAnId = @iDuAnId AND g.IsDeleted = 0);
    SELECT @@ROWCOUNT SoGan, (SELECT COUNT(*) FROM @ds) SoChon;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DuAn_Bo
    @iUserName VARCHAR(256), @iIds NVARCHAR(MAX), @iDuAnId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE g SET IsDeleted = 1, NguoiXoa = @iUserName, NgayXoa = GETDATE(), DenNgay = ISNULL(g.DenNgay, CAST(GETDATE() AS DATE))
    FROM dbo.HR_NHANSU_DUAN g JOIN STRING_SPLIT(@iIds, ',') s ON TRY_CAST(LTRIM(RTRIM(s.value)) AS UNIQUEIDENTIFIER) = g.NhanSuId
    WHERE g.DuAnId = @iDuAnId AND g.IsDeleted = 0;
    SELECT @@ROWCOUNT SoBo;   -- chỉ bỏ gắn TRỰC TIẾP; phân công qua tài khoản / chi trả thời vụ không đổi
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DuAn_CuaNguoi
    @iNhanSuId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CAST(d.Id AS VARCHAR(36)) DuAnId, d.MaDuAn, d.TenDuAn, dv.TenGoi DonVi,
           MAX(CASE WHEN x.Nguon = 'GAN' THEN 1 ELSE 0 END) GanTrucTiep, MAX(CASE WHEN x.Nguon = 'PHANCONG' THEN 1 ELSE 0 END) PhanCong,
           MAX(CASE WHEN x.Nguon = 'THOIVU' THEN 1 ELSE 0 END) ChiTraTV, MAX(x.Tu) TuNgay
    FROM (
        SELECT g.DuAnId, 'GAN' Nguon, g.TuNgay Tu FROM dbo.HR_NHANSU_DUAN g WHERE g.NhanSuId = @iNhanSuId AND g.IsDeleted = 0
        UNION ALL SELECT pc.DuAnId, 'PHANCONG', CAST(pc.NgayTao AS DATE) FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc JOIN dbo.TAIKHOAN k ON k.Id = pc.NhanSuId
            WHERE k.NhanSuId = @iNhanSuId AND ISNULL(pc.IsDeleted, 0) = 0
        UNION ALL SELECT c.DuAnId, 'THOIVU', DATEFROMPARTS(c.Nam, c.Thang, 1) FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = @iNhanSuId AND ISNULL(c.IsDeleted, 0) = 0
    ) x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId LEFT JOIN dbo.DM_DONVI dv ON dv.Id = d.DonViId
    GROUP BY d.Id, d.MaDuAn, d.TenDuAn, dv.TenGoi
    ORDER BY MAX(x.Tu) DESC;
END
GO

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
      AND (@tim IS NULL OR t.HoTen COLLATE Vietnamese_CI_AI LIKE @tim OR t.MaNhanSu COLLATE Vietnamese_CI_AI LIKE @tim
           OR t.CCCD LIKE @tim OR t.SoDienThoai LIKE @tim OR t.Email LIKE @tim OR t.TenGoiKhac COLLATE Vietnamese_CI_AI LIKE @tim)
      AND (@loi IS NULL
           OR (@loi = ''THIEU_DV'' AND t.DonViId IS NULL)
           OR (@loi = ''THIEU_PB'' AND t.PhongBanId IS NULL)
           OR (@loi = ''PB_LECH'' AND p.DonViId <> t.DonViId)
           OR (@loi = ''PB_NGUNG'' AND (p.IsActived = 0 OR p.IsDeleted = 1))
           OR (@loi = ''TK_LECH'' AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.NhanSuId = t.Id AND ISNULL(k.IsDeleted, 0) = 0
                    AND (ISNULL(CAST(k.DonViId AS VARCHAR(36)), '''') <> ISNULL(CAST(t.DonViId AS VARCHAR(36)), '''')
                      OR ISNULL(CAST(k.PhongBanId AS VARCHAR(36)), '''') <> ISNULL(CAST(t.PhongBanId AS VARCHAR(36)), ''''))))
           OR (@loi = ''CX_CHUALOAI'' AND t.LoaiNhanVienId IS NULL)
           OR (@loi = ''CX_TV_LECH'' AND t.LoaiNhanVienId <> 9 AND EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0))
           OR (@loi = ''CX_TL_LECH'' AND t.LoaiNhanVienId = 9 AND EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG l WHERE l.NhanSuId = t.Id AND ISNULL(l.IsDeleted, 0) = 0))
           OR (@loi = ''TV_THIEU_CCCD'' AND NULLIF(LTRIM(RTRIM(t.CCCD)), N'''') IS NULL)
           OR (@loi = ''TV_THIEU_NH'' AND (NULLIF(LTRIM(RTRIM(t.SoTaiKhoan)), N'''') IS NULL OR NULLIF(LTRIM(RTRIM(t.NganHang)), N'''') IS NULL))
           OR (@loi = ''TV_THIEU_MST'' AND NULLIF(LTRIM(RTRIM(t.MaSoThueCaNhan)), N'''') IS NULL)
           OR (@loi = ''TV_CHUACHI_3T'' AND t.IsActived = 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.Nam * 100 + c.Thang > @moc3)))'
        + CASE WHEN @iThieuCot IS NULL THEN N'' ELSE N'
      AND NULLIF(LTRIM(RTRIM(CONVERT(NVARCHAR(MAX), t.' + QUOTENAME(@iThieuCot) + N'))), N'''') IS NULL' END;
    EXEC sp_executesql @sql, N'@trangThai INT, @donVi UNIQUEIDENTIFIER, @phong UNIQUEIDENTIFIER, @loaiNV INT, @tim NVARCHAR(210), @loi VARCHAR(20), @khoi VARCHAR(10), @moc3 INT, @duAn UNIQUEIDENTIFIER',
        @iTrangThai, @iDonViId, @iPhongBanId, @iLoaiNV, @tim, @iLoi, @iKhoi, @moc3, @iDuAnId;

    SELECT CAST(t.Id AS VARCHAR(36)) Id, t.MaNhanSu, t.HoTen, t.NgaySinh, t.GioiTinhId, t.CCCD, t.SoDienThoai, t.Email,
           CAST(t.DonViId AS VARCHAR(36)) DonViId, dv.TenGoi DonVi, CAST(t.PhongBanId AS VARCHAR(36)) PhongBanId, pb.TenGoi PhongBan,
           cv.TenChucVu ChucVu, t.LoaiNhanVienId, t.IsActived, t.NgayVaoCty, t.HinhAnh, t.NgaySua,
           dd.Co SoCo, dd.Tong SoBatBuoc,
           CASE WHEN t.LoaiNhanVienId IS NULL THEN 'CHUAXAC' WHEN t.LoaiNhanVienId = 9 THEN 'THOIVU' ELSE 'TRALUONG' END Khoi,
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
    ORDER BY CASE WHEN @iSapXep = 'ma' THEN t.MaNhanSu END, CASE WHEN @iSapXep = 'moi' THEN t.NgaySua END DESC,
             CASE WHEN @iSapXep = 'dodu' THEN dd.Co END, CASE WHEN @iSapXep = 'chigan' THEN tv.ThangGanNhat END DESC, t.HoTen, t.MaNhanSu
    OFFSET (@iTrang - 1) * @iSoDong ROWS FETCH NEXT @iSoDong ROWS ONLY;

    SELECT COUNT(*) Tong FROM #ds;
END
GO
