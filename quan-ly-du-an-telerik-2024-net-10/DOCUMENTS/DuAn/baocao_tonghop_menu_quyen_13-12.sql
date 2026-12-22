/* ============================================================================
   «Báo cáo tổng hợp» — chức năng RIÊNG trong nhóm «Thống kê - Báo cáo» (13/12/2026, chủ dự án chọn phương án B)
   - SYS_MENU mới quanlyduan_baocaotonghopcontroller → /QuanLyDuAn/BaoCaoTongHop (FE QuanLyDuAnController.BaoCao.cs, ChanTrangCon theo dòng này),
     bố cục theo hình 23 / hình 26; dùng lại nguồn sp_QLDA_BaoCaoThongKe + sb-baocao-tonghop.js (không tính song song).
   - Dòng cũ quanlyduan_baocaothongkecontroller GIỮ NGUYÊN (ẩn menu, quyền như cũ) — không đụng.
   - Quyền Xem: vai trò nền «Cá nhân (tối giản)» (HT_CAUHINH_CHUNG NHOMQUYEN_MACDINH → tài khoản mới tự có)
     + mọi vai trò có Xem một chức năng khác của nhóm + quyền riêng MaThem cho người còn thiếu mà có quyền nhóm (chủ dự án 13/12).
     Người bị hạn chế riêng (MaBo & 1) không cấp. Admin tắt ở Phân quyền là có hiệu lực.
   - Idempotent. Bản đầu tệp (đổi tên / hiện lại dòng cũ) đã chạy DEV rồi ĐÃ HOÀN TÁC trên DEV 13/12 (về đúng _bk_*_bcth_20261213: 15 dòng quyền, 34 TK Xem); PROD chưa từng chạy.
   ĐÃ CHẠY: DEV ✓ 13/12 (dòng mới, 23 vai trò, Xem 0 → 50/50 TK, chạy lại idempotent; dòng cũ vẫn 34 TK) · PROD ✓ 13/12 (chủ dự án «Chạy PROD»; 26 vai trò, Xem 0 → 72/72 TK, 0 quyền riêng; dòng cũ giữ 16 TK)
   PHỤC HỒI: cuối tệp.
   ============================================================================ */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @Ma varchar(200) = 'quanlyduan_baocaotonghopcontroller';
DECLARE @Nhom uniqueidentifier = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Thống kê - Báo cáo' AND ParentId IS NULL);
IF @Nhom IS NULL THROW 52730, N'Không thấy nhóm gốc «Thống kê - Báo cáo».', 1;

DECLARE @TenNen nvarchar(200) = ISNULL((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHOMQUYEN_MACDINH'), N'Cá nhân (tối giản)');
DECLARE @Nen uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = @TenNen AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);
IF @Nen IS NULL THROW 52732, N'Không tìm thấy vai trò nền mặc định (Cấu hình chung NHOMQUYEN_MACDINH).', 1;

-- dòng mới: không có gì để sao lưu; quyền riêng đã có (nếu lỡ chạy trước) thì chụp lại
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_bcth2_20261213') IS NULL
    SELECT * INTO dbo._bk_HT_QUYEN_RIENG_bcth2_20261213 FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = @Ma;

-- các chức năng khác của nhóm (đang dùng)
DECLARE @nhomMa TABLE (ControllerName varchar(200) PRIMARY KEY);
INSERT @nhomMa SELECT DISTINCT LOWER(ControllerName) FROM dbo.SYS_MENU
WHERE NhomQuyenId = @Nhom AND ISNULL(IsActived, 0) = 1 AND ControllerName <> @Ma;

DECLARE @truoc int = (SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND dbo.fn_HT_QuyenHieuLuc_Ma(UserName, @Ma) & 1 = 1);

BEGIN TRAN;
-- 1. Menu: dòng chức năng riêng (chỉ Xem), đầu nhóm Thống kê - Báo cáo
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma)
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES (@Ma, 'quanlyduan', 'baocaotonghop', N'Báo cáo tổng hợp', @Nhom, 0, 1, 0, 0, 0, 0, 0, 1, 1);

