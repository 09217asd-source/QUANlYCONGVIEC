-- 12/12/2026 — «Có gì mới»: trang con có dòng phân quyền riêng nay chặn thật; 4 dòng bán hàng/kho tick được Xem; bỏ dòng trùng.
-- Ghi chú DOCUMENTS/ClaudeMemory/phanquyen-trangcon-menutrai-1212.md. Chủ dự án «Ghi «Có gì mới» DEV + PROD» 12/12. DEV ✓ + PROD ✓ 12/12 (vào ghi chú phiên bản v2026.12.06-b24).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Phân quyền',
  @NoiDung=N'**Tắt quyền trang con là chặn thật**: Khấu hao, Giao nhận xe, Bảo trì – Kiểm kê, Báo cáo tài sản, Kế hoạch chi phí năm, Công nợ, Lợi nhuận – Phân phối, Tổng hợp – Đối chiếu – Quyết toán, Cơ cấu tổ chức, Giao việc, Báo cáo nhanh, Việc chốt cuối tháng nay xét quyền Xem theo đúng dòng của mình (trước chỉ ẩn menu, gõ địa chỉ vẫn vào được); người đang dùng được giữ quyền, «Cơ cấu tổ chức» chỉ quản trị. Hàng hóa, Phiếu nhập, Bán hàng, Bảng tổng hợp lợi nhuận có ô Xem ở Phân quyền vai trò; bỏ dòng trùng «Thông kê số giờ công việc cá nhân»; menu hiện lại «Chốt việc định kỳ» — [/VaiTro](/VaiTro)',
  @Nguoi='claude:phanquyen-trangcon';
GO
