-- 12/12/2026 — «Có gì mới»: QLDA › 02. Thông tin dự án thay hẳn màn 2 cột (chỉ FE).
-- Đã chạy DEV 12/12 (nháp v2026.12.11-b1) + PROD 12/12 (chủ dự án «Chạy PROD»; nháp v2026.12.11-b2).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Dự án',
  @NoiDung=N'**02. Thông tin dự án — giao diện mới**: một màn duy nhất gồm ô tìm (mã, tên, số hợp đồng, chủ đầu tư) · lọc phòng ban / người phụ trách / khoảng ngày; 6 thẻ (tổng dự án ▲▼% so kỳ trước, giá trị hợp đồng, doanh thu, chi phí thực tế, lợi nhuận tạm tính, dòng tiền ròng — số tiền chỉ người được xem hợp đồng mới thấy); phân loại theo giai đoạn bấm để lọc; bảng dự án có tiến độ, trạng thái Đúng tiến độ / Sắp trễ / Trễ hạn, mã QR cạnh tên; 👁 xem · ✎ sửa (đúng dự án bạn được sửa) · ⋮ mở phân công, công việc, chi phí, hồ sơ, Gantt, nhật ký… thay cho khung chi tiết 2 cột cũ — [/QuanLyDuAn/Index](/QuanLyDuAn/Index)',
  @Nguoi='claude:qlda-thongtinduan';
