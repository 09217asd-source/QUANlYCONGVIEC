/* =====================================================================================================================
   12/12/2026 — BỘ MÁY DANH MỤC CHUNG (chủ dự án «Đồng ý, làm bộ máy chung và đợt 1»)
   Theo cách các hệ thống lớn (SAP / Dynamics / Odoo / MISA): MỘT khuôn màn cho mọi danh mục, chạy theo CẤU HÌNH.
   · DM_CHUNG_CAUHINH — danh sách TRẮNG các bảng danh mục được phép (Ma = khoá quyền controller, vd 'loaiphep'),
     cột sửa được (JSON: Cot, Nhan, Kieu chu|so|nguyen|co|chon, Vai ma|ten|thutu, BatBuoc, MacDinh, ChonTu),
     bảng/cột đang tham chiếu (JSON: Bang, Cot) để tính «đang dùng ở N chỗ».
   · DM_CHUNG_LS — nhật ký (trước / sau) mọi lần thêm, sửa, xoá, phục hồi, ngừng / dùng lại.
   · dbo.sp_DM_Chung @Lenh dm|ds|luu|xoa|phuchoi|ngung|ls|chon — SQL động CHỈ lấy tên bảng/cột từ cấu hình (QUOTENAME),
     giá trị truyền bằng tham số. Xoá mềm; đang dùng thì KHÔNG cho xoá (gợi ý Ngừng dùng). Trùng tên / mã chặn.
   · Đợt 1: 17 danh mục đơn giản (Loại phép, Lý do, Dân tộc, Tôn giáo, Ngân hàng, Đơn vị tính, Loại hợp đồng, Loại HĐ lao động,
     Hình thức đào tạo, Hình thức khen thưởng, Danh hiệu khen thưởng, Loại hàng hoá, Hãng sản xuất, Loại công việc, Loại tài chính,
     Loại dự án, Loại hồ sơ). Không đổi bảng danh mục, không đổi màn gốc (vẫn mở được bằng đường dẫn cũ).
   Idempotent (CREATE OR ALTER, MERGE cấu hình). Không sửa dữ liệu danh mục. Phục hồi: khối cuối tệp.
   Đã chạy: DEV ✓ 12/12/2026 (thử đủ lệnh + 17 danh mục ds/chon, dòng thử đã dọn) · PROD ✓ 12/12/2026 (chủ dự án «Chạy PROD»; md5 sp_DM_Chung E872A6E3 + cấu hình 34DB91E2 khớp DEV; 17 danh mục ds đạt)
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.DM_CHUNG_CAUHINH') IS NULL
CREATE TABLE dbo.DM_CHUNG_CAUHINH
(
    Ma        VARCHAR(50)    NOT NULL PRIMARY KEY,   -- = tên controller (không hậu tố) để xét quyền
    TenGoi    NVARCHAR(200)  NOT NULL,
    Bang      SYSNAME        NOT NULL,
    Cot       NVARCHAR(MAX)  NOT NULL,
    ThamChieu NVARCHAR(MAX)  NULL,
    ThuTu     INT            NOT NULL DEFAULT 0,
    IsActived BIT            NOT NULL DEFAULT 1,
    NgaySua   DATETIME       NOT NULL DEFAULT GETDATE()
);
GO
IF OBJECT_ID('dbo.DM_CHUNG_LS') IS NULL
CREATE TABLE dbo.DM_CHUNG_LS
(
    Id      BIGINT IDENTITY(1,1) PRIMARY KEY,
    Ma      VARCHAR(50)   NOT NULL,
    KhoaId  NVARCHAR(50)  NOT NULL,
    ThaoTac VARCHAR(10)   NOT NULL,      -- THEM / SUA / XOA / PHUCHOI / NGUNG / DUNG
    Truoc   NVARCHAR(MAX) NULL,
    Sau     NVARCHAR(MAX) NULL,
    Nguoi   NVARCHAR(100) NULL,
    Ngay    DATETIME      NOT NULL DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DM_CHUNG_LS_Ma' AND object_id = OBJECT_ID('dbo.DM_CHUNG_LS'))
    CREATE INDEX IX_DM_CHUNG_LS_Ma ON dbo.DM_CHUNG_LS (Ma, KhoaId, Ngay DESC);
GO

/* ---------- Cấu hình đợt 1 ---------- */
DECLARE @cfg TABLE (Ma VARCHAR(50), TenGoi NVARCHAR(200), Bang SYSNAME, Cot NVARCHAR(MAX), ThamChieu NVARCHAR(MAX), ThuTu INT);
INSERT @cfg VALUES
('loaiphep', N'Loại phép', 'DM_LOAIPHEP',
 N'[{"Cot":"TenGoi","Nhan":"Tên loại phép","Vai":"ten","BatBuoc":true},{"Cot":"ThoiGianNghiToiDa1Nam","Nhan":"Số ngày tối đa / năm","Kieu":"nguyen","MacDinh":"0"},{"Cot":"GhiChu","Nhan":"Ghi chú"}]',
 N'[{"Bang":"NS_NGHIPHEP","Cot":"LoaiPhepId"},{"Bang":"HR_PHEP_TONDAUKY","Cot":"LoaiPhepId"}]', 10),
