/* 14/12/2026 — chủ dự án: «Tôi muốn 6 màn hình là sáu chức năng gắn vào menu, chứ không phải tab» (chọn «Tách 6 bước Tiền công»).
   Quy trình kế toán tiền công (trước là 6 tab trong màn «Tiền công» /ChamCongNhanVien/SanLuongThuNhap) → 6 chức năng SYS_MENU riêng
   trong nhóm «03. Chấm công – Thu nhập» (admin bật / tắt từng chức năng ở Phân quyền vai trò / nhóm / từng người):
     1 Tổng hợp chấm công          chamcongnhanvien_tiencongchamcongcontroller    /ChamCongNhanVien/TienCongChamCong
     2 Chấm sản lượng              chamcongnhanvien_tiencongsanluongcontroller    /ChamCongNhanVien/TienCongSanLuong
     3 So sánh kế hoạch – thực tế  chamcongnhanvien_tiencongkehoachcontroller     /ChamCongNhanVien/TienCongKeHoach
     4 Tính tiền công              chamcongnhanvien_tiencongtinhcontroller        /ChamCongNhanVien/TienCongTinh
     5 Bảng kê chi tiền công       chamcongnhanvien_tiencongbangkecontroller      /ChamCongNhanVien/TienCongBangKe
     6 Chuyển khoản MB             chamcongnhanvien_tiencongchuyenkhoancontroller /ChamCongNhanVien/TienCongChuyenKhoan
   Quyền ban đầu = chép quyền của «Tiền công» (chamcongnhanvien_sanluongthunhapcontroller): PHANQUYEN theo vai trò + HT_QUYEN_RIENG từng người
   → không ai mất / thêm quyền. Dòng «Tiền công» cũ giữ (lối cũ chuyển sang «Tính tiền công»), ẩn khỏi menu cũ (IsShowMenu = 0).
   Dữ liệu vẫn xét theo dự án ở SP (fn_CL_SL_Quyen), không đổi SP.
   Idempotent. Đã chạy: DEV 14/12 · PROD 14/12 (chủ dự án «Chạy PROD»; 29 TK mỗi chức năng = «Tiền công»).
*/
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @C VARCHAR(100) = 'chamcongnhanvien_sanluongthunhapcontroller';
DECLARE @Nhom UNIQUEIDENTIFIER = (SELECT NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = @C);
IF @Nhom IS NULL THROW 50001, N'Không thấy chức năng «Tiền công» (chamcongnhanvien_sanluongthunhapcontroller).', 1;

IF OBJECT_ID('dbo._bk_SYS_MENU_tc6_20261214') IS NULL
    SELECT ControllerName, TenGoi, NhomQuyenId, Sort, IsShowMenu INTO dbo._bk_SYS_MENU_tc6_20261214 FROM dbo.SYS_MENU WHERE NhomQuyenId = @Nhom;

DECLARE @M TABLE (Buoc INT, Ma VARCHAR(100), Act VARCHAR(50), Ten NVARCHAR(200), CapNhat BIT, Duyet BIT);
INSERT @M VALUES
 (1, 'chamcongnhanvien_tiencongchamcongcontroller',    'tiencongchamcong',    N'Tổng hợp chấm công',         1, 0),
 (2, 'chamcongnhanvien_tiencongsanluongcontroller',    'tiencongsanluong',    N'Chấm sản lượng',             1, 0),
 (3, 'chamcongnhanvien_tiencongkehoachcontroller',     'tiencongkehoach',     N'So sánh kế hoạch – thực tế', 0, 0),
 (4, 'chamcongnhanvien_tiencongtinhcontroller',        'tiencongtinh',        N'Tính tiền công',             0, 0),
 (5, 'chamcongnhanvien_tiencongbangkecontroller',      'tiencongbangke',      N'Bảng kê chi tiền công',      1, 1),
 (6, 'chamcongnhanvien_tiencongchuyenkhoancontroller', 'tiencongchuyenkhoan', N'Chuyển khoản MB',            0, 0);

