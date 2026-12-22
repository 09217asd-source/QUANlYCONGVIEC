/* ============================================================================
   TÀI KHOẢN ĐANG Ở ĐƠN VỊ NÀO THÌ CHỈ THẤY DỰ ÁN CỦA ĐƠN VỊ ĐÓ (16/12/2026)
   Chủ dự án 16/12: «tài khoản đang ở đơn vị nào thì chỉ thấy dự án của đơn vị đó thôi». Chạy SAU duan_theo_donvi_bosung_16-12.sql.
   Đổi so với trước (chỉ phần ĐỌC; vị từ chặn ghi giữ nguyên):
   - Dự án: chỉ dự án của đơn vị ĐANG CHỌN. Bỏ ngoại lệ phân công chéo / chủ trì / quản lý chấm công / đối tác và bỏ ngoại lệ «xem tất cả».
     Người có nhiều đơn vị (ceo, admin, hienltt, hieutc, vietlq) muốn thấy dự án đơn vị khác thì chuyển đơn vị ở đầu trang.
   - Bảng gắn dự án + công việc: bỏ ngoại lệ phân công chéo. Người «xem tất cả» vẫn đọc được số liệu các bảng này (KPI, lương, phân bổ chi phí
     tính theo người của mọi đơn vị — ẩn đi thì số ghi ra bị thiếu). Việc của chính mình (người thực hiện / kiểm tra) vẫn thấy.
   - 3 thủ tục TÍNH TOÁN đặt SESSION_CONTEXT('TinhToan') = 1 trong lúc chạy để thấy đủ dự án, xong bỏ: sp_DIEMTHANG_Tinh, sp_DUAN_PhanBoTT_Tinh,
     sp_DUAN_CanhBao_Tinh.
   - Sửa lỗi có sẵn ở sp_CL_CHAMNHANH_DongBoChuTri: người O2 / DND mở màn thì không thấy dự án + tài khoản HINOVA → thu hồi nhầm quyền chấm công
     «he-thong:chutri» của mọi chủ trì HINOVA. Nay chỉ thu hồi ở dự án người mở thấy được và thấy được tài khoản chủ trì.
   - Thông báo hệ thống gửi theo quyền chung: người nhận phải thuộc đơn vị của dự án.
   Không sửa dữ liệu nghiệp vụ. Idempotent. ĐÃ CHẠY: DEV 16/12 · PROD ✓ 16/12 (chủ dự án «Chuyển rồi áp»; trước đó chạy chuyen_5duan_o2_dnd_16-12.sql).
   ============================================================================ */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.pol_DaDonVi_DuAn_BoSung') IS NULL OR OBJECT_ID('dbo._bk_DINHNGHIA_duan_donvi_20261216') IS NULL
    THROW 51998, N'Chạy duan_theo_donvi_bosung_16-12.sql trước.', 1;
GO
INSERT dbo._bk_DINHNGHIA_duan_donvi_20261216 (Ten, DinhNghia, Luc)
    SELECT o.name, m.definition, GETDATE() FROM sys.sql_modules m JOIN sys.objects o ON o.object_id = m.object_id
    WHERE o.name IN ('sp_DIEMTHANG_Tinh', 'sp_DUAN_PhanBoTT_Tinh', 'sp_DUAN_CanhBao_Tinh', 'sp_CL_CHAMNHANH_DongBoChuTri', 'fn_DUAN_DuocThay')
      AND NOT EXISTS (SELECT 1 FROM dbo._bk_DINHNGHIA_duan_donvi_20261216 b WHERE b.Ten = o.name);
GO
/* ---------- 1. Hàm lọc mới (tên riêng, hàm cũ giữ nguyên cho vị từ chặn ghi + phục hồi) ---------- */
IF OBJECT_ID('dbo.fn_RLS_DuAn_DangChon') IS NULL EXEC (N'
CREATE FUNCTION dbo.fn_RLS_DuAn_DangChon(@DonViId uniqueidentifier)
RETURNS TABLE WITH SCHEMABINDING AS RETURN
    /* 16/12/2026 — dòng dự án: chỉ đơn vị đang chọn */
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N''UserId'') IS NULL OR @DonViId IS NULL OR CAST(SESSION_CONTEXT(N''TinhToan'') AS int) = 1
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
                    AND m.IsDangChon = 1 AND m.IsActived = 1 AND m.DonViId = @DonViId);');
