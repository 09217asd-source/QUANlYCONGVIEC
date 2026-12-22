/* =====================================================================
   ĐA ĐƠN VỊ — CÁCH B, ĐỢT B3b-2 (12/12/2026): TÍNH LƯƠNG ĐƠN VỊ PHỤ THEO LOẠI NHÂN VIÊN / PHÒNG BAN / CHỨC VỤ CỦA QUAN HỆ
   Chủ dự án 12/12: «Làm B3b-2 trên DEV». Cần B3b chạy trước.
   1. View dbo.vw_HR_NhanSu_TheoDonVi = THONGTINNHANSU (cùng cột, cùng thứ tự, cùng lọc RLS); khi đang tính / làm việc cho đơn vị phụ
      (SESSION_CONTEXT 'DonViTinh') thì LoaiNhanVienId / PhongBanId / ChucVuId lấy từ quan hệ làm việc phụ (HR_NHANSU_DONVI) nếu có.
      Không đặt ngữ cảnh → giá trị y hệt hồ sơ (lương đơn vị chính không đổi).
   2. 3 thủ tục tính lương đọc hồ sơ qua view (chỉ đổi «FROM dbo.THONGTINNHANSU» → «FROM dbo.vw_HR_NhanSu_TheoDonVi», sinh từ định nghĩa sống
      từng CSDL): sp_HR_TinhLuongTatCaNhanSu (danh sách chính thức), sp_HR_TinhLuongNhanSu (loại / hệ số / mức lương), sp_HR_BangLuong_PhatSinhThang
      (nhóm B: CTV / khoán / theo ngày). Mức lương theo ngày (MucLuong) vẫn theo hồ sơ.
   3. sp_HR_LUONG_TinhDonViPhu: chạy được khi kết nối đã ở chế độ làm việc cho chính đơn vị đó (BE đặt theo header X-SB-DVTINH).
   Sao lưu định nghĩa cũ: bảng dbo._bk_B3b2_DinhNghia_20261212 (Ten, DinhNghia). PHỤC HỒI: khối cuối tệp.
   Idempotent. Chạy: DEV 12/12/2026 ✓ (2 lần; tính T11 thủ tục mới = thủ tục cũ từng người; người chính thức HINOVA làm CTV ở Golf → tính nhóm B ở Golf 2tr, dòng chính không đổi; số dòng 5 kiểu người dùng × 74 bảng trước = sau; dữ liệu thử đã dọn) · PROD 12/12/2026 ✓ (2 lần; số dòng 7 kiểu người dùng × 74 bảng trước = sau; view = bảng khi không ở chế độ đơn vị phụ; md5 view + sp_HR_LUONG_TinhDonViPhu + định nghĩa cũ = DEV, 3 thủ tục khớp DEV sau khi bỏ khác biệt khoảng trắng ở dòng CREATE).
   ===================================================================== */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.fn_HR_DonViTinh') IS NULL OR OBJECT_ID('dbo.sp_HR_LUONG_TinhDonViPhu') IS NULL
    THROW 52351, N'Chạy Đợt B3b (dadonvi_B3b_tinhluong_theodonvi_12-12.sql) trước.', 1;
GO
/* ---------- 1. View ---------- */
DECLARE @cot nvarchar(max);
SELECT @cot = STRING_AGG(CAST(CASE c.name
            WHEN N'LoaiNhanVienId' THEN N'COALESCE(q.LoaiNhanVienId, n.LoaiNhanVienId) AS LoaiNhanVienId'
            WHEN N'PhongBanId'     THEN N'COALESCE(q.PhongBanId, n.PhongBanId) AS PhongBanId'
            WHEN N'ChucVuId'       THEN N'COALESCE(q.ChucVuId, n.ChucVuId) AS ChucVuId'
            ELSE N'n.' + QUOTENAME(c.name) END AS nvarchar(max)), N', ') WITHIN GROUP (ORDER BY c.column_id)
FROM sys.columns c WHERE c.object_id = OBJECT_ID('dbo.THONGTINNHANSU');
EXEC (N'CREATE OR ALTER VIEW dbo.vw_HR_NhanSu_TheoDonVi
AS
/* B3b-2: hồ sơ nhân sự cho bộ tính lương — đang tính / làm việc cho đơn vị phụ (SESSION_CONTEXT DonViTinh) thì loại nhân viên,
   phòng ban, chức vụ theo quan hệ làm việc phụ; không thì y hệt THONGTINNHANSU. Sinh tự động (đủ cột theo thứ tự bảng). */
SELECT ' + @cot + N'
FROM dbo.THONGTINNHANSU n
OUTER APPLY (SELECT TOP (1) x.LoaiNhanVienId, x.PhongBanId, x.ChucVuId
             FROM dbo.HR_NHANSU_DONVI x
             WHERE SESSION_CONTEXT(N''DonViTinh'') IS NOT NULL
               AND x.NhanSuId = n.Id AND x.IsDeleted = 0 AND x.IsChinh = 0
               AND x.DonViId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''DonViTinh''))
             ORDER BY CASE WHEN x.DenNgay IS NULL THEN 0 ELSE 1 END, x.TuNgay DESC) q;');
