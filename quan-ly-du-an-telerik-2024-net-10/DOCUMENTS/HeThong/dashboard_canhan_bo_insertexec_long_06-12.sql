/* 06/12/2026 — Sửa lỗi «An INSERT EXEC statement cannot be nested» ở dbo.sp_HR_Dashboard_CaNhan_GetData (tab cá nhân).
   Nguyên nhân: Dashboard INSERT INTO #GioCong EXEC sp_ThongKe_SoGioCongNhanVien_MoRong, mà _MoRong bên trong lại
   INSERT INTO #ThongKe EXEC sp_ThongKe_SoGioCongNhanVien → lồng 2 lớp → lỗi với MỌI tài khoản nối được hồ sơ
   (PROD 70/85 TK; 15 TK còn lại dừng sớm ở «Không tìm thấy thông tin nhân sự»).
   Sửa: Dashboard gọi thẳng sp_ThongKe_SoGioCongNhanVien (cùng 12 cột, cùng khoá TK.UserName, cùng lọc TK.PhongBanId —
   _MoRong chỉ ghép thêm người không có giờ = 0, Dashboard lọc đúng @UserName và ISNULL(…,0) nên số một người không đổi).
   VÁ TẠI CHỖ: đọc định nghĩa đang chạy, thay đúng 1 chỗ, CREATE OR ALTER — không đè thay đổi phiên khác. Chạy lại: bỏ qua.
   Phục hồi: đổi ngược «EXEC dbo.sp_ThongKe_SoGioCongNhanVien\r?\n        @iTuNgay = @NgayDauThang» về «…_MoRong» (hoặc chạy bản
   trong DOCUMENTS/HeThong/_saoluu_noi_taikhoan_truoc_06-12.sql rồi chạy lại noi_taikhoan_nhansuid_06-12.sql).
   Trạng thái: DEV ĐÃ chạy 06/12/2026 tối (2 lần, lần 2 bỏ qua); md5 trước 84134B5625B620C625F47F94C6CA71E2 (= PROD hiện tại), sau 290DD910BF48CCB449218FD5229B01B5.
   PROD ĐÃ chạy 06/12/2026 tối (lệnh «Ghi PROD»): md5 sau DEV = PROD = 290DD910…; sao lưu _saoluu_sp_HR_Dashboard_CaNhan_GetData_PROD_truoc_insertexec_06-12.sql.
   Thử PROD 85 TK × T10+T11: lỗi 140 → 0; 30 lượt vốn chạy được («không tìm thấy NS») không đổi; 33 lượt nay có giờ công.
   Thử DEV 52 TK × T10+T11/2026: lỗi 42 → 0; 62 lượt vốn chạy được kết quả không đổi; 42 lượt hết lỗi ra 1 dòng (5 có giờ công).
   Lưu ý dữ liệu DEV: tuantm + nhidh (NhanSuId trống) cùng Email → cùng nối vào hồ sơ Huỳnh Nhật Vũ qua vế Email — dữ liệu thử, chưa sửa. */
SET NOCOUNT ON;
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_HR_Dashboard_CaNhan_GetData'));
DECLARE @cu NVARCHAR(200) = N'INSERT INTO #GioCong
    EXEC dbo.sp_ThongKe_SoGioCongNhanVien_MoRong';
DECLARE @moi NVARCHAR(300) = N'INSERT INTO #GioCong   -- 06/12: gọi thẳng SP gốc (tránh INSERT EXEC lồng qua _MoRong)
    EXEC dbo.sp_ThongKe_SoGioCongNhanVien';
IF @d IS NULL THROW 51990, N'Không có dbo.sp_HR_Dashboard_CaNhan_GetData.', 1;
SET @d = REPLACE(@d, NCHAR(13) + NCHAR(10), NCHAR(10));   -- so khớp không phụ thuộc CRLF
IF CHARINDEX(N'tránh INSERT EXEC lồng qua _MoRong', @d) > 0
    PRINT N'Đã vá — bỏ qua.';
ELSE
BEGIN
    IF (DATALENGTH(@d) - DATALENGTH(REPLACE(@d, @cu, N''))) / DATALENGTH(@cu) <> 1
        THROW 51991, N'Không thấy (hoặc thấy nhiều) đoạn INSERT…EXEC _MoRong — SP đã đổi, không vá.', 1;
    SET @d = REPLACE(@d, @cu, @moi);
    DECLARE @k INT = CHARINDEX(N'PROCEDURE dbo.sp_HR_Dashboard_CaNhan_GetData', @d);
    DECLARE @p INT = @k - CHARINDEX(REVERSE(N'CREATE'), REVERSE(LEFT(@d, @k - 1))) - 5;
    IF @k = 0 OR @p < 1 OR SUBSTRING(@d, @p, 6) <> N'CREATE' THROW 51993, N'Không xác định được CREATE.', 1;
    IF SUBSTRING(@d, @p, 40) NOT LIKE N'CREATE%OR%ALTER%' SET @d = STUFF(@d, @p, 6, N'CREATE OR ALTER');
    EXEC sp_executesql @d;
    PRINT N'Đã vá sp_HR_Dashboard_CaNhan_GetData.';
END
