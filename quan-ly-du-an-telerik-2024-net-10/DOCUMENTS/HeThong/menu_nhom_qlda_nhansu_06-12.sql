/* menu_nhom_qlda_nhansu_06-12.sql — Menu trái «Quản lý dự án» và «Quản lý nhân sự» chia 5 nhóm (06/12/2026)
   Nguồn: Google Sheet «fixx smartbee» (gid 253017925) + «Nghiep vu cap nhat.md» mục 2.1 / 3.1.
     Quản lý nhân sự: 01 Tổng quan nhân sự · 02 Thông tin nhân sự · 03 Chấm công – Thu nhập · 04 Khen thưởng – Kỷ luật · 05 Báo cáo – Thống kê
     Quản lý dự án  : 01 Tổng quan · 02 Thông tin dự án · 03 Cơ hội & Báo giá · 04 Kho lưu trữ hồ sơ · 05 Báo cáo & Thống kê
   Cách làm: ĐÚNG cơ chế sẵn có của /NhomQuyen + /Menu › «Bố cục menu» — nhóm con = PHANQUYEN_NHOMQUYEN có ParentId
   (menu cũ LeftMenu/Default.cshtml và menu mới sb-khung.js dungCay đều hiện nhóm con); chỉ đổi SYS_MENU.NhomQuyenId
   của các mục ĐANG nằm trực tiếp trong nhóm gốc. Quyền xem vẫn theo PHANQUYEN × ControllerName → KHÔNG đổi quyền.
   Không đổi tên mục, không tạo mục/quyền mới. Nhóm con không có mục nào thì không hiện (LeftMenu CoHien).
   Mục khác nằm ở nhóm khác (Thống kê, Tài chính, Danh mục…) giữ nguyên chỗ; ceo kéo thả thêm ở /Menu#bo-cuc.
   Idempotent: chạy lại không tạo trùng (nhóm con nhận theo ParentId + TenGoi).
   Sao lưu: _bk_menu_nhom_20261206 (ControllerName, NhomQuyenId cũ) — khối PHỤC HỒI ở cuối tệp.
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 theo lệnh «Chạy PROD cả 4» của chủ dự án (md5 DEV = PROD); 06/12 tối thêm «Thống kê dự án» → 05 Báo cáo & Thống kê, chạy lại DEV (không có mục) + PROD.
   Ghi chú DEV ≠ PROD: menu DEV khác PROD (DEV không có nhóm gốc «Quản lý dự án») → trên DEV chỉ phần Nhân sự có tác dụng.
*/
SET XACT_ABORT ON;
BEGIN TRAN;

IF OBJECT_ID('dbo._bk_menu_nhom_20261206') IS NULL
    SELECT ControllerName, NhomQuyenId, NgaySaoLuu = GETDATE() INTO dbo._bk_menu_nhom_20261206 FROM dbo.SYS_MENU;

DECLARE @nhom TABLE (Goc NVARCHAR(200), Ten NVARCHAR(200), Sort INT, Icon VARCHAR(100));
INSERT @nhom VALUES
 (N'Quản lý nhân sự', N'01. Tổng quan nhân sự',   1, 'fa-chart-pie'),
 (N'Quản lý nhân sự', N'02. Thông tin nhân sự',   2, 'fa-id-card'),
 (N'Quản lý nhân sự', N'03. Chấm công – Thu nhập', 3, 'fa-user-clock'),
 (N'Quản lý nhân sự', N'04. Khen thưởng – Kỷ luật', 4, 'fa-award'),
 (N'Quản lý nhân sự', N'05. Báo cáo – Thống kê',  5, 'fa-chart-bar'),
 (N'Quản lý dự án',   N'01. Tổng quan',            1, 'fa-th-large'),
 (N'Quản lý dự án',   N'02. Thông tin dự án',      2, 'fa-folder-open'),
 (N'Quản lý dự án',   N'03. Cơ hội & Báo giá',     3, 'fa-handshake'),
 (N'Quản lý dự án',   N'04. Kho lưu trữ hồ sơ',    4, 'fa-archive'),
 (N'Quản lý dự án',   N'05. Báo cáo & Thống kê',   5, 'fa-chart-line');