BEGIN TRAN;
-- 1) dòng SYS_MENU
INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT m.Ma, 'chamcongnhanvien', m.Act, m.Ten, @Nhom, 3 + m.Buoc, 1, 0, m.CapNhat, 0, m.Duyet, 0, 1, 1
FROM @M m WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU s WHERE s.ControllerName = m.Ma);
UPDATE s SET TenGoi = m.Ten, NhomQuyenId = @Nhom, Sort = 3 + m.Buoc, IsActived = 1, IsShowMenu = 1 FROM dbo.SYS_MENU s JOIN @M m ON m.Ma = s.ControllerName;
UPDATE dbo.SYS_MENU SET Sort = 10 WHERE ControllerName = 'luong_pbaohiemcontroller' AND NhomQuyenId = @Nhom;
UPDATE dbo.SYS_MENU SET Sort = 11 WHERE ControllerName = 'chamcongnhanvien_dangkyotcontroller' AND NhomQuyenId = @Nhom;
UPDATE dbo.SYS_MENU SET IsShowMenu = 0 WHERE ControllerName = @C;   -- lối cũ: chuyển sang «Tính tiền công», không còn là dòng menu

-- 2) quyền theo vai trò: chép từ «Tiền công» (chỉ thêm dòng chưa có)
INSERT dbo.PHANQUYEN (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT p.VaiTroId, m.Ma, p.IsXem, 0, CASE WHEN m.CapNhat = 1 THEN p.IsCapNhat ELSE 0 END, 0, CASE WHEN m.Duyet = 1 THEN p.IsDuyet ELSE 0 END, 0
FROM dbo.PHANQUYEN p CROSS JOIN @M m
WHERE p.ControllerName = @C AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN q WHERE q.VaiTroId = p.VaiTroId AND q.ControllerName = m.Ma);

-- 3) quyền riêng từng người: chép (thêm / bớt) từ «Tiền công»
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, HetHan, LyDo, NguoiSua, NgaySua)
SELECT r.TaiKhoanId, m.Ma, r.MaBo, r.MaThem, r.HetHan, N'14/12/2026 tách «Tiền công» thành 6 chức năng — chép quyền riêng của «Tiền công» [tiencong6-1412]', 'claude:tiencong6', GETDATE()
FROM dbo.HT_QUYEN_RIENG r CROSS JOIN @M m
WHERE r.ControllerName = @C AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG q WHERE q.TaiKhoanId = r.TaiKhoanId AND q.ControllerName = m.Ma);
COMMIT;

-- kiểm: số tài khoản được Xem từng chức năng phải bằng «Tiền công»
SELECT m.Buoc, m.Ten,
       SoTK = (SELECT COUNT(DISTINCT b.UserName) FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) b WHERE b.ControllerName = m.Ma AND b.Ma & 1 = 1),
       SoTK_TienCong = (SELECT COUNT(DISTINCT b.UserName) FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) b WHERE b.ControllerName = @C AND b.Ma & 1 = 1)
FROM @M m ORDER BY m.Buoc;
SELECT ControllerName, TenGoi, Sort, IsShowMenu FROM dbo.SYS_MENU WHERE NhomQuyenId = @Nhom AND Sort <= 11 ORDER BY Sort;
GO
/* ===== PHỤC HỒI =====
DELETE dbo.HT_QUYEN_RIENG WHERE NguoiSua = 'claude:tiencong6' AND LyDo LIKE N'%[[]tiencong6-1412]%';
DELETE dbo.PHANQUYEN WHERE ControllerName IN ('chamcongnhanvien_tiencongchamcongcontroller','chamcongnhanvien_tiencongsanluongcontroller','chamcongnhanvien_tiencongkehoachcontroller',
    'chamcongnhanvien_tiencongtinhcontroller','chamcongnhanvien_tiencongbangkecontroller','chamcongnhanvien_tiencongchuyenkhoancontroller');
DELETE dbo.SYS_MENU WHERE ControllerName IN ('chamcongnhanvien_tiencongchamcongcontroller','chamcongnhanvien_tiencongsanluongcontroller','chamcongnhanvien_tiencongkehoachcontroller',
    'chamcongnhanvien_tiencongtinhcontroller','chamcongnhanvien_tiencongbangkecontroller','chamcongnhanvien_tiencongchuyenkhoancontroller');
UPDATE m SET TenGoi = b.TenGoi, NhomQuyenId = b.NhomQuyenId, Sort = b.Sort, IsShowMenu = b.IsShowMenu FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_tc6_20261214 b ON b.ControllerName = m.ControllerName;
*/
