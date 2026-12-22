-- 14/12 «Làm theo hình» bảng tính chi phí triển khai: đơn vị của cột Thời gian (tháng / ngày / …) cho dòng kế hoạch chi phí.
-- Cột cho phép rỗng (NULL = không ghi đơn vị, như cũ) → BE cũ bỏ qua cột; chạy TRƯỚC khi deploy BE mới (CORE EF có thuộc tính DonViThoiGian).
-- Không đổi số đã lưu. Idempotent.
-- Đã chạy: DEV 14/12 · PROD 14/12 (cột giống hệt DEV: nvarchar(20) NULL)
IF COL_LENGTH('dbo.DUAN_KEHOACH_CHIPHI_CHITIET', 'DonViThoiGian') IS NULL
    ALTER TABLE dbo.DUAN_KEHOACH_CHIPHI_CHITIET ADD DonViThoiGian NVARCHAR(20) NULL;
GO
-- Phục hồi: ALTER TABLE dbo.DUAN_KEHOACH_CHIPHI_CHITIET DROP COLUMN DonViThoiGian;  (chỉ sau khi gỡ BE mới)
