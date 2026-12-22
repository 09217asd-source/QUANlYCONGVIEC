/* «Có gì mới» — menu Nhân sự / Tài chính một dòng mỗi mục + thanh lối vào (phiên hienltt-menu-hinh, 11/12/2026 khuya). Đã chạy: DEV ✓ 11/12 · PROD ✓ 11/12 (nháp v2026.12.11-b2) */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b23', @Muc = N'Giao diện',
     @NoiDung = N'**Menu Quản lý Nhân sự · Quản lý Tài chính**: mỗi mục một dòng có biểu tượng + mô tả, không đánh số (Tổng quan nhân sự · Thông tin nhân sự · Chấm công – Thu nhập · Khen thưởng – Kỷ luật · Báo cáo – Thống kê; Tổng quan · Kế hoạch tài chính · Thu – Chi · Lợi nhuận – Phân phối · Báo cáo – Thống kê). Các chức năng khác của mục nằm ở hàng «lối vào» đầu trang — [/ThongTinNhanSu](/ThongTinNhanSu)',
     @Nguoi = 'claude:hienltt-menu-hinh';
GO
