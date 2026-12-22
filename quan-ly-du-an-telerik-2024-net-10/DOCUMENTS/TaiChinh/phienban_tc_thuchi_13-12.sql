/* «Có gì mới» — Thu – Chi: Thu Đợt A/B/C + Chi-A + Chi-C (13/12/2026). ĐÃ CHẠY: DEV 13/12 ✓ · PROD 13/12 ✓ (nháp v2026.12.13-b1) */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Tài chính',
  @NoiDung=N'**Thu – Chi › Thu**: mở trang là «Tổng quan thu» (kế hoạch – đã thu – còn phải thu, đợt quá hạn); tab «Kế hoạch thu» theo quý sửa tại ô, trình / duyệt / mở khoá kế hoạch năm; tab «Thu thực tế» theo phiếu thu và đợt đã thu — cùng số đợt thu của dự án — [/QuanLyThu/Index](/QuanLyThu/Index)',
  @Nguoi='claude:tc-thuchi';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Tài chính',
  @NoiDung=N'**Lập phiếu thu**: lập / sửa phiếu thu trên trang riêng thay cửa sổ nhỏ, chọn sẵn đợt thu của dự án, khung bên cạnh hiện kế hoạch thu của dự án (đợt, hạn, đã thu) và kiểm tra trước khi ghi nhận — [/QuanLyThu/LapPhieu](/QuanLyThu/LapPhieu)',
  @Nguoi='claude:tc-thuchi';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Tài chính',
  @NoiDung=N'**Công nợ phải thu**: tab mới gom mọi đợt còn phải thu theo tuổi nợ (chưa đến hạn / quá 30 – 60 – 90 ngày) và bước hồ sơ thanh toán, cập nhật hồ sơ ngay bên phải; sổ «Theo dõi thu & hồ sơ lưu» cũ vẫn mở bằng nút gạt — [/QuanLyThu/Index#theo-doi-thu](/QuanLyThu/Index#theo-doi-thu)',
  @Nguoi='claude:tc-thuchi';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Tài chính',
  @NoiDung=N'**Thu – Chi › Chi**: thêm tab «Tổng quan chi» (biến phí / định phí theo tháng, quý, dự án so với kế hoạch; việc cần xử lý: vượt kế hoạch, chi chưa có kế hoạch, tạm ứng quá 30 ngày, đề nghị thanh toán đã duyệt chưa chi, nghi trùng) và «Chi phí thực tế» (từng khoản chi theo dự án, bấm lọc từ việc cần xử lý) — [/QuanLyChi/Index#tong-quan](/QuanLyChi/Index#tong-quan)',
  @Nguoi='claude:tc-thuchi';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Tài chính',
  @NoiDung=N'**Lập phiếu chi**: thêm / sửa phiếu chi trên trang riêng thay cửa sổ nhỏ (đủ định khoản, VAT, quét chứng từ, đính kèm), khung bên cạnh kiểm tra trước khi ghi nhận và tình hình chi của dự án (kế hoạch, luỹ kế, sau phiếu này) — [/QuanLyChi/LapPhieu](/QuanLyChi/LapPhieu)',
  @Nguoi='claude:tc-thuchi';