IF OBJECT_ID('dbo.fn_RLS_DuAnCon_DangChon') IS NULL EXEC (N'
CREATE FUNCTION dbo.fn_RLS_DuAnCon_DangChon(@DuAnId uniqueidentifier)
RETURNS TABLE WITH SCHEMABINDING AS RETURN
    /* 16/12/2026 — bảng gắn dự án: dự án của đơn vị đang chọn; «xem tất cả» đọc đủ số liệu để tính KPI / lương / phân bổ */
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N''UserId'') IS NULL OR @DuAnId IS NULL OR @DuAnId = ''00000000-0000-0000-0000-000000000000'' OR CAST(SESSION_CONTEXT(N''TinhToan'') AS int) = 1
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
                    AND m.IsDangChon = 1 AND m.IsActived = 1 AND m.IsXemTatCa = 1)
       OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN p CROSS APPLY dbo.fn_RLS_DuAn_DangChon(p.DonViId) f WHERE p.Id = @DuAnId);');
IF OBJECT_ID('dbo.fn_RLS_CongViec_DangChon') IS NULL EXEC (N'
CREATE FUNCTION dbo.fn_RLS_CongViec_DangChon(@DonViId uniqueidentifier, @DuAnId uniqueidentifier, @NguoiThucHienId uniqueidentifier, @NguoiKiemTraId uniqueidentifier)
RETURNS TABLE WITH SCHEMABINDING AS RETURN
    /* 16/12/2026 — công việc: như fn_RLS_CongViec nhưng dự án phải của đơn vị đang chọn (bỏ phân công chéo); việc của mình vẫn thấy */
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N''UserId'') IS NULL OR @DonViId IS NULL
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
                    AND m.IsDangChon = 1 AND m.IsActived = 1 AND (m.DonViId = @DonViId OR m.IsXemTatCa = 1))
       OR @NguoiThucHienId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
       OR @NguoiKiemTraId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
       OR (@DuAnId IS NOT NULL AND @DuAnId <> ''00000000-0000-0000-0000-000000000000''
           AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN p CROSS APPLY dbo.fn_RLS_DuAn_DangChon(p.DonViId) f WHERE p.Id = @DuAnId));');
IF OBJECT_ID('dbo.fn_RLS_ConViec_DangChon') IS NULL EXEC (N'
CREATE FUNCTION dbo.fn_RLS_ConViec_DangChon(@Id uniqueidentifier)
RETURNS TABLE WITH SCHEMABINDING AS RETURN
    /* 16/12/2026 — dòng con của công việc: thấy khi thấy công việc */
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N''UserId'') IS NULL OR @Id IS NULL
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
                    AND m.IsDangChon = 1 AND m.IsActived = 1 AND m.IsXemTatCa = 1)
       OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC p CROSS APPLY dbo.fn_RLS_CongViec_DangChon(p.DonViId, p.DuAnId, p.NguoiThucHienId, p.NguoiKiemTraId) f WHERE p.Id = @Id);');
IF OBJECT_ID('dbo.fn_RLS_ConLoi_DangChon') IS NULL EXEC (N'
CREATE FUNCTION dbo.fn_RLS_ConLoi_DangChon(@Id uniqueidentifier)
RETURNS TABLE WITH SCHEMABINDING AS RETURN
    /* 16/12/2026 — tệp của lỗi: thấy khi thấy công việc có lỗi đó */
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N''UserId'') IS NULL OR @Id IS NULL
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
                    AND m.IsDangChon = 1 AND m.IsActived = 1 AND m.IsXemTatCa = 1)
       OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC p ON p.Id = l.CongViecId
                  CROSS APPLY dbo.fn_RLS_CongViec_DangChon(p.DonViId, p.DuAnId, p.NguoiThucHienId, p.NguoiKiemTraId) f WHERE l.Id = @Id);');
IF OBJECT_ID('dbo.fn_RLS_ConKeHoachCP_DangChon') IS NULL EXEC (N'
CREATE FUNCTION dbo.fn_RLS_ConKeHoachCP_DangChon(@Id uniqueidentifier)
RETURNS TABLE WITH SCHEMABINDING AS RETURN
    /* 16/12/2026 — dòng kế hoạch / ghi nhận chi phí: thấy khi thấy kế hoạch hoặc dự án của kế hoạch */
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N''UserId'') IS NULL OR @Id IS NULL
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
                    AND m.IsDangChon = 1 AND m.IsActived = 1 AND m.IsXemTatCa = 1)
       OR EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI p CROSS APPLY dbo.fn_RLS_DonVi(p.DonViId) f WHERE p.Id = @Id)
       OR EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI p CROSS APPLY dbo.fn_RLS_DuAnCon_DangChon(p.DuAnId) f WHERE p.Id = @Id);');
