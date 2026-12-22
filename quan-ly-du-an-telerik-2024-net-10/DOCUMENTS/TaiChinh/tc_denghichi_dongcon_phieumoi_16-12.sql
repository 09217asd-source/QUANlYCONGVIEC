/* 16/12/2026 — Đề nghị chi: cho ghi / đọc dòng con (khoản chi, chứng từ, thành phần) của phiếu CHƯA LƯU.
   Lỗi: form lập phiếu ghi khoản chi trước khi có dòng phiếu cha; pol_DaDonVi_4c (12/12) chặn vì «không thấy cha»
        → tài khoản không có «xem tất cả» không thêm được khoản chi vào phiếu mới, phiếu đi với 0 đ.
   Sửa: 5 hàm mới = hàm cũ + «chưa có dòng cha», gắn thay cho 8 bảng con của 3 loại phiếu (bảng lịch sử giữ hàm cũ). Có dòng cha rồi thì xét đơn vị y như cũ.
   Hàm cũ giữ nguyên (không xoá). Chạy lại được.
   Đã chạy: DEV + PROD 16/12/2026 (chủ dự án «Chạy PROD»; md5 5/5 hàm khớp). */
SET XACT_ABORT ON;
GO
IF OBJECT_ID('dbo.pol_DaDonVi_4c') IS NULL THROW 50001, N'Chưa có pol_DaDonVi_4c — không cần chạy tệp này.', 1;
GO
DECLARE @cha TABLE (Cha sysname, Ten sysname, Hoi nvarchar(300));
INSERT @cha VALUES
 ('DM_QUANLYTAMUNG','fn_RLS_ConPhieu_DM_QUANLYTAMUNG',N'[dbo].[fn_RLS_DonVi](p.[DonViId])'),
 ('DM_QUANLYTHANHTOANTAMUNG','fn_RLS_ConPhieu_DM_QUANLYTHANHTOANTAMUNG',N'[dbo].[fn_RLS_DonVi](p.[DonViId])'),
 ('DM_QUANLYDENGHITHANHTOAN','fn_RLS_ConPhieu_DM_QUANLYDENGHITHANHTOAN',N'[dbo].[fn_RLS_DonVi](p.[DonViId])'),
 ('DM_QUANLYTHANHTOANTAMUNG_CHITIET','fn_RLS_ConPhieu_DM_QUANLYTHANHTOANTAMUNG_CHITIET',N'[dbo].[fn_RLS_ConPhieu_DM_QUANLYTHANHTOANTAMUNG](p.[QuanLyThanhToanTamUngId])'),
 ('DM_QUANLYDENGHITHANHTOAN_CHITIET','fn_RLS_ConPhieu_DM_QUANLYDENGHITHANHTOAN_CHITIET',N'[dbo].[fn_RLS_ConPhieu_DM_QUANLYDENGHITHANHTOAN](p.[QuanLyDeNghiThanhToanId])');
DECLARE @s nvarchar(max), @c sysname, @t sysname, @h nvarchar(300);
DECLARE k CURSOR LOCAL FAST_FORWARD FOR SELECT Cha, Ten, Hoi FROM @cha WHERE OBJECT_ID('dbo.' + Ten) IS NULL ORDER BY LEN(Cha);
OPEN k; FETCH NEXT FROM k INTO @c, @t, @h;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @s = N'CREATE FUNCTION dbo.' + QUOTENAME(@t) + N'(@Id uniqueidentifier)
RETURNS TABLE WITH SCHEMABINDING AS RETURN
    /* 16/12/2026 — dòng con của ' + @c + N': thấy khi thấy dòng cha, hoặc dòng cha chưa được lưu (phiếu đang lập) */
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N''UserId'') IS NULL OR @Id IS NULL
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
                  AND m.IsDangChon = 1 AND m.IsActived = 1 AND m.IsXemTatCa = 1)
       OR EXISTS (SELECT 1 FROM dbo.' + QUOTENAME(@c) + N' p CROSS APPLY ' + @h + N' f WHERE p.Id = @Id)
       OR NOT EXISTS (SELECT 1 FROM dbo.' + QUOTENAME(@c) + N' c WHERE c.Id = @Id);';
    EXEC (@s);
    FETCH NEXT FROM k INTO @c, @t, @h;
END
CLOSE k; DEALLOCATE k;
GO
-- Gắn hàm mới: mọi điều kiện của pol_DaDonVi_4c đang dùng hàm cũ của 3 loại phiếu
DECLARE @s nvarchar(max) = N'';
SELECT @s = @s + CASE WHEN @s = N'' THEN N'' ELSE N',' END + N' ALTER ' + s.predicate_type_desc + N' PREDICATE '
    + REPLACE(SUBSTRING(s.predicate_definition, 2, LEN(s.predicate_definition) - 2), N'[fn_RLS_Cha_', N'[fn_RLS_ConPhieu_')
    + N' ON dbo.' + QUOTENAME(OBJECT_NAME(s.target_object_id)) + ISNULL(N' ' + s.operation_desc COLLATE DATABASE_DEFAULT, N'')
FROM sys.security_predicates s
WHERE s.object_id = OBJECT_ID('dbo.pol_DaDonVi_4c') AND OBJECT_NAME(s.target_object_id) NOT LIKE '%[_]LICHSU'
  AND (s.predicate_definition LIKE '%fn[_]RLS[_]Cha[_]DM[_]QUANLYTAMUNG]%' OR s.predicate_definition LIKE '%fn[_]RLS[_]Cha[_]DM[_]QUANLYTHANHTOANTAMUNG%'
    OR s.predicate_definition LIKE '%fn[_]RLS[_]Cha[_]DM[_]QUANLYDENGHITHANHTOAN%');
IF @s <> N'' BEGIN SET @s = N'ALTER SECURITY POLICY dbo.pol_DaDonVi_4c' + @s + N';'; EXEC (@s); END
GO
SELECT COUNT(*) AS SoDieuKienMoi FROM sys.security_predicates WHERE predicate_definition LIKE '%fn[_]RLS[_]ConPhieu[_]%';
GO
/* PHỤC HỒI: chạy lại khối «Gắn hàm mới» với REPLACE ngược ([fn_RLS_ConPhieu_ → [fn_RLS_Cha_) và điều kiện LIKE '%fn[_]RLS[_]ConPhieu[_]%',
   rồi DROP FUNCTION 5 hàm fn_RLS_ConPhieu_* (2 hàm …_CHITIET trước). */
