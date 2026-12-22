/* 12/12/2026 (khuya) — chủ dự án «Ghi Có gì mới» cho đợt phân quyền theo SYS_MENU (P0–P2). Ghi bằng SP (không UPDATE NoiDung tay),
   @PhienBanDangChay = số _AppVersion hiện tại → SP ghi vào bản nháp mới nhất. Idempotent (kiểm câu chữ trước khi ghi).
   ĐÃ CHẠY: DEV ✓ 13/12 (nháp v2026.12.12-b1, 3 mục) · PROD ✓ 13/12 «Chạy PROD» (nháp v2026.12.12-b1, 3 mục). */
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE IsDeleted = 0 AND NoiDung LIKE N'%Phân quyền gom về một màn**%')
    EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Hệ thống – Phân quyền',
         @NoiDung = N'**Phân quyền gom về một màn**: mọi quyền (menu trái, tab trong màn, thao tác đặc biệt trước đây viết cứng cho ceo / admin) nay là chức năng để admin bật / tắt theo vai trò, nhóm quyền hoặc từng người; màn Phân quyền có thêm tab Chức năng, Nhóm quyền, Uỷ quyền, Rà soát quý, Sơ đồ phân quyền, Mẫu theo vị trí (đề xuất bộ quyền theo chức vụ / phòng ban, admin bấm Áp), Ngoại lệ có hạn (quyền riêng tự gỡ khi hết hạn, nhắc trước 7 ngày), Tách nhiệm (cảnh báo ai vừa lập vừa duyệt), Lưu trữ vai trò / mẫu không dùng; quyền đang có của mọi tài khoản giữ nguyên — [/VaiTro](/VaiTro)',
         @Nguoi = 'claude:quyen-sysmenu';
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE IsDeleted = 0 AND NoiDung LIKE N'%Menu hiện theo cấu hình chức năng**%')
    EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Hệ thống – Phân quyền',
         @NoiDung = N'**Menu hiện theo cấu hình chức năng**: mục nào hiện ở menu trái và thứ tự do cấu hình chức năng (Hiện menu, thứ tự) + quyền quyết định, không còn danh sách cố định; nhóm Quản lý Việc hiện thêm Danh sách công việc, Việc chốt cuối tháng, Dữ liệu chấm công cá nhân — [/VaiTro#chuc-nang](/VaiTro#chuc-nang)',
         @Nguoi = 'claude:quyen-sysmenu';
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE IsDeleted = 0 AND NoiDung LIKE N'%Tab trong màn theo quyền**%')
    EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Hệ thống – Phân quyền',
         @NoiDung = N'**Tab trong màn theo quyền**: các tab Dashboard tài chính, Thống kê công việc, Lương / Hợp đồng trong hồ sơ nhân sự, Chi phí nhân sự ở Tổng quan nhân sự, Sơ đồ phân quyền… chỉ hiện với người được cấp (cấp sẵn đúng như trước); không có quyền Chi phí nhân sự thì mọi số chi phí ở Tổng quan nhân sự đều ẩn — [/ThongTinNhanSu/TongQuanNhanSu](/ThongTinNhanSu/TongQuanNhanSu)',
         @Nguoi = 'claude:quyen-sysmenu';
GO
