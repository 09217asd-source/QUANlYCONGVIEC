/* 04/12/2026 — Đổi phòng ban / đơn vị trong HỒ SƠ → TÀI KHOẢN đăng nhập đổi theo (người dùng chọn «Có, đồng bộ»).
   Thủ tục mới sp_HR_NSN_DongBoTaiKhoan + gắn vào 6 thủ tục ghi phòng ban (bản PROD 04/12 làm gốc, DEV == PROD trước khi sửa).
   Bản trước khi sửa: _saoluu_dongbo_taikhoan_truoc_04-12.sql. ĐÃ CHẠY DEV + PROD 04/12 tối (7 thủ tục khớp md5). */
/* 04/12/2026 — ĐỒNG BỘ PHÒNG BAN / ĐƠN VỊ: hồ sơ (THONGTINNHANSU) → TÀI KHOẢN đăng nhập (TAIKHOAN.NhanSuId)
   Người dùng chọn 04/12: đổi phòng ban trong hồ sơ thì tài khoản đổi theo (các màn công việc / chấm công / thống kê đọc TAIKHOAN.PhongBanId).
   Gọi từ: sp_HR_NSN_Luu, sp_HR_NSN_PhucHoi, sp_HR_NSN_ChuyenPhong, sp_HR_NSN_ChuyenNhom, sp_DM_PHONGBAN_DiDoi, sp_HR_QuyetDinhNhanSu_Save.
   Hồ sơ có phòng ban → TK = phòng ban + đơn vị của hồ sơ. Hồ sơ chỉ còn đơn vị (phòng ban bị bỏ khi đổi đơn vị) → TK đổi đơn vị, bỏ phòng ban không thuộc đơn vị mới.
   Không dùng trigger (TAIKHOAN / THONGTINNHANSU là bảng EF). Chạy lại không đổi gì thêm. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DongBoTaiKhoan
    @iUserName VARCHAR(256), @iIds NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @d TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @d SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(ISNULL(@iIds, N''), ',')
    WHERE TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) IS NOT NULL;
    UPDATE a SET PhongBanId = CASE WHEN t.PhongBanId IS NOT NULL THEN t.PhongBanId
                                   WHEN pa.Id IS NOT NULL AND pa.DonViId = t.DonViId THEN a.PhongBanId ELSE NULL END,
                 DonViId = ISNULL(t.DonViId, a.DonViId), NgaySua = GETDATE(), NguoiSua = LEFT(@iUserName, 100)
    FROM dbo.THONGTINNHANSU t JOIN @d d ON d.Id = t.Id
    JOIN dbo.TAIKHOAN a ON a.NhanSuId = t.Id OR (a.NhanSuId IS NULL AND NULLIF(LTRIM(RTRIM(t.MaNhanSu)), N'') IS NOT NULL AND a.UserName = t.MaNhanSu)   -- dự phòng: TK chưa gắn NhanSuId thì khớp UserName = MaNhanSu
    LEFT JOIN dbo.DM_PHONGBAN pa ON pa.Id = a.PhongBanId
    WHERE ISNULL(a.IsDeleted, 0) = 0 AND (t.PhongBanId IS NOT NULL OR t.DonViId IS NOT NULL)
      AND (ISNULL(CAST(a.PhongBanId AS VARCHAR(36)), '') <> ISNULL(CAST(CASE WHEN t.PhongBanId IS NOT NULL THEN t.PhongBanId WHEN pa.Id IS NOT NULL AND pa.DonViId = t.DonViId THEN a.PhongBanId END AS VARCHAR(36)), '')
           OR ISNULL(CAST(a.DonViId AS VARCHAR(36)), '') <> ISNULL(CAST(ISNULL(t.DonViId, a.DonViId) AS VARCHAR(36)), ''));
    -- không trả tập kết quả: được gọi trong thủ tục có thể đang chạy dưới INSERT … EXEC (không lồng được)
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
        -- 04/12: đồng bộ phòng ban / đơn vị sang tài khoản đăng nhập
        IF @iCot IN ('PhongBanId', 'DonViId')
        BEGIN
            DECLARE @csvTk NVARCHAR(MAX) = (SELECT STRING_AGG(CAST(Id AS NVARCHAR(36)), ',') FROM @ds);
            EXEC dbo.sp_HR_NSN_DongBoTaiKhoan @iUserName, @csvTk;
        END
    COMMIT;

    SELECT CAST(@lo AS VARCHAR(36)) LoId, @n SoChon,
           (SELECT COUNT(*) FROM dbo.HR_NHANSU_SUANHANH_LS WHERE LoId = @lo AND Cot = @iCot) SoDoi, @boPB SoBoPhongBan, @nhan Truong;
END

GO

-- Phục hồi 1 dòng (@iId) hoặc cả lô (@iLoId): chỉ khi giá trị hiện tại vẫn là giá trị đã sửa (không đè thay đổi sau đó)
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_PhucHoi
    @iUserName VARCHAR(256), @iId BIGINT = NULL, @iLoId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iId IS NULL AND @iLoId IS NULL THROW 52121, N'Chưa chọn dòng nhật ký.', 1;
    DECLARE @ds TABLE (Id BIGINT, NhanSuId UNIQUEIDENTIFIER, Cot SYSNAME, Cu NVARCHAR(MAX), Moi NVARCHAR(MAX), Kieu VARCHAR(10));
    INSERT @ds SELECT l.Id, l.NhanSuId, l.Cot, l.GiaTriCu, l.GiaTriMoi, f.Kieu FROM dbo.HR_NHANSU_SUANHANH_LS l JOIN dbo.HR_NHANSU_TRUONG f ON f.Cot = l.Cot
    WHERE l.DaPhucHoi = 0 AND ((@iId IS NOT NULL AND l.Id = @iId) OR (@iLoId IS NOT NULL AND l.LoId = @iLoId));
    DECLARE @lam INT = 0, @bo INT = 0, @id BIGINT, @ns UNIQUEIDENTIFIER, @cot SYSNAME, @cu NVARCHAR(MAX), @moi NVARCHAR(MAX), @k VARCHAR(10), @sql NVARCHAR(MAX), @hien NVARCHAR(MAX), @kieuSql NVARCHAR(100);
    -- phục hồi theo thứ tự ngược (PhongBanId tự bỏ phục hồi sau DonViId)
    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR SELECT Id, NhanSuId, Cot, Cu, Moi, Kieu FROM @ds ORDER BY Id DESC;
    BEGIN TRAN;
    OPEN cur; FETCH NEXT FROM cur INTO @id, @ns, @cot, @cu, @moi, @k;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @sql = N'SELECT @h = NULLIF(LTRIM(RTRIM(' + CASE WHEN @k = 'date' THEN N'CONVERT(VARCHAR(10), ' + QUOTENAME(@cot) + N', 23)' WHEN @k = 'so' THEN N'CONVERT(NVARCHAR(50), CAST(' + QUOTENAME(@cot) + N' AS DECIMAL(19,4)))' ELSE N'CONVERT(NVARCHAR(MAX), ' + QUOTENAME(@cot) + N')' END + N')), N'''') FROM dbo.THONGTINNHANSU WHERE Id = @ns';
        EXEC sp_executesql @sql, N'@h NVARCHAR(MAX) OUTPUT, @ns UNIQUEIDENTIFIER', @hien OUTPUT, @ns;
        IF ISNULL(@hien, N'\x01') = ISNULL(@moi, N'\x01') OR (@k = 'so' AND TRY_CONVERT(FLOAT, @hien) = TRY_CONVERT(FLOAT, @moi))
        BEGIN
            SET @kieuSql = (SELECT CASE ty.name WHEN 'nvarchar' THEN 'NVARCHAR(MAX)' WHEN 'varchar' THEN 'VARCHAR(MAX)' WHEN 'decimal' THEN 'DECIMAL(' + CAST(c.precision AS VARCHAR) + ',' + CAST(c.scale AS VARCHAR) + ')' ELSE ty.name END
                            FROM sys.columns c JOIN sys.types ty ON ty.user_type_id = c.user_type_id WHERE c.object_id = OBJECT_ID('dbo.THONGTINNHANSU') AND c.name = @cot);
            SET @sql = N'UPDATE dbo.THONGTINNHANSU SET ' + QUOTENAME(@cot) + N' = ' + CASE WHEN @k = 'date' THEN N'CAST(CONVERT(DATE, @cu, 23) AS ' + @kieuSql + N')' ELSE N'CAST(@cu AS ' + @kieuSql + N')' END + N', NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @ns';
            EXEC sp_executesql @sql, N'@cu NVARCHAR(MAX), @u VARCHAR(256), @ns UNIQUEIDENTIFIER', @cu, @iUserName, @ns;
            UPDATE dbo.HR_NHANSU_SUANHANH_LS SET DaPhucHoi = 1, NguoiPhucHoi = @iUserName, NgayPhucHoi = GETDATE() WHERE Id = @id;
            SET @lam += 1;
        END
        ELSE SET @bo += 1;
        FETCH NEXT FROM cur INTO @id, @ns, @cot, @cu, @moi, @k;
    END
    CLOSE cur; DEALLOCATE cur;
    -- 04/12: phục hồi phòng ban / đơn vị → tài khoản đổi theo
    DECLARE @csvTk NVARCHAR(MAX) = (SELECT STRING_AGG(CAST(NhanSuId AS NVARCHAR(36)), ',') FROM (SELECT DISTINCT NhanSuId FROM @ds WHERE Cot IN ('PhongBanId', 'DonViId')) z);
    IF @csvTk IS NOT NULL BEGIN EXEC dbo.sp_HR_NSN_DongBoTaiKhoan @iUserName, @csvTk; END
    COMMIT;
    SELECT @lam SoPhucHoi, @bo SoBoQua;   -- bỏ qua: đã có thay đổi khác sau lần sửa này
END

GO
/* =====================================================================================================================
   03/12/2026 — DI DỜI NHANH NHÂN SỰ sang PHÒNG BAN / ĐƠN VỊ khác (tab «Cập nhật phòng ban»)
   Nâng cấp sp_HR_NSN_ChuyenPhong (giữ nguyên chữ ký cũ, chỉ THÊM tham số cuối có mặc định → mọi lời gọi cũ chạy như trước):
     @iDonViId   : chuyển sang ĐƠN VỊ khác khi không chọn phòng (phòng ban cũ không thuộc đơn vị mới → bỏ trống, ghi nhật ký)
     @iChiXem = 1: XEM TRƯỚC — chỉ đếm tác động, KHÔNG ghi.
   Chỉ đổi THONGTINNHANSU.DonViId / PhongBanId. Tài khoản đăng nhập ĐỔI THEO (04/12, sp_HR_NSN_DongBoTaiKhoan); lương, hợp đồng, chấm công KHÔNG đổi.
   Mỗi lần = 1 lô trong HR_NHANSU_SUANHANH_LS → «Hoàn tác» cả lô bằng sp_HR_NSN_PhucHoi @iLoId (có sẵn).
   sp_HR_NSN_ChuyenPhong_Lo: các lô chuyển gần đây (để xem lại / hoàn tác). CREATE OR ALTER — y hệt DEV + PROD. Script không ghi dữ liệu.
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_ChuyenPhong
    @iUserName VARCHAR(256), @iIds NVARCHAR(MAX), @iPhongBanId UNIQUEIDENTIFIER = NULL, @iGhiChu NVARCHAR(500) = NULL,
    @iDonViId UNIQUEIDENTIFIER = NULL, @iChiXem BIT = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @dv UNIQUEIDENTIFIER;
    IF @iPhongBanId IS NOT NULL
    BEGIN
        SELECT @dv = DonViId FROM dbo.DM_PHONGBAN WHERE Id = @iPhongBanId AND IsDeleted = 0 AND IsActived = 1;
        IF @dv IS NULL THROW 52151, N'Phòng ban đích không tồn tại hoặc đã ngừng hoạt động.', 1;
        IF @iDonViId IS NOT NULL AND @iDonViId <> @dv THROW 52154, N'Phòng ban đích không thuộc đơn vị đã chọn.', 1;
    END
    ELSE
    BEGIN
        IF @iDonViId IS NULL THROW 52155, N'Chọn đơn vị hoặc phòng ban đích.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @iDonViId AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1)
            THROW 52156, N'Đơn vị đích không tồn tại hoặc đang ngừng hoạt động.', 1;
        SET @dv = @iDonViId;
    END
    DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ds SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(@iIds, ',') WHERE TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) IS NOT NULL;
    DELETE d FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = d.Id AND ISNULL(t.IsDeleted, 0) = 0);
    DECLARE @n INT = (SELECT COUNT(*) FROM @ds);
    IF @n = 0 THROW 52152, N'Chưa chọn nhân sự.', 1;
    IF @n > 2000 THROW 52153, N'Mỗi lần chuyển tối đa 2.000 người.', 1;

    -- giá trị mới từng người: phòng đích nếu có; nếu chỉ chọn đơn vị → giữ phòng khi phòng thuộc đơn vị mới, ngược lại bỏ trống
    SELECT t.Id, t.DonViId DvCu, t.PhongBanId PbCu, @dv DvMoi,
           CASE WHEN @iPhongBanId IS NOT NULL THEN @iPhongBanId WHEN p.DonViId = @dv THEN t.PhongBanId ELSE NULL END PbMoi
    INTO #x FROM dbo.THONGTINNHANSU t JOIN @ds d ON d.Id = t.Id LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = t.PhongBanId;

    IF @iChiXem = 1
    BEGIN
        SELECT @n SoChon,
               SUM(CASE WHEN DvCu IS NULL OR DvCu <> DvMoi THEN 1 ELSE 0 END) SoDoiDonVi,
               SUM(CASE WHEN PbMoi IS NOT NULL AND (PbCu IS NULL OR PbCu <> PbMoi) THEN 1 ELSE 0 END) SoDoiPhong,
               SUM(CASE WHEN PbCu IS NOT NULL AND PbMoi IS NULL THEN 1 ELSE 0 END) SoBoPhong,
               SUM(CASE WHEN ISNULL(CAST(DvCu AS VARCHAR(36)), '') = CAST(DvMoi AS VARCHAR(36)) AND ISNULL(CAST(PbCu AS VARCHAR(36)), '') = ISNULL(CAST(PbMoi AS VARCHAR(36)), '') THEN 1 ELSE 0 END) SoKhongDoi,
               (SELECT COUNT(*) FROM dbo.TAIKHOAN k JOIN #x x ON x.Id = k.NhanSuId WHERE ISNULL(k.IsDeleted, 0) = 0 AND (k.DonViId IS NULL OR k.DonViId <> x.DvMoi)) SoTaiKhoanKhacDonVi
        FROM #x;
        RETURN;
    END

    DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @gc NVARCHAR(500) = ISNULL(@iGhiChu, CASE WHEN @iPhongBanId IS NULL THEN N'Chuyển đơn vị (tab Cập nhật phòng ban)' ELSE N'Chuyển phòng ban (tab Cập nhật phòng ban)' END);
    BEGIN TRAN;
        -- đơn vị trước, phòng ban sau (phục hồi chạy ngược: phòng ban → đơn vị)
        INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
        SELECT @lo, Id, 'DonViId', CAST(DvCu AS VARCHAR(36)), CAST(DvMoi AS VARCHAR(36)), @gc, @iUserName FROM #x WHERE DvCu IS NULL OR DvCu <> DvMoi;
        INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
        SELECT @lo, Id, 'PhongBanId', CAST(PbCu AS VARCHAR(36)), CAST(PbMoi AS VARCHAR(36)), @gc, @iUserName FROM #x
        WHERE ISNULL(CAST(PbCu AS VARCHAR(36)), '') <> ISNULL(CAST(PbMoi AS VARCHAR(36)), '');
        UPDATE t SET DonViId = x.DvMoi, PhongBanId = x.PbMoi, NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.THONGTINNHANSU t JOIN #x x ON x.Id = t.Id
        WHERE x.DvCu IS NULL OR x.DvCu <> x.DvMoi OR ISNULL(CAST(x.PbCu AS VARCHAR(36)), '') <> ISNULL(CAST(x.PbMoi AS VARCHAR(36)), '');
        DECLARE @doi INT = @@ROWCOUNT;
        -- 04/12: tài khoản đăng nhập đổi theo hồ sơ (người dùng chọn đồng bộ)
        DECLARE @csvTk NVARCHAR(MAX) = (SELECT STRING_AGG(CAST(Id AS NVARCHAR(36)), ',') FROM #x);
        EXEC dbo.sp_HR_NSN_DongBoTaiKhoan @iUserName, @csvTk;
    COMMIT;
    SELECT CAST(@lo AS VARCHAR(36)) LoId, @n SoChon, @doi SoDoi,
           (SELECT COUNT(DISTINCT NhanSuId) FROM dbo.HR_NHANSU_SUANHANH_LS WHERE LoId = @lo AND Cot = 'DonViId') SoDoiDonVi;
END

GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_ChuyenNhom
    @iUserName VARCHAR(256), @iIds NVARCHAR(MAX), @iLoaiMoi INT, @iNgay DATE,
    @iDonViId UNIQUEIDENTIFIER = NULL, @iPhongBanId UNIQUEIDENTIFIER = NULL, @iLyDo NVARCHAR(500) = NULL, @iChiXem BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    IF @iLoaiMoi NOT BETWEEN 1 AND 9 THROW 52201, N'Chọn nhóm / loại nhân viên mới.', 1;
    IF @iNgay IS NULL THROW 52202, N'Chọn ngày bắt đầu nhóm mới.', 1;
    IF @iPhongBanId IS NOT NULL
    BEGIN
        DECLARE @dvPb UNIQUEIDENTIFIER = (SELECT DonViId FROM dbo.DM_PHONGBAN WHERE Id = @iPhongBanId AND IsDeleted = 0 AND IsActived = 1);
        IF @dvPb IS NULL THROW 52203, N'Phòng ban không tồn tại hoặc đã ngừng hoạt động.', 1;
        IF @iDonViId IS NOT NULL AND @iDonViId <> @dvPb THROW 52204, N'Phòng ban không thuộc đơn vị đã chọn.', 1;
        SET @iDonViId = @dvPb;
    END
    IF @iDonViId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @iDonViId AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1)
        THROW 52205, N'Đơn vị không tồn tại hoặc đang ngừng hoạt động.', 1;

    DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ds SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(@iIds, ',') WHERE TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) IS NOT NULL;
    DELETE d FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = d.Id AND ISNULL(t.IsDeleted, 0) = 0);
    IF NOT EXISTS (SELECT 1 FROM @ds) THROW 52206, N'Chưa chọn nhân sự.', 1;
    IF (SELECT COUNT(*) FROM @ds) > 500 THROW 52207, N'Mỗi lần chuyển nhóm tối đa 500 người.', 1;

    -- tình trạng từng người
    SELECT t.Id, t.HoTen, t.MaNhanSu, t.LoaiNhanVienId LoaiCu,
           o.Id DotMoId, o.TuNgay DotMoTu,
           (SELECT COUNT(*) FROM dbo.HR_NHANSU_DOTLAMVIEC z WHERE z.NhanSuId = t.Id AND z.IsDeleted = 0) SoDot,
           (SELECT MAX(ISNULL(z.DenNgay, '9999-12-31')) FROM dbo.HR_NHANSU_DOTLAMVIEC z WHERE z.NhanSuId = t.Id AND z.IsDeleted = 0) CuoiCung,
           CAST(t.IsActived AS INT) DangHoatDong,
           CAST(NULL AS NVARCHAR(400)) Loi, CAST(NULL AS VARCHAR(10)) KieuChuyen
    INTO #x
    FROM dbo.THONGTINNHANSU t JOIN @ds d ON d.Id = t.Id
    OUTER APPLY (SELECT TOP 1 Id, TuNgay FROM dbo.HR_NHANSU_DOTLAMVIEC z WHERE z.NhanSuId = t.Id AND z.IsDeleted = 0 AND z.DenNgay IS NULL ORDER BY z.TuNgay DESC) o;

    UPDATE #x SET Loi = N'Đã thuộc loại này' WHERE LoaiCu = @iLoaiMoi AND DotMoId IS NOT NULL;
    UPDATE #x SET Loi = N'Đợt đang làm bắt đầu ' + CONVERT(NVARCHAR(10), DotMoTu, 103) + N' — ngày chuyển phải sau ngày đó'
    WHERE Loi IS NULL AND DotMoId IS NOT NULL AND DotMoTu >= @iNgay;
    UPDATE #x SET Loi = N'Đã nghỉ sau ngày chuyển (đợt cuối kết thúc ' + CONVERT(NVARCHAR(10), CuoiCung, 103) + N')'
    WHERE Loi IS NULL AND DotMoId IS NULL AND SoDot > 0 AND CuoiCung >= @iNgay;
    UPDATE #x SET Loi = N'Chưa có đợt làm việc, ngày vào sau ngày chuyển' WHERE Loi IS NULL AND SoDot = 0 AND DangHoatDong = 1
        AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = #x.Id AND CAST(COALESCE(t.NgayVaoCty, t.NgayKyHopDong, t.NgayTao) AS DATE) >= @iNgay);
    -- CHUYEN: đang làm → khép đợt + mở đợt mới; NHANLAI: đã nghỉ → mở đợt mới (nhận lại với nhóm mới)
    UPDATE #x SET KieuChuyen = CASE WHEN DotMoId IS NOT NULL OR (SoDot = 0 AND DangHoatDong = 1) THEN 'CHUYEN' ELSE 'NHANLAI' END WHERE Loi IS NULL;

    IF @iChiXem = 1
    BEGIN
        SELECT COUNT(*) SoChon, SUM(CASE WHEN KieuChuyen = 'CHUYEN' THEN 1 ELSE 0 END) SoChuyen, SUM(CASE WHEN KieuChuyen = 'NHANLAI' THEN 1 ELSE 0 END) SoNhanLai,
               SUM(CASE WHEN Loi IS NOT NULL THEN 1 ELSE 0 END) SoLoi,
               CASE WHEN @iNgay < DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1) THEN 1 ELSE 0 END LuiThangCu,
               (SELECT COUNT(*) FROM #x x JOIN dbo.HR_BANGLUONG_THANG b ON b.NhanSuId = x.Id AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThaiDuyet = 3
                 AND DATEFROMPARTS(b.Nam, b.Thang, 1) >= DATEFROMPARTS(YEAR(@iNgay), MONTH(@iNgay), 1) WHERE x.Loi IS NULL) SoBangLuongDaChot
        FROM #x;
        SELECT CAST(Id AS VARCHAR(36)) Id, HoTen, MaNhanSu, LoaiCu, dbo.fn_HR_NSN_KhoiCuaLoai(LoaiCu) KhoiCu, KieuChuyen, Loi FROM #x ORDER BY CASE WHEN Loi IS NULL THEN 1 ELSE 0 END, HoTen;
        RETURN;
    END

    DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @ngayTruoc DATE = DATEADD(DAY, -1, @iNgay), @ns UNIQUEIDENTIFIER, @kieu VARCHAR(10), @loaiCu INT, @dotCu UNIQUEIDENTIFIER,
            @loHs UNIQUEIDENTIFIER, @j NVARCHAR(MAX), @dotMoi UNIQUEIDENTIFIER, @db INT, @denCu DATE, @msg NVARCHAR(2000);
    DECLARE @rac TABLE (Json NVARCHAR(MAX));
    DECLARE @kq TABLE (NhanSuId UNIQUEIDENTIFIER, ThanhCong BIT, Loi NVARCHAR(2000));
    INSERT @kq SELECT Id, 0, Loi FROM #x WHERE Loi IS NOT NULL;
    DECLARE cr CURSOR LOCAL FAST_FORWARD FOR SELECT Id, KieuChuyen, LoaiCu, DotMoId FROM #x WHERE Loi IS NULL ORDER BY HoTen;
    OPEN cr; FETCH NEXT FROM cr INTO @ns, @kieu, @loaiCu, @dotCu;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRY
            BEGIN TRAN;
                SET @denCu = NULL;
                IF @kieu = 'CHUYEN'
                BEGIN
                    SET @j = (SELECT NhanSuId = @ns, HanhDong = 'NGHI', Ngay = CONVERT(VARCHAR(10), @ngayTruoc, 23),
                                     LyDo = N'Chuyển nhóm' + ISNULL(N': ' + @iLyDo, N'') FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                    INSERT @rac EXEC dbo.sp_HR_NhanSu_DotLamViec @ThamSo = @j, @Nguoi = @iUserName;
                    SET @dotCu = (SELECT TOP 1 Id FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @ns AND IsDeleted = 0 AND DenNgay = @ngayTruoc ORDER BY TuNgay DESC);
                END
                ELSE SET @dotCu = NULL;
                -- hồ sơ: loại nhân viên (+ phòng ban) — nhật ký cùng lô, phục hồi được
                SET @loHs = NEWID();
                INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
                SELECT @loHs, Id, 'LoaiNhanVienId', CAST(LoaiNhanVienId AS VARCHAR(10)), CAST(@iLoaiMoi AS VARCHAR(10)), N'Chuyển nhóm' + ISNULL(N': ' + @iLyDo, N''), @iUserName
                FROM dbo.THONGTINNHANSU WHERE Id = @ns AND ISNULL(LoaiNhanVienId, -1) <> @iLoaiMoi;
                IF @iPhongBanId IS NOT NULL
                    INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
                    SELECT @loHs, Id, 'PhongBanId', CAST(PhongBanId AS VARCHAR(36)), CAST(@iPhongBanId AS VARCHAR(36)), N'Chuyển nhóm', @iUserName
                    FROM dbo.THONGTINNHANSU WHERE Id = @ns AND (PhongBanId IS NULL OR PhongBanId <> @iPhongBanId);
                UPDATE dbo.THONGTINNHANSU SET LoaiNhanVienId = @iLoaiMoi, PhongBanId = COALESCE(@iPhongBanId, CASE WHEN @iDonViId IS NOT NULL AND
                        NOT EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN p WHERE p.Id = THONGTINNHANSU.PhongBanId AND p.DonViId = @iDonViId) THEN NULL ELSE PhongBanId END),
                       NgaySua = GETDATE(), NguoiSua = @iUserName
                WHERE Id = @ns;
                -- đợt mới (đơn vị mới nếu chọn) + diễn biến loại theo ngày + đồng bộ + lưu vết (SP có sẵn)
                SET @j = (SELECT NhanSuId = @ns, HanhDong = 'VAOLAI', Ngay = CONVERT(VARCHAR(10), @iNgay, 23), LoaiNhanVienId = @iLoaiMoi,
                                 DonViId = CAST(@iDonViId AS VARCHAR(36)), LyDo = N'Chuyển nhóm' + ISNULL(N': ' + @iLyDo, N'') FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                INSERT @rac EXEC dbo.sp_HR_NhanSu_DotLamViec @ThamSo = @j, @Nguoi = @iUserName;
                SET @dotMoi = (SELECT TOP 1 Id FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @ns AND IsDeleted = 0 AND TuNgay = @iNgay AND DenNgay IS NULL ORDER BY NgayTao DESC);
                SET @db = (SELECT TOP 1 Id FROM dbo.HR_NHANSU_DIENBIEN_LOAI WHERE NhanSuId = @ns AND IsDeleted = 0 AND TuNgay = @iNgay AND LoaiNhanVienId = @iLoaiMoi ORDER BY Id DESC);
                IF @iPhongBanId IS NOT NULL OR @iDonViId IS NOT NULL   -- 04/12: tài khoản đổi theo phòng ban / đơn vị
                BEGIN DECLARE @csvTk NVARCHAR(MAX) = CAST(@ns AS NVARCHAR(36)); EXEC dbo.sp_HR_NSN_DongBoTaiKhoan @iUserName, @csvTk; END
                INSERT dbo.HR_NHANSU_CHUYENNHOM (LoChuyen, LoHoSo, NhanSuId, LoaiCu, LoaiMoi, NgayChuyen, DotCuId, DotCuDenNgay, DotMoiId, DienBienId, LyDo, NguoiTao)
                VALUES (@lo, @loHs, @ns, @loaiCu, @iLoaiMoi, @iNgay, @dotCu, NULL, @dotMoi, @db, @iLyDo, @iUserName);
            COMMIT;
            INSERT @kq VALUES (@ns, 1, NULL);
        END TRY
        BEGIN CATCH
            IF XACT_STATE() <> 0 ROLLBACK;
            SET @msg = ERROR_MESSAGE();
            INSERT @kq VALUES (@ns, 0, @msg);
        END CATCH
        FETCH NEXT FROM cr INTO @ns, @kieu, @loaiCu, @dotCu;
    END
    CLOSE cr; DEALLOCATE cr;
    SELECT CAST(@lo AS VARCHAR(36)) LoChuyen, (SELECT COUNT(*) FROM @kq) SoChon, (SELECT COUNT(*) FROM @kq WHERE ThanhCong = 1) SoThanhCong, (SELECT COUNT(*) FROM @kq WHERE ThanhCong = 0) SoLoi;
    SELECT CAST(k.NhanSuId AS VARCHAR(36)) Id, t.HoTen, k.Loi FROM @kq k JOIN dbo.THONGTINNHANSU t ON t.Id = k.NhanSuId WHERE k.ThanhCong = 0 ORDER BY t.HoTen;
END

GO

CREATE OR ALTER PROCEDURE dbo.sp_DM_PHONGBAN_DiDoi
    @iUserName VARCHAR(256), @iId UNIQUEIDENTIFIER, @iDonViMoiId UNIQUEIDENTIFIER, @iGhiChu NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @dvCu UNIQUEIDENTIFIER, @ma NVARCHAR(100), @ten NVARCHAR(1000), @hd BIT, @db INT;
    SELECT @dvCu = DonViId, @ma = Ma, @ten = TenGoi, @hd = IsActived, @db = SoLuongDinhBien FROM dbo.DM_PHONGBAN WHERE Id = @iId AND IsDeleted = 0;
    IF @dvCu IS NULL THROW 52177, N'Không tìm thấy phòng ban (hoặc đã xoá).', 1;
    IF @dvCu = @iDonViMoiId THROW 52178, N'Phòng ban đang thuộc đơn vị này rồi.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @iDonViMoiId AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1)
        THROW 52179, N'Đơn vị đích không tồn tại hoặc đang ngừng hoạt động.', 1;
    IF EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN WHERE IsDeleted = 0 AND DonViId = @iDonViMoiId AND Id <> @iId AND LTRIM(RTRIM(Ma)) = LTRIM(RTRIM(@ma)))
    BEGIN DECLARE @m1 NVARCHAR(400) = N'Đơn vị đích đã có phòng mã «' + @ma + N'» — đổi mã trước khi di dời.'; THROW 52180, @m1, 1; END
    IF EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN WHERE IsDeleted = 0 AND DonViId = @iDonViMoiId AND Id <> @iId
               AND LTRIM(RTRIM(TenGoi)) COLLATE Vietnamese_CI_AI = LTRIM(RTRIM(@ten)) COLLATE Vietnamese_CI_AI)
    BEGIN DECLARE @m2 NVARCHAR(1200) = N'Đơn vị đích đã có phòng «' + @ten + N'» — đổi tên trước khi di dời.'; THROW 52181, @m2, 1; END

    DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @gc NVARCHAR(500) = ISNULL(@iGhiChu, N'Di dời phòng ban sang đơn vị khác');
    BEGIN TRAN;
        INSERT dbo.DM_PHONGBAN_LS (PhongBanId, HanhDong, DuLieuCu, GhiChu, NguoiSua, LoId)
        SELECT @iId, 'DIDOI', (SELECT Id, DonViId, Ma, TenGoi, IsActived, IsDeleted, SoLuongDinhBien FROM dbo.DM_PHONGBAN WHERE Id = @iId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @gc, @iUserName, @lo;
        INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
        SELECT @lo, t.Id, 'DonViId', CAST(t.DonViId AS VARCHAR(36)), CAST(@iDonViMoiId AS VARCHAR(36)), @gc, @iUserName
        FROM dbo.THONGTINNHANSU t WHERE t.PhongBanId = @iId AND ISNULL(t.IsDeleted, 0) = 0 AND (t.DonViId IS NULL OR t.DonViId <> @iDonViMoiId);
        UPDATE dbo.THONGTINNHANSU SET DonViId = @iDonViMoiId, NgaySua = GETDATE(), NguoiSua = @iUserName
        WHERE PhongBanId = @iId AND ISNULL(IsDeleted, 0) = 0 AND (DonViId IS NULL OR DonViId <> @iDonViMoiId);
        DECLARE @nguoi INT = @@ROWCOUNT;
        UPDATE dbo.DM_PHONGBAN SET DonViId = @iDonViMoiId, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @iId;
        -- 04/12: tài khoản của người trong phòng đổi đơn vị theo hồ sơ; tài khoản cùng phòng ban mà không gắn hồ sơ cũng theo phòng
        DECLARE @csvTk NVARCHAR(MAX) = (SELECT STRING_AGG(CAST(Id AS NVARCHAR(36)), ',') FROM dbo.THONGTINNHANSU WHERE PhongBanId = @iId AND ISNULL(IsDeleted, 0) = 0);
        IF @csvTk IS NOT NULL EXEC dbo.sp_HR_NSN_DongBoTaiKhoan @iUserName, @csvTk;
        UPDATE dbo.TAIKHOAN SET DonViId = @iDonViMoiId, NgaySua = GETDATE(), NguoiSua = LEFT(@iUserName, 100)
        WHERE PhongBanId = @iId AND ISNULL(IsDeleted, 0) = 0 AND (DonViId IS NULL OR DonViId <> @iDonViMoiId);
    COMMIT;
    SELECT CAST(@iId AS VARCHAR(36)) Id, @ten TenGoi, @nguoi SoNguoi, CAST(@lo AS VARCHAR(36)) LoId,
           (SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE PhongBanId = @iId AND ISNULL(IsDeleted, 0) = 0 AND (DonViId IS NULL OR DonViId <> @iDonViMoiId)) SoTaiKhoanGiuDonVi;
END

GO

/* ---- SP Save: upsert QĐ, áp hiệu lực 1 lần (DaApDung) + ghi lịch sử ---- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_QuyetDinhNhanSu_Save
    @Id UNIQUEIDENTIFIER = NULL,
    @NhanSuId UNIQUEIDENTIFIER,
    @LoaiQD INT,
    @SoQuyetDinh NVARCHAR(256) = NULL,
    @NgayQuyetDinh DATE,
    @NgayHieuLuc DATE = NULL,
    @ChucVuMoiId UNIQUEIDENTIFIER = NULL,
    @PhongBanMoiId UNIQUEIDENTIFIER = NULL,
    @DonViMoiId UNIQUEIDENTIFIER = NULL,
    @LyDo NVARCHAR(MAX) = NULL,
    @BanGiao NVARCHAR(MAX) = NULL,
    @NguoiKy NVARCHAR(256) = NULL,
    @GhiChu NVARCHAR(MAX) = NULL,
    @NguoiThaoTac NVARCHAR(256) = N'system'
AS
BEGIN
  SET NOCOUNT ON;
  BEGIN TRY
    BEGIN TRAN;
    DECLARE @now DATETIME = GETDATE();
    DECLARE @cvCu UNIQUEIDENTIFIER, @pbCu UNIQUEIDENTIFIER, @dvCu UNIQUEIDENTIFIER;
    SELECT @cvCu=ChucVuId, @pbCu=PhongBanId, @dvCu=DonViId FROM dbo.THONGTINNHANSU WHERE Id=@NhanSuId;

    IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.HR_QUYETDINH_NHANSU WHERE Id=@Id)
    BEGIN
      SET @Id = ISNULL(@Id, NEWID());
      INSERT dbo.HR_QUYETDINH_NHANSU
        (Id,NhanSuId,LoaiQD,SoQuyetDinh,NgayQuyetDinh,NgayHieuLuc,
         ChucVuCuId,ChucVuMoiId,PhongBanCuId,PhongBanMoiId,DonViCuId,DonViMoiId,
         LyDo,BanGiao,NguoiKy,GhiChu,DaApDung,NgayTao,NguoiTao,IsActived,IsDeleted)
      VALUES
        (@Id,@NhanSuId,@LoaiQD,@SoQuyetDinh,@NgayQuyetDinh,@NgayHieuLuc,
         @cvCu,@ChucVuMoiId,@pbCu,@PhongBanMoiId,@dvCu,@DonViMoiId,
         @LyDo,@BanGiao,@NguoiKy,@GhiChu,0,@now,@NguoiThaoTac,1,0);
    END
    ELSE
    BEGIN
      UPDATE dbo.HR_QUYETDINH_NHANSU
        SET LoaiQD=@LoaiQD, SoQuyetDinh=@SoQuyetDinh, NgayQuyetDinh=@NgayQuyetDinh, NgayHieuLuc=@NgayHieuLuc,
            ChucVuMoiId=@ChucVuMoiId, PhongBanMoiId=@PhongBanMoiId, DonViMoiId=@DonViMoiId,
            LyDo=@LyDo, BanGiao=@BanGiao, NguoiKy=@NguoiKy, GhiChu=@GhiChu,
            NgaySua=@now, NguoiSua=@NguoiThaoTac
      WHERE Id=@Id;
    END

    -- Áp hiệu lực 1 lần khi đã có ngày hiệu lực <= hôm nay và chưa áp dụng
    DECLARE @daAp BIT = (SELECT DaApDung FROM dbo.HR_QUYETDINH_NHANSU WHERE Id=@Id);
    IF @daAp=0 AND @NgayHieuLuc IS NOT NULL AND @NgayHieuLuc <= CAST(@now AS DATE)
    BEGIN
      DECLARE @ten NVARCHAR(256) = (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id=@NhanSuId);
      DECLARE @sk NVARCHAR(256) = CASE @LoaiQD WHEN 1 THEN N'Bổ nhiệm' WHEN 2 THEN N'Điều chuyển' WHEN 3 THEN N'Nghỉ việc' ELSE N'Quyết định nhân sự' END;
      DECLARE @mota NVARCHAR(MAX) = @sk + CASE WHEN @SoQuyetDinh IS NOT NULL THEN N' theo QĐ ' + @SoQuyetDinh ELSE N'' END
                                  + CASE WHEN @LyDo IS NOT NULL THEN N'. Lý do: ' + @LyDo ELSE N'' END
                                  + CASE WHEN @LoaiQD=3 AND @BanGiao IS NOT NULL THEN N'. Bàn giao: ' + @BanGiao ELSE N'' END;

      IF @LoaiQD = 3
        UPDATE dbo.THONGTINNHANSU SET IsActived=0, NgaySua=@now, NguoiSua=@NguoiThaoTac WHERE Id=@NhanSuId;
      ELSE
        UPDATE dbo.THONGTINNHANSU
          SET ChucVuId=ISNULL(@ChucVuMoiId,ChucVuId),
              PhongBanId=ISNULL(@PhongBanMoiId,PhongBanId),
              DonViId=ISNULL(@DonViMoiId,DonViId),
              IsActived=1, NgaySua=@now, NguoiSua=@NguoiThaoTac
        WHERE Id=@NhanSuId;
      -- 04/12: quyết định đổi phòng ban / đơn vị → tài khoản đăng nhập đổi theo
      IF @PhongBanMoiId IS NOT NULL OR @DonViMoiId IS NOT NULL
      BEGIN DECLARE @csvTk NVARCHAR(MAX) = CAST(@NhanSuId AS NVARCHAR(36)); EXEC dbo.sp_HR_NSN_DongBoTaiKhoan @NguoiThaoTac, @csvTk; END

      INSERT dbo.NHANSU_QUATRINH_LICHSU
        (Id,NhanSuId,TuNgay,DenNgay,NoiDungSuKien,MoTa,GhiChu,NgayTao,NguoiTao,IsActived,IsDeleted)
      VALUES
        (NEWID(),@NhanSuId,@NgayHieuLuc,CASE WHEN @LoaiQD=3 THEN @NgayHieuLuc ELSE NULL END,
         @sk,@mota,@GhiChu,@now,@NguoiThaoTac,1,0);

      UPDATE dbo.HR_QUYETDINH_NHANSU SET DaApDung=1 WHERE Id=@Id;
    END
    COMMIT;
    SELECT 1 AS Success, N'Lưu quyết định thành công' AS [Message], @Id AS Id;
  END TRY
  BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK;
    SELECT 0 AS Success, ERROR_MESSAGE() AS [Message], CAST(NULL AS UNIQUEIDENTIFIER) AS Id;
  END CATCH
END

GO