('lydo', N'Lý do', 'DM_LYDO',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenGoi","Nhan":"Tên lý do","Vai":"ten","BatBuoc":true},{"Cot":"LoaiTaiChinhId","Nhan":"Loại tài chính","Kieu":"chon","ChonTu":"loaitaichinh"}]',
 N'[{"Bang":"TAICHINH_QUANLYCHI","Cot":"LyDoId"},{"Bang":"TAICHINH_QUANLYTHU","Cot":"LyDoId"}]', 20),
('dantoc', N'Dân tộc', 'DM_DANTOC',
 N'[{"Cot":"TenGoi","Nhan":"Tên dân tộc","Vai":"ten","BatBuoc":true},{"Cot":"ThuTuUuTien","Nhan":"Thứ tự","Kieu":"nguyen","Vai":"thutu"},{"Cot":"MoTa","Nhan":"Mô tả"},{"Cot":"GhiChu","Nhan":"Ghi chú"}]',
 N'[{"Bang":"THONGTINNHANSU","Cot":"DanTocId"}]', 30),
('tongiao', N'Tôn giáo', 'DM_TONGIAO',
 N'[{"Cot":"TenGoi","Nhan":"Tên tôn giáo","Vai":"ten","BatBuoc":true},{"Cot":"ThuTuUuTien","Nhan":"Thứ tự","Kieu":"nguyen","Vai":"thutu"},{"Cot":"MoTa","Nhan":"Mô tả"},{"Cot":"GhiChu","Nhan":"Ghi chú"}]',
 N'[{"Bang":"THONGTINNHANSU","Cot":"TonGiaoId"}]', 40),
('nganhang', N'Ngân hàng', 'DM_NGANHANG',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma"},{"Cot":"TenGoi","Nhan":"Tên ngân hàng","Vai":"ten","BatBuoc":true},{"Cot":"TenVietTat","Nhan":"Tên viết tắt"}]',
 N'[{"Bang":"DM_CHUDAUTU","Cot":"NganHangId"},{"Bang":"DM_TAIKHOANCHUYEN","Cot":"NganHangId"},{"Bang":"TAICHINH_QUANLYCHI_CHITIET","Cot":"NganHangId"},{"Bang":"TAICHINH_QUANLYTHU_CHITIET","Cot":"NganHangId"}]', 50),
('donvitinh', N'Đơn vị tính', 'DM_DONVITINH',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenGoi","Nhan":"Tên đơn vị tính","Vai":"ten","BatBuoc":true},{"Cot":"MoTa","Nhan":"Mô tả"}]',
 N'[{"Bang":"THONGTINTAISAN","Cot":"DonViTinhId"}]', 60),
('loaihopdong', N'Loại hợp đồng', 'DM_LOAIHOPDONG',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma"},{"Cot":"TenGoi","Nhan":"Tên loại hợp đồng","Vai":"ten","BatBuoc":true},{"Cot":"ThuTuUuTien","Nhan":"Thứ tự","Kieu":"nguyen","Vai":"thutu"},{"Cot":"MoTa","Nhan":"Mô tả"},{"Cot":"GhiChu","Nhan":"Ghi chú"}]',
 N'[{"Bang":"DUAN_QUANLYDUAN","Cot":"LoaiHopDongId"},{"Bang":"DUAN_QUANLYDUAN_HOPDONG","Cot":"LoaiHopDongId"},{"Bang":"TAICHINH_QUANLYTHU","Cot":"LoaiHopDongId"},{"Bang":"NHANSU_QUANLYHOPDONG","Cot":"LoaiHopDongId"}]', 70),
('loaihopdonglaodong', N'Loại hợp đồng lao động', 'DM_LOAIHOPDONGLAODONG',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenGoi","Nhan":"Tên loại hợp đồng","Vai":"ten","BatBuoc":true},{"Cot":"GhiChu","Nhan":"Ghi chú"}]',
 N'[{"Bang":"NHANSU_QUANLYHOPDONG","Cot":"LoaiHopDongId"}]', 80),
