-- 12/12/2026 — «Có gì mới»: Chấm công dự án — dấu vàng > 24 giờ ở «Sản lượng theo tổ» + lưới tự lưu lỗi trả lại số cũ (chỉ FE, commit 2a4f940e0).
-- Chủ dự án «Ghi «Có gì mới» trên DEV» 12/12 — đã chạy DEV 12/12; «Chạy PROD» → đã chạy PROD 12/12 (nháp v2026.12.12-b1 hai bên).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Chấm công dự án',
  @NoiDung=N'**Sản lượng theo tổ — đánh dấu quá 24 giờ**: một người có tổng giờ trong ngày vượt 24 giờ thì các ô giờ tô vàng kèm chú thích để quản lý kiểm tra, vẫn lưu bình thường (giống Nhập nhanh sản lượng); dấu vàng còn khi mở lại. **Quản lý sản lượng**: sửa ô mà lưu không được (không có quyền, lỗi mạng…) thì báo «chưa lưu, đã trả lại số cũ» và ô về đúng số đang lưu, không còn trông như đã lưu — [/ChamCongNhanSuDuAn](/ChamCongNhanSuDuAn)',
  @Nguoi='claude:test-nhaplieu-chamcong';
