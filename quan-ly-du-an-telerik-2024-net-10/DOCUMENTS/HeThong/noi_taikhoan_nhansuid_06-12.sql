/* 06/12/2026 tối — Rà soát nối TAIKHOAN ↔ THONGTINNHANSU (DOCUMENTS/RaSoat_NoiTaiKhoan_NhanSu_06-12.md).
   Sửa 7 đối tượng chỉ nối qua UserName / MaNV (PROD: UserName = MaNhanSu khớp 4/85 TK, MaNV 60/85, NhanSuId 65/85):
   ưu tiên TAIKHOAN.NhanSuId = THONGTINNHANSU.Id; TK chưa gắn NhanSuId mới dùng mã (và chỉ khi hồ sơ đó chưa có TK gắn NhanSuId).
   KHÔNG đổi logic khác. sp_LienThongMayChamCong_CheckInOut giữ nguyên (mã trên máy chấm công = MaNV, cố ý).

   VÁ TẠI CHỖ: mỗi khối đọc định nghĩa đang chạy, REPLACE đúng đoạn neo một dòng (kiểm đúng số lần xuất hiện), rồi CREATE OR ALTER —
   không đè thay đổi của phiên khác. Chạy lại được: đã có đoạn mới thì bỏ qua; số lần neo sai thì THROW, không sửa gì.
   Trước khi chạy: 7 định nghĩa DEV = PROD (so chuỗi). Sao lưu trước vá: DOCUMENTS/HeThong/_saoluu_noi_taikhoan_truoc_06-12.sql (7 định nghĩa, DEV = PROD).
   Trạng thái: DEV ĐÃ chạy 06/12/2026 tối (chạy 2 lần — lần 2 bỏ qua). PROD ĐÃ chạy 06/12/2026 tối (lệnh «Ghi PROD»); md5 OBJECT_DEFINITION 7 đối tượng DEV = PROD.
   So trước/sau PROD: header ceo, QLCV dashboard ceo, chấm công từng ngày, thống kê giờ công đổi (nay ra người nối NhanSuId); phiếu in đổi 1/431 NS (CTV05);
   biểu đồ 12 tháng đổi 3/85 TK (khuyendm, nghiadt, quypx — nay có số); Dashboard_CaNhan_GetData tổng lỗi 70/85 trước = sau (4 TK lệch mã nay vào nhánh lỗi INSERT EXEC có sẵn, 4 TK khác hết lỗi).
   So trước/sau DEV (cùng tham số): header ceo đổi (người quản lý 1 → 6; PROD dự kiến 4 → 58); 6 đối tượng còn lại KHÔNG đổi kết quả
   (DEV không có TK lệch MaNV; PROD có 6). sp_HR_Dashboard_CaNhan_GetData lỗi «INSERT EXEC lồng nhau» với 21/52 TK — CÓ TỪ TRƯỚC, không do vá. */
SET NOCOUNT ON;
GO
-- ===== sp_HEADER_CaNhan =====
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_HEADER_CaNhan'));
IF @d IS NULL THROW 51993, N'Không có dbo.sp_HEADER_CaNhan.', 1;
IF CHARINDEX(N'WHERE (NS.Id=TK.NhanSuId OR (TK.NhanSuId IS NULL AND NS.MaNhanSu IN (TK.MaNV, TK.UserName)))', @d) > 0 PRINT N'sp_HEADER_CaNhan: đã vá — bỏ qua.';
ELSE
BEGIN
    IF (DATALENGTH(@d) - DATALENGTH(REPLACE(@d, N'WHERE NS.MaNhanSu=TK.UserName', N''))) / DATALENGTH(N'WHERE NS.MaNhanSu=TK.UserName') <> 1 THROW 51994, N'sp_HEADER_CaNhan: đoạn neo 1 không đúng 1 lần — SP đã đổi, không vá.', 1;
    SET @d = REPLACE(@d, N'WHERE NS.MaNhanSu=TK.UserName', N'WHERE (NS.Id=TK.NhanSuId OR (TK.NhanSuId IS NULL AND NS.MaNhanSu IN (TK.MaNV, TK.UserName)))');
    DECLARE @k INT = CHARINDEX(N'PROCEDURE dbo.sp_HEADER_CaNhan', @d);   -- dòng khai báo (chữ «Create» trong chú thích đầu tệp không tính)
    IF @k = 0 THROW 51995, N'Không thấy dòng khai báo.', 1;
    DECLARE @tr NVARCHAR(MAX) = LEFT(@d, @k - 1);
    DECLARE @p INT = DATALENGTH(@tr) / 2 - CHARINDEX(N'ETAERC', REVERSE(UPPER(@tr))) - 5 + 1;   -- chữ CREATE ngay trước dòng khai báo
    IF UPPER(SUBSTRING(@d, @p, 6)) <> N'CREATE' THROW 51996, N'Không định vị được CREATE.', 1;
    IF SUBSTRING(@d, @p, @k - @p) NOT LIKE N'CREATE%OR%ALTER%' SET @d = STUFF(@d, @p, 6, N'CREATE OR ALTER');
    EXEC sp_executesql @d;
    PRINT N'sp_HEADER_CaNhan: đã vá.';
