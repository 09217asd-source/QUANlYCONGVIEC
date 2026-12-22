/* 11/12/2026 — chủ dự án: «hàm này tính lại toàn bộ tất cả dữ liệu trên PROD» (đặc tả giờ công, người duyệt 100% trần 8h/ngày).
   Chạy SAU diem_giocong_dacta_duyet100_11-12_sinh.py. Sao lưu toàn bộ điểm trước khi tính; tính lại T1–T12/2026 mọi người (tháng đã chốt TrangThai = 1 không đổi).
   Chạy bằng kết nối autocommit (sp_DIEMCHUYENCAN_Chot có ROLLBACK bên trong).
   ĐÃ CHẠY: PROD 11/12/2026 ✓
   Phục hồi: DELETE x FROM HR_DIEMTHANG_DUAN x JOIN HR_DIEMTHANG d ON d.Id = x.DiemThangId WHERE d.Nam = 2026 AND d.TrangThai = 0;
             DELETE HR_DIEMTHANG WHERE Nam = 2026 AND TrangThai = 0;
             INSERT HR_DIEMTHANG SELECT * FROM _bk_HR_DIEMTHANG_duyet100_20261211 b WHERE b.TrangThai = 0;
             INSERT HR_DIEMTHANG_DUAN SELECT x.* FROM _bk_HR_DIEMTHANG_DUAN_duyet100_20261211 x JOIN _bk_HR_DIEMTHANG_duyet100_20261211 b ON b.Id = x.DiemThangId WHERE b.TrangThai = 0; */
IF OBJECT_ID('dbo._bk_HR_DIEMTHANG_duyet100_20261211') IS NULL SELECT * INTO dbo._bk_HR_DIEMTHANG_duyet100_20261211 FROM dbo.HR_DIEMTHANG;
IF OBJECT_ID('dbo._bk_HR_DIEMTHANG_DUAN_duyet100_20261211') IS NULL SELECT * INTO dbo._bk_HR_DIEMTHANG_DUAN_duyet100_20261211 FROM dbo.HR_DIEMTHANG_DUAN;
IF OBJECT_ID('dbo._bk_HR_DIEMCHUYENCAN_NGAY_duyet100_20261211') IS NULL SELECT * INTO dbo._bk_HR_DIEMCHUYENCAN_NGAY_duyet100_20261211 FROM dbo.HR_DIEMCHUYENCAN_NGAY;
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
