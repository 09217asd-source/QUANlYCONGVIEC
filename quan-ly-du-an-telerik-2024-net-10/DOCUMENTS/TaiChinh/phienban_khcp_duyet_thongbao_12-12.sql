/* «Có gì mới» — kế hoạch chi phí duyệt nhanh có thông báo + nhắc lập kế hoạch + chủ trì ghi nhận chi phí (12/12/2026). ĐÃ CHẠY: DEV 12/12 ✓ · PROD 12/12 ✓ (nháp v2026.12.12-b1) */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Dự án',
  @NoiDung=N'**Kế hoạch chi phí**: duyệt nhanh có thông báo — người có quyền Duyệt (admin cấp, mặc định Tài chính – Kế toán) bấm «Lưu kế hoạch» là duyệt luôn; người khác bấm «Lưu & gửi duyệt», người duyệt nhận chuông mở thẳng kế hoạch, Duyệt / Trả lại ngay trong popup xem, người lập nhận kết quả kèm lý do; sửa kế hoạch đã duyệt tự lưu bản cũ vào lịch sử và tăng phiên bản — [/KeHoachChiPhi](/KeHoachChiPhi)',
  @Nguoi='claude:phancap-chiphi';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Dự án',
  @NoiDung=N'**Kế hoạch chi phí**: dự án đã phát sinh chi phí mà chưa có kế hoạch → người chủ trì và người quản lý chấm công nhận nhắc mỗi ngày, bấm là mở popup lập kế hoạch đúng dự án (nhiều dự án gộp một nhắc) — [/KeHoachChiPhi](/KeHoachChiPhi)',
  @Nguoi='claude:phancap-chiphi';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Dự án',
  @NoiDung=N'**Ghi nhận chi phí thực tế**: người chủ trì ghi nhận / sửa / xoá chi phí dự án mình chủ trì; vai trò Điều hành (CEO) có quyền ghi — [/GhiNhanChiPhiThucTeDuAn](/GhiNhanChiPhiThucTeDuAn)',
  @Nguoi='claude:phancap-chiphi';
