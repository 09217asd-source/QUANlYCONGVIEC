/* =====================================================================================================================
   MENU TRÁI THEO THIẾT KẾ «Mô tả smartbee» (hình 1–6) — 11/12/2026
   Chủ dự án: «Làm đúng và gắn đúng menu, nếu thiếu thì thêm, nếu có thì thay mới» + «các màn hình theo mẫu cũng phải cập nhật lại link theo như mô tả».
   Cây thiết kế:
     Quản lý Việc      : Tổng quan · Việc của tôi · Phân công công việc · Báo cáo nhanh · Chốt công việc · Cảnh báo & Nhắc việc
     Quản lý dự án     : 01 Tổng quan · 02 Thông tin dự án · 03 Cơ hội & Báo giá · 04 Kho lưu trữ hồ sơ · 05 Báo cáo & Thống kê
     Quản lý Nhân sự   : 01 Tổng quan nhân sự · 02 Thông tin nhân sự · 03 Chấm công – Thu nhập · 04 Khen thưởng – Kỷ luật · 05 Báo cáo – Thống kê
     Quản lý Tài chính : 01 Tổng quan · 02 Kế hoạch tài chính · 03 Thu – Chi · 04 Lợi nhuận – Phân phối · 05 Báo cáo – Thống kê
     Quản lý Tài sản   : 01 Tổng quan · 02 Danh mục tài sản · 03 Mua sắm – Cấp phát · 04 Bảo trì – Kiểm kê · 05 Báo cáo – Thống kê
     Quản trị hệ thống : 01 Cơ cấu tổ chức · 02 Tài khoản – Phân quyền · 03 Danh mục dùng chung · 04 Cấu hình hệ thống · 05 Nhật ký – Bảo mật
   Cơ chế (như menu_gomnhom_khoahoc_07-12.sql + menu_chamcong_sanluong_bosung_07-12.sql):
     · Đổi tên / thứ tự nhóm gốc + nhóm con, tạo nhóm con còn thiếu (chỉ nhóm có màn thật để gắn — nhóm không có màn thì KHÔNG tạo).
     · Chuyển mục (SYS_MENU.NhomQuyenId / Sort), đổi tên 2 mục cho đúng thiết kế («Xử lý nhanh» → «Việc của tôi», «Cảnh báo, nhắc việc» → «Cảnh báo & Nhắc việc»).
     · Thêm 6 mục lối vào màn sẵn có (dòng SYS_MENU riêng + PHANQUYEN chép y màn gốc, chỉ IsXem — KHÔNG quyền mới):
         Phân công công việc → /XuLyCongViec/MenuGiaoViec (→ ?ds=toigiao, màn 1.3) · Báo cáo nhanh → /XuLyCongViec/MenuBaoCaoNhanh (→ ?baocao=1, màn 1.4)
         Chốt công việc → /DashBoardCongViec/MenuChotKy (→ #chot-ky, màn 1.5) · Báo cáo & Thống kê dự án → /QuanLyDuAn/BaoCaoThongKe
         Bảo trì – Kiểm kê tài sản → /ThongTinTaiSan/BaoTri · Khấu hao tài sản → /ThongTinTaiSan/KhauHao
       3 action chuyển hướng ở FE (XuLyCongViecController.LoiVaoMenu.cs, DashBoardCongViecController.MenuChotKy) — CẦN DEPLOY FE (trước deploy, 3 mục đó báo 404).
     · Nhóm «Danh mục» (gốc) chuyển thành nhóm con «03. Danh mục dùng chung» của «Quản trị hệ thống» (giữ Id, giữ mục); 5 danh mục tổ chức sang «01. Cơ cấu tổ chức».
     · Quyền PHANQUYEN các mục cũ KHÔNG đổi. Nhóm chỉ tắt khi rỗng hẳn (không còn mục nào).
   Chưa gắn (không có màn riêng): Tài chính 04 Lợi nhuận – Phân phối, 05 Báo cáo – Thống kê; Tài sản 05 Báo cáo – Thống kê.
   Idempotent (nhận nhóm theo tên cũ HOẶC tên mới). Sao lưu: _bk_SYS_MENU_thietke_20261211 + _bk_NHOMQUYEN_thietke_20261211. Phục hồi: khối cuối tệp.
   Đã chạy: DEV —  · PROD —
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRAN;

IF OBJECT_ID('dbo._bk_SYS_MENU_thietke_20261211') IS NULL
    SELECT ControllerName, NhomQuyenId, Sort, TenGoi, NgaySaoLuu = GETDATE() INTO dbo._bk_SYS_MENU_thietke_20261211 FROM dbo.SYS_MENU;
IF OBJECT_ID('dbo._bk_NHOMQUYEN_thietke_20261211') IS NULL
    SELECT *, NgaySaoLuu = GETDATE() INTO dbo._bk_NHOMQUYEN_thietke_20261211 FROM dbo.PHANQUYEN_NHOMQUYEN;

/* ---------- 1. Nhóm gốc: tên + thứ tự ---------- */
DECLARE @goc TABLE (TenCu NVARCHAR(200), Ten NVARCHAR(200), Sort INT);
INSERT @goc VALUES
 (N'Công việc',                   N'Quản lý Việc',                1),
 (N'Quản lý dự án',               N'Quản lý dự án',               2),
 (N'Chấm công – Sản lượng dự án', N'Chấm công – Sản lượng dự án', 3),
 (N'Quản lý nhân sự',             N'Quản lý Nhân sự',             4),
 (N'Tài chính',                   N'Quản lý Tài chính',           5),
 (N'Quản lý tài sản',             N'Quản lý Tài sản',             6),
 (N'Quản lý văn bản',             N'Quản lý văn bản',             7),
 (N'Quản lý bán hàng',            N'Quản lý bán hàng',            8),
 (N'Thống kê - Báo cáo',          N'Thống kê - Báo cáo',          9),
 (N'Hệ thống',                    N'Quản trị hệ thống',         999);
