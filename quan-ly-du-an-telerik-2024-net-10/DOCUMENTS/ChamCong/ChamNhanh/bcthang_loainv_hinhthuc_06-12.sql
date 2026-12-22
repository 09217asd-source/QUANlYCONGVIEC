/* 06/12/2026 — Chấm công – Thu nhập › Chấm công: lọc «Hình thức» (loại nhân viên tại cuối tháng).
   sp_CL_CHAMNHANH lệnh bc-thang: thêm cột LoaiNv vào mỗi dòng Ds = LoaiNhanVienId tại cuối tháng (dbo.fn_HR_NhanSu_LoaiTaiNgay,
   cùng nguồn diễn biến loại với Tổng thu nhập / lương). TAIKHOAN ↔ hồ sơ qua TAIKHOAN.NhanSuId (thiếu thì MaNV / UserName = MaNhanSu) — lần 1 nối UserName hụt 23/25 người PROD T11, lần 2 sửa.
   CHỈ THÊM MỘT CỘT ĐỌC, không đổi logic khác.

   VÁ TẠI CHỖ: đọc định nghĩa đang chạy, chèn cột rồi CREATE OR ALTER — không đè thay đổi của phiên khác trên cùng SP.
   Chạy lại được: đã có bản mới thì bỏ qua; có bản lần 1 thì nâng; không tìm thấy đoạn neo thì THROW (không sửa gì).
   Trạng thái: DEV + PROD đã chạy 06/12/2026 tối (PROD theo lệnh «Ghi PROD»).
   md5 OBJECT_DEFINITION (utf-16le): trước vá DEV = PROD = B57C06489255D356FADAF8AF059A9D22; sau vá DEV = PROD = 1B511F860C58D31FC8740E393FD1CF16.
   Sao lưu PROD trước vá: _saoluu_sp_CL_CHAMNHANH_PROD_truoc_loainv_06-12.sql. PROD T11 sau vá: 25/25 người có LoaiNv (17 CTV, 7 chính thức, 1 không lương).
   Phục hồi: bỏ đoạn «, (SELECT TOP (1) l.LoaiNhanVienId … ) AS LoaiNv» bằng cách đảo ngược REPLACE dưới đây. */
SET NOCOUNT ON;
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_CL_CHAMNHANH'));
DECLARE @neo NVARCHAR(400) = N'c.NghiPhep, c.NghiKhongLuong, c.LamTaiNha, c.CongTac, c.TrangThai, c.LechSauChot, c.NguoiDuyet1, c.NguoiDuyet2, c.NguoiChot,';
DECLARE @cu NVARCHAR(800) = N'(SELECT TOP (1) l.LoaiNhanVienId FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.MaNhanSu = t.UserName AND ISNULL(n.IsDeleted, 0) = 0
                                                  CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @Th3b) l WHERE t.Id = c.TaiKhoanId) AS LoaiNv,';
DECLARE @moi NVARCHAR(800) = N'(SELECT TOP (1) l.LoaiNhanVienId FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId OR (t.NhanSuId IS NULL AND n.MaNhanSu IN (t.MaNV, t.UserName) AND ISNULL(n.IsDeleted, 0) = 0)
                                                  CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @Th3b) l WHERE t.Id = c.TaiKhoanId) AS LoaiNv,';
DECLARE @them NVARCHAR(900) = @neo + N'
                                                 ' + @moi;
IF @d IS NULL THROW 51990, N'Không có dbo.sp_CL_CHAMNHANH.', 1;
IF CHARINDEX(@moi, @d) > 0
    PRINT N'Đã có LoaiNv (bản nối NhanSuId) — bỏ qua.';
ELSE IF CHARINDEX(@cu, @d) > 0
BEGIN   -- nâng bản vá lần 1 (nối UserName = MaNhanSu, PROD hụt 23/25 người) lên bản nối TAIKHOAN.NhanSuId
    SET @d = REPLACE(@d, @cu, @moi);
    DECLARE @p0 INT = PATINDEX(N'%CREATE%PROC%', @d);
    IF SUBSTRING(@d, @p0, 40) NOT LIKE N'CREATE%OR%ALTER%' SET @d = STUFF(@d, @p0, 6, N'CREATE OR ALTER');
    EXEC sp_executesql @d;
    PRINT N'Đã nâng LoaiNv sang nối NhanSuId.';
END
ELSE IF CHARINDEX(N'AS LoaiNv', @d) > 0
    THROW 51992, N'Có LoaiNv dạng lạ — không vá.', 1;
ELSE
BEGIN
    IF (LEN(@d) - LEN(REPLACE(@d, @neo, N''))) / LEN(@neo) <> 1 THROW 51991, N'Không thấy (hoặc thấy nhiều) đoạn neo trong bc-thang — SP đã đổi, không vá.', 1;
    SET @d = REPLACE(@d, @neo, @them);
    -- CREATE … → CREATE OR ALTER (chỉ lần đầu)
    DECLARE @p INT = PATINDEX(N'%CREATE%PROC%', @d);
    IF SUBSTRING(@d, @p, 40) NOT LIKE N'CREATE%OR%ALTER%' SET @d = STUFF(@d, @p, 6, N'CREATE OR ALTER');
    EXEC sp_executesql @d;
    PRINT N'Đã thêm LoaiNv.';
END
