/* =====================================================================================================================
   MENU «CHẤM CÔNG – SẢN LƯỢNG DỰ ÁN»: BỔ SUNG MỌI CHỨC NĂNG CHẤM CÔNG / QUẢN LÝ LAO ĐỘNG (07/12/2026)
   Chủ dự án: «bổ sung thêm toàn bộ chức năng liên quan đến chấm công quản lý lao động vào luôn nhóm chấm công – sản lượng».
   · Trước: nhóm chỉ có 7 màn (Nhân lực, Chấm công sản lượng, Bảng công, Bảng tiền công, Dữ liệu chấm công lao động, Nơi làm việc,
     Công việc & quy đổi). Các chức năng lao động mới chỉ mở bằng nút trong màn → THÊM 4 mục menu (lối vào, không màn mới):
       Dự án của tôi (/?tab=dact) · Chấm công nhanh · QR (?chamnhanh=1) · Nhập nhanh sản lượng (?slnhanh=1) · Sổ chấm công dự án – BM12 (?bm12=1)
     qua action chuyển hướng FE (ChamCongChinhLyController.LoiVaoMenu.cs, ChamCongNhanSuChinhLyController.LoiVaoMenu.cs) — CẦN DEPLOY FE.
   · Theo mẫu menu_trang_moi_07-12.sql: SYS_MENU dòng riêng '<controller>_<action>controller' (chỉ để hiện menu) + PHANQUYEN chép y màn gốc
     (ai vào được màn gốc thì thấy menu). Không tạo quyền mới; quyền theo dự án (CL_CHAMNHANH_QUANLY) vẫn do module xét.
   · Xếp lại thứ tự (chỉ Sort) cả nhóm theo luồng làm việc. Không đụng menu nhóm khác (chấm công VĂN PHÒNG ở Quản lý nhân sự giữ nguyên).
   Idempotent. Sao lưu Sort: _bk_SYS_MENU_ccsl_20261207. Phục hồi: khối cuối tệp.
   Đã chạy: DEV 07/12/2026 ✓ (4 mục, 26 dòng quyền chép; chạy lại 0) · PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD»; 4 mục, 36 dòng quyền chép; chạy lại 0) — CẦN DEPLOY FE trước khi bấm mục mới
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @nhom UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Chấm công – Sản lượng dự án' AND ISNULL(IsActived, 1) = 1);
IF @nhom IS NULL THROW 50001, N'Không thấy nhóm menu «Chấm công – Sản lượng dự án».', 1;

DECLARE @moi TABLE (Moi VARCHAR(100), Goc VARCHAR(100), Controller VARCHAR(100), Action VARCHAR(100), TenGoi NVARCHAR(200));
INSERT @moi VALUES
 ('chamcongchinhly_menuduancuatoicontroller',        'chamcongchinhlycontroller',        'chamcongchinhly',        'menuduancuatoi',   N'Dự án của tôi (quản lý chấm công)'),
 ('chamcongchinhly_menuchamnhanhcontroller',         'chamcongchinhlycontroller',        'chamcongchinhly',        'menuchamnhanh',    N'Chấm công nhanh · QR'),
 ('chamcongnhansuchinhly_menusanluongnhanhcontroller','chamcongnhansuchinhlycontroller', 'chamcongnhansuchinhly',  'menusanluongnhanh', N'Nhập nhanh sản lượng'),
 ('chamcongnhansuchinhly_menusochamcongcontroller',  'chamcongnhansuchinhlycontroller',  'chamcongnhansuchinhly',  'menusochamcong',   N'Sổ chấm công dự án (BM12)');

DECLARE @tt TABLE (C VARCHAR(100) PRIMARY KEY, Sort INT);
INSERT @tt VALUES ('chamcongchinhly_menuduancuatoicontroller',1),('chamcongchinhly_menuchamnhanhcontroller',2),('chamcongnhansuchinhly_menusanluongnhanhcontroller',3),
 ('chamcongnhansuchinhly_menusochamcongcontroller',4),('nhansuchinhlycontroller',5),('chamcongnhansuchinhlycontroller',6),('bangcongcontroller',7),
 ('bangluongchinhlycontroller',8),('chamcongchinhlycontroller',9),('noilamviecchinhlycontroller',10),('congvieccontroller',11);

BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_SYS_MENU_ccsl_20261207') IS NULL
        SELECT ControllerName, NhomQuyenId, Sort, NgaySaoLuu = GETDATE() INTO dbo._bk_SYS_MENU_ccsl_20261207 FROM dbo.SYS_MENU WHERE NhomQuyenId = @nhom;

    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT d.Moi, d.Controller, d.Action, d.TenGoi, @nhom, 0, 1, 0, 0, 0, 0, 0, 1, 1
    FROM @moi d WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = d.Moi)
      AND EXISTS (SELECT 1 FROM dbo.SYS_MENU g WHERE g.ControllerName = d.Goc AND g.IsActived = 1);
    DECLARE @soMenu INT = @@ROWCOUNT;

    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), q.VaiTroId, d.Moi, q.IsXem, 0, 0, 0, 0, 0
    FROM @moi d JOIN dbo.PHANQUYEN q ON q.ControllerName = d.Goc AND q.IsXem = 1
    WHERE EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = d.Moi)
      AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.ControllerName = d.Moi AND x.VaiTroId = q.VaiTroId);
    DECLARE @soPq INT = @@ROWCOUNT;

    UPDATE m SET Sort = t.Sort FROM dbo.SYS_MENU m JOIN @tt t ON t.C = m.ControllerName WHERE m.NhomQuyenId = @nhom AND ISNULL(m.Sort, -1) <> t.Sort;
COMMIT;

SELECT MenuThem = @soMenu, PhanQuyenThem = @soPq;
SELECT m.Sort, m.TenGoi, m.ControllerName, '/' + m.Controller + '/' + m.Action AS Url,
       SoVaiTroThay = (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.ControllerName = m.ControllerName AND p.IsXem = 1)
FROM dbo.SYS_MENU m WHERE m.NhomQuyenId = @nhom AND m.IsActived = 1 ORDER BY m.Sort;

/* ===== PHỤC HỒI =====
BEGIN TRAN;
  DELETE dbo.PHANQUYEN WHERE ControllerName IN ('chamcongchinhly_menuduancuatoicontroller','chamcongchinhly_menuchamnhanhcontroller','chamcongnhansuchinhly_menusanluongnhanhcontroller','chamcongnhansuchinhly_menusochamcongcontroller');
  DELETE dbo.SYS_MENU  WHERE ControllerName IN ('chamcongchinhly_menuduancuatoicontroller','chamcongchinhly_menuchamnhanhcontroller','chamcongnhansuchinhly_menusanluongnhanhcontroller','chamcongnhansuchinhly_menusochamcongcontroller');
  UPDATE m SET Sort = b.Sort FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_ccsl_20261207 b ON b.ControllerName = m.ControllerName;
COMMIT;
*/
