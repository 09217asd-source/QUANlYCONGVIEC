/* =====================================================================================================
   Phase 24 (01/12/2026) — @nhắc tên trong bình luận công việc (DUAN_QUANLYCONGVIEC_PHANHOI.NoiDungHtml)
   ĐÃ CHẠY PROD 01/12 (phiên chính chạy, SP giống hệt DEV). Đừng chạy lại nếu không đổi SP.
   Gửi thông báo theo đúng cơ chế sẵn có (chuông header): HETHONG_THONGBAO (Type = 1 như thông báo công việc)
   + THONGBAO_NGUOIDUNG (Is_Read = 0 để chuông đếm "chưa xem").
     - Người được @nhắc (Id lấy từ thẻ <span data-nhac="..."> trong NoiDungHtml): 1 thông báo "X nhắc bạn trong bình luận".
     - Người đang theo dõi việc (DUAN_CONGVIEC_THEODOI) chưa được nhắc: 1 thông báo "Bình luận mới".
     - Không gửi cho chính người viết; chỉ tài khoản đang hoạt động.
   ===================================================================================================== */
SET NOCOUNT ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_BinhLuan_ThongBao
    @iCongViecId uniqueidentifier,
    @iUserName   varchar(256),
    @iDsNhac     nvarchar(max) = NULL,    -- Id tài khoản được nhắc, cách nhau dấu phẩy
    @iNoiDung    nvarchar(max) = NULL     -- nội dung bình luận (đã bỏ thẻ HTML ở FE), cắt 500 ký tự
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier, @tenMe nvarchar(300), @tenViec nvarchar(500);
    SELECT @me = Id, @tenMe = LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    SELECT @tenViec = TenCongViec FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL OR @tenViec IS NULL BEGIN SELECT 0 SoNhac, 0 SoTheoDoi; RETURN; END
    SET @iNoiDung = LEFT(LTRIM(RTRIM(ISNULL(@iNoiDung, N''))), 500);

    DECLARE @nhac TABLE (Id uniqueidentifier PRIMARY KEY);
    INSERT INTO @nhac (Id)
    SELECT DISTINCT t.Id FROM STRING_SPLIT(ISNULL(@iDsNhac, N''), ',') s
    JOIN dbo.TAIKHOAN t ON t.Id = TRY_CONVERT(uniqueidentifier, LTRIM(RTRIM(s.value)))
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.Id <> @me;

    DECLARE @theoDoi TABLE (Id uniqueidentifier PRIMARY KEY);
    IF OBJECT_ID('dbo.DUAN_CONGVIEC_THEODOI', 'U') IS NOT NULL
        INSERT INTO @theoDoi (Id)
        -- SQL động để SP vẫn tạo được khi bảng theo dõi (phase28) chưa có
        EXEC sp_executesql N'SELECT DISTINCT td.TaiKhoanId FROM dbo.DUAN_CONGVIEC_THEODOI td JOIN dbo.TAIKHOAN t ON t.Id = td.TaiKhoanId
                WHERE td.CongViecId = @cv AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1',
            N'@cv uniqueidentifier', @cv = @iCongViecId;
    DELETE FROM @theoDoi WHERE Id = @me OR Id IN (SELECT Id FROM @nhac);

    DECLARE @soNhac int = (SELECT COUNT(*) FROM @nhac), @soTD int = (SELECT COUNT(*) FROM @theoDoi), @tb uniqueidentifier;
    BEGIN TRAN;
    IF @soNhac > 0
    BEGIN
        SET @tb = NEWID();
        INSERT INTO dbo.HETHONG_THONGBAO (Id, TieuDe, NoiDung, Type, NgayTao, NguoiTao, IsActived, IsDeleted)
        VALUES (@tb, LEFT(CONCAT(@tenMe, N' nhắc bạn trong bình luận: ', @tenViec), 500), @iNoiDung, 1, GETDATE(), @iUserName, 1, 0);
        INSERT INTO dbo.THONGBAO_NGUOIDUNG (Id, TaiKhoanId, ThongBaoId, Is_Read, Delivered_At)
        SELECT NEWID(), Id, @tb, 0, GETDATE() FROM @nhac;
    END
    IF @soTD > 0
    BEGIN
        SET @tb = NEWID();
        INSERT INTO dbo.HETHONG_THONGBAO (Id, TieuDe, NoiDung, Type, NgayTao, NguoiTao, IsActived, IsDeleted)
        VALUES (@tb, LEFT(CONCAT(N'Bình luận mới của ', @tenMe, N' trong việc bạn theo dõi: ', @tenViec), 500), @iNoiDung, 1, GETDATE(), @iUserName, 1, 0);
        INSERT INTO dbo.THONGBAO_NGUOIDUNG (Id, TaiKhoanId, ThongBaoId, Is_Read, Delivered_At)
        SELECT NEWID(), Id, @tb, 0, GETDATE() FROM @theoDoi;
    END
    COMMIT;
    SELECT @soNhac SoNhac, @soTD SoTheoDoi;
END
GO
