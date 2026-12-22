/* =============================================================================
   Phase 15 (30/11/2026) — Danh mục NHÓM DOANH THU (thay mã cứng): tài khoản doanh thu theo chế độ + thuế GTGT mặc định / không chịu thuế
   Dùng cho: hóa đơn đầu ra (KT_HOADON.NhomDoanhThu), dòng báo giá (KH_BAOGIA_DONG.NhomDoanhThu), ghi sổ & phân bổ 3387.
   Thuế suất mặc định / KCT CHỈ gợi ý khi lập hóa đơn và để TRỐNG khi khởi tạo — kế toán tự cấu hình sau khi xác nhận điều kiện
   "không chịu thuế GTGT" của phần mềm / dịch vụ phần mềm (không suy diễn sẵn trong dữ liệu mẫu).
   CK_KT_HOADON_NhomDoanhThu (5 mã cứng) được thay bằng FK sang danh mục. Idempotent. DEV trước rồi PROD.
   ============================================================================= */
IF OBJECT_ID('dbo.KT_NHOMDOANHTHU') IS NULL
CREATE TABLE dbo.KT_NHOMDOANHTHU (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_KT_NHOMDOANHTHU PRIMARY KEY DEFAULT NEWID(),
    Ma VARCHAR(20) NOT NULL CONSTRAINT UQ_KT_NHOMDOANHTHU_Ma UNIQUE,
    Ten NVARCHAR(200) NOT NULL,
    TaiKhoanTT200 VARCHAR(20) NOT NULL, TaiKhoanTT133 VARCHAR(20) NOT NULL,
    ThueSuatMacDinh DECIMAL(5,2) NULL,             -- gợi ý khi lập hóa đơn
    KhongChiuThue BIT NOT NULL CONSTRAINT DF_KT_NHOMDOANHTHU_KCT DEFAULT 0,
    MoTa NVARCHAR(500) NULL, ThuTu INT NOT NULL CONSTRAINT DF_KT_NHOMDOANHTHU_ThuTu DEFAULT 100,
    IsActived BIT NOT NULL CONSTRAINT DF_KT_NHOMDOANHTHU_IsActived DEFAULT 1,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(256) NULL, NgaySua DATETIME NULL, NguoiSua VARCHAR(256) NULL,
    CONSTRAINT CK_KT_NHOMDOANHTHU CHECK (ThueSuatMacDinh IS NULL OR ThueSuatMacDinh BETWEEN 0 AND 100)
);
GO
MERGE dbo.KT_NHOMDOANHTHU AS d
USING (VALUES
    ('LICENSE',   N'Bản quyền phần mềm',               '5111', '5111', NULL, 0, N'Bán/cho thuê bản quyền phần mềm thương phẩm', 10),
    ('TRIENKHAI', N'Triển khai, cài đặt',               '5113', '5113', NULL, 0, N'Cài đặt, chuyển đổi dữ liệu, đào tạo', 20),
    ('TUVAN',     N'Tư vấn, thiết kế',                  '5113', '5113', NULL, 0, N'Khảo sát, tư vấn, thiết kế giải pháp', 30),
    ('BAOTRI',    N'Bảo trì, hỗ trợ, thuê bao',         '5113', '5113', NULL, 0, N'Bảo trì, hỗ trợ kỹ thuật, dịch vụ thuê bao (SaaS)', 40),
    ('KHAC',      N'Khác',                              '5113', '5113', NULL, 0, NULL, 90)
) AS s (Ma, Ten, Tk200, Tk133, Ts, Kct, MoTa, ThuTu)
ON d.Ma = s.Ma
WHEN NOT MATCHED THEN INSERT (Id, Ma, Ten, TaiKhoanTT200, TaiKhoanTT133, ThueSuatMacDinh, KhongChiuThue, MoTa, ThuTu, IsActived, NgayTao, NguoiTao)
    VALUES (NEWID(), s.Ma, s.Ten, s.Tk200, s.Tk133, s.Ts, s.Kct, s.MoTa, s.ThuTu, 1, GETDATE(), 'phase15');
GO
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_KT_HOADON_NhomDoanhThu')
    ALTER TABLE dbo.KT_HOADON DROP CONSTRAINT CK_KT_HOADON_NhomDoanhThu;
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_KT_HOADON_NhomDoanhThu')
    ALTER TABLE dbo.KT_HOADON WITH CHECK ADD CONSTRAINT FK_KT_HOADON_NhomDoanhThu FOREIGN KEY (NhomDoanhThu) REFERENCES dbo.KT_NHOMDOANHTHU(Ma);
GO
