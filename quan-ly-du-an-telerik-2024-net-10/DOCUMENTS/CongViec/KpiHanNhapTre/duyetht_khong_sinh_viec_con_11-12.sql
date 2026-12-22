/* 11/12/2026 — Duyệt hoàn thành KHÔNG tự sinh việc con «Duyệt hoàn thành: …» nữa.
   Chủ dự án (ảnh tài khoản hieutc): «khi duyệt hoàn thành thì nó tự phát sinh công việc chi tiết … nếu đúng như vậy là sai luồng».
   Kiểm PROD 11/12: 17 việc tự sinh (30/11–02/12; hieutc 11, sontc 4, vietlq 1, caotvt 1), mỗi việc gắn ParentId = việc chính của nhân viên
   → việc chính của nhân viên mất «cấp lá» nên giờ nhân viên trên đó KHÔNG vào KPI (vd vunht 286 giờ, thanglv 336 giờ),
   còn giờ người duyệt bị tính 2 lần (việc tự sinh = giờ tự làm + giờ duyệt chia tự động fn_CV_GioDuyetBQNgay2).
   Theo quy tắc hiện hành (đặc tả 10/12 + «Theo file mô tả» 11/12) giờ duyệt TỰ TÍNH từ giờ việc được duyệt ÷ số người duyệt → không ghi thành việc.
   Sửa:
   - sp_QCV_DUYETHT_GhiGio: chỉ ghi DUAN_QUANLYCONGVIEC_DUYETHT (ngày duyệt, người duyệt thực tế, SoGioDuyet để tham khảo), không tạo việc /
     chi tiết; nếu việc này còn việc tự sinh cũ thì xoá mềm luôn (duyệt lại = tự dọn). Giữ kiểm quyền người duyệt.
   - sp_QCV_DUYETHT_DuyetNhanh: bỏ chặn «giờ của bạn vượt giờ khoán còn lại» (giờ người duyệt không còn ghi vào việc) — vá trên định nghĩa sống.
   Dọn dữ liệu cũ: tệp riêng `duyetht_don_viec_tusinh_11-12.sql` (sao lưu + phục hồi).
   Idempotent. DEV: ĐÃ CHẠY 11/12/2026. PROD: ĐÃ CHẠY 11/12/2026 («Chạy PROD»), md5 DEV = PROD (DuyetNhanh C04AF4B6, GhiGio 4E0EBC09). */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYETHT_GhiGio
    @iCongViecId uniqueidentifier, @iUserName varchar(256), @iSoGio decimal(6, 2),
    @iNoiDung nvarchar(1000) = NULL, @iLAT decimal(12, 8) = NULL, @iLON decimal(12, 8) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @ten nvarchar(500), @nth uniqueidentifier;
    SELECT @ten = TenCongViec, @nth = NguoiThucHienId FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
    IF @ten IS NULL THROW 50021, N'Không tìm thấy công việc.', 1;
    IF @me IS NULL THROW 50022, N'Không xác định được tài khoản.', 1;
    IF @me = @nth THROW 50023, N'Người thực hiện không tự duyệt hoàn thành việc của mình.', 1;
    DECLARE @nd uniqueidentifier, @tenNd nvarchar(300);
    SELECT @nd = COALESCE(d.NguoiDuyetId, dbo.fn_QCV_NguoiDuyetMacDinh(@nth)) FROM (SELECT 1 x) z LEFT JOIN dbo.DUAN_QUANLYCONGVIEC_DUYETHT d ON d.CongViecId = @iCongViecId;
    IF NOT (@me = @nd OR (@nd IS NULL AND @iUserName = 'ceo'))
    BEGIN
        SELECT @tenNd = LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @nd;
        DECLARE @tb nvarchar(400) = N'Chỉ người duyệt hoàn thành (' + ISNULL(@tenNd, N'CEO') + N') mới ghi nhận duyệt hoàn thành cho việc này.';
        THROW 50026, @tb, 1;
    END
    IF @iSoGio IS NOT NULL AND (@iSoGio < 0 OR @iSoGio > 24) THROW 50024, N'Số giờ duyệt phải từ 0 đến 24.', 1;

    BEGIN TRAN;
    -- việc tự sinh cũ (trước 11/12) của việc này: xoá mềm để việc chính của nhân viên trở lại cấp lá
    DECLARE @cvCu uniqueidentifier, @ctCu uniqueidentifier;
    SELECT @cvCu = CongViecDuyetId, @ctCu = ChiTietDuyetId FROM dbo.DUAN_QUANLYCONGVIEC_DUYETHT WHERE CongViecId = @iCongViecId;
    IF @ctCu IS NOT NULL UPDATE dbo.DUAN_QUANLYCONGVIEC_CHITIET SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @ctCu AND ISNULL(IsDeleted, 0) = 0;
    IF @cvCu IS NOT NULL UPDATE dbo.DUAN_QUANLYCONGVIEC SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @iUserName
        WHERE Id = @cvCu AND ParentId = @iCongViecId AND TenCongViec LIKE N'Duyệt hoàn thành: %' AND ISNULL(IsDeleted, 0) = 0;
    MERGE dbo.DUAN_QUANLYCONGVIEC_DUYETHT t USING (SELECT @iCongViecId CongViecId) s ON t.CongViecId = s.CongViecId
    WHEN MATCHED THEN UPDATE SET NgayDuyet = GETDATE(), NguoiDuyetThucTeId = @me, SoGioDuyet = @iSoGio, NoiDungDuyet = @iNoiDung, CongViecDuyetId = NULL, ChiTietDuyetId = NULL
    WHEN NOT MATCHED THEN INSERT (CongViecId, NgayDuyet, NguoiDuyetThucTeId, SoGioDuyet, NoiDungDuyet, CongViecDuyetId, ChiTietDuyetId)
         VALUES (@iCongViecId, GETDATE(), @me, @iSoGio, @iNoiDung, NULL, NULL);
    COMMIT;
    EXEC dbo.sp_QCV_DUYETHT_Lay @iCongViecId, @iUserName;
