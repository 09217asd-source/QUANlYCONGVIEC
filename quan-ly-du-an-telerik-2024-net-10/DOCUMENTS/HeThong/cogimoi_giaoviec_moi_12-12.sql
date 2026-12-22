-- «Có gì mới»: popup Giao việc mới (12/12). Đã chạy: DEV 12/12/2026 · PROD 12/12/2026 (chủ dự án «Ghi lên PROD»; vào nháp v2026.12.11-b2).
-- Chỉ ghi thêm qua SP; SP tự chọn bản nháp mới nhất (v<hôm nay>-bN).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Công việc',
 @NoiDung=N'**Giao việc mới**: lãnh đạo / quản lý bấm «＋ Giao việc mới» để giao việc cho người khác trong một popup — chọn dự án + mục kế hoạch, nhân sự (ô «Còn khả năng tiếp nhận» theo giờ, vượt thì báo đỏ nhưng không chặn), số lượng giao × đơn giá công = tổng giờ, ngày bắt đầu / hạn, mức ưu tiên, kết quả cần đạt, đính kèm; cột phải xem kế hoạch đã duyệt (đã giao / còn được giao). Lưu là việc **đã xác nhận**, gắn khối lượng kế hoạch, người nhận được nhắc; giao ngoài kế hoạch vẫn được (chỉ cảnh báo). Chỉ người có thẩm quyền mới thấy nút — Quản lý công việc › Phân việc — [/QuanLyCongViec](/QuanLyCongViec)',
 @Nguoi='claude:giaoviec-moi';
