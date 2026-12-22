/* =====================================================================
   Phase 8 (30/11/2026) — Mô hình tính phí trên HỢP ĐỒNG dự án (giai đoạn 1: Dự án → Timesheet → Hóa đơn → Lợi nhuận)
   Kế thừa DUAN_QUANLYDUAN_HOPDONG sẵn có (đã có trên DEV + PROD). Chỉ THÊM cột NULL, không đổi dữ liệu, không đổi SP.
   - LoaiTinhPhi : 1 = Time & Material (giờ đã duyệt × DonGiaGio) · 2 = Cố định theo mốc nghiệm thu (DOTTHANHTOAN)
                   3 = Trọn gói / thu trước trừ dần (TK 3387 → 511) · 4 = Thuê bao định kỳ (ChuKyThueBaoThang, GiaTriMoiKy)
   - DonGiaGio   : đơn giá bán 1 giờ công (T&M), theo MaTienTe của hợp đồng
   Idempotent: chạy lại nhiều lần an toàn.
   ===================================================================== */
IF COL_LENGTH('dbo.DUAN_QUANLYDUAN_HOPDONG', 'LoaiTinhPhi') IS NULL
    ALTER TABLE dbo.DUAN_QUANLYDUAN_HOPDONG ADD LoaiTinhPhi TINYINT NULL;
GO
IF COL_LENGTH('dbo.DUAN_QUANLYDUAN_HOPDONG', 'DonGiaGio') IS NULL
    ALTER TABLE dbo.DUAN_QUANLYDUAN_HOPDONG ADD DonGiaGio DECIMAL(18, 2) NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_DUAN_QUANLYDUAN_HOPDONG_LoaiTinhPhi')
    ALTER TABLE dbo.DUAN_QUANLYDUAN_HOPDONG WITH CHECK ADD CONSTRAINT CK_DUAN_QUANLYDUAN_HOPDONG_LoaiTinhPhi CHECK (LoaiTinhPhi IS NULL OR LoaiTinhPhi BETWEEN 1 AND 4);
GO
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_DUAN_QUANLYDUAN_HOPDONG_DonGiaGio')
    ALTER TABLE dbo.DUAN_QUANLYDUAN_HOPDONG WITH CHECK ADD CONSTRAINT CK_DUAN_QUANLYDUAN_HOPDONG_DonGiaGio CHECK (DonGiaGio IS NULL OR DonGiaGio >= 0);
GO