('hinhthucdaotao', N'Hình thức đào tạo', 'DM_HINHTHUCDAOTAO',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenGoi","Nhan":"Tên hình thức","Vai":"ten","BatBuoc":true},{"Cot":"GhiChu","Nhan":"Ghi chú"}]',
 NULL, 90),
('hinhthuckhenthuong', N'Hình thức khen thưởng', 'DM_HINHTHUCKHENTHUONG',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenGoi","Nhan":"Tên hình thức","Vai":"ten","BatBuoc":true},{"Cot":"MoTa","Nhan":"Mô tả"}]',
 NULL, 100),
('danhhieukhenthuong', N'Danh hiệu khen thưởng', 'DM_DANHHIEUKHENTHUONG',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenGoi","Nhan":"Tên danh hiệu","Vai":"ten","BatBuoc":true},{"Cot":"MoTa","Nhan":"Mô tả"}]',
 NULL, 110),
('loaihanghoa', N'Loại hàng hoá', 'DM_LOAIHANGHOA',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenGoi","Nhan":"Tên loại hàng hoá","Vai":"ten","BatBuoc":true},{"Cot":"GhiChu","Nhan":"Ghi chú"}]',
 N'[{"Bang":"DM_HANGHOA","Cot":"LoaiHangHoaId"}]', 120),
('hangsanxuat', N'Hãng sản xuất', 'DM_HANGSANXUAT',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenGoi","Nhan":"Tên hãng","Vai":"ten","BatBuoc":true},{"Cot":"GhiChu","Nhan":"Ghi chú"}]',
 N'[{"Bang":"DM_HANGHOA","Cot":"HangSanXuatId"}]', 130),
('loaicongviec', N'Loại công việc', 'DM_LOAICONGVIEC',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma"},{"Cot":"TenGoi","Nhan":"Tên loại công việc","Vai":"ten","BatBuoc":true},{"Cot":"ThuTuUuTien","Nhan":"Thứ tự","Kieu":"nguyen","Vai":"thutu"},{"Cot":"MoTa","Nhan":"Mô tả"},{"Cot":"GhiChu","Nhan":"Ghi chú"}]',
 N'[{"Bang":"DUAN_QUANLYCONGVIEC_LOAICONGVIEC","Cot":"LoaiCongViecId"},{"Bang":"TAIKHOAN_LOAICONGVIEC","Cot":"LoaiCongViecId"}]', 140),
('loaitaichinh', N'Loại tài chính', 'DM_LOAITAICHINH',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenGoi","Nhan":"Tên loại tài chính","Vai":"ten","BatBuoc":true}]',
 N'[{"Bang":"DM_LYDO","Cot":"LoaiTaiChinhId"}]', 150),
('loaiduan', N'Loại dự án', 'DM_LOAIDUAN',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma"},{"Cot":"TenGoi","Nhan":"Tên loại dự án","Vai":"ten","BatBuoc":true},{"Cot":"IsThuyetTrinh","Nhan":"Có thuyết trình","Kieu":"co"}]',
 N'[{"Bang":"DUAN_QUANLYDUAN","Cot":"LoaiDuAnId"},{"Bang":"DUAN_QUANLYDUAN_LOAIDUAN","Cot":"LoaiDuAnId"},{"Bang":"DUAN_KHOAN_TYLE","Cot":"LoaiDuAnId"},{"Bang":"KH_COHOI","Cot":"LoaiDuAnId"}]', 160),
('loaihoso', N'Loại hồ sơ', 'DM_LOAIHOSO',
 N'[{"Cot":"MaLoaiHoSo","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenGoi","Nhan":"Tên loại hồ sơ","Vai":"ten","BatBuoc":true}]',
 N'[{"Bang":"DUAN_HOSODUAN","Cot":"LoaiHoSoId"},{"Bang":"NGHIEPVU_HOSOMAU","Cot":"LoaiHoSoId"}]', 170);

-- chỉ nhận bảng có thật + đủ cột cấu hình (sai thì dừng, không ghi)
DECLARE @loi NVARCHAR(400) = (
    SELECT TOP 1 c.Ma + N': cột ' + j.Cot FROM @cfg c CROSS APPLY OPENJSON(c.Cot) WITH (Cot SYSNAME) j
    WHERE COL_LENGTH('dbo.' + c.Bang, j.Cot) IS NULL);
IF @loi IS NOT NULL THROW 51000, @loi, 1;

