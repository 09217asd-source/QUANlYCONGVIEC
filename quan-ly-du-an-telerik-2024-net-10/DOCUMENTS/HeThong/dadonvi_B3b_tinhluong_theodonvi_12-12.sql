/* =====================================================================
   ĐA ĐƠN VỊ — CÁCH B, ĐỢT B3b (12/12/2026): TÍNH LƯƠNG THEO (NGƯỜI, ĐƠN VỊ)
   Chủ dự án 12/12: «Làm B3b trên DEV». Cần B2 + B3a chạy trước.

   Cách làm: KHÔNG viết lại 260 thủ tục lương. Bộ tính lương hiện có tự tính theo đơn vị nhờ ngữ cảnh phiên:
   - Bình thường (không đặt ngữ cảnh): mọi thủ tục / màn / job chỉ thấy dòng ĐƠN VỊ CHÍNH của người (DonViId NULL hoặc = đơn vị chính)
     → bảng lương đơn vị chính tính y như hiện nay, không lẫn dữ liệu đơn vị phụ.
     Dòng ĐƠN VỊ PHỤ (DonViId ≠ đơn vị chính) chỉ tài khoản đang chọn đúng đơn vị đó (không «xem tất cả») thấy.
   - Tính cho đơn vị phụ: dbo.sp_HR_LUONG_TinhDonViPhu đặt SESSION_CONTEXT('DonViTinh') = đơn vị rồi chạy sp_HR_TinhLuongTatCaNhanSu:
     danh sách người = người có quan hệ làm việc PHỤ còn hiệu lực với đơn vị đó; tham số = dòng của đơn vị đó; dòng ghi ra mang đơn vị đó;
     khoá / duyệt / chi theo tháng của đơn vị đó (4a-2, fn_HR_LUONG_DonViPhamVi trả đơn vị đang tính).
   Thay đổi:
   1. fn_HR_LUONG_DonViPhamVi: ưu tiên DonViTinh (bỏ / tạo lại các DEFAULT dùng hàm, giữ tên).
   2. fn_RLS_HoSo: khi DonViTinh → chỉ người có quan hệ phụ còn hiệu lực với đơn vị đó. fn_RLS_NhanSuDong: luật đơn vị chính / phụ ở trên.
      HR_NHANSU_DOTLAMVIEC trả về lọc theo người (fn_RLS_NhanSu, như 4a) — đơn vị của đợt là nghĩa cũ, không phải quan hệ phụ.
   3. 9 bảng có khoá duy nhất theo (người, kỳ): khoá thêm DonViId (mỗi đơn vị một dòng); mặc định DonViId = chỉ đơn vị đang tính
      (fn_HR_DonViTinh) — không ghi đơn vị chính tường minh → một người một kỳ một đơn vị đúng một dòng.
   4. Chặn ghi (BLOCK AFTER INSERT / AFTER UPDATE) bằng chính hàm lọc ở 62 bảng: không ghi được dòng mình không thấy
      (vd tài khoản Golf không ghi đè dòng đơn vị chính HINOVA).
   Người dùng hiện KHÔNG thấy khác: chưa có dòng đơn vị phụ nào; mọi tài khoản «xem tất cả» thấy dòng đơn vị chính như cũ.
   Giới hạn còn lại (B3b-2, cần xác nhận khi có ca thật): sp_HR_TinhLuongNhanSu dùng loại nhân viên / mức lương của HỒ SƠ;
   quan hệ phụ khác loại (vd chính thức HINOVA, CTV Golf) — thủ tục báo «lệch loại», chưa tính theo loại của quan hệ.
   BE/FE: api/thongtinnhansu/nsdv-luong (CORE ThongTinNhanSuService.DonViLamViec.cs NsLuongDonViPhu; xem cần quyền xem lương, tính cần quyền ghi lương)
   · FE /ThongTinNhanSu/NsdvApi/luong + sb-nsdonvi.js SBNsDonVi.moLuong() + «Tiện ích › Lương đơn vị phụ» (ẩn khi không có quyền lương).
   TẮT KHẨN: khối PHỤC HỒI cuối tệp. Idempotent.
   Chạy: DEV 12/12/2026 ✓ (2 lần; 64 DEFAULT tạo lại, 72 predicate gắn lại, 12 khoá duy nhất thêm DonViId, chặn ghi 62 bảng;
         số dòng 6 kiểu người dùng × 74 bảng trước = sau; thử thuB3b đạt — xem DeXuat_DaDonVi_ChoThue_12-12.md mục 12.7)
   · PROD 12/12/2026 ✓ (2 lần, sau B3a; 0 quan hệ phụ; số dòng trước = sau, tiền lương 16 kỳ không đổi; md5 6 hàm / thủ tục + toàn bộ predicate + khoá = DEV).
   ===================================================================== */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.fn_RLS_NhanSuDong') IS NULL OR COL_LENGTH('dbo.HR_BANGLUONG_THANG','DonViId') IS NULL
    THROW 52331, N'Chạy Đợt B3a (dadonvi_B3a_donvi_theodong_12-12.sql) trước.', 1;