END
GO
-- ===== fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong =====
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong'));
IF @d IS NULL THROW 51993, N'Không có dbo.fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong.', 1;
IF CHARINDEX(N'ON TK.NhanSuId = NS.Id OR (TK.NhanSuId IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN T2 WHERE T2.NhanSuId = NS.Id AND ISNULL(T2.IsDeleted, 0) = 0) AND ISNULL(NS.MaNhanSu, N'''') <> N''''', @d) > 0 PRINT N'fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong: đã vá — bỏ qua.';
ELSE
BEGIN
    IF (DATALENGTH(@d) - DATALENGTH(REPLACE(@d, N'ON ISNULL(NS.MaNhanSu, N'''') <> N''''', N''))) / DATALENGTH(N'ON ISNULL(NS.MaNhanSu, N'''') <> N''''') <> 1 THROW 51994, N'fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong: đoạn neo 1 không đúng 1 lần — SP đã đổi, không vá.', 1;
    IF (DATALENGTH(@d) - DATALENGTH(REPLACE(@d, N'AND LTRIM(RTRIM(TK.MaNV)) = LTRIM(RTRIM(NS.MaNhanSu))', N''))) / DATALENGTH(N'AND LTRIM(RTRIM(TK.MaNV)) = LTRIM(RTRIM(NS.MaNhanSu))') <> 1 THROW 51994, N'fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong: đoạn neo 2 không đúng 1 lần — SP đã đổi, không vá.', 1;
    SET @d = REPLACE(@d, N'ON ISNULL(NS.MaNhanSu, N'''') <> N''''', N'ON TK.NhanSuId = NS.Id OR (TK.NhanSuId IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN T2 WHERE T2.NhanSuId = NS.Id AND ISNULL(T2.IsDeleted, 0) = 0) AND ISNULL(NS.MaNhanSu, N'''') <> N''''');
    SET @d = REPLACE(@d, N'AND LTRIM(RTRIM(TK.MaNV)) = LTRIM(RTRIM(NS.MaNhanSu))', N'AND LTRIM(RTRIM(TK.MaNV)) = LTRIM(RTRIM(NS.MaNhanSu)))');
    DECLARE @k INT = CHARINDEX(N'FUNCTION [dbo].[fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong]', @d);   -- dòng khai báo (chữ «Create» trong chú thích đầu tệp không tính)
    IF @k = 0 THROW 51995, N'Không thấy dòng khai báo.', 1;
    DECLARE @tr NVARCHAR(MAX) = LEFT(@d, @k - 1);
    DECLARE @p INT = DATALENGTH(@tr) / 2 - CHARINDEX(N'ETAERC', REVERSE(UPPER(@tr))) - 5 + 1;   -- chữ CREATE ngay trước dòng khai báo
    IF UPPER(SUBSTRING(@d, @p, 6)) <> N'CREATE' THROW 51996, N'Không định vị được CREATE.', 1;
    IF SUBSTRING(@d, @p, @k - @p) NOT LIKE N'CREATE%OR%ALTER%' SET @d = STUFF(@d, @p, 6, N'CREATE OR ALTER');
    EXEC sp_executesql @d;
    PRINT N'fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong: đã vá.';
