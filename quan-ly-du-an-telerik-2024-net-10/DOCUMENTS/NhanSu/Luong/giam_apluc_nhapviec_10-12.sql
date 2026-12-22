/* 10/12/2026 — GIẢM ÁP LỰC NHẬP VIỆC (chủ dự án: «đừng để người lao động quá áp lực khi phải nhập việc, chỉ cần nhắc lưu ý là được,
   quan điểm càng nhiều công, càng thưởng, nhập việc trước hay sau gì cũng được»).
   Chỉ đổi THANG ĐIỂM (không sửa SP): tạo phiên bản mới = bản đang dùng mới nhất +
     · $.tru CHUYENCAN diem = 0  → ngày thiếu giờ KHÔNG trừ điểm (vẫn nhắc NHACNGAY / cảnh báo thiếu giờ công như cũ);
     · $.chuyenCan.anHanGio = 87600 (≈ 10 năm) → giờ ghi bất cứ lúc nào cũng được tính cho ngày đó (không còn hạn 24:00 + 2 giờ);
     · $.chuyenCan.khongTru = true, khongHanGhi = true (FE đọc để hiện chữ «không trừ · ghi lúc nào cũng tính»);
     · giữ nguyên +1/ngày đủ giờ (trần +10/tháng) → càng nhiều công càng được cộng.
   Hiệu lực 01/01/2026 (cùng ngày bản trước, PhienBan cao hơn thắng — fn_DIEMTHANG_CauHinh ORDER BY HieuLucTu DESC, PhienBan DESC).
   Tháng đã chốt điểm không đổi (sp_DIEMTHANG_Tinh bỏ qua tháng chốt). Idempotent.
   PHỤC HỒI: UPDATE dbo.HR_DANHGIA_CAUHINH SET IsActived = 0 WHERE Ma='DIEMTHANG' AND NguoiTao='claude:giam-apluc-1012';
             rồi chạy lại khối 2 (tính lại chuyên cần + điểm tháng chưa chốt).
   ĐÃ CHẠY: DEV 10/12/2026 (phiên bản 7, chạy 2 lần idempotent; DEV chưa có dữ liệu chuyên cần)  ·  PROD 10/12/2026 «Chạy PROD» (phiên bản 5; sao lưu _bk_HR_DANHGIA_CAUHINH/_bk_HR_DIEMTHANG/_bk_HR_DIEMCHUYENCAN_NGAY _apluc_20261210) */
SET NOCOUNT ON;
IF NOT EXISTS (SELECT 1 FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG' AND NguoiTao = 'claude:giam-apluc-1012' AND ISNULL(IsDeleted, 0) = 0)
BEGIN
    DECLARE @goc UNIQUEIDENTIFIER, @pb INT, @js NVARCHAR(MAX), @i NVARCHAR(10);
    SELECT TOP 1 @goc = Id, @js = ThamSoJson FROM dbo.HR_DANHGIA_CAUHINH
    WHERE Ma = 'DIEMTHANG' AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY HieuLucTu DESC, PhienBan DESC;
    SELECT @pb = MAX(PhienBan) + 1 FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG';
    IF @js IS NULL OR ISJSON(@js) = 0 THROW 51990, N'Không tìm thấy thang điểm đang dùng.', 1;
    SELECT @i = [key] FROM OPENJSON(@js, '$.tru') WHERE JSON_VALUE(value, '$.ma') = 'CHUYENCAN';
    IF @i IS NOT NULL
    BEGIN
        SET @js = JSON_MODIFY(@js, '$.tru[' + @i + '].diem', 0);
        SET @js = JSON_MODIFY(@js, '$.tru[' + @i + '].moTa', N'Không trừ điểm (10/12/2026: giảm áp lực nhập việc) — ngày thiếu giờ chỉ nhắc lưu ý');
    END
    SET @js = JSON_MODIFY(@js, '$.chuyenCan.anHanGio', 87600);
    SET @js = JSON_MODIFY(@js, '$.chuyenCan.khongTru', CAST(1 AS BIT));
    SET @js = JSON_MODIFY(@js, '$.chuyenCan.khongHanGhi', CAST(1 AS BIT));
    SET @js = JSON_MODIFY(@js, '$.chuyenCan.ghiChu', N'Giờ chuẩn/ngày lấy ở Cấu hình chung › Nhắc thiếu giờ công (mặc định 8). Từ 10/12/2026: giờ ghi lúc nào cũng được tính cho đúng ngày làm; ngày đủ giờ +1 (trần +10/tháng), ngày thiếu giờ KHÔNG trừ — chỉ nhắc lưu ý. Bỏ cuối tuần, lễ, nghỉ phép cả ngày, công tác / làm từ xa đã duyệt.');
    INSERT dbo.HR_DANHGIA_CAUHINH (Id, Ma, Ten, PhienBan, HieuLucTu, ThamSoJson, GhiChu, IsActived, IsDeleted, NgayTao, NguoiTao)
    SELECT NEWID(), Ma, Ten, @pb, '2026-01-01', @js,
           CONCAT(N'10/12/2026 giảm áp lực nhập việc: chuyên cần không trừ, giờ ghi muộn vẫn tính (chép từ phiên bản ', PhienBan, N'). ', GhiChu),
           1, 0, GETDATE(), 'claude:giam-apluc-1012'
    FROM dbo.HR_DANHGIA_CAUHINH WHERE Id = @goc;
    PRINT CONCAT(N'Đã tạo thang điểm phiên bản ', @pb);
END
GO
/* Khối 2: tính lại chuyên cần ngày (từ 01/11/2026) + điểm tháng chưa chốt T11, T12/2026 */
EXEC dbo.sp_DIEMCHUYENCAN_Chot @iEp = 1, @iTuNgay = '2026-11-01';
GO
EXEC dbo.sp_DIEMTHANG_Tinh @iNam = 2026, @iThang = 11, @iGhi = 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh @iNam = 2026, @iThang = 12, @iGhi = 1;
GO
