/* 11/12/2026 — Nâng cấp theo «Mô tả smartbee» hình 35 (Chấm công – Thu nhập › Chấm công: bảng chi tiết tháng có cột «Mã NV» + lọc «Loại nhân sự» NS01/NS02/NS04).
   sp_CL_CHAMNHANH lệnh bc-thang: thêm cột MaNv vào mỗi dòng Ds = TAIKHOAN.MaNV (sau 11/12 = mã hồ sơ theo quy cách NS01_/NS01_NS_/NS02_CTV_/NS04_).
   CHỈ THÊM MỘT CỘT ĐỌC, không đổi logic khác. VÁ TẠI CHỖ: đọc định nghĩa đang chạy, chèn sau cột LoaiNv rồi CREATE OR ALTER — không đè thay đổi của phiên khác.
   Chạy lại được: đã có MaNv thì bỏ qua; không thấy đoạn neo thì THROW (không sửa gì).
   ĐÃ CHẠY: DEV 11/12 · PROD ✓ 11/12 (chủ dự án «Chạy PROD»; md5 DEV = PROD D4A9D8BE; định nghĩa PROD trước khi vá lưu scratchpad bk_sp_CL_CHAMNHANH_PROD_truoc_manv_20261211.sql).
   Phục hồi: bỏ đoạn «(SELECT TOP (1) tk.MaNV … ) AS MaNv,» bằng REPLACE ngược. */
SET NOCOUNT ON;
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_CL_CHAMNHANH'));
DECLARE @neo NVARCHAR(200) = N'CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @Th3b) l WHERE t.Id = c.TaiKhoanId) AS LoaiNv,';
DECLARE @them NVARCHAR(400) = N' (SELECT TOP (1) tk.MaNV FROM dbo.TAIKHOAN tk WHERE tk.Id = c.TaiKhoanId) AS MaNv,';
IF @d IS NULL THROW 51990, N'Không có dbo.sp_CL_CHAMNHANH.', 1;
IF CHARINDEX(@them, @d) > 0
    PRINT N'Đã có MaNv — bỏ qua.';
ELSE IF CHARINDEX(@neo, @d) = 0
    THROW 51991, N'Không tìm thấy đoạn neo cột LoaiNv trong bc-thang — chưa sửa gì.', 1;
ELSE
BEGIN
    SET @d = STUFF(@d, CHARINDEX(@neo, @d) + LEN(@neo), 0, @them);
    DECLARE @p0 INT = PATINDEX(N'%CREATE%PROC%', @d);
    IF SUBSTRING(@d, @p0, 40) NOT LIKE N'CREATE%OR%ALTER%' SET @d = STUFF(@d, @p0, 6, N'CREATE OR ALTER');
    EXEC sp_executesql @d;
    PRINT N'Đã thêm MaNv.';
END
