/* 02/12/2026 — Xử lý công việc NGAY TRÊN DANH SÁCH (Phân việc): 2 thao tác còn thiếu so với PopupDetail.
   NGUYÊN TẮC (người dùng chốt 02/12/2026): CHỈ người đang được chuyển xử lý (AssignTo) mới thao tác.
   sp_QCV_XL_ThemChiTiet  thêm 1 công việc chi tiết (như dòng mới trong bảng «Chi tiết công việc» của popup)
       - việc đã xác nhận, chưa hoàn thành, chưa ở bước chờ duyệt (4/5); tên bắt buộc; tổng giờ không vượt giờ công dự kiến (như popup)
       - việc đang «Đã phân công» (2) → «Đang thực hiện» (3) + ThucTeTuNgay (như qlcvWorkflowDecision), ghi lịch sử
       - @iXong = 1: chi tiết Hoàn thành ngay → tính lại giờ thực tế / tiến độ công việc chính (như UpdateGioCongCongViecChinh)
   sp_QCV_XL_TrinhDuyet   người thực hiện trình duyệt hoàn thành (như bấm Lưu ở popup khi đủ điều kiện)
       - AssignTo = tôi = Người thực hiện; đã xác nhận; đủ điều kiện theo dbo.fn_QCV_TinhTrangDuyet (cùng hàm bước Duyệt hoàn thành dùng)
       - bắt buộc Kết quả công việc (validator PostQuanLyCongViecRequest: trạng thái 4 và AssignTo ≠ NTH)
       - trạng thái → 4, AssignTo → người duyệt (DUYETHT.NguoiDuyetId → fn_QCV_NguoiDuyetMacDinh), Người kiểm tra trống → người duyệt; ghi lịch sử
   CREATE OR ALTER, chạy lại được. Tạo y hệt trên PROD và DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_XL_ThemChiTiet
    @iUserName varchar(256), @iCongViecId uniqueidentifier, @iTen nvarchar(500),
    @iSoGio float = NULL, @iNgay date = NULL, @iXong bit = 0,
    -- 02/12 lượt 2: đủ các ô như bảng chi tiết của PopupDetail (Độ khó, Ưu tiên, Dừng, OT + lý do, Vị trí)
    @iWeight float = NULL, @iPriority int = NULL, @iDung bit = 0, @iIsOT bit = 0, @iLyDoOT nvarchar(500) = NULL, @iLat decimal(12, 8) = NULL, @iLon decimal(12, 8) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tt int, @at uniqueidentifier, @xn bit, @nth uniqueidentifier, @kt uniqueidentifier, @du float, @co bit;
    SELECT @tt = TrangThaiId, @at = AssignTo, @xn = ISNULL(IsXacNhan, 0), @nth = NguoiThucHienId, @kt = NguoiKiemTraId, @du = GioCongDuKien, @co = 1
    FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
    IF @co IS NULL THROW 50401, N'Không tìm thấy công việc.', 1;
    IF @me IS NULL OR ISNULL(@at, '00000000-0000-0000-0000-000000000000') <> @me THROW 50402, N'Chỉ người đang được chuyển xử lý (AssignTo) mới thêm chi tiết cho việc này.', 1;
    IF @tt = 6 THROW 50403, N'Công việc đã hoàn thành.', 1;
    IF @tt IN (4, 5) THROW 50404, N'Công việc đang chờ duyệt — không thêm chi tiết.', 1;
    IF @xn = 0 THROW 50405, N'Công việc chưa được xác nhận — cần duyệt việc trước khi thêm chi tiết.', 1;
    SET @iTen = LEFT(LTRIM(RTRIM(ISNULL(@iTen, N''))), 500);
    IF @iTen = N'' THROW 50406, N'Nhập tên công việc chi tiết.', 1;
    SET @iSoGio = ISNULL(@iSoGio, 0);
    IF @iSoGio < 0 OR @iSoGio > 24 THROW 50407, N'Số giờ phải từ 0 đến 24.', 1;
    SET @iWeight = ISNULL(@iWeight, 1); SET @iPriority = ISNULL(@iPriority, 2);
    IF @iWeight NOT IN (0.5, 1, 2, 3, 5) THROW 50409, N'Độ khó phải là 0,5 / 1 / 2 / 3 / 5.', 1;
    IF @iPriority NOT BETWEEN 1 AND 5 THROW 50410, N'Ưu tiên phải từ 1 đến 5.', 1;
    SET @iLyDoOT = NULLIF(LTRIM(RTRIM(@iLyDoOT)), N'');
    IF ISNULL(@iIsOT, 0) = 1 AND @iLyDoOT IS NULL THROW 50420, N'Nhập lý do OT.', 1;
    IF (@iLat IS NULL AND @iLon IS NOT NULL) OR (@iLat IS NOT NULL AND @iLon IS NULL) OR @iLat NOT BETWEEN -90 AND 90 OR @iLon NOT BETWEEN -180 AND 180 THROW 50431, N'Vị trí không hợp lệ.', 1;
    DECLARE @da float = (SELECT ISNULL(SUM(ISNULL(SoGioCong, 0)), 0) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE CongViecId = @iCongViecId AND ISNULL(IsDeleted, 0) = 0);
    IF ISNULL(@du, 0) > 0 AND @iSoGio > 0 AND @da + @iSoGio > @du + 0.0001
    BEGIN
        DECLARE @tb nvarchar(300) = CONCAT(N'Vượt giờ công dự kiến (', FORMAT(@du, '0.##'), N' giờ) — chỉ còn ', FORMAT(CASE WHEN @du - @da < 0 THEN 0 ELSE @du - @da END, '0.##'), N' giờ.');
        THROW 50408, @tb, 1;
    END
    DECLARE @id uniqueidentifier = NEWID(), @moi int = CASE WHEN @tt = 2 THEN 3 ELSE @tt END;
    BEGIN TRAN;
    INSERT dbo.DUAN_QUANLYCONGVIEC_CHITIET (Id, TenCongViecCon, SoGioCong, NgayHoanThanh, CongViecId, TrangThaiId, IsOT, LyDoOT, NgayTao, NguoiTao, NgaySua, NguoiSua,
                                            IsActived, IsDeleted, Weight, ReturnCount, Priority, BlockedFlag, LAT, LON)
    VALUES (@id, @iTen, @iSoGio, ISNULL(@iNgay, CAST(GETDATE() AS date)), @iCongViecId, CASE WHEN @iXong = 1 THEN 6 ELSE 3 END, ISNULL(@iIsOT, 0), CASE WHEN @iIsOT = 1 THEN @iLyDoOT END, GETDATE(), @iUserName, GETDATE(), @iUserName,
            1, 0, @iWeight, 0, @iPriority, ISNULL(@iDung, 0), @iLat, @iLon);
    IF @moi <> @tt
    BEGIN
        UPDATE dbo.DUAN_QUANLYCONGVIEC SET TrangThaiId = @moi, ThucTeTuNgay = ISNULL(ThucTeTuNgay, GETDATE()), NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @iCongViecId;
        INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NguoiKiemTraId, NoiDung, CreatedBy, CreatedDate)
        VALUES (NEWID(), @iCongViecId, @tt, @moi, @nth, @kt, CONCAT(N'[TRANGTHAI] Chuyển trạng thái ', @tt, N' → ', @moi, N' (thêm chi tiết trên danh sách) bởi ', @iUserName, N'.'), @me, GETDATE());
    END
    IF @iXong = 1
    BEGIN   -- như UpdateGioCongCongViecChinh: giờ thực tế = tổng giờ chi tiết Hoàn thành; tổng thời gian = + giờ test + giờ fix của các chi tiết đó
        DECLARE @gio float = (SELECT ISNULL(SUM(ISNULL(SoGioCong, 0)), 0) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE CongViecId = @iCongViecId AND TrangThaiId = 6);
        DECLARE @gl float = (SELECT ISNULL(SUM(ISNULL(l.SoGioFix, 0) + ISNULL(l.SoGioTest, 0)), 0) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l
                             JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.Id = l.ChiTietCongViecId AND c.CongViecId = @iCongViecId AND c.TrangThaiId = 6 WHERE ISNULL(l.IsDeleted, 0) = 0);
        UPDATE dbo.DUAN_QUANLYCONGVIEC SET SoGioThucTe = @gio, TongThoiGianThucHien = @gio + @gl,
               TienDo = CASE WHEN ISNULL(GioCongDuKien, 0) > 0 THEN (@gio + @gl) * 100 / GioCongDuKien ELSE 0 END, NgaySua = GETDATE(), NguoiSua = @iUserName
        WHERE Id = @iCongViecId;
    END
    COMMIT;
    SELECT CAST(1 AS bit) Ok, @id Id, @moi TrangThaiId;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_QCV_XL_TrinhDuyet
    @iUserName varchar(256), @iCongViecId uniqueidentifier, @iKetQua nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tt int, @at uniqueidentifier, @xn bit, @nth uniqueidentifier, @kt uniqueidentifier, @kq nvarchar(max), @co bit;
    SELECT @tt = TrangThaiId, @at = AssignTo, @xn = ISNULL(IsXacNhan, 0), @nth = NguoiThucHienId, @kt = NguoiKiemTraId, @kq = KetQuaCongViec, @co = 1
    FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
    IF @co IS NULL THROW 50411, N'Không tìm thấy công việc.', 1;
    IF @me IS NULL OR ISNULL(@at, '00000000-0000-0000-0000-000000000000') <> @me THROW 50412, N'Chỉ người đang được chuyển xử lý (AssignTo) mới trình duyệt việc này.', 1;
    IF ISNULL(@nth, '00000000-0000-0000-0000-000000000000') <> @me THROW 50413, N'Chỉ Người thực hiện trình duyệt hoàn thành.', 1;
    IF @tt = 6 THROW 50414, N'Công việc đã hoàn thành.', 1;
    IF @tt IN (4, 5) THROW 50415, N'Công việc đã trình duyệt — đang chờ người duyệt.', 1;
    IF @xn = 0 THROW 50416, N'Công việc chưa được xác nhận.', 1;
    DECLARE @chua nvarchar(200); SELECT @chua = ChuaSanSang FROM dbo.fn_QCV_TinhTrangDuyet(@iCongViecId);
    IF @chua IS NOT NULL THROW 50417, @chua, 1;
    SET @iKetQua = NULLIF(LTRIM(RTRIM(@iKetQua)), N'');
    IF @iKetQua IS NULL AND NULLIF(LTRIM(RTRIM(ISNULL(@kq, N''))), N'') IS NULL THROW 50418, N'Nhập kết quả công việc trước khi trình duyệt.', 1;
    DECLARE @nd uniqueidentifier = (SELECT TOP 1 NguoiDuyetId FROM dbo.DUAN_QUANLYCONGVIEC_DUYETHT WHERE CongViecId = @iCongViecId AND NguoiDuyetId IS NOT NULL);
    SET @nd = ISNULL(@nd, dbo.fn_QCV_NguoiDuyetMacDinh(@nth));
    IF @nd IS NULL OR @nd = @me THROW 50419, N'Chưa xác định được người duyệt hoàn thành — mở «Mở đầy đủ» để chọn người chuyển đến.', 1;
    BEGIN TRAN;
    UPDATE dbo.DUAN_QUANLYCONGVIEC
    SET TrangThaiId = 4, AssignTo = @nd, NguoiKiemTraId = ISNULL(NguoiKiemTraId, @nd),
        KetQuaCongViec = CASE WHEN @iKetQua IS NULL THEN KetQuaCongViec
                              WHEN NULLIF(LTRIM(RTRIM(ISNULL(KetQuaCongViec, N''))), N'') IS NULL THEN @iKetQua
                              ELSE KetQuaCongViec + CHAR(10) + @iKetQua END,
        NgaySua = GETDATE(), NguoiSua = @iUserName
    WHERE Id = @iCongViecId;
    INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NguoiKiemTraId, NoiDung, CreatedBy, CreatedDate)
    VALUES (NEWID(), @iCongViecId, @tt, 4, @nth, ISNULL(@kt, @nd),
            CONCAT(N'[TRINHDUYET] Trình duyệt hoàn thành (trên danh sách) bởi ', @iUserName, N' → ', (SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE Id = @nd), N'.'), @me, GETDATE());
    COMMIT;
    SELECT CAST(1 AS bit) Ok, (SELECT TOP 1 LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))) FROM dbo.TAIKHOAN WHERE Id = @nd) NguoiDuyet;
END
GO
