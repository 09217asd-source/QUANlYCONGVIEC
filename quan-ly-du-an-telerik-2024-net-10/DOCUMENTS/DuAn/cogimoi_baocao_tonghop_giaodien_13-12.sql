/* «Có gì mới» — Báo cáo tổng hợp: giao diện mới (13/12/2026, chủ dự án «Ghi Có gì mới»). Idempotent (kiểm theo chữ đậm).
   ĐÃ CHẠY: DEV + PROD 13/12 ✓ (một dòng mỗi bên, vào nháp v2026.12.12-b1)
   Phục hồi: mục là một dòng trong NoiDung của bản nháp đang mở (không xoá mềm cả bản) — gỡ dòng chứa «**Báo cáo tổng hợp — giao diện mới**» bằng sp ghi phiên bản hoặc sửa NoiDung bản nháp, sao lưu _bk_HETHONG_HUONGDAN trước. */
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE IsDeleted = 0 AND NoiDung LIKE N'%**Báo cáo tổng hợp — giao diện mới**%')
    EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Thống kê – Báo cáo',
         @NoiDung = N'**Báo cáo tổng hợp — giao diện mới**: tiêu đề màn rõ, đậm; bộ lọc gom trong một khung, «Xuất báo cáo» tải về Excel (.xlsx) gồm 3 trang Tiến độ dự án / Cần xử lý / Mốc công việc; thẻ số có biểu tượng màu theo ý nghĩa; thanh tiến độ đổi màu theo trạng thái (đỏ quá hạn, cam sắp trễ, xanh lá hoàn thành); phân trang gọn; mục «Cần xử lý» bằng 0 hiện mờ để việc đang có nổi lên; đúng màu ở mọi bộ màu và trên điện thoại — [/QuanLyDuAn/BaoCaoTongHop](/QuanLyDuAn/BaoCaoTongHop)',
         @Nguoi = 'claude:baocao-tonghop';
SELECT Ma, TieuDe, SoChinh, SoPhu, LEN(NoiDung) DoDai FROM dbo.HETHONG_HUONGDAN WHERE IsDeleted = 0 AND NoiDung LIKE N'%**Báo cáo tổng hợp — giao diện mới**%';
GO
