/* =============================================================================
   Phase 14 (30/11/2026) — Kế toán ngành phần mềm: ghi sổ hóa đơn theo nhóm doanh thu + không chịu thuế
   KT_HOADON thêm: NhomDoanhThu (LICENSE · TUVAN · TRIENKHAI · BAOTRI · KHAC → TK 5111 / 5113),
                   TaiKhoanChiPhi (hóa đơn đầu vào, mặc định 642 / 6422), KhongChiuThue (KCT ≠ thuế suất 0%).
   Chỉ THÊM cột NULL + CHECK. Idempotent. DEV trước rồi PROD.
   ============================================================================= */
IF COL_LENGTH('dbo.KT_HOADON', 'NhomDoanhThu') IS NULL ALTER TABLE dbo.KT_HOADON ADD NhomDoanhThu VARCHAR(20) NULL;
IF COL_LENGTH('dbo.KT_HOADON', 'TaiKhoanChiPhi') IS NULL ALTER TABLE dbo.KT_HOADON ADD TaiKhoanChiPhi VARCHAR(20) NULL;
IF COL_LENGTH('dbo.KT_HOADON', 'KhongChiuThue') IS NULL ALTER TABLE dbo.KT_HOADON ADD KhongChiuThue BIT NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_KT_HOADON_NhomDoanhThu')
    ALTER TABLE dbo.KT_HOADON WITH CHECK ADD CONSTRAINT CK_KT_HOADON_NhomDoanhThu CHECK (NhomDoanhThu IS NULL OR NhomDoanhThu IN ('LICENSE', 'TUVAN', 'TRIENKHAI', 'BAOTRI', 'KHAC'));
GO
