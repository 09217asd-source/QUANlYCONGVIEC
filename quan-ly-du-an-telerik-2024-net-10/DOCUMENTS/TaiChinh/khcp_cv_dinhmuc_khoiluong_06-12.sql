/* 06/12/2026 — Khối lượng số hoá (popup Lập/Sửa kế hoạch chi phí) tự lấy theo CÔNG VIỆC danh mục (CongViecController).
   sp_DUAN_KHCP_TheoDoi 'CV' bộ 3 (danh mục công việc) trả thêm DonVi (định mức / ngày) + LoaiChamCongId — chỉ THÊM cột cuối,
   không đổi cột cũ. Sửa TẠI CHỖ bằng REPLACE trên định nghĩa đang chạy (SP này nhiều phiên cùng sửa → không ghi đè cả thân).
   Idempotent: đã có «DinhMuc, MucCongMin, DonVi» thì bỏ qua.
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 (chủ dự án: «liên kết lại dữ liệu đã có sẵn trên hệ thống PROD»)
   Phần (2) cùng tệp: KhoiLuongKH cho so sánh kế hoạch ↔ chấm công (DEV + PROD 06/12/2026).
   Phục hồi: chạy lại REPLACE ngược (đổi chuỗi mới → chuỗi cũ) theo khối cuối tệp. */
SET NOCOUNT ON;
DECLARE @cu  NVARCHAR(400) = N'SELECT CAST(Id AS VARCHAR(36)) Id, Ma, TenGoi, DinhMuc, MucCongMin FROM DM_CONGVIEC WHERE IsDeleted = 0 ORDER BY TenGoi;';
DECLARE @moi NVARCHAR(400) = N'SELECT CAST(Id AS VARCHAR(36)) Id, Ma, TenGoi, DinhMuc, MucCongMin, DonVi, LoaiChamCongId FROM DM_CONGVIEC WHERE IsDeleted = 0 ORDER BY TenGoi;';
DECLARE @s NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_DUAN_KHCP_TheoDoi'));
IF @s IS NULL THROW 51990, N'Không thấy dbo.sp_DUAN_KHCP_TheoDoi.', 1;
IF CHARINDEX(@moi, @s) > 0
    PRINT N'Đã có DonVi trong danh mục CV — bỏ qua.';
ELSE
BEGIN
    IF CHARINDEX(@cu, @s) = 0 THROW 51991, N'Định nghĩa SP đã đổi, không thấy câu SELECT danh mục cũ — kiểm tay.', 1;
    SET @s = REPLACE(@s, @cu, @moi);
    -- «CREATE   PROCEDURE dbo.sp_DUAN_KHCP_TheoDoi» (tìm ngược từ PROCEDURE, bỏ qua chữ CREATE trong chú thích đầu SP)
    DECLARE @q INT = CHARINDEX(N'PROCEDURE dbo.sp_DUAN_KHCP_TheoDoi', @s);
    DECLARE @p INT = @q - CHARINDEX(N'ETAERC', REVERSE(LEFT(@s, @q - 1))) - 5;
    SET @s = STUFF(@s, @p, @q - @p, N'CREATE OR ALTER ');
    EXEC sys.sp_executesql @s;
    PRINT N'Đã thêm DonVi, LoaiChamCongId vào danh mục CV.';
END
GO

/* 06/12/2026 (2) — so sánh KẾ HOẠCH ↔ CHẤM CÔNG theo công việc: bộ 1 của 'CV' trả thêm ThoiGianKH, DinhMucNgay, KhoiLuongKH.
   KhoiLuongKH = khối lượng dự trù quy về ĐVT công việc (không tin SL × TG vì dòng cũ ghi không thống nhất):
     đơn giá < 20.000đ (đơn giá / đơn vị) → thành tiền ÷ đơn giá; đơn giá ≥ 20.000đ (đơn giá công / ngày) → số công (= thành tiền ÷ đơn giá)
     × định mức / ngày của công việc (thiếu định mức → NULL); thiếu đơn giá → số lượng × thời gian. SoCongKH = số công dự trù. SoLuongKH giữ như cũ. */
DECLARE @s NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_DUAN_KHCP_TheoDoi'));
IF CHARINDEX(N'KhoiLuongKH', @s) > 0
    PRINT N'Đã có KhoiLuongKH — bỏ qua.';