GO
/* ---------- 2. Đổi vị từ ĐỌC sang hàm mới (mỗi policy một lệnh, không có lúc nào hở) ---------- */
DECLARE @pol sysname, @s nvarchar(max);
DECLARE p CURSOR LOCAL STATIC FOR SELECT name FROM sys.security_policies WHERE name IN ('pol_DaDonVi', 'pol_DaDonVi_DuAn', 'pol_DaDonVi_DuAn_BoSung');
OPEN p; FETCH NEXT FROM p INTO @pol;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @s = NULL;
    SELECT @s = STRING_AGG(CAST(N'ALTER FILTER PREDICATE ' + REPLACE(SUBSTRING(x.d, 2, LEN(x.d) - 2), x.cu, x.moi) + N' ON dbo.' + QUOTENAME(OBJECT_NAME(x.t)) AS nvarchar(max)), N', ')
    FROM (SELECT sp.target_object_id t, sp.predicate_definition d, v.cu, v.moi
          FROM sys.security_predicates sp
          JOIN (VALUES (N'[fn_RLS_DuAn](', N'[fn_RLS_DuAnCon_DangChon]('), (N'[fn_RLS_CongViec](', N'[fn_RLS_CongViec_DangChon]('),
                       (N'[fn_RLS_BoSung_CongViec](', N'[fn_RLS_ConViec_DangChon]('), (N'[fn_RLS_BoSung_Loi](', N'[fn_RLS_ConLoi_DangChon]('),
                       (N'[fn_RLS_BoSung_KeHoachCP](', N'[fn_RLS_ConKeHoachCP_DangChon]('),
                       (N'[fn_RLS_DuAnGoc]([Id],[DonViId],[NguoiChuTriId])', N'[fn_RLS_DuAn_DangChon]([DonViId])')) v(cu, moi) ON CHARINDEX(v.cu, sp.predicate_definition) > 0
          WHERE sp.object_id = OBJECT_ID('dbo.' + @pol) AND sp.predicate_type_desc = 'FILTER') x;
    IF @s IS NOT NULL BEGIN SET @s = N'ALTER SECURITY POLICY dbo.' + QUOTENAME(@pol) + N' ' + @s + N';'; EXEC (@s); END
    FETCH NEXT FROM p INTO @pol;
END
CLOSE p; DEALLOCATE p;
GO
/* ---------- 3. Người nhận thông báo hệ thống: phải thuộc đơn vị của dự án ---------- */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_DuocThay(@TaiKhoanId uniqueidentifier, @DuAnId uniqueidentifier)
RETURNS TABLE
AS
RETURN
    /* 16/12/2026 — «tài khoản ở đơn vị nào chỉ thấy dự án đơn vị đó»: đơn vị của dự án là MỘT trong các đơn vị người nhận đang thuộc (không chỉ đơn vị đang chọn) */
    SELECT 1 AS ok
    WHERE @DuAnId IS NULL
       OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId
                    AND (d.DonViId IS NULL OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = @TaiKhoanId AND m.IsActived = 1 AND m.DonViId = d.DonViId)));
