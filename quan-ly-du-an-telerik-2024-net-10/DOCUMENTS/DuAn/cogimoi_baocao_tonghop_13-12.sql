/* «Có gì mới» — Báo cáo tổng hợp (13/12/2026, chủ dự án «Ghi Có gì mới»). Idempotent (kiểm theo chữ đậm).
   ĐÃ CHẠY: DEV + PROD 13/12 ✓ (một mục mỗi bên, vào nháp v2026.12.12-b1)
   Phục hồi: mục là một dòng trong NoiDung của bản nháp (KHÔNG xoá mềm theo chữ đậm — sẽ xoá cả bản nháp chung) — gỡ riêng dòng chứa «**Báo cáo tổng hợp**:», sao lưu _bk_HETHONG_HUONGDAN trước. */
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE IsDeleted = 0 AND NoiDung LIKE N'%**Báo cáo tổng hợp**%')
    EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Thống kê – Báo cáo',
         @NoiDung = N'**Báo cáo tổng hợp**: chức năng mới trong nhóm Thống kê – Báo cáo, mọi tài khoản đều thấy — một màn xem nhanh tổng số dự án, đang thực hiện / hoàn thành / quá hạn, bảng tiến độ từng dự án (kèm mã QR), ngân sách (chỉ người có quyền xem tiền), số hồ sơ; khung «Cần xử lý» gom dự án quá hạn, sắp trễ, văn bản đến hạn, hồ sơ chưa hoàn thiện / sắp hết hạn, chưa có hợp đồng; mốc công việc sắp tới; lọc theo thời gian, người phụ trách, trạng thái và xuất báo cáo; chỉ thấy dự án trong phạm vi của mình — [/QuanLyDuAn/BaoCaoTongHop](/QuanLyDuAn/BaoCaoTongHop)',
         @Nguoi = 'claude:baocao-tonghop';
SELECT Ma, TieuDe, SoChinh, SoPhu, LEN(NoiDung) DoDai FROM dbo.HETHONG_HUONGDAN WHERE IsDeleted = 0 AND NoiDung LIKE N'%**Báo cáo tổng hợp**%';
GO
