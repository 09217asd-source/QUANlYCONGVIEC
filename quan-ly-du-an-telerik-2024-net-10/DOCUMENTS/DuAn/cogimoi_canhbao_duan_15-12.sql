/* 15/12/2026 — «Có gì mới»: Cảnh báo dự án tiến độ · chi phí · dòng tiền. Chỉ ghi chú phiên bản (sp_HT_PhienBan_GhiThayDoi).
   Đã chạy: DEV + PROD 15/12/2026 ✓ (vào nháp v2026.12.13-b1 hai bên). */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Dự án',
     @NoiDung=N'**Cảnh báo dự án khi giao / sửa việc**: chọn dự án, người thực hiện, hạn trong popup công việc hoặc «Giao việc mới» là hiện ngay dải lưu ý đỏ / vàng — dự án quá hạn, hạn việc sau hạn dự án, người được giao đang nghỉ / kín lịch / nhiều việc quá hạn, quỹ giờ, kế hoạch chi phí vượt / sắp vượt, tạm ứng treo; chỉ lưu ý, vẫn lưu việc bình thường; nút «✨ Diễn giải» nhờ AI giải thích vì sao + nên làm gì trước — [/QuanLyCongViec/Index](/QuanLyCongViec/Index)',
     @Nguoi='claude:canhbao-duan';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Dự án',
     @NoiDung=N'**Bản tin cảnh báo dự án theo bộ phận**: mỗi sáng ngày làm việc, chuông riêng cho Dự án (tiến độ), Kế toán (chi phí) và Tài chính (dòng tiền: đợt thu quá hạn, ứng vốn, ước lỗ) — chỉ báo khi có cảnh báo mới, thứ Hai tóm tắt cả tuần; bấm chuông mở hộp «Cảnh báo dự án» lọc đỏ / vàng, «Làm mới», mở thẳng chỗ xử lý; admin bật / tắt người nhận ở Phân quyền (3 chức năng «Cảnh báo dự án · …») — [/XuLyCongViec/Index?sbcbda=tiendo](/XuLyCongViec/Index?sbcbda=tiendo)',
     @Nguoi='claude:canhbao-duan';
GO
