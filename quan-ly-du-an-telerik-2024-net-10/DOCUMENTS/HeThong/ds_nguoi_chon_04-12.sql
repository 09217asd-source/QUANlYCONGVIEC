/* =====================================================================================
   04/12/2026 — Danh sách người cho ô chọn «đẹp, rộng rãi» (sbNguoiDep, sb-baocao-mau.js): họ tên + tên đăng nhập + PHÒNG BAN + ĐƠN VỊ
   để dễ tìm (người dùng yêu cầu «thêm thông tin đơn vị phòng ban để dễ tìm»). SP MỚI chỉ đọc, chỉ tài khoản đang hoạt động.
   Cùng phạm vi với /TaiKhoan/GetList_Combobox (danh bạ nội bộ, không có dữ liệu nhạy cảm). Chạy giống hệt trên DEV và PROD.
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HT_DsNguoiChon
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SELECT Value = LOWER(CAST(t.Id AS varchar(36))), t.UserName,   -- Value chữ thường như /TaiKhoan/GetList_Combobox (C# Guid.ToString)
           HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName),
           PhongBan = pb.TenGoi, DonVi = dv.TenGoi
    FROM dbo.TAIKHOAN t
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
    LEFT JOIN dbo.DM_DONVI dv ON dv.Id = t.DonViId
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
    ORDER BY pb.TenGoi, t.Ten, t.HoLot, t.UserName;
END
GO
