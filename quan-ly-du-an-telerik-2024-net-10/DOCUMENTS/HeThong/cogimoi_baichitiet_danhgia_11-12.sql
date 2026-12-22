-- «Có gì mới»: bài «Quy trình đánh giá nhân viên hằng tháng» cập nhật bảng trừ điểm theo cách tính đang áp dụng (11/12/2026, phiên huongdan-kpi; chủ dự án «Ghi Có gì mới DEV + PROD»).
-- Gồm 3 lần sửa bài: bỏ «quá hạn −3» (huongdan_bo_quahan_11-12.sql), thêm thiếu chấm công tại công ty (huongdan_them_thieuchamcong_11-12.sql), thêm quản lý chấm công dự án (huongdan_them_thieuccduan_11-12.sql).
-- Chạy được cả DEV lẫn PROD: DEV vào nháp v2026.12.11-b1, PROD vào nháp v2026.12.11-b2 (nháp PROD b1 đã xoá mềm). Kiểm trùng theo cụm «bảng trừ điểm khớp cách tính».
-- Tình trạng: dòng cuối tệp.
DECLARE @pb varchar(30) = CASE WHEN DB_NAME() = 'QUANLYDUAN_2024' THEN 'v2026.12.11-b2' ELSE 'v2026.12.11-b1' END;
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma LIKE N'phien-ban-v%' AND ISNULL(IsDeleted,0) = 0 AND NoiDung LIKE N'%bảng trừ điểm khớp cách tính%')
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @PhienBan=@pb, @Muc=N'Nhân sự',
     @NoiDung=N'**Hướng dẫn «Quy trình đánh giá nhân viên hằng tháng» — bảng trừ điểm khớp cách tính đang áp dụng**: bỏ mục «để quá hạn −3» (từ 12/2026 việc quá hạn chỉ cảnh báo, trễ hạn tính khi xác nhận hoàn thành); thêm «thiếu chấm công tại công ty −1 / ngày, tối đa −10» và «người quản lý chấm công dự án: dự án không có chấm công −1 / ngày, tối đa −10, lần đầu trong năm chỉ nhắc» — [/Home/HuongDan?ma=quy-trinh-danh-gia-thang](/Home/HuongDan?ma=quy-trinh-danh-gia-thang)',
     @Nguoi='claude:huongdan-kpi-1112';
-- DEV ✓ 11/12 (nháp v2026.12.11-b1 v1.8) · PROD ✓ 11/12 (nháp v2026.12.11-b2 v1.8); mỗi bên 1 mục, lần 2 bỏ qua