UPDATE g SET TenGoi = x.Ten, Sort = x.Sort
FROM dbo.PHANQUYEN_NHOMQUYEN g JOIN @goc x ON g.TenGoi IN (x.TenCu, x.Ten)
WHERE g.ParentId IS NULL AND ISNULL(g.IsActived, 1) = 1 AND (g.TenGoi COLLATE Latin1_General_BIN <> x.Ten COLLATE Latin1_General_BIN OR ISNULL(g.Sort, -1) <> x.Sort);

/* ---------- 2. «Danh mục» gốc → nhóm con «03. Danh mục dùng chung» của «Quản trị hệ thống» ---------- */
DECLARE @qt UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Quản trị hệ thống' AND ParentId IS NULL);
IF @qt IS NOT NULL
    UPDATE g SET ParentId = @qt, TenGoi = N'03. Danh mục dùng chung', Sort = 3
    FROM dbo.PHANQUYEN_NHOMQUYEN g
    WHERE g.ParentId IS NULL AND g.TenGoi = N'Danh mục'
      AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN d WHERE d.ParentId = @qt AND d.TenGoi = N'03. Danh mục dùng chung');

/* ---------- 3. Nhóm con: đổi tên / thứ tự, tạo mới ---------- */
DECLARE @con TABLE (Goc NVARCHAR(200), TenCu NVARCHAR(200), Ten NVARCHAR(200), Sort INT, Icon VARCHAR(100));
INSERT @con VALUES
 (N'Quản lý dự án',     N'01. Tổng quan',             N'01. Tổng quan',             1, 'fa-th-large'),
 (N'Quản lý dự án',     N'02. Thông tin dự án',       N'02. Thông tin dự án',       2, 'fa-folder-open'),
 (N'Quản lý dự án',     N'03. Cơ hội & Báo giá',      N'03. Cơ hội & Báo giá',      3, 'fa-handshake'),
 (N'Quản lý dự án',     N'04. Kho lưu trữ hồ sơ',     N'04. Kho lưu trữ hồ sơ',     4, 'fa-archive'),
 (N'Quản lý dự án',     N'06. Báo cáo & Thống kê',    N'05. Báo cáo & Thống kê',    5, 'fa-chart-line'),
 (N'Quản lý Nhân sự',   N'01. Tổng quan nhân sự',     N'01. Tổng quan nhân sự',     1, 'fa-th-large'),
 (N'Quản lý Nhân sự',   N'02. Thông tin nhân sự',     N'02. Thông tin nhân sự',     2, 'fa-id-card'),
 (N'Quản lý Nhân sự',   N'03. Chấm công – Ngày công', N'03. Chấm công – Thu nhập',  3, 'fa-calendar-check'),
 (N'Quản lý Nhân sự',   N'05. Khen thưởng – Kỷ luật', N'04. Khen thưởng – Kỷ luật', 4, 'fa-award'),
 (N'Quản lý Nhân sự',   N'06. Báo cáo – Thống kê',    N'05. Báo cáo – Thống kê',    5, 'fa-chart-bar'),
 (N'Quản lý Tài chính', N'01. Tổng quan',             N'01. Tổng quan',             1, 'fa-th-large'),
 (N'Quản lý Tài chính', N'02. Kế hoạch tài chính',    N'02. Kế hoạch tài chính',    2, 'fa-calculator'),
 (N'Quản lý Tài chính', N'03. Thu – Chi',             N'03. Thu – Chi',             3, 'fa-exchange-alt'),
 (N'Quản lý Tài sản',   N'01. Tổng quan',             N'01. Tổng quan',             1, 'fa-th-large'),
 (N'Quản lý Tài sản',   N'02. Danh mục tài sản',      N'02. Danh mục tài sản',      2, 'fa-laptop'),
 (N'Quản lý Tài sản',   N'03. Mua sắm – Cấp phát',    N'03. Mua sắm – Cấp phát',    3, 'fa-cart-plus'),
 (N'Quản lý Tài sản',   N'04. Bảo trì – Kiểm kê',     N'04. Bảo trì – Kiểm kê',     4, 'fa-tools'),
 (N'Quản trị hệ thống', N'01. Cơ cấu tổ chức',        N'01. Cơ cấu tổ chức',        1, 'fa-sitemap'),
 (N'Quản trị hệ thống', N'02. Tài khoản – Phân quyền',N'02. Tài khoản – Phân quyền',2, 'fa-user-shield'),
 (N'Quản trị hệ thống', N'03. Danh mục dùng chung',   N'03. Danh mục dùng chung',   3, 'fa-list-ul'),
 (N'Quản trị hệ thống', N'04. Cấu hình hệ thống',     N'04. Cấu hình hệ thống',     4, 'fa-cog'),
 (N'Quản trị hệ thống', N'05. Nhật ký – Bảo mật',     N'05. Nhật ký – Bảo mật',     5, 'fa-history');

