/* =====================================================================================================================
   12/12/2026 — BỘ MÁY DANH MỤC CHUNG · ĐỢT 8 (chủ dự án «Làm đợt 8 danh mục chung», chọn: Phụ cấp + Ngạch lương, Trạng thái
   hệ thống (chỉ sửa), Ngày nghỉ lễ — kèm «Dừng ở đợt 7» → phần còn lại nhiều tầng giữ màn riêng). Nối tiếp đợt 1…7.
   · Bộ máy (sp_DM_Chung bản 8 — giữ nguyên hành vi đợt 1–7), tuỳ chọn mới:
     - cột «KhoaKhiSua»: chỉ nhập khi thêm, sửa giữ nguyên (mã phụ cấp PC_COM_TRUA / PC_DOC_HAI đang dùng trong thủ tục lương);
     - cột «TinhBang»: biểu thức tính từ ô khác, ghi cả khi thêm lẫn sửa (Ngày nghỉ lễ: Nam = YEAR(Ngay));
     - ThamChieu {"ChiSua":true}: danh mục hệ thống chỉ sửa, không thêm / xoá (code dùng số cố định); «dm» trả cờ ChiSua cho giao diện;
     - ThamChieu {"ChanNeu":{"Cot","Sql","Loi"}}: chặn sửa / xoá / ngừng / phục hồi khi điều kiện đúng với giá trị cũ hoặc mới
       (Ngày nghỉ lễ thuộc tháng lương đã chi trả — HR_LUONG_KY_CHITRA.TrangThai = 1 ở bất kỳ đơn vị nào).
   · Đợt 8 = Phụ cấp (payrollallowance — màn riêng giữ, định mức tiền vẫn ở màn đó), Ngạch lương + Ngày nghỉ lễ (quyền theo
     Cấu hình lương), Độ ưu tiên yêu cầu / Tình trạng yêu cầu / Loại luân chuyển (chỉ sửa; quyền theo Danh mục dùng chung = admin).
   Không đổi bảng / dữ liệu danh mục. Idempotent. Phục hồi: khối cuối tệp.
   Đã chạy: DEV 12/12 (thử 25 ca, đã dọn) · PROD 12/12 (sao lưu _bk_DM_CHUNG_CAUHINH_dot8_20261212 52 dòng; md5 sp 1421CA7E + cấu hình 0634D5EC = DEV, 58 dòng)
   ===================================================================================================================== */
SET NOCOUNT ON;
GO

/* ---------- Cấu hình đợt 8 ---------- */
DECLARE @cfg TABLE (Ma VARCHAR(50), TenGoi NVARCHAR(200), Bang SYSNAME, Cot NVARCHAR(MAX), ThamChieu NVARCHAR(MAX), ThuTu INT, ChiChon BIT);
INSERT @cfg VALUES
('payrollallowance', N'Phụ cấp', 'HR_DM_PHUCAP',
 N'[{"Cot":"MaPhuCap","Nhan":"Mã","Vai":"ma","BatBuoc":true,"KhoaKhiSua":true},{"Cot":"TenPhuCap","Nhan":"Tên phụ cấp","Vai":"ten","BatBuoc":true},{"Cot":"LoaiPhuCap","Nhan":"Loại","Kieu":"nguyen","An":true,"MacDinh":"1"},{"Cot":"ThuTu","Nhan":"Thứ tự","Kieu":"nguyen","Vai":"thutu"},{"Cot":"GhiChu","Nhan":"Ghi chú"}]',
 N'[{"Bang":"HR_DM_PHUCAP_DINHMUC","Cot":"PhuCapId"}]', 259, 0),
('ngachluong', N'Ngạch lương', 'DM_NGACHLUONG',
 N'[{"Cot":"MaNgach","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenNgach","Nhan":"Ngạch lương","Vai":"ten","BatBuoc":true},{"Cot":"ThuTu","Nhan":"Thứ tự","Kieu":"nguyen","Vai":"thutu"},{"Cot":"GhiChu","Nhan":"Ghi chú"}]',
 N'[{"Bang":"THONGTINNHANSU","Cot":"NgachLuongId"},{"Bang":"DM_BACLUONG","Cot":"NgachLuongId"},{"Bang":"HR_QUATRINH_BACLUONG","Cot":"NgachLuongId"}]', 260, 0),
('ngaynghile', N'Ngày nghỉ lễ', 'HR_DM_NGAYNGHI_LE',
 N'[{"Cot":"Ngay","Nhan":"Ngày","Kieu":"ngay","BatBuoc":true,"KhongTrung":true,"SapXep":true},{"Cot":"TenNgay","Nhan":"Tên ngày lễ","Vai":"ten","BatBuoc":true,"TrungCung":["Ngay"]},{"Cot":"Nam","Nhan":"Năm","Kieu":"nguyen","An":true,"TinhBang":"YEAR(TRY_CONVERT(DATE, JSON_VALUE(@J, ''$.Ngay''), 23))"},{"Cot":"LoaiNgay","Nhan":"Loại","Kieu":"nguyen","An":true,"MacDinh":"1"},{"Cot":"GhiChu","Nhan":"Ghi chú"}]',
 N'[{"ChanNeu":{"Cot":"Ngay","Sql":"EXISTS (SELECT 1 FROM dbo.HR_LUONG_KY_CHITRA k WHERE k.TrangThai = 1 AND k.Nam = YEAR(@d) AND k.Thang = MONTH(@d))","Loi":"Ngày thuộc tháng lương đã chi trả — không sửa / xoá được (cần thì mở khoá tháng ở Sổ lương trước)."}}]', 261, 0),
('douutienyeucau', N'Độ ưu tiên yêu cầu', 'SYS_DOUUTIENNOIDUNGYEUCAU',
 N'[{"Cot":"TenGoi","Nhan":"Độ ưu tiên","Vai":"ten","BatBuoc":true},{"Cot":"PhanHoiGio","Nhan":"Phản hồi trong (giờ)","Kieu":"nguyen","Min":0,"Max":8760},{"Cot":"XuLyGio","Nhan":"Xử lý trong (giờ)","Kieu":"nguyen","Min":0,"Max":8760},{"Cot":"Class","Nhan":"Màu","An":true}]',
 N'[{"ChiSua":true}]', 320, 0),
('tinhtrangyeucau', N'Tình trạng yêu cầu', 'SYS_TINHTRANGNOIDUNGYEUCAU',
 N'[{"Cot":"TenGoi","Nhan":"Tình trạng","Vai":"ten","BatBuoc":true},{"Cot":"Class","Nhan":"Màu","An":true}]',
 N'[{"ChiSua":true}]', 321, 0),
('loailuanchuyen', N'Loại luân chuyển', 'SYS_LOAILUANCHUYEN',
 N'[{"Cot":"TenGoi","Nhan":"Loại luân chuyển","Vai":"ten","BatBuoc":true}]',
 N'[{"ChiSua":true}]', 262, 0);

-- chỉ nhận bảng có thật + đủ cột cấu hình (sai thì dừng, không ghi)
DECLARE @loi NVARCHAR(400) = (
    SELECT TOP 1 c.Ma + N': cột ' + j.Cot FROM @cfg c CROSS APPLY OPENJSON(c.Cot) WITH (Cot SYSNAME) j
    WHERE COL_LENGTH('dbo.' + c.Bang, j.Cot) IS NULL);
IF @loi IS NOT NULL THROW 51000, @loi, 1;

MERGE dbo.DM_CHUNG_CAUHINH AS d USING @cfg AS s ON d.Ma = s.Ma
WHEN MATCHED THEN UPDATE SET TenGoi = s.TenGoi, Bang = s.Bang, Cot = s.Cot, ThamChieu = s.ThamChieu, ThuTu = s.ThuTu, ChiChon = s.ChiChon, NgaySua = GETDATE()
WHEN NOT MATCHED THEN INSERT (Ma, TenGoi, Bang, Cot, ThamChieu, ThuTu, ChiChon) VALUES (s.Ma, s.TenGoi, s.Bang, s.Cot, s.ThamChieu, s.ThuTu, s.ChiChon);
GO

