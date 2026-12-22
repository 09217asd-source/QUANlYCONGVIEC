/* 16/12/2026 — «Đồng bộ sản lượng» TỰ ĐỘNG HOÀN TOÀN (chủ dự án: «tự động đồng bộ thời gian thực, không cần hỏi. Những chức năng quản trị để xem log thôi»).
   CL_SLLT_NGUON.TuDong = 1 (mặc định): mỗi lượt, ô trước đây phải chờ người quyết định được ghi luôn theo số hệ thống nguồn:
     · XUNGDOT (bảng công có số nhập tay khác) → lấy số nguồn; số cũ giữ trong lịch sử (CL_SLLT_GHI + CL_CHAMCONG_O_LS + CL_SLLT_O_LS), hoàn tác được.
     · MAT (nguồn không còn số) → đưa về số nguồn (0), có lịch sử.  · CHODUYET (việc trả tiền theo sản lượng) → ghi luôn.
   VẪN KHÔNG GHI (toàn vẹn dữ liệu): KHOA (tháng đã chi / đã duyệt cuối / dòng đã chốt), nguồn chia đều cho cả tổ (≥ 5 người cùng một bộ số),
     số việc cùng công đoạn lớn hơn số nguồn, GIUTAY / HOANTAC do người quản lý đã chọn trước đây.
   Nhịp hỏi nguồn 15 giây (mức thấp nhất BE cho phép). Gọi trong sp_CL_SLLT_TuGhep (đầu mỗi lượt). Tắt: TuDong = 0.
   DEV: đã chạy 16/12 · PROD: đã chạy 16/12. */
SET NOCOUNT ON;
GO
IF COL_LENGTH('dbo.CL_SLLT_NGUON', 'TuDong') IS NULL
    ALTER TABLE dbo.CL_SLLT_NGUON ADD TuDong BIT NOT NULL CONSTRAINT DF_CL_SLLT_N_TuDong DEFAULT 1;
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_SLLT_TuDongGhi @NguonId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.CL_SLLT_NGUON WHERE Id = @NguonId AND IsDeleted = 0 AND TuDong = 1 AND CheDo = 'GHITHANG') RETURN;
    DECLARE @Ids NVARCHAR(MAX) = (SELECT N'[' + STRING_AGG(CAST(o.Id AS NVARCHAR(MAX)), N',') + N']' FROM dbo.CL_SLLT_O o
        WHERE o.NguonId = @NguonId AND (o.TrangThai IN ('XUNGDOT', 'MAT') OR (o.TrangThai = 'CHODUYET' AND ISNULL(o.LyDo, N'') NOT LIKE N'%nguồn chia đều%'))
          AND NOT (o.TrangThai = 'XUNGDOT' AND ISNULL(o.LyDo, N'') LIKE N'Số đã nhập ở việc cùng công đoạn lớn hơn%'));
    IF @Ids IS NULL RETURN;
    DECLARE @g INT, @l INT, @n BIGINT;
    BEGIN TRY
        EXEC dbo.sp_CL_SLLT_Ghi @NguonId = @NguonId, @Nguoi = N'tudong:lienthong', @Ids = @Ids, @Ep = 1, @Loai = 'TUDONG', @Tra = 0, @oGhi = @g OUTPUT, @oLoi = @l OUTPUT, @oLan = @n OUTPUT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        INSERT dbo.CL_SLLT_LAN (NguonId, Loai, Nguoi, GhiChu) VALUES (@NguonId, 'LOI', 'tudong:lienthong', LEFT(N'Tự ghi số khác bảng công: ' + ERROR_MESSAGE(), 500));
    END CATCH;
END;
GO
UPDATE dbo.CL_SLLT_NGUON SET NhipGiay = 15 WHERE IsDeleted = 0 AND NhipGiay > 15 AND TuDong = 1;
GO
