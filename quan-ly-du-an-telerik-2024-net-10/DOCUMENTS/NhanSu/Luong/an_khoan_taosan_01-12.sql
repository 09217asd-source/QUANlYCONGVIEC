/* 01/12/2026 — Ẩn dòng lương khoán TẠO SẴN (người dùng xác nhận «Ẩn các dòng này», sau rà soát T1–T12):
   ghi chú trống, không có chuyển khoản, không có trong file lương:
     • Mạch Thị Kim Hạnh T1–T3/2026 (trước ngày vào 01/04/2026) — 5.000.000 / tháng
     • Đặng Minh Khuyên T4, T5, T10/2026 (đang là nhân viên chính thức, đã lương ở NS 3341) — 8.179.200 / tháng
   Dòng bảng lương NS 3341 của Khuyên giữ nguyên. IsDeleted = 1 (giữ lại), sao lưu _bk_khoan_taosan_20261201. Chỉ PROD.
   UPDATE l SET IsDeleted = 1, NguoiSua = 'an-khoan-taosan' FROM dbo.HR_LUONGKHOAN_THANG l JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId
   WHERE l.Nam = 2026 AND ISNULL(l.GhiChu, '') = '' AND ((n.HoTen = N'Mạch Thị Kim Hạnh' AND l.Thang IN (1,2,3)) OR (n.HoTen = N'Đặng Minh Khuyên' AND l.Thang IN (4,5,10))); */
/* + Hoàng Minh Khánh, Mạch Thị Kim Hạnh khoán T10/2026 (5.000.000, ghi chú trống, sau ngày nghỉ, không chuyển khoản) — cùng loại, đã ẩn; sao lưu thêm vào _bk_khoan_taosan_20261201. */
