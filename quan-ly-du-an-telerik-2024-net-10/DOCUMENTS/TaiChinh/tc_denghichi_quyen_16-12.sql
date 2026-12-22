-- 16/12/2026 — «ĐỀ NGHỊ CHI» tệp 2/2: chức năng mới + phân quyền lại + ẩn 3 màn cũ. Chạy lại được (idempotent).
--  1) SYS_MENU mới quanlytamung_denghichicontroller «Đề nghị chi» → /QuanLyTamUng/DeNghiChi; quyền theo vai trò / nhóm / riêng = HỢP quyền 3 màn cũ → không ai mất quyền.
--  2) 3 màn cũ: tắt «Hiện menu». Quyền dữ liệu của chúng GIỮ NGUYÊN (BE lập / sửa / duyệt phiếu vẫn xét theo đó).
--  3) SYS_MENU quanlytamung_mancucontroller «Đề nghị chi · Mở lại 3 màn cũ»: chưa cấp cho ai; admin cấp Xem cho người cần ở /VaiTro là người đó mở lại được.
--  4) ceo + hienltt: cấp thêm «Xem phiếu của mọi người» (taichinh_xemmoiphongcontroller).
-- Đã chạy: DEV 16/12/2026. PROD ✓ 16/12/2026 (sau khi cài FE 14:40; 72 tài khoản, 0 mất quyền). KHÔNG chạy lại.
-- Phục hồi: khối cuối tệp.
SET XACT_ABORT ON; SET NOCOUNT ON;
BEGIN TRAN;
DECLARE @moi VARCHAR(256) = 'quanlytamung_denghichicontroller', @cu VARCHAR(256) = 'quanlytamung_mancucontroller';
DECLARE @ba TABLE (Ma VARCHAR(256) COLLATE DATABASE_DEFAULT PRIMARY KEY);
INSERT @ba VALUES ('quanlytamungcontroller'), ('quanlythanhtoantamungcontroller'), ('quanlydenghithanhtoancontroller');
DECLARE @nhom UNIQUEIDENTIFIER = (SELECT NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'quanlytamungcontroller');

IF OBJECT_ID('dbo._bk_SYS_MENU_denghichi_20261216') IS NULL
    SELECT m.* INTO dbo._bk_SYS_MENU_denghichi_20261216 FROM dbo.SYS_MENU m WHERE m.ControllerName IN (SELECT Ma FROM @ba);

IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @moi)
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES (@moi, 'quanlytamung', 'denghichi', N'Đề nghị chi', @nhom, 0, 1, 1, 1, 1, 1, 0, 1, 1);
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @cu)
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES (@cu, 'quanlytamung', 'mancu', N'Đề nghị chi · Mở lại 3 màn cũ (Tạm ứng, Thanh toán tạm ứng, Đề nghị thanh toán)', @nhom, 993, 1, 0, 0, 0, 0, 0, 1, 0);

-- 1) chép hợp quyền
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), p.VaiTroId, @moi, MAX(CAST(p.IsXem AS INT)), MAX(CAST(p.IsThem AS INT)), MAX(CAST(p.IsCapNhat AS INT)), MAX(CAST(p.IsXoa AS INT)), MAX(CAST(p.IsDuyet AS INT)), 0
FROM dbo.PHANQUYEN p WHERE p.ControllerName IN (SELECT Ma FROM @ba)
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.VaiTroId = p.VaiTroId AND x.ControllerName = @moi)
GROUP BY p.VaiTroId;
IF OBJECT_ID('dbo.HT_VAITRO_MACDINH') IS NOT NULL
    INSERT dbo.HT_VAITRO_MACDINH (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe, NguoiLuu, NgayLuu)
    SELECT m.VaiTroId, @moi, MAX(CAST(m.IsXem AS INT)), MAX(CAST(m.IsThem AS INT)), MAX(CAST(m.IsCapNhat AS INT)), MAX(CAST(m.IsXoa AS INT)), MAX(CAST(m.IsDuyet AS INT)), 0, 'claude:denghichi', GETDATE()
    FROM dbo.HT_VAITRO_MACDINH m WHERE m.ControllerName IN (SELECT Ma FROM @ba)
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_VAITRO_MACDINH x WHERE x.VaiTroId = m.VaiTroId AND x.ControllerName = @moi)
    GROUP BY m.VaiTroId;
