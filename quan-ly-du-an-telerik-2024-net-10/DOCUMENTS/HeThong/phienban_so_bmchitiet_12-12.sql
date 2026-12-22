-- 12/12/2026 — «Có gì mới»: Sổ chấm công dự án = mẫu nhập sản lượng mở rộng + Export đủ sheet theo mẫu BMChiTiet (chỉ FE, commit cdbaa103c).
-- Chủ dự án «Ghi DEV» 12/12 — đã chạy DEV 12/12; «Chạy PROD» → đã chạy PROD 12/12 (nháp v2026.12.12-b1 hai bên).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b25', @Muc=N'Chấm công dự án',
  @NoiDung=N'**Sổ chấm công dự án gọn thành mẫu nhập sản lượng mở rộng**: thêm một cách cập nhật sản lượng kiểu bảng Excel — thanh sheet chỉ còn 3 sheet nhập (Nhập sản lượng · Chấm công ngày · Người & công việc), mở sổ là vào thẳng «Nhập sản lượng»; tiền công, báo cáo và sheet phụ vẫn tự tính nhưng không còn chen trên màn. Nhập xong bấm **«Export đủ sheet theo mẫu»** ở cuối thanh sheet → tải file **BMChiTiet_<mã dự án>_T<tháng>.xlsx** đủ mọi sheet theo biểu mẫu (sửa luôn lỗi bấm Export không tải tệp) — [/ChamCongNhanSuDuAn](/ChamCongNhanSuDuAn) › Quản lý sản lượng › Bảng công chi tiết',
  @Nguoi='claude:so-bmchitiet';
