/* 12/12/2026 — Khắc phục hạn chế sau «Đồng bộ DEV» SYS_MENU (chủ dự án «hãy khắc phục hạn chế»): còn vài tài khoản DEV có quyền hiệu lực khác PROD
   trên 20 chức năng vừa đồng bộ, do CHÍNH tài khoản đó khác vai trò chính / nhóm quyền / quyền riêng giữa hai bên (rà 12/12: 2 tài khoản, 6 cặp).
   Script tự tìm tài khoản lệch (không ghi tên người), đồng bộ 3 thứ của đúng các tài khoản đó theo PROD:
     • TAIKHOAN.VaiTroId · HT_TAIKHOAN_NHOMQUYEN (thay cả bộ) · HT_QUYEN_RIENG (thay cả bộ)
   Vai trò ghép theo mã, không có thì theo tên (duy nhất trên DEV). CHỈ CHẠY TRÊN DEV, đọc PROD qua tên CSDL — không ghi PROD. Idempotent.
   ĐÃ CHẠY: DEV ✓ 12/12 (2 tài khoản, 7 dòng nhóm, 99 dòng quyền riêng; chạy lại 0 dòng; 20 màn 640/640 khớp PROD)
   PHỤC HỒI (DEV): xem bảng _bk_*_tklech_20261212 — UPDATE TAIKHOAN.VaiTroId theo bản sao; xoá + chép lại HT_TAIKHOAN_NHOMQUYEN / HT_QUYEN_RIENG
     của các TaiKhoanId có trong _bk_TAIKHOAN_tklech_20261212.
*/
SET NOCOUNT ON; SET XACT_ABORT ON;
IF DB_NAME() <> N'QUANLYDUAN_2024_DEV' THROW 50001, N'Chỉ chạy trên DEV', 1;
GO
SET NOCOUNT ON; SET XACT_ABORT ON;
IF DB_NAME() <> N'QUANLYDUAN_2024_DEV' THROW 50001, N'Chỉ chạy trên DEV', 1;
DECLARE @TK TABLE (DevId uniqueidentifier PRIMARY KEY, ProdId uniqueidentifier);
INSERT @TK
SELECT DISTINCT t.Id, tp.Id
FROM dbo.TAIKHOAN t JOIN QUANLYDUAN_2024.dbo.TAIKHOAN tp ON tp.UserName = t.UserName AND ISNULL(tp.IsDeleted, 0) = 0
CROSS JOIN (SELECT x.ControllerName FROM dbo.SYS_MENU x
            WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_SYS_MENU_dongbo_20261212 b WHERE b.ControllerName = x.ControllerName)) m
WHERE ISNULL(t.IsDeleted, 0) = 0
  AND QUANLYDUAN_2024.dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, m.ControllerName) <> dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, m.ControllerName);

DECLARE @VT TABLE (ProdId uniqueidentifier PRIMARY KEY, DevId uniqueidentifier);
INSERT @VT SELECT pv.Id, COALESCE(dv.Id, (SELECT MIN(CAST(x.Id AS varchar(36))) FROM dbo.VAITRO x WHERE LTRIM(RTRIM(x.TenGoi)) = LTRIM(RTRIM(pv.TenGoi)) HAVING COUNT(*) = 1))
FROM QUANLYDUAN_2024.dbo.VAITRO pv LEFT JOIN dbo.VAITRO dv ON dv.Id = pv.Id;

IF OBJECT_ID('dbo._bk_TAIKHOAN_tklech_20261212') IS NULL
BEGIN
    SELECT t.Id, t.UserName, t.VaiTroId INTO dbo._bk_TAIKHOAN_tklech_20261212 FROM dbo.TAIKHOAN t JOIN @TK k ON k.DevId = t.Id;
    SELECT n.* INTO dbo._bk_HT_TAIKHOAN_NHOMQUYEN_tklech_20261212 FROM dbo.HT_TAIKHOAN_NHOMQUYEN n JOIN @TK k ON k.DevId = n.TaiKhoanId;
    SELECT r.* INTO dbo._bk_HT_QUYEN_RIENG_tklech_20261212 FROM dbo.HT_QUYEN_RIENG r JOIN @TK k ON k.DevId = r.TaiKhoanId;
END

BEGIN TRAN;
UPDATE t SET VaiTroId = vt.DevId
FROM dbo.TAIKHOAN t JOIN @TK k ON k.DevId = t.Id JOIN QUANLYDUAN_2024.dbo.TAIKHOAN tp ON tp.Id = k.ProdId
JOIN @VT vt ON vt.ProdId = tp.VaiTroId AND vt.DevId IS NOT NULL
WHERE ISNULL(t.VaiTroId, '00000000-0000-0000-0000-000000000000') <> vt.DevId;
DECLARE @nVT int = @@ROWCOUNT;

DELETE n FROM dbo.HT_TAIKHOAN_NHOMQUYEN n JOIN @TK k ON k.DevId = n.TaiKhoanId;
INSERT dbo.HT_TAIKHOAN_NHOMQUYEN (TaiKhoanId, VaiTroId, NguoiSua, NgaySua)
SELECT DISTINCT k.DevId, vt.DevId, N'dongbo-prod-12-12', GETDATE()
FROM QUANLYDUAN_2024.dbo.HT_TAIKHOAN_NHOMQUYEN p JOIN @TK k ON k.ProdId = p.TaiKhoanId JOIN @VT vt ON vt.ProdId = p.VaiTroId AND vt.DevId IS NOT NULL;
DECLARE @nNhom int = @@ROWCOUNT;

DELETE r FROM dbo.HT_QUYEN_RIENG r JOIN @TK k ON k.DevId = r.TaiKhoanId;
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem)
SELECT k.DevId, p.ControllerName, p.MaBo, p.LyDo, N'dongbo-prod-12-12', GETDATE(), p.MaThem
FROM QUANLYDUAN_2024.dbo.HT_QUYEN_RIENG p JOIN @TK k ON k.ProdId = p.TaiKhoanId;
DECLARE @nRieng int = @@ROWCOUNT;
COMMIT;

SELECT (SELECT COUNT(*) FROM @TK) SoTaiKhoan, @nVT DoiVaiTro, @nNhom DongNhom, @nRieng DongQuyenRieng;
GO
