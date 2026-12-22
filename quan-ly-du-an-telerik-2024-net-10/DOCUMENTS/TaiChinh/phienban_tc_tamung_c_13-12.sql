/* «Có gì mới» — Tạm ứng – Quyết toán TU-C (13/12/2026). ĐÃ CHẠY: DEV 13/12 ✓ · PROD 13/12 ✓ */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Tài chính',
  @NoiDung=N'**Lập phiếu chi từ tạm ứng**: đề nghị tạm ứng đã duyệt có nút «Lập phiếu chi», thanh toán tạm ứng còn thiếu có «Lập phiếu chi bổ sung» — phiếu chi điền sẵn dự án, nội dung, số tiền và gắn chứng từ tạm ứng; mở Đề nghị / Thanh toán tạm ứng từ Cây dự án, Xử lý công việc, Đề nghị chờ xử lý vào thẳng trang lập phiếu và quay về đúng màn đang xem — [/QuanLyTamUng](/QuanLyTamUng)',
  @Nguoi='claude:tc-tamung';
