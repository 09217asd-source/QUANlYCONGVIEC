/* 13/12/2026 — chủ dự án «cập nhật lại quyền trên PROD cho hienltt các chức năng đã làm trong phiên này».
   Rà 7 chức năng: Hồ sơ NS (thongtinnhansu 63) + Chấm công tuần / Thu nhập / Thu nhập phòng / Thu nhập toàn công ty / Tiền lương (chỉ có Xem, đã có)
   → còn thiếu: Đăng ký làm thêm ngoài giờ có Xem + Đăng ký, thiếu Duyệt (16) + Thống kê (32) → cấp thêm qua sp_HT_QuyenRieng_Luu (nhật ký + lô phục hồi).
   Idempotent (thủ tục không ghi khi không đổi). ĐÃ CHẠY: DEV + PROD 13/12.
   PHỤC HỒI: /VaiTro › Lịch sử thay đổi → lô có lý do «[hienltt-cctn-1312]», hoặc chạy lại với "t":3. */
SET NOCOUNT ON;
DECLARE @Id uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0);
IF @Id IS NOT NULL
    EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @Id,
        @iJson = N'[{"c":"chamcongnhanvien_dangkyotcontroller","t":51}]',
        @iLyDo = N'13/12/2026 chủ dự án: hienltt đủ quyền chức năng nhóm Chấm công – Thu nhập (Đăng ký OT: thêm Duyệt + Thống kê) [hienltt-cctn-1312]';
GO
