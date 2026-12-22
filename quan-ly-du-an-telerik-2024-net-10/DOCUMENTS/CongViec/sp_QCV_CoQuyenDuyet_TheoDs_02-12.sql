/* 02/12/2026 — sp_QCV_CoQuyenDuyet_TheoDs: cờ «người đăng nhập có quyền duyệt» cho danh sách việc (màn Phân việc — nút Duyệt ngay trên dòng).
   Dùng ĐÚNG hàm của máy chủ dbo.fn_QCV_CoQuyenDuyet (ceo · người duyệt được chọn/mặc định · quản lý của người thực hiện; khác người thực hiện).
   BE (QUANLYCONGVIECService.GetListPhanViec) gọi qua SqlConnection riêng như sp_QCV_NguoiDuyetHT_TheoDs rồi điền vào dòng (CoQuyenDuyet).
   Chỉ đọc. CREATE OR ALTER, chạy lại được. Tạo y hệt trên PROD và DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_CoQuyenDuyet_TheoDs
    @iIds NVARCHAR(MAX),          -- danh sách Id công việc, cách nhau dấu phẩy
    @iUserName VARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    -- 02/12/2026 lượt 2: thêm SanSangHT = đủ điều kiện DUYỆT HOÀN THÀNH NHANH (nút trên cột thao tác) — cùng điều kiện sp_QCV_DUYETHT_DuyetNhanh:
    --   AssignTo = tôi, có quyền duyệt (fn_QCV_CoQuyenDuyet), đã sẵn sàng (fn_QCV_TinhTrangDuyet.ChuaSanSang IS NULL). Cột cũ giữ nguyên.
    SELECT CV.Id AS CongViecId, Q.CoQuyenDuyet,
           CAST(CASE WHEN Q.CoQuyenDuyet = 1 AND CV.AssignTo = @me AND ISNULL(CV.NguoiThucHienId, '00000000-0000-0000-0000-000000000000') <> @me
                      AND T.ChuaSanSang IS NULL
                      AND (K.GioConLai IS NULL OR T.GioMacDinh <= K.GioConLai)   -- như sp_QCV_DUYETHT_DuyetNhanh: giờ duyệt mặc định không vượt giờ khoán còn lại
                 THEN 1 ELSE 0 END AS bit) AS SanSangHT
    FROM (SELECT DISTINCT TRY_CONVERT(uniqueidentifier, LTRIM(RTRIM(value))) AS Id FROM STRING_SPLIT(@iIds, ',')) X
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = X.Id AND ISNULL(CV.IsDeleted, 0) = 0 AND CV.TrangThaiId <> 6
    CROSS APPLY (SELECT dbo.fn_QCV_CoQuyenDuyet(CV.Id, @iUserName) AS CoQuyenDuyet) Q
    OUTER APPLY (SELECT TOP 1 ChuaSanSang,
                        CAST(ROUND(CASE WHEN TongGio * 0.1 < 0.25 THEN 0.25 WHEN TongGio * 0.1 > 2 THEN 2 ELSE TongGio * 0.1 END * 4, 0) / 4 AS decimal(6, 2)) AS GioMacDinh
                 FROM dbo.fn_QCV_TinhTrangDuyet(CV.Id)) T
    OUTER APPLY (SELECT TOP 1 GioConLai FROM dbo.fn_QCV_GioKhoan(CV.Id)) K
    WHERE X.Id IS NOT NULL;
END
