/* =====================================================================================================================
   12/12/2026 — BỘ MÁY DANH MỤC CHUNG · ĐỢT 2 (chủ dự án «Làm đợt 2 danh mục chung»)
   Nối tiếp danhmuc_chung_bomay_dot1_12-12.sql (bảng DM_CHUNG_CAUHINH / DM_CHUNG_LS + sp_DM_Chung).
   · Bộ máy (sp_DM_Chung bản 2 — giữ nguyên hành vi đợt 1):
     - kiểu ô «gio» (TIME, giờ:phút) cho Ca làm việc;
     - vai «cha» (ô chọn dòng cha: Phòng ban ← Đơn vị, Chức danh ← Nhóm chức danh, Loại tài sản ← Chủng loại):
       trùng mã / tên chỉ xét trong cùng dòng cha (hai đơn vị cùng có «Phòng Kế toán» là hợp lệ), danh sách xếp theo dòng cha;
     - sửa dòng mà giữ nguyên mã / tên → không kiểm trùng (dữ liệu trùng sẵn có, vd PROD 2 dòng «Laptop», vẫn sửa được ô khác);
     - lệnh chon trả cả dòng đã «ngừng dùng» (cờ Ngung) để hiện đúng tên dòng cũ; ô chọn chỉ cho chọn dòng đang dùng;
     - cột ChiChon: danh mục chỉ làm nguồn ô chọn, không sửa ở bộ máy (Đơn vị — đa đơn vị / bản quyền, giữ màn riêng).
   · Đợt 2 = 11 danh mục: Phòng ban, Chức vụ, Chức danh, Nhóm chức danh, Loại tài khoản, Ca làm việc, Giai đoạn dự án,
     Loại chi phí, Phân loại thu chi, Chủng loại tài sản, Loại tài sản (+ Đơn vị chỉ làm nguồn ô chọn).
     Chưa đưa: Quốc tịch, Mối quan hệ (khoá Id kiểu số), Trạng thái tài sản (đã có màn riêng 11/12), Đơn vị (màn riêng),
     danh mục nhiều bảng con (Khách hàng, Danh mục công việc, Hàng hoá, Nhà cung cấp, Kế hoạch mẫu, Hồ sơ mẫu…).
     Chức vụ: KHÔNG đưa cột thang bảng lương (ThangBangLuongVTVLId) — sửa ở màn riêng / Vị trí việc làm; bộ máy chỉ sửa cột cấu hình,
     cột khác của dòng giữ nguyên.
   Không đổi bảng / dữ liệu danh mục (chỉ thêm cột ChiChon vào bảng cấu hình của bộ máy). Idempotent. Phục hồi: khối cuối tệp.
   Đã chạy: DEV ✓ 12/12/2026 (thử 11 danh mục ds; thêm / trùng trong cùng đơn vị / khác đơn vị / sửa giữ tên / giờ sai / xoá / phục hồi / ngừng / chon; Lý do cột «Ma»; dòng thử đã dọn) · PROD ✓ 12/12/2026 (chủ dự án «Chạy PROD»; sao lưu _bk_DM_CHUNG_CAUHINH_dot2_20261212 17 dòng; md5 sp_DM_Chung B1FF93C9 + cấu hình 7538B2D5 khớp DEV; 28 danh mục ds đạt, chưa ghi dữ liệu nào)
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
IF COL_LENGTH('dbo.DM_CHUNG_CAUHINH', 'ChiChon') IS NULL
    ALTER TABLE dbo.DM_CHUNG_CAUHINH ADD ChiChon BIT NOT NULL CONSTRAINT DF_DM_CHUNG_CAUHINH_ChiChon DEFAULT 0;
GO

/* ---------- Cấu hình đợt 2 ---------- */
DECLARE @cfg TABLE (Ma VARCHAR(50), TenGoi NVARCHAR(200), Bang SYSNAME, Cot NVARCHAR(MAX), ThamChieu NVARCHAR(MAX), ThuTu INT, ChiChon BIT);
INSERT @cfg VALUES
('donvi', N'Đơn vị', 'DM_DONVI',
 N'[{"Cot":"TenGoi","Nhan":"Tên đơn vị","Vai":"ten","BatBuoc":true}]', NULL, 200, 1),
