-- «Có gì mới»: 2 lối vào bài «KPI và Điểm tích luỹ» — ngăn «Thang điểm» (thẻ Điểm của tôi) + menu 🏅 KPI đầu trang (11/12/2026, phiên huongdan-kpi; chủ dự án «Ghi Có gì mới DEV + PROD»). Chỉ FE (sb-diemthang.js, sb-khung.js), chờ deploy.
-- Chạy được cả DEV lẫn PROD: DEV vào nháp v2026.12.11-b1, PROD vào nháp v2026.12.11-b2 (nháp PROD b1 đã xoá mềm). Kiểm trùng theo cụm «Lối vào nhanh bài KPI».
-- Tình trạng: dòng cuối tệp.
DECLARE @pb varchar(30) = CASE WHEN DB_NAME() = 'QUANLYDUAN_2024' THEN 'v2026.12.11-b2' ELSE 'v2026.12.11-b1' END;
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma LIKE N'phien-ban-v%' AND ISNULL(IsDeleted,0) = 0 AND NoiDung LIKE N'%Lối vào nhanh bài KPI%')
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @PhienBan=@pb, @Muc=N'Nhân sự',
     @NoiDung=N'**Lối vào nhanh bài KPI và điểm tích luỹ**: mục «Đọc nhanh: KPI và điểm tích luỹ» có ở menu 🏅 KPI trên thanh đầu trang và ở chân ngăn «Thang điểm» (thẻ Điểm của tôi) — [/Home/HuongDan?ma=kpi-diem-tichluy-cho-moi-nguoi](/Home/HuongDan?ma=kpi-diem-tichluy-cho-moi-nguoi)',
     @Nguoi='claude:huongdan-kpi-1112';
-- DEV ✓ 11/12 (nháp v2026.12.11-b1 v1.9) · PROD ✓ 11/12 (nháp v2026.12.11-b2 v1.9); mỗi bên 1 mục, lần 2 bỏ qua