-- 2 + 3. Vai trò nền + mọi vai trò có Xem một chức năng của nhóm
DECLARE @vt TABLE (VaiTroId uniqueidentifier PRIMARY KEY);
INSERT @vt VALUES (@Nen);
INSERT @vt SELECT DISTINCT p.VaiTroId FROM dbo.PHANQUYEN p JOIN @nhomMa n ON n.ControllerName = LOWER(p.ControllerName)
JOIN dbo.VAITRO v ON v.Id = p.VaiTroId AND ISNULL(v.IsDeleted, 0) = 0
WHERE p.IsXem = 1 AND p.VaiTroId <> @Nen;
UPDATE p SET IsXem = 1 FROM dbo.PHANQUYEN p JOIN @vt v ON v.VaiTroId = p.VaiTroId WHERE p.ControllerName = @Ma AND ISNULL(p.IsXem, 0) = 0;
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), v.VaiTroId, @Ma, 1, 0, 0, 0, 0, 0 FROM @vt v
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = v.VaiTroId AND p.ControllerName = @Ma);
COMMIT;

-- 4. Người còn thiếu nhưng đang có Xem hiệu lực một chức năng của nhóm → quyền riêng cấp thêm
DECLARE @lo uniqueidentifier = NEWID(), @ly nvarchar(400) = N'bcth-1312: đang có quyền nhóm Thống kê - Báo cáo → thêm Xem «Báo cáo tổng hợp» (chủ dự án 13/12)';
DECLARE @x TABLE (TaiKhoanId uniqueidentifier, CoDong bit, MaBo int, MaThemCu int);
INSERT @x
SELECT t.Id, CASE WHEN r.TaiKhoanId IS NULL THEN 0 ELSE 1 END, ISNULL(r.MaBo, 0), ISNULL(r.MaThem, 0)
FROM dbo.TAIKHOAN t
LEFT JOIN dbo.HT_QUYEN_RIENG r ON r.TaiKhoanId = t.Id AND r.ControllerName = @Ma
WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
  AND dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, @Ma) & 1 = 0
  AND ISNULL(r.MaBo, 0) & 1 = 0
  AND EXISTS (SELECT 1 FROM @nhomMa n WHERE dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, n.ControllerName) & 1 = 1);
BEGIN TRAN;
INSERT dbo.HT_QUYEN_RIENG_LS (Id, Lo, TaiKhoanId, ControllerName, MaBoCu, MaBoMoi, LyDo, Nguoi, Luc, DaPhucHoi, MaThemCu, MaThemMoi)
SELECT NEWID(), @lo, TaiKhoanId, @Ma, MaBo, MaBo, @ly + CASE WHEN CoDong = 0 THEN N' [mới]' ELSE N'' END, 'claude:bcth-1312', GETDATE(), 0, MaThemCu, MaThemCu | 1 FROM @x;
UPDATE r SET MaThem = ISNULL(r.MaThem, 0) | 1, NguoiSua = 'claude:bcth-1312', NgaySua = GETDATE(), LyDo = LEFT(ISNULL(r.LyDo + N' · ', N'') + @ly, 400)
FROM dbo.HT_QUYEN_RIENG r JOIN @x x ON x.TaiKhoanId = r.TaiKhoanId AND r.ControllerName = @Ma WHERE x.CoDong = 1;
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem)
SELECT TaiKhoanId, @Ma, 0, @ly, 'claude:bcth-1312', GETDATE(), 1 FROM @x WHERE CoDong = 0;
COMMIT;

-- 5. Kiểm
SELECT VaiTroNen = @TenNen, SoVaiTroCap = (SELECT COUNT(*) FROM @vt), LoQuyenRieng = CAST(@lo AS varchar(36)), SoNguoiQuyenRieng = (SELECT COUNT(*) FROM @x),
       CoXemTruoc = @truoc,
       CoXemSau = (SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND dbo.fn_HT_QuyenHieuLuc_Ma(UserName, @Ma) & 1 = 1),
       TongTK = (SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
SELECT ChuaCoXem = UserName FROM dbo.TAIKHOAN
WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND dbo.fn_HT_QuyenHieuLuc_Ma(UserName, @Ma) & 1 = 0;
GO

/* ===== PHỤC HỒI =====
SET XACT_ABORT ON; BEGIN TRAN;
DECLARE @Ma varchar(200) = 'quanlyduan_baocaotonghopcontroller';
DELETE FROM dbo.PHANQUYEN WHERE ControllerName = @Ma;
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = @Ma;
INSERT dbo.HT_QUYEN_RIENG SELECT * FROM dbo._bk_HT_QUYEN_RIENG_bcth2_20261213;
UPDATE dbo.HT_QUYEN_RIENG_LS SET DaPhucHoi = 1, NguoiPhucHoi = 'claude', LucPhucHoi = GETDATE() WHERE ControllerName = @Ma AND Nguoi = 'claude:bcth-1312' AND DaPhucHoi = 0;
DELETE FROM dbo.SYS_MENU WHERE ControllerName = @Ma;
COMMIT;
*/
