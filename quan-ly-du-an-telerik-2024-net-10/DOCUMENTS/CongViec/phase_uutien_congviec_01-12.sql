/* ĐÃ CHẠY DEV + PROD 01/12/2026 — MỨC ƯU TIÊN công việc (Base Wework / AMIS / ClickUp / Jira "Priority")
   1) Cột DUAN_QUANLYCONGVIEC.MucUuTien TINYINT NULL: 1 = Bình thường (mặc định khi NULL), 2 = Trung bình, 3 = Cao. Chỉ THÊM cột, không sửa dữ liệu cũ.
   2) sp_QCV_DatUuTien: đặt mức ưu tiên — quyền như "chuyển/dời" của Xử lý công việc (quản trị, người tạo, chủ trì dự án, quản lý người thực hiện,
      người thực hiện, AssignTo); việc đã hoàn thành không đổi; ghi lịch sử [UUTIEN] vào DUAN_QUANLYCONGVIEC_LICHSU.
   3) Danh sách (sp_..._Paging_V3) trả cột Priority = ISNULL(MucUuTien, 1) và lọc nhanh 'uutien' (chưa xong, ưu tiên Cao);
      số trên ô lọc: sp_QCV_PhanViec_DemNhanh (cột UuTien) — 2 SP này sửa ở file riêng của chúng. */
IF COL_LENGTH('dbo.DUAN_QUANLYCONGVIEC', 'MucUuTien') IS NULL
    ALTER TABLE dbo.DUAN_QUANLYCONGVIEC ADD MucUuTien TINYINT NULL;
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DatUuTien @iUserName varchar(256), @iCongViecId uniqueidentifier, @iMuc tinyint
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 50311, N'Không xác định được tài khoản.', 1;
    IF @iMuc NOT IN (1, 2, 3) THROW 50312, N'Mức ưu tiên không hợp lệ (1 Bình thường, 2 Trung bình, 3 Cao).', 1;
    DECLARE @qt bit = dbo.fn_QCV_LaQuanTri(@iUserName), @tt int, @cu tinyint, @duoc bit = 0;
    SELECT @tt = CV.TrangThaiId, @cu = ISNULL(CV.MucUuTien, 1),
           @duoc = CASE WHEN @qt = 1 OR CV.NguoiTao = @iUserName OR DA.NguoiChuTriId = @me OR NTH.NguoiQuanLyId = @me OR CV.NguoiThucHienId = @me OR CV.AssignTo = @me
                         OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY Q WHERE Q.NguoiQuanLyId = @me AND Q.TaiKhoanId = CV.NguoiThucHienId AND ISNULL(Q.IsDeleted, 0) = 0) THEN 1 ELSE 0 END
    FROM dbo.DUAN_QUANLYCONGVIEC CV
    LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
    LEFT JOIN dbo.TAIKHOAN NTH ON NTH.Id = CV.NguoiThucHienId
    WHERE CV.Id = @iCongViecId AND ISNULL(CV.IsDeleted, 0) = 0;
    IF @tt IS NULL THROW 50313, N'Không tìm thấy công việc.', 1;
    IF @tt = 6 THROW 50314, N'Việc đã hoàn thành — không đổi mức ưu tiên.', 1;
    IF @duoc = 0 THROW 50315, N'Bạn không có quyền đổi mức ưu tiên của việc này.', 1;
    DECLARE @ten nvarchar(20) = CASE @iMuc WHEN 3 THEN N'Cao' WHEN 2 THEN N'Trung bình' ELSE N'Bình thường' END;
    IF @cu <> @iMuc
    BEGIN
        UPDATE dbo.DUAN_QUANLYCONGVIEC SET MucUuTien = @iMuc, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @iCongViecId;
        INSERT dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NoiDung, CreatedBy)
        SELECT NEWID(), @iCongViecId, TrangThaiId, TrangThaiId, NguoiThucHienId,
               N'[UUTIEN] Đổi mức ưu tiên: ' + CASE @cu WHEN 3 THEN N'Cao' WHEN 2 THEN N'Trung bình' ELSE N'Bình thường' END + N' → ' + @ten + N', bởi ' + @iUserName + N'.', @me
        FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId;
    END
    SELECT CAST(1 AS bit) Ok, CAST(@iMuc AS int) Muc, N'Mức ưu tiên: ' + @ten ThongBao;
END
GO