UPDATE c SET TenGoi = x.Ten, Sort = x.Sort, IsActived = 1
FROM dbo.PHANQUYEN_NHOMQUYEN c
JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.Id = c.ParentId AND p.ParentId IS NULL
JOIN @con x ON x.Goc = p.TenGoi AND c.TenGoi IN (x.TenCu, x.Ten)
WHERE (c.TenGoi <> x.Ten OR ISNULL(c.Sort, -1) <> x.Sort OR ISNULL(c.IsActived, 1) = 0)
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN d WHERE d.ParentId = c.ParentId AND d.TenGoi = x.Ten AND d.Id <> c.Id);

INSERT dbo.PHANQUYEN_NHOMQUYEN (Id, TenGoi, Sort, Icon, IsActived, ParentId)
SELECT NEWID(), x.Ten, x.Sort, x.Icon, 1, p.Id
FROM @con x JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.TenGoi = x.Goc AND p.ParentId IS NULL
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN c WHERE c.ParentId = p.Id AND c.TenGoi IN (x.Ten, x.TenCu));

/* ---------- 4. Mục lối vào mới (chỉ khi màn gốc có) + chép quyền Xem màn gốc ---------- */
DECLARE @moi TABLE (Moi VARCHAR(100), Goc VARCHAR(100), Controller VARCHAR(100), Action VARCHAR(100), TenGoi NVARCHAR(200));
INSERT @moi VALUES
 ('xulycongviec_menugiaovieccontroller',     'xulycongvieccontroller',      'xulycongviec',      'menugiaoviec',     N'Phân công công việc'),
 ('xulycongviec_menubaocaonhanhcontroller',  'xulycongvieccontroller',      'xulycongviec',      'menubaocaonhanh',  N'Báo cáo nhanh'),
 ('dashboardcongviec_menuchotkycontroller',  'dashboardcongvieccontroller', 'dashboardcongviec', 'menuchotky',       N'Chốt công việc'),
 ('quanlyduan_baocaothongkecontroller',      'quanlyduancontroller',        'quanlyduan',        'baocaothongke',    N'Báo cáo & Thống kê dự án'),
 ('thongtintaisan_baotricontroller',         'thongtintaisancontroller',    'thongtintaisan',    'baotri',           N'Bảo trì – Kiểm kê tài sản'),
 ('thongtintaisan_khauhaocontroller',        'thongtintaisancontroller',    'thongtintaisan',    'khauhao',          N'Khấu hao tài sản');

INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT d.Moi, d.Controller, d.Action, d.TenGoi, g.NhomQuyenId, 0, 1, 0, 0, 0, 0, 0, 1, 1
FROM @moi d JOIN dbo.SYS_MENU g ON g.ControllerName = d.Goc AND g.IsActived = 1
WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = d.Moi);
DECLARE @soMenu INT = @@ROWCOUNT;

INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), q.VaiTroId, d.Moi, q.IsXem, 0, 0, 0, 0, 0
FROM @moi d JOIN dbo.PHANQUYEN q ON q.ControllerName = d.Goc AND q.IsXem = 1
WHERE EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = d.Moi)
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.ControllerName = d.Moi AND x.VaiTroId = q.VaiTroId);
DECLARE @soPq INT = @@ROWCOUNT;

/* ---------- 5. Đổi tên mục theo thiết kế ---------- */
UPDATE dbo.SYS_MENU SET TenGoi = N'Việc của tôi'          WHERE ControllerName = 'xulycongvieccontroller' AND TenGoi <> N'Việc của tôi';
UPDATE dbo.SYS_MENU SET TenGoi = N'Cảnh báo & Nhắc việc'  WHERE ControllerName = 'thongbaocontroller'     AND TenGoi <> N'Cảnh báo & Nhắc việc';

