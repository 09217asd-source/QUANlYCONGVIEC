/* 11/12/2026 khuya — chủ dự án «tính tất cả năm có phát sinh dữ liệu»: tính lại điểm tháng T1–T12/2025 theo giờ công file mô tả
   (2026 đã tính ở diem_tinhlai_mota_11-12.sql; 2024 không có giờ công / thang điểm → không tính). Tháng đã chốt không đổi.
   ĐÃ CHẠY: PROD 11/12/2026 khuya ✓
   Phục hồi: như diem_tinhlai_mota_11-12.sql, thay Nam = 2025 (sao lưu _bk_HR_DIEMTHANG_mota_20261211 chụp trước cả hai lần). */
IF OBJECT_ID('dbo._bk_HR_DIEMTHANG_mota_20261211') IS NULL THROW 50001, N'Thiếu sao lưu _bk_HR_DIEMTHANG_mota_20261211', 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 1, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 2, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 3, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 4, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 5, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 6, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 7, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 8, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 9, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 10, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 11, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2025, 12, NULL, 1;
GO