CREATE OR ALTER PROCEDURE dbo.sp_DM_Chung
    @Lenh  VARCHAR(20),
    @Json  NVARCHAR(MAX) = NULL,
    @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Json = ISNULL(NULLIF(@Json, N''), N'{}');
    IF ISJSON(@Json) = 0 THROW 51000, N'Tham số không hợp lệ.', 1;
    DECLARE @sql NVARCHAR(MAX), @msg NVARCHAR(1000);

    /* ---------- dm: danh sách danh mục chạy bằng bộ máy + số dòng ---------- */
    IF @Lenh = 'dm'
    BEGIN
        CREATE TABLE #dem (Ma VARCHAR(50), SoDong INT);
        SET @sql = N'';
        SELECT @sql = @sql + CASE WHEN @sql = N'' THEN N'' ELSE N' UNION ALL ' END
             + N'SELECT ' + QUOTENAME(Ma, '''') + N', COUNT(*) FROM dbo.' + QUOTENAME(Bang)
             + CASE WHEN COL_LENGTH('dbo.' + Bang, 'IsDeleted') IS NOT NULL THEN N' WHERE IsDeleted = 0' ELSE N'' END
        FROM dbo.DM_CHUNG_CAUHINH WHERE IsActived = 1 AND ChiChon = 0 AND OBJECT_ID('dbo.' + Bang, 'U') IS NOT NULL;
        IF @sql <> N'' INSERT #dem EXEC sp_executesql @sql;
        SELECT (SELECT c.Ma, c.TenGoi, Cot = JSON_QUERY(c.Cot), SoDong = ISNULL(d.SoDong, 0),
                       CoNgung = CAST(CASE WHEN COL_LENGTH('dbo.' + c.Bang, 'IsActived') IS NULL THEN 0 ELSE 1 END AS BIT),
                       ChiSua = CAST(CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(c.ThamChieu) WHERE JSON_VALUE(value, '$.ChiSua') = 'true') THEN 1 ELSE 0 END AS BIT)   -- đợt 8
                FROM dbo.DM_CHUNG_CAUHINH c LEFT JOIN #dem d ON d.Ma = c.Ma
                WHERE c.IsActived = 1 AND c.ChiChon = 0 ORDER BY c.ThuTu, c.TenGoi
                FOR JSON PATH) AS Kq;
        RETURN;
    END;

    /* ---------- nạp cấu hình danh mục ---------- */
    DECLARE @Ma VARCHAR(50) = LOWER(LTRIM(RTRIM(JSON_VALUE(@Json, '$.Ma')))), @Bang SYSNAME, @CotCfg NVARCHAR(MAX), @TC NVARCHAR(MAX), @ChiChon BIT;
    SELECT @Bang = Bang, @CotCfg = Cot, @TC = ISNULL(ThamChieu, N'[]'), @ChiChon = ChiChon FROM dbo.DM_CHUNG_CAUHINH WHERE Ma = @Ma AND IsActived = 1;
    IF @Bang IS NULL OR OBJECT_ID('dbo.' + @Bang, 'U') IS NULL THROW 51000, N'Danh mục không hợp lệ.', 1;
    IF @ChiChon = 1 AND @Lenh <> 'chon' THROW 51000, N'Danh mục này sửa ở màn riêng.', 1;   -- đợt 2: vd Đơn vị chỉ làm nguồn ô chọn
    DECLARE @T NVARCHAR(300) = N'dbo.' + QUOTENAME(@Bang), @oid INT = OBJECT_ID('dbo.' + @Bang, 'U');
    DECLARE @coXoa BIT = IIF(COL_LENGTH('dbo.' + @Bang, 'IsDeleted') IS NULL, 0, 1),
            @coDung BIT = IIF(COL_LENGTH('dbo.' + @Bang, 'IsActived') IS NULL, 0, 1);
    -- đợt 3: khoá Id GUID hoặc số nguyên (không tự tăng); bảng không có IsDeleted → xoá hẳn khi chưa dùng, phục hồi từ nhật ký
    DECLARE @IdKieu NVARCHAR(40), @IdTypeId INT;
    SELECT @IdKieu = CASE t.name WHEN 'uniqueidentifier' THEN N'UNIQUEIDENTIFIER' WHEN 'int' THEN N'INT' WHEN 'bigint' THEN N'BIGINT' WHEN 'smallint' THEN N'SMALLINT' END,
           @IdTypeId = sc.system_type_id
    FROM sys.columns sc JOIN sys.types t ON t.user_type_id = sc.user_type_id WHERE sc.object_id = @oid AND sc.name = 'Id';
    IF @IdKieu IS NULL THROW 51000, N'Danh mục chưa hỗ trợ kiểu khoá này.', 1;
    DECLARE @TuTang BIT = ISNULL(CAST(COLUMNPROPERTY(@oid, 'Id', 'IsIdentity') AS BIT), 0);   -- đợt 4: khoá số tự tăng (Trạng thái tài sản)

    DECLARE @c TABLE (STT INT, Cot SYSNAME, Nhan NVARCHAR(200), Kieu VARCHAR(10), Vai VARCHAR(10), BatBuoc BIT, MacDinh NVARCHAR(200), ChonTu VARCHAR(50),
                      DoDai INT, KhongNull BIT, KieuSql NVARCHAR(40), TrungToanBang BIT, KhongTrung BIT, TrungKhoa BIT,
                      Min DECIMAL(38,6), Max DECIMAL(38,6), TrungCung NVARCHAR(MAX), An BIT, SapXep BIT, KhoaKhiSua BIT, TinhBang NVARCHAR(MAX));
    INSERT @c
    SELECT CAST(o.[key] AS INT), j.Cot, ISNULL(j.Nhan, j.Cot), ISNULL(j.Kieu, 'chu'), j.Vai, ISNULL(j.BatBuoc, 0), j.MacDinh, j.ChonTu,
           CASE WHEN sc.max_length = -1 THEN NULL WHEN t.name IN ('nvarchar', 'nchar') THEN sc.max_length / 2 ELSE sc.max_length END,
           CAST(1 - sc.is_nullable AS BIT),
           CASE ISNULL(j.Kieu, 'chu') WHEN 'so' THEN N'DECIMAL(38,6)' WHEN 'nguyen' THEN N'INT' WHEN 'co' THEN N'BIT' WHEN 'chon' THEN IIF(t.name = 'int', N'INT', N'UNIQUEIDENTIFIER') WHEN 'gio' THEN N'TIME(0)' WHEN 'ngay' THEN N'DATE' ELSE N'NVARCHAR(MAX)' END,   -- đợt 5: 'ngay' (Xe: hạn đăng kiểm)
           ISNULL(j.TrungToanBang, 0) | ISNULL(j.KhongTrung, 0), ISNULL(j.KhongTrung, 0), ISNULL(j.TrungKhoa, 0),
           j.Min, j.Max, j.TrungCung, ISNULL(j.An, 0), ISNULL(j.SapXep, 0), ISNULL(j.KhoaKhiSua, 0), j.TinhBang   -- đợt 8: KhoaKhiSua = chỉ nhập khi thêm (mã phụ cấp code dùng), TinhBang = biểu thức tính từ ô khác (Năm ← Ngày)   -- đợt 7: Min/Max (xác suất 0–100), TrungCung = không trùng cùng cột khác (tỷ giá: tiền tệ + ngày), An = cột ẩn chỉ lấy mặc định khi thêm
           -- đợt 6: KhongTrung = cột thường không được trùng (MST), TrungKhoa = so theo tên chuẩn hoá (fn_DM_KhoaTen)
           -- đợt 4: mã duy nhất toàn bảng dù có dòng cha (Hàng hoá: lọc theo đơn vị, mã không trùng giữa đơn vị)
    FROM OPENJSON(@CotCfg) o
    CROSS APPLY OPENJSON(o.value) WITH (Cot SYSNAME, Nhan NVARCHAR(200), Kieu VARCHAR(10), Vai VARCHAR(10), BatBuoc BIT, MacDinh NVARCHAR(200), ChonTu VARCHAR(50), TrungToanBang BIT, KhongTrung BIT, TrungKhoa BIT,
                                        Min DECIMAL(38,6), Max DECIMAL(38,6), TrungCung NVARCHAR(MAX) AS JSON, An BIT, SapXep BIT, KhoaKhiSua BIT, TinhBang NVARCHAR(MAX)) j
    JOIN sys.columns sc ON sc.object_id = @oid AND sc.name = j.Cot
    JOIN sys.types t ON t.user_type_id = sc.user_type_id;
    IF (SELECT COUNT(*) FROM OPENJSON(@CotCfg)) <> (SELECT COUNT(*) FROM @c) THROW 51000, N'Cấu hình danh mục không khớp bảng.', 1;
    DECLARE @CotTen SYSNAME = (SELECT TOP 1 Cot FROM @c WHERE Vai = 'ten'),
            @CotMa SYSNAME = (SELECT TOP 1 Cot FROM @c WHERE Vai = 'ma'),
            @CotThuTu SYSNAME = (SELECT TOP 1 Cot FROM @c WHERE Vai = 'thutu'),
            @CotCha SYSNAME = (SELECT TOP 1 Cot FROM @c WHERE Vai = 'cha' AND Kieu = 'chon'),
            @CotSapXep SYSNAME = (SELECT TOP 1 Cot FROM @c WHERE SapXep = 1);   -- đợt 7: xếp trước theo cột này (Tài khoản kế toán: số tài khoản)   -- đợt 2: trùng mã / tên xét trong cùng dòng cha

    -- câu đếm «đang dùng»: chỉ cột GUID có thật ở bảng tham chiếu
    DECLARE @sqlDung NVARCHAR(MAX) = N'';
    SELECT @sqlDung = @sqlDung + CASE WHEN @sqlDung = N'' THEN N'' ELSE N' UNION ALL ' END
         + N'SELECT K = ' + QUOTENAME(j.Cot) + N' FROM dbo.' + QUOTENAME(j.Bang) + N' WHERE ' + QUOTENAME(j.Cot) + N' IS NOT NULL'
         + CASE WHEN @coXoa = 1 AND COL_LENGTH('dbo.' + j.Bang, 'IsDeleted') IS NOT NULL THEN N' AND IsDeleted = 0' ELSE N'' END
    FROM OPENJSON(@TC) WITH (Bang SYSNAME, Cot SYSNAME) j
    JOIN sys.columns sc ON sc.object_id = OBJECT_ID('dbo.' + j.Bang, 'U') AND sc.name = j.Cot AND sc.system_type_id = @IdTypeId;
    -- đợt 6: dòng cố định (code dùng số, vd Trình độ «Khác» = 7) tính như đang dùng → không xoá được
    -- đợt 8: {"ChiSua":true} = danh mục hệ thống chỉ sửa (code dùng số cố định); {"ChanNeu":{"Cot","Sql","Loi"}} = chặn sửa / xoá khi điều kiện đúng (@d = giá trị ô)
    DECLARE @ChiSua BIT = IIF(EXISTS (SELECT 1 FROM OPENJSON(@TC) WHERE JSON_VALUE(value, '$.ChiSua') = 'true'), 1, 0),
            @ChanCot SYSNAME = (SELECT TOP 1 JSON_VALUE(value, '$.ChanNeu.Cot') FROM OPENJSON(@TC) WHERE JSON_VALUE(value, '$.ChanNeu.Cot') IS NOT NULL),
            @ChanSql NVARCHAR(MAX) = (SELECT TOP 1 JSON_VALUE(value, '$.ChanNeu.Sql') FROM OPENJSON(@TC) WHERE JSON_VALUE(value, '$.ChanNeu.Sql') IS NOT NULL),
            @ChanLoi NVARCHAR(1000) = (SELECT TOP 1 JSON_VALUE(value, '$.ChanNeu.Loi') FROM OPENJSON(@TC) WHERE JSON_VALUE(value, '$.ChanNeu.Loi') IS NOT NULL);
    DECLARE @CoDinh NVARCHAR(MAX) = (SELECT TOP 1 JSON_QUERY(value, '$.CoDinh') FROM OPENJSON(@TC) WHERE JSON_QUERY(value, '$.CoDinh') IS NOT NULL);
    IF @CoDinh IS NOT NULL
        SET @sqlDung = @sqlDung + CASE WHEN @sqlDung = N'' THEN N'' ELSE N' UNION ALL ' END
                     + N'SELECT K = TRY_CAST(value AS ' + @IdKieu + N') FROM OPENJSON(N''' + REPLACE(@CoDinh, N'''', N'''''') + N''')';
    SET @sqlDung = CASE WHEN @sqlDung = N'' THEN N'SELECT K = CAST(NULL AS ' + @IdKieu + N'), N = 0 WHERE 1 = 0'
                     ELSE N'SELECT K, N = COUNT(*) FROM (' + @sqlDung + N') u GROUP BY K' END;

    /* ---------- ds: danh sách dòng ---------- */
    IF @Lenh = 'ds'
    BEGIN
        DECLARE @Tim NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@Json, '$.Tim'))), N''),
                @DaXoa BIT = IIF(JSON_VALUE(@Json, '$.DaXoa') IN ('true', '1'), 1, 0);
        DECLARE @TimL NVARCHAR(220) = N'%' + REPLACE(REPLACE(REPLACE(@Tim, N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]') + N'%';
        DECLARE @chon NVARCHAR(MAX) = N'', @dkTim NVARCHAR(MAX) = N'';
        IF @coXoa = 0 AND @DaXoa = 1
        BEGIN
            DECLARE @wDx NVARCHAR(MAX) = N'Id ' + @IdKieu + N' ''$.Id''', @cDx NVARCHAR(MAX) = N'';
            SELECT @wDx = @wDx + N', ' + QUOTENAME(Cot) + N' ' + KieuSql + N' ''$."' + Cot + N'"''', @cDx = @cDx + N', X.' + QUOTENAME(Cot) FROM @c ORDER BY STT;
            SET @sql = N'SELECT @kq = (SELECT X.Id' + @cDx + N', DangDung = CAST(0 AS BIT), NguoiSua = l.Nguoi, NgaySua = l.Ngay, SoDung = 0'
                + N' FROM (SELECT KhoaId, ThaoTac, Truoc, Nguoi, Ngay, rn = ROW_NUMBER() OVER (PARTITION BY KhoaId ORDER BY Ngay DESC, Id DESC) FROM dbo.DM_CHUNG_LS WHERE Ma = @Ma) l'
                + N' CROSS APPLY OPENJSON(l.Truoc) WITH (' + @wDx + N') X'
                + N' WHERE l.rn = 1 AND l.ThaoTac = ''XOA'' AND NOT EXISTS (SELECT 1 FROM ' + @T + N' Y WHERE Y.Id = X.Id)'
                + N' ORDER BY X.' + QUOTENAME(@CotTen) + N' FOR JSON PATH, INCLUDE_NULL_VALUES)';
            DECLARE @kqDx NVARCHAR(MAX);
            EXEC sp_executesql @sql, N'@Ma VARCHAR(50), @kq NVARCHAR(MAX) OUTPUT', @Ma, @kqDx OUTPUT;
            SELECT ISNULL(@kqDx, N'[]') AS Kq;
            RETURN;
        END;
        SELECT @chon = @chon + N', X.' + QUOTENAME(Cot) FROM @c ORDER BY STT;
        SELECT @dkTim = @dkTim + CASE WHEN @dkTim = N'' THEN N'' ELSE N' OR ' END + N'X.' + QUOTENAME(Cot) + N' COLLATE Latin1_General_CI_AI LIKE @TimL'
        FROM @c WHERE Kieu = 'chu';
        SET @sql = N'SELECT @kq = (SELECT X.Id' + @chon
            + N', DangDung = ' + CASE WHEN @coDung = 1 THEN N'X.IsActived' ELSE N'CAST(1 AS BIT)' END
            + CASE WHEN COL_LENGTH(@T, 'NguoiSua') IS NOT NULL THEN N', NguoiSua = ISNULL(X.NguoiSua, X.NguoiTao), NgaySua = ISNULL(X.NgaySua, X.NgayTao)' ELSE N'' END
            + N', SoDung = ISNULL(d.N, 0) FROM ' + @T + N' X LEFT JOIN (' + @sqlDung + N') d ON d.K = X.Id WHERE 1 = 1'
            + CASE WHEN @coXoa = 1 THEN N' AND X.IsDeleted = @DaXoa' WHEN 1 = 1 THEN N' AND @DaXoa = 0' END
            + CASE WHEN @dkTim <> N'' THEN N' AND (@Tim IS NULL OR ' + @dkTim + N')' ELSE N'' END
            + N' ORDER BY ' + CASE WHEN @coDung = 1 THEN N'X.IsActived DESC, ' ELSE N'' END
            + ISNULL(N'X.' + QUOTENAME(@CotSapXep) + N', ', N'') + ISNULL(N'X.' + QUOTENAME(@CotCha) + N', ', N'')
            + ISNULL(N'ISNULL(X.' + QUOTENAME(@CotThuTu) + N', 2147483647), ', N'') + N'X.' + QUOTENAME(@CotTen)
            + N' FOR JSON PATH, INCLUDE_NULL_VALUES)';
        DECLARE @kq NVARCHAR(MAX);
        EXEC sp_executesql @sql, N'@Tim NVARCHAR(200), @TimL NVARCHAR(220), @DaXoa BIT, @kq NVARCHAR(MAX) OUTPUT', @Tim, @TimL, @DaXoa, @kq OUTPUT;
        SELECT ISNULL(@kq, N'[]') AS Kq;
        RETURN;
    END;

    /* ---------- chon: danh sách cho ô chọn (cột kiểu «chon» của danh mục khác) ---------- */
    IF @Lenh = 'chon'
    BEGIN
        -- đợt 5: ô chọn chỉ mở cho danh mục nguồn thật sự dùng nó (BE cho qua theo quyền Xem danh mục nguồn)
        DECLARE @Nguon VARCHAR(50) = LOWER(NULLIF(LTRIM(RTRIM(JSON_VALUE(@Json, '$.Nguon'))), ''));
        IF @Nguon IS NOT NULL AND @Nguon <> @Ma AND NOT EXISTS (SELECT 1 FROM dbo.DM_CHUNG_CAUHINH g CROSS APPLY OPENJSON(g.Cot) o
                                                              WHERE g.Ma = @Nguon AND g.IsActived = 1 AND JSON_VALUE(o.value, '$.ChonTu') = @Ma)
            THROW 51000, N'Danh mục này không dùng ô chọn đó.', 1;
        -- đợt 5: nguồn chỉ-chọn được hiện tên ghép (Tài khoản: họ tên + tên đăng nhập) — biểu thức chỉ đặt bằng script cấu hình
        DECLARE @TenChon NVARCHAR(400) = QUOTENAME(@CotTen);
        IF @ChiChon = 1 SELECT TOP 1 @TenChon = ISNULL(NULLIF(JSON_VALUE(o.value, '$.TenSql'), N''), @TenChon) FROM OPENJSON(@CotCfg) o WHERE JSON_VALUE(o.value, '$.Vai') = 'ten';
        SET @sql = N'SELECT @kq = (SELECT Id, Ten = ' + @TenChon
            + N', Ngung = ' + CASE WHEN @coDung = 1 THEN N'CAST(1 - IsActived AS BIT)' ELSE N'CAST(0 AS BIT)' END + N' FROM ' + @T + N' WHERE 1 = 1'
            + CASE WHEN @coXoa = 1 THEN N' AND IsDeleted = 0' ELSE N'' END
            + N' ORDER BY ' + CASE WHEN @coDung = 1 THEN N'IsActived DESC, ' ELSE N'' END + N'2 FOR JSON PATH)';
        DECLARE @kqc NVARCHAR(MAX);
        EXEC sp_executesql @sql, N'@kq NVARCHAR(MAX) OUTPUT', @kqc OUTPUT;
        SELECT ISNULL(@kqc, N'[]') AS Kq;
        RETURN;
    END;

    /* ---------- ls: nhật ký ---------- */
    IF @Lenh = 'ls'
    BEGIN
        DECLARE @IdLs NVARCHAR(50) = NULLIF(JSON_VALUE(@Json, '$.Id'), N'');
        SELECT (SELECT TOP (300) Id, KhoaId, ThaoTac, Truoc, Sau, Nguoi, Ngay
                FROM dbo.DM_CHUNG_LS WHERE Ma = @Ma AND (@IdLs IS NULL OR KhoaId = @IdLs)
                ORDER BY Ngay DESC, Id DESC FOR JSON PATH) AS Kq;
        RETURN;
    END;

    DECLARE @dong NVARCHAR(MAX) = N'SELECT @r = (SELECT * FROM ' + @T + N' WHERE Id = TRY_CAST(@Id AS ' + @IdKieu + N') FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)';

    /* ---------- luu: thêm / sửa một dòng ---------- */
    IF @Lenh = 'luu'
    BEGIN
        DECLARE @IdV NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@Json, '$.Id'))), N''), @Moi BIT = 0, @Truoc NVARCHAR(MAX), @Sau NVARCHAR(MAX);
        DECLARE @Id NVARCHAR(50) = IIF(@IdKieu = N'UNIQUEIDENTIFIER', CAST(TRY_CAST(@IdV AS UNIQUEIDENTIFIER) AS NVARCHAR(50)), CAST(TRY_CAST(@IdV AS BIGINT) AS NVARCHAR(50)));
        IF @IdV IS NOT NULL AND @Id IS NULL THROW 51000, N'Mã dòng không hợp lệ.', 1;
        IF @ChiSua = 1 AND @Id IS NULL THROW 51000, N'Danh mục hệ thống này chỉ sửa, không thêm mới được.', 1;
        -- kiểm từng ô
        -- đợt 2: giá trị các ô nằm trong khối «Dong» (cột tên «Ma» / «Id» của bảng không đè khoá danh mục); thiếu khối thì đọc gốc như đợt 1
        DECLARE @GiaTriJ NVARCHAR(MAX) = ISNULL(JSON_QUERY(@Json, '$.Dong'), @Json);
        DECLARE @v TABLE (Cot SYSNAME, GiaTri NVARCHAR(4000));
        INSERT @v SELECT c.Cot, NULLIF(LTRIM(RTRIM(JSON_VALUE(@GiaTriJ, N'$."' + c.Cot + N'"'))), N'') FROM @c c;
        SELECT TOP 1 @msg = N'Chưa nhập «' + c.Nhan + N'».' FROM @c c JOIN @v v ON v.Cot = c.Cot WHERE c.BatBuoc = 1 AND v.GiaTri IS NULL ORDER BY c.STT;
        IF @msg IS NULL SELECT TOP 1 @msg = N'«' + c.Nhan + N'» tối đa ' + CAST(c.DoDai AS NVARCHAR(10)) + N' ký tự.' FROM @c c JOIN @v v ON v.Cot = c.Cot
            WHERE c.Kieu = 'chu' AND c.DoDai IS NOT NULL AND LEN(v.GiaTri) > c.DoDai ORDER BY c.STT;
        IF @msg IS NULL SELECT TOP 1 @msg = N'«' + c.Nhan + N'» không hợp lệ.' FROM @c c JOIN @v v ON v.Cot = c.Cot
            WHERE v.GiaTri IS NOT NULL AND ((c.Kieu = 'so' AND TRY_CAST(v.GiaTri AS DECIMAL(38,6)) IS NULL)
                OR (c.Kieu = 'nguyen' AND TRY_CAST(v.GiaTri AS INT) IS NULL) OR (c.Kieu = 'co' AND TRY_CAST(v.GiaTri AS BIT) IS NULL)
                OR (c.Kieu = 'chon' AND c.KieuSql = N'UNIQUEIDENTIFIER' AND TRY_CAST(v.GiaTri AS UNIQUEIDENTIFIER) IS NULL) OR (c.Kieu = 'chon' AND c.KieuSql = N'INT' AND TRY_CAST(v.GiaTri AS INT) IS NULL) OR (c.Kieu = 'gio' AND TRY_CAST(v.GiaTri AS TIME) IS NULL) OR (c.Kieu = 'ngay' AND TRY_CONVERT(DATE, v.GiaTri, 23) IS NULL)) ORDER BY c.STT;
        IF @msg IS NULL SELECT TOP 1 @msg = N'«' + c.Nhan + N'» phải ' + CASE WHEN c.Max IS NULL THEN N'từ ' + FORMAT(c.Min, N'0.######') + N' trở lên' WHEN c.Min IS NULL THEN N'không quá ' + FORMAT(c.Max, N'0.######')
                                ELSE N'từ ' + FORMAT(c.Min, N'0.######') + N' đến ' + FORMAT(c.Max, N'0.######') END + N'.'
            FROM @c c JOIN @v v ON v.Cot = c.Cot
            WHERE v.GiaTri IS NOT NULL AND c.Kieu IN ('so', 'nguyen') AND (TRY_CAST(v.GiaTri AS DECIMAL(38,6)) < c.Min OR TRY_CAST(v.GiaTri AS DECIMAL(38,6)) > c.Max) ORDER BY c.STT;
        IF @msg IS NOT NULL BEGIN SET @msg = REPLACE(@msg, N'%', N'%%'); THROW 51000, @msg, 1; END;
        -- đợt 8: chặn theo điều kiện (Ngày nghỉ lễ thuộc tháng lương đã chi): xét giá trị mới và giá trị đang lưu
        IF @ChanCot IS NOT NULL AND @ChanSql IS NOT NULL
        BEGIN
            DECLARE @chanN INT = 0, @chanKieu NVARCHAR(40) = (SELECT KieuSql FROM @c WHERE Cot = @ChanCot), @chanCu NVARCHAR(4000) = NULL;
            IF @Id IS NOT NULL
            BEGIN
                DECLARE @chanJ NVARCHAR(MAX); EXEC sp_executesql @dong, N'@Id NVARCHAR(50), @r NVARCHAR(MAX) OUTPUT', @Id, @chanJ OUTPUT;
                SET @chanCu = JSON_VALUE(@chanJ, N'$."' + @ChanCot + N'"');
            END;
            SET @sql = N'DECLARE @d ' + @chanKieu + N' = TRY_CAST(@g1 AS ' + @chanKieu + N'); SELECT @n = CASE WHEN @d IS NOT NULL AND (' + @ChanSql + N') THEN 1 ELSE 0 END;'
                     + N' SET @d = TRY_CAST(@g2 AS ' + @chanKieu + N'); IF @n = 0 SELECT @n = CASE WHEN @d IS NOT NULL AND (' + @ChanSql + N') THEN 1 ELSE 0 END;';
            DECLARE @chanMoi NVARCHAR(4000) = (SELECT GiaTri FROM @v WHERE Cot = @ChanCot);
            EXEC sp_executesql @sql, N'@g1 NVARCHAR(4000), @g2 NVARCHAR(4000), @n INT OUTPUT', @chanMoi, @chanCu, @chanN OUTPUT;
            IF @chanN = 1 BEGIN SET @msg = ISNULL(@ChanLoi, N'Dòng này đang bị khoá, không sửa được.'); SET @msg = REPLACE(@msg, N'%', N'%%'); THROW 51000, @msg, 1; END;
        END;
        -- đợt 7: cây tự tham chiếu (Tài khoản kế toán ← tài khoản cha): không chọn chính nó / dòng con của nó làm cha
        IF @CotCha IS NOT NULL AND @Id IS NOT NULL AND (SELECT ChonTu FROM @c WHERE Cot = @CotCha) = @Ma
           AND TRY_CAST((SELECT GiaTri FROM @v WHERE Cot = @CotCha) AS UNIQUEIDENTIFIER) IS NOT NULL
        BEGIN
            DECLARE @vong INT = 0, @chaMoi UNIQUEIDENTIFIER = TRY_CAST((SELECT GiaTri FROM @v WHERE Cot = @CotCha) AS UNIQUEIDENTIFIER);
            SET @sql = N';WITH x AS (SELECT Id FROM ' + @T + N' WHERE Id = TRY_CAST(@Id AS UNIQUEIDENTIFIER)'
                     + N' UNION ALL SELECT t.Id FROM ' + @T + N' t JOIN x ON t.' + QUOTENAME(@CotCha) + N' = x.Id)'
                     + N' SELECT @n = COUNT(*) FROM x WHERE Id = @cha OPTION (MAXRECURSION 100)';
            EXEC sp_executesql @sql, N'@Id NVARCHAR(50), @cha UNIQUEIDENTIFIER, @n INT OUTPUT', @Id, @chaMoi, @vong OUTPUT;
            IF @vong > 0 THROW 51000, N'Không chọn được chính dòng này hoặc dòng con của nó làm dòng cha.', 1;
        END;
        -- trùng mã / tên (không phân biệt hoa thường, trong các dòng chưa xoá; có cột cha thì trong cùng dòng cha)
        -- đợt 2: sửa dòng mà giữ nguyên mã / tên và dòng cha → không kiểm (dữ liệu trùng sẵn có vẫn sửa được ô khác)
        DECLARE @k SYSNAME, @gt NVARCHAR(4000), @n INT, @nhan NVARCHAR(200), @TruocKt NVARCHAR(MAX), @tt BIT, @kh BIT, @dv NVARCHAR(4000), @tcCot NVARCHAR(MAX), @dkCung NVARCHAR(MAX), @nhanCung NVARCHAR(MAX),
                @Cha UNIQUEIDENTIFIER = TRY_CAST((SELECT GiaTri FROM @v WHERE Cot = @CotCha) AS UNIQUEIDENTIFIER), @ChaDoi BIT = 1;
        DECLARE @vGoc TABLE (Cot SYSNAME, GiaTri NVARCHAR(4000)); INSERT @vGoc SELECT Cot, GiaTri FROM @v;
        IF @Id IS NOT NULL
        BEGIN
            EXEC sp_executesql @dong, N'@Id NVARCHAR(50), @r NVARCHAR(MAX) OUTPUT', @Id, @TruocKt OUTPUT;
            SET @ChaDoi = IIF(@CotCha IS NULL OR ISNULL(TRY_CAST(JSON_VALUE(@TruocKt, N'$."' + @CotCha + N'"') AS UNIQUEIDENTIFIER), '00000000-0000-0000-0000-000000000000')
                                                = ISNULL(@Cha, '00000000-0000-0000-0000-000000000000'), 0, 1);
            DELETE FROM @v WHERE (@ChaDoi = 0 OR Cot IN (SELECT Cot FROM @c WHERE TrungToanBang = 1)) AND GiaTri IS NOT NULL AND Cot IN (SELECT Cot FROM @c WHERE (Vai IN ('ma', 'ten') OR KhongTrung = 1) AND TrungCung IS NULL)
                AND GiaTri = LTRIM(RTRIM(JSON_VALUE(@TruocKt, N'$."' + Cot + N'"')));
        END;
        DECLARE cTrung CURSOR LOCAL FAST_FORWARD FOR SELECT c.Cot, v.GiaTri, c.Nhan, c.TrungToanBang, c.TrungKhoa, c.TrungCung FROM @c c JOIN @v v ON v.Cot = c.Cot WHERE (c.Vai IN ('ma', 'ten') OR c.KhongTrung = 1) AND v.GiaTri IS NOT NULL;
        OPEN cTrung; FETCH NEXT FROM cTrung INTO @k, @gt, @nhan, @tt, @kh, @tcCot;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @dv = NULL; SET @dkCung = N''; SET @nhanCung = N'';
            SELECT @dkCung = @dkCung + N' AND ' + IIF(g.GiaTri IS NULL, QUOTENAME(c.Cot) + N' IS NULL', QUOTENAME(c.Cot) + N' = TRY_CAST(N''' + REPLACE(g.GiaTri, N'''', N'''''') + N''' AS ' + c.KieuSql + N')'),
                   @nhanCung = @nhanCung + N', «' + c.Nhan + N'»'
            FROM OPENJSON(ISNULL(@tcCot, N'[]')) o JOIN @c c ON c.Cot = o.value LEFT JOIN @vGoc g ON g.Cot = c.Cot;
            SET @sql = N'SELECT @n = COUNT(*), @dv = MAX(' + QUOTENAME(@k) + N') FROM ' + @T + N' WHERE '
                     + CASE WHEN @kh = 1 THEN N'dbo.fn_DM_KhoaTen(' + QUOTENAME(@k) + N') = dbo.fn_DM_KhoaTen(@gt) AND dbo.fn_DM_KhoaTen(@gt) <> N''''' ELSE N'LTRIM(RTRIM(' + QUOTENAME(@k) + N')) = @gt' END
                     + N' AND (@Id IS NULL OR Id <> TRY_CAST(@Id AS ' + @IdKieu + N'))' + @dkCung
                     + CASE WHEN @coXoa = 1 THEN N' AND IsDeleted = 0' ELSE N'' END
                     + CASE WHEN @CotCha IS NOT NULL AND @tt = 0 THEN N' AND ISNULL(' + QUOTENAME(@CotCha) + N', ''00000000-0000-0000-0000-000000000000'') = ISNULL(@Cha, ''00000000-0000-0000-0000-000000000000'')' ELSE N'' END;
            EXEC sp_executesql @sql, N'@gt NVARCHAR(4000), @Id NVARCHAR(50), @Cha UNIQUEIDENTIFIER, @n INT OUTPUT, @dv NVARCHAR(4000) OUTPUT', @gt, @Id, @Cha, @n OUTPUT, @dv OUTPUT;
            IF @n > 0 BEGIN SET @msg = N'«' + @nhan + N'» «' + @gt + N'» đã có' + IIF(@CotCha IS NULL OR @tt = 1, N'', N' trong cùng nhóm') + IIF(@nhanCung = N'', N'', N' cùng ' + STUFF(@nhanCung, 1, 2, N''))
                                     + IIF(@kh = 1 AND @dv IS NOT NULL AND @dv <> @gt, N' (cùng tên với «' + @dv + N'»)', N'') + N'.'; CLOSE cTrung; DEALLOCATE cTrung; BEGIN SET @msg = REPLACE(@msg, N'%', N'%%'); THROW 51000, @msg, 1; END; END;
            FETCH NEXT FROM cTrung INTO @k, @gt, @nhan, @tt, @kh, @tcCot;
        END;
        CLOSE cTrung; DEALLOCATE cTrung;

        -- biểu thức giá trị từng cột (tham số @J); ô trống ở cột NOT NULL → mặc định cấu hình / 0 / ''
        DECLARE @gan NVARCHAR(MAX) = N'', @cotIns NVARCHAR(MAX) = N'', @valIns NVARCHAR(MAX) = N'';
        SELECT @gan = @gan + IIF((An = 1 AND TinhBang IS NULL) OR KhoaKhiSua = 1, N'', N', ' + QUOTENAME(Cot) + N' = ' + BT),
               @cotIns = @cotIns + N', ' + QUOTENAME(Cot), @valIns = @valIns + N', ' + BT
        FROM (SELECT STT, Cot, BT = CASE WHEN TinhBang IS NOT NULL THEN N'COALESCE(TRY_CAST((' + TinhBang + N') AS ' + KieuSql + N')' WHEN An = 1 THEN N'COALESCE(NULL' ELSE N'COALESCE(TRY_CAST(NULLIF(LTRIM(RTRIM(JSON_VALUE(@J, N''$."' + Cot + N'"''))), N'''') AS ' + KieuSql + N')' END
                    + CASE WHEN MacDinh IS NOT NULL THEN N', TRY_CAST(N''' + REPLACE(MacDinh, N'''', N'''''') + N''' AS ' + KieuSql + N')' ELSE N'' END
                    + CASE WHEN KhongNull = 1 THEN N', ' + CASE Kieu WHEN 'chu' THEN N'N''''' WHEN 'chon' THEN N'NULL' WHEN 'gio' THEN N'CAST(''00:00'' AS TIME(0))' WHEN 'ngay' THEN N'CAST(GETDATE() AS DATE)' ELSE N'0' END ELSE N'' END
                    + N', NULL)'
              , An, TinhBang, KhoaKhiSua FROM @c) x ORDER BY STT;

        BEGIN TRAN;
        IF @Id IS NOT NULL
        BEGIN
            EXEC sp_executesql @dong, N'@Id NVARCHAR(50), @r NVARCHAR(MAX) OUTPUT', @Id, @Truoc OUTPUT;
            IF @Truoc IS NULL OR (@coXoa = 1 AND JSON_VALUE(@Truoc, '$.IsDeleted') = 'true') THROW 51000, N'Dòng không còn (đã xoá hoặc không có).', 1;
            SET @sql = N'UPDATE ' + @T + N' SET ' + STUFF(@gan, 1, 2, N'')
                + CASE WHEN COL_LENGTH(@T, 'NgaySua') IS NOT NULL THEN N', NgaySua = GETDATE()' ELSE N'' END
                + CASE WHEN COL_LENGTH(@T, 'NguoiSua') IS NOT NULL THEN N', NguoiSua = @Nguoi' ELSE N'' END
                + N' WHERE Id = TRY_CAST(@Id AS ' + @IdKieu + N')';
        END
        ELSE
        BEGIN
            SET @Moi = 1;
            IF @IdKieu = N'UNIQUEIDENTIFIER' SET @Id = CAST(NEWID() AS NVARCHAR(50));
            ELSE IF @TuTang = 1 SET @Id = NULL;   -- máy chủ cấp số, lấy lại bằng SCOPE_IDENTITY
            ELSE   -- khoá số: lớn nhất + 1, tính cả số đã xoá hẳn còn trong nhật ký (phục hồi không đụng)
            BEGIN
                DECLARE @sqlMa NVARCHAR(MAX) = N'SELECT @r = CAST(ISNULL(MAX(v), 0) + 1 AS NVARCHAR(50)) FROM (SELECT v = CAST(Id AS BIGINT) FROM ' + @T + N' WITH (UPDLOCK, HOLDLOCK)'
                    + N' UNION ALL SELECT TRY_CAST(KhoaId AS BIGINT) FROM dbo.DM_CHUNG_LS WHERE Ma = @Ma) u';
                EXEC sp_executesql @sqlMa, N'@Ma VARCHAR(50), @r NVARCHAR(50) OUTPUT', @Ma, @Id OUTPUT;
            END;
            SET @sql = N'INSERT ' + @T + N' (' + IIF(@TuTang = 1, STUFF(@cotIns, 1, 2, N''), N'Id' + @cotIns)
                + CASE WHEN COL_LENGTH(@T, 'NgayTao') IS NOT NULL THEN N', NgayTao' ELSE N'' END
                + CASE WHEN COL_LENGTH(@T, 'NguoiTao') IS NOT NULL THEN N', NguoiTao' ELSE N'' END
                + CASE WHEN COL_LENGTH(@T, 'NgaySua') IS NOT NULL THEN N', NgaySua' ELSE N'' END
                + CASE WHEN COL_LENGTH(@T, 'NguoiSua') IS NOT NULL THEN N', NguoiSua' ELSE N'' END
                + CASE WHEN @coDung = 1 THEN N', IsActived' ELSE N'' END
                + CASE WHEN @coXoa = 1 THEN N', IsDeleted' ELSE N'' END
                + N') VALUES (' + IIF(@TuTang = 1, STUFF(@valIns, 1, 2, N''), N'TRY_CAST(@Id AS ' + @IdKieu + N')' + @valIns)
                + CASE WHEN COL_LENGTH(@T, 'NgayTao') IS NOT NULL THEN N', GETDATE()' ELSE N'' END
                + CASE WHEN COL_LENGTH(@T, 'NguoiTao') IS NOT NULL THEN N', @Nguoi' ELSE N'' END
                + CASE WHEN COL_LENGTH(@T, 'NgaySua') IS NOT NULL THEN N', GETDATE()' ELSE N'' END
                + CASE WHEN COL_LENGTH(@T, 'NguoiSua') IS NOT NULL THEN N', @Nguoi' ELSE N'' END
                + CASE WHEN @coDung = 1 THEN N', 1' ELSE N'' END
                + CASE WHEN @coXoa = 1 THEN N', 0' ELSE N'' END + N')'
                + CASE WHEN @TuTang = 1 THEN N'; SET @Id = CAST(SCOPE_IDENTITY() AS NVARCHAR(50));' ELSE N'' END;
        END;
        EXEC sp_executesql @sql, N'@J NVARCHAR(MAX), @Id NVARCHAR(50) OUTPUT, @Nguoi NVARCHAR(100)', @GiaTriJ, @Id OUTPUT, @Nguoi;
        EXEC sp_executesql @dong, N'@Id NVARCHAR(50), @r NVARCHAR(MAX) OUTPUT', @Id, @Sau OUTPUT;
        INSERT dbo.DM_CHUNG_LS (Ma, KhoaId, ThaoTac, Truoc, Sau, Nguoi) VALUES (@Ma, @Id, IIF(@Moi = 1, 'THEM', 'SUA'), @Truoc, @Sau, @Nguoi);
        -- đợt 6: đổi tên → cập nhật tên hiển thị lưu kèm ở bảng khác (Khách hàng → DUAN_QUANLYDUAN.ChuDauTu), cấu hình «DongBo» ở cột tên
        IF @Moi = 0 AND ISNULL(JSON_VALUE(@Truoc, N'$."' + @CotTen + N'"'), N'') <> ISNULL(JSON_VALUE(@Sau, N'$."' + @CotTen + N'"'), N'')
        BEGIN
            DECLARE @db NVARCHAR(MAX) = N'';
            SELECT @db = @db + N'UPDATE dbo.' + QUOTENAME(d.Bang) + N' SET ' + QUOTENAME(d.Cot) + N' = LEFT(@ten, ' + CAST(ISNULL(d.DoDai, 4000) AS NVARCHAR(10)) + N')'
                       + N' WHERE ' + QUOTENAME(d.Khoa) + N' = TRY_CAST(@Id AS ' + @IdKieu + N') AND ISNULL(' + QUOTENAME(d.Cot) + N', N'''') <> LEFT(@ten, ' + CAST(ISNULL(d.DoDai, 4000) AS NVARCHAR(10)) + N'); '
            FROM OPENJSON(@CotCfg) o CROSS APPLY OPENJSON(o.value, '$.DongBo') WITH (Bang SYSNAME, Cot SYSNAME, Khoa SYSNAME, DoDai INT) d
            WHERE JSON_VALUE(o.value, '$.Vai') = 'ten' AND COL_LENGTH('dbo.' + d.Bang, d.Cot) IS NOT NULL AND COL_LENGTH('dbo.' + d.Bang, d.Khoa) IS NOT NULL;
            IF @db <> N'' BEGIN DECLARE @tenMoi NVARCHAR(4000) = JSON_VALUE(@Sau, N'$."' + @CotTen + N'"'); EXEC sp_executesql @db, N'@ten NVARCHAR(4000), @Id NVARCHAR(50)', @tenMoi, @Id; END;
        END;
        COMMIT;
        SELECT (SELECT Id = @Id, Moi = @Moi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Kq;
        RETURN;
    END;

    /* ---------- xoa | phuchoi | ngung: nhiều dòng ---------- */
    IF @Lenh IN ('xoa', 'phuchoi', 'ngung')
    BEGIN
        DECLARE @ds TABLE (Id NVARCHAR(50) PRIMARY KEY);
        INSERT @ds SELECT DISTINCT k.Id FROM OPENJSON(@Json, '$.Ids') j
            CROSS APPLY (SELECT Id = IIF(@IdKieu = N'UNIQUEIDENTIFIER', CAST(TRY_CAST(j.[value] AS UNIQUEIDENTIFIER) AS NVARCHAR(50)), CAST(TRY_CAST(j.[value] AS BIGINT) AS NVARCHAR(50)))) k
            WHERE k.Id IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM @ds) THROW 51000, N'Chưa chọn dòng nào.', 1;
        IF @Lenh = 'ngung' AND @coDung = 0 THROW 51000, N'Danh mục này không có trạng thái ngừng dùng.', 1;
        IF @ChiSua = 1 AND @Lenh IN ('xoa', 'phuchoi') THROW 51000, N'Danh mục hệ thống này chỉ sửa, không xoá được.', 1;   -- đợt 8
        IF @ChanCot IS NOT NULL AND @ChanSql IS NOT NULL AND @Lenh IN ('xoa', 'phuchoi', 'ngung')
        BEGIN
            CREATE TABLE #idsChan (Id NVARCHAR(50) PRIMARY KEY); INSERT #idsChan SELECT Id FROM @ds;
            DECLARE @chanTen NVARCHAR(MAX) = NULL;
            SET @sql = N'SELECT TOP 1 @m = CAST(X.' + QUOTENAME(@CotTen) + N' AS NVARCHAR(MAX)) FROM ' + @T + N' X JOIN #idsChan s ON X.Id = TRY_CAST(s.Id AS ' + @IdKieu + N')'
                     + N' WHERE ' + REPLACE(@ChanSql, N'@d', N'X.' + QUOTENAME(@ChanCot));
            EXEC sp_executesql @sql, N'@m NVARCHAR(MAX) OUTPUT', @chanTen OUTPUT;
            IF @chanTen IS NOT NULL BEGIN SET @msg = N'«' + @chanTen + N'»: ' + ISNULL(@ChanLoi, N'dòng đang bị khoá.'); SET @msg = REPLACE(@msg, N'%', N'%%'); THROW 51000, @msg, 1; END;
        END;
        DECLARE @Dung BIT = IIF(JSON_VALUE(@Json, '$.Dung') IN ('true', '1'), 1, 0);

        IF @Lenh = 'xoa'   -- đang dùng thì không xoá
        BEGIN
            CREATE TABLE #dg (K NVARCHAR(50), N INT);
            INSERT #dg EXEC sp_executesql @sqlDung;
            CREATE TABLE #ten (Id NVARCHAR(50), Ten NVARCHAR(MAX));
            SET @sql = N'SELECT Id, ' + QUOTENAME(@CotTen) + N' FROM ' + @T;
            INSERT #ten EXEC sp_executesql @sql;
            SELECT TOP 1 @msg = N'Không xoá được «' + t.Ten + N'»: đang dùng ở ' + CAST(g.N AS NVARCHAR(10)) + N' chỗ.' + IIF(@coDung = 1, N' Hãy chọn «Ngừng dùng» để ẩn khỏi ô chọn.', N'')
            FROM @ds s JOIN #dg g ON g.K = s.Id JOIN #ten t ON t.Id = s.Id WHERE g.N > 0;
            IF @msg IS NOT NULL BEGIN SET @msg = REPLACE(@msg, N'%', N'%%'); THROW 51000, @msg, 1; END;
        END;
        DECLARE @tcTen NVARCHAR(MAX) = N'';   -- đợt 7: cột tên có «TrungCung» (tỷ giá: cùng ngày mới tính trùng)
        SELECT @tcTen = @tcTen + N' AND ((b.' + QUOTENAME(o.value) + N' IS NULL AND a.' + QUOTENAME(o.value) + N' IS NULL) OR b.' + QUOTENAME(o.value) + N' = a.' + QUOTENAME(o.value) + N')'
        FROM @c c CROSS APPLY OPENJSON(ISNULL(c.TrungCung, N'[]')) o WHERE c.Cot = @CotTen;
        IF @Lenh = 'phuchoi' AND @coXoa = 1   -- phục hồi không được trùng tên với dòng đang có
        BEGIN
            SET @sql = N'SELECT TOP 1 @m = N''«'' + a.' + QUOTENAME(@CotTen) + N' + N''» đã có dòng cùng tên — sửa tên dòng đang có trước khi phục hồi.'' FROM '
                + @T + N' a JOIN @ids s ON s.Id = a.Id JOIN ' + @T + N' b ON b.IsDeleted = 0 AND b.Id <> a.Id AND LTRIM(RTRIM(b.' + QUOTENAME(@CotTen) + N')) = LTRIM(RTRIM(a.' + QUOTENAME(@CotTen) + N'))' + @tcTen
                + CASE WHEN @CotCha IS NOT NULL THEN N' AND ISNULL(b.' + QUOTENAME(@CotCha) + N', ''00000000-0000-0000-0000-000000000000'') = ISNULL(a.' + QUOTENAME(@CotCha) + N', ''00000000-0000-0000-0000-000000000000'')' ELSE N'' END;
            -- bảng biến không truyền được vào sp_executesql → dùng bảng tạm
            CREATE TABLE #ids (Id NVARCHAR(50) PRIMARY KEY); INSERT #ids SELECT Id FROM @ds;
            SET @sql = REPLACE(@sql, N'@ids', N'#ids');
            EXEC sp_executesql @sql, N'@m NVARCHAR(1000) OUTPUT', @msg OUTPUT;
            IF @msg IS NOT NULL BEGIN SET @msg = REPLACE(@msg, N'%', N'%%'); THROW 51000, @msg, 1; END;
        END;

        BEGIN TRAN;
        DECLARE @nd INT = 0, @x NVARCHAR(50), @tr NVARCHAR(MAX), @sa NVARCHAR(MAX);
        -- bảng xoá hẳn: phục hồi = chèn lại đúng bản trước khi xoá (lấy từ nhật ký)
        DECLARE @wAll NVARCHAR(MAX) = N'', @cAll NVARCHAR(MAX) = N'';
        IF @coXoa = 0
            SELECT @wAll = @wAll + N', ' + QUOTENAME(sc.name) + N' ' + UPPER(t.name)
                     + CASE WHEN t.name IN ('nvarchar', 'nchar', 'varchar', 'char', 'varbinary', 'binary') THEN N'(' + IIF(sc.max_length = -1, N'MAX', CAST(IIF(t.name IN ('nvarchar', 'nchar'), sc.max_length / 2, sc.max_length) AS NVARCHAR(10))) + N')'
                            WHEN t.name IN ('decimal', 'numeric') THEN N'(' + CAST(sc.precision AS NVARCHAR(5)) + N',' + CAST(sc.scale AS NVARCHAR(5)) + N')'
                            WHEN t.name IN ('datetime2', 'time', 'datetimeoffset') THEN N'(' + CAST(sc.scale AS NVARCHAR(5)) + N')' ELSE N'' END
                     + N' ''$."' + sc.name + N'"''',
                   @cAll = @cAll + N', ' + QUOTENAME(sc.name)
            FROM sys.columns sc JOIN sys.types t ON t.user_type_id = sc.user_type_id
            WHERE sc.object_id = @oid AND sc.is_computed = 0 ORDER BY sc.column_id;
        DECLARE @chen NVARCHAR(MAX) = IIF(@TuTang = 1, N'SET IDENTITY_INSERT ' + @T + N' ON; ', N'')
                    + N'INSERT ' + @T + N' (' + STUFF(@cAll, 1, 2, N'') + N') SELECT ' + STUFF(@cAll, 1, 2, N'') + N' FROM OPENJSON(@tr) WITH (' + STUFF(@wAll, 1, 2, N'') + N')'
                    + IIF(@TuTang = 1, N'; SET IDENTITY_INSERT ' + @T + N' OFF;', N''),
                @trungPh NVARCHAR(MAX) = N'SELECT @n = COUNT(*) FROM ' + @T + N' WHERE LTRIM(RTRIM(' + QUOTENAME(@CotTen) + N')) = LTRIM(RTRIM(JSON_VALUE(@tr, N''$."' + @CotTen + N'"'')))'
                    + CASE WHEN @CotCha IS NOT NULL THEN N' AND ISNULL(' + QUOTENAME(@CotCha) + N', ''00000000-0000-0000-0000-000000000000'') = ISNULL(TRY_CAST(JSON_VALUE(@tr, N''$."' + @CotCha + N'"'') AS UNIQUEIDENTIFIER), ''00000000-0000-0000-0000-000000000000'')' ELSE N'' END,
                @nT INT, @rc INT;
        DECLARE @cap NVARCHAR(MAX) = CASE WHEN @coXoa = 0 AND @Lenh = 'xoa' THEN N'DELETE FROM ' + @T + N' WHERE Id = TRY_CAST(@Id AS ' + @IdKieu + N')' ELSE N'UPDATE ' + @T + N' SET '
            + CASE @Lenh WHEN 'xoa' THEN N'IsDeleted = 1' + CASE WHEN COL_LENGTH(@T, 'NgayXoa') IS NOT NULL THEN N', NgayXoa = GETDATE()' ELSE N'' END
                                                           + CASE WHEN COL_LENGTH(@T, 'NguoiXoa') IS NOT NULL THEN N', NguoiXoa = @Nguoi' ELSE N'' END
                         WHEN 'phuchoi' THEN N'IsDeleted = 0'
                         ELSE N'IsActived = @Dung' END
            + CASE WHEN @Lenh <> 'xoa' AND COL_LENGTH(@T, 'NgaySua') IS NOT NULL THEN N', NgaySua = GETDATE()' ELSE N'' END
            + CASE WHEN @Lenh <> 'xoa' AND COL_LENGTH(@T, 'NguoiSua') IS NOT NULL THEN N', NguoiSua = @Nguoi' ELSE N'' END
            + N' WHERE Id = TRY_CAST(@Id AS ' + @IdKieu + N')'
            + CASE @Lenh WHEN 'xoa' THEN N' AND IsDeleted = 0' WHEN 'phuchoi' THEN N' AND IsDeleted = 1' ELSE N' AND IsActived <> @Dung' END END;
        DECLARE cDs CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM @ds;
        OPEN cDs; FETCH NEXT FROM cDs INTO @x;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @tr = NULL; SET @sa = NULL;
            IF @coXoa = 0 AND @Lenh = 'phuchoi'
            BEGIN
                EXEC sp_executesql @dong, N'@Id NVARCHAR(50), @r NVARCHAR(MAX) OUTPUT', @x, @sa OUTPUT;
                IF @sa IS NULL   -- chưa có lại trong bảng: lấy bản trước khi xoá gần nhất
                    SELECT TOP 1 @tr = IIF(ThaoTac = 'XOA', Truoc, NULL) FROM dbo.DM_CHUNG_LS WHERE Ma = @Ma AND KhoaId = @x ORDER BY Ngay DESC, Id DESC;
                SET @sa = NULL;
                IF @tr IS NOT NULL
                BEGIN
                    EXEC sp_executesql @trungPh, N'@tr NVARCHAR(MAX), @n INT OUTPUT', @tr, @nT OUTPUT;
                    IF @nT > 0 BEGIN SET @msg = N'«' + ISNULL(JSON_VALUE(@tr, N'$."' + @CotTen + N'"'), N'') + N'» đã có dòng cùng tên — sửa tên dòng đang có trước khi phục hồi.'; BEGIN SET @msg = REPLACE(@msg, N'%', N'%%'); THROW 51000, @msg, 1; END; END;
                    EXEC sp_executesql @chen, N'@tr NVARCHAR(MAX)', @tr;
                END;
                SET @rc = IIF(@tr IS NULL, 0, 1);
            END
            ELSE
            BEGIN
                EXEC sp_executesql @dong, N'@Id NVARCHAR(50), @r NVARCHAR(MAX) OUTPUT', @x, @tr OUTPUT;
                EXEC sp_executesql @cap, N'@Id NVARCHAR(50), @Nguoi NVARCHAR(100), @Dung BIT', @x, @Nguoi, @Dung;
                SET @rc = @@ROWCOUNT;
            END;
            IF @rc > 0
            BEGIN
                SET @nd += 1;
                EXEC sp_executesql @dong, N'@Id NVARCHAR(50), @r NVARCHAR(MAX) OUTPUT', @x, @sa OUTPUT;
                INSERT dbo.DM_CHUNG_LS (Ma, KhoaId, ThaoTac, Truoc, Sau, Nguoi)
                VALUES (@Ma, @x, CASE @Lenh WHEN 'xoa' THEN 'XOA' WHEN 'phuchoi' THEN 'PHUCHOI' ELSE IIF(@Dung = 1, 'DUNG', 'NGUNG') END, @tr, @sa, @Nguoi);
            END;
            FETCH NEXT FROM cDs INTO @x;
        END;
        CLOSE cDs; DEALLOCATE cDs;
        COMMIT;
        SELECT (SELECT SoDong = @nd FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Kq;
        RETURN;
    END;

    THROW 51000, N'Lệnh không hợp lệ.', 1;
END
GO

/* ===== PHỤC HỒI đợt 8 (dữ liệu danh mục không bị script đổi; các lần sửa qua bộ máy có trong DM_CHUNG_LS)
   1) Bỏ 6 dòng cấu hình đợt 8:
DELETE dbo.DM_CHUNG_CAUHINH WHERE Ma IN ('payrollallowance','ngachluong','ngaynghile','douutienyeucau','tinhtrangyeucau','loailuanchuyen');
   2) sp_DM_Chung về bản đợt 7: chạy lại khối CREATE OR ALTER PROCEDURE trong danhmuc_chung_bomay_dot7_12-12.sql (md5 4B636EC5…).
*/
