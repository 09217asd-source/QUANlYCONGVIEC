/* 13/12/2026 — «Điểm danh hôm nay»: mọi tài khoản đều thấy (chủ dự án «Phân quyền chức năng điểm danh hôm nay cho tất cả tài khoản đều thấy»).
   Theo nguyên tắc «mọi quyền do admin phân công»: cấp Xem chức năng SYS_MENU home_menudiemdanhhomnaycontroller cho VAI TRÒ NỀN mặc định
   (fn_HT_NhomQuyen_MacDinh — «Cá nhân (tối giản)», cộng dồn cho mọi tài khoản). Admin tắt lại ở /VaiTro (Ma trận) bất cứ lúc nào.
   «Uỷ quyền xem» vẫn chỉ ceo / admin (không đổi). Idempotent.
   ĐÃ CHẠY: DEV ✓ 13/12 (3 → 50/50 TK) · PROD ✓ 13/12 (chủ dự án «Chạy PROD»; 3 → 72/72 TK) */
SET NOCOUNT ON;
DECLARE @ten NVARCHAR(200) = (SELECT TOP 1 CAST(GiaTri AS NVARCHAR(200)) FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHOMQUYEN_MACDINH');
IF @ten IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.VAITRO WHERE TenGoi = @ten AND ISNULL(IsDeleted, 0) = 0) SET @ten = N'Cá nhân (tối giản)';
DECLARE @vt UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = @ten AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);
IF @vt IS NULL THROW 51990, N'Không tìm thấy vai trò nền mặc định.', 1;
IF OBJECT_ID('dbo._bk_PHANQUYEN_ddhn_20261213') IS NULL
    SELECT * INTO dbo._bk_PHANQUYEN_ddhn_20261213 FROM dbo.PHANQUYEN WHERE ControllerName = 'home_menudiemdanhhomnaycontroller';
IF EXISTS (SELECT 1 FROM dbo.PHANQUYEN WHERE VaiTroId = @vt AND ControllerName = 'home_menudiemdanhhomnaycontroller')
    UPDATE dbo.PHANQUYEN SET IsXem = 1 WHERE VaiTroId = @vt AND ControllerName = 'home_menudiemdanhhomnaycontroller';
ELSE
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    VALUES (NEWID(), @vt, 'home_menudiemdanhhomnaycontroller', 1, 0, 0, 0, 0, 0);
SELECT @ten AS VaiTroNen,
       SUM(CASE WHEN dbo.fn_CC_DDHN_CoQuyen(a.UserName) = 1 THEN 1 ELSE 0 END) AS TkThay, COUNT(*) AS TkHoatDong
FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1;
GO
/* PHỤC HỒI:
DECLARE @ten NVARCHAR(200) = ISNULL((SELECT TOP 1 CAST(GiaTri AS NVARCHAR(200)) FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHOMQUYEN_MACDINH'), N'Cá nhân (tối giản)');
DELETE p FROM dbo.PHANQUYEN p JOIN dbo.VAITRO v ON v.Id = p.VaiTroId WHERE v.TenGoi = @ten AND p.ControllerName = 'home_menudiemdanhhomnaycontroller'
  AND NOT EXISTS (SELECT 1 FROM dbo._bk_PHANQUYEN_ddhn_20261213 b WHERE b.Id = p.Id);
*/
