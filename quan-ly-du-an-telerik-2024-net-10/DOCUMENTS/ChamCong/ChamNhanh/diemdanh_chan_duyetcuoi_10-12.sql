/* 10/12/2026 (kiểm toàn bộ thao tác điểm danh — chủ dự án «kiểm tra lại toàn bộ thao tác»): 'dd-luu' chặn NGAY khi tháng của dự án đã DUYỆT CUỐI
   (CL_CHAMNHANH_CHOT.TrangThai = 1). Trước đây chỉ chặn gián tiếp trong sp_CL_CHAMNHANH_GhiCong → người CHƯA có dòng công vẫn chấm Vắng / Phép
   hoặc bị xoá điểm danh trong tháng đã duyệt cuối. Cùng thông báo 51390 như GhiCong. Idempotent (dấu DD-DUYETCUOI-1012).
   Cần chạy SAU diemdanh_xoa_sua_khonggioihan_10-12.sql.
   Đã chạy: DEV ✓ 10/12/2026 (md5 sp_CL_CHAMNHANH 526B173B60C0A1247BFCD9B07BD3D90C; thử: tháng duyệt cuối chặn Phép người không dòng công + Xoá, huỷ duyệt cuối thì ghi được) · PROD ✓ 10/12/2026 (chủ dự án «Chạy PROD»; md5 PROD = DEV 526B173B…; sao lưu _bk_sp_CL_CHAMNHANH_PROD_truoc_duyetcuoi_20261210.sql, md5 192575BD…) */
SET NOCOUNT ON;
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CL_CHAMNHANH'));
IF @d IS NULL THROW 51990, N'Chưa có sp_CL_CHAMNHANH.', 1;
IF CHARINDEX(N'DD-DUYETCUOI-1012', @d) > 0 BEGIN PRINT N'Đã có chặn duyệt cuối — bỏ qua.'; RETURN; END
DECLARE @neo NVARCHAR(200) = N'/* DD-XOA-1012: bỏ giới hạn 31 ngày — chặn bằng sổ chốt / duyệt cuối */';
IF (LEN(@d) - LEN(REPLACE(@d, @neo, N''))) / LEN(@neo) <> 1 THROW 51991, N'Không thấy đúng 1 dấu DD-XOA-1012 trong dd-luu (chạy diemdanh_xoa_sua_khonggioihan_10-12.sql trước).', 1;
SET @d = REPLACE(@d, @neo, @neo + N'
        IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1) AND TrangThai = 1)   /* DD-DUYETCUOI-1012 */
            THROW 51390, N''Tháng này của dự án đã DUYỆT CUỐI (đã ra chi phí) — muốn sửa điểm danh / công phải hủy duyệt cuối trước.'', 1;');
DECLARE @p INT = PATINDEX(N'%CREATE%PROC%', @d);
SET @d = STUFF(@d, @p, 6, N'ALTER');
EXEC (@d);
PRINT N'dd-luu đã chặn tháng duyệt cuối';
