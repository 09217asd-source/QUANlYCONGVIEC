-- «Có gì mới» 14/12: kế hoạch chi phí theo bảng tính chi phí triển khai. ĐÃ chạy DEV + PROD 14/12 (nháp v2026.12.13-b1).
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Dự án – Quản lý dự án',
  @NoiDung=N'**Kế hoạch chi phí dự án trình bày như bảng tính**: các nhóm chi phí đánh số 1, 2, 3…; cuối bảng có dòng «TỔNG Chi phí triển khai kế hoạch» kèm % trên giá trị hợp đồng; cột Thời gian có đơn vị (tháng / ngày / tuần…) — [/ChiPhiDuAn](/ChiPhiDuAn)',
  @Nguoi='claude:dinhmuc-chiphi';
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Tài chính',
  @NoiDung=N'**Kế hoạch tài chính › Chi phí vận hành**: nút «Định phí mẫu» điền sẵn trụ sở 10 triệu/tháng, điện nước 7 triệu/tháng, khấu hao tài sản 2 triệu/người/tháng (khoản đã có số giữ nguyên, bấm «Lưu nháp» mới ghi) — [/ChiPhiDuAn/KeHoachTaiChinh](/ChiPhiDuAn/KeHoachTaiChinh)',
  @Nguoi='claude:dinhmuc-chiphi';
