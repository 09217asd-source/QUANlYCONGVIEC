/* 14/12/2026 — «Có gì mới»: Điểm danh / bảng công theo vai trò (Đợt 1–4). Chủ dự án «Ghi Có gì mới» 14/12. Đã chạy: DEV + PROD 14/12 */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Chấm công',
     @NoiDung = N'**Công của tôi rõ trạng thái từng ngày**: mỗi ngày một nhãn màu — Hợp lệ, Đi muộn, Chưa check-out, Nghỉ phép (xám), Làm tại nhà / Công tác (xanh ngọc), Chưa ghi nhận (vàng, chỉ trong ngày), Vắng chưa giải trình (đỏ, ngày đã qua); bấm ngày bất thường mở cửa sổ ngay tại chỗ để Giải trình / Bổ sung công / Xin nghỉ. Giờ vào / ra của đồng nghiệp chỉ hiện với quản lý trực tiếp, quản lý chấm công, nhân sự – kế toán và ceo; người khác chỉ thấy trạng thái — [/Home/Index?tab=congtoi](/Home/Index?tab=congtoi)',
     @Nguoi = 'claude:diemdanh-vaitro';
GO
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Chấm công',
     @NoiDung = N'**Quản lý chấm công theo ngoại lệ**: đầu màn Hôm nay và bảng công khai có một dòng tóm tắt «Hôm nay: N Có mặt • N Nghỉ phép • N Công tác / WFH • N Chưa ghi nhận»; huy hiệu đỏ cho người vắng chưa giải trình, vàng cho người đi muộn lặp lại (mặc định 3 lần / 30 ngày), lọc nhanh «Cần chú ý». Ngưỡng chỉnh ở Cấu hình chung › «Nhắc chấm công tại công ty» — [/Home/Index?tab=chamcong](/Home/Index?tab=chamcong)',
     @Nguoi = 'claude:diemdanh-vaitro';
GO
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Chấm công',
     @NoiDung = N'**Nhật ký chấm công gốc + tooltip ô ngày**: Bảng công tháng thêm nút «Nhật ký gốc» cho nhân sự / kế toán / quản lý chấm công / ceo — mỗi người × ngày có từng lượt quẹt và phương thức (máy chấm công, điện thoại, từ xa, công tác, dự án), giờ vào / ra, tổng giờ, tăng ca, đi muộn / về sớm, số lần sửa giờ, đơn kèm trạng thái duyệt và lý do; lọc ngày (tối đa 31 ngày), phòng ban, tìm tên, Xuất Excel. Rê chuột vào ô ngày 1–31 hiện «Vào: 08:32 – Ra: 17:45 · 8,5 giờ · Muộn 17′» — [/Home/Index?tab=chamcong](/Home/Index?tab=chamcong)',
     @Nguoi = 'claude:diemdanh-vaitro';
GO