END
GO
-- ===== sp_DUAN_QUANLYCONGVIEC_GetDashboard =====
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_DUAN_QUANLYCONGVIEC_GetDashboard'));
IF @d IS NULL THROW 51993, N'Không có dbo.sp_DUAN_QUANLYCONGVIEC_GetDashboard.', 1;
IF CHARINDEX(N'WHERE (HR.Id = TK.NhanSuId OR (TK.NhanSuId IS NULL AND HR.MaNhanSu = TK.MaNV))', @d) > 0 PRINT N'sp_DUAN_QUANLYCONGVIEC_GetDashboard: đã vá — bỏ qua.';
ELSE
BEGIN
    IF (DATALENGTH(@d) - DATALENGTH(REPLACE(@d, N'WHERE HR.MaNhanSu = TK.MaNV', N''))) / DATALENGTH(N'WHERE HR.MaNhanSu = TK.MaNV') <> 3 THROW 51994, N'sp_DUAN_QUANLYCONGVIEC_GetDashboard: đoạn neo 1 không đúng 3 lần — SP đã đổi, không vá.', 1;
    IF (DATALENGTH(@d) - DATALENGTH(REPLACE(@d, N'WHERE A.MaNV = NS.MaNhanSu', N''))) / DATALENGTH(N'WHERE A.MaNV = NS.MaNhanSu') <> 1 THROW 51994, N'sp_DUAN_QUANLYCONGVIEC_GetDashboard: đoạn neo 2 không đúng 1 lần — SP đã đổi, không vá.', 1;
    SET @d = REPLACE(@d, N'WHERE HR.MaNhanSu = TK.MaNV', N'WHERE (HR.Id = TK.NhanSuId OR (TK.NhanSuId IS NULL AND HR.MaNhanSu = TK.MaNV))');
    SET @d = REPLACE(@d, N'WHERE A.MaNV = NS.MaNhanSu', N'WHERE (A.NhanSuId = NS.Id OR (A.NhanSuId IS NULL AND A.MaNV = NS.MaNhanSu AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN A2 WHERE A2.NhanSuId = NS.Id AND ISNULL(A2.IsDeleted, 0) = 0)))');
    DECLARE @k INT = CHARINDEX(N'PROCEDURE [dbo].[sp_DUAN_QUANLYCONGVIEC_GetDashboard]', @d);   -- dòng khai báo (chữ «Create» trong chú thích đầu tệp không tính)
    IF @k = 0 THROW 51995, N'Không thấy dòng khai báo.', 1;
    DECLARE @tr NVARCHAR(MAX) = LEFT(@d, @k - 1);
    DECLARE @p INT = DATALENGTH(@tr) / 2 - CHARINDEX(N'ETAERC', REVERSE(UPPER(@tr))) - 5 + 1;   -- chữ CREATE ngay trước dòng khai báo
    IF UPPER(SUBSTRING(@d, @p, 6)) <> N'CREATE' THROW 51996, N'Không định vị được CREATE.', 1;
    IF SUBSTRING(@d, @p, @k - @p) NOT LIKE N'CREATE%OR%ALTER%' SET @d = STUFF(@d, @p, 6, N'CREATE OR ALTER');
    EXEC sp_executesql @d;
    PRINT N'sp_DUAN_QUANLYCONGVIEC_GetDashboard: đã vá.';
