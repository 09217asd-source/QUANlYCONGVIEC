/* ĐÃ CHẠY PROD + DEV 01/12/2026 — sp_VITRI_Luu: vị trí Công ty (dùng chung theo đơn vị) cho phép MỌI người đặt / cập nhật, người khác dùng ngay.
   Bản trước: _saoluu_sp_VITRI_Luu_truoc_01-12.sql. CREATE OR ALTER, chạy lại được. */
CREATE OR ALTER PROCEDURE dbo.sp_VITRI_Luu
    @iUserName varchar(256), @iLoai varchar(10), @iLAT decimal(12, 8), @iLON decimal(12, 8),
    @iTen nvarchar(200) = NULL, @iDiaChi nvarchar(500) = NULL, @iBanKinhM int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier, @dv uniqueidentifier;
    SELECT @me = Id, @dv = DonViId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 50001, N'Không xác định được tài khoản.', 1;
    IF @iLoai NOT IN ('CONGTY', 'NHA') THROW 50002, N'Loại vị trí không hợp lệ.', 1;
    IF @iLAT IS NULL OR @iLON IS NULL OR ABS(@iLAT) > 90 OR ABS(@iLON) > 180 OR (@iLAT = 0 AND @iLON = 0) THROW 50003, N'Toạ độ không hợp lệ.', 1;
    -- 01/12/2026: vị trí CÔNG TY dùng chung theo đơn vị — AI CŨNG ĐƯỢC đặt/cập nhật (trước: chỉ CEO/quản trị); người sửa cuối lưu ở NguoiSua/NgaySua.
    IF @iLoai = 'NHA'
        MERGE dbo.HT_VITRI_MACDINH t USING (SELECT @me TaiKhoanId) s ON t.Loai = 'NHA' AND t.TaiKhoanId = s.TaiKhoanId
        WHEN MATCHED THEN UPDATE SET LAT = @iLAT, LON = @iLON, Ten = ISNULL(@iTen, t.Ten), DiaChi = ISNULL(@iDiaChi, t.DiaChi), NgaySua = GETDATE(), NguoiSua = @iUserName
        WHEN NOT MATCHED THEN INSERT (Loai, TaiKhoanId, Ten, DiaChi, LAT, LON, NguoiSua) VALUES ('NHA', @me, ISNULL(@iTen, N'Nhà'), @iDiaChi, @iLAT, @iLON, @iUserName);
    ELSE
        MERGE dbo.HT_VITRI_MACDINH t USING (SELECT @dv DonViId) s ON t.Loai = 'CONGTY' AND ((t.DonViId = s.DonViId) OR (t.DonViId IS NULL AND s.DonViId IS NULL))
        WHEN MATCHED THEN UPDATE SET LAT = @iLAT, LON = @iLON, Ten = ISNULL(@iTen, t.Ten), DiaChi = ISNULL(@iDiaChi, t.DiaChi), BanKinhM = ISNULL(@iBanKinhM, t.BanKinhM), NgaySua = GETDATE(), NguoiSua = @iUserName
        WHEN NOT MATCHED THEN INSERT (Loai, DonViId, Ten, DiaChi, LAT, LON, BanKinhM, NguoiSua)
             VALUES ('CONGTY', @dv, COALESCE(@iTen, (SELECT TenGoi FROM dbo.DM_DONVI WHERE Id = @dv), N'Công ty'), @iDiaChi, @iLAT, @iLON, ISNULL(@iBanKinhM, 200), @iUserName);
    EXEC dbo.sp_VITRI_GoiY @iUserName;
END

GO
