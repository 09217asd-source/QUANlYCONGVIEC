/* P1-1 đợt 1 (12/12/2026) — BẢN MỚI — sinh bằng sysmenu_chucnang_thaycodecung_sinh.py DEV từ định nghĩa sống QUANLYDUAN_2024_DEV.
   Kèm sysmenu_chucnang_thaycodecung_12-12.sql (chạy trước). */
SET NOCOUNT ON;
GO
CREATE OR ALTER FUNCTION dbo.fn_QCV_GiaoViecMoi_CoQuyen (@UserName nvarchar(256), @DuAnId uniqueidentifier, @NguoiId uniqueidentifier)
RETURNS bit
AS
BEGIN
    /* 12/12/2026: thẩm quyền giao việc (popup «Giao việc mới»). @NguoiId NULL = chỉ hỏi có thẩm quyền chung / theo dự án. */
    IF @UserName IS NULL RETURN 0;
    IF dbo.fn_HT_LaCeoDonVi(@UserName) = 1 OR dbo.fn_HT_LaQuanTriHeThong(@UserName) = 1 OR dbo.fn_QCV_LaBanGiamDoc(@UserName) = 1 OR dbo.fn_HT_CoChucNang(@UserName, 'qlcv_giaoviectoancongtycontroller') = 1 RETURN 1;
    IF dbo.fn_HT_QuyenHieuLuc_Ma(@UserName, 'quanlycongvieccontroller') & 16 = 16 RETURN 1;
    IF @DuAnId IS NOT NULL AND dbo.fn_QCV_ChotKy_CoQuyen(@DuAnId, @UserName) = 1 RETURN 1;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @UserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL OR @NguoiId IS NULL OR @NguoiId = @me RETURN 0;
    /* cây cấp dưới (trực tiếp + uỷ quyền quản lý, đệ quy, chặn vòng lặp) — như sp_CheckIsLanhDaoCongViec */
    IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN t WHERE t.Id = @NguoiId AND t.NguoiQuanLyId = @me AND ISNULL(t.IsDeleted, 0) = 0)
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.TaiKhoanId = @NguoiId AND q.NguoiQuanLyId = @me AND ISNULL(q.IsDeleted, 0) = 0)
        RETURN 1;
    DECLARE @ok bit = 0;
    ;WITH CAY AS (
        SELECT t.Id, CAST('/' + CAST(t.Id AS varchar(36)) + '/' AS varchar(max)) DuongDi, 0 Cap
        FROM dbo.TAIKHOAN t WHERE t.NguoiQuanLyId = @me AND ISNULL(t.IsDeleted, 0) = 0
        UNION ALL
        SELECT q.TaiKhoanId, CAST('/' + CAST(q.TaiKhoanId AS varchar(36)) + '/' AS varchar(max)), 0
        FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.NguoiQuanLyId = @me AND ISNULL(q.IsDeleted, 0) = 0
        UNION ALL
        SELECT t2.Id, c.DuongDi + CAST(t2.Id AS varchar(36)) + '/', c.Cap + 1
        FROM dbo.TAIKHOAN t2 JOIN CAY c ON t2.NguoiQuanLyId = c.Id
        WHERE ISNULL(t2.IsDeleted, 0) = 0 AND c.Cap < 40 AND CHARINDEX('/' + CAST(t2.Id AS varchar(36)) + '/', c.DuongDi) = 0)
    SELECT @ok = CASE WHEN EXISTS (SELECT 1 FROM CAY WHERE Id = @NguoiId) THEN 1 ELSE 0 END;
    RETURN @ok;
END
GO

