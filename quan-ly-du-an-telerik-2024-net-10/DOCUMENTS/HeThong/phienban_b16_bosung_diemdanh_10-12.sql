/* 10/12/2026 — bổ sung ghi chú «Có gì mới» bản v2026.12.06-b16 (bản chủ dự án sắp build): Điểm danh + bảng tháng chấm/sửa tại ô,
   chọn dự án / Bảng tiền công / dán Excel, thanh đầu trang không đè chữ. SP bỏ qua dòng trùng nguyên văn → chạy lại an toàn.
   Bản nháp v2026.12.10-b1 (chỉ có trên DEV, chỉ chứa 2 dòng cũ của phiên này) được xoá mềm.
   Đã chạy: DEV + PROD 10/12/2026 — NoiDung b16 DEV = PROD md5 CF862D6F…, SoPhu 9; sao lưu PROD trước: _bk_phienban_b16_PROD_truoc_bosung_20261210.md */
SET NOCOUNT ON;
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBan = 'v2026.12.06-b16', @Muc = N'Chấm công – Sản lượng',
     @NoiDung = N'**Điểm danh**: mỗi người hiện luôn dữ liệu đã điểm danh (trạng thái · ai · lúc nào · vào–ra · tự chấm) + lọc «Đã / Chưa điểm danh»; điểm danh không còn ghi đè giờ đã có. Nút «Bảng tháng»: người lao động × ngày, Công / chuẩn, giờ, OT, muộn, thiếu giờ ra, vắng (ngày làm việc không có công hiện V nhạt), phép, chưa chốt — bấm ô để chấm / sửa ngay, tick nhiều người để chấm hàng loạt một ngày — [/ChamCongNhanSuDuAn](/ChamCongNhanSuDuAn)',
     @Nguoi = 'claude:chamcong-sanluong';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBan = 'v2026.12.06-b16', @Muc = N'Chấm công – Sản lượng',
     @NoiDung = N'**Chọn dự án**: chọn được mọi dự án ở cột trái (trước đây dự án ngoài danh sách cũ làm ẩn hết tab, tab Tổng hợp đứng ở dự án khác); «Bảng tiền công» hiện đủ danh sách nhân sự; dán Excel nhiều dòng điền đủ dòng, Enter giữ số vừa gõ — [/ChamCongNhanSuDuAn](/ChamCongNhanSuDuAn)',
     @Nguoi = 'claude:chamcong-sanluong';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBan = 'v2026.12.06-b16', @Muc = N'Giao diện',
     @NoiDung = N'**Thanh đầu trang**: màn hình cỡ máy tính bảng / cửa sổ hẹp không còn bị các nút đè lên chữ đường dẫn; số thông báo trên chuông nhỏ gọn, không che chuông',
     @Nguoi = 'claude:chamcong-sanluong';
UPDATE dbo.HETHONG_HUONGDAN SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = 'claude:chamcong-sanluong'
WHERE Ma = 'phien-ban-v2026-12-10-b1' AND ISNULL(IsDeleted, 0) = 0
  AND NoiDung NOT LIKE N'%Vào ca%' AND (LEN(NoiDung) - LEN(REPLACE(NoiDung, N'- **', N''))) / 4 <= 2;   -- chỉ xoá khi nháp chỉ có 2 dòng của phiên này