/* ---------- 6. Mục → nhóm (theo ControllerName; mục không có thì bỏ qua; Sort NULL = giữ) ---------- */
DECLARE @muc TABLE (Goc NVARCHAR(200), Con NVARCHAR(200) NULL, ControllerName VARCHAR(200), Sort INT NULL);
INSERT @muc VALUES
 -- Quản lý Việc (gốc, không nhóm con) — đúng thứ tự hình 1, mục cũ khác xếp sau
 (N'Quản lý Việc', NULL, 'dashboardcongvieccontroller', 1),
 (N'Quản lý Việc', NULL, 'xulycongvieccontroller', 2),
 (N'Quản lý Việc', NULL, 'xulycongviec_menugiaovieccontroller', 3),
 (N'Quản lý Việc', NULL, 'xulycongviec_menubaocaonhanhcontroller', 4),
 (N'Quản lý Việc', NULL, 'dashboardcongviec_menuchotkycontroller', 5),
 (N'Quản lý Việc', NULL, 'thongbaocontroller', 6),
 (N'Quản lý Việc', NULL, 'quanlycongvieccontroller', 7),
 (N'Quản lý Việc', NULL, 'quanlycongviec_vieccuoithangcontroller', 8),
 (N'Quản lý Việc', NULL, 'dulieuchamcongcontroller', 9),
 (N'Quản lý Việc', NULL, 'phancongduancontroller', 10),
 -- Quản lý dự án › 05 Báo cáo & Thống kê
 (N'Quản lý dự án', N'05. Báo cáo & Thống kê', 'quanlyduan_baocaothongkecontroller', 1),
 (N'Quản lý dự án', N'05. Báo cáo & Thống kê', 'thongkesogiocongtheoduancontroller', 2),
 (N'Quản lý dự án', N'05. Báo cáo & Thống kê', 'sogiocongnhanviensovoiduancontroller', 3),
 (N'Quản lý dự án', N'05. Báo cáo & Thống kê', 'thongkevieccontroller', 4),
 (N'Quản lý dự án', N'05. Báo cáo & Thống kê', 'thongkebaocaocongvieccanhancontroller', 5),
 -- Quản lý Nhân sự › 03 Chấm công – Thu nhập (gộp Lương – Phụ cấp)
 (N'Quản lý Nhân sự', N'03. Chấm công – Thu nhập', 'luong_tongthunhapcontroller', 1),
 (N'Quản lý Nhân sự', N'03. Chấm công – Thu nhập', 'phieuinluongcontroller', 11),
 (N'Quản lý Nhân sự', N'03. Chấm công – Thu nhập', 'pcxangxecontroller', 12),
 (N'Quản lý Nhân sự', N'03. Chấm công – Thu nhập', 'pckhaccontroller', 13),
 (N'Quản lý Nhân sự', N'03. Chấm công – Thu nhập', 'pccomtruacontroller', 14),
 (N'Quản lý Nhân sự', N'03. Chấm công – Thu nhập', 'payrollallowancecontroller', 15),
 (N'Quản lý Nhân sự', N'03. Chấm công – Thu nhập', 'nguoiduyetluongcontroller', 16),
 (N'Quản lý Nhân sự', N'03. Chấm công – Thu nhập', 'payrollconfigcontroller', 17),
 -- Quản lý Nhân sự › 05 Báo cáo – Thống kê
 (N'Quản lý Nhân sự', N'05. Báo cáo – Thống kê', 'thongkesogiocongcontroller', 1),
 (N'Quản lý Nhân sự', N'05. Báo cáo – Thống kê', 'bangchamcongtheogiocontroller', 2),
 (N'Quản lý Nhân sự', N'05. Báo cáo – Thống kê', 'thongkecongviecotcontroller', 3),
 (N'Quản lý Nhân sự', N'05. Báo cáo – Thống kê', 'baocaonhansucongvieccontroller', 4),
 -- Quản lý Tài chính
 (N'Quản lý Tài chính', N'01. Tổng quan', 'dashboardtaichinhcontroller', 1),
 (N'Quản lý Tài chính', N'02. Kế hoạch tài chính', 'kehoachchiphicontroller', 1),
 (N'Quản lý Tài chính', N'02. Kế hoạch tài chính', 'chiphiduancontroller', 2),
 (N'Quản lý Tài chính', N'02. Kế hoạch tài chính', 'ghinhanchiphithucteduancontroller', 3),
 (N'Quản lý Tài chính', N'03. Thu – Chi', 'quanlythucontroller', 1),
 (N'Quản lý Tài chính', N'03. Thu – Chi', 'quanlythu_theodoithucontroller', 2),
 (N'Quản lý Tài chính', N'03. Thu – Chi', 'quanlychicontroller', 3),
 (N'Quản lý Tài chính', N'03. Thu – Chi', 'quanlytamungcontroller', 4),
 (N'Quản lý Tài chính', N'03. Thu – Chi', 'quanlythanhtoantamungcontroller', 5),
 (N'Quản lý Tài chính', N'03. Thu – Chi', 'quanlydenghithanhtoancontroller', 6),
 (N'Quản lý Tài chính', N'03. Thu – Chi', 'quanlychungtucontroller', 7),
 -- «Bảng tổng hợp lợi nhuận» là lợi nhuận bán hàng → về Quản lý bán hàng
 (N'Quản lý bán hàng', NULL, 'thongkeloinhuanbanhangcontroller', 7),
 -- Quản lý Tài sản
 (N'Quản lý Tài sản', N'01. Tổng quan', 'taisancanxulycontroller', 1),
 (N'Quản lý Tài sản', N'02. Danh mục tài sản', 'thongtintaisancontroller', 1),
 (N'Quản lý Tài sản', N'02. Danh mục tài sản', 'taisandangquanlycontroller', 2),
 (N'Quản lý Tài sản', N'02. Danh mục tài sản', 'thongtintaisan_khauhaocontroller', 3),
 (N'Quản lý Tài sản', N'03. Mua sắm – Cấp phát', 'thongtintaisan_muagiaocontroller', 1),
 (N'Quản lý Tài sản', N'03. Mua sắm – Cấp phát', 'thongtintaisan_giaonhanxecontroller', 2),
 (N'Quản lý Tài sản', N'04. Bảo trì – Kiểm kê', 'thongtintaisan_baotricontroller', 1),
 -- Quản trị hệ thống
 (N'Quản trị hệ thống', N'01. Cơ cấu tổ chức', 'donvicontroller', 1),
 (N'Quản trị hệ thống', N'01. Cơ cấu tổ chức', 'phongbancontroller', 2),
 (N'Quản trị hệ thống', N'01. Cơ cấu tổ chức', 'chucvucontroller', 3),
 (N'Quản trị hệ thống', N'01. Cơ cấu tổ chức', 'chucdanhcontroller', 4),
 (N'Quản trị hệ thống', N'01. Cơ cấu tổ chức', 'nhomchucdanhcontroller', 5),
 (N'Quản trị hệ thống', N'02. Tài khoản – Phân quyền', 'vaitrocontroller', 1),
 (N'Quản trị hệ thống', N'02. Tài khoản – Phân quyền', 'loaitaikhoancontroller', 2),
 (N'Quản trị hệ thống', N'02. Tài khoản – Phân quyền', 'taikhoancontroller', 3),
 (N'Quản trị hệ thống', N'04. Cấu hình hệ thống', 'cauhinhhethongcontroller', 1),
 (N'Quản trị hệ thống', N'05. Nhật ký – Bảo mật', 'nhatkycontroller', 1),
 (N'Quản trị hệ thống', N'05. Nhật ký – Bảo mật', 'nhatky_theodoisudungcontroller', 2),
 (N'Quản trị hệ thống', N'05. Nhật ký – Bảo mật', 'caidatbaomatcontroller', 3);

