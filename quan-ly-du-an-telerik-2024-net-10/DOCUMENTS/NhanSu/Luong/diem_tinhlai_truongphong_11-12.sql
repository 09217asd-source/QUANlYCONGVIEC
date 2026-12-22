/* 11/12/2026 — chủ dự án «Chạy PROD»: tính lại TOÀN BỘ điểm tháng T1–T12/2025 và T1–T12/2026 theo công thức trưởng phòng
   (diem_truongphong_binhquan_11-12_sinh.py: bình quân giờ đã duyệt 1 nhân viên × 1,3 / 1,15 + giờ trực tiếp, × điểm tháng của mình,
   sàn ≥ nhân viên cao nhất × 1,01, giờ nhập hộ về nhân viên). Tháng đã chốt (TrangThai = 1) không đổi. Chạy bằng kết nối autocommit.
   ĐÃ CHẠY: PROD 11/12/2026 ✓
   Phục hồi: DELETE x FROM HR_DIEMTHANG_DUAN x JOIN HR_DIEMTHANG d ON d.Id = x.DiemThangId WHERE d.Nam IN (2025, 2026) AND d.TrangThai = 0;
             DELETE HR_DIEMTHANG WHERE Nam IN (2025, 2026) AND TrangThai = 0;
             INSERT HR_DIEMTHANG SELECT * FROM _bk_HR_DIEMTHANG_truongphong_20261211 WHERE Nam IN (2025, 2026) AND TrangThai = 0;
             INSERT HR_DIEMTHANG_DUAN SELECT x.* FROM _bk_HR_DIEMTHANG_DUAN_truongphong_20261211 x
               JOIN _bk_HR_DIEMTHANG_truongphong_20261211 b ON b.Id = x.DiemThangId WHERE b.Nam IN (2025, 2026) AND b.TrangThai = 0; */
IF OBJECT_ID('dbo._bk_HR_DIEMTHANG_truongphong_20261211') IS NULL SELECT * INTO dbo._bk_HR_DIEMTHANG_truongphong_20261211 FROM dbo.HR_DIEMTHANG;
IF OBJECT_ID('dbo._bk_HR_DIEMTHANG_DUAN_truongphong_20261211') IS NULL SELECT * INTO dbo._bk_HR_DIEMTHANG_DUAN_truongphong_20261211 FROM dbo.HR_DIEMTHANG_DUAN;
IF OBJECT_ID('dbo._bk_HR_DIEMCHUYENCAN_NGAY_truongphong_20261211') IS NULL SELECT * INTO dbo._bk_HR_DIEMCHUYENCAN_NGAY_truongphong_20261211 FROM dbo.HR_DIEMCHUYENCAN_NGAY;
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
