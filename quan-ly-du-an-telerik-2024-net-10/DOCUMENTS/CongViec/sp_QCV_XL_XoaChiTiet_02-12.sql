/* 02/12/2026 — Xoá việc con NGAY TRÊN DANH SÁCH (Phân việc), như nút xoá dòng của bảng chi tiết PopupDetail.
   CHỈ người đang được chuyển xử lý (AssignTo) mới xoá. Chặn khi: việc chính đã hoàn thành / đang chờ duyệt (4,5);
   việc con đã duyệt giờ (DuyetGio = 1); việc con đã có kiểm thử (DUAN_QUANLYCONGVIEC_LOI) — giữ dấu vết kiểm thử.
   Xoá MỀM (IsDeleted = 1, NgayXoa, NguoiXoa) → phục hồi được; ghi lịch sử [XOACHITIET]; tính lại giờ thực tế / tiến độ như UpdateGioCongCongViecChinh.
   CREATE OR ALTER, chạy lại được. Tạo y hệt trên PROD và DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_XL_XoaChiTiet
    @iUserName varchar(256), @iChiTietId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @cv uniqueidentifier, @ten nvarchar(500), @dg tinyint;
    SELECT @cv = CongViecId, @ten = TenCongViecCon, @dg = DuyetGio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE Id = @iChiTietId AND ISNULL(IsDeleted, 0) = 0;
    IF @cv IS NULL THROW 50461, N'Không tìm thấy việc con.', 1;
    DECLARE @tt int, @at uniqueidentifier, @nth uniqueidentifier, @kt uniqueidentifier;
    SELECT @tt = TrangThaiId, @at = AssignTo, @nth = NguoiThucHienId, @kt = NguoiKiemTraId FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @cv AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL OR ISNULL(@at, '00000000-0000-0000-0000-000000000000') <> @me THROW 50462, N'Chỉ người đang được chuyển xử lý (AssignTo) mới xoá việc con.', 1;
    IF @tt = 6 THROW 50463, N'Công việc đã hoàn thành — không xoá việc con.', 1;
    IF @tt IN (4, 5) THROW 50464, N'Công việc đang chờ duyệt — không xoá việc con.', 1;
    IF ISNULL(@dg, 0) = 1 THROW 50465, N'Giờ của việc con đã được duyệt — không xoá.', 1;
    IF EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI WHERE ChiTietCongViecId = @iChiTietId AND ISNULL(IsDeleted, 0) = 0)
        THROW 50466, N'Việc con đã có kiểm thử — không xoá (giữ dấu vết kiểm thử).', 1;
    BEGIN TRAN;
    UPDATE dbo.DUAN_QUANLYCONGVIEC_CHITIET SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @iUserName WHERE Id = @iChiTietId;
    DECLARE @gio float = (SELECT ISNULL(SUM(ISNULL(SoGioCong, 0)), 0) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE CongViecId = @cv AND TrangThaiId = 6 AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @gl float = (SELECT ISNULL(SUM(ISNULL(l.SoGioFix, 0) + ISNULL(l.SoGioTest, 0)), 0) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l
                         JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.Id = l.ChiTietCongViecId AND c.CongViecId = @cv AND c.TrangThaiId = 6 AND ISNULL(c.IsDeleted, 0) = 0 WHERE ISNULL(l.IsDeleted, 0) = 0);
    UPDATE dbo.DUAN_QUANLYCONGVIEC SET SoGioThucTe = @gio, TongThoiGianThucHien = @gio + @gl,
           TienDo = CASE WHEN ISNULL(GioCongDuKien, 0) > 0 THEN (@gio + @gl) * 100 / GioCongDuKien ELSE 0 END, NgaySua = GETDATE(), NguoiSua = @iUserName
    WHERE Id = @cv;
    INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NguoiKiemTraId, NoiDung, CreatedBy, CreatedDate)
    VALUES (NEWID(), @cv, @tt, @tt, @nth, @kt, CONCAT(N'[XOACHITIET] Xoá việc con «', @ten, N'» (Id ', CAST(@iChiTietId AS nvarchar(36)), N', trên danh sách) bởi ', @iUserName, N'.'), @me, GETDATE());
    COMMIT;
    SELECT CAST(1 AS bit) Ok;
END
GO
