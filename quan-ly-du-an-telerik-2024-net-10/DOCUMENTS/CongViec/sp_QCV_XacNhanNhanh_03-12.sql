/* 03/12/2026 — XÁC NHẬN NHANH việc chờ xác nhận ngay trên cột thao tác (màn Phân việc), không mở popup.
   1) sp_QCV_DUYET_Moi: cùng quyền với nút «Phê duyệt» của popup — người CÓ quyền duyệt (fn_QCV_CoQuyenDuyet: ceo · người duyệt ·
      quản lý của NTH; khác NTH) xác nhận được, không bắt buộc AssignTo = mình. Kiểm tra khác giữ nguyên (đã xác nhận, chưa có NTH). Ghi lịch sử như cũ.
   2) sp_QCV_CoQuyenDuyet_TheoDs: thêm cột SanSangXN = đúng điều kiện trên (BE điền MODELQuanLyCongViec.SanSangXacNhan → nút trên dòng).
   3) sp_QCV_DUYETHT_DuyetNhanh + cờ SanSangHT: ceo toàn quyền duyệt hoàn thành nhanh khi việc đủ điều kiện.
   ceo TOÀN QUYỀN: xác nhận nhanh mọi việc chờ xác nhận có Người thực hiện (kể cả việc của chính ceo).
   CREATE OR ALTER, chạy lại được. Tạo y hệt trên PROD và DEV. Bản cũ: _saoluu_XacNhanNhanh_truoc_03-12.sql */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYET_Moi @iCongViecId uniqueidentifier, @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tt int, @nth uniqueidentifier, @kt uniqueidentifier, @xn bit, @co bit, @at uniqueidentifier;
    SELECT @tt = TrangThaiId, @nth = NguoiThucHienId, @kt = NguoiKiemTraId, @xn = ISNULL(IsXacNhan, 0), @co = 1, @at = AssignTo
    FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
    IF @co IS NULL THROW 50061, N'Không tìm thấy công việc.', 1;
    -- 03/12/2026: XÁC NHẬN NHANH việc chờ xác nhận — như nút «Phê duyệt» của popup: AssignTo = tôi HOẶC tôi có quyền duyệt việc này
    --   (fn_QCV_CoQuyenDuyet: ceo · người duyệt được chọn/mặc định · quản lý của NTH; khác NTH — kiểm ở THROW 50064 bên dưới).
    IF @me IS NULL THROW 50065, N'Không xác định được người đăng nhập.', 1;
    IF @xn = 1 THROW 50062, N'Công việc đã được duyệt (xác nhận) trước đó.', 1;
    IF @nth IS NULL THROW 50063, N'Chưa có Người thực hiện — mở chi tiết để phân công rồi phê duyệt.', 1;
    -- 03/12/2026: ceo TOÀN QUYỀN — xác nhận được mọi việc chờ xác nhận (kể cả việc ceo là Người thực hiện)
    IF @iUserName <> 'ceo' AND dbo.fn_QCV_CoQuyenDuyet(@iCongViecId, @iUserName) = 0 THROW 50064, N'Bạn không có quyền phê duyệt việc này (phải là quản lý/người duyệt và khác Người thực hiện).', 1;
    DECLARE @moi int = CASE WHEN ISNULL(@tt, 1) <= 1 THEN 2 ELSE @tt END;
    BEGIN TRAN;
    -- như popup (qlcvApplyTransferDefaults): Người kiểm tra trống → người duyệt
    UPDATE dbo.DUAN_QUANLYCONGVIEC SET IsXacNhan = 1, AssignTo = NguoiThucHienId, TrangThaiId = @moi, NguoiKiemTraId = ISNULL(NguoiKiemTraId, @me),
           NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @iCongViecId;
    SET @kt = ISNULL(@kt, @me);
    INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NguoiKiemTraId, NoiDung, CreatedBy, CreatedDate)
    VALUES (NEWID(), @iCongViecId, @tt, @moi, @nth, @kt, CONCAT(N'[XACNHAN] Xác nhận công việc (duyệt nhanh) bởi ', @iUserName, N'.'), @me, GETDATE());
    IF ISNULL(@tt, 0) <> @moi
        INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NguoiKiemTraId, NoiDung, CreatedBy, CreatedDate)
        VALUES (NEWID(), @iCongViecId, @tt, @moi, @nth, @kt, CONCAT(N'[TRANGTHAI] Chuyển trạng thái ', @tt, N' → ', @moi, N' (duyệt nhanh) bởi ', @iUserName, N'.'), @me, GETDATE());
    COMMIT;
    SELECT CAST(1 AS bit) Ok;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_CoQuyenDuyet_TheoDs
    @iIds NVARCHAR(MAX),          -- danh sách Id công việc, cách nhau dấu phẩy
    @iUserName VARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    -- 02/12/2026 lượt 2: thêm SanSangHT = đủ điều kiện DUYỆT HOÀN THÀNH NHANH (nút trên cột thao tác) — cùng điều kiện sp_QCV_DUYETHT_DuyetNhanh:
    --   AssignTo = tôi, có quyền duyệt (fn_QCV_CoQuyenDuyet), đã sẵn sàng (fn_QCV_TinhTrangDuyet.ChuaSanSang IS NULL). Cột cũ giữ nguyên.
    SELECT CV.Id AS CongViecId, Q.CoQuyenDuyet,
           CAST(CASE WHEN ((Q.CoQuyenDuyet = 1 AND CV.AssignTo = @me AND ISNULL(CV.NguoiThucHienId, '00000000-0000-0000-0000-000000000000') <> @me) OR @iUserName = 'ceo')   -- 03/12: ceo toàn quyền
                      AND T.ChuaSanSang IS NULL
                      AND (K.GioConLai IS NULL OR T.GioMacDinh <= K.GioConLai)   -- như sp_QCV_DUYETHT_DuyetNhanh: giờ duyệt mặc định không vượt giờ khoán còn lại
                 THEN 1 ELSE 0 END AS bit) AS SanSangHT
           -- 03/12/2026: SanSangXN = xác nhận nhanh việc chờ xác nhận (như sp_QCV_DUYET_Moi)
           , CAST(CASE WHEN ISNULL(CV.IsXacNhan, 0) = 0 AND CV.NguoiThucHienId IS NOT NULL
                        AND (@iUserName = 'ceo' OR (Q.CoQuyenDuyet = 1 AND CV.NguoiThucHienId <> @me))   -- ceo toàn quyền
                  THEN 1 ELSE 0 END AS bit) AS SanSangXN
    FROM (SELECT DISTINCT TRY_CONVERT(uniqueidentifier, LTRIM(RTRIM(value))) AS Id FROM STRING_SPLIT(@iIds, ',')) X
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = X.Id AND ISNULL(CV.IsDeleted, 0) = 0 AND CV.TrangThaiId <> 6
    CROSS APPLY (SELECT dbo.fn_QCV_CoQuyenDuyet(CV.Id, @iUserName) AS CoQuyenDuyet) Q
    OUTER APPLY (SELECT TOP 1 ChuaSanSang,
                        CAST(ROUND(CASE WHEN TongGio * 0.1 < 0.25 THEN 0.25 WHEN TongGio * 0.1 > 2 THEN 2 ELSE TongGio * 0.1 END * 4, 0) / 4 AS decimal(6, 2)) AS GioMacDinh
                 FROM dbo.fn_QCV_TinhTrangDuyet(CV.Id)) T
    OUTER APPLY (SELECT TOP 1 GioConLai FROM dbo.fn_QCV_GioKhoan(CV.Id)) K
    WHERE X.Id IS NOT NULL;
