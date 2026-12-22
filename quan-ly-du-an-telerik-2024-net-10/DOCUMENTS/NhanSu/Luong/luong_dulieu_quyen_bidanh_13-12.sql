/* =====================================================================================================================
   13/12/2026 — Hướng B «PayrollController → phân hệ Lương» · ĐỢT 2: chức năng quyền mới «Lương · Dữ liệu lương»
   Chủ dự án: «Phân hệ lương tôi dùng controller khác» → «Chọn B» → «Làm 2 đợt».
   - Thêm SYS_MENU luong_dulieucontroller (ẩn menu, chỉ để phân quyền) trong «Quản lý Nhân sự › 03. Chấm công – Thu nhập».
   - Chép NGUYÊN quyền của «payrollcontroller» (Lương hàng tháng): PHANQUYEN theo vai trò, HT_VAITRO_MACDINH, HT_QUYEN_RIENG (bớt / cấp thêm),
     HT_UYQUYEN_PHAMVI → không ai thêm / mất quyền.
   - Chuyển tiếp: hai mã là BÍ DANH của nhau — fn_HT_QuyenHieuLuc_Ma trả HỢP quyền hai mã (16 thủ tục / hàm đang hỏi 'payrollcontroller' tự nhận mã mới);
     C# hợp ở TAIKHOANService.GetPhanQuyen (MODELS.COMMON.QuyenBiDanh). Gỡ mã cũ: script riêng sau khi deploy ổn định.
   - Không đổi thủ tục lương, không đổi số liệu.
   Trạng thái: DEV ✓ · PROD ✓ 13/12 (chủ dự án «Chạy PROD»; PROD 115 TK quyền trước = sau, 0 lệch hai mã; md5 9D176BDE / E5701E7A khớp).   Phục hồi: khối cuối tệp.
   ===================================================================================================================== */
SET XACT_ABORT ON;
GO
IF OBJECT_ID('dbo._bk_fn_HT_QuyenHieuLuc_Ma_20261213') IS NULL
    SELECT CAST(OBJECT_DEFINITION(OBJECT_ID('dbo.fn_HT_QuyenHieuLuc_Ma')) AS nvarchar(max)) AS DinhNghia, GETDATE() AS Luc INTO dbo._bk_fn_HT_QuyenHieuLuc_Ma_20261213;
GO
BEGIN TRAN;
DECLARE @Nhom uniqueidentifier = (SELECT TOP 1 g.Id FROM PHANQUYEN_NHOMQUYEN g JOIN PHANQUYEN_NHOMQUYEN p ON p.Id = g.ParentId
                                  WHERE g.TenGoi = N'03. Chấm công – Thu nhập' AND p.TenGoi LIKE N'Quản lý Nhân sự%');
IF @Nhom IS NULL THROW 51990, N'Không thấy nhóm «Quản lý Nhân sự › 03. Chấm công – Thu nhập».', 1;

IF NOT EXISTS (SELECT 1 FROM SYS_MENU WHERE ControllerName = 'luong_dulieucontroller')
    INSERT SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT 'luong_dulieucontroller', 'luong', 'dulieu', N'Lương · Dữ liệu lương (xem / tính / duyệt số lương)', @Nhom, 90,
           CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, 1, 0
    FROM SYS_MENU WHERE ControllerName = 'payrollcontroller';

-- vai trò
INSERT PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), q.VaiTroId, 'luong_dulieucontroller', q.IsXem, q.IsThem, q.IsCapNhat, q.IsXoa, q.IsDuyet, q.IsThongKe
FROM PHANQUYEN q WHERE q.ControllerName = 'payrollcontroller'
  AND NOT EXISTS (SELECT 1 FROM PHANQUYEN x WHERE x.VaiTroId = q.VaiTroId AND x.ControllerName = 'luong_dulieucontroller');
-- quyền mặc định vai trò (nếu bảng có)
IF OBJECT_ID('dbo.HT_VAITRO_MACDINH') IS NOT NULL
    INSERT HT_VAITRO_MACDINH (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, NguoiLuu, NgayLuu)
    SELECT m.VaiTroId, 'luong_dulieucontroller', m.IsXem, m.IsThem, m.IsCapNhat, m.IsXoa, m.IsDuyet, m.IsThongKe, 'claude:luong-dulieu', GETDATE()
    FROM HT_VAITRO_MACDINH m WHERE m.ControllerName = 'payrollcontroller'
      AND NOT EXISTS (SELECT 1 FROM HT_VAITRO_MACDINH x WHERE x.VaiTroId = m.VaiTroId AND x.ControllerName = 'luong_dulieucontroller');
