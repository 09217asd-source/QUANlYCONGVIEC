/* 11/12/2026 — Duyệt hoàn thành: hỏi xác nhận lại + cho sửa ngày hoàn thành (chủ dự án «xác nhận hoàn thành, cho phép sửa ngày hoàn thành»,
   «khi duyệt hoàn thành thì hỏi xác nhận lại»). Trễ hạn KPI tính theo ngày hoàn thành đã xác nhận (kpi_han_nhaptre_khongtru_11-12.py).
   - sp_QCV_DUYETHT_DuyetNhanh: + @iNgayHoanThanh date = NULL (không sau hôm nay) → ThucTeDenNgay; lịch sử ghi ngày + ngày cũ. Thiếu tham số = như cũ.
   - sp_QCV_DUYETHT_CuaToi: + cột ThucTeDenNgay, NgayTao (thêm cuối, không đổi cột cũ).
   Idempotent (CREATE OR ALTER). Bản trước: DEV = PROD (md5 DuyetNhanh 624d81fe…, CuaToi c1a94117…) — phục hồi: _saoluu trong thư mục này.
   DEV: ĐÃ CHẠY 11/12/2026.  PROD: ĐÃ CHẠY 11/12/2026 (chủ dự án «Chạy PROD»), md5 DEV = PROD (DuyetNhanh C8441792, CuaToi B809C2F0). */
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
    DECLARE @conLaiN decimal(9, 2), @khoanN decimal(9, 2); SELECT @conLaiN = GioConLai, @khoanN = GioKhoan FROM dbo.fn_QCV_GioKhoan(@iCongViecId);
    IF @conLaiN IS NOT NULL AND @iSoGio > @conLaiN
    BEGIN
        DECLARE @tbN nvarchar(400) = CONCAT(N'Giờ của bạn (', FORMAT(@iSoGio, '0.##'), N') vượt giờ công khoán còn lại của việc chính (còn ', FORMAT(@conLaiN, '0.##'), N' / khoán ', FORMAT(@khoanN, '0.##'), N' giờ) — giảm giờ hoặc nhập 0.');
        THROW 50036, @tbN, 1;
    END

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
/* Danh sách duyệt (bản đầy đủ cho màn duyệt nhanh): thêm giờ gợi ý, kiểm thử, lý do chưa sẵn sàng, quyền duyệt */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYETHT_CuaToi @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    ;WITH ung AS (   -- lọc trạng thái trước rồi mới tính người duyệt (nhanh)
        SELECT cv.Id, cv.TenCongViec, cv.DuAnId, cv.TrangThaiId, cv.DuKienDenNgay, cv.NguoiThucHienId, cv.NgayHoanThanh, cv.GioCongDuKien, cv.ThucTeDenNgay, cv.NgayTao,
               cv.AssignTo, d.NguoiDuyetId, d.NgayDuyet, d.SoGioDuyet, d.NguoiDuyetThucTeId
        FROM dbo.DUAN_QUANLYCONGVIEC cv LEFT JOIN dbo.DUAN_QUANLYCONGVIEC_DUYETHT d ON d.CongViecId = cv.Id
        WHERE @me IS NOT NULL AND ISNULL(cv.IsDeleted, 0) = 0 AND cv.ParentId IS NULL AND cv.NguoiThucHienId <> @me
          AND ((cv.TrangThaiId IN (3, 4, 5) AND cv.AssignTo = @me)       -- chờ duyệt: chỉ việc đang chuyển xử lý (AssignTo) cho tôi
               OR (cv.TrangThaiId = 6 AND d.NguoiDuyetThucTeId = @me AND d.NgayDuyet >= DATEADD(day, -30, GETDATE())))
    )
    SELECT TOP (300) u.Id, u.TenCongViec, da.TenDuAn, u.TrangThaiId, st.TenGoi TenTrangThai, u.DuKienDenNgay, u.GioCongDuKien,
           LTRIM(CONCAT(th.HoLot, N' ', th.Ten)) TenNguoiThucHien,
           CASE WHEN u.NguoiDuyetId IS NOT NULL THEN 'CHON' ELSE 'MACDINH' END Nguon,
           u.NgayDuyet, u.SoGioDuyet, k.SoChiTiet, k.SoXong, k.TongGio, k.SoTest, k.SoTestDat, k.SoLoiMo,
           COALESCE(k.ChuaSanSang, CASE WHEN u.TrangThaiId <> 6 AND dbo.fn_QCV_CoQuyenDuyet(u.Id, @iUserName) = 0
                THEN N'Bạn là người xử lý (AssignTo) nhưng không có quyền duyệt hoàn thành — chuyển cho quản lý/người duyệt' END) ChuaSanSang,
           CAST(CASE WHEN COALESCE(u.NguoiDuyetId, dbo.fn_QCV_NguoiDuyetMacDinh(u.NguoiThucHienId)) = @me THEN 1 ELSE 0 END AS bit) LaNguoiDuyet,
           CAST(FLOOR(CASE WHEN kh.GioConLai IS NOT NULL AND kh.GioConLai < x2.GoiY THEN kh.GioConLai ELSE x2.GoiY END * 4) / 4 AS decimal(6, 2)) GioDeXuat,
           kh.GioKhoan, kh.GioDaDung, kh.GioConLai,
           CASE WHEN u.TrangThaiId = 6 THEN 'DADUYET' ELSE 'CHO' END Nhom,
           u.ThucTeDenNgay, u.NgayTao   -- 11/12/2026: hộp xác nhận duyệt hoàn thành (ngày hoàn thành gợi ý + hạn tính khi nhập trễ)
    FROM ung u
    CROSS APPLY dbo.fn_QCV_TinhTrangDuyet(u.Id) k
    CROSS APPLY (SELECT ROUND(CASE WHEN k.TongGio * 0.1 < 0.25 THEN 0.25 WHEN k.TongGio * 0.1 > 2 THEN 2 ELSE k.TongGio * 0.1 END * 4, 0) / 4 GoiY) x2
    OUTER APPLY dbo.fn_QCV_GioKhoan(u.Id) kh
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = u.DuAnId
    LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC st ON st.Id = u.TrangThaiId
    LEFT JOIN dbo.TAIKHOAN th ON th.Id = u.NguoiThucHienId
    WHERE (u.TrangThaiId IN (4, 5) OR u.TrangThaiId = 6 OR (u.TrangThaiId = 3 AND k.SoChiTiet > 0 AND k.SoChiTiet = k.SoXong))
    ORDER BY CASE WHEN u.TrangThaiId = 6 THEN 1 ELSE 0 END, CASE WHEN k.ChuaSanSang IS NULL THEN 0 ELSE 1 END, u.DuKienDenNgay;
END
GO
