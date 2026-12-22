/* 12/12/2026 — «Có gì mới»: lối mở chức năng khác theo quyền (sysmenu_dich_link_12-12.sql + FE ChanTheoDong / site.js).
   Chủ dự án «Ghi DEV + PROD». Chỉ ghi khi chưa có (chạy lại không trùng). ĐÃ CHẠY: DEV ✓ · PROD ✓ 12/12 (nháp phien-ban-v2026-12-12-b1, mỗi bên 1 mục; chạy lại không trùng) */
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE NoiDung LIKE N'%Lối mở chức năng khác theo quyền%')
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Hệ thống – Phân quyền',
     @NoiDung = N'**Lối mở chức năng khác theo quyền**: nút, liên kết và cửa sổ mở sang chức năng khác chỉ hiện với người có quyền xem chức năng đó; mở thẳng đường dẫn cũng báo «chưa được cấp quyền». Thêm 9 chức năng để admin phân quyền riêng: Theo dõi công việc (Kanban), Bảng lương, Bảng lương tổng hợp, Lương khoán, Phụ cấp theo kỳ, Phụ cấp độc hại, Người ký, Nội dung yêu cầu, Cây hồ sơ dự án — người đang dùng được cấp sẵn, không ai mất lối vào — [/VaiTro](/VaiTro)',
     @Nguoi = 'claude:link-chucnang-khac';
GO