END
GO
/* 03/12/2026 — 3) sp_QCV_DUYETHT_DuyetNhanh: ceo TOÀN QUYỀN duyệt hoàn thành nhanh (bỏ điều kiện AssignTo / khác NTH riêng cho ceo); các điều kiện sẵn sàng (chi tiết xong, kiểm thử đạt, giờ khoán) giữ nguyên.
   Bản cũ: _saoluu_DuyetHtNhanh_truoc_03-12.sql */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYETHT_DuyetNhanh
    @iCongViecId uniqueidentifier, @iUserName varchar(256), @iSoGio decimal(6, 2) = NULL,
    @iNoiDung nvarchar(1000) = NULL, @iLAT decimal(12, 8) = NULL, @iLON decimal(12, 8) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tt int, @nth uniqueidentifier, @ten nvarchar(500), @lydo nvarchar(200), @at uniqueidentifier;
    SELECT @tt = TrangThaiId, @nth = NguoiThucHienId, @ten = TenCongViec, @at = AssignTo FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
    IF @ten IS NULL THROW 50031, N'Không tìm thấy công việc.', 1;
    -- Duyệt nhanh: CHỈ người đang được chuyển xử lý (AssignTo) của công việc (yêu cầu người dùng 30/11/2026)
    -- 03/12/2026: ceo TOÀN QUYỀN — duyệt nhanh cả khi việc không chuyển đến ceo
    IF @me IS NULL OR (@iUserName <> 'ceo' AND ISNULL(@at, '00000000-0000-0000-0000-000000000000') <> @me) THROW 50035, N'Chỉ người đang được chuyển xử lý (AssignTo) mới duyệt nhanh việc này — người thực hiện cần "Chuyển xử lý đến" bạn.', 1;
    IF @tt = 6 THROW 50032, N'Công việc đã hoàn thành.', 1;
    IF @iUserName <> 'ceo' AND dbo.fn_QCV_CoQuyenDuyet(@iCongViecId, @iUserName) = 0 THROW 50033, N'Bạn không có quyền duyệt hoàn thành việc này (phải là người duyệt/quản lý và khác Người thực hiện).', 1;
    SELECT @lydo = ChuaSanSang FROM dbo.fn_QCV_TinhTrangDuyet(@iCongViecId);
    IF @lydo IS NOT NULL THROW 50034, @lydo, 1;
    IF @iSoGio IS NULL SELECT @iSoGio = CAST(ROUND(CASE WHEN TongGio * 0.1 < 0.25 THEN 0.25 WHEN TongGio * 0.1 > 2 THEN 2 ELSE TongGio * 0.1 END * 4, 0) / 4 AS decimal(6, 2)) FROM dbo.fn_QCV_TinhTrangDuyet(@iCongViecId);
    DECLARE @conLaiN decimal(9, 2), @khoanN decimal(9, 2); SELECT @conLaiN = GioConLai, @khoanN = GioKhoan FROM dbo.fn_QCV_GioKhoan(@iCongViecId);
    IF @conLaiN IS NOT NULL AND @iSoGio > @conLaiN
    BEGIN
        DECLARE @tbN nvarchar(400) = CONCAT(N'Giờ của bạn (', FORMAT(@iSoGio, '0.##'), N') vượt giờ công khoán còn lại của việc chính (còn ', FORMAT(@conLaiN, '0.##'), N' / khoán ', FORMAT(@khoanN, '0.##'), N' giờ) — giảm giờ hoặc nhập 0.');
        THROW 50036, @tbN, 1;
    END

    BEGIN TRAN;
    UPDATE dbo.DUAN_QUANLYCONGVIEC
       SET TrangThaiId = 6, IsXacNhan = 1, AssignTo = NguoiThucHienId, NgayHoanThanh = ISNULL(NgayHoanThanh, GETDATE()),
           ThucTeDenNgay = ISNULL(ThucTeDenNgay, GETDATE()), NgaySua = GETDATE(), NguoiSua = @iUserName   -- cùng các cột sp_HoanThanhViecChinh + AssignTo như Update(IsDuyet)
     WHERE Id = @iCongViecId;
    INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NoiDung, CreatedBy, CreatedDate)
    VALUES (NEWID(), @iCongViecId, @tt, 6, @nth, LEFT(CONCAT(N'[TRANGTHAI] Chuyển trạng thái ', @tt, N' → 6 (duyệt hoàn thành nhanh) bởi ', @iUserName, ISNULL(N': ' + NULLIF(@iNoiDung, N''), N'')), 1000), @me, GETDATE());
    COMMIT;
    -- Giờ duyệt chỉ ghi khi người bấm duyệt là CHÍNH người duyệt hoàn thành; quản lý khác/CEO duyệt hộ thì không ghi giờ
    IF EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cv LEFT JOIN dbo.DUAN_QUANLYCONGVIEC_DUYETHT d ON d.CongViecId = cv.Id
               CROSS APPLY (SELECT COALESCE(d.NguoiDuyetId, dbo.fn_QCV_NguoiDuyetMacDinh(cv.NguoiThucHienId)) nd) x
               WHERE cv.Id = @iCongViecId AND (x.nd = @me OR (x.nd IS NULL AND @iUserName = 'ceo')))
        EXEC dbo.sp_QCV_DUYETHT_GhiGio @iCongViecId, @iUserName, @iSoGio, @iNoiDung, @iLAT, @iLON;
    ELSE
    BEGIN
        MERGE dbo.DUAN_QUANLYCONGVIEC_DUYETHT t USING (SELECT @iCongViecId CongViecId) s ON t.CongViecId = s.CongViecId
        WHEN MATCHED THEN UPDATE SET NgayDuyet = GETDATE(), NguoiDuyetThucTeId = @me, NoiDungDuyet = @iNoiDung
        WHEN NOT MATCHED THEN INSERT (CongViecId, NgayDuyet, NguoiDuyetThucTeId, NoiDungDuyet) VALUES (@iCongViecId, GETDATE(), @me, @iNoiDung);
        EXEC dbo.sp_QCV_DUYETHT_Lay @iCongViecId, @iUserName;
    END
END
GO