GO
/* ---------- 1. fn_HR_LUONG_DonViPhamVi ưu tiên đơn vị đang tính ---------- */
IF OBJECT_DEFINITION(OBJECT_ID('dbo.fn_HR_LUONG_DonViPhamVi')) NOT LIKE N'%DonViTinh%'
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRAN;
    DECLARE @df TABLE (Bang sysname, Cot sysname, Ten sysname);
    INSERT @df SELECT OBJECT_NAME(d.parent_object_id), c.name, d.name
    FROM sys.default_constraints d JOIN sys.columns c ON c.object_id = d.parent_object_id AND c.column_id = d.parent_column_id
    WHERE d.definition LIKE N'%fn_HR_LUONG_DonViPhamVi%';
    DECLARE @s nvarchar(max) = N'';
    SELECT @s += N'ALTER TABLE dbo.' + QUOTENAME(Bang) + N' DROP CONSTRAINT ' + QUOTENAME(Ten) + N';' FROM @df;
    EXEC (@s);
    EXEC (N'ALTER FUNCTION dbo.fn_HR_LUONG_DonViPhamVi()
RETURNS uniqueidentifier
AS
BEGIN
    /* B3b: đang tính lương cho một đơn vị (SESSION_CONTEXT DonViTinh) → đơn vị đó; không thì đơn vị đang chọn (không «xem tất cả») */
    RETURN COALESCE(TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''DonViTinh'')),
           (SELECT TOP (1) m.DonViId FROM dbo.TAIKHOAN_DONVI m
            WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
              AND m.IsDangChon = 1 AND m.IsActived = 1 AND ISNULL(m.IsXemTatCa, 0) = 0));
END');
    SET @s = N'';
    SELECT @s += N'ALTER TABLE dbo.' + QUOTENAME(Bang) + N' ADD CONSTRAINT ' + QUOTENAME(Ten) + N' DEFAULT (dbo.fn_HR_LUONG_DonViPhamVi()) FOR ' + QUOTENAME(Cot) + N';' FROM @df;
    EXEC (@s);
    COMMIT;
    SELECT N'fn_HR_LUONG_DonViPhamVi + DEFAULT tạo lại' AS Muc, COUNT(*) AS So FROM @df;
END
GO
IF OBJECT_ID('dbo.fn_HR_DonViTinh') IS NULL EXEC (N'
/* B3b: đơn vị đang tính lương (SESSION_CONTEXT DonViTinh) hoặc NULL — mặc định DonViId của bảng khoá theo (người, kỳ) */
CREATE FUNCTION dbo.fn_HR_DonViTinh() RETURNS uniqueidentifier AS
BEGIN
    RETURN TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''DonViTinh''));
