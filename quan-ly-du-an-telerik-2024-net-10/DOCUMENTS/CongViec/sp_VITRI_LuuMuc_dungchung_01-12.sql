/* ĐÃ CHẠY PROD + DEV 01/12/2026 — sp_VITRI_LuuMuc: vị trí đơn vị/công ty ai cũng cập nhật được (màn Danh mục › Vị trí bản đồ). Bản trước: _saoluu_sp_VITRI_LuuMuc_truoc_01-12.sql */
/* Lưu/xoá toạ độ một địa điểm. CONGTY: ai cũng cập nhật, xoá chỉ CEO/quản trị (01/12/2026); NHA: của chính mình; KHACHHANG/DUAN: kiểm quyền ở FE (quyền sửa Quản lý công việc). */
CREATE OR ALTER PROCEDURE dbo.sp_VITRI_LuuMuc
    @iUserName varchar(256), @iLoai varchar(10), @iRefId uniqueidentifier, @iLAT decimal(12, 8) = NULL, @iLON decimal(12, 8) = NULL,
    @iDiaChi nvarchar(500) = NULL, @iBanKinhM int = NULL, @iXoa bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 50051, N'Không xác định được tài khoản.', 1;
    IF @iLoai NOT IN ('CONGTY', 'KHACHHANG', 'DUAN', 'NHA') THROW 50052, N'Loại vị trí không hợp lệ.', 1;
    -- 01/12/2026: vị trí CÔNG TY / ĐƠN VỊ dùng chung — ai cũng ĐẶT / CẬP NHẬT được (người sửa cuối lưu ở NguoiSua/NgaySua); XOÁ vẫn chỉ CEO/quản trị.
    IF @iLoai = 'CONGTY' AND ISNULL(@iXoa, 0) = 1 AND dbo.fn_QCV_LaQuanTri(@iUserName) = 0 THROW 50053, N'Chỉ CEO hoặc quản trị được xoá vị trí công ty; bạn có thể cập nhật lại vị trí.', 1;
    IF @iLoai = 'NHA' SET @iRefId = @me;
    IF ISNULL(@iXoa, 0) = 0 AND (@iLAT IS NULL OR @iLON IS NULL OR ABS(@iLAT) > 90 OR ABS(@iLON) > 180 OR (@iLAT = 0 AND @iLON = 0)) THROW 50054, N'Toạ độ không hợp lệ.', 1;
    IF @iLoai = 'KHACHHANG' AND NOT EXISTS (SELECT 1 FROM dbo.DM_CHUDAUTU WHERE Id = @iRefId) THROW 50055, N'Không tìm thấy khách hàng.', 1;
    IF @iLoai = 'DUAN' AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iRefId) THROW 50056, N'Không tìm thấy dự án.', 1;
    IF @iLoai = 'CONGTY' AND NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @iRefId) THROW 50057, N'Không tìm thấy đơn vị.', 1;

    DECLARE @id uniqueidentifier = (SELECT TOP 1 Id FROM dbo.HT_VITRI_MACDINH WHERE Loai = @iLoai
        AND ((@iLoai = 'CONGTY' AND DonViId = @iRefId) OR (@iLoai = 'NHA' AND TaiKhoanId = @iRefId) OR (@iLoai IN ('KHACHHANG', 'DUAN') AND RefId = @iRefId)));
    IF ISNULL(@iXoa, 0) = 1 BEGIN DELETE FROM dbo.HT_VITRI_MACDINH WHERE Id = @id; SELECT CAST(1 AS bit) Ok; RETURN; END
    DECLARE @ten nvarchar(200) = CASE @iLoai WHEN 'CONGTY' THEN (SELECT TenGoi FROM dbo.DM_DONVI WHERE Id = @iRefId)
        WHEN 'KHACHHANG' THEN (SELECT LEFT(TenToChuc, 200) FROM dbo.DM_CHUDAUTU WHERE Id = @iRefId)
        WHEN 'DUAN' THEN (SELECT LEFT(TenDuAn, 200) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iRefId) ELSE N'Nhà' END;
    IF @id IS NULL
        INSERT INTO dbo.HT_VITRI_MACDINH (Loai, DonViId, TaiKhoanId, RefId, Ten, DiaChi, LAT, LON, BanKinhM, NguoiSua)
        VALUES (@iLoai, CASE WHEN @iLoai = 'CONGTY' THEN @iRefId END, CASE WHEN @iLoai = 'NHA' THEN @iRefId END,
                CASE WHEN @iLoai IN ('KHACHHANG', 'DUAN') THEN @iRefId END, @ten, @iDiaChi, @iLAT, @iLON, ISNULL(@iBanKinhM, 200), @iUserName);
    ELSE
        UPDATE dbo.HT_VITRI_MACDINH SET LAT = @iLAT, LON = @iLON, Ten = @ten, DiaChi = ISNULL(@iDiaChi, DiaChi), BanKinhM = ISNULL(@iBanKinhM, BanKinhM),
               NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @id;
    SELECT CAST(1 AS bit) Ok;
END
GO
