/* =====================================================================
   ĐA ĐƠN VỊ — CÁCH B, ĐỢT B4b (12/12/2026): LÔ CHUYỂN KHOẢN THEO ĐƠN VỊ CHI TRẢ
   Chủ dự án 12/12: «Làm lô chuyển khoản theo đơn vị trên DEV». Cần B3b (+ B3b-2) chạy trước.
   Trước: dòng chuyển khoản (HR_CHUYENKHOAN_DONG) đã theo đơn vị (B3a) nhưng bảng lô HR_CHUYENKHOAN_LO không có đơn vị
          → lô lập ở chế độ đơn vị phụ vẫn hiện tên ở đơn vị chính (0 dòng), và ngược lại.
   Nay:
   1. HR_CHUYENKHOAN_LO thêm DonViId (DEFAULT fn_HR_LUONG_DonViPhamVi(): đơn vị đang làm việc / đang chọn; «xem tất cả» = NULL dùng chung như cũ)
      + DonViPhu bit (DEFAULT 1 khi lập trong chế độ đơn vị phụ SESSION_CONTEXT('DonViTinh'), không thì 0). Lô cũ: NULL / 0 → hiện như cũ.
   2. Hàm fn_RLS_CkLo + đưa bảng lô vào pol_DaDonVi_Luong (lọc + chặn ghi AFTER INSERT / UPDATE):
      • chế độ đơn vị phụ (DonViTinh): chỉ lô đơn vị phụ của đúng đơn vị đó;
      • bình thường: lô thường như fn_RLS_DonVi (job, dùng chung, đơn vị mình, «xem tất cả»); lô đơn vị phụ chỉ tài khoản đang chọn đúng đơn vị đó
        (không «xem tất cả») — cùng quy tắc với dòng lương đơn vị phụ (fn_RLS_NhanSuDong).
   Không sửa 4 thủ tục chuyển khoản (giá trị mặc định tự gắn đơn vị). PHỤC HỒI: khối cuối tệp.
   Idempotent. Chạy: DEV 12/12/2026 ✓ (2 lần; thử: lô admin thường = dùng chung, lô lập ở chế độ Golf → DonViId Golf + DonViPhu 1, dòng cũng Golf; admin thường chỉ thấy lô chung, chế độ Golf chỉ lô Golf, nhidh4 (Golf) thấy cả hai, sontc (HINOVA) chỉ lô chung; sontc sửa lô Golf 0 dòng, chèn lô giả bị chặn, đổi lô chung thành lô Golf bị chặn; DEV chưa có lô nào nên trước = sau; dữ liệu thử đã dọn) · PROD 12/12/2026 ✓ (2 lần; PROD 0 lô nên không đổi dữ liệu; md5 fn_RLS_CkLo 9EF67386 + predicate + mặc định = DEV).
   ===================================================================== */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.fn_HR_DonViTinh') IS NULL THROW 52371, N'Chạy Đợt B3b trước.', 1;
GO
IF COL_LENGTH('dbo.HR_CHUYENKHOAN_LO', 'DonViId') IS NULL
BEGIN
    ALTER TABLE dbo.HR_CHUYENKHOAN_LO ADD DonViId uniqueidentifier NULL
        CONSTRAINT DF_HR_CHUYENKHOAN_LO_DonViId DEFAULT (dbo.fn_HR_LUONG_DonViPhamVi())
        CONSTRAINT FK_HR_CHUYENKHOAN_LO_DonViId REFERENCES dbo.DM_DONVI(Id);
END
IF COL_LENGTH('dbo.HR_CHUYENKHOAN_LO', 'DonViPhu') IS NULL
    ALTER TABLE dbo.HR_CHUYENKHOAN_LO ADD DonViPhu bit NOT NULL
        CONSTRAINT DF_HR_CHUYENKHOAN_LO_DonViPhu DEFAULT (CASE WHEN SESSION_CONTEXT(N'DonViTinh') IS NULL THEN 0 ELSE 1 END);
GO
IF OBJECT_ID('dbo.fn_RLS_CkLo') IS NULL
    EXEC (N'CREATE FUNCTION dbo.fn_RLS_CkLo(@DonViId uniqueidentifier, @DonViPhu bit)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    /* B4b: lô chuyển khoản theo đơn vị chi trả (xem dadonvi_B4b_lo_chuyenkhoan_donvi_12-12.sql) */
    SELECT 1 AS ok
    WHERE (SESSION_CONTEXT(N''DonViTinh'') IS NOT NULL
           AND @DonViPhu = 1 AND @DonViId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''DonViTinh'')))
       OR (SESSION_CONTEXT(N''DonViTinh'') IS NULL AND ISNULL(@DonViPhu, 0) = 0
           AND (SESSION_CONTEXT(N''UserId'') IS NULL OR @DonViId IS NULL
                OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m
                           WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
                             AND m.IsDangChon = 1 AND m.IsActived = 1 AND (m.DonViId = @DonViId OR m.IsXemTatCa = 1))))
       OR (SESSION_CONTEXT(N''DonViTinh'') IS NULL AND @DonViPhu = 1
           AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m
                       WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
                         AND m.IsDangChon = 1 AND m.IsActived = 1 AND ISNULL(m.IsXemTatCa, 0) = 0 AND m.DonViId = @DonViId));');
GO
IF NOT EXISTS (SELECT 1 FROM sys.security_predicates WHERE target_object_id = OBJECT_ID('dbo.HR_CHUYENKHOAN_LO'))
    ALTER SECURITY POLICY dbo.pol_DaDonVi_Luong
        ADD FILTER PREDICATE dbo.fn_RLS_CkLo(DonViId, DonViPhu) ON dbo.HR_CHUYENKHOAN_LO,
        ADD BLOCK PREDICATE dbo.fn_RLS_CkLo(DonViId, DonViPhu) ON dbo.HR_CHUYENKHOAN_LO AFTER INSERT,
        ADD BLOCK PREDICATE dbo.fn_RLS_CkLo(DonViId, DonViPhu) ON dbo.HR_CHUYENKHOAN_LO AFTER UPDATE;
GO
SELECT N'Lô chuyển khoản theo đơn vị' AS Muc,
       (SELECT COUNT(*) FROM sys.columns WHERE object_id = OBJECT_ID('dbo.HR_CHUYENKHOAN_LO') AND name IN ('DonViId', 'DonViPhu')) AS SoCot,
       (SELECT COUNT(*) FROM sys.security_predicates WHERE target_object_id = OBJECT_ID('dbo.HR_CHUYENKHOAN_LO')) AS SoPredicate;
GO
/* ===================== PHỤC HỒI (bỏ chú thích) =====================
ALTER SECURITY POLICY dbo.pol_DaDonVi_Luong
    DROP FILTER PREDICATE ON dbo.HR_CHUYENKHOAN_LO,
    DROP BLOCK PREDICATE ON dbo.HR_CHUYENKHOAN_LO AFTER INSERT,
    DROP BLOCK PREDICATE ON dbo.HR_CHUYENKHOAN_LO AFTER UPDATE;
DROP FUNCTION IF EXISTS dbo.fn_RLS_CkLo;
ALTER TABLE dbo.HR_CHUYENKHOAN_LO DROP CONSTRAINT DF_HR_CHUYENKHOAN_LO_DonViPhu, DF_HR_CHUYENKHOAN_LO_DonViId, FK_HR_CHUYENKHOAN_LO_DonViId;
ALTER TABLE dbo.HR_CHUYENKHOAN_LO DROP COLUMN DonViPhu, DonViId;
   ================================================================== */
