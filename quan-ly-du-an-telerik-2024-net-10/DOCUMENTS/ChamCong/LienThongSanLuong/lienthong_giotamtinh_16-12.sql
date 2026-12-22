/* 16/12/2026 — «Đồng bộ sản lượng»: GIỜ TẠM TÍNH theo ca cho ngày có sản lượng mà chưa có giờ (chủ dự án «Tạm theo ca 7:30–17:00»).
   Nguồn Cà Mau chỉ gửi ngày (NgayLamViec luôn 00:00), SmartBee không có giờ vào/ra cho những ngày đó → việc tính tiền theo giờ ra 0 đ.
   Quy tắc: người × ngày trong dự án có sản lượng do đồng bộ ghi (CL_SLLT_O DAGHI) mà MỌI dòng ngày đó chưa có giờ (TGian, OT_TGian trống / 0)
   → điền CL_SLLT_NGUON.GioTamTinh giờ (mặc định 8 = ca 7:30–17:00 nghỉ trưa 1,5 giờ), chia đều cho các việc có sản lượng ngày đó;
   dòng chỉ có sản lượng tăng ca thì vào OT_TGian. Ghi qua sp_CL_CHAMNHANH_GhiCong (tháng đã duyệt cuối / đã chi bị chặn, bỏ qua).
   Đánh dấu NoiDung «Tạm tính giờ theo ca …», NguoiSua 'tamtinh:ca'. Ngày đã có giờ thật (nhập tay / QR) không đụng; ai sửa giờ là thay.
   Tắt: CL_SLLT_NGUON.GioTamTinh = NULL. Gọi cuối sp_CL_SLLT_TuGhep (mỗi lượt đồng bộ).
   DEV: đã chạy 16/12 · PROD: đã chạy 16/12. Phục hồi: khối cuối tệp. */
SET NOCOUNT ON;
GO
IF COL_LENGTH('dbo.CL_SLLT_NGUON', 'GioTamTinh') IS NULL
    ALTER TABLE dbo.CL_SLLT_NGUON ADD GioTamTinh FLOAT NULL, CaTamTinh NVARCHAR(30) NULL;