('phongban', N'Phòng ban', 'DM_PHONGBAN',
 N'[{"Cot":"DonViId","Nhan":"Thuộc đơn vị","Kieu":"chon","ChonTu":"donvi","Vai":"cha","BatBuoc":true},{"Cot":"Ma","Nhan":"Mã","Vai":"ma"},{"Cot":"TenGoi","Nhan":"Tên phòng ban","Vai":"ten","BatBuoc":true},{"Cot":"SoLuongDinhBien","Nhan":"Định biên (người)","Kieu":"nguyen"}]',
 N'[{"Bang":"THONGTINNHANSU","Cot":"PhongBanId"},{"Bang":"TAIKHOAN","Cot":"PhongBanId"},{"Bang":"HR_NHANSU_DONVI","Cot":"PhongBanId"},{"Bang":"HR_QUATRINH_BACLUONG","Cot":"PhongBanId"},{"Bang":"NHANSUCHINHLY","Cot":"PhongBanId"},{"Bang":"CHAMCONGNHANSUCHINHLY","Cot":"PhongBanId"},{"Bang":"HR_TUYENDUNG_DOT","Cot":"PhongBanId"},{"Bang":"HR_CHIPHI_NHOM_GAN","Cot":"PhongBanId"},{"Bang":"TC_KEHOACH_PHONG","Cot":"PhongBanId"},{"Bang":"DM_DEXUATMUAHANG","Cot":"PhongBanId"},{"Bang":"DUAN_QUANLYDUAN_THONGTINTHEM","Cot":"PhongBanId"},{"Bang":"HT_OKR_MUCTIEU","Cot":"PhongBanId"},{"Bang":"HT_TAILIEU_THUMUC","Cot":"PhongBanId"},{"Bang":"HT_BOLOC_LUU","Cot":"PhongBanId"},{"Bang":"THONGTINTAISAN","Cot":"PhongBanQuanLyId"}]', 210, 0),
('chucvu', N'Chức vụ', 'DM_CHUCVU',
 N'[{"Cot":"MaChucVu","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenChucVu","Nhan":"Tên chức vụ","Vai":"ten","BatBuoc":true},{"Cot":"CapDo","Nhan":"Cấp độ","Kieu":"nguyen","Vai":"thutu","MacDinh":"0"},{"Cot":"IsLeader","Nhan":"Là lãnh đạo","Kieu":"co"}]',
 N'[{"Bang":"THONGTINNHANSU","Cot":"ChucVuId"},{"Bang":"TAIKHOAN","Cot":"ChucVuId"},{"Bang":"HR_NHANSU_DONVI","Cot":"ChucVuId"},{"Bang":"HR_QUATRINH_BACLUONG","Cot":"ChucVuId"},{"Bang":"HR_CAUHINH_LUONG_HESO","Cot":"ChucVuId"},{"Bang":"HR_DM_PHUCAP_DINHMUC","Cot":"ChucVuId"},{"Bang":"DM_BACLUONG","Cot":"ChucVuId"},{"Bang":"HR_TUYENDUNG_DOT","Cot":"ChucVuId"},{"Bang":"DUAN_QUANLYDUAN_BIENBANBANGIAOMANGUON_THANHPHANTHAMGIA","Cot":"ChucVuId"},{"Bang":"DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA","Cot":"ChucVuId"},{"Bang":"DUAN_QUANLYDUAN_BIENBANXACNHANHDSD_THANHPHANTHAMGIA","Cot":"ChucVuId"},{"Bang":"DUAN_QUANLYDUAN_BIENBANNGHIEMTHU_THANHPHANTHAMGIA","Cot":"ChucVuId"}]', 220, 0),
('nhomchucdanh', N'Nhóm chức danh', 'DM_NHOMCHUCDANH',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenGoi","Nhan":"Tên nhóm","Vai":"ten","BatBuoc":true},{"Cot":"IsQuanLy","Nhan":"Nhóm quản lý","Kieu":"co"},{"Cot":"GhiChu","Nhan":"Ghi chú"}]',
 N'[{"Bang":"DM_CHUCDANH","Cot":"NhomChucDanhId"},{"Bang":"NHANSU_NUOCNGOAI_DADI","Cot":"NhomChucDanhId"}]', 230, 0),
