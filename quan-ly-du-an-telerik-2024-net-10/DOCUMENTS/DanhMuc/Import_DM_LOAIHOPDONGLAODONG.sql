-- =============================================
-- Author:		nhidh
-- Create date: 25-11-2026
-- Description:	Import dữ liệu loại hợp đồng lao động (lấy từ DM_LOAIHOPDONG)
--				GIỮ NGUYÊN Id để NHANSU_QUANLYHOPDONG.LoaiHopDongId vẫn khớp khi chuyển sang bảng mới
--				Chạy lại nhiều lần không bị trùng (bỏ qua Id hoặc Ma đã tồn tại)
-- =============================================

INSERT INTO DM_LOAIHOPDONGLAODONG (Id, Ma, TenGoi, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua, NgayXoa, NguoiXoa, IsActived, IsDeleted)
SELECT s.Id, s.Ma, s.TenGoi, s.GhiChu, s.NgayTao, s.NguoiTao, s.NgaySua, s.NguoiSua, NULL, NULL, 1, 0
FROM (VALUES
	(CAST('F102AF61-1DD8-49B9-8379-24EE78083031' AS UNIQUEIDENTIFIER), N'HDKCTH', N'Hợp đồng không có thời hạn', NULL, CAST('2026-10-23 16:40:28.457' AS DATETIME), 'admin', CAST('2026-10-23 16:40:28.457' AS DATETIME), 'admin'),
	(CAST('A46E6749-8495-4C99-B3F1-27EDDDE92F56' AS UNIQUEIDENTIFIER), N'HDK',    N'Hợp đồng khoán',             NULL, CAST('2026-10-23 16:39:29.297' AS DATETIME), 'admin', CAST('2026-10-23 16:39:29.297' AS DATETIME), 'admin'),
	(CAST('F72457D5-81ED-4AAB-B4BF-44B31A5617AF' AS UNIQUEIDENTIFIER), N'HDCTH',  N'Hợp đồng có thời hạn',       NULL, CAST('2026-03-30 09:34:15.440' AS DATETIME), 'admin', CAST('2026-10-23 16:39:17.013' AS DATETIME), 'admin'),
	(CAST('08E546E7-B480-407D-AFD2-6FB4A381EB0F' AS UNIQUEIDENTIFIER), N'CTV',    N'Hợp đồng cộng tác viên',     NULL, CAST('2026-11-19 09:34:36.473' AS DATETIME), 'admin', CAST('2026-11-19 09:34:36.473' AS DATETIME), 'admin')
) AS s (Id, Ma, TenGoi, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua)
WHERE NOT EXISTS (
	SELECT 1 FROM DM_LOAIHOPDONGLAODONG d
	WHERE d.Id = s.Id OR (d.Ma = s.Ma AND d.IsDeleted = 0)
)
GO

SELECT * FROM DM_LOAIHOPDONGLAODONG ORDER BY Ma
GO
