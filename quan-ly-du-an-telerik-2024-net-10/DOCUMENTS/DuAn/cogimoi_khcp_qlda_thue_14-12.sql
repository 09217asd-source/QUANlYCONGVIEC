-- «Có gì mới» 14/12: kế hoạch chi phí — Chi phí QLDA % + Dự phòng thuế chỉ xem. ĐÃ chạy DEV + PROD 14/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Dự án – Quản lý dự án',
  @NoiDung=N'**Kế hoạch chi phí dự án**: nút «Chi phí QLDA 3 %» ở dòng TỔNG thêm dòng Chi phí quản lý dự án = 3 % giá trị hợp đồng trước VAT (sửa % ở ô Số lượng); dưới dòng TỔNG hiện «Dự phòng thuế» chỉ để xem, không cộng vào chi phí (CEO / Kế toán thấy) — [/ChiPhiDuAn](/ChiPhiDuAn)',
  @Nguoi='claude:dinhmuc-chiphi';