('chucdanh', N'Chức danh', 'DM_CHUCDANH',
 N'[{"Cot":"NhomChucDanhId","Nhan":"Thuộc nhóm chức danh","Kieu":"chon","ChonTu":"nhomchucdanh","Vai":"cha"},{"Cot":"Ma","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenGoi","Nhan":"Tên chức danh","Vai":"ten","BatBuoc":true},{"Cot":"HeSo","Nhan":"Hệ số","Kieu":"so"},{"Cot":"IsThoiVu","Nhan":"Thời vụ","Kieu":"co"},{"Cot":"GhiChu","Nhan":"Ghi chú"}]',
 N'[{"Bang":"THONGTINNHANSU","Cot":"ChucDanhId"},{"Bang":"DM_HESOLUONG","Cot":"ChucDanhId"},{"Bang":"NHANSU_DIENBIENBACLUONG","Cot":"ChucDanhId"},{"Bang":"NHANSU_DIENBIENCHUCDANH","Cot":"ChucDanhId"}]', 240, 0),
('loaitaikhoan', N'Loại tài khoản', 'DM_LOAITAIKHOAN',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma"},{"Cot":"TenGoi","Nhan":"Tên loại tài khoản","Vai":"ten","BatBuoc":true}]',
 N'[{"Bang":"TAIKHOAN","Cot":"LoaiTaiKhoanId"}]', 250, 0),
('calamviec', N'Ca làm việc', 'DM_CALAMVIEC',
 N'[{"Cot":"KyHieu","Nhan":"Ký hiệu","Vai":"ma"},{"Cot":"TenCa","Nhan":"Tên ca","Vai":"ten","BatBuoc":true},{"Cot":"ThoiGianBatDau","Nhan":"Giờ vào","Kieu":"gio"},{"Cot":"ThoiGianKetThuc","Nhan":"Giờ ra","Kieu":"gio"},{"Cot":"IsNoiBo","Nhan":"Ca nội bộ","Kieu":"co"},{"Cot":"GhiChu","Nhan":"Ghi chú"}]',
 N'[{"Bang":"CHAMCONG","Cot":"CaLamViecId"},{"Bang":"CHAMCONG_LICHSU","Cot":"CaLamViecId"},{"Bang":"HR_CC_CA_NGUOI","Cot":"CaId"},{"Bang":"CL_CHAMNHANH_LOG","Cot":"CaId"}]', 260, 0),
('giaidoanduan', N'Giai đoạn dự án', 'DM_GIAIDOANDUAN',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma"},{"Cot":"TenGoi","Nhan":"Tên giai đoạn","Vai":"ten","BatBuoc":true},{"Cot":"Sort","Nhan":"Thứ tự","Kieu":"nguyen","Vai":"thutu","MacDinh":"0"},{"Cot":"IsThuyetTrinh","Nhan":"Có thuyết trình","Kieu":"co"}]',
 N'[{"Bang":"DUAN_QUANLYDUAN","Cot":"GiaiDoanDuAnId"},{"Bang":"DUAN_QUANLYDUAN","Cot":"GiaiDoanId"},{"Bang":"DUAN_QUANLYCONGVIEC","Cot":"GiaiDoanId"},{"Bang":"DM_CONGVIECTRONGGIAIDOAN","Cot":"GiaiDoanId"},{"Bang":"DM_QUYTRINHDUAN_CHITIET","Cot":"GiaiDoanId"},{"Bang":"DM_KEHOACHMAU_CHITIET","Cot":"GiaiDoanId"},{"Bang":"DUAN_QUANLYDUAN_KEHOACHXAYDUNG","Cot":"GiaiDoanId"},{"Bang":"DUAN_QUANLYDUAN_CHIPHITHUCHIEN","Cot":"GiaiDoanId"}]', 270, 0),
('loaichiphi', N'Loại chi phí', 'DM_LOAICHIPHI',
 N'[{"Cot":"MaChiPhi","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenGoi","Nhan":"Tên loại chi phí","Vai":"ten","BatBuoc":true},{"Cot":"DonViTinh","Nhan":"Đơn vị tính","BatBuoc":true},{"Cot":"DonGia","Nhan":"Đơn giá","Kieu":"so","MacDinh":"0"},{"Cot":"GhiChu","Nhan":"Ghi chú"}]',
 N'[{"Bang":"DUAN_CAYDUAN_CHIPHI","Cot":"LoaiChiPhiId"}]', 280, 0),
