EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b14', @Muc=N'Chấm công',
  @NoiDung=N'**Nhập sản lượng theo hạng mục trên điện thoại**: Nhập nhanh sản lượng có nút «Theo hạng mục» — chọn một công việc và một ngày, mỗi người một số lớn với nút −1 / +1 / +5 / +10, chạm số để gõ, «Chia đều» tổng của tổ; nút 📷 chụp ảnh minh chứng tự đóng dấu giờ máy chủ + GPS, gắn vào dòng bảng công (xem ở 📎) — [/?dact=1](/?dact=1)',
  @Nguoi='claude:quanly-cc-dot2';
GO
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b14', @Muc=N'Chấm công',
  @NoiDung=N'**Ảnh tập thể khi điểm danh**: Điểm danh có nút «Ảnh tập thể» — chụp một ảnh cả tổ làm minh chứng, tự đóng dấu giờ máy chủ + GPS + dự án + số người có mặt, lưu vào Nhật ký chấm công (không nhận diện khuôn mặt) — [/?dact=1](/?dact=1)',
  @Nguoi='claude:quanly-cc-dot2';
