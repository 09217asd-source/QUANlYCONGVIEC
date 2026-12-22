/* =====================================================================================================================
   PHÂN CÔNG DỰ ÁN — NGƯỜI QUẢN LÝ CHẤM CÔNG / ĐỐI TÁC: «CHỈ CẦN CÓ TÊN LÀ THÊM ĐƯỢC» (09/12/2026)
   Chủ dự án: «những đối tượng này trong ThongTinNhanSu. Chỉ cần có tên là thêm vào được rồi.
               Thêm kiểu tìm và thêm check chọn nhân sự dự án».
   · sp_CL_CHAMNHANH  (pq-cap): bỏ chặn 51375 «Hồ sơ chưa đủ thông tin» — người có trong THONGTINNHANSU (chưa xoá) là giao được.
     Giữ nguyên: quyền phân công (ceo / quản trị / duyệt cuối dự án), duyệt cuối (bit 8) vẫn chỉ có tác dụng với người có tài khoản.
     pq-tim / pq-ds vẫn trả ThieuTTNS để FE gắn nhãn «thiếu …» (không chặn).
   · sp_DUAN_DOITAC   (gan): bỏ chặn 51416 «cần đủ SĐT và CCCD». Mã QR cá nhân vẫn cấp; khi quét, máy chủ vẫn đòi SĐT + 4 số cuối CCCD
     (51404 «Hồ sơ chưa đủ SĐT / CCCD») → đối tác chỉ XEM được sau khi bổ sung hồ sơ. FE ghi rõ «chưa xem qua QR được».
   · Vá bằng REPLACE trên định nghĩa đang chạy, dấu «09/12 CHICANTEN» → chạy lại không vá lần hai (idempotent). Không đổi tham số, không đổi dữ liệu.
   · KHÔNG đụng các nhánh khác của sp_CL_CHAMNHANH (đang có phiên riêng khôi phục nhánh uq-* / the-han … bị mất 08/12) —
     dấu CHICANTEN chỉ đổi đúng 1 dòng, khôi phục sau đó phải giữ lại dòng này.
   Đã chạy: DEV 09/12/2026 ✓ · PROD 09/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 DEV = PROD: sp_CL_CHAMNHANH DF00F7A4…, sp_DUAN_DOITAC 9253861F…).
   PHỤC HỒI: EXEC lại DinhNghia trong dbo._bk_SP_CHICANTEN_20261209 (đổi CREATE → ALTER).
   ===================================================================================================================== */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_SP_CHICANTEN_20261209') IS NULL
    SELECT o.name AS Ten, OBJECT_DEFINITION(o.object_id) AS DinhNghia, GETDATE() AS NgaySaoLuu
    INTO dbo._bk_SP_CHICANTEN_20261209 FROM sys.objects o WHERE o.name IN ('sp_CL_CHAMNHANH', 'sp_DUAN_DOITAC');
GO
/* ---------- 1) sp_CL_CHAMNHANH pq-cap: thiếu hồ sơ không chặn ---------- */
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CL_CHAMNHANH'));
IF CHARINDEX(N'09/12 CHICANTEN', @d) = 0
BEGIN
    DECLARE @neo NVARCHAR(200) = N'IF @thieuP <> N'''' BEGIN';
    IF (LEN(@d) - LEN(REPLACE(@d, @neo, N''))) / LEN(@neo) <> 1
        THROW 51990, N'sp_CL_CHAMNHANH: không thấy đúng 1 điểm vá (IF @thieuP) — định nghĩa đã đổi, kiểm tra lại.', 1;
    SET @d = REPLACE(@d, @neo, N'IF 1 = 0 /* 09/12 CHICANTEN: chỉ cần có tên trong Thông tin nhân sự — thiếu hồ sơ không chặn, FE gắn nhãn */ AND @thieuP <> N'''' BEGIN');
    DECLARE @p INT = CHARINDEX(N'PROCEDURE dbo.sp_CL_CHAMNHANH', @d);
    DECLARE @c INT = @p - CHARINDEX(REVERSE(N'CREATE'), REVERSE(LEFT(@d, @p - 1))) - LEN(N'CREATE') + 1;
    SET @d = STUFF(@d, @c, @p - @c, N'ALTER ');
    EXEC (@d);
    PRINT N'Đã vá sp_CL_CHAMNHANH (CHICANTEN)';
END
ELSE PRINT N'sp_CL_CHAMNHANH đã có CHICANTEN — bỏ qua';
GO
/* ---------- 2) sp_DUAN_DOITAC gan: thiếu SĐT / CCCD không chặn ---------- */
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_DUAN_DOITAC'));
IF CHARINDEX(N'09/12 CHICANTEN', @d) = 0
BEGIN
    DECLARE @neo NVARCHAR(400) = N'IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @NsId AND (LEN(ISNULL(SoDienThoai, N'''')) < 9 OR LEN(ISNULL(CCCD, N'''')) < 9))';
    IF (LEN(@d) - LEN(REPLACE(@d, @neo, N''))) / LEN(@neo) <> 1
        THROW 51990, N'sp_DUAN_DOITAC: không thấy đúng 1 điểm vá (chặn 51416) — định nghĩa đã đổi, kiểm tra lại.', 1;
    SET @d = REPLACE(@d, @neo, N'IF 1 = 0 /* 09/12 CHICANTEN: chỉ cần có tên — thiếu SĐT/CCCD vẫn gán, quét QR mới đòi xác minh (51404) */ AND ' + SUBSTRING(@neo, 4, 400));
    DECLARE @p INT = CHARINDEX(N'PROCEDURE dbo.sp_DUAN_DOITAC', @d);
    DECLARE @c INT = @p - CHARINDEX(REVERSE(N'CREATE'), REVERSE(LEFT(@d, @p - 1))) - LEN(N'CREATE') + 1;
    SET @d = STUFF(@d, @c, @p - @c, N'ALTER ');
    EXEC (@d);
    PRINT N'Đã vá sp_DUAN_DOITAC (CHICANTEN)';
END
ELSE PRINT N'sp_DUAN_DOITAC đã có CHICANTEN — bỏ qua';
GO
