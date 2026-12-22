/* ============================================================================
   Bổ sung dữ liệu DUYỆT GIỜ CÔNG từ 01/01/2026 cho Phòng Dự Án — người duyệt vietlq (11/12/2026)
   Chủ dự án 11/12: «việc mặc định trong phòng đều do vietlq duyệt cả, hãy bổ sung dữ liệu này, từ đầu năm».
   - Phạm vi: dòng giờ (DUAN_QUANLYCONGVIEC_CHITIET) chưa duyệt, NgayHoanThanh từ 01/01/2026 đến hết hôm nay, việc chưa xoá,
     người ghi thuộc Phòng Dự Án (624D71DC…) hoặc có người duyệt mặc định = vietlq (fn_QCV_NguoiDuyetMacDinh) hoặc việc có
     người kiểm tra = vietlq; KHÔNG gồm dòng của chính vietlq, KHÔNG gồm dòng đã bị trả lại (LyDoTraGio).
     Đo PROD trước khi chạy: tannd 706 dòng / 1.980 giờ · tramttb 329 / 2.038 · tailt 284 / 1.096.
   - Ghi: DuyetGio = 1, NguoiDuyetGio = 'vietlq', NgayDuyetGio = lúc chạy. Không đổi số giờ, không đổi lương / Sổ lương.
   - Ảnh hưởng: điểm tích luỹ từ 12/2026 tính giờ đã duyệt → T12 của 3 người có giờ; giờ duyệt bình quân của vietlq (chuyên cần);
     dòng đã duyệt không xoá được ở «Xoá chi tiết» (luồng sẵn có); Lập đợt thanh toán hợp đồng theo giờ duyệt (chỉ khi bấm lập).
   - Sau đó tính lại chuyên cần từ 01/11/2026 + điểm tháng T1–T12/2026 (chưa chốt) cho 4 người.
   Idempotent (chỉ dòng chưa duyệt; sao lưu chỉ tạo một lần).
   ĐÃ CHẠY: PROD 11/12/2026 ✓ (chủ dự án «Duyệt, chạy PROD» + yêu cầu bổ sung) · DEV: không cần (DEV không có dữ liệu 2026 của phòng)
   PHỤC HỒI:
     UPDATE d SET DuyetGio = b.DuyetGio, NguoiDuyetGio = b.NguoiDuyetGio, NgayDuyetGio = b.NgayDuyetGio
     FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_duyetviet_20261211 b ON b.Id = d.Id;
     rồi chạy lại khối 3 (hoặc trả HR_DIEMTHANG / HR_DIEMCHUYENCAN_NGAY từ _bk_*_duyetviet_20261211).
   ============================================================================ */
SET XACT_ABORT ON;
DECLARE @v uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = 'vietlq' AND ISNULL(IsDeleted, 0) = 0),
        @pb uniqueidentifier = '624D71DC-CA68-4210-860E-43F82EA2B38F',
        @denEx datetime = DATEADD(DAY, 1, CAST(CAST(GETDATE() AS date) AS datetime));
IF @v IS NULL THROW 50990, N'Không thấy tài khoản vietlq.', 1;

IF OBJECT_ID('dbo._bk_HR_DIEMTHANG_duyetviet_20261211') IS NULL
    SELECT * INTO dbo._bk_HR_DIEMTHANG_duyetviet_20261211 FROM dbo.HR_DIEMTHANG WHERE Nam = 2026;
IF OBJECT_ID('dbo._bk_HR_DIEMTHANG_DUAN_duyetviet_20261211') IS NULL
    SELECT x.* INTO dbo._bk_HR_DIEMTHANG_DUAN_duyetviet_20261211 FROM dbo.HR_DIEMTHANG_DUAN x JOIN dbo.HR_DIEMTHANG d ON d.Id = x.DiemThangId WHERE d.Nam = 2026;
IF OBJECT_ID('dbo._bk_HR_DIEMCHUYENCAN_NGAY_duyetviet_20261211') IS NULL
    SELECT * INTO dbo._bk_HR_DIEMCHUYENCAN_NGAY_duyetviet_20261211 FROM dbo.HR_DIEMCHUYENCAN_NGAY;

/* 1. danh sách dòng cần duyệt */
SELECT d.Id, d.DuyetGio, d.NguoiDuyetGio, d.NgayDuyetGio, d.NguoiTao, d.SoGioCong
INTO #ds
FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d
JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
JOIN dbo.TAIKHOAN n ON n.UserName = d.NguoiTao
WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.DuyetGio, 0) = 0 AND d.LyDoTraGio IS NULL
  AND d.NgayHoanThanh >= '2026-01-01' AND d.NgayHoanThanh < @denEx
  AND n.Id <> @v
  AND (n.PhongBanId = @pb OR c.NguoiKiemTraId = @v OR dbo.fn_QCV_NguoiDuyetMacDinh(n.Id) = @v);

/* 2. sao lưu + ghi */
BEGIN TRAN;
IF OBJECT_ID('dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_duyetviet_20261211') IS NULL
    SELECT Id, DuyetGio, NguoiDuyetGio, NgayDuyetGio, NguoiTao, SoGioCong, GETDATE() NgaySaoLuu
    INTO dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_duyetviet_20261211 FROM #ds;
ELSE
    INSERT dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_duyetviet_20261211 (Id, DuyetGio, NguoiDuyetGio, NgayDuyetGio, NguoiTao, SoGioCong, NgaySaoLuu)
    SELECT Id, DuyetGio, NguoiDuyetGio, NgayDuyetGio, NguoiTao, SoGioCong, GETDATE() FROM #ds s
    WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_duyetviet_20261211 b WHERE b.Id = s.Id);
UPDATE d SET DuyetGio = 1, NguoiDuyetGio = 'vietlq', NgayDuyetGio = GETDATE()
FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN #ds s ON s.Id = d.Id;
SELECT NguoiTao, COUNT(*) SoDong, SUM(SoGioCong) SoGio FROM #ds GROUP BY NguoiTao;
COMMIT;
GO

/* 3. tính lại chuyên cần (từ 01/11/2026) + điểm tháng 2026 chưa chốt cho 4 người */
EXEC dbo.sp_DIEMCHUYENCAN_Chot @iEp = 1, @iTuNgay = '2026-11-01';
GO
DECLARE @tk uniqueidentifier, @t int;
DECLARE cu CURSOR LOCAL FAST_FORWARD FOR
    SELECT Id FROM dbo.TAIKHOAN WHERE UserName IN ('vietlq', 'tannd', 'tramttb', 'tailt') AND ISNULL(IsDeleted, 0) = 0;
OPEN cu; FETCH NEXT FROM cu INTO @tk;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @t = 1;
    WHILE @t <= MONTH(GETDATE())
    BEGIN
        EXEC dbo.sp_DIEMTHANG_Tinh @iNam = 2026, @iThang = @t, @iTaiKhoanId = @tk, @iGhi = 1;
        SET @t += 1;
    END
    FETCH NEXT FROM cu INTO @tk;
END
CLOSE cu; DEALLOCATE cu;
GO