END
GO
-- ===== sp_CHAMCONG_GetDuLieuTungNgay =====
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_CHAMCONG_GetDuLieuTungNgay'));
IF @d IS NULL THROW 51993, N'Không có dbo.sp_CHAMCONG_GetDuLieuTungNgay.', 1;
IF CHARINDEX(N'ON (NS.Id = TK.NhanSuId OR (TK.NhanSuId IS NULL AND LTRIM(RTRIM(NS.MaNhanSu)) = LTRIM(RTRIM(TK.MaNV))))', @d) > 0 PRINT N'sp_CHAMCONG_GetDuLieuTungNgay: đã vá — bỏ qua.';
ELSE
BEGIN
    IF (DATALENGTH(@d) - DATALENGTH(REPLACE(@d, N'ON LTRIM(RTRIM(NS.MaNhanSu)) = LTRIM(RTRIM(TK.MaNV))', N''))) / DATALENGTH(N'ON LTRIM(RTRIM(NS.MaNhanSu)) = LTRIM(RTRIM(TK.MaNV))') <> 1 THROW 51994, N'sp_CHAMCONG_GetDuLieuTungNgay: đoạn neo 1 không đúng 1 lần — SP đã đổi, không vá.', 1;
    SET @d = REPLACE(@d, N'ON LTRIM(RTRIM(NS.MaNhanSu)) = LTRIM(RTRIM(TK.MaNV))', N'ON (NS.Id = TK.NhanSuId OR (TK.NhanSuId IS NULL AND LTRIM(RTRIM(NS.MaNhanSu)) = LTRIM(RTRIM(TK.MaNV))))');
    DECLARE @k INT = CHARINDEX(N'PROCEDURE sp_CHAMCONG_GetDuLieuTungNgay', @d);   -- dòng khai báo (chữ «Create» trong chú thích đầu tệp không tính)
    IF @k = 0 THROW 51995, N'Không thấy dòng khai báo.', 1;
    DECLARE @tr NVARCHAR(MAX) = LEFT(@d, @k - 1);
    DECLARE @p INT = DATALENGTH(@tr) / 2 - CHARINDEX(N'ETAERC', REVERSE(UPPER(@tr))) - 5 + 1;   -- chữ CREATE ngay trước dòng khai báo
    IF UPPER(SUBSTRING(@d, @p, 6)) <> N'CREATE' THROW 51996, N'Không định vị được CREATE.', 1;
    IF SUBSTRING(@d, @p, @k - @p) NOT LIKE N'CREATE%OR%ALTER%' SET @d = STUFF(@d, @p, 6, N'CREATE OR ALTER');
    EXEC sp_executesql @d;
    PRINT N'sp_CHAMCONG_GetDuLieuTungNgay: đã vá.';
END
GO
-- ===== sp_ThongKe_SoGioCongNhanVien_MoRong =====
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_ThongKe_SoGioCongNhanVien_MoRong'));
IF @d IS NULL THROW 51993, N'Không có dbo.sp_ThongKe_SoGioCongNhanVien_MoRong.', 1;
IF CHARINDEX(N'TK.NhanSuId = NS.Id', @d) > 0 PRINT N'sp_ThongKe_SoGioCongNhanVien_MoRong: đã vá — bỏ qua.';
ELSE
BEGIN
    IF (DATALENGTH(@d) - DATALENGTH(REPLACE(@d, N'TK.Id = NS.Id', N''))) / DATALENGTH(N'TK.Id = NS.Id') <> 1 THROW 51994, N'sp_ThongKe_SoGioCongNhanVien_MoRong: đoạn neo 1 không đúng 1 lần — SP đã đổi, không vá.', 1;
    IF (DATALENGTH(@d) - DATALENGTH(REPLACE(@d, N'OR LTRIM(RTRIM(ISNULL(TK.MaNV, ''''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, '''')))', N''))) / DATALENGTH(N'OR LTRIM(RTRIM(ISNULL(TK.MaNV, ''''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, '''')))') <> 1 THROW 51994, N'sp_ThongKe_SoGioCongNhanVien_MoRong: đoạn neo 2 không đúng 1 lần — SP đã đổi, không vá.', 1;
    SET @d = REPLACE(@d, N'TK.Id = NS.Id', N'TK.NhanSuId = NS.Id');
    SET @d = REPLACE(@d, N'OR LTRIM(RTRIM(ISNULL(TK.MaNV, ''''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, '''')))', N'OR (TK.NhanSuId IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN T2 WHERE T2.NhanSuId = NS.Id AND ISNULL(T2.IsDeleted, 0) = 0) AND LTRIM(RTRIM(ISNULL(TK.MaNV, ''''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, ''''))))');
    DECLARE @k INT = CHARINDEX(N'PROC dbo.sp_ThongKe_SoGioCongNhanVien_MoRong', @d);   -- dòng khai báo (chữ «Create» trong chú thích đầu tệp không tính)
    IF @k = 0 THROW 51995, N'Không thấy dòng khai báo.', 1;
    DECLARE @tr NVARCHAR(MAX) = LEFT(@d, @k - 1);
    DECLARE @p INT = DATALENGTH(@tr) / 2 - CHARINDEX(N'ETAERC', REVERSE(UPPER(@tr))) - 5 + 1;   -- chữ CREATE ngay trước dòng khai báo
    IF UPPER(SUBSTRING(@d, @p, 6)) <> N'CREATE' THROW 51996, N'Không định vị được CREATE.', 1;
    IF SUBSTRING(@d, @p, @k - @p) NOT LIKE N'CREATE%OR%ALTER%' SET @d = STUFF(@d, @p, 6, N'CREATE OR ALTER');
    EXEC sp_executesql @d;
    PRINT N'sp_ThongKe_SoGioCongNhanVien_MoRong: đã vá.';
