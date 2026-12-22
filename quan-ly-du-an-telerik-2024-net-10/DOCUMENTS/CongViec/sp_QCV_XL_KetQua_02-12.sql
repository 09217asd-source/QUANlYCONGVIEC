/* 02/12/2026 — Sửa «Kết quả công việc» NGAY TRÊN DANH SÁCH (Phân việc), như ô Kết quả của PopupDetail.
   CHỈ người đang được chuyển xử lý (AssignTo) mới sửa; việc chưa hoàn thành. Ghi đè toàn bộ nội dung, lưu bản cũ vào lịch sử [KETQUA].
   CREATE OR ALTER, chạy lại được. Tạo y hệt trên PROD và DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_XL_KetQua
    @iUserName varchar(256), @iCongViecId uniqueidentifier, @iKetQua nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tt int, @at uniqueidentifier, @nth uniqueidentifier, @kt uniqueidentifier, @cu nvarchar(max), @co bit;
    SELECT @tt = TrangThaiId, @at = AssignTo, @nth = NguoiThucHienId, @kt = NguoiKiemTraId, @cu = KetQuaCongViec, @co = 1
    FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
    IF @co IS NULL THROW 50451, N'Không tìm thấy công việc.', 1;
    IF @me IS NULL OR ISNULL(@at, '00000000-0000-0000-0000-000000000000') <> @me THROW 50452, N'Chỉ người đang được chuyển xử lý (AssignTo) mới sửa kết quả việc này.', 1;
    IF @tt = 6 THROW 50453, N'Công việc đã hoàn thành — không sửa kết quả.', 1;
    SET @iKetQua = NULLIF(LTRIM(RTRIM(@iKetQua)), N'');
    IF ISNULL(@iKetQua, N'') = ISNULL(@cu, N'') BEGIN SELECT CAST(1 AS bit) Ok; RETURN; END
    BEGIN TRAN;
    UPDATE dbo.DUAN_QUANLYCONGVIEC SET KetQuaCongViec = @iKetQua, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @iCongViecId;
    INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NguoiKiemTraId, NoiDung, CreatedBy, CreatedDate)
    VALUES (NEWID(), @iCongViecId, @tt, @tt, @nth, @kt,
            CONCAT(N'[KETQUA] Cập nhật kết quả công việc (trên danh sách) bởi ', @iUserName, N'. Bản trước: ', LEFT(ISNULL(@cu, N'(trống)'), 1500)), @me, GETDATE());
    COMMIT;
    SELECT CAST(1 AS bit) Ok;
END
GO
