/* 11/12/2026 — «Việc của tôi» › Trao đổi: biết người giao + người duyệt hoàn thành để @nhắc.
   Dòng đầu của sp_QCV_XL_ChiTiet (BE trả ra FE thành Data.Quyen, từ điển — cột thêm tự đi qua, KHÔNG cần sửa BE) nay có thêm:
     SenderId / NguoiGiao            = người giao việc (DUAN_QUANLYCONGVIEC.SenderId)
     NguoiDuyetHTId / NguoiDuyetHT   = người duyệt hoàn thành, cùng cách sp_QCV_XL_TrinhDuyet chọn
                                       (DUAN_QUANLYCONGVIEC_DUYETHT, thiếu thì fn_QCV_NguoiDuyetMacDinh(người thực hiện))
   KHÔNG sửa sp_QCV_XL_ChiTiet_Quyen (3 thủ tục INSERT … EXEC với số cột cố định).
   Chỉ ALTER một thủ tục, chạy lại được. Đã chạy DEV + PROD 11/12/2026 (chủ dự án «Chạy PROD»), md5 OBJECT_DEFINITION utf-16 khớp 9746E488.
   Phục hồi: chạy lại khối «BẢN CŨ» cuối tệp. */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_XL_ChiTiet @iUserName varchar(256), @iCongViecId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @r TABLE (Id uniqueidentifier, TrangThaiId int, DuKienTuNgay datetime, DuKienDenNgay datetime, GioCongDuKien float, CoSua bit, CoChuyen bit, CoGhiGio bit, GioDaGhi float);
    INSERT @r EXEC dbo.sp_QCV_XL_ChiTiet_Quyen @iUserName, @iCongViecId;

    DECLARE @gui uniqueidentifier, @nth uniqueidentifier, @nd uniqueidentifier;
    SELECT @gui = SenderId, @nth = NguoiThucHienId FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId;
    SET @nd = (SELECT TOP 1 NguoiDuyetId FROM dbo.DUAN_QUANLYCONGVIEC_DUYETHT WHERE CongViecId = @iCongViecId AND NguoiDuyetId IS NOT NULL);
    IF @nd IS NULL AND @nth IS NOT NULL SET @nd = dbo.fn_QCV_NguoiDuyetMacDinh(@nth);

    SELECT R.*,
           @gui SenderId, (SELECT TOP 1 LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))) FROM dbo.TAIKHOAN WHERE Id = @gui) NguoiGiao,
           @nd NguoiDuyetHTId, (SELECT TOP 1 LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))) FROM dbo.TAIKHOAN WHERE Id = @nd) NguoiDuyetHT
    FROM @r R;

    SELECT TOP (30) PH.Id, PH.NgayGui, PH.NoiDungHtml, LTRIM(RTRIM(ISNULL(TK.HoLot, N'') + N' ' + ISNULL(TK.Ten, N''))) NguoiGui, CAST(CASE WHEN PH.NguoiGuiId = @me THEN 1 ELSE 0 END AS bit) LaToi
    FROM dbo.DUAN_QUANLYCONGVIEC_PHANHOI PH LEFT JOIN dbo.TAIKHOAN TK ON TK.Id = PH.NguoiGuiId
    WHERE PH.LienKetId = @iCongViecId AND ISNULL(PH.IsDeleted, 0) = 0 ORDER BY PH.NgayGui DESC;

    SELECT TOP (5) CT.NgayHoanThanh, CT.SoGioCong, CT.TenCongViecCon, CT.IsOT, ISNULL(CT.DuyetGio, 0) DuyetGio
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
    WHERE CT.CongViecId = @iCongViecId AND CT.NguoiTao = @iUserName AND ISNULL(CT.IsDeleted, 0) = 0 ORDER BY CT.NgayTao DESC;
END
GO

/* ===== BẢN CŨ (md5 utf-16 cdf1382d, DEV = PROD trước 11/12/2026) — bỏ chú thích để phục hồi =====
CREATE OR ALTER PROCEDURE dbo.sp_QCV_XL_ChiTiet @iUserName varchar(256), @iCongViecId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    EXEC dbo.sp_QCV_XL_ChiTiet_Quyen @iUserName, @iCongViecId;

    SELECT TOP (30) PH.Id, PH.NgayGui, PH.NoiDungHtml, LTRIM(RTRIM(ISNULL(TK.HoLot, N'') + N' ' + ISNULL(TK.Ten, N''))) NguoiGui, CAST(CASE WHEN PH.NguoiGuiId = @me THEN 1 ELSE 0 END AS bit) LaToi
    FROM dbo.DUAN_QUANLYCONGVIEC_PHANHOI PH LEFT JOIN dbo.TAIKHOAN TK ON TK.Id = PH.NguoiGuiId
    WHERE PH.LienKetId = @iCongViecId AND ISNULL(PH.IsDeleted, 0) = 0 ORDER BY PH.NgayGui DESC;

    SELECT TOP (5) CT.NgayHoanThanh, CT.SoGioCong, CT.TenCongViecCon, CT.IsOT, ISNULL(CT.DuyetGio, 0) DuyetGio
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
    WHERE CT.CongViecId = @iCongViecId AND CT.NguoiTao = @iUserName AND ISNULL(CT.IsDeleted, 0) = 0 ORDER BY CT.NgayTao DESC;
END
(khi phục hồi: thêm dòng GO sau END)
*/