CREATE OR ALTER FUNCTION dbo.fn_QCV_CoThamQuyenGiaoViec (@TaiKhoanId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    /* 11/12/2026 khuya — người có thẩm quyền giao việc cho người khác (lãnh đạo, quản lý). Dùng ẩn/hiện menu «Giao việc». */
    DECLARE @u NVARCHAR(256) = (SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE Id = @TaiKhoanId AND ISNULL(IsDeleted, 0) = 0);
    IF @u IS NULL RETURN 0;
    IF dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_LaQuanTriHeThong(@u) = 1 RETURN 1;
    IF dbo.fn_QCV_LaBanGiamDoc(@u) = 1 OR dbo.fn_HT_CoChucNang(@u, 'qlcv_giaoviectoancongtycontroller') = 1 RETURN 1;
    IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE NguoiQuanLyId = @TaiKhoanId AND Id <> @TaiKhoanId AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1) RETURN 1;
    IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY Q JOIN dbo.TAIKHOAN T ON T.Id = Q.TaiKhoanId AND ISNULL(T.IsDeleted, 0) = 0 AND T.IsActived = 1
               WHERE Q.NguoiQuanLyId = @TaiKhoanId AND Q.TaiKhoanId <> @TaiKhoanId AND ISNULL(Q.IsDeleted, 0) = 0) RETURN 1;
    RETURN 0;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_QCV_GiaoViecMoi
    @iUserName varchar(256), @iLenh varchar(20), @iCongViecId uniqueidentifier = NULL, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    /* 12/12/2026 popup «Giao việc mới» — lệnh: gvm-khoitao · gvm-nhansu · gvm-quyen · gvm-sau
       (mục kế hoạch dùng lệnh «kh», khả năng tiếp nhận dùng lệnh «khanang» sẵn có của sp_QCV_KHOILUONG) */
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 50420, N'Không xác định được tài khoản đăng nhập.', 1;
    DECLARE @tatCa bit = CASE WHEN dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 OR dbo.fn_HT_LaQuanTriHeThong(@iUserName) = 1 OR dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 OR dbo.fn_HT_CoChucNang(@iUserName, 'qlcv_giaoviectoancongtycontroller') = 1
                                   OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'quanlycongvieccontroller') & 16 = 16 THEN 1 ELSE 0 END,
            @quanLy bit = dbo.fn_QCV_CoThamQuyenGiaoViec(@me),
            @da uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DuAnId') AS uniqueidentifier),
            @nguoi uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.NguoiId') AS uniqueidentifier);

    /* gvm-khoitao: có thẩm quyền không + danh sách dự án được giao việc (đang thực hiện) */
    IF @iLenh = 'gvm-khoitao'
    BEGIN
        DECLARE @ds TABLE (Id uniqueidentifier PRIMARY KEY, PhuTrach bit);
        INSERT @ds
        SELECT d.Id, dbo.fn_QCV_ChotKy_CoQuyen(d.Id, @iUserName)
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) <> 6;
        IF @tatCa = 0 AND @quanLy = 0 DELETE @ds WHERE PhuTrach = 0;
        SELECT CAST(@me AS varchar(36)) TaiKhoanId,
               CAST(CASE WHEN @tatCa = 1 OR @quanLy = 1 OR EXISTS (SELECT 1 FROM @ds) THEN 1 ELSE 0 END AS bit) CoQuyen,
               @tatCa TatCa, @quanLy QuanLy;
        SELECT CAST(d.Id AS varchar(36)) Id, d.MaDuAn, d.TenDuAn, x.PhuTrach
        FROM @ds x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id
        ORDER BY x.PhuTrach DESC, d.TenDuAn;
        RETURN;
    END

    /* gvm-nhansu {DuAnId}: người được giao (tài khoản đang hoạt động trong thẩm quyền), người được phân công dự án lên đầu */
    IF @iLenh = 'gvm-nhansu'
    BEGIN
        DECLARE @mo bit = CASE WHEN @tatCa = 1 OR (@da IS NOT NULL AND dbo.fn_QCV_ChotKy_CoQuyen(@da, @iUserName) = 1) THEN 1 ELSE 0 END;
        DECLARE @cay TABLE (Id uniqueidentifier PRIMARY KEY);
        IF @mo = 0
        BEGIN
            ;WITH CAY AS (
                SELECT t.Id, CAST('/' + CAST(t.Id AS varchar(36)) + '/' AS varchar(max)) DuongDi, 0 Cap
                FROM dbo.TAIKHOAN t WHERE t.NguoiQuanLyId = @me AND ISNULL(t.IsDeleted, 0) = 0
                UNION ALL
                SELECT q.TaiKhoanId, CAST('/' + CAST(q.TaiKhoanId AS varchar(36)) + '/' AS varchar(max)), 0
                FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.NguoiQuanLyId = @me AND ISNULL(q.IsDeleted, 0) = 0
                UNION ALL
                SELECT t2.Id, c.DuongDi + CAST(t2.Id AS varchar(36)) + '/', c.Cap + 1
                FROM dbo.TAIKHOAN t2 JOIN CAY c ON t2.NguoiQuanLyId = c.Id
                WHERE ISNULL(t2.IsDeleted, 0) = 0 AND c.Cap < 40 AND CHARINDEX('/' + CAST(t2.Id AS varchar(36)) + '/', c.DuongDi) = 0)
            INSERT @cay SELECT DISTINCT Id FROM CAY WHERE Id <> @me OPTION (MAXRECURSION 200);
        END
        SELECT CAST(t.Id AS varchar(36)) Id, t.Ten, t.UserName, t.AnhDaiDien, p.TenGoi PhongBan,
               CAST(CASE WHEN pc.Co = 1 OR d.NguoiChuTriId = t.Id THEN 1 ELSE 0 END AS bit) TrongDuAn
        FROM dbo.TAIKHOAN t
        LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = t.PhongBanId
        LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = @da
        OUTER APPLY (SELECT TOP 1 1 Co FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU x WHERE x.DuAnId = @da AND x.NhanSuId = t.Id AND ISNULL(x.IsDeleted, 0) = 0) pc
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.IsActived = 1 AND t.Id <> @me
          AND (@mo = 1 OR t.Id IN (SELECT Id FROM @cay))
        ORDER BY CASE WHEN pc.Co = 1 OR d.NguoiChuTriId = t.Id THEN 0 ELSE 1 END, t.Ten;
        RETURN;
    END

    /* gvm-quyen {DuAnId, NguoiId}: chặn trước khi gọi API thêm công việc */
    IF @iLenh = 'gvm-quyen'
    BEGIN
        IF @nguoi IS NULL THROW 50421, N'Chọn nhân sự thực hiện.', 1;
        IF @nguoi = @me THROW 50422, N'«Giao việc mới» dùng để giao cho người khác — việc của mình dùng «Đăng ký việc mới».', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @nguoi AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1) THROW 50423, N'Nhân sự thực hiện không còn hoạt động.', 1;
        IF dbo.fn_QCV_GiaoViecMoi_CoQuyen(@iUserName, @da, @nguoi) = 0
            THROW 50424, N'Bạn không có thẩm quyền giao việc cho người này (cần là lãnh đạo / quản lý của người được giao, hoặc chủ trì / quản lý chấm công dự án).', 1;
        SELECT CAST(1 AS bit) CoQuyen;
        RETURN;
    END

    /* gvm-sau: việc VỪA tạo qua API thêm công việc → gắn khối lượng kế hoạch + mức ưu tiên + xác nhận ngay
       @iDuLieu {DuAnId, NguoiId, TenCongViec, DmCongViecId, KhoiLuong, GioMoiDonVi, DonVi, MucUuTien} */
    IF @iLenh = 'gvm-sau'
    BEGIN
        DECLARE @ten nvarchar(1000) = JSON_VALUE(@iDuLieu, '$.TenCongViec'),
                @dm uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DmCongViecId') AS uniqueidentifier),
                @kl decimal(18,3) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.KhoiLuong') AS decimal(18,3)),
                @gio decimal(18,4) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.GioMoiDonVi') AS decimal(18,4)),
                @dv nvarchar(50) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.DonVi'))), N''),
                @uu tinyint = TRY_CAST(JSON_VALUE(@iDuLieu, '$.MucUuTien') AS tinyint);
        IF @iCongViecId IS NULL
            SELECT TOP 1 @iCongViecId = c.Id FROM dbo.DUAN_QUANLYCONGVIEC c
            WHERE c.NguoiTao = @iUserName AND c.NgayTao >= DATEADD(MINUTE, -10, GETDATE()) AND ISNULL(c.IsDeleted, 0) = 0
              AND c.TenCongViec = @ten AND c.NguoiThucHienId = @nguoi
              AND (c.DuAnId = @da OR (c.DuAnId IS NULL AND @da IS NULL))
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_KHOILUONG k WHERE k.CongViecId = c.Id)
            ORDER BY c.NgayTao DESC;
        IF @iCongViecId IS NULL THROW 50425, N'Đã lưu công việc nhưng không tìm thấy việc vừa tạo để gắn kế hoạch — mở việc ở «Giao việc» để kiểm tra.', 1;
        DECLARE @nth uniqueidentifier, @tt int, @xn bit, @nkt uniqueidentifier, @daCv uniqueidentifier;
        SELECT @nth = NguoiThucHienId, @tt = TrangThaiId, @xn = ISNULL(IsXacNhan, 0), @nkt = NguoiKiemTraId, @daCv = DuAnId
        FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
        IF @nth IS NULL THROW 50426, N'Không tìm thấy công việc.', 1;
        IF dbo.fn_QCV_GiaoViecMoi_CoQuyen(@iUserName, @daCv, @nth) = 0 THROW 50424, N'Bạn không có thẩm quyền giao việc cho người này.', 1;
        IF @kl IS NOT NULL AND @kl < 0 THROW 50403, N'Số lượng giao không được âm.', 1;
        IF @gio IS NOT NULL AND @gio < 0 THROW 50404, N'Đơn giá công không được âm.', 1;
        IF @dm IS NOT NULL SELECT @dv = ISNULL(@dv, d.DinhMuc) FROM dbo.DM_CONGVIEC d WHERE d.Id = @dm;
        BEGIN TRAN;
            IF @dm IS NOT NULL OR @kl IS NOT NULL
                MERGE dbo.DUAN_CONGVIEC_KHOILUONG t USING (SELECT @iCongViecId CongViecId) s ON t.CongViecId = s.CongViecId
                WHEN MATCHED THEN UPDATE SET DmCongViecId = @dm, DonVi = @dv, KhoiLuongKH = @kl, GioMoiDonVi = @gio, NgaySua = GETDATE(), NguoiSua = @iUserName
                WHEN NOT MATCHED THEN INSERT (CongViecId, DmCongViecId, DonVi, KhoiLuongKH, GioMoiDonVi, NguoiTao) VALUES (@iCongViecId, @dm, @dv, @kl, @gio, @iUserName);
            UPDATE dbo.DUAN_QUANLYCONGVIEC
               SET IsXacNhan = 1, NguoiKiemTraId = ISNULL(NULLIF(NguoiKiemTraId, '00000000-0000-0000-0000-000000000000'), @me),
                   TrangThaiId = CASE WHEN ISNULL(TrangThaiId, 0) <= 1 THEN 2 ELSE TrangThaiId END,
                   MucUuTien = CASE WHEN @uu BETWEEN 1 AND 3 THEN @uu ELSE MucUuTien END,
                   NgaySua = GETDATE(), NguoiSua = @iUserName
             WHERE Id = @iCongViecId;
            IF @xn = 0
                INSERT dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NguoiKiemTraId, NoiDung, CreatedBy, CreatedDate)
                SELECT NEWID(), c.Id, @tt, c.TrangThaiId, c.NguoiThucHienId, c.NguoiKiemTraId,
                       N'[XACNHAN] Xác nhận công việc (Giao việc mới) bởi ' + @iUserName + N'.', @me, GETDATE()
                FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.Id = @iCongViecId;
        COMMIT;
        SELECT CAST(c.Id AS varchar(36)) CongViecId, c.IsXacNhan, c.TrangThaiId, c.MucUuTien, k.KhoiLuongKH, k.GioMoiDonVi
        FROM dbo.DUAN_QUANLYCONGVIEC c LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = c.Id WHERE c.Id = @iCongViecId;
        RETURN;
    END;
    THROW 50400, N'Lệnh không hợp lệ.', 1;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_QCV_ThongKe_LoaiTru
    @iUserName nvarchar(256),
    @iLenh varchar(10) = 'ds',
    @iId uniqueidentifier = NULL,
    @iTaiKhoanId uniqueidentifier = NULL,
    @iNhanSuId uniqueidentifier = NULL,
    @iLoai varchar(10) = NULL,
    @iLyDo nvarchar(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_HT_LaCeoDonVi(@iUserName), 0) = 0 AND dbo.fn_HT_CoChucNang(@iUserName, 'qlcv_loaitruxephangcontroller') = 0
        THROW 51301, N'Chỉ CEO được quản lý danh sách loại trừ của Kết quả tích luỹ.', 1;

    IF @iLenh = 'them'
    BEGIN
        IF @iTaiKhoanId IS NULL AND @iNhanSuId IS NULL THROW 51302, N'Chọn tài khoản hoặc nhân sự.', 1;
        IF ISNULL(@iLoai, '') NOT IN ('AN', 'HIEN') THROW 51303, N'Loại phải là «Luôn ẩn» hoặc «Luôn hiện».', 1;
        IF @iTaiKhoanId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId) THROW 51304, N'Không tìm thấy tài khoản.', 1;
        IF @iNhanSuId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId) THROW 51305, N'Không tìm thấy nhân sự.', 1;
        -- một đối tượng chỉ một dòng hiệu lực: dòng cũ xoá mềm (giữ lịch sử)
        UPDATE dbo.QCV_THONGKE_LOAITRU SET IsDeleted = 1, NguoiXoa = @iUserName, NgayXoa = GETDATE()
        WHERE IsDeleted = 0 AND ((@iTaiKhoanId IS NOT NULL AND TaiKhoanId = @iTaiKhoanId) OR (@iTaiKhoanId IS NULL AND TaiKhoanId IS NULL AND NhanSuId = @iNhanSuId));
        INSERT dbo.QCV_THONGKE_LOAITRU (TaiKhoanId, NhanSuId, Loai, LyDo, NguoiTao)
        VALUES (@iTaiKhoanId, CASE WHEN @iTaiKhoanId IS NULL THEN @iNhanSuId END, @iLoai, NULLIF(LTRIM(RTRIM(@iLyDo)), N''), @iUserName);
    END
    ELSE IF @iLenh = 'xoa'
    BEGIN
        UPDATE dbo.QCV_THONGKE_LOAITRU SET IsDeleted = 1, NguoiXoa = @iUserName, NgayXoa = GETDATE() WHERE Id = @iId AND IsDeleted = 0;
        IF @@ROWCOUNT = 0 THROW 51306, N'Dòng đã bị xoá hoặc không tồn tại.', 1;
    END
    ELSE IF @iLenh <> 'ds' THROW 51307, N'Lệnh không hợp lệ.', 1;

    -- Một tập kết quả, cột Nhom: 'DS' danh sách đang áp dụng · 'CHON' ứng viên để chọn (kèm lý do loại trừ tự động hiện tại) · 'LS' lịch sử 100 dòng gần nhất
    SELECT x.* FROM (
    SELECT 'DS' Nhom, CAST(l.Id AS varchar(36)) Id, l.Loai, CASE WHEN l.TaiKhoanId IS NOT NULL THEN 'TK' ELSE 'NS' END Theo,
           CAST(COALESCE(l.TaiKhoanId, l.NhanSuId) AS varchar(36)) DoiTuongId,
           COALESCE(n.HoTen, n2.HoTen, t.UserName) HoTen, t.UserName, COALESCE(n.MaNhanSu, n2.MaNhanSu) MaNhanSu,
           COALESCE(p.TenGoi, p2.TenGoi) PhongBan, l.LyDo GhiChu, l.NguoiTao, l.NgayTao, l.NguoiXoa, l.NgayXoa
    FROM dbo.QCV_THONGKE_LOAITRU l
    LEFT JOIN dbo.TAIKHOAN t ON t.Id = l.TaiKhoanId
    LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = n.PhongBanId
    LEFT JOIN dbo.THONGTINNHANSU n2 ON n2.Id = l.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN p2 ON p2.Id = n2.PhongBanId
    WHERE l.IsDeleted = 0
    UNION ALL
    SELECT 'CHON', NULL, NULL, 'TK', CAST(t.Id AS varchar(36)), ISNULL(n.HoTen, t.UserName), t.UserName, n.MaNhanSu, p.TenGoi,
           CASE WHEN ISNULL(t.IsActived, 1) = 0 THEN N'Tự động ẩn: tài khoản khoá'
                WHEN ISNULL(n.LoaiNhanVienId, 0) = 6 THEN N'Tự động ẩn: không lương'
                WHEN p.TenGoi LIKE N'%Ban Giám Đốc%' THEN N'Tự động ẩn: Ban Giám Đốc'
                WHEN n.Id IS NULL THEN N'Chưa gắn hồ sơ nhân sự' END, NULL, NULL, NULL, NULL
    FROM dbo.TAIKHOAN t
    LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = n.PhongBanId
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.UserName, '') <> ''
    UNION ALL
    SELECT 'CHON', NULL, NULL, 'NS', CAST(n.Id AS varchar(36)), n.HoTen, NULL, n.MaNhanSu, p.TenGoi, N'Không có tài khoản (đã tự động ẩn)', NULL, NULL, NULL, NULL
    FROM dbo.THONGTINNHANSU n
    LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = n.PhongBanId
    WHERE ISNULL(n.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN t WHERE t.NhanSuId = n.Id AND ISNULL(t.IsDeleted, 0) = 0)
    UNION ALL
    SELECT TOP 100 'LS', CAST(l.Id AS varchar(36)), l.Loai, CASE WHEN l.TaiKhoanId IS NOT NULL THEN 'TK' ELSE 'NS' END,
           CAST(COALESCE(l.TaiKhoanId, l.NhanSuId) AS varchar(36)), COALESCE(n.HoTen, n2.HoTen, t.UserName), t.UserName,
           COALESCE(n.MaNhanSu, n2.MaNhanSu), NULL, l.LyDo, l.NguoiTao, l.NgayTao, l.NguoiXoa, l.NgayXoa
    FROM dbo.QCV_THONGKE_LOAITRU l
    LEFT JOIN dbo.TAIKHOAN t ON t.Id = l.TaiKhoanId
    LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
    LEFT JOIN dbo.THONGTINNHANSU n2 ON n2.Id = l.NhanSuId
    WHERE l.IsDeleted = 1
    ORDER BY l.NgayXoa DESC
    ) x
    ORDER BY CASE x.Nhom WHEN 'DS' THEN 0 WHEN 'CHON' THEN 1 ELSE 2 END, CASE WHEN x.Nhom = 'LS' THEN x.NgayXoa END DESC, x.HoTen;
