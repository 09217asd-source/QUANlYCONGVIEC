/* 11/12/2026 khuya — chủ dự án «Chạy PROD»: tính lại điểm tháng T1–T12/2026 theo giờ công file mô tả
   (diem_giocong_theo_mota_11-12_sinh.py: giờ tự làm + giờ duyệt ÷ số người duyệt, chỉ việc cấp lá, trần 8h/ngày; bỏ trưởng phòng ×1,3).
   Tháng đã chốt (TrangThai = 1) không đổi (SP tự bỏ qua). 2025 KHÔNG tính lại trong lần này.
   ĐÃ CHẠY: PROD 11/12/2026 khuya ✓
   Phục hồi: DELETE x FROM HR_DIEMTHANG_DUAN x JOIN HR_DIEMTHANG d ON d.Id = x.DiemThangId WHERE d.Nam = 2026 AND d.TrangThai = 0;
             DELETE HR_DIEMTHANG WHERE Nam = 2026 AND TrangThai = 0;
             INSERT HR_DIEMTHANG SELECT * FROM _bk_HR_DIEMTHANG_mota_20261211 WHERE Nam = 2026 AND TrangThai = 0;
             INSERT HR_DIEMTHANG_DUAN SELECT x.* FROM _bk_HR_DIEMTHANG_DUAN_mota_20261211 x
               JOIN _bk_HR_DIEMTHANG_mota_20261211 b ON b.Id = x.DiemThangId WHERE b.Nam = 2026 AND b.TrangThai = 0; */
IF OBJECT_ID('dbo._bk_HR_DIEMTHANG_mota_20261211') IS NULL SELECT * INTO dbo._bk_HR_DIEMTHANG_mota_20261211 FROM dbo.HR_DIEMTHANG;
IF OBJECT_ID('dbo._bk_HR_DIEMTHANG_DUAN_mota_20261211') IS NULL SELECT * INTO dbo._bk_HR_DIEMTHANG_DUAN_mota_20261211 FROM dbo.HR_DIEMTHANG_DUAN;
IF OBJECT_ID('dbo._bk_HR_DIEMCHUYENCAN_NGAY_mota_20261211') IS NULL SELECT * INTO dbo._bk_HR_DIEMCHUYENCAN_NGAY_mota_20261211 FROM dbo.HR_DIEMCHUYENCAN_NGAY;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2026, 1, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2026, 2, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2026, 3, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2026, 4, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2026, 5, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2026, 6, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2026, 7, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2026, 8, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2026, 9, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2026, 10, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2026, 11, NULL, 1;
GO
EXEC dbo.sp_DIEMTHANG_Tinh 2026, 12, NULL, 1;
GO