DECLARE @muc TABLE (Goc NVARCHAR(200), Ten NVARCHAR(200), ControllerName VARCHAR(200));
INSERT @muc VALUES
 -- Nhân sự
 (N'Quản lý nhân sự', N'01. Tổng quan nhân sự',    'dashboardnhansucontroller'),
 (N'Quản lý nhân sự', N'01. Tổng quan nhân sự',    'vitrivieclamcontroller'),
 (N'Quản lý nhân sự', N'02. Thông tin nhân sự',    'thongtinnhansucontroller'),
 (N'Quản lý nhân sự', N'03. Chấm công – Thu nhập', 'dulieuchamcongcontroller'),
 (N'Quản lý nhân sự', N'03. Chấm công – Thu nhập', 'chamcongtaihientruongcontroller'),
 (N'Quản lý nhân sự', N'03. Chấm công – Thu nhập', 'quanlychamcongcontroller'),
 (N'Quản lý nhân sự', N'03. Chấm công – Thu nhập', 'lamviectainhacontroller'),
 (N'Quản lý nhân sự', N'03. Chấm công – Thu nhập', 'dangkylichcongtaccontroller'),
 (N'Quản lý nhân sự', N'03. Chấm công – Thu nhập', 'nghiphepcontroller'),
 (N'Quản lý nhân sự', N'03. Chấm công – Thu nhập', 'lienthongmaychamcongcontroller'),
 (N'Quản lý nhân sự', N'03. Chấm công – Thu nhập', 'phieuinluongcontroller'),
 (N'Quản lý nhân sự', N'03. Chấm công – Thu nhập', 'payrollallowancecontroller'),
 (N'Quản lý nhân sự', N'03. Chấm công – Thu nhập', 'pcxangxecontroller'),
 (N'Quản lý nhân sự', N'03. Chấm công – Thu nhập', 'pckhaccontroller'),
 (N'Quản lý nhân sự', N'03. Chấm công – Thu nhập', 'pccomtruacontroller'),
 (N'Quản lý nhân sự', N'03. Chấm công – Thu nhập', 'nguoiduyetluongcontroller'),
 (N'Quản lý nhân sự', N'03. Chấm công – Thu nhập', 'payrollconfigcontroller'),
 (N'Quản lý nhân sự', N'04. Khen thưởng – Kỷ luật', 'khenthuongkyluatcontroller'),
 (N'Quản lý nhân sự', N'04. Khen thưởng – Kỷ luật', 'quyetdinhdaotaoboiduongcontroller'),
 -- Dự án
 (N'Quản lý dự án', N'01. Tổng quan',          'dashboardduancontroller'),
 (N'Quản lý dự án', N'02. Thông tin dự án',    'quanlyduancontroller'),
 (N'Quản lý dự án', N'02. Thông tin dự án',    'quanlyduan_quahancontroller'),
 (N'Quản lý dự án', N'02. Thông tin dự án',    'cayduancontroller'),
 (N'Quản lý dự án', N'02. Thông tin dự án',    'tiendoduancontroller'),
 (N'Quản lý dự án', N'02. Thông tin dự án',    'theodoiduancontroller'),
 (N'Quản lý dự án', N'03. Cơ hội & Báo giá',   'quanlyduan_cohoicontroller'),
 (N'Quản lý dự án', N'03. Cơ hội & Báo giá',   'chudautucontroller'),
 (N'Quản lý dự án', N'04. Kho lưu trữ hồ sơ',  'hosoduancontroller'),
 (N'Quản lý dự án', N'04. Kho lưu trữ hồ sơ',  'hosomaucontroller'),
 (N'Quản lý dự án', N'05. Báo cáo & Thống kê', 'thongkeduancontroller');   -- 06/12 tối: chủ dự án «Chuyển Thống kê dự án vào nhóm 05 trên PROD»

-- 1) Nhóm con (chỉ dưới nhóm GỐC có ParentId NULL; «Danh mục › Quản lý nhân sự» không bị đụng)
INSERT dbo.PHANQUYEN_NHOMQUYEN (Id, TenGoi, Sort, Icon, IsActived, ParentId)
SELECT NEWID(), n.Ten, n.Sort, n.Icon, 1, g.Id
FROM @nhom n
JOIN dbo.PHANQUYEN_NHOMQUYEN g ON g.TenGoi = n.Goc AND g.ParentId IS NULL AND g.IsActived = 1
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN c WHERE c.ParentId = g.Id AND c.TenGoi = n.Ten);

-- 2) Chuyển mục đang nằm TRỰC TIẾP trong nhóm gốc vào nhóm con
UPDATE sm SET sm.NhomQuyenId = c.Id
FROM dbo.SYS_MENU sm
JOIN @muc m ON m.ControllerName = sm.ControllerName
JOIN dbo.PHANQUYEN_NHOMQUYEN g ON g.TenGoi = m.Goc AND g.ParentId IS NULL AND g.IsActived = 1 AND sm.NhomQuyenId = g.Id
JOIN dbo.PHANQUYEN_NHOMQUYEN c ON c.ParentId = g.Id AND c.TenGoi = m.Ten;

COMMIT;
GO

/* ===== PHỤC HỒI =====
UPDATE sm SET sm.NhomQuyenId = b.NhomQuyenId
FROM dbo.SYS_MENU sm JOIN dbo._bk_menu_nhom_20261206 b ON b.ControllerName = sm.ControllerName
WHERE sm.NhomQuyenId <> b.NhomQuyenId;
DELETE c FROM dbo.PHANQUYEN_NHOMQUYEN c JOIN dbo.PHANQUYEN_NHOMQUYEN g ON g.Id = c.ParentId AND g.ParentId IS NULL
WHERE g.TenGoi IN (N'Quản lý nhân sự', N'Quản lý dự án') AND c.TenGoi LIKE N'0[1-5]. %'
  AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU s WHERE s.NhomQuyenId = c.Id);
*/
