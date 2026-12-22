-- 07/12/2026 — sửa chữ mục «Khối lượng thi công dự án» trong «Có gì mới» (bản nháp b15, HETHONG_HUONGDAN):
-- chức năng đã chuyển vào Xem dự án › Báo cáo & Thống kê › Thống kê (không còn nút cạnh «Nhập nhanh» / tab Chấm công).
-- Idempotent (chỉ thay khi còn chữ cũ). Phục hồi: đảo @Moi ↔ @Cu.
-- Đã chạy: DEV 07/12/2026; PROD 07/12/2026 (cùng mục chủ dự án «Chạy PROD» cho chức năng này).
DECLARE @Cu NVARCHAR(400) = N'kèm mẫu tài liệu lưu trữ – số hoá; mở bằng nút cạnh «Nhập nhanh» hoặc tab Chấm công của dự án — [/ChamCongNhanSuChinhLy](/ChamCongNhanSuChinhLy)';
DECLARE @Moi NVARCHAR(400) = N'kèm khối tài liệu lưu trữ – số hoá khi dự án có số liệu địa bàn; xem tại Xem dự án › Báo cáo & Thống kê › Thống kê — [/QuanLyDuAn](/QuanLyDuAn)';
UPDATE dbo.HETHONG_HUONGDAN SET NoiDung = REPLACE(CAST(NoiDung AS NVARCHAR(MAX)), @Cu, @Moi)
WHERE CHARINDEX(@Cu, CAST(NoiDung AS NVARCHAR(MAX))) > 0;   -- không dùng LIKE: «[» là ký tự đại diện
SELECT @@ROWCOUNT AS SoDong;
