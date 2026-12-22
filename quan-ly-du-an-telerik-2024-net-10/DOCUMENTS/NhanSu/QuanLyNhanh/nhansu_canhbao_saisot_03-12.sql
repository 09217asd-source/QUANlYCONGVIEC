/* =====================================================================================================================
   03/12/2026 — NHÂN SỰ: CẢNH BÁO SAI SÓT DỮ LIỆU (chỉ đọc — DỮ LIỆU THẬT KHÔNG TỰ SỬA; người dùng bấm «Cập nhật» từng ô, có nhật ký + phục hồi)
   - Chip kiểm tra (sp_HT_ToChuc_KiemTra, khối TRALUONG / THOIVU): CCCD sai định dạng · CCCD trùng hồ sơ khác · lệch chứng từ chi trả (thời vụ)
     · SĐT / MST / email sai định dạng · ngày sinh bất thường; mã lọc tương ứng SS_* trong sp_HR_NSN_DanhSach.
   - sp_HR_NSN_CanhBao(@iNhanSuId): từng sai sót của 1 người (giá trị hồ sơ, giá trị gợi ý + nguồn) + ảnh CCCD khớp họ tên.
   (sp_HR_NSN_ThoiVu_BuHoSo tạo trước đó KHÔNG gắn giao diện — không bù tự động.)
   CREATE OR ALTER — y hệt DEV + PROD.
   ===================================================================================================================== */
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
            UNION ALL SELECT 'TV_THIEU_MST', N'Thiếu cả MST lẫn CCCD', N'Từ 01/07/2025 số CCCD (định danh cá nhân) dùng thay mã số thuế (TT 86/2024/TT-BTC) — chỉ cảnh báo khi thiếu cả hai.',
                   (SELECT COUNT(*) FROM #ns WHERE NULLIF(LTRIM(RTRIM(MaSoThueCaNhan)), N'') IS NULL AND NULLIF(LTRIM(RTRIM(CCCD)), N'') IS NULL), 'info'
            UNION ALL SELECT 'TV_CHUACHI_3T', N'Đang làm nhưng 3 tháng chưa chi trả', N'Kiểm tra còn làm việc thực tế hay cần chuyển trạng thái nghỉ.',
                   (SELECT COUNT(*) FROM #ns n WHERE n.IsActived = 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = n.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.Nam * 100 + c.Thang > @moc3)), 'warn'
            UNION ALL SELECT 'SS_CCCD_DINHDANG', N'CCCD sai định dạng', N'CCCD phải đủ 12 chữ số.', (SELECT COUNT(*) FROM #ns t WHERE NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND (LEN(NULLIF(LTRIM(RTRIM(t.CCCD)), N'')) <> 12 OR NULLIF(LTRIM(RTRIM(t.CCCD)), N'') LIKE '%[^0-9]%')), 'bad'
            UNION ALL SELECT 'SS_CCCD_TRUNG', N'CCCD trùng hồ sơ khác', N'Một số CCCD đang ghi cho 2 hồ sơ — kiểm tra trùng người hoặc gõ nhầm.', (SELECT COUNT(*) FROM #ns t WHERE NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU o WHERE ISNULL(o.IsDeleted, 0) = 0 AND o.Id <> t.Id AND LTRIM(RTRIM(o.CCCD)) = NULLIF(LTRIM(RTRIM(t.CCCD)), N''))), 'bad'
            UNION ALL SELECT 'SS_LECH_CT', N'Lệch với chứng từ chi trả', N'CCCD / số tài khoản trong hồ sơ khác chứng từ chi trả mới nhất — xác nhận giá trị đúng rồi cập nhật.', (SELECT COUNT(*) FROM #ns t WHERE EXISTS (SELECT 1 FROM (SELECT TOP 1 c.CCCD, c.SoTaiKhoan FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.Nam DESC, c.Thang DESC) x WHERE (NULLIF(LTRIM(RTRIM(x.CCCD)), N'') IS NOT NULL AND NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND LTRIM(RTRIM(x.CCCD)) <> NULLIF(LTRIM(RTRIM(t.CCCD)), N'')) OR (NULLIF(LTRIM(RTRIM(x.SoTaiKhoan)), N'') IS NOT NULL AND NULLIF(LTRIM(RTRIM(t.SoTaiKhoan)), N'') IS NOT NULL AND LTRIM(RTRIM(x.SoTaiKhoan)) <> LTRIM(RTRIM(t.SoTaiKhoan))))), 'warn'
            UNION ALL SELECT 'SS_LIENHE', N'SĐT / MST / email sai định dạng', N'SĐT 10 số bắt đầu bằng 0 · MST 10/13 số hoặc số CCCD 12 số · email có @.', (SELECT COUNT(*) FROM #ns t WHERE ((REPLACE(REPLACE(REPLACE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''), ' ', ''), '.', ''), '-', '')) IS NOT NULL AND (LEN(REPLACE(REPLACE(REPLACE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''), ' ', ''), '.', ''), '-', '')) <> 10 OR REPLACE(REPLACE(REPLACE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''), ' ', ''), '.', ''), '-', '') NOT LIKE '0%' OR REPLACE(REPLACE(REPLACE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''), ' ', ''), '.', ''), '-', '') LIKE '%[^0-9]%')) OR ((REPLACE(NULLIF(LTRIM(RTRIM(t.MaSoThueCaNhan)), N''), '-', '')) IS NOT NULL AND (LEN(REPLACE(NULLIF(LTRIM(RTRIM(t.MaSoThueCaNhan)), N''), '-', '')) NOT IN (10, 12, 13) OR REPLACE(NULLIF(LTRIM(RTRIM(t.MaSoThueCaNhan)), N''), '-', '') LIKE '%[^0-9]%')) OR (NULLIF(LTRIM(RTRIM(t.Email)), N'') IS NOT NULL AND t.Email NOT LIKE '%_@_%._%')), 'warn'
            UNION ALL SELECT 'SS_NGAYSINH', N'Ngày sinh bất thường', N'Tuổi dưới 15 hoặc trên 80 — có thể nhập nhầm năm.', (SELECT COUNT(*) FROM #ns t WHERE t.NgaySinh IS NOT NULL AND (DATEDIFF(YEAR, t.NgaySinh, GETDATE()) < 15 OR DATEDIFF(YEAR, t.NgaySinh, GETDATE()) > 80)), 'info'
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
            UNION ALL SELECT 'SS_CCCD_DINHDANG', N'CCCD sai định dạng', N'CCCD phải đủ 12 chữ số.', (SELECT COUNT(*) FROM #ns t WHERE NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND (LEN(NULLIF(LTRIM(RTRIM(t.CCCD)), N'')) <> 12 OR NULLIF(LTRIM(RTRIM(t.CCCD)), N'') LIKE '%[^0-9]%')), 'bad'
            UNION ALL SELECT 'SS_CCCD_TRUNG', N'CCCD trùng hồ sơ khác', N'Một số CCCD đang ghi cho 2 hồ sơ — kiểm tra trùng người hoặc gõ nhầm.', (SELECT COUNT(*) FROM #ns t WHERE NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU o WHERE ISNULL(o.IsDeleted, 0) = 0 AND o.Id <> t.Id AND LTRIM(RTRIM(o.CCCD)) = NULLIF(LTRIM(RTRIM(t.CCCD)), N''))), 'bad'
            UNION ALL SELECT 'SS_LIENHE', N'SĐT / MST / email sai định dạng', N'SĐT 10 số bắt đầu bằng 0 · MST 10/13 số hoặc số CCCD 12 số · email có @.', (SELECT COUNT(*) FROM #ns t WHERE ((REPLACE(REPLACE(REPLACE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''), ' ', ''), '.', ''), '-', '')) IS NOT NULL AND (LEN(REPLACE(REPLACE(REPLACE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''), ' ', ''), '.', ''), '-', '')) <> 10 OR REPLACE(REPLACE(REPLACE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''), ' ', ''), '.', ''), '-', '') NOT LIKE '0%' OR REPLACE(REPLACE(REPLACE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''), ' ', ''), '.', ''), '-', '') LIKE '%[^0-9]%')) OR ((REPLACE(NULLIF(LTRIM(RTRIM(t.MaSoThueCaNhan)), N''), '-', '')) IS NOT NULL AND (LEN(REPLACE(NULLIF(LTRIM(RTRIM(t.MaSoThueCaNhan)), N''), '-', '')) NOT IN (10, 12, 13) OR REPLACE(NULLIF(LTRIM(RTRIM(t.MaSoThueCaNhan)), N''), '-', '') LIKE '%[^0-9]%')) OR (NULLIF(LTRIM(RTRIM(t.Email)), N'') IS NOT NULL AND t.Email NOT LIKE '%_@_%._%')), 'warn'
            UNION ALL SELECT 'SS_NGAYSINH', N'Ngày sinh bất thường', N'Tuổi dưới 15 hoặc trên 80 — có thể nhập nhầm năm.', (SELECT COUNT(*) FROM #ns t WHERE t.NgaySinh IS NOT NULL AND (DATEDIFF(YEAR, t.NgaySinh, GETDATE()) < 15 OR DATEDIFF(YEAR, t.NgaySinh, GETDATE()) > 80)), 'info'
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
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_CanhBao
    @iNhanSuId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    -- chứng từ chi trả thời vụ mới nhất (có giá trị)
    DECLARE @ctCCCD NVARCHAR(50), @ctCCCDThang NVARCHAR(10), @ctSTK NVARCHAR(100), @ctNH NVARCHAR(200), @ctThang NVARCHAR(10);
    SELECT TOP 1 @ctCCCD = LTRIM(RTRIM(c.CCCD)), @ctCCCDThang = CONCAT(c.Thang, '/', c.Nam) FROM dbo.HR_THOIVU_CHITRA c
        WHERE c.NhanSuId = @iNhanSuId AND ISNULL(c.IsDeleted, 0) = 0 AND NULLIF(LTRIM(RTRIM(c.CCCD)), N'') IS NOT NULL ORDER BY c.Nam DESC, c.Thang DESC;
    SELECT TOP 1 @ctSTK = LTRIM(RTRIM(c.SoTaiKhoan)), @ctNH = NULLIF(LTRIM(RTRIM(c.NganHang)), N''), @ctThang = CONCAT(c.Thang, '/', c.Nam) FROM dbo.HR_THOIVU_CHITRA c
        WHERE c.NhanSuId = @iNhanSuId AND ISNULL(c.IsDeleted, 0) = 0 AND NULLIF(LTRIM(RTRIM(c.SoTaiKhoan)), N'') IS NOT NULL ORDER BY c.Nam DESC, c.Thang DESC;

    SELECT x.Ma, x.MucDo, x.Cot, x.Nhan, x.NoiDung, x.GiaTriHoSo, x.GiaTriGoiY
    FROM dbo.THONGTINNHANSU t
    CROSS APPLY (
        SELECT 'CCCD_THIEU' Ma, 'warn' MucDo, 'CCCD' Cot, N'Số CCCD' Nhan, N'Hồ sơ chưa có CCCD' + ISNULL(N' — chứng từ chi trả T' + @ctCCCDThang + N' ghi: ' + @ctCCCD, N'') NoiDung, CAST(NULL AS NVARCHAR(200)) GiaTriHoSo, @ctCCCD GiaTriGoiY
            WHERE NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NULL
        UNION ALL SELECT 'CCCD_DINHDANG', 'bad', 'CCCD', N'Số CCCD', N'CCCD «' + NULLIF(LTRIM(RTRIM(t.CCCD)), N'') + N'» không đủ 12 chữ số', NULLIF(LTRIM(RTRIM(t.CCCD)), N''), CASE WHEN @ctCCCD <> NULLIF(LTRIM(RTRIM(t.CCCD)), N'') THEN @ctCCCD END
            WHERE NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND (LEN(NULLIF(LTRIM(RTRIM(t.CCCD)), N'')) <> 12 OR NULLIF(LTRIM(RTRIM(t.CCCD)), N'') LIKE '%[^0-9]%')
        UNION ALL SELECT 'CCCD_TRUNG', 'bad', 'CCCD', N'Số CCCD', N'CCCD trùng với: ' + STUFF((SELECT N', ' + o.HoTen + ISNULL(N' (' + o.MaNhanSu + N')', N'') FROM dbo.THONGTINNHANSU o WHERE ISNULL(o.IsDeleted, 0) = 0 AND o.Id <> t.Id AND LTRIM(RTRIM(o.CCCD)) = NULLIF(LTRIM(RTRIM(t.CCCD)), N'') FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, N''), NULLIF(LTRIM(RTRIM(t.CCCD)), N''), NULL
            WHERE NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU o WHERE ISNULL(o.IsDeleted, 0) = 0 AND o.Id <> t.Id AND LTRIM(RTRIM(o.CCCD)) = NULLIF(LTRIM(RTRIM(t.CCCD)), N''))
        UNION ALL SELECT 'CCCD_LECH', 'warn', 'CCCD', N'Số CCCD', N'Hồ sơ ghi «' + NULLIF(LTRIM(RTRIM(t.CCCD)), N'') + N'», chứng từ chi trả T' + @ctCCCDThang + N' ghi «' + @ctCCCD + N'»', NULLIF(LTRIM(RTRIM(t.CCCD)), N''), @ctCCCD
            WHERE NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND @ctCCCD IS NOT NULL AND @ctCCCD <> NULLIF(LTRIM(RTRIM(t.CCCD)), N'')
        UNION ALL SELECT 'STK_THIEU', 'warn', 'SoTaiKhoan', N'Số tài khoản', N'Hồ sơ chưa có số tài khoản' + ISNULL(N' — chứng từ chi trả T' + @ctThang + N' ghi: ' + @ctSTK, N''), NULL, @ctSTK
            WHERE NULLIF(LTRIM(RTRIM(t.SoTaiKhoan)), N'') IS NULL AND (t.LoaiNhanVienId = 9 OR @ctSTK IS NOT NULL)
        UNION ALL SELECT 'STK_LECH', 'warn', 'SoTaiKhoan', N'Số tài khoản', N'Hồ sơ ghi «' + LTRIM(RTRIM(t.SoTaiKhoan)) + N'», chứng từ chi trả T' + @ctThang + N' ghi «' + @ctSTK + N'»', LTRIM(RTRIM(t.SoTaiKhoan)), @ctSTK
            WHERE NULLIF(LTRIM(RTRIM(t.SoTaiKhoan)), N'') IS NOT NULL AND @ctSTK IS NOT NULL AND @ctSTK <> LTRIM(RTRIM(t.SoTaiKhoan))
        UNION ALL SELECT 'NH_THIEU', 'warn', 'NganHang', N'Ngân hàng', N'Hồ sơ chưa có ngân hàng' + ISNULL(N' — chứng từ chi trả ghi: ' + @ctNH, N''), NULL, @ctNH
            WHERE NULLIF(LTRIM(RTRIM(t.NganHang)), N'') IS NULL AND (t.LoaiNhanVienId = 9 OR @ctNH IS NOT NULL)
        UNION ALL SELECT 'SDT_DINHDANG', 'warn', 'SoDienThoai', N'Số điện thoại', N'SĐT «' + t.SoDienThoai + N'» phải 10 số, bắt đầu bằng 0', t.SoDienThoai, NULL
            WHERE (REPLACE(REPLACE(REPLACE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''), ' ', ''), '.', ''), '-', '')) IS NOT NULL AND (LEN(REPLACE(REPLACE(REPLACE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''), ' ', ''), '.', ''), '-', '')) <> 10 OR REPLACE(REPLACE(REPLACE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''), ' ', ''), '.', ''), '-', '') NOT LIKE '0%' OR REPLACE(REPLACE(REPLACE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''), ' ', ''), '.', ''), '-', '') LIKE '%[^0-9]%')
        UNION ALL SELECT 'MST_DINHDANG', 'warn', 'MaSoThueCaNhan', N'Mã số thuế cá nhân', N'MST «' + t.MaSoThueCaNhan + N'» phải 10, 13 chữ số hoặc số CCCD 12 chữ số', t.MaSoThueCaNhan, NULL
            WHERE (REPLACE(NULLIF(LTRIM(RTRIM(t.MaSoThueCaNhan)), N''), '-', '')) IS NOT NULL AND (LEN(REPLACE(NULLIF(LTRIM(RTRIM(t.MaSoThueCaNhan)), N''), '-', '')) NOT IN (10, 12, 13) OR REPLACE(NULLIF(LTRIM(RTRIM(t.MaSoThueCaNhan)), N''), '-', '') LIKE '%[^0-9]%')
        UNION ALL SELECT 'EMAIL_DINHDANG', 'warn', 'Email', N'Email', N'Email «' + t.Email + N'» không hợp lệ', t.Email, NULL
            WHERE NULLIF(LTRIM(RTRIM(t.Email)), N'') IS NOT NULL AND t.Email NOT LIKE '%_@_%._%'
        UNION ALL SELECT 'NGAYSINH', 'info', 'NgaySinh', N'Ngày sinh', N'Ngày sinh ' + CONVERT(VARCHAR(10), t.NgaySinh, 103) + N' → ' + CAST(DATEDIFF(YEAR, t.NgaySinh, GETDATE()) AS NVARCHAR(5)) + N' tuổi — có thể nhập nhầm năm', CONVERT(VARCHAR(10), t.NgaySinh, 23), NULL
            WHERE t.NgaySinh IS NOT NULL AND (DATEDIFF(YEAR, t.NgaySinh, GETDATE()) < 15 OR DATEDIFF(YEAR, t.NgaySinh, GETDATE()) > 80)
    ) x
    WHERE t.Id = @iNhanSuId;

    -- ảnh CCCD khớp họ tên (để nhìn và nhập / đối chiếu số CCCD)
    DECLARE @ten NVARCHAR(255) = (SELECT LTRIM(RTRIM(HoTen)) FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId);
    SELECT TOP 8 h.DuongDan, h.Mat, h.TenFile, d.MaDuAn
    FROM dbo.HR_HOSO_CCCD h LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = h.DuAnId
    WHERE ISNULL(h.IsDeleted, 0) = 0 AND @ten IS NOT NULL AND h.HoTen COLLATE Vietnamese_CI_AI = @ten COLLATE Vietnamese_CI_AI
    ORDER BY h.Mat, h.NgayTao DESC;
END
GO
