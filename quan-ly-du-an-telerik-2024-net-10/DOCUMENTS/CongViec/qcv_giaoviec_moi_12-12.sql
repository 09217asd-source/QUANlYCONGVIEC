/* =====================================================================================================================
   POPUP «GIAO VIỆC MỚI» (Mô tả smartbee 1.3, hình «+ Giao việc mới») — 12/12/2026
   Chủ dự án: «popup tạo công việc giao cho người khác (khi tôi có thẩm quyền Lãnh đạo, quản lý). Mặc định khi lưu là công việc xác nhận»
             + «Giao việc giống chức năng Đăng ký công việc mới (DUAN_QUANLYCONGVIEC)».
   Lưu = API thêm công việc SẴN CÓ (quanlycongviec/insert, như «Đăng ký việc mới») → sau đó lệnh gvm-sau gắn khối lượng kế hoạch
   (DUAN_CONGVIEC_KHOILUONG — cùng chỗ lệnh datkh/kh đang đọc), mức ưu tiên, và XÁC NHẬN ngay (IsXacNhan = 1 + lịch sử [XACNHAN]).
   Thẩm quyền (một chỗ: dbo.fn_QCV_GiaoViecMoi_CoQuyen) — không tạo quyền mới:
     ceo · admin · Ban Giám đốc (fn_QCV_LaBanGiamDoc) · quyền Duyệt màn Quản lý công việc ·
     thẩm quyền dự án (fn_QCV_ChotKy_CoQuyen: chủ trì / quản lý chấm công / người báo cáo dự án) ·
     người quản lý trực tiếp hoặc cấp trên / được uỷ quyền quản lý người được giao (cùng cây sp_CheckIsLanhDaoCongViec).
     (Không dùng quyền Thêm QLCV: PROD 72/72 tài khoản đều có → mọi người thành «lãnh đạo».)
   Đường vào: lệnh «gvm-*» của dbo.sp_QCV_KHOILUONG (route BE sẵn có qcv-vitri-duyet/khoiluong, FE /QuanLyCongViec/KhoiLuong) → dbo.sp_QCV_GiaoViecMoi.
   Đã chạy: DEV 12/12/2026 · PROD 12/12/2026 (chủ dự án «Chạy PROD»; md5 fn C2F3B5FE / sp 0E7606C4 khớp; sp_QCV_KHOILUONG được CHÈN ĐỘNG một dòng, không ghi đè dòng của phiên khác).
   Phục hồi: DOCUMENTS/CongViec/_saoluu_sp_QCV_KHOILUONG_truoc_giaoviecmoi_12-12.sql (chạy lại bản cũ), rồi
             DROP PROCEDURE dbo.sp_QCV_GiaoViecMoi; DROP FUNCTION dbo.fn_QCV_GiaoViecMoi_CoQuyen. Không đổi dữ liệu.
   ===================================================================================================================== */
GO
CREATE OR ALTER FUNCTION dbo.fn_QCV_GiaoViecMoi_CoQuyen (@UserName nvarchar(256), @DuAnId uniqueidentifier, @NguoiId uniqueidentifier)
RETURNS bit
AS
BEGIN
    /* 12/12/2026: thẩm quyền giao việc (popup «Giao việc mới»). @NguoiId NULL = chỉ hỏi có thẩm quyền chung / theo dự án. */
    IF @UserName IS NULL RETURN 0;
    IF dbo.fn_HT_LaCeo(@UserName) = 1 OR LOWER(@UserName) = N'admin' OR dbo.fn_QCV_LaBanGiamDoc(@UserName) = 1 RETURN 1;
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
CREATE OR ALTER PROCEDURE dbo.sp_QCV_GiaoViecMoi
    @iUserName varchar(256), @iLenh varchar(20), @iCongViecId uniqueidentifier = NULL, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    /* 12/12/2026 popup «Giao việc mới» — lệnh: gvm-khoitao · gvm-nhansu · gvm-quyen · gvm-sau
       (mục kế hoạch dùng lệnh «kh», khả năng tiếp nhận dùng lệnh «khanang» sẵn có của sp_QCV_KHOILUONG) */
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 50420, N'Không xác định được tài khoản đăng nhập.', 1;
    DECLARE @tatCa bit = CASE WHEN dbo.fn_HT_LaCeo(@iUserName) = 1 OR LOWER(@iUserName) = N'admin' OR dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1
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
/* sp_QCV_KHOILUONG: CHÈN ĐỘNG một dòng chuyển lệnh gvm-* vào định nghĩa đang chạy (giữ mọi dòng phiên khác đã thêm, vd 'gv-%' của màn Giao việc);
   đã có thì bỏ qua — chạy lại bao nhiêu lần cũng được. (12/12: bản đầu ghi đè cả SP đã làm mất dòng 'gv-%' trên DEV, phiên 1.3 đã chèn lại.) */
DECLARE @d nvarchar(max) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_QCV_KHOILUONG')),
        @moc nvarchar(200) = N'IF @iLenh LIKE ''bcn-%'' BEGIN EXEC dbo.sp_DUAN_BaoCaoNhanh @iUserName, @iLenh, @iCongViecId, @iDuLieu; RETURN; END',
        @them nvarchar(400) = NCHAR(13) + NCHAR(10) + N'    /* 12/12/2026: popup «Giao việc mới» (Mô tả smartbee 1.3) — gvm-khoitao · gvm-nhansu · gvm-quyen · gvm-sau */'
                            + NCHAR(13) + NCHAR(10) + N'    IF @iLenh LIKE ''gvm-%'' BEGIN EXEC dbo.sp_QCV_GiaoViecMoi @iUserName, @iLenh, @iCongViecId, @iDuLieu; RETURN; END';
IF @d IS NULL THROW 50490, N'Chưa có sp_QCV_KHOILUONG.', 1;
IF CHARINDEX(N'''gvm-%''', @d) = 0
BEGIN
    IF CHARINDEX(@moc, @d) = 0 THROW 50491, N'Không thấy dòng bcn-% để chèn sau — kiểm tra định nghĩa sp_QCV_KHOILUONG.', 1;
    SET @d = STUFF(@d, CHARINDEX(@moc, @d) + LEN(@moc), 0, @them);
    SET @d = STUFF(@d, PATINDEX(N'%CREATE%PROCEDURE%', @d), CHARINDEX(N'PROCEDURE', @d) + 9 - PATINDEX(N'%CREATE%PROCEDURE%', @d), N'CREATE OR ALTER PROCEDURE');
    EXEC (@d);
END
GO
