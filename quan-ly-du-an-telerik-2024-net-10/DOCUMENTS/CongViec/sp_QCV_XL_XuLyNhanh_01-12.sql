/* ĐÃ CHẠY PROD + DEV 01/12/2026 — Xử lý công việc ("Việc của tôi"): thao tác nhanh trong khung xem nhanh.
   sp_QCV_XL_ChiTiet_Quyen quyền của tôi trên việc (dùng chung cho 3 thủ tục)
   sp_QCV_XL_ChiTiet       quyền của tôi trên việc + giờ đã ghi / dự kiến + 30 bình luận mới + 5 lần ghi giờ gần nhất của tôi
   sp_QCV_XL_CapNhatNhanh  dời hạn / đổi người thực hiện / đổi chuyển đến (AssignTo) — kiểm quyền, ghi lịch sử DUAN_QUANLYCONGVIEC_LICHSU
   sp_QCV_XL_GhiGio        ghi giờ nhanh = 1 dòng chi tiết (DUAN_QUANLYCONGVIEC_CHITIET, chờ duyệt giờ như mọi giờ khác)
   Quyền: dời hạn / đổi người thực hiện = CEO/quản trị, người tạo việc, quản lý của người thực hiện, chủ trì dự án;
          đổi chuyển đến = thêm người thực hiện và người đang được chuyển đến; ghi giờ = người thực hiện hoặc người được chuyển đến.
   Chỉ THÊM thủ tục mới (CREATE OR ALTER), chạy lại được. Tạo y hệt trên PROD và DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_XL_ChiTiet_Quyen @iUserName varchar(256), @iCongViecId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @qt bit = dbo.fn_QCV_LaQuanTri(@iUserName);
    SELECT CV.Id, CV.TrangThaiId, CV.DuKienTuNgay, CV.DuKienDenNgay, CV.GioCongDuKien,
           CAST(CASE WHEN CV.TrangThaiId <> 6 AND (@qt = 1 OR CV.NguoiTao = @iUserName OR DA.NguoiChuTriId = @me OR NTH.NguoiQuanLyId = @me
                    OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY Q WHERE Q.NguoiQuanLyId = @me AND Q.TaiKhoanId = CV.NguoiThucHienId AND ISNULL(Q.IsDeleted, 0) = 0)) THEN 1 ELSE 0 END AS bit) CoSua,
           CAST(CASE WHEN CV.TrangThaiId <> 6 AND (@qt = 1 OR CV.NguoiTao = @iUserName OR DA.NguoiChuTriId = @me OR NTH.NguoiQuanLyId = @me OR CV.NguoiThucHienId = @me OR CV.AssignTo = @me
                    OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY Q WHERE Q.NguoiQuanLyId = @me AND Q.TaiKhoanId = CV.NguoiThucHienId AND ISNULL(Q.IsDeleted, 0) = 0)) THEN 1 ELSE 0 END AS bit) CoChuyen,
           CAST(CASE WHEN CV.TrangThaiId <> 6 AND (CV.NguoiThucHienId = @me OR CV.AssignTo = @me) THEN 1 ELSE 0 END AS bit) CoGhiGio,
           (SELECT CAST(ISNULL(SUM(ISNULL(CT.SoGioCong, 0)), 0) AS float) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT WHERE CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0) GioDaGhi
    FROM dbo.DUAN_QUANLYCONGVIEC CV
    LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
    LEFT JOIN dbo.TAIKHOAN NTH ON NTH.Id = CV.NguoiThucHienId
    WHERE CV.Id = @iCongViecId AND ISNULL(CV.IsDeleted, 0) = 0;

END
GO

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
GO

CREATE OR ALTER PROCEDURE dbo.sp_QCV_XL_CapNhatNhanh
    @iUserName varchar(256), @iCongViecId uniqueidentifier,
    @iDenNgay date = NULL, @iNguoiThucHienId uniqueidentifier = NULL, @iAssignTo uniqueidentifier = NULL, @iBoAssign bit = 0,
    @iTuNgay date = NULL   -- 01/12/2026: kéo thả trên Lịch — dời cả ngày bắt đầu (cùng quyền với dời hạn)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 50301, N'Không xác định được tài khoản.', 1;
    DECLARE @tt int, @tu datetime, @den datetime, @nth uniqueidentifier, @as uniqueidentifier, @sua bit, @chuyen bit;
    SELECT @tt = CV.TrangThaiId, @tu = CV.DuKienTuNgay, @den = CV.DuKienDenNgay, @nth = CV.NguoiThucHienId, @as = CV.AssignTo FROM dbo.DUAN_QUANLYCONGVIEC CV WHERE CV.Id = @iCongViecId AND ISNULL(CV.IsDeleted, 0) = 0;
    IF @tt IS NULL THROW 50302, N'Không tìm thấy công việc.', 1;
    IF @tt = 6 THROW 50303, N'Việc đã hoàn thành — không sửa nhanh được.', 1;
    DECLARE @r TABLE (Id uniqueidentifier, TrangThaiId int, DuKienTuNgay datetime, DuKienDenNgay datetime, GioCongDuKien float, CoSua bit, CoChuyen bit, CoGhiGio bit, GioDaGhi float);
    INSERT @r EXEC dbo.sp_QCV_XL_ChiTiet_Quyen @iUserName, @iCongViecId;
    SELECT @sua = CoSua, @chuyen = CoChuyen FROM @r;
    IF (@iDenNgay IS NOT NULL OR @iTuNgay IS NOT NULL OR @iNguoiThucHienId IS NOT NULL) AND ISNULL(@sua, 0) = 0 THROW 50304, N'Bạn không có quyền dời hạn / đổi người thực hiện việc này (chỉ người giao việc, quản lý, chủ trì dự án).', 1;
    IF (@iAssignTo IS NOT NULL OR ISNULL(@iBoAssign, 0) = 1) AND ISNULL(@chuyen, 0) = 0 THROW 50305, N'Bạn không có quyền chuyển việc này.', 1;
    IF @iDenNgay IS NOT NULL AND COALESCE(@iTuNgay, CAST(@tu AS date)) IS NOT NULL AND @iDenNgay < COALESCE(@iTuNgay, CAST(@tu AS date)) THROW 50306, N'Hạn mới phải sau ngày bắt đầu dự kiến.', 1;
    IF @iTuNgay IS NOT NULL AND @iDenNgay IS NULL AND @den IS NOT NULL AND @iTuNgay > CAST(@den AS date) THROW 50309, N'Ngày bắt đầu mới phải trước hạn kết thúc.', 1;
    IF @iNguoiThucHienId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @iNguoiThucHienId AND ISNULL(IsDeleted, 0) = 0) THROW 50307, N'Không tìm thấy người thực hiện.', 1;
    IF @iAssignTo IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @iAssignTo AND ISNULL(IsDeleted, 0) = 0) THROW 50308, N'Không tìm thấy người được chuyển đến.', 1;

    DECLARE @nd nvarchar(1000) = N'';
    IF @iTuNgay IS NOT NULL AND (@tu IS NULL OR CAST(@tu AS date) <> @iTuNgay) SET @nd += N'Bắt đầu ' + ISNULL(CONVERT(varchar(10), @tu, 103), N'—') + N' → ' + CONVERT(varchar(10), @iTuNgay, 103) + N'; ';
    IF @iDenNgay IS NOT NULL AND (@den IS NULL OR CAST(@den AS date) <> @iDenNgay) SET @nd += N'Hạn ' + ISNULL(CONVERT(varchar(10), @den, 103), N'—') + N' → ' + CONVERT(varchar(10), @iDenNgay, 103) + N'; ';
    IF @iNguoiThucHienId IS NOT NULL AND ISNULL(@nth, '00000000-0000-0000-0000-000000000000') <> @iNguoiThucHienId
        SET @nd += N'Người thực hiện → ' + (SELECT LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))) FROM dbo.TAIKHOAN WHERE Id = @iNguoiThucHienId) + N'; ';
    IF @iAssignTo IS NOT NULL AND ISNULL(@as, '00000000-0000-0000-0000-000000000000') <> @iAssignTo
        SET @nd += N'Chuyển đến → ' + (SELECT LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))) FROM dbo.TAIKHOAN WHERE Id = @iAssignTo) + N'; ';
    IF ISNULL(@iBoAssign, 0) = 1 AND @as IS NOT NULL SET @nd += N'Bỏ chuyển đến; ';
    IF @nd = N'' BEGIN SELECT CAST(1 AS bit) Ok, N'Không có gì thay đổi.' ThongBao; RETURN; END

    UPDATE dbo.DUAN_QUANLYCONGVIEC SET
        DuKienDenNgay = CASE WHEN @iDenNgay IS NOT NULL THEN CAST(@iDenNgay AS datetime) ELSE DuKienDenNgay END,
        DuKienTuNgay = CASE WHEN @iTuNgay IS NOT NULL THEN CAST(@iTuNgay AS datetime) ELSE DuKienTuNgay END,
        NguoiThucHienId = ISNULL(@iNguoiThucHienId, NguoiThucHienId),
        TrangThaiId = CASE WHEN @iNguoiThucHienId IS NOT NULL AND TrangThaiId = 1 THEN 2 ELSE TrangThaiId END,
        AssignTo = CASE WHEN ISNULL(@iBoAssign, 0) = 1 THEN NULL ELSE ISNULL(@iAssignTo, AssignTo) END,
        NgaySua = GETDATE(), NguoiSua = @iUserName
    WHERE Id = @iCongViecId;
    INSERT dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NoiDung, CreatedBy)
    SELECT NEWID(), @iCongViecId, @tt, TrangThaiId, NguoiThucHienId, LEFT(N'[XULYNHANH] ' + @nd + N'bởi ' + @iUserName + N'.', 4000), @me FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId;
    SELECT CAST(1 AS bit) Ok, @nd ThongBao;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_QCV_XL_GhiGio
    @iUserName varchar(256), @iCongViecId uniqueidentifier, @iSoGio float, @iNgay date = NULL, @iNoiDung nvarchar(500) = NULL, @iIsOT bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @r TABLE (Id uniqueidentifier, TrangThaiId int, DuKienTuNgay datetime, DuKienDenNgay datetime, GioCongDuKien float, CoSua bit, CoChuyen bit, CoGhiGio bit, GioDaGhi float);
    INSERT @r EXEC dbo.sp_QCV_XL_ChiTiet_Quyen @iUserName, @iCongViecId;
    IF NOT EXISTS (SELECT 1 FROM @r) THROW 50311, N'Không tìm thấy công việc.', 1;
    IF NOT EXISTS (SELECT 1 FROM @r WHERE CoGhiGio = 1) THROW 50312, N'Chỉ người thực hiện hoặc người được chuyển đến mới ghi giờ cho việc này (việc chưa hoàn thành).', 1;
    IF @iSoGio IS NULL OR @iSoGio < 0.25 OR @iSoGio > 16 THROW 50313, N'Số giờ phải từ 0,25 đến 16.', 1;
    SET @iNgay = ISNULL(@iNgay, CAST(GETDATE() AS date));
    IF @iNgay > CAST(GETDATE() AS date) OR @iNgay < DATEADD(DAY, -7, CAST(GETDATE() AS date)) THROW 50314, N'Chỉ ghi giờ cho hôm nay hoặc 7 ngày trước.', 1;
    DECLARE @luc datetime = DATEADD(SECOND, DATEDIFF(SECOND, CAST(GETDATE() AS date), GETDATE()), CAST(@iNgay AS datetime));
    INSERT dbo.DUAN_QUANLYCONGVIEC_CHITIET (Id, TenCongViecCon, SoGioCong, NgayHoanThanh, CongViecId, TrangThaiId, NgayTao, NguoiTao, IsActived, IsDeleted, IsOT, LyDoOT)
    VALUES (NEWID(), LEFT(ISNULL(NULLIF(LTRIM(RTRIM(@iNoiDung)), N''), N'Ghi giờ nhanh'), 500), @iSoGio, @luc, @iCongViecId, 6, GETDATE(), @iUserName, 1, 0, ISNULL(@iIsOT, 0), CASE WHEN @iIsOT = 1 THEN LEFT(@iNoiDung, 500) END);
    SELECT CAST(1 AS bit) Ok, (SELECT GioDaGhi FROM @r) + @iSoGio TongGio, (SELECT GioCongDuKien FROM @r) GioDuKien;
END
GO
