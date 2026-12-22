-- 12/12/2026 — «Có gì mới»: Thống nhất thiết kế Đợt 2 (nhớ lựa chọn + thẻ tóm tắt). Ghi chú DOCUMENTS/ClaudeMemory/thongnhat-thietke-dot2-1212.md
-- Chủ dự án «Ghi DEV + PROD» 12/12. DEV ✓ + PROD ✓ 12/12 (2 mục vào nháp v2026.12.12-b1 cả hai bên).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b24', @Muc=N'Giao diện',
  @NoiDung=N'**Nhớ lựa chọn lần trước**: mở lại một màn sẽ giữ bộ lọc, tab, kỳ và số dòng mỗi trang bạn chọn lần trước (kỳ ngày / tháng chỉ nhớ trong ngày); góc phải có nút «Về mặc định» để trả về như cũ, mở bằng đường dẫn có lọc sẵn thì theo đường dẫn',
  @Nguoi='claude:thongnhat-thietke';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b24', @Muc=N'Giao diện',
  @NoiDung=N'**Thẻ tóm tắt đầu màn**: Dữ liệu chấm công và Chấm công tại hiện trường hiện hôm nay đã vào / ra chưa, số ngày thiếu công, giờ sai, đi muộn, đơn bổ sung chờ duyệt; Hồ sơ chung hiện số hồ sơ hết hạn / sắp hết hạn / chưa đặt hạn; Làm việc tại nhà hiện số đơn chờ duyệt — bấm thẻ để lọc ngay — [/DuLieuChamCong](/DuLieuChamCong)',
  @Nguoi='claude:thongnhat-thietke';
