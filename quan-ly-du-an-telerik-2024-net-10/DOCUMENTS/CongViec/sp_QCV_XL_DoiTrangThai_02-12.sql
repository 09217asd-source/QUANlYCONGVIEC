/* 02/12/2026 — Chọn trạng thái NGAY TRÊN DANH SÁCH (Phân việc), theo đúng luật PopupDetail (renderTrangThaiCheckboxes / TrangThaiId_Change):
   - CHỈ người đang được chuyển xử lý (AssignTo) mới đổi; việc đã xác nhận; không chọn 1 khi đã xác nhận.
   - Người thực hiện chỉ chọn qua lại «Đã phân công» (2) ↔ «Đang thực hiện» (3);
     4/5 do hệ thống xác định (đi qua sp_QCV_XL_TrinhDuyet), 6 do người duyệt (Duyệt hoàn thành), 7/8 là vòng lỗi kiểm thử.
   - 3 → 2 không cho khi đã có chi tiết Hoàn thành (đã bắt đầu làm thật).
   - 2 → 3 ghi ThucTeTuNgay nếu trống. Ghi lịch sử [TRANGTHAI].
   CREATE OR ALTER, chạy lại được. Tạo y hệt trên PROD và DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_XL_DoiTrangThai
    @iUserName varchar(256), @iCongViecId uniqueidentifier, @iTrangThaiId int
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tt int, @at uniqueidentifier, @xn bit, @nth uniqueidentifier, @kt uniqueidentifier, @co bit;
    SELECT @tt = TrangThaiId, @at = AssignTo, @xn = ISNULL(IsXacNhan, 0), @nth = NguoiThucHienId, @kt = NguoiKiemTraId, @co = 1
    FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
    IF @co IS NULL THROW 50421, N'Không tìm thấy công việc.', 1;
    IF @me IS NULL OR ISNULL(@at, '00000000-0000-0000-0000-000000000000') <> @me THROW 50422, N'Chỉ người đang được chuyển xử lý (AssignTo) mới đổi trạng thái việc này.', 1;
    IF @xn = 0 THROW 50423, N'Công việc chưa được xác nhận — cần duyệt việc trước.', 1;
    IF @tt = 6 THROW 50424, N'Công việc đã hoàn thành.', 1;
    IF @tt IN (4, 5) THROW 50425, N'Công việc đang chờ duyệt — người duyệt sẽ duyệt hoặc trả lại.', 1;
    IF @tt IN (7, 8) THROW 50426, N'Công việc đang trong vòng xử lý lỗi kiểm thử — xử lý ở phần Kiểm thử.', 1;
    IF @iTrangThaiId IN (4, 5) THROW 50427, N'Chờ duyệt do hệ thống xác định — dùng «Trình duyệt».', 1;
    IF @iTrangThaiId = 6 THROW 50428, N'Người thực hiện không tự chọn Hoàn thành — dùng «Trình duyệt» để người duyệt duyệt.', 1;
    IF @iTrangThaiId NOT IN (2, 3) THROW 50429, N'Trạng thái không hợp lệ.', 1;
    IF @iTrangThaiId = @tt BEGIN SELECT CAST(1 AS bit) Ok, @tt TrangThaiId; RETURN; END
    IF @iTrangThaiId = 2 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE CongViecId = @iCongViecId AND ISNULL(IsDeleted, 0) = 0 AND TrangThaiId = 6)
        THROW 50430, N'Đã có chi tiết hoàn thành — không quay về «Đã phân công».', 1;
    BEGIN TRAN;
    UPDATE dbo.DUAN_QUANLYCONGVIEC
    SET TrangThaiId = @iTrangThaiId, ThucTeTuNgay = CASE WHEN @iTrangThaiId = 3 THEN ISNULL(ThucTeTuNgay, GETDATE()) ELSE ThucTeTuNgay END,
        NgaySua = GETDATE(), NguoiSua = @iUserName
    WHERE Id = @iCongViecId;
    INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NguoiKiemTraId, NoiDung, CreatedBy, CreatedDate)
    VALUES (NEWID(), @iCongViecId, @tt, @iTrangThaiId, @nth, @kt, CONCAT(N'[TRANGTHAI] Chuyển trạng thái ', @tt, N' → ', @iTrangThaiId, N' (chọn trên danh sách) bởi ', @iUserName, N'.'), @me, GETDATE());
    COMMIT;
    SELECT CAST(1 AS bit) Ok, @iTrangThaiId TrangThaiId;
END
GO