END');
GO
/* ---------- 2. Hàm lọc: bỏ predicate dùng 3 hàm → sửa hàm → gắn lại (một giao dịch) ---------- */
IF OBJECT_DEFINITION(OBJECT_ID('dbo.fn_RLS_NhanSuDong')) NOT LIKE N'%DonViTinh%'
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRAN;
    DECLARE @p TABLE (Pol sysname, Bang sysname, Loai int, Thao int, DinhNghia nvarchar(max));
    INSERT @p SELECT s.name, OBJECT_NAME(p.target_object_id), p.predicate_type, p.operation, p.predicate_definition
    FROM sys.security_predicates p JOIN sys.security_policies s ON s.object_id = p.object_id
    WHERE p.predicate_definition LIKE N'%fn_RLS_HoSo%' OR p.predicate_definition LIKE N'%fn_RLS_NhanSuDong%' OR p.predicate_definition LIKE N'%fn_RLS_NhanSuCaNhan%';
    DECLARE @s nvarchar(max) = N'';
    SELECT @s += N'ALTER SECURITY POLICY dbo.' + QUOTENAME(Pol) + N' DROP ' + CASE Loai WHEN 0 THEN N'FILTER' ELSE N'BLOCK' END + N' PREDICATE ON dbo.' + QUOTENAME(Bang)
               + CASE WHEN Loai = 1 THEN CASE Thao WHEN 1 THEN N' AFTER INSERT' WHEN 2 THEN N' AFTER UPDATE' WHEN 3 THEN N' BEFORE UPDATE' WHEN 4 THEN N' BEFORE DELETE' ELSE N'' END ELSE N'' END + N';' + CHAR(10)
    FROM @p;
    EXEC (@s);
    DECLARE @caNhan nvarchar(max) = OBJECT_DEFINITION(OBJECT_ID('dbo.fn_RLS_NhanSuCaNhan'));   -- ràng buộc vào fn_RLS_HoSo → bỏ, tạo lại y hệt
    DROP FUNCTION dbo.fn_RLS_NhanSuCaNhan;
    EXEC (N'ALTER FUNCTION dbo.fn_RLS_HoSo(@Id uniqueidentifier, @DonViId uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    /* B2 + B3b: đang tính lương cho đơn vị (DonViTinh) → chỉ người có quan hệ PHỤ còn hiệu lực với đơn vị đó */
    SELECT 1 AS ok
    WHERE (SESSION_CONTEXT(N''DonViTinh'') IS NULL AND (
            SESSION_CONTEXT(N''UserId'') IS NULL
         OR @DonViId IS NULL
         OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m
                    WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
                      AND m.IsDangChon = 1 AND m.IsActived = 1
                      AND (m.DonViId = @DonViId OR m.IsXemTatCa = 1
                           OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONVI q
                                      WHERE q.NhanSuId = @Id AND q.DonViId = m.DonViId AND q.IsDeleted = 0)))))
       OR (SESSION_CONTEXT(N''DonViTinh'') IS NOT NULL
           AND EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONVI q
                       WHERE q.NhanSuId = @Id AND q.IsDeleted = 0 AND q.IsChinh = 0
                         AND q.DonViId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''DonViTinh''))
                         AND (@DonViId IS NULL OR q.DonViId <> @DonViId)));');
    EXEC (N'ALTER FUNCTION dbo.fn_RLS_NhanSuDong(@NhanSuId uniqueidentifier, @DonViId uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    /* B3a + B3b: dòng nhân sự / lương theo đơn vị CỦA DÒNG.
       Đơn vị chính (DonViId NULL / = đơn vị chính): như Đợt 4a (job, xem tất cả, đơn vị chính, chính người đó).
       Đơn vị phụ (DonViId ≠ đơn vị chính): chỉ tài khoản đang chọn đúng đơn vị đó (không xem tất cả), hoặc đang tính lương cho đơn vị đó (DonViTinh).
       Đang tính lương cho đơn vị (DonViTinh): CHỈ dòng đơn vị phụ của đơn vị đó. */
    SELECT 1 AS ok
    WHERE @NhanSuId IS NULL
       OR (SESSION_CONTEXT(N''DonViTinh'') IS NOT NULL
           AND @DonViId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''DonViTinh''))
           AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.Id = @NhanSuId AND n.DonViId = @DonViId))
       OR (SESSION_CONTEXT(N''DonViTinh'') IS NULL
           AND (@DonViId IS NULL OR EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.Id = @NhanSuId AND (n.DonViId IS NULL OR n.DonViId = @DonViId)))
           AND (SESSION_CONTEXT(N''UserId'') IS NULL
                OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI cur
                           WHERE cur.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
                             AND cur.IsDangChon = 1 AND cur.IsActived = 1
                             AND (cur.IsXemTatCa = 1
                                  OR EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n
                                             WHERE n.Id = @NhanSuId AND (n.DonViId IS NULL OR n.DonViId = cur.DonViId))))
                OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN t
                           WHERE t.Id = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId'')) AND t.NhanSuId = @NhanSuId)))
       OR (SESSION_CONTEXT(N''DonViTinh'') IS NULL
           AND @DonViId IS NOT NULL
           AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.Id = @NhanSuId AND (n.DonViId IS NULL OR n.DonViId = @DonViId))
           AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI cur
                       WHERE cur.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
                         AND cur.IsDangChon = 1 AND cur.IsActived = 1 AND ISNULL(cur.IsXemTatCa, 0) = 0
                         AND cur.DonViId = @DonViId));');
    EXEC (@caNhan);
    -- gắn lại (đợt làm việc về lọc theo người như 4a)
    SET @s = N'';
    SELECT @s += N'ALTER SECURITY POLICY dbo.' + QUOTENAME(Pol) + N' ADD ' + CASE Loai WHEN 0 THEN N'FILTER' ELSE N'BLOCK' END + N' PREDICATE '
               + CASE WHEN Bang = N'HR_NHANSU_DOTLAMVIEC' AND DinhNghia LIKE N'%fn_RLS_NhanSuDong%' THEN N'[dbo].[fn_RLS_NhanSu]([NhanSuId])' ELSE CASE WHEN LEFT(DinhNghia, 1) = N'(' AND RIGHT(DinhNghia, 1) = N')' THEN SUBSTRING(DinhNghia, 2, LEN(DinhNghia) - 2) ELSE DinhNghia END END
               + N' ON dbo.' + QUOTENAME(Bang)
               + CASE WHEN Loai = 1 THEN CASE Thao WHEN 1 THEN N' AFTER INSERT' WHEN 2 THEN N' AFTER UPDATE' WHEN 3 THEN N' BEFORE UPDATE' WHEN 4 THEN N' BEFORE DELETE' ELSE N'' END ELSE N'' END + N';' + CHAR(10)
    FROM @p;
    EXEC (@s);
    COMMIT;
    SELECT N'Hàm lọc sửa + gắn lại' AS Muc, COUNT(*) AS SoPredicate FROM @p;
