/* =====================================================================================================================
   03/12/2026 — NHÂN SỰ: QUẢN LÝ TÁCH BẠCH «NHÂN SỰ TRẢ LƯƠNG» và «THỜI VỤ» (CHỈ ĐỌC — giữ nguyên dữ liệu)
   Khối xác định theo dữ liệu sẵn có, không thêm/sửa cột:
     THOIVU   = LoaiNhanVienId = 9 (Thời vụ — số hoá…), chi trả theo HR_THOIVU_CHITRA (tháng · dự án · chứng từ)
     TRALUONG = các loại còn lại (chính thức, thử việc, CTV, khoán, ngày…), chi trả theo bảng lương / HR_TRALUONG_THANG
   - sp_HR_NSN_DanhSach: thêm @iKhoi (NULL = như cũ) + cột thời vụ (tháng chi gần nhất, dự án gần nhất, số tháng, tổng thực nhận)
     + mã lọc @iLoi cho thời vụ: TV_THIEU_CCCD · TV_THIEU_NH · TV_THIEU_MST · TV_CHUACHI_3T.
   - sp_HT_ToChuc_KiemTra: thêm @iKhoi (NULL = như cũ). TRALUONG: kiểm tra tổ chức chỉ trên khối trả lương; THOIVU: kiểm tra hồ sơ chi trả.
   - sp_HR_NSN_ThoiVu_ChiTra(@iNhanSuId): lịch sử chi trả thời vụ của 1 người (+ tổng theo dự án).
   - sp_HR_NSN_Khoi_Dem: số người mỗi khối (đang làm / tổng) cho công tắc.
   CREATE OR ALTER — y hệt DEV + PROD. Không ghi dữ liệu.
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_Khoi_Dem
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CASE WHEN LoaiNhanVienId = 9 THEN 'THOIVU' ELSE 'TRALUONG' END Khoi,
           COUNT(*) Tong, SUM(CASE WHEN IsActived = 1 THEN 1 ELSE 0 END) DangLam
    FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0
    GROUP BY CASE WHEN LoaiNhanVienId = 9 THEN 'THOIVU' ELSE 'TRALUONG' END;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DanhSach
    @iUserName VARCHAR(256), @iTim NVARCHAR(200) = NULL, @iDonViId UNIQUEIDENTIFIER = NULL, @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iTrangThai INT = 1, @iLoaiNV INT = NULL, @iThieuCot SYSNAME = NULL, @iLoi VARCHAR(20) = NULL,
    @iSapXep VARCHAR(20) = 'ten', @iTrang INT = 1, @iSoDong INT = 100, @iKhoi VARCHAR(10) = NULL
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
      AND (@khoi IS NULL OR (@khoi = ''THOIVU'' AND t.LoaiNhanVienId = 9) OR (@khoi = ''TRALUONG'' AND ISNULL(t.LoaiNhanVienId, 0) <> 9))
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
           OR (@loi = ''TV_THIEU_CCCD'' AND NULLIF(LTRIM(RTRIM(t.CCCD)), N'''') IS NULL)
           OR (@loi = ''TV_THIEU_NH'' AND (NULLIF(LTRIM(RTRIM(t.SoTaiKhoan)), N'''') IS NULL OR NULLIF(LTRIM(RTRIM(t.NganHang)), N'''') IS NULL))
           OR (@loi = ''TV_THIEU_MST'' AND NULLIF(LTRIM(RTRIM(t.MaSoThueCaNhan)), N'''') IS NULL)
           OR (@loi = ''TV_CHUACHI_3T'' AND t.IsActived = 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.Nam * 100 + c.Thang > @moc3)))'
        + CASE WHEN @iThieuCot IS NULL THEN N'' ELSE N'
      AND NULLIF(LTRIM(RTRIM(CONVERT(NVARCHAR(MAX), t.' + QUOTENAME(@iThieuCot) + N'))), N'''') IS NULL' END;
    EXEC sp_executesql @sql, N'@trangThai INT, @donVi UNIQUEIDENTIFIER, @phong UNIQUEIDENTIFIER, @loaiNV INT, @tim NVARCHAR(210), @loi VARCHAR(20), @khoi VARCHAR(10), @moc3 INT',
        @iTrangThai, @iDonViId, @iPhongBanId, @iLoaiNV, @tim, @iLoi, @iKhoi, @moc3;

    SELECT CAST(t.Id AS VARCHAR(36)) Id, t.MaNhanSu, t.HoTen, t.NgaySinh, t.GioiTinhId, t.CCCD, t.SoDienThoai, t.Email,
           CAST(t.DonViId AS VARCHAR(36)) DonViId, dv.TenGoi DonVi, CAST(t.PhongBanId AS VARCHAR(36)) PhongBanId, pb.TenGoi PhongBan,
           cv.TenChucVu ChucVu, t.LoaiNhanVienId, t.IsActived, t.NgayVaoCty, t.HinhAnh, t.NgaySua,
           dd.Co SoCo, dd.Tong SoBatBuoc,
           CASE WHEN t.LoaiNhanVienId = 9 THEN 'THOIVU' ELSE 'TRALUONG' END Khoi,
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

-- Lịch sử chi trả thời vụ của 1 người (chỉ đọc)
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_ThoiVu_ChiTra
    @iNhanSuId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT c.Nam, c.Thang, d.MaDuAn, d.TenDuAn, c.NoiDung, c.ThanhTien, c.DaTamUng, c.ThueTncn, c.ThucNhan, c.SoTaiKhoan, c.NganHang, c.Nguon,
           CAST(c.TepId AS VARCHAR(36)) TepId, c.NgayChi
    FROM dbo.HR_THOIVU_CHITRA c LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    WHERE c.NhanSuId = @iNhanSuId AND ISNULL(c.IsDeleted, 0) = 0
    ORDER BY c.Nam DESC, c.Thang DESC, d.MaDuAn;
    SELECT d.MaDuAn, d.TenDuAn, COUNT(DISTINCT c.Nam * 100 + c.Thang) SoThang, SUM(c.ThanhTien) ThanhTien, SUM(c.ThueTncn) Thue, SUM(c.ThucNhan) ThucNhan
    FROM dbo.HR_THOIVU_CHITRA c LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    WHERE c.NhanSuId = @iNhanSuId AND ISNULL(c.IsDeleted, 0) = 0
    GROUP BY d.MaDuAn, d.TenDuAn ORDER BY SUM(c.ThucNhan) DESC;
END
GO

-- Kiểm tra theo khối (NULL = như cũ, toàn bộ). TRALUONG: tổ chức chỉ khối trả lương; THOIVU: hồ sơ chi trả thời vụ.
CREATE OR ALTER PROCEDURE dbo.sp_HT_ToChuc_KiemTra
    @iUserName VARCHAR(256) = NULL, @iKhoi VARCHAR(10) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @moc3 INT = YEAR(DATEADD(MONTH, -3, GETDATE())) * 100 + MONTH(DATEADD(MONTH, -3, GETDATE()));
    SELECT t.* INTO #ns FROM dbo.THONGTINNHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0
       AND (@iKhoi IS NULL OR (@iKhoi = 'THOIVU' AND t.LoaiNhanVienId = 9) OR (@iKhoi = 'TRALUONG' AND ISNULL(t.LoaiNhanVienId, 0) <> 9));

    IF @iKhoi = 'THOIVU'
        SELECT Ma, Ten, MoTa, SoLuong, MucDo FROM (
            SELECT 'TV_THIEU_CCCD' Ma, N'Thiếu số CCCD' Ten, N'Cần CCCD để lập chứng từ chi và khấu trừ thuế.' MoTa,
                   (SELECT COUNT(*) FROM #ns WHERE NULLIF(LTRIM(RTRIM(CCCD)), N'') IS NULL) SoLuong, 'bad' MucDo
            UNION ALL SELECT 'TV_THIEU_NH', N'Thiếu tài khoản ngân hàng', N'Chi chuyển khoản cần số tài khoản + ngân hàng.',
                   (SELECT COUNT(*) FROM #ns WHERE NULLIF(LTRIM(RTRIM(SoTaiKhoan)), N'') IS NULL OR NULLIF(LTRIM(RTRIM(NganHang)), N'') IS NULL), 'warn'
            UNION ALL SELECT 'TV_THIEU_MST', N'Thiếu mã số thuế cá nhân', N'Khấu trừ 10% TNCN khi chi từ 2 triệu đồng trở lên cần MST (hoặc CCCD).',
                   (SELECT COUNT(*) FROM #ns WHERE NULLIF(LTRIM(RTRIM(MaSoThueCaNhan)), N'') IS NULL), 'info'
            UNION ALL SELECT 'TV_CHUACHI_3T', N'Đang làm nhưng 3 tháng chưa chi trả', N'Kiểm tra còn làm việc thực tế hay cần chuyển trạng thái nghỉ.',
                   (SELECT COUNT(*) FROM #ns n WHERE n.IsActived = 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = n.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.Nam * 100 + c.Thang > @moc3)), 'warn'
        ) x;
    ELSE
        SELECT Ma, Ten, MoTa, SoLuong, MucDo FROM (
            SELECT 'THIEU_DV' Ma, N'Nhân sự chưa gắn đơn vị' Ten, N'Mỗi nhân sự phải thuộc 1 đơn vị (công ty).' MoTa,
                   (SELECT COUNT(*) FROM #ns WHERE DonViId IS NULL) SoLuong, 'bad' MucDo
            UNION ALL SELECT 'THIEU_PB', N'Nhân sự chưa gắn phòng ban', N'Chọn phòng ban thuộc đúng đơn vị của người đó.',
                   (SELECT COUNT(*) FROM #ns WHERE PhongBanId IS NULL), 'warn'
            UNION ALL SELECT 'PB_LECH', N'Phòng ban không thuộc đơn vị của nhân sự', N'Phòng ban phải nằm trong đơn vị đã gắn.',
                   (SELECT COUNT(*) FROM #ns t JOIN dbo.DM_PHONGBAN p ON p.Id = t.PhongBanId WHERE p.DonViId <> t.DonViId), 'bad'
            UNION ALL SELECT 'PB_NGUNG', N'Nhân sự ở phòng ban đã ngừng / đã xoá', N'Chuyển sang phòng ban đang hoạt động.',
                   (SELECT COUNT(*) FROM #ns t JOIN dbo.DM_PHONGBAN p ON p.Id = t.PhongBanId WHERE p.IsActived = 0 OR p.IsDeleted = 1), 'bad'
            UNION ALL SELECT 'TK_LECH', N'Tài khoản lệch đơn vị / phòng ban với hồ sơ', N'Tài khoản đăng nhập phải cùng đơn vị, phòng ban với hồ sơ nhân sự (quyền, lọc dữ liệu theo đơn vị).',
                   (SELECT COUNT(*) FROM #ns t WHERE EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.NhanSuId = t.Id AND ISNULL(k.IsDeleted, 0) = 0
                        AND (ISNULL(CAST(k.DonViId AS VARCHAR(36)), '') <> ISNULL(CAST(t.DonViId AS VARCHAR(36)), '') OR ISNULL(CAST(k.PhongBanId AS VARCHAR(36)), '') <> ISNULL(CAST(t.PhongBanId AS VARCHAR(36)), '')))), 'warn'
            UNION ALL SELECT 'DV_RONG', N'Đơn vị không có nhân sự / tài khoản / phòng ban', N'Kiểm tra lại: ngừng dùng nếu không còn hoạt động.',
                   (SELECT COUNT(*) FROM dbo.DM_DONVI d WHERE d.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.DonViId = d.Id AND ISNULL(n.IsDeleted, 0) = 0)
                        AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN n WHERE n.DonViId = d.Id AND ISNULL(n.IsDeleted, 0) = 0) AND NOT EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN p WHERE p.DonViId = d.Id AND p.IsDeleted = 0)), 'info'
            UNION ALL SELECT 'PB_RONG', N'Phòng ban chưa có nhân sự', N'Phòng ban mới lập hoặc đã giải thể — ngừng dùng nếu không còn hoạt động.',
                   (SELECT COUNT(*) FROM dbo.DM_PHONGBAN p WHERE p.IsDeleted = 0 AND p.IsActived = 1 AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.PhongBanId = p.Id AND ISNULL(n.IsDeleted, 0) = 0)), 'info'
        ) x;

    -- cơ cấu: đơn vị → phòng ban kèm số nhân sự (theo khối)
    SELECT CAST(d.Id AS VARCHAR(36)) DonViId, d.TenGoi DonVi, d.MaSoThue, d.IsActived DonViHoatDong,
           CAST(p.Id AS VARCHAR(36)) PhongBanId, p.Ma, p.TenGoi PhongBan, p.IsActived PhongHoatDong, p.SoLuongDinhBien,
           (SELECT COUNT(*) FROM #ns n WHERE n.PhongBanId = p.Id AND n.IsActived = 1) DangLam,
           (SELECT COUNT(*) FROM #ns n WHERE n.PhongBanId = p.Id) TongNS,
           (SELECT COUNT(*) FROM #ns n WHERE n.DonViId = d.Id AND n.PhongBanId IS NULL) DonViThieuPB
    FROM dbo.DM_DONVI d LEFT JOIN dbo.DM_PHONGBAN p ON p.DonViId = d.Id AND p.IsDeleted = 0
    WHERE d.IsDeleted = 0
    ORDER BY d.TenGoi, p.TenGoi;
END
GO
