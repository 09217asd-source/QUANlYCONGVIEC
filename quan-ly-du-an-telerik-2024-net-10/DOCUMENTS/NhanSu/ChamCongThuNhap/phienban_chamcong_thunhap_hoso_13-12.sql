-- 13/12/2026 — «Có gì mới»: hồ sơ nhân sự dạng mới + nhóm con «Chấm công – Thu nhập» (Chấm công · Thu nhập · Tiền lương · Đăng ký OT).
-- Chủ dự án đồng ý ghi 13/12. Chạy DEV + PROD 13/12.
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Nhân sự',
     @NoiDung = N'**Hồ sơ nhân sự dạng mới**: mở Xem hồ sơ là thấy thẻ thông tin + 4 ô số + 6 tab (Thông tin chung · Quá trình công tác & Lương · Hợp đồng · Thuế & Bảo hiểm · Hồ sơ đính kèm · Lịch sử), sửa ngay trên màn theo quyền; nút «Dạng hồ sơ cũ» để quay về dạng CV, hệ thống nhớ lựa chọn theo tài khoản — [/ThongTinNhanSu/Index](/ThongTinNhanSu/Index)',
     @Nguoi = 'claude:hoso-chamcong-thunhap';
GO
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Nhân sự',
     @NoiDung = N'**Chấm công (tuần × dự án)**: nhóm mới «Chấm công – Thu nhập» trong Quản lý nhân sự; xem giờ hành chính, OT, sản lượng từng ngày trong tuần theo dự án, người quản lý xác nhận hoặc trả lại phần tự khai ngay trên bảng — [/ChamCongNhanVien/ChamCongTuan](/ChamCongNhanVien/ChamCongTuan)',
     @Nguoi = 'claude:hoso-chamcong-thunhap';
GO
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Nhân sự',
     @NoiDung = N'**Thu nhập theo vai trò**: mỗi người xem thu nhập của mình (lương, tiền công, bảo hiểm, OT); trưởng phòng xem thêm phòng mình và duyệt OT; Ban Giám đốc / tài chính xem chi nhân sự toàn công ty theo nhóm — quyền do admin bật / tắt ở Phân quyền — [/Luong/ThuNhap](/Luong/ThuNhap)',
     @Nguoi = 'claude:hoso-chamcong-thunhap';
GO
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Lương',
     @NoiDung = N'**Tiền lương 6 bước trên một trang**: Lập bảng lương (bảng thanh toán theo mẫu NS 3341) · Nhập giờ công OT · Tính thêm giờ (so OT đã duyệt với bảng lương) · Tính lương chuẩn · Duyệt bảng lương · Thanh toán — mở ngay trong trang, không popup, cùng số với Sổ lương — [/Luong/TienLuong](/Luong/TienLuong)',
     @Nguoi = 'claude:hoso-chamcong-thunhap';
GO
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b26', @Muc = N'Nhân sự',
     @NoiDung = N'**Đăng ký làm thêm ngoài giờ**: mọi người đăng ký OT (giờ, dự án, kết quả cần đạt) → quản lý trực tiếp xác nhận kết quả → trưởng phòng phê duyệt; giờ được duyệt tự vào Sổ lương, có duyệt hàng loạt, nhập / xuất Excel, lịch sử từng dòng; tháng đã chi lương thì khoá — [/ChamCongNhanVien/DangKyOT](/ChamCongNhanVien/DangKyOT)',
     @Nguoi = 'claude:hoso-chamcong-thunhap';
GO
