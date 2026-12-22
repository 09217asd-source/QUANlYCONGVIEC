-- 17/12/2026 — «Có gì mới»: Thu – Chi bỏ 2 tab trùng (chủ dự án «Đóng gói + ghi»). Chạy DEV + PROD 17/12. Không chạy lại (SP ghi thêm dòng).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Tài chính',
  @NoiDung = N'**Thu – Chi gọn hơn**: bỏ 2 tab trùng. Tab nhóm «Theo dõi thu» đã nằm trong Quản lý thu › «Công nợ phải thu» (nút gạt «Sổ theo dõi thu & hồ sơ lưu»). Tab «Phương án, quy chế» xem tại Quản lý dự án › Phương án (sửa được ở đó). Liên kết cũ tự chuyển tới chỗ mới — [/QuanLyThu/Index](/QuanLyThu/Index)',
  @Nguoi = 'claude:rasoat-tab-thuchi';