DECLARE @dich TABLE (ControllerName VARCHAR(200), NhomId UNIQUEIDENTIFIER, Sort INT NULL);
INSERT @dich
SELECT x.ControllerName, ISNULL(c.Id, p.Id), x.Sort
FROM @muc x
JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.TenGoi = x.Goc AND p.ParentId IS NULL
LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN c ON c.ParentId = p.Id AND c.TenGoi = x.Con
WHERE x.Con IS NULL OR c.Id IS NOT NULL;

UPDATE m SET NhomQuyenId = d.NhomId, Sort = ISNULL(d.Sort, m.Sort)
FROM dbo.SYS_MENU m JOIN @dich d ON d.ControllerName = m.ControllerName
WHERE ISNULL(m.NhomQuyenId, '00000000-0000-0000-0000-000000000000') <> d.NhomId OR ISNULL(m.Sort, -1) <> ISNULL(d.Sort, m.Sort);
DECLARE @soChuyen INT = @@ROWCOUNT;

/* ---------- 7. Nhóm con đã rỗng hẳn → tắt (không xoá) ---------- */
UPDATE c SET IsActived = 0
FROM dbo.PHANQUYEN_NHOMQUYEN c
JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.Id = c.ParentId
WHERE ((p.TenGoi = N'Quản lý dự án' AND c.TenGoi = N'05. Chi phí dự án')
    OR (p.TenGoi = N'Quản lý Nhân sự' AND c.TenGoi = N'04. Lương – Phụ cấp'))
  AND ISNULL(c.IsActived, 1) = 1
  AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU m WHERE m.NhomQuyenId = c.Id);

COMMIT;

SELECT MenuThem = @soMenu, PhanQuyenThem = @soPq, MucChuyen = @soChuyen;
GO

/* ===================== PHỤC HỒI (chạy tay khi cần) =====================
BEGIN TRAN;
  DELETE dbo.PHANQUYEN WHERE ControllerName IN ('xulycongviec_menugiaovieccontroller','xulycongviec_menubaocaonhanhcontroller','dashboardcongviec_menuchotkycontroller',
      'quanlyduan_baocaothongkecontroller','thongtintaisan_baotricontroller','thongtintaisan_khauhaocontroller')
    AND NOT EXISTS (SELECT 1 FROM dbo._bk_SYS_MENU_thietke_20261211 b WHERE b.ControllerName = dbo.PHANQUYEN.ControllerName);
  DELETE m FROM dbo.SYS_MENU m WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_SYS_MENU_thietke_20261211 b WHERE b.ControllerName = m.ControllerName)
    AND m.ControllerName IN ('xulycongviec_menugiaovieccontroller','xulycongviec_menubaocaonhanhcontroller','dashboardcongviec_menuchotkycontroller',
      'quanlyduan_baocaothongkecontroller','thongtintaisan_baotricontroller','thongtintaisan_khauhaocontroller');
  UPDATE m SET NhomQuyenId = b.NhomQuyenId, Sort = b.Sort, TenGoi = b.TenGoi FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_thietke_20261211 b ON b.ControllerName = m.ControllerName;
  UPDATE g SET TenGoi = b.TenGoi, Sort = b.Sort, IsActived = b.IsActived, ParentId = b.ParentId FROM dbo.PHANQUYEN_NHOMQUYEN g JOIN dbo._bk_NHOMQUYEN_thietke_20261211 b ON b.Id = g.Id;
  DELETE g FROM dbo.PHANQUYEN_NHOMQUYEN g WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_NHOMQUYEN_thietke_20261211 b WHERE b.Id = g.Id)
     AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU m WHERE m.NhomQuyenId = g.Id);
COMMIT;
*/