END
GO
/* 11/12/2026 — Duyệt hoàn thành: hỏi xác nhận lại + cho sửa ngày hoàn thành (chủ dự án «xác nhận hoàn thành, cho phép sửa ngày hoàn thành»,
   «khi duyệt hoàn thành thì hỏi xác nhận lại»). Trễ hạn KPI tính theo ngày hoàn thành đã xác nhận (kpi_han_nhaptre_khongtru_11-12.py).
   - sp_QCV_DUYETHT_DuyetNhanh: + @iNgayHoanThanh date = NULL (không sau hôm nay) → ThucTeDenNgay; lịch sử ghi ngày + ngày cũ. Thiếu tham số = như cũ.
   - sp_QCV_DUYETHT_CuaToi: + cột ThucTeDenNgay, NgayTao (thêm cuối, không đổi cột cũ).
   Idempotent (CREATE OR ALTER). Bản trước: DEV = PROD (md5 DuyetNhanh 624d81fe…, CuaToi c1a94117…) — phục hồi: _saoluu trong thư mục này.
   DEV: ĐÃ CHẠY 11/12/2026.  PROD: chưa (chờ chủ dự án «chạy PROD»). */
/* 03/12/2026 — 3) sp_QCV_DUYETHT_DuyetNhanh: ceo TOÀN QUYỀN duyệt hoàn thành nhanh (bỏ điều kiện AssignTo / khác NTH riêng cho ceo); các điều kiện sẵn sàng (chi tiết xong, kiểm thử đạt, giờ khoán) giữ nguyên.
   Bản cũ: _saoluu_DuyetHtNhanh_truoc_03-12.sql */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYETHT_DuyetNhanh
    @iCongViecId uniqueidentifier, @iUserName varchar(256), @iSoGio decimal(6, 2) = NULL,
    @iNoiDung nvarchar(1000) = NULL, @iLAT decimal(12, 8) = NULL, @iLON decimal(12, 8) = NULL,
    @iNgayHoanThanh date = NULL   -- 11/12/2026: người duyệt xác nhận / sửa ngày hoàn thành (không sau hôm nay); NULL = như cũ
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
    IF @iNgayHoanThanh > CAST(GETDATE() AS date) THROW 50037, N'Ngày hoàn thành không được sau hôm nay.', 1;
    DECLARE @ttdCu datetime = (SELECT ThucTeDenNgay FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId);
    IF @iSoGio IS NULL SELECT @iSoGio = CAST(ROUND(CASE WHEN TongGio * 0.1 < 0.25 THEN 0.25 WHEN TongGio * 0.1 > 2 THEN 2 ELSE TongGio * 0.1 END * 4, 0) / 4 AS decimal(6, 2)) FROM dbo.fn_QCV_TinhTrangDuyet(@iCongViecId);
    -- 11/12/2026: bỏ chặn «giờ của bạn vượt giờ khoán còn lại» — giờ người duyệt không còn ghi thành việc (giờ duyệt tự tính)
    BEGIN TRAN;
    UPDATE dbo.DUAN_QUANLYCONGVIEC
       SET TrangThaiId = 6, IsXacNhan = 1, AssignTo = NguoiThucHienId, NgayHoanThanh = ISNULL(NgayHoanThanh, GETDATE()),
           ThucTeDenNgay = CASE WHEN @iNgayHoanThanh IS NOT NULL THEN CAST(@iNgayHoanThanh AS datetime) ELSE ISNULL(ThucTeDenNgay, GETDATE()) END, NgaySua = GETDATE(), NguoiSua = @iUserName   -- cùng các cột sp_HoanThanhViecChinh + AssignTo như Update(IsDuyet)
     WHERE Id = @iCongViecId;
    INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NoiDung, CreatedBy, CreatedDate)
    VALUES (NEWID(), @iCongViecId, @tt, 6, @nth, LEFT(CONCAT(N'[TRANGTHAI] Chuyển trạng thái ', @tt, N' → 6 (duyệt hoàn thành nhanh) bởi ', @iUserName, ISNULL(N': ' + NULLIF(@iNoiDung, N''), N''),
        CASE WHEN @iNgayHoanThanh IS NOT NULL THEN CONCAT(N' — ngày hoàn thành ', CONVERT(varchar(10), @iNgayHoanThanh, 103), CASE WHEN @ttdCu IS NOT NULL AND CAST(@ttdCu AS date) <> @iNgayHoanThanh THEN CONCAT(N' (sửa từ ', CONVERT(varchar(10), @ttdCu, 103), N')') ELSE N'' END) ELSE N'' END), 1000), @me, GETDATE());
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
