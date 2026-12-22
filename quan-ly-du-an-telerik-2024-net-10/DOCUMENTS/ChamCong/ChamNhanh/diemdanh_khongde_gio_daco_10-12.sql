/* 10/12/2026 — ĐIỂM DANH KHÔNG GHI ĐÈ GIỜ ĐÃ CÓ (chủ dự án chọn phương án (a): dòng đã có giờ thì giữ nguyên)
   Lỗi: sp_CL_CHAMNHANH lệnh 'dd-luu' — điều kiện chặn
        AND ISNULL(v.TGian, 0) > 0 AND NOT (@cuD IN ('CM', 'NN') AND v.CongViecId = @cvD)
   Người CHƯA điểm danh trong ngày có @cuD = NULL → «NULL IN (...)» = UNKNOWN → NOT(UNKNOWN AND đúng) = UNKNOWN
   → dòng đã có giờ cùng công việc mặc định bị loại khỏi phép kiểm → tưởng chưa có giờ → sp_CL_CHAMNHANH_GhiCong ghi 8 giờ đè 4 giờ
   (và GhiCong không ghi CL_CHAMCONG_O_LS → mất dấu, không phục hồi được). Tái hiện trên DEV 10/12: Phạm Xuân Hoàng 4 → 8 giờ.
   Sửa: ISNULL(@cuD, '') — chỉ một chỗ, giữ nguyên phần còn lại của thủ tục (đọc OBJECT_DEFINITION hiện có rồi thay).
   IDEMPOTENT: không thấy đoạn cũ thì không làm gì (đã sửa / bản khác) và báo.
   Đã chạy: DEV 10/12/2026 · PROD ✓ 10/12/2026 (chủ dự án «Chạy PROD»; md5 PROD = DEV = 88344A87377863119629BD49E9001685; sao lưu ChamCong/ChamNhanh/_bk_sp_CL_CHAMNHANH_PROD_20261210.sql)
*/
SET NOCOUNT ON;
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CL_CHAMNHANH'));
DECLARE @cu NVARCHAR(200) = N'AND NOT (@cuD IN (''CM'', ''NN'') AND v.CongViecId = @cvD))';
DECLARE @moi NVARCHAR(200) = N'AND NOT (ISNULL(@cuD, '''') IN (''CM'', ''NN'') AND v.CongViecId = @cvD))';
IF @d IS NULL THROW 51990, N'Không thấy dbo.sp_CL_CHAMNHANH.', 1;
IF (LEN(@d) - LEN(REPLACE(@d, @cu, N''))) / LEN(@cu) = 1
BEGIN
    SET @d = REPLACE(@d, @cu, @moi);
    -- CREATE → ALTER (phần đầu định nghĩa có thể có ghi chú; chỉ thay lần xuất hiện đầu tiên của từ khoá CREATE ... PROCEDURE)
    DECLARE @p INT = PATINDEX(N'%CREATE%PROCEDURE%', @d);
    DECLARE @q INT = CHARINDEX(N'PROCEDURE', @d, @p);
    SET @d = STUFF(@d, @p, @q - @p, N'ALTER ');
    EXEC (@d);
    PRINT N'Đã sửa sp_CL_CHAMNHANH: điểm danh không ghi đè giờ đã có.';
END
ELSE IF CHARINDEX(@moi, @d) > 0 PRINT N'Đã sửa từ trước — bỏ qua.';
ELSE THROW 51991, N'Không thấy đúng 1 đoạn cũ trong sp_CL_CHAMNHANH — dừng, kiểm tay.', 1;
GO
