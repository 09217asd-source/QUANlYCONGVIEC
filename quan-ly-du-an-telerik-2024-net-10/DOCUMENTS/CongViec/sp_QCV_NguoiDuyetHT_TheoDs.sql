/* ĐÃ CHẠY PROD + DEV 01/12/2026 — sp_QCV_NguoiDuyetHT_TheoDs: người duyệt hoàn thành cho danh sách việc (cột "Người duyệt HT" màn Phân việc).
   Tách khỏi sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_V2: thư viện DATABASECONNECT (đọc kết quả SP danh sách) lỗi khi có thêm cột này
   → các tab có việc hoàn thành không ra dữ liệu. BE (QUANLYCONGVIECService) gọi SP này qua SqlConnection riêng rồi điền vào từng dòng.
   Thứ tự: người duyệt thực tế (DUYETHT) → người chuyển sang trạng thái 6 (LICHSU, có từ 30/11/2026) → người cập nhật cuối (IsDuyetHTSuyRa = 1).
   CREATE OR ALTER, chạy lại được. */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_NguoiDuyetHT_TheoDs
    @iIds NVARCHAR(MAX)   -- danh sách Id công việc, cách nhau dấu phẩy
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CV.Id AS CongViecId,
           COALESCE(NULLIF(LTRIM(RTRIM(ISNULL(DHT_TK.HoLot, N'') + N' ' + ISNULL(DHT_TK.Ten, N''))), N''),
                    NULLIF(LTRIM(RTRIM(ISNULL(SUA_TK.HoLot, N'') + N' ' + ISNULL(SUA_TK.Ten, N''))), N''), CV.NguoiSua) AS NguoiDuyetHT,
           CAST(CASE WHEN DHT_TK.Id IS NULL THEN 1 ELSE 0 END AS BIT) AS IsDuyetHTSuyRa
    FROM (SELECT DISTINCT TRY_CONVERT(uniqueidentifier, LTRIM(RTRIM(value))) AS Id FROM STRING_SPLIT(@iIds, ',')) X
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = X.Id AND CV.TrangThaiId = 6
    OUTER APPLY
    (
        SELECT TOP (1) Y.TaiKhoanId FROM
        (
            SELECT D.NguoiDuyetThucTeId AS TaiKhoanId, D.NgayDuyet AS Luc, 1 AS UuTien FROM dbo.DUAN_QUANLYCONGVIEC_DUYETHT D WHERE D.CongViecId = CV.Id AND D.NguoiDuyetThucTeId IS NOT NULL
            UNION ALL
            SELECT L.CreatedBy, L.CreatedDate, 2 FROM dbo.DUAN_QUANLYCONGVIEC_LICHSU L WHERE L.CongViecId = CV.Id AND L.TrangThaiMoi = 6 AND L.CreatedBy IS NOT NULL
        ) Y ORDER BY Y.UuTien, Y.Luc DESC
    ) DHT
    LEFT JOIN dbo.TAIKHOAN DHT_TK ON DHT_TK.Id = DHT.TaiKhoanId
    LEFT JOIN dbo.TAIKHOAN SUA_TK ON DHT.TaiKhoanId IS NULL AND SUA_TK.UserName = CV.NguoiSua AND ISNULL(SUA_TK.IsDeleted, 0) = 0
    WHERE X.Id IS NOT NULL;
END
GO
