-- 12/12/2026 — «Có gì mới»: Thống nhất thiết kế Đợt 4 (5 màn về chuẩn theme). Ghi chú DOCUMENTS/ClaudeMemory/thongnhat-thietke-dot4-1212.md
-- Chủ dự án «Ghi DEV + PROD» 12/12 (2 lần). DEV ✓ + PROD ✓ 12/12 (mục 5 màn + mục Công việc vào nháp v2026.12.12-b1 cả hai bên, kiểm mỗi mục đúng 1 lần).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b24', @Muc=N'Giao diện',
  @NoiDung=N'**Giao diện đồng bộ theo theme ở 5 màn**: Theo dõi dự án, Cơ hội & báo giá, Thông tin nhân sự, Ghi nhận chi phí, Phân công dự án — màu nút, nhãn trạng thái, thẻ, cột kanban đổi theo bộ màu đang chọn; chế độ tối không còn ô / dải nền sáng; chữ phụ tối thiểu 12px; điện thoại: ô ngày và ô tìm không còn bị cắt — [/QuanLyDuAn](/QuanLyDuAn) · [/PhanCongDuAn](/PhanCongDuAn) · [/ThongTinNhanSu](/ThongTinNhanSu) · [/GhiNhanChiPhiThucTeDuAn](/GhiNhanChiPhiThucTeDuAn)',
  @Nguoi='claude:thongnhat-thietke';

-- Bổ sung 12/12: màn Công việc (chủ dự án «Ghi DEV + PROD» lần 2). DEV ✓ + PROD ✓.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b24', @Muc=N'Giao diện',
  @NoiDung=N'**Popup công việc — khối đính kèm tệp theo theme**: ô kéo thả, thẻ tệp, số tệp đổi theo bộ màu đang chọn, chế độ tối không còn ô nền sáng — [/QuanLyCongViec](/QuanLyCongViec)',
  @Nguoi='claude:thongnhat-thietke';
