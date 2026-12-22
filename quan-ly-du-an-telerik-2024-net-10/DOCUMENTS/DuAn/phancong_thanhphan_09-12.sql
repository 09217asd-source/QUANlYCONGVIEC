/* =====================================================================================================
   09/12/2026 — PHÂN CÔNG ĐỦ THÀNH PHẦN LAO ĐỘNG (popup Phân công dự án, chủ dự án «Làm cả hai bước luôn»)
   A. sp_DUAN_PHANCONG lệnh MỚI 'thanhphan' (chỉ đọc) — đếm một lần đủ thành phần của một dự án cho thanh «Đủ thành phần»:
      ChuTri (tên) · NhanSu (phân công, có tài khoản) · QuanLy (quản lý chấm công đúng dự án) · QuanLyMoi (quản lý mọi dự án)
      · UyQuyen (người chấm công hộ còn hiệu lực) · PhoiHop · DoiTac (còn hạn) · LaoDong (nhân lực hôm nay) · LaoDongThieu (thiếu SĐT/CCCD).
   B. sp_DUAN_LAODONG lệnh 'tim' — thêm cờ CoTK (hồ sơ đã có tài khoản) để ô tìm chung tự xếp:
      có tài khoản → «Nhân sự dự án»; không có → «Người lao động hiện trường» (lệnh 'them' sẵn có).
   Vá bằng REPLACE (dấu «09/12 THANHPHAN»), chạy lại không đổi. BE/FE: thêm 'thanhphan' vào danh sách lệnh PhanCongApi (chờ deploy).
   Sao lưu: bảng dbo._bk_SP_THANHPHAN_20261209 (Ten, DinhNghia, NgaySaoLuu) — chỉ ghi lần đầu.
   Phục hồi: lấy DinhNghia trong bảng sao lưu, đổi CREATE → CREATE OR ALTER rồi chạy.
   Đã chạy: DEV 09/12/2026 ✓ (thanhphan đếm đúng 3 dự án thử; tim trả CoTK) · PROD 10/12/2026 ✓ (LAODONG md5 216269E4 khớp DEV; PHANCONG lệch DEV chỉ phần lịch sử của phiên khác)
   ===================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo._bk_SP_THANHPHAN_20261209') IS NULL
BEGIN
    CREATE TABLE dbo._bk_SP_THANHPHAN_20261209 (Ten SYSNAME, DinhNghia NVARCHAR(MAX), NgaySaoLuu DATETIME DEFAULT GETDATE());
    INSERT dbo._bk_SP_THANHPHAN_20261209 (Ten, DinhNghia)
    SELECT n, OBJECT_DEFINITION(OBJECT_ID('dbo.' + n)) FROM (VALUES ('sp_DUAN_PHANCONG'), ('sp_DUAN_LAODONG')) v(n);
END
GO
/* ---------------- A. sp_DUAN_PHANCONG: lệnh thanhphan ---------------- */
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_DUAN_PHANCONG'));
IF @d IS NOT NULL AND CHARINDEX(N'09/12 THANHPHAN', @d) = 0
BEGIN
    DECLARE @cu NVARCHAR(100) = N'IF @iLenh = ''quyen''';
    IF CHARINDEX(@cu, @d) = 0 THROW 51992, N'sp_DUAN_PHANCONG: không thấy lệnh quyen để chèn trước.', 1;
    SET @d = REPLACE(@d, @cu, N'/* 09/12 THANHPHAN: đếm đủ thành phần lao động của một dự án (chỉ đọc) */
    IF @iLenh = ''thanhphan''
    BEGIN
        IF @DuAnId IS NULL THROW 51811, N''Chọn dự án.'', 1;
        SELECT (SELECT
            (SELECT TOP 1 LTRIM(RTRIM(ISNULL(tk.HoLot, N'''') + N'' '' + ISNULL(tk.Ten, N''''))) FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.TAIKHOAN tk ON tk.Id = d.NguoiChuTriId WHERE d.Id = @DuAnId) AS ChuTri,
            (SELECT COUNT(DISTINCT p.NhanSuId) FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @DuAnId AND ISNULL(p.IsDeleted, 0) = 0) AS NhanSu,
            (SELECT COUNT(DISTINCT q.NhanSuId) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = @DuAnId AND q.TrangThai = 1 AND q.UyQuyenTuId IS NULL
                AND (q.HieuLucTu IS NULL OR q.HieuLucTu <= @HomNay) AND (q.HetHan IS NULL OR q.HetHan >= @HomNay)) AS QuanLy,
            (SELECT COUNT(DISTINCT q.NhanSuId) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId IS NULL AND q.TrangThai = 1 AND q.UyQuyenTuId IS NULL) AS QuanLyMoi,
            (SELECT COUNT(DISTINCT q.NhanSuId) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = @DuAnId AND q.TrangThai = 1 AND q.UyQuyenTuId IS NOT NULL
                AND dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1) AS UyQuyen,
            (SELECT COUNT(DISTINCT v.TaiKhoanId) FROM dbo.DUAN_QUANLYDUAN_VAITRO v WHERE v.DuAnId = @DuAnId) AS PhoiHop,
            (SELECT COUNT(*) FROM dbo.DUAN_DOITAC dt WHERE dt.DuAnId = @DuAnId AND dt.TrangThai = 1 AND (dt.HetHan IS NULL OR dt.HetHan >= @HomNay)) AS DoiTac,
            (SELECT COUNT(DISTINCT nl.NhanSuId) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl) AS LaoDong,
            (SELECT COUNT(DISTINCT nl.NhanSuId) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
                WHERE LEN(ISNULL(t.SoDienThoai, N'''')) < 9 OR LEN(ISNULL(t.CCCD, N'''')) < 9) AS LaoDongThieu
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    ' + @cu);
    SET @d = STUFF(@d, PATINDEX(N'%CREATE%PROCEDURE%', @d), 6, N'ALTER');
    EXEC (@d);
END
GO
/* ---------------- B. sp_DUAN_LAODONG tim: cờ CoTK ---------------- */
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_DUAN_LAODONG'));
IF @d IS NOT NULL AND CHARINDEX(N'09/12 THANHPHAN', @d) = 0
BEGIN
    DECLARE @cu NVARCHAR(100) = N'pb.TenGoi AS PhongBan';
    IF CHARINDEX(@cu, @d) = 0 THROW 51993, N'sp_DUAN_LAODONG: không thấy đoạn tim cần vá.', 1;
    SET @d = REPLACE(@d, @cu, @cu + N' /* 09/12 THANHPHAN: hồ sơ đã có tài khoản */, CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.NhanSuId = t.Id AND ISNULL(a.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS BIT) AS CoTK');
    SET @d = STUFF(@d, PATINDEX(N'%CREATE%PROCEDURE%', @d), 6, N'ALTER');
    EXEC (@d);
END
GO