ELSE
BEGIN
    DECLARE @a1 NVARCHAR(400) = N'ISNULL(c.SoLuong, c.KhoiLuong) SoLuongKH, c.DonGia, c.ThanhTien, c.IsDauRa,';
    DECLARE @b1 NVARCHAR(400) = N'tt.SoNguoi, tt.GioCong, tt.TuNgay, tt.DenNgay';
    IF CHARINDEX(@a1, @s) = 0 OR CHARINDEX(@b1, @s) = 0 THROW 51992, N'Định nghĩa SP đã đổi — kiểm tay.', 1;
    SET @s = REPLACE(@s, @a1, N'ISNULL(c.SoLuong, c.KhoiLuong) SoLuongKH, c.ThoiGian ThoiGianKH, c.DonGia, c.ThanhTien, c.IsDauRa,');
    SET @s = REPLACE(@s, @b1, @b1 + N', ds.ThoiGianKH, cv.DonVi DinhMucNgay,
               CASE WHEN ISNULL(ds.DonGia, 0) <= 0 OR ISNULL(ds.ThanhTien, 0) <= 0 THEN ds.SoLuongKH * ISNULL(NULLIF(ds.ThoiGianKH, 0), 1)
                    WHEN ds.DonGia < 20000 THEN ds.ThanhTien / ds.DonGia
                    WHEN ISNULL(cv.DonVi, 0) > 0 THEN ROUND(ds.ThanhTien / ds.DonGia, 2) * cv.DonVi
                    ELSE NULL END KhoiLuongKH,
               CASE WHEN ISNULL(ds.DonGia, 0) >= 20000 THEN ROUND(ISNULL(ds.ThanhTien, 0) / ds.DonGia, 2) END SoCongKH');
    DECLARE @q INT = CHARINDEX(N'PROCEDURE dbo.sp_DUAN_KHCP_TheoDoi', @s);
    DECLARE @p INT = @q - CHARINDEX(N'ETAERC', REVERSE(LEFT(@s, @q - 1))) - 5;
    SET @s = STUFF(@s, @p, @q - @p, N'CREATE OR ALTER ');
    EXEC sys.sp_executesql @s;
    PRINT N'Đã thêm KhoiLuongKH.';
END
GO

/* (3) chỗ đã chạy (2) bản đầu (người × ngày × định mức) → đổi sang công thức theo thành tiền ÷ đơn giá */
DECLARE @s NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_DUAN_KHCP_TheoDoi'));
DECLARE @c1 NVARCHAR(MAX) = N'               CASE WHEN ds.SoLuongKH IS NULL THEN NULL
                    WHEN ISNULL(cv.DonVi, 0) > 0 AND ISNULL(ds.DonGia, 0) >= 20000 THEN ds.SoLuongKH * ISNULL(NULLIF(ds.ThoiGianKH, 0), 1) * cv.DonVi
                    ELSE ds.SoLuongKH * ISNULL(NULLIF(ds.ThoiGianKH, 0), 1) END KhoiLuongKH';
DECLARE @c2 NVARCHAR(MAX) = N'               CASE WHEN ISNULL(ds.DonGia, 0) <= 0 OR ISNULL(ds.ThanhTien, 0) <= 0 THEN ds.SoLuongKH * ISNULL(NULLIF(ds.ThoiGianKH, 0), 1)
                    WHEN ds.DonGia < 20000 THEN ds.ThanhTien / ds.DonGia
                    WHEN ISNULL(cv.DonVi, 0) > 0 THEN ROUND(ds.ThanhTien / ds.DonGia, 2) * cv.DonVi
                    ELSE NULL END KhoiLuongKH,
               CASE WHEN ISNULL(ds.DonGia, 0) >= 20000 THEN ROUND(ISNULL(ds.ThanhTien, 0) / ds.DonGia, 2) END SoCongKH';
IF CHARINDEX(@c1, @s) > 0
BEGIN
    SET @s = REPLACE(@s, @c1, @c2);
    DECLARE @q INT = CHARINDEX(N'PROCEDURE dbo.sp_DUAN_KHCP_TheoDoi', @s);
    DECLARE @p INT = @q - CHARINDEX(N'ETAERC', REVERSE(LEFT(@s, @q - 1))) - 5;
    SET @s = STUFF(@s, @p, @q - @p, N'CREATE OR ALTER ');
    EXEC sys.sp_executesql @s;
    PRINT N'Đã đổi công thức KhoiLuongKH.';
END
GO

/* ---- PHỤC HỒI (chỉ chạy khi cần) ----
DECLARE @cu  NVARCHAR(400) = N'SELECT CAST(Id AS VARCHAR(36)) Id, Ma, TenGoi, DinhMuc, MucCongMin, DonVi, LoaiChamCongId FROM DM_CONGVIEC WHERE IsDeleted = 0 ORDER BY TenGoi;';
DECLARE @moi NVARCHAR(400) = N'SELECT CAST(Id AS VARCHAR(36)) Id, Ma, TenGoi, DinhMuc, MucCongMin FROM DM_CONGVIEC WHERE IsDeleted = 0 ORDER BY TenGoi;';
DECLARE @s NVARCHAR(MAX) = REPLACE(OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_DUAN_KHCP_TheoDoi')), @cu, @moi);
DECLARE @q INT = CHARINDEX(N'PROCEDURE dbo.sp_DUAN_KHCP_TheoDoi', @s);
DECLARE @p INT = @q - CHARINDEX(N'ETAERC', REVERSE(LEFT(@s, @q - 1))) - 5;
SET @s = STUFF(@s, @p, @q - @p, N'CREATE OR ALTER ');
EXEC sys.sp_executesql @s;
*/