END
GO
/* ---------- 3. Khoá duy nhất (người, kỳ) thêm DonViId + mặc định chỉ đơn vị đang tính ---------- */
IF OBJECT_ID('tempdb..#K') IS NOT NULL DROP TABLE #K;
SELECT OBJECT_NAME(i.object_id) AS Bang, i.name AS Ten, i.is_unique_constraint AS LaRangBuoc, i.filter_definition AS Loc,
       (SELECT STRING_AGG(QUOTENAME(c.name), N',') WITHIN GROUP (ORDER BY ic.key_ordinal)
        FROM sys.index_columns ic JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
        WHERE ic.object_id = i.object_id AND ic.index_id = i.index_id AND ic.is_included_column = 0) AS Cot
INTO #K
FROM sys.indexes i
WHERE i.is_unique = 1 AND i.is_primary_key = 0
  AND OBJECT_NAME(i.object_id) IN (N'HR_KHOAN_NGAYNGHI_TANGTHEM_THANG', N'HR_THUETNCN_THANG', N'HR_LUONGKHOAN_THANG', N'HR_BANGCHAMCONG_THANG',
                                   N'HR_LUONG_THAMSO_NHANSU', N'HR_TANGCA_THANG', N'HR_BANGLUONG_THANG', N'HR_TRALUONG_THANG', N'HR_NHANSU_NGAYLAMVIEC_THANG')
  AND EXISTS (SELECT 1 FROM sys.index_columns ic JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
              WHERE ic.object_id = i.object_id AND ic.index_id = i.index_id AND c.name = N'NhanSuId')
  AND NOT EXISTS (SELECT 1 FROM sys.index_columns ic JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
                  WHERE ic.object_id = i.object_id AND ic.index_id = i.index_id AND c.name = N'DonViId');