('phanloaithuchi', N'Phân loại thu chi', 'DM_PHANLOAITHUCHI',
 N'[{"Cot":"TenGoi","Nhan":"Tên phân loại","Vai":"ten","BatBuoc":true}]',
 N'[{"Bang":"TAICHINH_QUANLYTHU","Cot":"PhanLoaiThuChiId"},{"Bang":"TAICHINH_QUANLYCHI","Cot":"PhanLoaiThuChiId"}]', 290, 0),
('chungloaitaisan', N'Chủng loại tài sản', 'DM_CHUNGLOAITAISAN',
 N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenGoi","Nhan":"Tên chủng loại","Vai":"ten","BatBuoc":true},{"Cot":"MoTa","Nhan":"Mô tả"}]',
 N'[{"Bang":"DM_LOAITAISAN","Cot":"ChungLoaiTaiSanId"},{"Bang":"THONGTINTAISAN","Cot":"ChungLoaiTaiSanId"}]', 300, 0),
('loaitaisan', N'Loại tài sản', 'DM_LOAITAISAN',
 N'[{"Cot":"ChungLoaiTaiSanId","Nhan":"Thuộc chủng loại","Kieu":"chon","ChonTu":"chungloaitaisan","Vai":"cha"},{"Cot":"Ma","Nhan":"Mã","Vai":"ma","BatBuoc":true},{"Cot":"TenGoi","Nhan":"Tên loại tài sản","Vai":"ten","BatBuoc":true},{"Cot":"MoTa","Nhan":"Mô tả"}]',
 N'[{"Bang":"THONGTINTAISAN","Cot":"LoaiTaiSanId"}]', 310, 0);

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
                       CoNgung = CAST(CASE WHEN COL_LENGTH('dbo.' + c.Bang, 'IsActived') IS NULL THEN 0 ELSE 1 END AS BIT)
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

    DECLARE @c TABLE (STT INT, Cot SYSNAME, Nhan NVARCHAR(200), Kieu VARCHAR(10), Vai VARCHAR(10), BatBuoc BIT, MacDinh NVARCHAR(200), ChonTu VARCHAR(50),
                      DoDai INT, KhongNull BIT, KieuSql NVARCHAR(40));
    INSERT @c
    SELECT CAST(o.[key] AS INT), j.Cot, ISNULL(j.Nhan, j.Cot), ISNULL(j.Kieu, 'chu'), j.Vai, ISNULL(j.BatBuoc, 0), j.MacDinh, j.ChonTu,
           CASE WHEN sc.max_length = -1 THEN NULL WHEN t.name IN ('nvarchar', 'nchar') THEN sc.max_length / 2 ELSE sc.max_length END,
           CAST(1 - sc.is_nullable AS BIT),
           CASE ISNULL(j.Kieu, 'chu') WHEN 'so' THEN N'DECIMAL(38,6)' WHEN 'nguyen' THEN N'INT' WHEN 'co' THEN N'BIT' WHEN 'chon' THEN N'UNIQUEIDENTIFIER' WHEN 'gio' THEN N'TIME(0)' ELSE N'NVARCHAR(MAX)' END
    FROM OPENJSON(@CotCfg) o
    CROSS APPLY OPENJSON(o.value) WITH (Cot SYSNAME, Nhan NVARCHAR(200), Kieu VARCHAR(10), Vai VARCHAR(10), BatBuoc BIT, MacDinh NVARCHAR(200), ChonTu VARCHAR(50)) j
    JOIN sys.columns sc ON sc.object_id = @oid AND sc.name = j.Cot
    JOIN sys.types t ON t.user_type_id = sc.user_type_id;
    IF (SELECT COUNT(*) FROM OPENJSON(@CotCfg)) <> (SELECT COUNT(*) FROM @c) THROW 51000, N'Cấu hình danh mục không khớp bảng.', 1;
    DECLARE @CotTen SYSNAME = (SELECT TOP 1 Cot FROM @c WHERE Vai = 'ten'),
            @CotMa SYSNAME = (SELECT TOP 1 Cot FROM @c WHERE Vai = 'ma'),
            @CotThuTu SYSNAME = (SELECT TOP 1 Cot FROM @c WHERE Vai = 'thutu'),
            @CotCha SYSNAME = (SELECT TOP 1 Cot FROM @c WHERE Vai = 'cha' AND Kieu = 'chon');   -- đợt 2: trùng mã / tên xét trong cùng dòng cha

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
            + ISNULL(N'X.' + QUOTENAME(@CotCha) + N', ', N'')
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
        SET @sql = N'SELECT @kq = (SELECT Id, Ten = ' + QUOTENAME(@CotTen)
            + N', Ngung = ' + CASE WHEN @coDung = 1 THEN N'CAST(1 - IsActived AS BIT)' ELSE N'CAST(0 AS BIT)' END + N' FROM ' + @T + N' WHERE 1 = 1'
            + CASE WHEN @coXoa = 1 THEN N' AND IsDeleted = 0' ELSE N'' END
            + N' ORDER BY ' + CASE WHEN @coDung = 1 THEN N'IsActived DESC, ' ELSE N'' END + QUOTENAME(@CotTen) + N' FOR JSON PATH)';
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
                OR (c.Kieu = 'chon' AND TRY_CAST(v.GiaTri AS UNIQUEIDENTIFIER) IS NULL) OR (c.Kieu = 'gio' AND TRY_CAST(v.GiaTri AS TIME) IS NULL)) ORDER BY c.STT;
        IF @msg IS NOT NULL THROW 51000, @msg, 1;
        -- trùng mã / tên (không phân biệt hoa thường, trong các dòng chưa xoá; có cột cha thì trong cùng dòng cha)
        -- đợt 2: sửa dòng mà giữ nguyên mã / tên và dòng cha → không kiểm (dữ liệu trùng sẵn có vẫn sửa được ô khác)
        DECLARE @k SYSNAME, @gt NVARCHAR(4000), @n INT, @nhan NVARCHAR(200), @TruocKt NVARCHAR(MAX),
                @Cha UNIQUEIDENTIFIER = TRY_CAST((SELECT GiaTri FROM @v WHERE Cot = @CotCha) AS UNIQUEIDENTIFIER), @ChaDoi BIT = 1;
        IF @Id IS NOT NULL
        BEGIN
            EXEC sp_executesql @dong, N'@Id UNIQUEIDENTIFIER, @r NVARCHAR(MAX) OUTPUT', @Id, @TruocKt OUTPUT;
            SET @ChaDoi = IIF(@CotCha IS NULL OR ISNULL(TRY_CAST(JSON_VALUE(@TruocKt, N'$."' + @CotCha + N'"') AS UNIQUEIDENTIFIER), '00000000-0000-0000-0000-000000000000')
                                                = ISNULL(@Cha, '00000000-0000-0000-0000-000000000000'), 0, 1);
            DELETE FROM @v WHERE @ChaDoi = 0 AND GiaTri IS NOT NULL AND Cot IN (SELECT Cot FROM @c WHERE Vai IN ('ma', 'ten'))
                AND GiaTri = LTRIM(RTRIM(JSON_VALUE(@TruocKt, N'$."' + Cot + N'"')));
        END;
        DECLARE cTrung CURSOR LOCAL FAST_FORWARD FOR SELECT c.Cot, v.GiaTri, c.Nhan FROM @c c JOIN @v v ON v.Cot = c.Cot WHERE c.Vai IN ('ma', 'ten') AND v.GiaTri IS NOT NULL;
        OPEN cTrung; FETCH NEXT FROM cTrung INTO @k, @gt, @nhan;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @sql = N'SELECT @n = COUNT(*) FROM ' + @T + N' WHERE LTRIM(RTRIM(' + QUOTENAME(@k) + N')) = @gt AND Id <> ISNULL(@Id, ''00000000-0000-0000-0000-000000000000'')'
                     + CASE WHEN @coXoa = 1 THEN N' AND IsDeleted = 0' ELSE N'' END
                     + CASE WHEN @CotCha IS NOT NULL THEN N' AND ISNULL(' + QUOTENAME(@CotCha) + N', ''00000000-0000-0000-0000-000000000000'') = ISNULL(@Cha, ''00000000-0000-0000-0000-000000000000'')' ELSE N'' END;
            EXEC sp_executesql @sql, N'@gt NVARCHAR(4000), @Id UNIQUEIDENTIFIER, @Cha UNIQUEIDENTIFIER, @n INT OUTPUT', @gt, @Id, @Cha, @n OUTPUT;
            IF @n > 0 BEGIN SET @msg = N'«' + @nhan + N'» «' + @gt + N'» đã có' + IIF(@CotCha IS NULL, N'', N' trong cùng nhóm') + N'.'; CLOSE cTrung; DEALLOCATE cTrung; THROW 51000, @msg, 1; END;
            FETCH NEXT FROM cTrung INTO @k, @gt, @nhan;
        END;
        CLOSE cTrung; DEALLOCATE cTrung;

        -- biểu thức giá trị từng cột (tham số @J); ô trống ở cột NOT NULL → mặc định cấu hình / 0 / ''
        DECLARE @gan NVARCHAR(MAX) = N'', @cotIns NVARCHAR(MAX) = N'', @valIns NVARCHAR(MAX) = N'';
        SELECT @gan = @gan + N', ' + QUOTENAME(Cot) + N' = ' + BT,
               @cotIns = @cotIns + N', ' + QUOTENAME(Cot), @valIns = @valIns + N', ' + BT
        FROM (SELECT STT, Cot, BT = N'COALESCE(TRY_CAST(NULLIF(LTRIM(RTRIM(JSON_VALUE(@J, N''$."' + Cot + N'"''))), N'''') AS ' + KieuSql + N')'
                    + CASE WHEN MacDinh IS NOT NULL THEN N', TRY_CAST(N''' + REPLACE(MacDinh, N'''', N'''''') + N''' AS ' + KieuSql + N')' ELSE N'' END
                    + CASE WHEN KhongNull = 1 THEN N', ' + CASE Kieu WHEN 'chu' THEN N'N''''' WHEN 'chon' THEN N'NULL' WHEN 'gio' THEN N'CAST(''00:00'' AS TIME(0))' ELSE N'0' END ELSE N'' END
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
        EXEC sp_executesql @sql, N'@J NVARCHAR(MAX), @Id UNIQUEIDENTIFIER, @Nguoi NVARCHAR(100)', @GiaTriJ, @Id, @Nguoi;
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
                + @T + N' a JOIN @ids s ON s.Id = a.Id JOIN ' + @T + N' b ON b.IsDeleted = 0 AND b.Id <> a.Id AND LTRIM(RTRIM(b.' + QUOTENAME(@CotTen) + N')) = LTRIM(RTRIM(a.' + QUOTENAME(@CotTen) + N'))'
                + CASE WHEN @CotCha IS NOT NULL THEN N' AND ISNULL(b.' + QUOTENAME(@CotCha) + N', ''00000000-0000-0000-0000-000000000000'') = ISNULL(a.' + QUOTENAME(@CotCha) + N', ''00000000-0000-0000-0000-000000000000'')' ELSE N'' END;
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

/* ===== PHỤC HỒI đợt 2 (PROD: cấu hình trước khi chạy ở _bk_DM_CHUNG_CAUHINH_dot2_20261212; dữ liệu danh mục không bị script đổi; các lần sửa qua bộ máy có trong DM_CHUNG_LS)
   1) Bỏ 12 dòng cấu hình đợt 2:
DELETE dbo.DM_CHUNG_CAUHINH WHERE Ma IN ('donvi','phongban','chucvu','nhomchucdanh','chucdanh','loaitaikhoan','calamviec','giaidoanduan','loaichiphi','phanloaithuchi','chungloaitaisan','loaitaisan');
   2) sp_DM_Chung về bản đợt 1: chạy lại khối CREATE OR ALTER PROCEDURE trong danhmuc_chung_bomay_dot1_12-12.sql (md5 E872A6E3…).
   3) (tuỳ) ALTER TABLE dbo.DM_CHUNG_CAUHINH DROP CONSTRAINT DF_DM_CHUNG_CAUHINH_ChiChon; ALTER TABLE dbo.DM_CHUNG_CAUHINH DROP COLUMN ChiChon;
*/