MERGE dbo.DM_CHUNG_CAUHINH AS d USING @cfg AS s ON d.Ma = s.Ma
WHEN MATCHED THEN UPDATE SET TenGoi = s.TenGoi, Bang = s.Bang, Cot = s.Cot, ThamChieu = s.ThamChieu, ThuTu = s.ThuTu, NgaySua = GETDATE()
WHEN NOT MATCHED THEN INSERT (Ma, TenGoi, Bang, Cot, ThamChieu, ThuTu) VALUES (s.Ma, s.TenGoi, s.Bang, s.Cot, s.ThamChieu, s.ThuTu);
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
        FROM dbo.DM_CHUNG_CAUHINH WHERE IsActived = 1 AND OBJECT_ID('dbo.' + Bang, 'U') IS NOT NULL;
        IF @sql <> N'' INSERT #dem EXEC sp_executesql @sql;
        SELECT (SELECT c.Ma, c.TenGoi, Cot = JSON_QUERY(c.Cot), SoDong = ISNULL(d.SoDong, 0),
                       CoNgung = CAST(CASE WHEN COL_LENGTH('dbo.' + c.Bang, 'IsActived') IS NULL THEN 0 ELSE 1 END AS BIT)
                FROM dbo.DM_CHUNG_CAUHINH c LEFT JOIN #dem d ON d.Ma = c.Ma
                WHERE c.IsActived = 1 ORDER BY c.ThuTu, c.TenGoi
                FOR JSON PATH) AS Kq;
        RETURN;
    END;

    /* ---------- nạp cấu hình danh mục ---------- */
    DECLARE @Ma VARCHAR(50) = LOWER(LTRIM(RTRIM(JSON_VALUE(@Json, '$.Ma')))), @Bang SYSNAME, @CotCfg NVARCHAR(MAX), @TC NVARCHAR(MAX);
    SELECT @Bang = Bang, @CotCfg = Cot, @TC = ISNULL(ThamChieu, N'[]') FROM dbo.DM_CHUNG_CAUHINH WHERE Ma = @Ma AND IsActived = 1;
    IF @Bang IS NULL OR OBJECT_ID('dbo.' + @Bang, 'U') IS NULL THROW 51000, N'Danh mục không hợp lệ.', 1;
    DECLARE @T NVARCHAR(300) = N'dbo.' + QUOTENAME(@Bang), @oid INT = OBJECT_ID('dbo.' + @Bang, 'U');
    DECLARE @coXoa BIT = IIF(COL_LENGTH('dbo.' + @Bang, 'IsDeleted') IS NULL, 0, 1),
            @coDung BIT = IIF(COL_LENGTH('dbo.' + @Bang, 'IsActived') IS NULL, 0, 1);

    DECLARE @c TABLE (STT INT, Cot SYSNAME, Nhan NVARCHAR(200), Kieu VARCHAR(10), Vai VARCHAR(10), BatBuoc BIT, MacDinh NVARCHAR(200), ChonTu VARCHAR(50),
                      DoDai INT, KhongNull BIT, KieuSql NVARCHAR(40));
    INSERT @c
    SELECT CAST(o.[key] AS INT), j.Cot, ISNULL(j.Nhan, j.Cot), ISNULL(j.Kieu, 'chu'), j.Vai, ISNULL(j.BatBuoc, 0), j.MacDinh, j.ChonTu,
           CASE WHEN sc.max_length = -1 THEN NULL WHEN t.name IN ('nvarchar', 'nchar') THEN sc.max_length / 2 ELSE sc.max_length END,
           CAST(1 - sc.is_nullable AS BIT),
           CASE ISNULL(j.Kieu, 'chu') WHEN 'so' THEN N'DECIMAL(38,6)' WHEN 'nguyen' THEN N'INT' WHEN 'co' THEN N'BIT' WHEN 'chon' THEN N'UNIQUEIDENTIFIER' ELSE N'NVARCHAR(MAX)' END
    FROM OPENJSON(@CotCfg) o
    CROSS APPLY OPENJSON(o.value) WITH (Cot SYSNAME, Nhan NVARCHAR(200), Kieu VARCHAR(10), Vai VARCHAR(10), BatBuoc BIT, MacDinh NVARCHAR(200), ChonTu VARCHAR(50)) j
    JOIN sys.columns sc ON sc.object_id = @oid AND sc.name = j.Cot
    JOIN sys.types t ON t.user_type_id = sc.user_type_id;
    IF (SELECT COUNT(*) FROM OPENJSON(@CotCfg)) <> (SELECT COUNT(*) FROM @c) THROW 51000, N'Cấu hình danh mục không khớp bảng.', 1;
    DECLARE @CotTen SYSNAME = (SELECT TOP 1 Cot FROM @c WHERE Vai = 'ten'),
            @CotMa SYSNAME = (SELECT TOP 1 Cot FROM @c WHERE Vai = 'ma'),
            @CotThuTu SYSNAME = (SELECT TOP 1 Cot FROM @c WHERE Vai = 'thutu');

    -- câu đếm «đang dùng»: chỉ cột GUID có thật ở bảng tham chiếu
    DECLARE @sqlDung NVARCHAR(MAX) = N'';
    SELECT @sqlDung = @sqlDung + CASE WHEN @sqlDung = N'' THEN N'' ELSE N' UNION ALL ' END
         + N'SELECT K = ' + QUOTENAME(j.Cot) + N' FROM dbo.' + QUOTENAME(j.Bang) + N' WHERE ' + QUOTENAME(j.Cot) + N' IS NOT NULL'
         + CASE WHEN COL_LENGTH('dbo.' + j.Bang, 'IsDeleted') IS NOT NULL THEN N' AND IsDeleted = 0' ELSE N'' END
    FROM OPENJSON(@TC) WITH (Bang SYSNAME, Cot SYSNAME) j
    JOIN sys.columns sc ON sc.object_id = OBJECT_ID('dbo.' + j.Bang, 'U') AND sc.name = j.Cot AND sc.system_type_id = 36;
    SET @sqlDung = CASE WHEN @sqlDung = N'' THEN N'SELECT K = CAST(NULL AS UNIQUEIDENTIFIER), N = 0 WHERE 1 = 0'
                     ELSE N'SELECT K, N = COUNT(*) FROM (' + @sqlDung + N') u GROUP BY K' END;

    /* ---------- ds: danh sách dòng ---------- */
    IF @Lenh = 'ds'
    BEGIN
        DECLARE @Tim NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@Json, '$.Tim'))), N''),
                @DaXoa BIT = IIF(JSON_VALUE(@Json, '$.DaXoa') IN ('true', '1'), 1, 0);
        DECLARE @TimL NVARCHAR(220) = N'%' + REPLACE(REPLACE(REPLACE(@Tim, N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]') + N'%';
        DECLARE @chon NVARCHAR(MAX) = N'', @dkTim NVARCHAR(MAX) = N'';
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
        SET @sql = N'SELECT @kq = (SELECT Id, Ten = ' + QUOTENAME(@CotTen) + N' FROM ' + @T + N' WHERE 1 = 1'
            + CASE WHEN @coXoa = 1 THEN N' AND IsDeleted = 0' ELSE N'' END + CASE WHEN @coDung = 1 THEN N' AND IsActived = 1' ELSE N'' END
            + N' ORDER BY ' + QUOTENAME(@CotTen) + N' FOR JSON PATH)';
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

    DECLARE @dong NVARCHAR(MAX) = N'SELECT @r = (SELECT * FROM ' + @T + N' WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)';

    /* ---------- luu: thêm / sửa một dòng ---------- */
    IF @Lenh = 'luu'
    BEGIN
        DECLARE @Id UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@Json, '$.Id'), N'') AS UNIQUEIDENTIFIER), @Moi BIT = 0, @Truoc NVARCHAR(MAX), @Sau NVARCHAR(MAX);
        IF NULLIF(JSON_VALUE(@Json, '$.Id'), N'') IS NOT NULL AND @Id IS NULL THROW 51000, N'Mã dòng không hợp lệ.', 1;
        -- kiểm từng ô
        DECLARE @v TABLE (Cot SYSNAME, GiaTri NVARCHAR(4000));
        INSERT @v SELECT c.Cot, NULLIF(LTRIM(RTRIM(JSON_VALUE(@Json, N'$."' + c.Cot + N'"'))), N'') FROM @c c;
        SELECT TOP 1 @msg = N'Chưa nhập «' + c.Nhan + N'».' FROM @c c JOIN @v v ON v.Cot = c.Cot WHERE c.BatBuoc = 1 AND v.GiaTri IS NULL ORDER BY c.STT;
        IF @msg IS NULL SELECT TOP 1 @msg = N'«' + c.Nhan + N'» tối đa ' + CAST(c.DoDai AS NVARCHAR(10)) + N' ký tự.' FROM @c c JOIN @v v ON v.Cot = c.Cot
            WHERE c.Kieu = 'chu' AND c.DoDai IS NOT NULL AND LEN(v.GiaTri) > c.DoDai ORDER BY c.STT;
        IF @msg IS NULL SELECT TOP 1 @msg = N'«' + c.Nhan + N'» không hợp lệ.' FROM @c c JOIN @v v ON v.Cot = c.Cot
            WHERE v.GiaTri IS NOT NULL AND ((c.Kieu = 'so' AND TRY_CAST(v.GiaTri AS DECIMAL(38,6)) IS NULL)
                OR (c.Kieu = 'nguyen' AND TRY_CAST(v.GiaTri AS INT) IS NULL) OR (c.Kieu = 'co' AND TRY_CAST(v.GiaTri AS BIT) IS NULL)
                OR (c.Kieu = 'chon' AND TRY_CAST(v.GiaTri AS UNIQUEIDENTIFIER) IS NULL)) ORDER BY c.STT;
        IF @msg IS NOT NULL THROW 51000, @msg, 1;
        -- trùng mã / tên (không phân biệt hoa thường, trong các dòng chưa xoá)
        DECLARE @k SYSNAME, @gt NVARCHAR(4000), @n INT, @nhan NVARCHAR(200);
        DECLARE cTrung CURSOR LOCAL FAST_FORWARD FOR SELECT c.Cot, v.GiaTri, c.Nhan FROM @c c JOIN @v v ON v.Cot = c.Cot WHERE c.Vai IN ('ma', 'ten') AND v.GiaTri IS NOT NULL;
        OPEN cTrung; FETCH NEXT FROM cTrung INTO @k, @gt, @nhan;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @sql = N'SELECT @n = COUNT(*) FROM ' + @T + N' WHERE LTRIM(RTRIM(' + QUOTENAME(@k) + N')) = @gt AND Id <> ISNULL(@Id, ''00000000-0000-0000-0000-000000000000'')'
                     + CASE WHEN @coXoa = 1 THEN N' AND IsDeleted = 0' ELSE N'' END;
            EXEC sp_executesql @sql, N'@gt NVARCHAR(4000), @Id UNIQUEIDENTIFIER, @n INT OUTPUT', @gt, @Id, @n OUTPUT;
            IF @n > 0 BEGIN SET @msg = N'«' + @nhan + N'» «' + @gt + N'» đã có.'; CLOSE cTrung; DEALLOCATE cTrung; THROW 51000, @msg, 1; END;
            FETCH NEXT FROM cTrung INTO @k, @gt, @nhan;
        END;
        CLOSE cTrung; DEALLOCATE cTrung;

        -- biểu thức giá trị từng cột (tham số @J); ô trống ở cột NOT NULL → mặc định cấu hình / 0 / ''
        DECLARE @gan NVARCHAR(MAX) = N'', @cotIns NVARCHAR(MAX) = N'', @valIns NVARCHAR(MAX) = N'';
        SELECT @gan = @gan + N', ' + QUOTENAME(Cot) + N' = ' + BT,
               @cotIns = @cotIns + N', ' + QUOTENAME(Cot), @valIns = @valIns + N', ' + BT
        FROM (SELECT STT, Cot, BT = N'COALESCE(TRY_CAST(NULLIF(LTRIM(RTRIM(JSON_VALUE(@J, N''$."' + Cot + N'"''))), N'''') AS ' + KieuSql + N')'
                    + CASE WHEN MacDinh IS NOT NULL THEN N', TRY_CAST(N''' + REPLACE(MacDinh, N'''', N'''''') + N''' AS ' + KieuSql + N')' ELSE N'' END
                    + CASE WHEN KhongNull = 1 THEN N', ' + CASE Kieu WHEN 'chu' THEN N'N''''' WHEN 'chon' THEN N'NULL' ELSE N'0' END ELSE N'' END
                    + N', NULL)'
              FROM @c) x ORDER BY STT;

        BEGIN TRAN;
        IF @Id IS NOT NULL
        BEGIN
            EXEC sp_executesql @dong, N'@Id UNIQUEIDENTIFIER, @r NVARCHAR(MAX) OUTPUT', @Id, @Truoc OUTPUT;
            IF @Truoc IS NULL OR (@coXoa = 1 AND JSON_VALUE(@Truoc, '$.IsDeleted') = 'true') THROW 51000, N'Dòng không còn (đã xoá hoặc không có).', 1;
            SET @sql = N'UPDATE ' + @T + N' SET ' + STUFF(@gan, 1, 2, N'')
                + CASE WHEN COL_LENGTH(@T, 'NgaySua') IS NOT NULL THEN N', NgaySua = GETDATE()' ELSE N'' END
                + CASE WHEN COL_LENGTH(@T, 'NguoiSua') IS NOT NULL THEN N', NguoiSua = @Nguoi' ELSE N'' END
                + N' WHERE Id = @Id';
        END
        ELSE
        BEGIN
            SELECT @Id = NEWID(), @Moi = 1;
            SET @sql = N'INSERT ' + @T + N' (Id' + @cotIns
                + CASE WHEN COL_LENGTH(@T, 'NgayTao') IS NOT NULL THEN N', NgayTao' ELSE N'' END
                + CASE WHEN COL_LENGTH(@T, 'NguoiTao') IS NOT NULL THEN N', NguoiTao' ELSE N'' END
                + CASE WHEN COL_LENGTH(@T, 'NgaySua') IS NOT NULL THEN N', NgaySua' ELSE N'' END
                + CASE WHEN COL_LENGTH(@T, 'NguoiSua') IS NOT NULL THEN N', NguoiSua' ELSE N'' END
                + CASE WHEN @coDung = 1 THEN N', IsActived' ELSE N'' END
                + CASE WHEN @coXoa = 1 THEN N', IsDeleted' ELSE N'' END
                + N') VALUES (@Id' + @valIns
                + CASE WHEN COL_LENGTH(@T, 'NgayTao') IS NOT NULL THEN N', GETDATE()' ELSE N'' END
                + CASE WHEN COL_LENGTH(@T, 'NguoiTao') IS NOT NULL THEN N', @Nguoi' ELSE N'' END
                + CASE WHEN COL_LENGTH(@T, 'NgaySua') IS NOT NULL THEN N', GETDATE()' ELSE N'' END
                + CASE WHEN COL_LENGTH(@T, 'NguoiSua') IS NOT NULL THEN N', @Nguoi' ELSE N'' END
                + CASE WHEN @coDung = 1 THEN N', 1' ELSE N'' END
                + CASE WHEN @coXoa = 1 THEN N', 0' ELSE N'' END + N')';
        END;
        EXEC sp_executesql @sql, N'@J NVARCHAR(MAX), @Id UNIQUEIDENTIFIER, @Nguoi NVARCHAR(100)', @Json, @Id, @Nguoi;
        EXEC sp_executesql @dong, N'@Id UNIQUEIDENTIFIER, @r NVARCHAR(MAX) OUTPUT', @Id, @Sau OUTPUT;
        INSERT dbo.DM_CHUNG_LS (Ma, KhoaId, ThaoTac, Truoc, Sau, Nguoi) VALUES (@Ma, CAST(@Id AS NVARCHAR(50)), IIF(@Moi = 1, 'THEM', 'SUA'), @Truoc, @Sau, @Nguoi);
        COMMIT;
        SELECT (SELECT Id = @Id, Moi = @Moi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Kq;
        RETURN;
    END;

    /* ---------- xoa | phuchoi | ngung: nhiều dòng ---------- */
    IF @Lenh IN ('xoa', 'phuchoi', 'ngung')
    BEGIN
        DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ds SELECT DISTINCT TRY_CAST([value] AS UNIQUEIDENTIFIER) FROM OPENJSON(@Json, '$.Ids') WHERE TRY_CAST([value] AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM @ds) THROW 51000, N'Chưa chọn dòng nào.', 1;
        IF @Lenh IN ('xoa', 'phuchoi') AND @coXoa = 0 THROW 51000, N'Danh mục này không hỗ trợ xoá.', 1;
        IF @Lenh = 'ngung' AND @coDung = 0 THROW 51000, N'Danh mục này không có trạng thái ngừng dùng.', 1;
        DECLARE @Dung BIT = IIF(JSON_VALUE(@Json, '$.Dung') IN ('true', '1'), 1, 0);

        IF @Lenh = 'xoa'   -- đang dùng thì không xoá
        BEGIN
            CREATE TABLE #dg (K UNIQUEIDENTIFIER, N INT);
            INSERT #dg EXEC sp_executesql @sqlDung;
            CREATE TABLE #ten (Id UNIQUEIDENTIFIER, Ten NVARCHAR(MAX));
            SET @sql = N'SELECT Id, ' + QUOTENAME(@CotTen) + N' FROM ' + @T;
            INSERT #ten EXEC sp_executesql @sql;
            SELECT TOP 1 @msg = N'Không xoá được «' + t.Ten + N'»: đang dùng ở ' + CAST(g.N AS NVARCHAR(10)) + N' chỗ. Hãy chọn «Ngừng dùng» để ẩn khỏi ô chọn.'
            FROM @ds s JOIN #dg g ON g.K = s.Id JOIN #ten t ON t.Id = s.Id WHERE g.N > 0;
            IF @msg IS NOT NULL THROW 51000, @msg, 1;
        END;
        IF @Lenh = 'phuchoi'   -- phục hồi không được trùng tên với dòng đang có
        BEGIN
            SET @sql = N'SELECT TOP 1 @m = N''«'' + a.' + QUOTENAME(@CotTen) + N' + N''» đã có dòng cùng tên — sửa tên dòng đang có trước khi phục hồi.'' FROM '
                + @T + N' a JOIN @ids s ON s.Id = a.Id JOIN ' + @T + N' b ON b.IsDeleted = 0 AND b.Id <> a.Id AND LTRIM(RTRIM(b.' + QUOTENAME(@CotTen) + N')) = LTRIM(RTRIM(a.' + QUOTENAME(@CotTen) + N'))';
            -- bảng biến không truyền được vào sp_executesql → dùng bảng tạm
            CREATE TABLE #ids (Id UNIQUEIDENTIFIER PRIMARY KEY); INSERT #ids SELECT Id FROM @ds;
            SET @sql = REPLACE(@sql, N'@ids', N'#ids');
            EXEC sp_executesql @sql, N'@m NVARCHAR(1000) OUTPUT', @msg OUTPUT;
            IF @msg IS NOT NULL THROW 51000, @msg, 1;
        END;

        BEGIN TRAN;
        DECLARE @nd INT = 0, @x UNIQUEIDENTIFIER, @tr NVARCHAR(MAX), @sa NVARCHAR(MAX);
        DECLARE @cap NVARCHAR(MAX) = N'UPDATE ' + @T + N' SET '
            + CASE @Lenh WHEN 'xoa' THEN N'IsDeleted = 1' + CASE WHEN COL_LENGTH(@T, 'NgayXoa') IS NOT NULL THEN N', NgayXoa = GETDATE()' ELSE N'' END
                                                           + CASE WHEN COL_LENGTH(@T, 'NguoiXoa') IS NOT NULL THEN N', NguoiXoa = @Nguoi' ELSE N'' END
                         WHEN 'phuchoi' THEN N'IsDeleted = 0'
                         ELSE N'IsActived = @Dung' END
            + CASE WHEN @Lenh <> 'xoa' AND COL_LENGTH(@T, 'NgaySua') IS NOT NULL THEN N', NgaySua = GETDATE()' ELSE N'' END
            + CASE WHEN @Lenh <> 'xoa' AND COL_LENGTH(@T, 'NguoiSua') IS NOT NULL THEN N', NguoiSua = @Nguoi' ELSE N'' END
            + N' WHERE Id = @Id'
            + CASE @Lenh WHEN 'xoa' THEN N' AND IsDeleted = 0' WHEN 'phuchoi' THEN N' AND IsDeleted = 1' ELSE N' AND IsActived <> @Dung' END;
        DECLARE cDs CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM @ds;
        OPEN cDs; FETCH NEXT FROM cDs INTO @x;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @tr = NULL; SET @sa = NULL;
            EXEC sp_executesql @dong, N'@Id UNIQUEIDENTIFIER, @r NVARCHAR(MAX) OUTPUT', @x, @tr OUTPUT;
            EXEC sp_executesql @cap, N'@Id UNIQUEIDENTIFIER, @Nguoi NVARCHAR(100), @Dung BIT', @x, @Nguoi, @Dung;
            IF @@ROWCOUNT > 0
            BEGIN
                SET @nd += 1;
                EXEC sp_executesql @dong, N'@Id UNIQUEIDENTIFIER, @r NVARCHAR(MAX) OUTPUT', @x, @sa OUTPUT;
                INSERT dbo.DM_CHUNG_LS (Ma, KhoaId, ThaoTac, Truoc, Sau, Nguoi)
                VALUES (@Ma, CAST(@x AS NVARCHAR(50)), CASE @Lenh WHEN 'xoa' THEN 'XOA' WHEN 'phuchoi' THEN 'PHUCHOI' ELSE IIF(@Dung = 1, 'DUNG', 'NGUNG') END, @tr, @sa, @Nguoi);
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

/* ===== PHỤC HỒI (gỡ bộ máy; dữ liệu danh mục không bị đổi bởi script này, các lần sửa qua bộ máy có trong DM_CHUNG_LS) =====
DROP PROCEDURE IF EXISTS dbo.sp_DM_Chung;
DROP TABLE IF EXISTS dbo.DM_CHUNG_CAUHINH;   -- giữ DM_CHUNG_LS (nhật ký)
*/