DECLARE @s nvarchar(max) = N'';
SELECT @s += CASE WHEN LaRangBuoc = 1
        THEN N'ALTER TABLE dbo.' + QUOTENAME(Bang) + N' DROP CONSTRAINT ' + QUOTENAME(Ten) + N'; ALTER TABLE dbo.' + QUOTENAME(Bang) + N' ADD CONSTRAINT ' + QUOTENAME(Ten) + N' UNIQUE (' + Cot + N',[DonViId]);'
        ELSE N'DROP INDEX ' + QUOTENAME(Ten) + N' ON dbo.' + QUOTENAME(Bang) + N'; CREATE UNIQUE NONCLUSTERED INDEX ' + QUOTENAME(Ten) + N' ON dbo.' + QUOTENAME(Bang) + N' (' + Cot + N',[DonViId])'
             + ISNULL(N' WHERE ' + Loc, N'') + N';' END + CHAR(10)
FROM #K;
EXEC (@s);
SELECT N'Khoá duy nhất thêm DonViId' AS Muc, COUNT(*) AS So FROM #K;
-- mặc định
SET @s = N'';
SELECT @s += N'ALTER TABLE dbo.' + QUOTENAME(OBJECT_NAME(d.parent_object_id)) + N' DROP CONSTRAINT ' + QUOTENAME(d.name) + N'; ALTER TABLE dbo.' + QUOTENAME(OBJECT_NAME(d.parent_object_id))
           + N' ADD CONSTRAINT ' + QUOTENAME(d.name) + N' DEFAULT (dbo.fn_HR_DonViTinh()) FOR [DonViId];' + CHAR(10)
FROM sys.default_constraints d JOIN sys.columns c ON c.object_id = d.parent_object_id AND c.column_id = d.parent_column_id
WHERE c.name = N'DonViId' AND d.definition LIKE N'%fn_HR_LUONG_DonViPhamVi%'
  AND OBJECT_NAME(d.parent_object_id) IN (N'HR_KHOAN_NGAYNGHI_TANGTHEM_THANG', N'HR_THUETNCN_THANG', N'HR_LUONGKHOAN_THANG', N'HR_BANGCHAMCONG_THANG',
                                   N'HR_LUONG_THAMSO_NHANSU', N'HR_TANGCA_THANG', N'HR_BANGLUONG_THANG', N'HR_TRALUONG_THANG', N'HR_NHANSU_NGAYLAMVIEC_THANG');
EXEC (@s);
DROP TABLE #K;
GO
/* ---------- 4. Chặn ghi dòng mình không thấy (62 bảng lọc theo dòng) ---------- */
DECLARE @s nvarchar(max) = N'', @n int = 0;
SELECT @s += N'ALTER SECURITY POLICY dbo.pol_DaDonVi_NhanSu ADD BLOCK PREDICATE dbo.fn_RLS_NhanSuDong(NhanSuId, DonViId) ON dbo.' + QUOTENAME(OBJECT_NAME(p.target_object_id)) + N' AFTER INSERT;'
           + CASE WHEN NOT EXISTS (SELECT 1 FROM sys.security_predicates b WHERE b.target_object_id = p.target_object_id AND b.predicate_type = 1 AND b.operation = 2)
                  THEN N'ALTER SECURITY POLICY dbo.pol_DaDonVi_NhanSu ADD BLOCK PREDICATE dbo.fn_RLS_NhanSuDong(NhanSuId, DonViId) ON dbo.' + QUOTENAME(OBJECT_NAME(p.target_object_id)) + N' AFTER UPDATE;' ELSE N'' END + CHAR(10),
       @n += 1
