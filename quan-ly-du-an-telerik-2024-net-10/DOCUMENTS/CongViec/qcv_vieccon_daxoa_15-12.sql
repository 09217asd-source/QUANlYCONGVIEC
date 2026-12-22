/* 15/12/2026 — P0 an toàn khi lưu popup công việc: giữ bản sao dòng việc con (giờ công) trước khi xoá + xem + phục hồi.
   Trạng thái: ĐÃ chạy DEV 15/12/2026 (đã thử đủ luu / ds / phuchoi); PROD ✓ 15/12/2026. Chạy PROD TRƯỚC khi cài BE mới (BE gọi lệnh «luu» khi người dùng xoá dòng trong popup).
   Vì sao bảng riêng, không xoá mềm IsDeleted: 29 thủ tục đang đọc DUAN_QUANLYCONGVIEC_CHITIET không thấy lọc IsDeleted → xoá mềm có thể làm sai số giờ.
   Chỉ THÊM bảng + thủ tục mới, chạy lại được. Không sửa dữ liệu đang có.
   Gỡ: DROP PROCEDURE dbo.sp_QCV_ViecCon_DaXoa; DROP TABLE dbo.DUAN_QUANLYCONGVIEC_CHITIET_DAXOA; */
IF OBJECT_ID('dbo.DUAN_QUANLYCONGVIEC_CHITIET_DAXOA') IS NULL
CREATE TABLE dbo.DUAN_QUANLYCONGVIEC_CHITIET_DAXOA
(
    Id uniqueidentifier NOT NULL CONSTRAINT PK_DUAN_QLCV_CHITIET_DAXOA PRIMARY KEY DEFAULT NEWID(),
    ChiTietId uniqueidentifier NOT NULL,
    CongViecId uniqueidentifier NOT NULL,
    DuLieu nvarchar(max) NOT NULL,          -- cả dòng dạng JSON
    NguoiXoa varchar(256) NOT NULL,
    NgayXoa datetime NOT NULL CONSTRAINT DF_DUAN_QLCV_CHITIET_DAXOA_Ngay DEFAULT GETDATE(),
    NguoiPhucHoi varchar(256) NULL,
    NgayPhucHoi datetime NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_QLCV_CHITIET_DAXOA_CV')
CREATE INDEX IX_DUAN_QLCV_CHITIET_DAXOA_CV ON dbo.DUAN_QUANLYCONGVIEC_CHITIET_DAXOA (CongViecId, NgayXoa DESC) INCLUDE (ChiTietId, NgayPhucHoi);
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_ViecCon_DaXoa
    @iUserName varchar(256), @iLenh varchar(20), @iCongViecId uniqueidentifier, @iIds nvarchar(max) = NULL
AS
/* luu     : giữ bản sao các dòng sắp xoá (BE gọi ngay trước khi xoá; quyền đã kiểm ở BE)
   ds      : dòng đã xoá, chưa phục hồi, hiện không còn trong bảng
   phuchoi : đưa các dòng @iIds (ChiTietId) về lại — người đang được chuyển xử lý hoặc quản trị, việc chưa hoàn thành */
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @ids TABLE (Id uniqueidentifier PRIMARY KEY);
    INSERT @ids SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS uniqueidentifier) FROM STRING_SPLIT(ISNULL(@iIds, N''), ',') WHERE TRY_CAST(LTRIM(RTRIM(value)) AS uniqueidentifier) IS NOT NULL;

    IF @iLenh = 'luu'
    BEGIN
        INSERT dbo.DUAN_QUANLYCONGVIEC_CHITIET_DAXOA (ChiTietId, CongViecId, DuLieu, NguoiXoa)
        SELECT c.Id, c.CongViecId, (SELECT x.* FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET x WHERE x.Id = c.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iUserName
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN @ids i ON i.Id = c.Id WHERE c.CongViecId = @iCongViecId;
        IF @@ROWCOUNT <> (SELECT COUNT(*) FROM @ids) THROW 50471, N'Không giữ được bản sao dòng cần xoá — chưa xoá gì.', 1;
        RETURN;
    END

    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tt int, @at uniqueidentifier, @nth uniqueidentifier, @kt uniqueidentifier, @co bit = 0;
    SELECT @tt = TrangThaiId, @at = AssignTo, @nth = NguoiThucHienId, @kt = NguoiKiemTraId, @co = 1 FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL OR @co = 0 THROW 50472, N'Không tìm thấy công việc.', 1;
    DECLARE @quyen bit = CASE WHEN @tt <> 6 AND (@at = @me OR dbo.fn_QCV_LaQuanTri(@iUserName) = 1) THEN 1 ELSE 0 END;

    IF @iLenh = 'ds'
    BEGIN
        SELECT d.ChiTietId Id, j.TenCongViecCon, j.SoGioCong, j.NgayHoanThanh, d.NguoiXoa, d.NgayXoa, @quyen CoPhucHoi
        FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY ChiTietId ORDER BY NgayXoa DESC) rn FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET_DAXOA WHERE CongViecId = @iCongViecId) d
        CROSS APPLY OPENJSON(d.DuLieu) WITH (TenCongViecCon nvarchar(4000), SoGioCong float, NgayHoanThanh datetime) j
        WHERE d.rn = 1 AND d.NgayPhucHoi IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.Id = d.ChiTietId)
        ORDER BY d.NgayXoa DESC;
        RETURN;
    END

    IF @iLenh = 'phuchoi'
    BEGIN
        IF @quyen = 0 THROW 50473, N'Chỉ người đang được chuyển xử lý (hoặc quản trị) mới phục hồi được, khi công việc chưa hoàn thành.', 1;
        BEGIN TRAN;
        DECLARE @dong TABLE (Id uniqueidentifier, ChiTietId uniqueidentifier, DuLieu nvarchar(max));
        INSERT @dong SELECT d.Id, d.ChiTietId, d.DuLieu
        FROM (SELECT x.*, ROW_NUMBER() OVER (PARTITION BY x.ChiTietId ORDER BY x.NgayXoa DESC) rn FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET_DAXOA x WITH (UPDLOCK) JOIN @ids i ON i.Id = x.ChiTietId WHERE x.CongViecId = @iCongViecId) d
        WHERE d.rn = 1 AND d.NgayPhucHoi IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.Id = d.ChiTietId);
        IF NOT EXISTS (SELECT 1 FROM @dong) THROW 50474, N'Dòng này đã được phục hồi hoặc không còn bản sao.', 1;

        INSERT dbo.DUAN_QUANLYCONGVIEC_CHITIET (Id, TenCongViecCon, SoGioCong, NgayHoanThanh, CongViecId, TrangThaiId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, IsOT, LyDoOT,
               Weight, ReturnCount, Priority, BlockedFlag, LAT, LON, DuyetGio, NguoiDuyetGio, NgayDuyetGio, LyDoTraGio, DotThanhToanId)
        SELECT d.ChiTietId, j.TenCongViecCon, j.SoGioCong, j.NgayHoanThanh, @iCongViecId, j.TrangThaiId, j.NgayTao, j.NguoiTao, GETDATE(), @iUserName, j.IsActived, j.IsDeleted, ISNULL(j.IsOT, 0), j.LyDoOT,
               j.Weight, j.ReturnCount, j.Priority, j.BlockedFlag, j.LAT, j.LON, j.DuyetGio, j.NguoiDuyetGio, j.NgayDuyetGio, j.LyDoTraGio, j.DotThanhToanId
        FROM @dong d CROSS APPLY OPENJSON(d.DuLieu) WITH (TenCongViecCon nvarchar(4000), SoGioCong float, NgayHoanThanh datetime, TrangThaiId int, NgayTao datetime, NguoiTao varchar(256), IsActived bit, IsDeleted bit,
               IsOT bit, LyDoOT nvarchar(max), Weight float, ReturnCount int, Priority int, BlockedFlag bit, LAT decimal(18,8), LON decimal(18,8), DuyetGio tinyint, NguoiDuyetGio varchar(256), NgayDuyetGio datetime,
               LyDoTraGio nvarchar(500), DotThanhToanId uniqueidentifier) j;

        UPDATE dbo.DUAN_QUANLYCONGVIEC_CHITIET_DAXOA SET NguoiPhucHoi = @iUserName, NgayPhucHoi = GETDATE() WHERE Id IN (SELECT Id FROM @dong);

        /* tính lại giờ việc chính như sp_QCV_XL_XoaChiTiet */
        DECLARE @gio float = (SELECT ISNULL(SUM(ISNULL(SoGioCong, 0)), 0) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE CongViecId = @iCongViecId AND TrangThaiId = 6 AND ISNULL(IsDeleted, 0) = 0);
        DECLARE @gl float = (SELECT ISNULL(SUM(ISNULL(l.SoGioFix, 0) + ISNULL(l.SoGioTest, 0)), 0) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l
                             JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.Id = l.ChiTietCongViecId AND c.CongViecId = @iCongViecId AND c.TrangThaiId = 6 AND ISNULL(c.IsDeleted, 0) = 0 WHERE ISNULL(l.IsDeleted, 0) = 0);
        UPDATE dbo.DUAN_QUANLYCONGVIEC SET SoGioThucTe = @gio, TongThoiGianThucHien = @gio + @gl,
               TienDo = CASE WHEN ISNULL(GioCongDuKien, 0) > 0 THEN (@gio + @gl) * 100 / GioCongDuKien ELSE 0 END, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @iCongViecId;

        INSERT dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NguoiKiemTraId, NoiDung, CreatedBy, CreatedDate)
        SELECT NEWID(), @iCongViecId, @tt, @tt, @nth, @kt, CONCAT(N'[PHUCHOICHITIET] Phục hồi việc con «', c.TenCongViecCon, N'» (', ISNULL(c.SoGioCong, 0), N' giờ) bởi ', @iUserName, N'.'), @me, GETDATE()
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN @dong d ON d.ChiTietId = c.Id;
        COMMIT;

        SELECT c.Id, c.TenCongViecCon, c.SoGioCong, c.NgayHoanThanh, c.TrangThaiId, t.TenGoi TenTrangThai, c.IsOT, c.LyDoOT, ISNULL(c.Weight, 1) Weight, ISNULL(c.Priority, 2) Priority,
               ISNULL(c.ReturnCount, 0) ReturnCount, ISNULL(c.BlockedFlag, 0) BlockedFlag
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN @dong d ON d.ChiTietId = c.Id LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC t ON t.Id = c.TrangThaiId;
        RETURN;
    END
    ;THROW 50475, N'Lệnh không hợp lệ.', 1;
END
GO