-- quyền riêng từng người
INSERT HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem, HetHan)
SELECT r.TaiKhoanId, 'luong_dulieucontroller', r.MaBo, ISNULL(r.LyDo, N'') + N' [chép từ Lương hàng tháng 13/12]', 'claude:luong-dulieu', GETDATE(), r.MaThem, r.HetHan
FROM HT_QUYEN_RIENG r WHERE r.ControllerName = 'payrollcontroller'
  AND NOT EXISTS (SELECT 1 FROM HT_QUYEN_RIENG x WHERE x.TaiKhoanId = r.TaiKhoanId AND x.ControllerName = 'luong_dulieucontroller');
-- uỷ quyền
INSERT HT_UYQUYEN_PHAMVI (UyQuyenId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT u.UyQuyenId, 'luong_dulieucontroller', u.IsXem, u.IsThem, u.IsCapNhat, u.IsXoa, u.IsDuyet, u.IsThongKe
FROM HT_UYQUYEN_PHAMVI u WHERE u.ControllerName = 'payrollcontroller'
  AND NOT EXISTS (SELECT 1 FROM HT_UYQUYEN_PHAMVI x WHERE x.UyQuyenId = u.UyQuyenId AND x.ControllerName = 'luong_dulieucontroller');
COMMIT;
GO
-- hàm quyền hiệu lực một mã (thân cũ của fn_HT_QuyenHieuLuc_Ma, giữ nguyên)
CREATE OR ALTER FUNCTION dbo.fn_HT_QuyenHieuLuc_Ma_Mot (@UserName varchar(256), @Controller varchar(256))
RETURNS int
AS
BEGIN
    DECLARE @Id uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @UserName AND ISNULL(IsDeleted, 0) = 0);
    IF @Id IS NULL RETURN 0;
    RETURN ISNULL((SELECT ((ISNULL(V.MaChinh, 0) | ISNULL(V.MaNhom, 0) | ISNULL(R.MaThem, 0)) & ~ISNULL(CASE WHEN R.MaBo & 1 = 1 THEN 63 ELSE R.MaBo END, 0)) & 63
                   FROM (SELECT ControllerName = @Controller) S
                   LEFT JOIN dbo.fn_HT_QuyenRieng_MaVaiTro(@Id) V ON V.ControllerName = S.ControllerName
                   LEFT JOIN dbo.HT_QUYEN_RIENG R ON R.TaiKhoanId = @Id AND R.ControllerName = S.ControllerName), 0);
END
GO
CREATE OR ALTER FUNCTION dbo.fn_HT_QuyenHieuLuc_Ma (@UserName varchar(256), @Controller varchar(256))
RETURNS int
AS
BEGIN
    -- 07/12/2026: mã quyền hiệu lực (1 Xem · 2 Thêm · 4 Sửa · 8 Xoá · 16 Duyệt · 32 Thống kê) của một tài khoản trên một chức năng:
    -- vai trò chính ∪ nhóm quyền ∪ cấp thêm riêng, trừ hạn chế riêng (bỏ Xem = bỏ hết) — như sp_HT_UYQUYEN_QuyenHieuLuc, không tính uỷ quyền. Chỉ đọc.
    -- 13/12/2026: bí danh chuyển tiếp «payrollcontroller» ≡ «luong_dulieucontroller» (Lương · Dữ liệu lương) → hợp quyền hai mã.
    IF @Controller IN ('payrollcontroller', 'luong_dulieucontroller')
        RETURN dbo.fn_HT_QuyenHieuLuc_Ma_Mot(@UserName, 'payrollcontroller') | dbo.fn_HT_QuyenHieuLuc_Ma_Mot(@UserName, 'luong_dulieucontroller');
    RETURN dbo.fn_HT_QuyenHieuLuc_Ma_Mot(@UserName, @Controller);
END
GO
/* ===== PHỤC HỒI (chạy tay khi cần) =====
DECLARE @d nvarchar(max) = (SELECT DinhNghia FROM dbo._bk_fn_HT_QuyenHieuLuc_Ma_20261213);
SET @d = STUFF(@d, PATINDEX('%CREATE%FUNCTION%', @d), LEN('CREATE'), 'CREATE OR ALTER'); EXEC (@d);   -- (kiểm chữ CREATE đầu tiên là của hàm)
DROP FUNCTION IF EXISTS dbo.fn_HT_QuyenHieuLuc_Ma_Mot;
DELETE PHANQUYEN WHERE ControllerName = 'luong_dulieucontroller';
DELETE HT_VAITRO_MACDINH WHERE ControllerName = 'luong_dulieucontroller';
DELETE HT_QUYEN_RIENG WHERE ControllerName = 'luong_dulieucontroller';
DELETE HT_UYQUYEN_PHAMVI WHERE ControllerName = 'luong_dulieucontroller';
DELETE SYS_MENU WHERE ControllerName = 'luong_dulieucontroller';
*/
