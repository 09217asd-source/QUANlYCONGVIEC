/* «Có gì mới» — Kế hoạch tài chính Đợt C: Kế hoạch cá nhân (13/12/2026). ĐÃ CHẠY: DEV 13/12 ✓ · PROD 13/12 ✓ */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Tài chính',
  @NoiDung=N'**Kế hoạch cá nhân**: mỗi người lập kế hoạch thu nhập năm của mình — lương & phụ cấp 12 tháng tự lấy từ Kế hoạch chi phí năm, kế hoạch làm thêm giờ, thưởng dự án dự kiến (gợi ý theo giá trị hợp đồng × tỷ lệ trích quỹ ÷ số người, sửa được), công quản lý cho người có cấp dưới, KPI & mục tiêu; Lưu nháp → Trình → quản lý trực tiếp Duyệt / Trả lại, có lịch sử và chuông báo — [/ChiPhiDuAn/KeHoachCaNhan](/ChiPhiDuAn/KeHoachCaNhan)',
  @Nguoi='claude:tc-kehoach';
