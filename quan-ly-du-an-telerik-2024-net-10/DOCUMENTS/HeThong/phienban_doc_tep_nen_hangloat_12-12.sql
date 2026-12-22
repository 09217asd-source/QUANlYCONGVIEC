-- 12/12/2026 — «Có gì mới»: đọc hàng loạt trong tệp nén không cần tắt cửa sổ (chỉ FE). Ghi chú DOCUMENTS/ClaudeMemory/doc-tep-nen-antoan-1212.md
-- Chủ dự án «Ghi DEV + PROD» 12/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @Muc=N'Tệp & hồ sơ',
  @NoiDung=N'**Đọc hàng loạt trong tệp nén, không cần tắt cửa sổ**: mọi loại tệp trong gói (cả Word/Excel/PowerPoint đời cũ, ảnh HEIC, thư .eml/.msg) xem ngay ở khung bên phải, bấm ‹ › hoặc phím ← → để sang tệp kế; tệp nén lồng bên trong mở thành thư mục ngay trong cây (không mở thêm cửa sổ). Nút **«Chọn»** cạnh ô tìm: tick từng tệp hoặc cả thư mục → **«Đọc liên tục»** các tệp đã chọn qua nhiều thư mục, hoặc **«Tải .zip»** gom các tệp đã chọn thành một tệp (giữ thư mục); có «Chọn hết» / «Bỏ chọn». Dùng được trên điện thoại — [/HoSoDuAn/HoSoChung](/HoSoDuAn/HoSoChung)',
  @Nguoi='claude:doc-tep-nen';