END
GO
-- ===== sp_HR_Dashboard_CaNhan_GetData =====
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_HR_Dashboard_CaNhan_GetData'));
IF @d IS NULL THROW 51993, N'Không có dbo.sp_HR_Dashboard_CaNhan_GetData.', 1;
IF CHARINDEX(N'ON TK.NhanSuId = NS.Id', @d) > 0 PRINT N'sp_HR_Dashboard_CaNhan_GetData: đã vá — bỏ qua.';
ELSE
BEGIN
    IF (DATALENGTH(@d) - DATALENGTH(REPLACE(@d, N'ON TK.Id = NS.Id', N''))) / DATALENGTH(N'ON TK.Id = NS.Id') <> 1 THROW 51994, N'sp_HR_Dashboard_CaNhan_GetData: đoạn neo 1 không đúng 1 lần — SP đã đổi, không vá.', 1;
    IF (DATALENGTH(@d) - DATALENGTH(REPLACE(@d, N'OR LTRIM(RTRIM(ISNULL(TK.MaNV, N''''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, N'''')))', N''))) / DATALENGTH(N'OR LTRIM(RTRIM(ISNULL(TK.MaNV, N''''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, N'''')))') <> 1 THROW 51994, N'sp_HR_Dashboard_CaNhan_GetData: đoạn neo 2 không đúng 1 lần — SP đã đổi, không vá.', 1;
    IF (DATALENGTH(@d) - DATALENGTH(REPLACE(@d, N'OR LTRIM(RTRIM(ISNULL(TK.Email, N''''))) = LTRIM(RTRIM(ISNULL(NS.Email, N'''')))', N''))) / DATALENGTH(N'OR LTRIM(RTRIM(ISNULL(TK.Email, N''''))) = LTRIM(RTRIM(ISNULL(NS.Email, N'''')))') <> 1 THROW 51994, N'sp_HR_Dashboard_CaNhan_GetData: đoạn neo 3 không đúng 1 lần — SP đã đổi, không vá.', 1;
    SET @d = REPLACE(@d, N'ON TK.Id = NS.Id', N'ON TK.NhanSuId = NS.Id');
    SET @d = REPLACE(@d, N'OR LTRIM(RTRIM(ISNULL(TK.MaNV, N''''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, N'''')))', N'OR (TK.NhanSuId IS NULL AND LTRIM(RTRIM(ISNULL(TK.MaNV, N''''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, N''''))))');
    SET @d = REPLACE(@d, N'OR LTRIM(RTRIM(ISNULL(TK.Email, N''''))) = LTRIM(RTRIM(ISNULL(NS.Email, N'''')))', N'OR (TK.NhanSuId IS NULL AND LTRIM(RTRIM(ISNULL(TK.Email, N''''))) = LTRIM(RTRIM(ISNULL(NS.Email, N''''))))');
    DECLARE @k INT = CHARINDEX(N'PROCEDURE dbo.sp_HR_Dashboard_CaNhan_GetData', @d);   -- dòng khai báo (chữ «Create» trong chú thích đầu tệp không tính)
    IF @k = 0 THROW 51995, N'Không thấy dòng khai báo.', 1;
    DECLARE @tr NVARCHAR(MAX) = LEFT(@d, @k - 1);
    DECLARE @p INT = DATALENGTH(@tr) / 2 - CHARINDEX(N'ETAERC', REVERSE(UPPER(@tr))) - 5 + 1;   -- chữ CREATE ngay trước dòng khai báo
    IF UPPER(SUBSTRING(@d, @p, 6)) <> N'CREATE' THROW 51996, N'Không định vị được CREATE.', 1;
    IF SUBSTRING(@d, @p, @k - @p) NOT LIKE N'CREATE%OR%ALTER%' SET @d = STUFF(@d, @p, 6, N'CREATE OR ALTER');
    EXEC sp_executesql @d;
    PRINT N'sp_HR_Dashboard_CaNhan_GetData: đã vá.';
