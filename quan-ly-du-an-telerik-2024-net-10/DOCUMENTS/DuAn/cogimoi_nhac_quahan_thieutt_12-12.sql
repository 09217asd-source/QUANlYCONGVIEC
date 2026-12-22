/* 12/12/2026 — «Có gì mới»: nhắc dự án quá hạn / thiếu thông tin + báo cáo tuần lên cửa sổ nhắc. Đã chạy: DEV + PROD 12/12 */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Quản lý dự án',
     @NoiDung = N'**Nhắc dự án quá hạn / thiếu thông tin**: dự án đã quá hạn hoàn thành mà chưa gia hạn hoặc chuyển Kết thúc → nhắc mỗi ngày cho chủ trì, người quản lý chấm công, người được uỷ quyền và người phụ trách chính; dự án còn thiếu ngày bắt đầu, hạn hoàn thành, chủ đầu tư / khách hàng, phân loại hoặc tỉnh / thành phố → nhắc chủ trì. Bấm thông báo mở thẳng popup Cập nhật dự án; bổ sung đủ thì tự thôi nhắc. Nhiều dự án gộp một tin; dự án quá hạn lâu hoặc chưa ai phụ trách báo CEO. Bật / tắt ở Cấu hình chung › Nhắc bổ sung — [/QuanLyDuAn_QuaHan](/QuanLyDuAn_QuaHan)',
     @Nguoi = 'claude:tb-thamquyen-duan';
GO
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b25', @Muc = N'Quản lý dự án',
     @NoiDung = N'**Báo cáo tuần hiện ở cửa sổ nhắc**: dự án chưa có báo cáo tuần (theo lịch nhắc sẵn có của từng dự án) nay hiện trong cửa sổ nhắc góc dưới phải, bấm mở thẳng chỗ báo cáo; gửi báo cáo xong tự tắt — [/XuLyCongViec/Index?baocao=1](/XuLyCongViec/Index?baocao=1)',
     @Nguoi = 'claude:tb-thamquyen-duan';
GO
