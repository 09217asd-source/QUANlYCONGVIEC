/* =====================================================================================================================
   03/12/2026 — NHÂN SỰ: khối «CHƯA PHÂN LOẠI / LỆCH» + quản lý ĐỐI TƯỢNG THEO DỰ ÁN do công ty quản lý
   - Khối CHUAXAC: chưa có loại NV · loại trả lương mà có chi trả thời vụ · loại thời vụ mà có trong bảng trả lương (chip lọc CX_*).
   - Gán loại NV nhanh (từng người / hàng loạt) CHỈ khi người đó CHƯA có loại; đã có loại → đổi ở hồ sơ đầy đủ (giữ diễn biến loại).
   - Lọc theo DỰ ÁN (danh mục DUAN, ChaId = công ty quản lý dự án): người được phân công (DUAN_QUANLYDUAN_PHANCONGNHANSU qua tài khoản)
     hoặc có chi trả thời vụ ở dự án; cột SoDuAn.
   Không ghi dữ liệu khi chạy script. CREATE OR ALTER — y hệt DEV + PROD.
   ===================================================================================================================== */
CREATE OR ALTER FUNCTION dbo.fn_HR_NSN_DanhMuc()
RETURNS TABLE
AS RETURN
(
    SELECT 'DONVI' Nguon, CAST(Id AS VARCHAR(36)) Value, TenGoi Text, CAST(NULL AS VARCHAR(36)) ChaId FROM dbo.DM_DONVI WHERE IsDeleted = 0 AND IsActived = 1
    UNION ALL SELECT 'PHONGBAN', CAST(Id AS VARCHAR(36)), TenGoi + ISNULL(N' (' + NULLIF(Ma, '') + N')', N''), CAST(DonViId AS VARCHAR(36)) FROM dbo.DM_PHONGBAN WHERE IsDeleted = 0 AND IsActived = 1
    UNION ALL SELECT 'CHUCVU', CAST(Id AS VARCHAR(36)), TenChucVu, NULL FROM dbo.DM_CHUCVU WHERE IsDeleted = 0 AND IsActived = 1
    UNION ALL SELECT 'CHUCDANH', CAST(Id AS VARCHAR(36)), TenGoi, NULL FROM dbo.DM_CHUCDANH WHERE ISNULL(IsDeleted, 0) = 0
    UNION ALL SELECT 'DANTOC', CAST(Id AS VARCHAR(36)), TenGoi, NULL FROM dbo.DM_DANTOC WHERE ISNULL(IsDeleted, 0) = 0
    UNION ALL SELECT 'TONGIAO', CAST(Id AS VARCHAR(36)), TenGoi, NULL FROM dbo.DM_TONGIAO WHERE ISNULL(IsDeleted, 0) = 0
    UNION ALL SELECT 'QUOCTICH', CAST(Id AS VARCHAR(36)), ISNULL(NULLIF(TenNuoc_TiengViet, N''), TenGoi), NULL FROM dbo.DM_QUOCTICH
    UNION ALL SELECT 'NGACH', CAST(Id AS VARCHAR(36)), TenNgach, NULL FROM dbo.DM_NGACHLUONG WHERE IsDeleted = 0
    UNION ALL SELECT 'PHUCAP', CAST(Id AS VARCHAR(36)), TenPhuCap, NULL FROM dbo.HR_DM_PHUCAP WHERE IsDeleted = 0
    UNION ALL SELECT 'HONNHAN', CAST(Id AS VARCHAR(36)), TenGoi, NULL FROM dbo.SYS_NHANSU_TINHTRANGHONNHAN WHERE IsDeleted = 0
    UNION ALL SELECT 'TRINHDO', CAST(Id AS VARCHAR(36)), TenGoi, NULL FROM dbo.SYS_NHANSU_TRINHDOCHUYENMON WHERE IsDeleted = 0
    UNION ALL SELECT 'NHANUOC', CAST(Id AS VARCHAR(36)), TenGoi, NULL FROM dbo.SYS_NHANSU_QUANLYNHANUOC WHERE IsDeleted = 0
    UNION ALL SELECT 'DUAN', CAST(Id AS VARCHAR(36)), ISNULL(MaDuAn + N' — ', N'') + ISNULL(TenDuAn, N''), CAST(DonViId AS VARCHAR(36)) FROM dbo.DUAN_QUANLYDUAN WHERE ISNULL(IsDeleted, 0) = 0
    UNION ALL SELECT x.Nguon, x.Value, x.Text, NULL FROM (VALUES
        ('GIOITINH', '0', N'Nam'), ('GIOITINH', '1', N'Nữ'), ('GIOITINH', '2', N'Khác'),
        ('LOAIHD', '1', N'Thử việc'), ('LOAIHD', '2', N'Xác định thời hạn'), ('LOAIHD', '3', N'Không xác định thời hạn'),
        ('HTTL', '1', N'Chuyển khoản'), ('HTTL', '2', N'Tiền mặt'),
        ('LOAINV', '1', N'Chính thức'), ('LOAINV', '2', N'Thử việc'), ('LOAINV', '3', N'Cộng tác viên'), ('LOAINV', '4', N'Tập sự'),
        ('LOAINV', '5', N'Thực tập tại Công ty'), ('LOAINV', '6', N'Không trả lương'), ('LOAINV', '7', N'Trả lương theo ngày'),
        ('LOAINV', '8', N'Trả lương khoán theo tháng'), ('LOAINV', '9', N'Thời vụ (số hoá…)'),
        ('NHOMMAU', 'A', N'A'), ('NHOMMAU', 'B', N'B'), ('NHOMMAU', 'AB', N'AB'), ('NHOMMAU', 'O', N'O'),
        ('TRANGTHAI', '1', N'Đang làm việc'), ('TRANGTHAI', '0', N'Đã nghỉ')
    ) x (Nguon, Value, Text)
);
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_Khoi_Dem
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CASE WHEN LoaiNhanVienId = 9 THEN 'THOIVU' ELSE 'TRALUONG' END Khoi,
           COUNT(*) Tong, SUM(CASE WHEN IsActived = 1 THEN 1 ELSE 0 END) DangLam
    FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND LoaiNhanVienId IS NOT NULL
    GROUP BY CASE WHEN LoaiNhanVienId = 9 THEN 'THOIVU' ELSE 'TRALUONG' END
    UNION ALL
    -- CHƯA PHÂN LOẠI / LỆCH: chưa có loại NV · loại trả lương mà có chi trả thời vụ · loại thời vụ mà có trong bảng trả lương
    SELECT 'CHUAXAC', COUNT(*), SUM(CASE WHEN t.IsActived = 1 THEN 1 ELSE 0 END)
    FROM dbo.THONGTINNHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND (t.LoaiNhanVienId IS NULL
        OR (t.LoaiNhanVienId <> 9 AND EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0))
        OR (t.LoaiNhanVienId = 9 AND EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG l WHERE l.NhanSuId = t.Id AND ISNULL(l.IsDeleted, 0) = 0)));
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
      AND (@duAn IS NULL OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc JOIN dbo.TAIKHOAN k ON k.Id = pc.NhanSuId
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
                                                 UNION ALL SELECT c.DuAnId FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0) x2) SoDuAn,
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
CREATE OR ALTER PROCEDURE dbo.sp_HT_ToChuc_KiemTra
    @iUserName VARCHAR(256) = NULL, @iKhoi VARCHAR(10) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @moc3 INT = YEAR(DATEADD(MONTH, -3, GETDATE())) * 100 + MONTH(DATEADD(MONTH, -3, GETDATE()));
    SELECT t.* INTO #ns FROM dbo.THONGTINNHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0
       AND (@iKhoi IS NULL OR @iKhoi = 'CHUAXAC' OR (@iKhoi = 'THOIVU' AND t.LoaiNhanVienId = 9) OR (@iKhoi = 'TRALUONG' AND t.LoaiNhanVienId IS NOT NULL AND t.LoaiNhanVienId <> 9));

    IF @iKhoi = 'CHUAXAC'
    BEGIN
        SELECT Ma, Ten, MoTa, SoLuong, MucDo FROM (
            SELECT 'CX_CHUALOAI' Ma, N'Chưa có loại nhân viên' Ten, N'Chọn loại để xếp vào khối trả lương hoặc thời vụ (sửa nhanh được, có nhật ký).' MoTa,
                   (SELECT COUNT(*) FROM #ns WHERE LoaiNhanVienId IS NULL) SoLuong, 'bad' MucDo
            UNION ALL SELECT 'CX_TV_LECH', N'Loại trả lương nhưng có chi trả thời vụ', N'Kiểm tra: nhân viên làm thêm thời vụ (đúng) hay thực chất là người thời vụ (đổi loại ở hồ sơ đầy đủ để giữ diễn biến).',
                   (SELECT COUNT(*) FROM #ns t WHERE t.LoaiNhanVienId <> 9 AND EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0)), 'warn'
            UNION ALL SELECT 'CX_TL_LECH', N'Loại thời vụ nhưng có trong bảng trả lương', N'Kiểm tra: đã chuyển sang trả lương (đổi loại ở hồ sơ đầy đủ) hay bảng trả lương ghi nhầm.',
                   (SELECT COUNT(*) FROM #ns t WHERE t.LoaiNhanVienId = 9 AND EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG l WHERE l.NhanSuId = t.Id AND ISNULL(l.IsDeleted, 0) = 0)), 'warn'
        ) x;
        SELECT CAST(NULL AS VARCHAR(36)) DonViId WHERE 1 = 0;
        RETURN;
    END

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
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_Luu
    @iUserName VARCHAR(256), @iIds NVARCHAR(MAX), @iCot SYSNAME, @iGiaTri NVARCHAR(MAX) = NULL, @iGhiChu NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @kieu VARCHAR(10), @nguon VARCHAR(30), @choSua BIT, @nhan NVARCHAR(200), @bb BIT;
    SELECT @kieu = Kieu, @nguon = Nguon, @choSua = ChoSua, @nhan = Nhan, @bb = BatBuoc FROM dbo.HR_NHANSU_TRUONG WHERE Cot = @iCot;
    IF @kieu IS NULL THROW 52101, N'Trường không có trong danh mục sửa nhanh.', 1;
    IF @choSua = 0 AND NOT (@iCot = 'LoaiNhanVienId' AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t JOIN STRING_SPLIT(@iIds, ',') s ON TRY_CAST(LTRIM(RTRIM(s.value)) AS UNIQUEIDENTIFIER) = t.Id WHERE t.LoaiNhanVienId IS NOT NULL))
        THROW 52102, N'Trường này chỉ xem ở đây — sửa ở quá trình lương / hợp đồng / đợt làm việc để giữ lịch sử theo ngày.', 1;

    DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ds SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(@iIds, ',') WHERE TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) IS NOT NULL;
    DELETE d FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = d.Id AND ISNULL(t.IsDeleted, 0) = 0);
    DECLARE @n INT = (SELECT COUNT(*) FROM @ds);
    IF @n = 0 THROW 52103, N'Chưa chọn nhân sự.', 1;
    IF @n > 2000 THROW 52104, N'Mỗi lần sửa hàng loạt tối đa 2.000 người.', 1;

    DECLARE @v NVARCHAR(MAX) = NULLIF(LTRIM(RTRIM(@iGiaTri)), N'');
    IF @v IS NULL AND @bb = 1 THROW 52105, N'Trường bắt buộc — không được để trống.', 1;
    -- kiểm kiểu
    IF @v IS NOT NULL AND @kieu = 'date' AND TRY_CONVERT(DATE, @v, 23) IS NULL AND TRY_CONVERT(DATE, @v, 103) IS NULL THROW 52106, N'Ngày không hợp lệ (dd/MM/yyyy).', 1;
    IF @v IS NOT NULL AND @kieu = 'date' SET @v = CONVERT(VARCHAR(10), ISNULL(TRY_CONVERT(DATE, @v, 23), TRY_CONVERT(DATE, @v, 103)), 23);
    IF @v IS NOT NULL AND @kieu = 'so' AND TRY_CONVERT(FLOAT, REPLACE(@v, ',', '.')) IS NULL THROW 52107, N'Giá trị phải là số.', 1;
    IF @v IS NOT NULL AND @kieu = 'so' SET @v = CONVERT(NVARCHAR(50), CAST(TRY_CONVERT(FLOAT, REPLACE(@v, ',', '.')) AS DECIMAL(19,4)));
    IF @v IS NOT NULL AND @kieu = 'bit' AND @v NOT IN ('0', '1') THROW 52108, N'Giá trị chỉ là Có / Không.', 1;
    IF @v IS NOT NULL AND @kieu = 'chon' AND NOT EXISTS (SELECT 1 FROM dbo.fn_HR_NSN_DanhMuc() WHERE Nguon = @nguon AND Value = @v)
        THROW 52109, N'Giá trị không có trong danh mục (hoặc đã ngừng dùng).', 1;
    -- ràng buộc riêng
    IF @iCot = 'MaNhanSu' AND @n > 1 THROW 52110, N'Mã nhân sự chỉ sửa từng người.', 1;
    IF @iCot = 'MaNhanSu' AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.MaNhanSu = @v AND t.Id NOT IN (SELECT Id FROM @ds))
        THROW 52111, N'Mã nhân sự đã có người dùng.', 1;
    IF @iCot = 'CCCD' AND @n > 1 THROW 52112, N'Số CCCD chỉ sửa từng người.', 1;
    IF @iCot = 'PhongBanId' AND @v IS NOT NULL AND EXISTS (SELECT 1 FROM @ds d JOIN dbo.THONGTINNHANSU t ON t.Id = d.Id JOIN dbo.DM_PHONGBAN p ON p.Id = CAST(@v AS UNIQUEIDENTIFIER)
                                                          WHERE t.DonViId IS NULL OR t.DonViId <> p.DonViId)
        THROW 52113, N'Phòng ban phải thuộc đơn vị của nhân sự — đổi đơn vị trước (hoặc chọn phòng ban đúng đơn vị).', 1;

    DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @boPB INT = 0, @c NVARCHAR(MAX);
    DECLARE @kieuSql NVARCHAR(100) = (SELECT CASE ty.name WHEN 'nvarchar' THEN 'NVARCHAR(MAX)' WHEN 'varchar' THEN 'VARCHAR(MAX)' WHEN 'datetime' THEN 'DATETIME'
                                                        WHEN 'date' THEN 'DATE' WHEN 'decimal' THEN 'DECIMAL(' + CAST(c.precision AS VARCHAR) + ',' + CAST(c.scale AS VARCHAR) + ')'
                                                        ELSE ty.name END
                                      FROM sys.columns c JOIN sys.types ty ON ty.user_type_id = c.user_type_id
                                      WHERE c.object_id = OBJECT_ID('dbo.THONGTINNHANSU') AND c.name = @iCot);
    IF @kieuSql IS NULL THROW 52114, N'Không tìm thấy cột.', 1;

    BEGIN TRAN;
        -- nhật ký giá trị cũ → mới (chỉ người thật sự đổi)
        SET @c = N'
        INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
        SELECT @lo, t.Id, @cot, NULLIF(LTRIM(RTRIM(' + CASE WHEN @kieu = 'date' THEN N'CONVERT(VARCHAR(10), t.' + QUOTENAME(@iCot) + N', 23)' WHEN @kieu = 'so' THEN N'CONVERT(NVARCHAR(50), CAST(t.' + QUOTENAME(@iCot) + N' AS DECIMAL(19,4)))' ELSE N'CONVERT(NVARCHAR(MAX), t.' + QUOTENAME(@iCot) + N')' END + N')), N''''), @v, @gc, @u
        FROM dbo.THONGTINNHANSU t JOIN @ids d ON d.Id = t.Id
        WHERE ISNULL(' + CASE WHEN @kieu = 'date' THEN N'CONVERT(VARCHAR(10), t.' + QUOTENAME(@iCot) + N', 23)' WHEN @kieu = 'so' THEN N'CONVERT(NVARCHAR(50), CAST(t.' + QUOTENAME(@iCot) + N' AS DECIMAL(19,4)))' ELSE N'CONVERT(NVARCHAR(MAX), t.' + QUOTENAME(@iCot) + N')' END + N', N''\x01'') <> ISNULL('
            + CASE WHEN @kieu = 'so' THEN N'CONVERT(NVARCHAR(50), CAST(@v AS DECIMAL(19,4)))' ELSE N'@v' END + N', N''\x01'');
        UPDATE t SET ' + QUOTENAME(@iCot) + N' = ' + CASE WHEN @kieu = 'date' THEN N'CAST(CONVERT(DATE, @v, 23) AS ' + @kieuSql + N')' ELSE N'CAST(@v AS ' + @kieuSql + N')' END + N', NgaySua = GETDATE(), NguoiSua = @u
        FROM dbo.THONGTINNHANSU t JOIN dbo.HR_NHANSU_SUANHANH_LS l ON l.NhanSuId = t.Id AND l.LoId = @lo;';
        DECLARE @ids dbo.HR_NSN_DS;
        INSERT @ids SELECT Id FROM @ds;
        EXEC sp_executesql @c, N'@lo UNIQUEIDENTIFIER, @cot SYSNAME, @v NVARCHAR(MAX), @gc NVARCHAR(500), @u VARCHAR(256), @ids dbo.HR_NSN_DS READONLY',
            @lo, @iCot, @v, @iGhiChu, @iUserName, @ids;

        -- đổi đơn vị: phòng ban cũ không thuộc đơn vị mới thì bỏ (ghi nhật ký cùng lô)
        IF @iCot = 'DonViId'
        BEGIN
            INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
            SELECT @lo, t.Id, 'PhongBanId', CAST(t.PhongBanId AS VARCHAR(36)), NULL, N'Tự bỏ: phòng ban không thuộc đơn vị mới', @iUserName
            FROM dbo.THONGTINNHANSU t JOIN @ds d ON d.Id = t.Id JOIN dbo.DM_PHONGBAN p ON p.Id = t.PhongBanId
            WHERE t.DonViId IS NULL OR p.DonViId <> t.DonViId;
            SET @boPB = @@ROWCOUNT;
            UPDATE t SET PhongBanId = NULL FROM dbo.THONGTINNHANSU t JOIN @ds d ON d.Id = t.Id JOIN dbo.DM_PHONGBAN p ON p.Id = t.PhongBanId
            WHERE t.DonViId IS NULL OR p.DonViId <> t.DonViId;
        END
    COMMIT;

    SELECT CAST(@lo AS VARCHAR(36)) LoId, @n SoChon,
           (SELECT COUNT(*) FROM dbo.HR_NHANSU_SUANHANH_LS WHERE LoId = @lo AND Cot = @iCot) SoDoi, @boPB SoBoPhongBan, @nhan Truong;
END
GO
