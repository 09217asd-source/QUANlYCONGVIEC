-- 12/12/2026 — «Có gì mới»: Xuất chấm công theo mẫu BMChamCong_BM1…BM4. Ghi chú DOCUMENTS/ClaudeMemory/xuat-bmchamcong-theomau-1212.md
-- Chủ dự án «Ghi DEV + commit». Đã chạy DEV 12/12; PROD 12/12 (chủ dự án «Chạy PROD»).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Chấm công – Sản lượng dự án',
  @NoiDung=N'**Xuất chấm công theo mẫu**: nút «Xuất theo mẫu» ở Chấm công dự án và trong Nhập nhanh sản lượng — chọn kỳ (tối đa 31 ngày) và mẫu, tải tệp Excel đặt tên **BMChamCong_BM1 … BM4** theo các mẫu từng nhập: BM1 bảng chấm công tháng cộng tác viên (kèm thông tin nhân sự, khối lượng), BM2 giờ · khối lượng theo ngày, BM3 công việc từng ngày (T.gian · Loại · Nội dung · K.lượng), BM4 bảng lương dự án + chi phí nhân công theo việc; đầu bảng gộp ô gọn, có cột tổng và thành tiền, kèm danh mục công việc; tuỳ chọn gộp một tệp .zip — [/ChamCongNhanSuDuAn/Index](/ChamCongNhanSuDuAn/Index)',
  @Nguoi='claude:nhanluc-quymolon';
