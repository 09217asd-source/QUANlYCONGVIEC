/* Thông báo công khai «Tăng ca trong điểm tích luỹ» (10/12/2026) — ĐÃ chạy PROD 10/12 (chủ dự án «Chạy PROD»): Có gì mới vào nháp v2026.12.10-b2; Thông báo nhanh F2F98E88 tới 72 người (chuông; báo tức thời chỉ khi gửi qua BE).
   1) «Có gì mới» (ghi vào bản nháp phiên bản mới nhất) · 2) Thông báo nhanh cả công ty, gửi dưới tên ceo (chuông + báo tức thời khi BE gửi; chạy SP thì chỉ có chuông). */
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay = 'v2026.12.06-b19', @Muc = N'Điểm đánh giá & KPI',
     @NoiDung = N'**Tăng ca trong điểm tích luỹ** (từ tháng 12/2026): giờ tăng ca chỉ cộng tích luỹ khi ngày đó có chấm công, tối đa 40 giờ/tháng, tăng ca ngày nghỉ / lễ ×1,2. Lương tăng ca và điểm cộng «Nhận việc gấp / OT» giữ nguyên — [/ThongTinNhanSu/DiemDanhGia](/ThongTinNhanSu/DiemDanhGia)',
     @Nguoi = 'claude:kpi-tangca-1012';
GO
EXEC dbo.sp_HT_TBNHANH_Gui @UserName = N'ceo', @CongTy = 1, @MucDo = 'info', @Url = N'/ThongTinNhanSu/DiemDanhGia',
     @TieuDe = N'Thay đổi cách tính tăng ca vào điểm tích luỹ từ tháng 12/2026',
     @NoiDung = N'Từ tháng 12/2026, giờ tăng ca được cộng vào điểm tích luỹ (căn cứ thưởng cuối năm) theo 3 nguyên tắc: (1) chỉ tính ngày có chấm công (tại công ty, dự án, hiện trường hoặc làm từ xa đã duyệt) và không khai vượt giờ có mặt; (2) tối đa 40 giờ tăng ca/tháng; (3) tăng ca ngày nghỉ, ngày lễ tính ×1,2. Tiền lương tăng ca và điểm cộng «Nhận việc gấp / OT» không đổi. Ngày quên chấm công: gửi đơn bổ sung để được tính lại. Chi tiết: Điểm đánh giá & KPI › Thang điểm.';
GO