FROM sys.security_predicates p
WHERE p.predicate_type = 0 AND p.predicate_definition LIKE N'%fn_RLS_NhanSuDong%'
  AND NOT EXISTS (SELECT 1 FROM sys.security_predicates b WHERE b.target_object_id = p.target_object_id AND b.predicate_type = 1 AND b.operation = 1);
EXEC (@s);
SELECT N'Chặn ghi theo đơn vị của dòng' AS Muc, @n AS SoBang;
GO
/* ---------- 5. Thủ tục tính lương cho đơn vị phụ ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_TinhDonViPhu
    @ThamSo nvarchar(max),          -- {"DonViId":"…","Nam":2026,"Thang":11,"ChiXem":0}
    @Nguoi  nvarchar(256) = NULL
AS
BEGIN
    /* B3b: tính lương tháng cho người có quan hệ làm việc PHỤ với một đơn vị, bằng chính bộ tính lương hiện có
       (sp_HR_TinhLuongTatCaNhanSu) chạy trong ngữ cảnh SESSION_CONTEXT('DonViTinh') = đơn vị.
       Quyền: job, tài khoản «xem tất cả», hoặc tài khoản đang chọn đúng đơn vị đó. Kiểm quyền màn lương ở BE.
       ChiXem = 1: chỉ trả danh sách người + cảnh báo, không tính. */
    SET NOCOUNT ON;
    DECLARE @Dv uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@ThamSo, '$.DonViId')),
            @Nam int = TRY_CONVERT(int, JSON_VALUE(@ThamSo, '$.Nam')),
            @Thang int = TRY_CONVERT(int, JSON_VALUE(@ThamSo, '$.Thang')),
            @ChiXem bit = ISNULL(TRY_CONVERT(bit, JSON_VALUE(@ThamSo, '$.ChiXem')), 0),
            @Tk uniqueidentifier = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'));
    IF @Dv IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @Dv) THROW 52341, N'Chưa chọn đơn vị.', 1;
    IF ISNULL(@Nam, 0) < 2000 OR ISNULL(@Thang, 0) NOT BETWEEN 1 AND 12 THROW 52342, N'Kỳ lương không hợp lệ.', 1;
    IF SESSION_CONTEXT(N'DonViTinh') IS NOT NULL THROW 52343, N'Đang tính lương cho một đơn vị khác trong cùng kết nối.', 1;
    IF @Tk IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = @Tk AND m.IsDangChon = 1 AND m.IsActived = 1
                                                                    AND (m.IsXemTatCa = 1 OR m.DonViId = @Dv))
        THROW 52344, N'Chỉ tính lương đơn vị phụ khi đang chọn đúng đơn vị đó hoặc chế độ xem tất cả.', 1;

    DECLARE @Dau date = DATEFROMPARTS(@Nam, @Thang, 1), @Cuoi date = EOMONTH(DATEFROMPARTS(@Nam, @Thang, 1));
    DECLARE @Ds TABLE (NhanSuId uniqueidentifier PRIMARY KEY, HoTen nvarchar(300), LoaiHoSo int, LoaiQuanHe int);
    INSERT @Ds
    SELECT n.Id, n.HoTen, n.LoaiNhanVienId, MAX(q.LoaiNhanVienId)
    FROM dbo.HR_NHANSU_DONVI q JOIN dbo.THONGTINNHANSU n ON n.Id = q.NhanSuId
    WHERE q.DonViId = @Dv AND q.IsChinh = 0 AND q.IsDeleted = 0 AND ISNULL(n.IsDeleted, 0) = 0
      AND (n.DonViId IS NULL OR n.DonViId <> @Dv)
      AND (q.TuNgay IS NULL OR q.TuNgay <= @Cuoi) AND (q.DenNgay IS NULL OR q.DenNgay >= @Dau)
    GROUP BY n.Id, n.HoTen, n.LoaiNhanVienId;

    DECLARE @KetQua nvarchar(max) = NULL, @Loi nvarchar(4000) = NULL;
    IF @ChiXem = 0 AND EXISTS (SELECT 1 FROM @Ds)
    BEGIN
        EXEC sys.sp_set_session_context N'DonViTinh', @Dv;
        BEGIN TRY
            -- trả 1 tập kết quả riêng (Success/TongSo/ThanhCong/Loi/Message); không gom được (bên trong có INSERT…EXEC). Đọc tập CUỐI làm kết quả.
            EXEC dbo.sp_HR_TinhLuongTatCaNhanSu @Nam = @Nam, @Thang = @Thang, @NguoiThucHien = @Nguoi;
            SET @KetQua = N'{"DaTinh":true}';
        END TRY
        BEGIN CATCH
            SET @Loi = ERROR_MESSAGE();
        END CATCH;
        EXEC sys.sp_set_session_context N'DonViTinh', NULL;
        IF @Loi IS NOT NULL THROW 52345, @Loi, 1;
    END

    SELECT (SELECT @Dv AS DonViId, @Nam AS Nam, @Thang AS Thang, @ChiXem AS ChiXem,
                   (SELECT COUNT(*) FROM @Ds) AS SoNguoi, JSON_QUERY(@KetQua) AS TinhLuong,
                   (SELECT d.NhanSuId, d.HoTen, d.LoaiHoSo, d.LoaiQuanHe,
                           CASE WHEN d.LoaiQuanHe IS NOT NULL AND d.LoaiQuanHe <> ISNULL(d.LoaiHoSo, -1) THEN 1 ELSE 0 END AS LechLoai,
                           (SELECT SUM(b.ThucLinh) FROM dbo.HR_BANGLUONG_THANG b
                            WHERE b.NhanSuId = d.NhanSuId AND b.Nam = @Nam AND b.Thang = @Thang AND b.DonViId = @Dv AND ISNULL(b.IsDeleted, 0) = 0) AS ThucLinhDonVi
                    FROM @Ds d FOR JSON PATH) AS Nguoi
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS KetQua;
END
GO
/* ---------- 6. Kiểm ---------- */
SELECT N'Lọc theo dòng (filter)' AS Muc, COUNT(*) AS So FROM sys.security_predicates WHERE predicate_type = 0 AND predicate_definition LIKE N'%fn_RLS_NhanSuDong%'
UNION ALL SELECT N'Chặn ghi theo dòng (block)', COUNT(*) FROM sys.security_predicates WHERE predicate_type = 1 AND predicate_definition LIKE N'%fn_RLS_NhanSuDong%'
UNION ALL SELECT N'Khoá (người, kỳ, đơn vị)', COUNT(*) FROM sys.indexes i WHERE i.is_unique = 1 AND EXISTS (SELECT 1 FROM sys.index_columns ic JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id WHERE ic.object_id = i.object_id AND ic.index_id = i.index_id AND c.name = N'DonViId') AND EXISTS (SELECT 1 FROM sys.index_columns ic JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id WHERE ic.object_id = i.object_id AND ic.index_id = i.index_id AND c.name = N'NhanSuId');
GO
/* ===================== PHỤC HỒI (tắt khẩn — bỏ chú thích từng khối cần) =====================
-- a) bỏ chặn ghi theo dòng:
DECLARE @s nvarchar(max) = N'';
SELECT @s += N'ALTER SECURITY POLICY dbo.pol_DaDonVi_NhanSu DROP BLOCK PREDICATE ON dbo.' + QUOTENAME(OBJECT_NAME(target_object_id))
           + CASE operation WHEN 1 THEN N' AFTER INSERT' ELSE N' AFTER UPDATE' END + N';'
FROM sys.security_predicates WHERE predicate_type = 1 AND predicate_definition LIKE N'%fn_RLS_NhanSuDong%';
EXEC (@s);
-- b) lọc về như Đợt 4a: chạy khối PHỤC HỒI LỌC của dadonvi_B3a_donvi_theodong_12-12.sql (đổi predicate về fn_RLS_NhanSu).
-- c) khoá duy nhất cũ (chỉ khi CHƯA có dòng đơn vị phụ): tạo lại các chỉ mục bỏ cột DonViId (tên giữ nguyên).
   ================================================================================================ */