SELECT N'View vw_HR_NhanSu_TheoDonVi' AS Muc, (SELECT COUNT(*) FROM sys.columns WHERE object_id = OBJECT_ID('dbo.vw_HR_NhanSu_TheoDonVi')) AS SoCot,
       (SELECT COUNT(*) FROM sys.columns WHERE object_id = OBJECT_ID('dbo.THONGTINNHANSU')) AS SoCotBang;
GO
/* ---------- 2. 3 thủ tục đọc hồ sơ qua view ---------- */
IF OBJECT_ID('dbo._bk_B3b2_DinhNghia_20261212') IS NULL
    CREATE TABLE dbo._bk_B3b2_DinhNghia_20261212 (Ten sysname PRIMARY KEY, DinhNghia nvarchar(max), LucLuu datetime2 DEFAULT SYSDATETIME());
DECLARE @ten sysname, @d nvarchar(max), @n int = 0, @p int;
DECLARE c CURSOR LOCAL FAST_FORWARD FOR
    SELECT v FROM (VALUES (N'sp_HR_TinhLuongTatCaNhanSu'), (N'sp_HR_TinhLuongNhanSu'), (N'sp_HR_BangLuong_PhatSinhThang')) t(v);
OPEN c; FETCH NEXT FROM c INTO @ten;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @d = OBJECT_DEFINITION(OBJECT_ID(N'dbo.' + @ten));
    IF @d IS NOT NULL AND @d NOT LIKE N'%vw_HR_NhanSu_TheoDonVi%' AND @d LIKE N'%FROM dbo.THONGTINNHANSU%'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo._bk_B3b2_DinhNghia_20261212 WHERE Ten = @ten)
            INSERT dbo._bk_B3b2_DinhNghia_20261212 (Ten, DinhNghia) VALUES (@ten, @d);
        SET @d = REPLACE(@d, N'FROM dbo.THONGTINNHANSU', N'FROM dbo.vw_HR_NhanSu_TheoDonVi');
        SET @p = PATINDEX(N'%CREATE%PROC%', @d);
        SET @d = STUFF(@d, @p, 6, N'ALTER ');
        EXEC (@d);
        SET @n += 1;
    END
    FETCH NEXT FROM c INTO @ten;
END
CLOSE c; DEALLOCATE c;
SELECT N'Thủ tục đọc qua view' AS Muc, @n AS So;
GO
/* ---------- 3. sp_HR_LUONG_TinhDonViPhu: cho phép khi kết nối đã ở chế độ đơn vị đó ---------- */
DECLARE @d nvarchar(max) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_HR_LUONG_TinhDonViPhu'));
IF @d NOT LIKE N'%@DaCo%'
BEGIN
    SET @d = REPLACE(@d, N'IF SESSION_CONTEXT(N''DonViTinh'') IS NOT NULL THROW 52343, N''Đang tính lương cho một đơn vị khác trong cùng kết nối.'', 1;',
                         N'DECLARE @DaCo uniqueidentifier = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''DonViTinh''));   -- B3b-2: kết nối đã ở chế độ làm việc cho đơn vị (BE)
    IF @DaCo IS NOT NULL AND @DaCo <> @Dv THROW 52343, N''Đang làm việc cho một đơn vị khác — thoát chế độ đơn vị phụ trước.'', 1;');
    SET @d = REPLACE(@d, N'        EXEC sys.sp_set_session_context N''DonViTinh'', @Dv;', N'        IF @DaCo IS NULL EXEC sys.sp_set_session_context N''DonViTinh'', @Dv;');
    SET @d = REPLACE(@d, N'        EXEC sys.sp_set_session_context N''DonViTinh'', NULL;', N'        IF @DaCo IS NULL EXEC sys.sp_set_session_context N''DonViTinh'', NULL;');
    SET @d = STUFF(@d, PATINDEX(N'%CREATE%PROC%', @d), 6, N'ALTER ');
    EXEC (@d);
    SELECT N'sp_HR_LUONG_TinhDonViPhu nhận chế độ đơn vị' AS Muc, CASE WHEN OBJECT_DEFINITION(OBJECT_ID('dbo.sp_HR_LUONG_TinhDonViPhu')) LIKE N'%@DaCo IS NULL EXEC%' THEN 1 ELSE 0 END AS Ok;
END
GO
/* ===================== PHỤC HỒI (bỏ chú thích) =====================
DECLARE @ten sysname, @d nvarchar(max);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT Ten, DinhNghia FROM dbo._bk_B3b2_DinhNghia_20261212;
OPEN c; FETCH NEXT FROM c INTO @ten, @d;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @d = STUFF(@d, PATINDEX(N'%CREATE%PROC%', @d), 6, N'ALTER ');
    EXEC (@d);
    FETCH NEXT FROM c INTO @ten, @d;
END
CLOSE c; DEALLOCATE c;
-- view để lại vô hại (hoặc DROP VIEW dbo.vw_HR_NhanSu_TheoDonVi sau khi phục hồi 3 thủ tục)
   ================================================================== */
