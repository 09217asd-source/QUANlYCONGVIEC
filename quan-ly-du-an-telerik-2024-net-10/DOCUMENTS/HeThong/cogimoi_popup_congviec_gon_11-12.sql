-- «Có gì mới»: popup Thêm/Sửa công việc gọn theo theme (11/12/2026 chiều, phiên thuvien-cv)
-- Chạy DEV + PROD 11/12 (chủ dự án «Ghi «Có gì mới» DEV và PROD»). Chỉ ghi qua sp_HT_PhienBan_GhiThayDoi (vào nháp mới nhất sau b22).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b22', @Muc=N'Công việc',
  @NoiDung=N'**Thêm / sửa công việc gọn hơn, theo màu giao diện**: bỏ khung lót và khoảng trống hai bên, các ô nhập cao bằng nhau, nhãn «Bản nháp mới» gọn, nút chọn vị trí lưu theo màu giao diện bạn chọn; tab Xử lý nhanh trên màn hẹp không còn bóp ô Tìm — [/QuanLyCongViec](/QuanLyCongViec)',
  @Nguoi='claude:thuvien-cv';
