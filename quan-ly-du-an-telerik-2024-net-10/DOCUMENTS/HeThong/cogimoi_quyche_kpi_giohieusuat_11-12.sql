-- «Có gì mới»: màn Quy chế KPI hiện đúng cách tính giờ công hiệu suất theo thang điểm (11/12/2026, phiên huongdan-kpi; chủ dự án «Ghi Có gì mới DEV + PROD»).
-- Chạy được cả DEV lẫn PROD: DEV ghi vào nháp v2026.12.11-b1, PROD vào nháp v2026.12.11-b2 (nháp PROD b1 đã xoá mềm). Kiểm trùng: đã có mục chứa «Quy chế KPI hiện đúng» thì bỏ qua.
-- Tình trạng: dòng cuối tệp.
DECLARE @pb varchar(30) = CASE WHEN DB_NAME() = 'QUANLYDUAN_2024' THEN 'v2026.12.11-b2' ELSE 'v2026.12.11-b1' END;
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma LIKE N'phien-ban-v%' AND ISNULL(IsDeleted,0) = 0 AND NoiDung LIKE N'%Quy chế KPI hiện đúng%')
EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b23', @PhienBan=@pb, @Muc=N'Nhân sự',
     @NoiDung=N'**Quy chế KPI hiện đúng cách tính đang áp dụng**: giờ công hiệu suất = giờ đã ghi trên công việc (được duyệt) × hệ số độ khó; tiến độ và chất lượng được cộng / trừ vào điểm KPI tháng, không nhân vào giờ — bảng hệ số tiến độ / chất lượng và 2 ô tương ứng trong «Tự tính thử» tự ẩn khi thang điểm không dùng — [/ThongTinNhanSu/QuyCheKPI](/ThongTinNhanSu/QuyCheKPI)',
     @Nguoi='claude:huongdan-kpi-1112';
-- DEV ✓ 11/12 (nháp v2026.12.11-b1 v1.5) · PROD ✓ 11/12 (nháp v2026.12.11-b2 v1.5); lần 2 mỗi bên bỏ qua