IF OBJECT_ID('dbo.HT_UYQUYEN_PHAMVI') IS NOT NULL
    INSERT dbo.HT_UYQUYEN_PHAMVI (UyQuyenId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT u.UyQuyenId, @moi, MAX(CAST(u.IsXem AS INT)), MAX(CAST(u.IsThem AS INT)), MAX(CAST(u.IsCapNhat AS INT)), MAX(CAST(u.IsXoa AS INT)), MAX(CAST(u.IsDuyet AS INT)), 0
    FROM dbo.HT_UYQUYEN_PHAMVI u WHERE u.ControllerName IN (SELECT Ma FROM @ba)
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN_PHAMVI x WHERE x.UyQuyenId = u.UyQuyenId AND x.ControllerName = @moi)
    GROUP BY u.UyQuyenId;

-- 2) ẩn 3 màn cũ khỏi menu (quyền dữ liệu giữ nguyên)
UPDATE dbo.SYS_MENU SET IsShowMenu = 0 WHERE ControllerName IN (SELECT Ma FROM @ba);

-- 4) ceo + hienltt xem phiếu của mọi người
MERGE dbo.HT_QUYEN_RIENG d
USING (SELECT Id FROM dbo.TAIKHOAN WHERE UserName IN ('ceo', 'hienltt') AND ISNULL(IsDeleted, 0) = 0) s ON d.TaiKhoanId = s.Id AND d.ControllerName = 'taichinh_xemmoiphongcontroller'
WHEN MATCHED AND ISNULL(d.MaThem, 0) & 1 = 0 THEN UPDATE SET MaThem = ISNULL(d.MaThem, 0) | 1, MaBo = ISNULL(d.MaBo, 0) & ~1, NguoiSua = 'claude:denghichi', NgaySua = GETDATE()
WHEN NOT MATCHED THEN INSERT (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem) VALUES (s.Id, 'taichinh_xemmoiphongcontroller', 0, N'Đề nghị chi: xem phiếu của mọi người (16/12)', 'claude:denghichi', GETDATE(), 1);
COMMIT;

-- Kiểm: ai có quyền màn cũ mà thiếu quyền màn mới (phải 0 dòng)
SELECT t.UserName FROM dbo.TAIKHOAN t
WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.IsActived = 1
  AND ((dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'quanlytamungcontroller') | dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'quanlythanhtoantamungcontroller') | dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'quanlydenghithanhtoancontroller')) & 31)
      <> dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'quanlytamung_denghichicontroller') & 31;
GO
/* ===== PHỤC HỒI =====
UPDATE m SET IsShowMenu = b.IsShowMenu FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_denghichi_20261216 b ON b.ControllerName = m.ControllerName;
DELETE dbo.PHANQUYEN WHERE ControllerName IN ('quanlytamung_denghichicontroller', 'quanlytamung_mancucontroller');
DELETE dbo.HT_VAITRO_MACDINH WHERE ControllerName = 'quanlytamung_denghichicontroller';
DELETE dbo.HT_UYQUYEN_PHAMVI WHERE ControllerName = 'quanlytamung_denghichicontroller';
DELETE dbo.HT_QUYEN_RIENG WHERE ControllerName IN ('quanlytamung_denghichicontroller', 'quanlytamung_mancucontroller') OR (ControllerName = 'taichinh_xemmoiphongcontroller' AND NguoiSua = 'claude:denghichi');
DELETE dbo.SYS_MENU WHERE ControllerName IN ('quanlytamung_denghichicontroller', 'quanlytamung_mancucontroller');
*/