GO
/* ---------- 4. Thủ tục tính toán thấy đủ dự án trong lúc chạy ---------- */
DECLARE @sp sysname, @d nvarchar(max), @i int, @j int, @loi nvarchar(300);
DECLARE c CURSOR LOCAL STATIC FOR SELECT v.n FROM (VALUES (N'sp_DIEMTHANG_Tinh'), (N'sp_DUAN_PhanBoTT_Tinh'), (N'sp_DUAN_CanhBao_Tinh')) v(n);
OPEN c; FETCH NEXT FROM c INTO @sp;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @d = REPLACE(OBJECT_DEFINITION(OBJECT_ID('dbo.' + @sp)), NCHAR(13), N'');
    IF @d IS NOT NULL AND CHARINDEX(N'N''TinhToan''', @d) = 0
    BEGIN
        SET @i = CHARINDEX(N'SET NOCOUNT ON;', @d);
        SET @j = LEN(@d) - CHARINDEX(N'DNE', REVERSE(RTRIM(@d))) - 1;   -- vị trí chữ END cuối cùng
        IF @i = 0 OR SUBSTRING(@d, @j, 3) <> N'END' OR LEN(REPLACE(REPLACE(SUBSTRING(@d, @j + 3, 100), NCHAR(10), N''), N';', N'')) > 0
        BEGIN SET @loi = CONCAT(N'Không nhận ra đầu / cuối thủ tục ', @sp); THROW 51997, @loi, 1; END
        SET @d = STUFF(@d, @j, 0, N'    EXEC sys.sp_set_session_context N''TinhToan'', NULL;
');
        SET @d = STUFF(@d, @i, 15, N'SET NOCOUNT ON;
    EXEC sys.sp_set_session_context N''TinhToan'', 1;   -- 16/12/2026: tính toán phải thấy đủ dự án mọi đơn vị; bỏ ở cuối thủ tục');
        DECLARE @p int = PATINDEX(N'%CREATE%PROCEDURE%' + REPLACE(@sp, N'_', N'[_]') + N'%', @d), @q int;
        SET @q = CHARINDEX(N'PROCEDURE', @d, @p);
        WHILE CHARINDEX(N'CREATE', @d, @p + 1) BETWEEN 1 AND @q SET @p = CHARINDEX(N'CREATE', @d, @p + 1);
        SET @d = STUFF(@d, @p, @q - @p, N'CREATE OR ALTER ');
        EXEC (@d);
    END
    FETCH NEXT FROM c INTO @sp;
END
CLOSE c; DEALLOCATE c;
GO
DECLARE @d nvarchar(max) = REPLACE(OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CL_CHAMNHANH_DongBoChuTri')), NCHAR(13), N''),
        @cu nvarchar(max) = N'NOT EXISTS (SELECT 1 FROM @ct c WHERE c.DuAnId = q.DuAnId AND c.NhanSuId = q.NhanSuId);', @p int, @q int;
IF @d IS NOT NULL AND CHARINDEX(N'16/12/2026', @d) = 0
BEGIN
    IF CHARINDEX(@cu, @d) = 0 OR CHARINDEX(@cu, @d, CHARINDEX(@cu, @d) + 1) > 0 THROW 51996, N'sp_CL_CHAMNHANH_DongBoChuTri đã đổi — xem lại.', 1;
    SET @d = REPLACE(@d, @cu, REPLACE(@cu, N';', N'') + N'
      -- 16/12/2026: người mở ở đơn vị khác không thấy dự án / tài khoản chủ trì thì KHÔNG coi là hết chủ trì
      AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d0 WHERE d0.Id = q.DuAnId AND (d0.NguoiChuTriId IS NULL OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN t0 WHERE t0.Id = d0.NguoiChuTriId)));');
    SET @p = PATINDEX(N'%CREATE%PROCEDURE%sp[_]CL[_]CHAMNHANH[_]DongBoChuTri%', @d); SET @q = CHARINDEX(N'PROCEDURE', @d, @p);
    WHILE CHARINDEX(N'CREATE', @d, @p + 1) BETWEEN 1 AND @q SET @p = CHARINDEX(N'CREATE', @d, @p + 1);
    SET @d = STUFF(@d, @p, @q - @p, N'CREATE OR ALTER ');
    EXEC (@d);
END
GO
SELECT LEFT(predicate_definition, CHARINDEX('](', predicate_definition)) Ham, COUNT(*) SoBang FROM sys.security_predicates
WHERE predicate_type_desc = 'FILTER' AND (predicate_definition LIKE '%DangChon%' OR predicate_definition LIKE '%fn[_]RLS[_]DuAn%' OR predicate_definition LIKE '%BoSung%') GROUP BY LEFT(predicate_definition, CHARINDEX('](', predicate_definition));
SELECT o.name, LEFT(CONVERT(varchar(64), HASHBYTES('MD5', REPLACE(m.definition, CHAR(13), '')), 2), 8) md5, CASE WHEN m.definition LIKE '%''TinhToan''%' THEN 1 ELSE 0 END TinhToan
FROM sys.sql_modules m JOIN sys.objects o ON o.object_id = m.object_id
WHERE o.name LIKE '%[_]DangChon' OR o.name IN ('sp_DIEMTHANG_Tinh', 'sp_DUAN_PhanBoTT_Tinh', 'sp_DUAN_CanhBao_Tinh', 'sp_CL_CHAMNHANH_DongBoChuTri', 'fn_DUAN_DuocThay') ORDER BY 1;
GO
/* ===================== PHỤC HỒI (bỏ chú thích) — về đúng trước tệp này =====================
-- chạy lại mục 2 với bảng ánh xạ đảo chiều: [fn_RLS_DuAnCon_DangChon]( → [fn_RLS_DuAn]( ; [fn_RLS_CongViec_DangChon]( → [fn_RLS_CongViec]( ;
--   [fn_RLS_ConViec_DangChon]( → [fn_RLS_BoSung_CongViec]( ; [fn_RLS_ConLoi_DangChon]( → [fn_RLS_BoSung_Loi]( ; [fn_RLS_ConKeHoachCP_DangChon]( → [fn_RLS_BoSung_KeHoachCP]( ;
--   [fn_RLS_DuAn_DangChon]([DonViId]) → [fn_RLS_DuAnGoc]([Id],[DonViId],[NguoiChuTriId])
-- rồi chạy lại mục 2 của duan_theo_donvi_bosung_16-12.sql (fn_DUAN_DuocThay bản trước).
-- các thủ tục giữ nguyên được (vô hại); muốn bỏ thì lấy bản cũ ở _bk_DINHNGHIA_duan_donvi_20261216.
   ========================================================================================== */