END
GO
-- ===== sp_HR_Dashboard_CaNhan_Chart12Thang =====
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_HR_Dashboard_CaNhan_Chart12Thang'));
IF @d IS NULL THROW 51993, N'Không có dbo.sp_HR_Dashboard_CaNhan_Chart12Thang.', 1;
IF CHARINDEX(N'ON TK.NhanSuId = NS.Id', @d) > 0 PRINT N'sp_HR_Dashboard_CaNhan_Chart12Thang: đã vá — bỏ qua.';
ELSE
BEGIN
    IF (DATALENGTH(@d) - DATALENGTH(REPLACE(@d, N'ON TK.Id = NS.Id', N''))) / DATALENGTH(N'ON TK.Id = NS.Id') <> 1 THROW 51994, N'sp_HR_Dashboard_CaNhan_Chart12Thang: đoạn neo 1 không đúng 1 lần — SP đã đổi, không vá.', 1;
    IF (DATALENGTH(@d) - DATALENGTH(REPLACE(@d, N'OR LTRIM(RTRIM(ISNULL(TK.MaNV, N''''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, N'''')))', N''))) / DATALENGTH(N'OR LTRIM(RTRIM(ISNULL(TK.MaNV, N''''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, N'''')))') <> 1 THROW 51994, N'sp_HR_Dashboard_CaNhan_Chart12Thang: đoạn neo 2 không đúng 1 lần — SP đã đổi, không vá.', 1;
    SET @d = REPLACE(@d, N'ON TK.Id = NS.Id', N'ON TK.NhanSuId = NS.Id');
    SET @d = REPLACE(@d, N'OR LTRIM(RTRIM(ISNULL(TK.MaNV, N''''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, N'''')))', N'OR (TK.NhanSuId IS NULL AND LTRIM(RTRIM(ISNULL(TK.MaNV, N''''))) = LTRIM(RTRIM(ISNULL(NS.MaNhanSu, N''''))))');
    DECLARE @k INT = CHARINDEX(N'PROCEDURE dbo.sp_HR_Dashboard_CaNhan_Chart12Thang', @d);   -- dòng khai báo (chữ «Create» trong chú thích đầu tệp không tính)
    IF @k = 0 THROW 51995, N'Không thấy dòng khai báo.', 1;
    DECLARE @tr NVARCHAR(MAX) = LEFT(@d, @k - 1);
    DECLARE @p INT = DATALENGTH(@tr) / 2 - CHARINDEX(N'ETAERC', REVERSE(UPPER(@tr))) - 5 + 1;   -- chữ CREATE ngay trước dòng khai báo
    IF UPPER(SUBSTRING(@d, @p, 6)) <> N'CREATE' THROW 51996, N'Không định vị được CREATE.', 1;
    IF SUBSTRING(@d, @p, @k - @p) NOT LIKE N'CREATE%OR%ALTER%' SET @d = STUFF(@d, @p, 6, N'CREATE OR ALTER');
    EXEC sp_executesql @d;
    PRINT N'sp_HR_Dashboard_CaNhan_Chart12Thang: đã vá.';
END
GO
