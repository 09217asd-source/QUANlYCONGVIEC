/* =====================================================================================================================
   15/12/2026 — Cấp nhận / xem «Cảnh báo dự án · Chi phí – Kế toán» + «· Dòng tiền – Tài chính» cho 4 người phụ trách kế toán / tài chính
   (chủ dự án 15/12: «Cấp cho 4 người»): tramttb (kế toán duyệt phiếu), datnp, Huonght, huyenttn (đang có quyền «Kế toán · Định mức chi phí dự án»).
   Lý do: vai trò «Nhóm · Tài chính – Kế toán» (đã cấp sẵn 2 chức năng) trên PROD chưa có thành viên.
   Cách cấp: quyền riêng từng người HT_QUYEN_RIENG.MaThem |= 1 (Xem), ghi nhật ký HT_QUYEN_RIENG_LS theo lô — admin chỉnh / thu hồi ở /VaiTro.
   Idempotent: người đã có Xem thì bỏ qua. Tài khoản không có trên CSDL (DEV) thì bỏ qua.
   Đã chạy: DEV 15/12/2026 ✓ · PROD 15/12/2026 ✓
   ===================================================================================================================== */
SET XACT_ABORT ON;
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_cbda_20261215') IS NULL
    SELECT * INTO dbo._bk_HT_QUYEN_RIENG_cbda_20261215 FROM dbo.HT_QUYEN_RIENG WHERE ControllerName IN ('duan_canhbaochiphicontroller', 'duan_canhbaodongtiencontroller');

DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @ly NVARCHAR(400) = N'Nhận / xem cảnh báo dự án chi phí – dòng tiền (chủ dự án 15/12)';
DECLARE @x TABLE (TaiKhoanId UNIQUEIDENTIFIER, ControllerName VARCHAR(200), CoDong BIT, MaBo INT, MaThemCu INT);
INSERT @x
SELECT t.Id, m.Ma, CASE WHEN r.TaiKhoanId IS NULL THEN 0 ELSE 1 END, ISNULL(r.MaBo, 0), ISNULL(r.MaThem, 0)
FROM dbo.TAIKHOAN t
CROSS JOIN (VALUES ('duan_canhbaochiphicontroller'), ('duan_canhbaodongtiencontroller')) m (Ma)
LEFT JOIN dbo.HT_QUYEN_RIENG r ON r.TaiKhoanId = t.Id AND r.ControllerName = m.Ma
WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.UserName IN ('tramttb', 'datnp', 'Huonght', 'huyenttn')
  AND EXISTS (SELECT 1 FROM dbo.SYS_MENU s WHERE s.ControllerName = m.Ma)
  AND dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, m.Ma) & 1 = 0;

BEGIN TRAN;
INSERT dbo.HT_QUYEN_RIENG_LS (Id, Lo, TaiKhoanId, ControllerName, MaBoCu, MaBoMoi, LyDo, Nguoi, Luc, DaPhucHoi, MaThemCu, MaThemMoi)
SELECT NEWID(), @lo, TaiKhoanId, ControllerName, MaBo, MaBo & ~1, @ly + CASE WHEN CoDong = 0 THEN N' [mới]' ELSE N'' END, 'claude:canhbao-duan', GETDATE(), 0, MaThemCu, MaThemCu | 1 FROM @x;
UPDATE r SET MaThem = ISNULL(r.MaThem, 0) | 1, MaBo = r.MaBo & ~1, NguoiSua = 'claude:canhbao-duan', NgaySua = GETDATE(), LyDo = LEFT(ISNULL(r.LyDo + N' · ', N'') + @ly, 400)
FROM dbo.HT_QUYEN_RIENG r JOIN @x x ON x.TaiKhoanId = r.TaiKhoanId AND x.ControllerName = r.ControllerName WHERE x.CoDong = 1;
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem)
SELECT TaiKhoanId, ControllerName, 0, @ly, 'claude:canhbao-duan', GETDATE(), 1 FROM @x WHERE CoDong = 0;
COMMIT;

SELECT Lo = CAST(@lo AS VARCHAR(36)), SoDong = (SELECT COUNT(*) FROM @x);
SELECT b.UserName, b.ControllerName, b.Ma FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) b
WHERE b.ControllerName IN ('duan_canhbaochiphicontroller', 'duan_canhbaodongtiencontroller') AND b.Ma & 1 = 1 ORDER BY b.ControllerName, b.UserName;
GO

/* ---------- PHỤC HỒI (chạy tay nếu cần) ----------
SET XACT_ABORT ON; BEGIN TRAN;
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName IN ('duan_canhbaochiphicontroller', 'duan_canhbaodongtiencontroller');
INSERT dbo.HT_QUYEN_RIENG SELECT * FROM dbo._bk_HT_QUYEN_RIENG_cbda_20261215;
UPDATE dbo.HT_QUYEN_RIENG_LS SET DaPhucHoi = 1 WHERE Nguoi = 'claude:canhbao-duan';
COMMIT;
*/
