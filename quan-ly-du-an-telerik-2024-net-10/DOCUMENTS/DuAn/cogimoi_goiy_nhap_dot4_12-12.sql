/* 12/12/2026 — «Có gì mới» Đợt 4 gợi ý khi nhập giờ (không chặn). Chỉ FE, không đổi CSDL. Đã chạy: DEV ✓ 12/12 · PROD ✓ 12/12 (nháp v2026.12.12-b1) */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Công việc',
    @NoiDung = N'**Cập nhật công việc › Chi tiết công việc — gợi ý khi nhập giờ**: dòng giờ lớn hơn 8 giờ có nút «Chia đều theo ngày» (chọn khoảng ngày, bỏ Thứ 7 / Chủ nhật, xem trước, tổng giờ không đổi, bấm «Cập nhật» để lưu); hai dòng cùng nội dung cùng ngày có một dòng chữ nhắc kiểm tra nhập trùng. Chỉ là gợi ý — không chặn lưu, ẩn được; dòng OT giữ nguyên cho người duyệt — [/QuanLyCongViec](/QuanLyCongViec)',
    @Nguoi = 'claude:goiy-nhap-dot4';
