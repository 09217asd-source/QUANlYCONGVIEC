/* 12/12/2026 — «Có gì mới»: Thêm / Cập nhật dự án 3 tab + xuất văn bản «Kế hoạch triển khai» (phiên capnhat-duan-3tab).
   Chủ dự án «Ghi «Có gì mới»». Chỉ ghi khi chưa có (chạy lại không trùng). ĐÃ CHẠY: DEV ✓ · PROD ✓ 12/12 */
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE NoiDung LIKE N'%Thêm / Cập nhật dự án theo 3 bước%')
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Quản lý dự án',
     @NoiDung = N'**Thêm / Cập nhật dự án theo 3 bước**: «Thông tin chung» · «Giá trị hợp đồng» (bảng giá theo hạng mục, đơn giá gồm / chưa gồm VAT, nhập từ Excel, số đợt thanh toán, % tạm ứng, khối lượng từng đợt theo tỷ lệ hoặc theo khối lượng — tự tính thu hồi tạm ứng và thực thu, dùng chung với «Kế hoạch thu») · «Kế hoạch thực hiện» (Hạng mục → Công việc → Khối lượng → Năng suất → Nhân sự → Máy móc → Thời gian → Chi phí, nhập trực tiếp hoặc Excel, Gantt, nguồn lực, cảnh báo tiến độ / thời hạn, trình phê duyệt; lưu là cập nhật luôn kế hoạch chi phí của dự án). Sửa ngay trong khung chi tiết hoặc bấm «Mở cửa sổ»; lịch sử và phục hồi theo từng lần lưu — [/QuanLyDuAn/Index](/QuanLyDuAn/Index)',
     @Nguoi = 'claude:capnhat-duan-3tab';
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE NoiDung LIKE N'%Xem trước & xuất văn bản «Kế hoạch triển khai»%')
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Quản lý dự án',
     @NoiDung = N'**Xem trước & xuất văn bản «Kế hoạch triển khai»** theo mẫu công ty (căn cứ hợp đồng, thời gian, bảng khối lượng và kế hoạch thi công, kế hoạch giao nộp từng đợt, mục đích yêu cầu, kiến nghị, phụ lục tiến độ / nhân sự): nhập số văn bản, ngày, người ký…, kiểm tra dữ liệu, rồi In / Xuất PDF / Xuất Word. Văn bản gửi chủ đầu tư không hiện giá trị hợp đồng, chi phí hay tỷ lệ khoán. Mở từ tab «Kế hoạch thực hiện» › Tiện ích hoặc nút Word ở Chi phí dự án — [/ChiPhiDuAn](/ChiPhiDuAn)',
     @Nguoi = 'claude:capnhat-duan-3tab';
GO