GO
UPDATE dbo.CL_SLLT_NGUON SET GioTamTinh = 8, CaTamTinh = N'7:30–17:00' WHERE GioTamTinh IS NULL AND CaTamTinh IS NULL;
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_SLLT_GioTamTinh @NguonId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Da UNIQUEIDENTIFIER, @Gio FLOAT, @Ca NVARCHAR(30);
    SELECT @Da = DuAnId, @Gio = GioTamTinh, @Ca = ISNULL(CaTamTinh, N'') FROM dbo.CL_SLLT_NGUON WHERE Id = @NguonId AND IsDeleted = 0;
    IF @Da IS NULL OR ISNULL(@Gio, 0) <= 0 RETURN;
    DECLARE @Nd NVARCHAR(300) = N'Tạm tính giờ theo ca ' + @Ca;
    SELECT cc.NhanSuId, CAST(cc.NgayChamCong AS DATE) AS Ngay, v.CongViecId, CASE WHEN ISNULL(v.KLuong, 0) > 0 THEN 0 ELSE 1 END AS LaOT
    INTO #d
    FROM dbo.CHAMCONGNHANSUCHINHLY cc JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
    WHERE cc.DuAnId = @Da AND ISNULL(cc.IsDeleted, 0) = 0 AND ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) > 0
      AND EXISTS (SELECT 1 FROM dbo.CL_SLLT_O o WHERE o.NguonId = @NguonId AND o.TrangThai = 'DAGHI' AND o.NhanSuId = cc.NhanSuId AND o.Ngay = CAST(cc.NgayChamCong AS DATE))
      AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c2 JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v2 ON v2.ChamCongId = c2.Id AND ISNULL(v2.IsDeleted, 0) = 0
                      WHERE c2.DuAnId = @Da AND ISNULL(c2.IsDeleted, 0) = 0 AND c2.NhanSuId = cc.NhanSuId AND CAST(c2.NgayChamCong AS DATE) = CAST(cc.NgayChamCong AS DATE)
                        AND ISNULL(v2.TGian, 0) + ISNULL(v2.OT_TGian, 0) > 0);
    IF NOT EXISTS (SELECT 1 FROM #d) RETURN;
    DECLARE @ns UNIQUEIDENTIFIER, @ng DATE, @cv UNIQUEIDENTIFIER, @ot BIT, @g FLOAT, @n INT = 0, @bo INT = 0, @Tong FLOAT = 0;
    DECLARE c1 CURSOR LOCAL FAST_FORWARD FOR
        SELECT NhanSuId, Ngay, CongViecId, LaOT, ROUND(@Gio / COUNT(*) OVER (PARTITION BY NhanSuId, Ngay), 2) FROM #d;
    OPEN c1; FETCH c1 INTO @ns, @ng, @cv, @ot, @g;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRY
            IF @ot = 0 EXEC dbo.sp_CL_CHAMNHANH_GhiCong @NhanSuId = @ns, @DuAnId = @Da, @Ngay = @ng, @CongViecId = @cv, @TGian = @g, @NoiDung = @Nd, @Nguoi = 'tamtinh:ca';
            ELSE EXEC dbo.sp_CL_CHAMNHANH_GhiCong @NhanSuId = @ns, @DuAnId = @Da, @Ngay = @ng, @CongViecId = @cv, @OT_TGian = @g, @OT_NoiDung = @Nd, @Nguoi = 'tamtinh:ca';
            SELECT @n += 1, @Tong += @g;
        END TRY
        BEGIN CATCH
            IF XACT_STATE() <> 0 ROLLBACK; SET @bo += 1;
        END CATCH;
        FETCH c1 INTO @ns, @ng, @cv, @ot, @g;
    END;
    CLOSE c1; DEALLOCATE c1;
    IF @n + @bo > 0
        INSERT dbo.CL_SLLT_LAN (NguonId, Loai, Nguoi, SoGhi, GhiChu)
        VALUES (@NguonId, 'GHEP', 'tamtinh:ca', @n, CONCAT(N'Điền giờ tạm tính theo ca ', @Ca, N': ', @n, N' dòng, ', FORMAT(@Tong, 'N1', 'vi-VN'), N' giờ',
               CASE WHEN @bo > 0 THEN CONCAT(N' (bỏ qua ', @bo, N' dòng tháng đã duyệt cuối / đã chi)') ELSE N'' END));
END;
GO
/* Gọi cuối sp_CL_SLLT_TuGhep */
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CL_SLLT_TuGhep'));
IF CHARINDEX('sp_CL_SLLT_GioTamTinh', @d) = 0
BEGIN
    DECLARE @i INT = LEN(@d) - CHARINDEX(REVERSE('END;'), REVERSE(@d)) - 3;
    SET @d = STUFF(@d, @i + 1, 0, CHAR(13) + CHAR(10) + N'    EXEC dbo.sp_CL_SLLT_GioTamTinh @NguonId;   -- 16/12: lienthong_giotamtinh_16-12.sql' + CHAR(13) + CHAR(10));
    SET @d = STUFF(@d, CHARINDEX('CREATE', @d), 6, 'ALTER');
    EXEC (@d);
END;
GO
/* Phục hồi:
   UPDATE v SET TGian = CASE WHEN v.NoiDung LIKE N'Tạm tính giờ theo ca%' THEN NULL ELSE v.TGian END,
                OT_TGian = CASE WHEN v.OT_NoiDung LIKE N'Tạm tính giờ theo ca%' THEN NULL ELSE v.OT_TGian END
   FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v WHERE v.NguoiSua = 'tamtinh:ca';  -- rồi EXEC sp_CL_DongBoThanhTien cho dự án
   UPDATE dbo.CL_SLLT_NGUON SET GioTamTinh = NULL;   -- tắt */