END
GO

/* ============================================================================
   Ban Giám đốc xem tổng quan TOÀN CÔNG TY (11/12/2026 khuya, phiên Mô tả smartbee — chủ dự án «nếu Ban Giám đốc thì lấy cả công ty»)
   fn_QCV_LaBanGiamDoc: theo cấu hình «Ban Giám đốc» (Cấu hình chung, khoá BAN_GIAMDOC, chỉ CEO lưu); chưa cấu hình → phòng ban tên «Ban Giám đốc».
   sp_HT_CauHinhChung_Doc/Luu: thêm khoá BAN_GIAMDOC (danh sách tài khoản + cờ LaBanGiamDoc hiện tại; chỉ CEO lưu, mỗi lần lưu ghi nhật ký HT_CAUHINH_CHUNG_LS).
   4 thủ tục tổng quan (DonVi, CongTy, QLDA, DuAn) coi như @iToanCongTy = 1 — cùng cách ceo tự bật; chỉ đọc, không tạo quyền mới.
   PROD 11/12: ceo, admin, hienltt. Sinh từ định nghĩa đang chạy (DEV = PROD). Phục hồi: _saoluu_qcv_tongquan_4sp_truoc_bgd_11-12.sql
   ============================================================================ */
CREATE OR ALTER FUNCTION dbo.fn_QCV_LaBanGiamDoc (@iUserName varchar(256)) RETURNS bit AS
-- Ban Giám đốc = nhóm lãnh đạo cao nhất, cấu hình ở Cấu hình hệ thống › Cấu hình chung › «Ban Giám đốc» (khoá HT_CAUHINH_CHUNG 'BAN_GIAMDOC',
--   {"TaiKhoan":[Id…]} — CHỈ CEO lưu). Chưa cấu hình → mặc định: người thuộc phòng ban tên «Ban Giám đốc» (theo hồ sơ NS, thiếu theo tài khoản).
BEGIN
    DECLARE @cfg nvarchar(max) = (SELECT GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'BAN_GIAMDOC' AND ISJSON(GiaTri) = 1);
    IF dbo.fn_HT_CoChucNang(@iUserName, 'hethong_bangiamdoccontroller') = 1 RETURN 1;   -- 12/12/2026 P1-1: admin phân công ở /VaiTro (cộng với khoá BAN_GIAMDOC)
    IF JSON_QUERY(@cfg, '$.TaiKhoan') IS NOT NULL
        RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN OPENJSON(@cfg, '$.TaiKhoan') j ON TRY_CAST(j.value AS uniqueidentifier) = a.Id
            WHERE a.UserName = @iUserName AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1) THEN 1 ELSE 0 END;
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
        JOIN dbo.DM_PHONGBAN p ON p.Id = ISNULL(t.PhongBanId, a.PhongBanId)
        WHERE a.UserName = @iUserName AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
          AND LTRIM(RTRIM(p.TenGoi)) COLLATE Latin1_General_CI_AI = N'Ban Giam Doc') THEN 1 ELSE 0 END;
END
GO

CREATE OR ALTER FUNCTION dbo.fn_HT_UYQUYEN_LaQuanTri(@UserId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @UserId AND IsDeleted = 0 AND IsActived = 1 AND (LOWER(LTRIM(RTRIM(UserName))) = 'ceo' OR dbo.fn_HT_LaQuanTriHeThong(UserName) = 1 OR dbo.fn_HT_CoChucNang(UserName, 'taikhoan_uyquyenquantricontroller') = 1))
                THEN 1 ELSE 0 END;
END
GO
