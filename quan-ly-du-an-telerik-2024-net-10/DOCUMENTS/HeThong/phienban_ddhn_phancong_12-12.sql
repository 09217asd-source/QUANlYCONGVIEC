-- 12/12/2026 — «Có gì mới»: Điểm danh hôm nay vào menu Chấm công – Sản lượng + Phân công dự án vào nhóm Công việc cho mọi người (ẩn số hợp đồng).
-- Ghi chú DOCUMENTS/ClaudeMemory/diemdanh-homnay-ceo-1112.md, DOCUMENTS/ClaudeMemory/phancong-macdinh-moinguoi-1212.md. Chủ dự án «Ghi Có gì mới» 12/12 → DEV + PROD. — ĐÃ GHI DEV + PROD 12/12 (nháp v2026.12.12-b1).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Chấm công',
  @NoiDung=N'**Điểm danh hôm nay**: thêm mục «Điểm danh hôm nay» trong nhóm menu Chấm công – Sản lượng dự án — xem ngay ai đã / chưa điểm danh hôm nay ở công ty và mọi dự án. Ban Giám đốc được cấp sẵn; quản trị bật / tắt cho từng người ở Phân quyền (dòng «Điểm danh hôm nay») — [/Home/Index?sbddhn=1](/Home/Index?sbddhn=1)',
  @Nguoi='claude:ddhn-menu';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Công việc',
  @NoiDung=N'**Phân công dự án**: có trong nhóm menu Quản lý Việc và mọi người đều mở được — mỗi người thấy các dự án mình tham gia (chủ trì, quản lý chấm công, thành viên). Giá trị hợp đồng và thu / chi chỉ hiện với Kế toán, người toàn quyền dự án và ceo — [/PhanCongDuAn](/PhanCongDuAn)',
  @Nguoi='claude:ddhn-menu';
