/* menu_gomnhom_khoahoc_07-12.sql — GOM NHÓM MENU TRÁI THEO NGHIỆP VỤ (07/12/2026)
   Chủ dự án: «Hãy gom nhóm lại cho khoa học ý nghĩa các chức năng để gom nhóm lại, tránh quá nhiều chức năng lẫn lộn,
   hãy sửa lại dữ liệu PROD cho tôi» + nguyên tắc «ít thao tác nhất, nhanh nhất … quản lý dễ dàng».
   Cơ chế: y như menu_nhom_qlda_nhansu_06-12.sql — CHỈ đổi SYS_MENU.NhomQuyenId / Sort và nhóm PHANQUYEN_NHOMQUYEN
   (tên, thứ tự, nhóm con mới). Quyền = PHANQUYEN × ControllerName → KHÔNG đổi quyền ai; không đổi tên mục, không xoá mục.
   Nhóm rỗng tự ẩn (LeftMenu CoHien / sb-khung dungCay).

   BỐ CỤC MỚI (gốc theo thứ tự):
     1 Công việc            : Tổng quan · Danh sách công việc · Xử lý nhanh · Việc chốt cuối tháng · Thống kê việc · Thống kê cá nhân
     2 Quản lý dự án        : 01 Tổng quan · 02 Thông tin dự án (+ Lập kế hoạch dự án, + Phân công dự án) · 03 Cơ hội & Báo giá
                              · 04 Kho lưu trữ hồ sơ · 05 Chi phí dự án (MỚI: Quản lý chi phí dự án, Kế hoạch chi phí, Ghi nhận chi phí thực tế)
                              · 06 Báo cáo & Thống kê (giờ công theo dự án, giờ công NV so với dự án)
     3 Chấm công – Sản lượng dự án (giữ nguyên)
     4 Tài chính            : Tổng quan · tạm ứng · TT tạm ứng · ĐNTT · chứng từ · thu · theo dõi thu · chi · Thống kê quản lý chi
     5 Quản lý nhân sự      : 01 Tổng quan · 02 Thông tin · 03 Chấm công – Ngày công (+ Quản lý ngày công từ Tài chính)
                              · 04 Lương – Phụ cấp (MỚI: phiếu lương, phụ cấp…) · 05 Khen thưởng – Kỷ luật · 06 Báo cáo – Thống kê
                              (giờ công NV, giờ ra/vào, OT, báo cáo nhân sự công việc)
     6 Quản lý tài sản · 7 Quản lý văn bản · 8 Quản lý bán hàng · 90 Danh mục · 999 Hệ thống
   Gốc «Thống kê», «Lập Kế hoạch», «Nghiệp vụ»: dồn hết mục đi → còn rỗng thì IsActived = 0 (không xoá).

   Idempotent (nhận nhóm theo tên cũ HOẶC tên mới; chạy lại không tạo trùng). DEV ≠ PROD (DEV thiếu nhiều mục) → mục không có thì bỏ qua.
   Sao lưu: _bk_SYS_MENU_gomnhom_20261207 + _bk_NHOMQUYEN_gomnhom_20261207 — khối PHỤC HỒI ở cuối tệp.
   Đã chạy: DEV 07/12/2026 (DEV thiếu gốc «Quản lý dự án» → chỉ phần Công việc / Tài chính / Nhân sự có tác dụng) · PROD 07/12/2026 (chủ dự án «sửa lại dữ liệu PROD cho tôi»): 142 mục giữ nguyên, PHANQUYEN không đổi, tắt 3 gốc rỗng Thống kê / Lập Kế hoạch / Nghiệp vụ
*/
SET XACT_ABORT ON;
BEGIN TRAN;

IF OBJECT_ID('dbo._bk_SYS_MENU_gomnhom_20261207') IS NULL
    SELECT ControllerName, NhomQuyenId, Sort, NgaySaoLuu = GETDATE() INTO dbo._bk_SYS_MENU_gomnhom_20261207 FROM dbo.SYS_MENU;
IF OBJECT_ID('dbo._bk_NHOMQUYEN_gomnhom_20261207') IS NULL
    SELECT *, NgaySaoLuu = GETDATE() INTO dbo._bk_NHOMQUYEN_gomnhom_20261207 FROM dbo.PHANQUYEN_NHOMQUYEN;

/* ---------- 1. Nhóm gốc: thứ tự ---------- */
DECLARE @goc TABLE (Ten NVARCHAR(200), Sort INT);
INSERT @goc VALUES (N'Công việc',1),(N'Quản lý dự án',2),(N'Chấm công – Sản lượng dự án',3),(N'Tài chính',4),(N'Quản lý nhân sự',5),
                   (N'Quản lý tài sản',6),(N'Quản lý văn bản',7),(N'Quản lý bán hàng',8),(N'Danh mục',90),(N'Hệ thống',999);
UPDATE g SET Sort = x.Sort FROM dbo.PHANQUYEN_NHOMQUYEN g JOIN @goc x ON x.Ten = g.TenGoi WHERE g.ParentId IS NULL AND ISNULL(g.Sort,-1) <> x.Sort;

/* ---------- 2. Nhóm con: đổi tên / thứ tự, tạo mới ---------- */
DECLARE @con TABLE (Goc NVARCHAR(200), TenCu NVARCHAR(200), Ten NVARCHAR(200), Sort INT, Icon VARCHAR(100));
INSERT @con VALUES
 (N'Quản lý dự án',   N'01. Tổng quan',             N'01. Tổng quan',             1, 'fa-th-large'),
 (N'Quản lý dự án',   N'02. Thông tin dự án',       N'02. Thông tin dự án',       2, 'fa-folder-open'),
 (N'Quản lý dự án',   N'03. Cơ hội & Báo giá',      N'03. Cơ hội & Báo giá',      3, 'fa-handshake'),
 (N'Quản lý dự án',   N'04. Kho lưu trữ hồ sơ',     N'04. Kho lưu trữ hồ sơ',     4, 'fa-archive'),
 (N'Quản lý dự án',   N'05. Chi phí dự án',         N'05. Chi phí dự án',         5, 'fa-coins'),
 (N'Quản lý dự án',   N'05. Báo cáo & Thống kê',    N'06. Báo cáo & Thống kê',    6, 'fa-chart-line'),
 (N'Quản lý nhân sự', N'01. Tổng quan nhân sự',     N'01. Tổng quan nhân sự',     1, 'fa-chart-pie'),
 (N'Quản lý nhân sự', N'02. Thông tin nhân sự',     N'02. Thông tin nhân sự',     2, 'fa-id-card'),
 (N'Quản lý nhân sự', N'03. Chấm công – Thu nhập',  N'03. Chấm công – Ngày công', 3, 'fa-user-clock'),
 (N'Quản lý nhân sự', N'04. Lương – Phụ cấp',       N'04. Lương – Phụ cấp',       4, 'fa-money-check-alt'),
 (N'Quản lý nhân sự', N'04. Khen thưởng – Kỷ luật', N'05. Khen thưởng – Kỷ luật', 5, 'fa-award'),
 (N'Quản lý nhân sự', N'05. Báo cáo – Thống kê',    N'06. Báo cáo – Thống kê',    6, 'fa-chart-bar');

-- đổi tên + thứ tự nhóm con đang có (theo tên cũ hoặc tên mới)
UPDATE c SET TenGoi = x.Ten, Sort = x.Sort
FROM dbo.PHANQUYEN_NHOMQUYEN c
JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.Id = c.ParentId AND p.ParentId IS NULL
JOIN @con x ON x.Goc = p.TenGoi AND c.TenGoi IN (x.TenCu, x.Ten)
WHERE (c.TenGoi <> x.Ten OR ISNULL(c.Sort,-1) <> x.Sort)
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN d WHERE d.ParentId = c.ParentId AND d.TenGoi = x.Ten AND d.Id <> c.Id);
-- tạo nhóm con còn thiếu (chỉ khi có nhóm gốc)
INSERT dbo.PHANQUYEN_NHOMQUYEN (Id, TenGoi, Sort, Icon, IsActived, ParentId)
SELECT NEWID(), x.Ten, x.Sort, x.Icon, 1, p.Id
FROM @con x JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.TenGoi = x.Goc AND p.ParentId IS NULL
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN c WHERE c.ParentId = p.Id AND c.TenGoi IN (x.Ten, x.TenCu));

/* ---------- 3. Mục → nhóm (theo ControllerName; mục không có thì bỏ qua) ---------- */
DECLARE @muc TABLE (Goc NVARCHAR(200), Con NVARCHAR(200) NULL, ControllerName VARCHAR(200), Sort INT NULL);
INSERT @muc VALUES
 -- Công việc (gốc)
 (N'Công việc', NULL, 'dashboardcongvieccontroller', 1),
 (N'Công việc', NULL, 'quanlycongvieccontroller', 2),
 (N'Công việc', NULL, 'xulycongvieccontroller', 3),
 (N'Công việc', NULL, 'quanlycongviec_vieccuoithangcontroller', 4),
 (N'Công việc', NULL, 'thongkevieccontroller', 5),
 (N'Công việc', NULL, 'thongkebaocaocongvieccanhancontroller', 6),
 (N'Công việc', NULL, 'thongkebaocaocongvieccanhan', 7),
 -- Quản lý dự án
 (N'Quản lý dự án', N'02. Thông tin dự án', 'kehoachcontroller', 6),
 (N'Quản lý dự án', N'02. Thông tin dự án', 'phancongduancontroller', 7),
 (N'Quản lý dự án', N'05. Chi phí dự án', 'chiphiduancontroller', 1),
 (N'Quản lý dự án', N'05. Chi phí dự án', 'kehoachchiphicontroller', 2),
 (N'Quản lý dự án', N'05. Chi phí dự án', 'ghinhanchiphithucteduancontroller', 3),
 (N'Quản lý dự án', N'06. Báo cáo & Thống kê', 'thongkesogiocongtheoduancontroller', 2),
 (N'Quản lý dự án', N'06. Báo cáo & Thống kê', 'sogiocongnhanviensovoiduancontroller', 3),
 -- Tài chính (gốc)
 (N'Tài chính', NULL, 'thongkequanlychicontroller', 20),
 -- Quản lý nhân sự
 (N'Quản lý nhân sự', N'03. Chấm công – Ngày công', 'nhansungaylamvieccontroller', 8),
 (N'Quản lý nhân sự', N'03. Chấm công – Ngày công', 'nhansungaylamviec', 9),
 (N'Quản lý nhân sự', N'04. Lương – Phụ cấp', 'phieuinluongcontroller', 1),
 (N'Quản lý nhân sự', N'04. Lương – Phụ cấp', 'pcxangxecontroller', 2),
 (N'Quản lý nhân sự', N'04. Lương – Phụ cấp', 'pckhaccontroller', 3),
 (N'Quản lý nhân sự', N'04. Lương – Phụ cấp', 'pccomtruacontroller', 4),
 (N'Quản lý nhân sự', N'04. Lương – Phụ cấp', 'payrollallowancecontroller', 5),
 (N'Quản lý nhân sự', N'04. Lương – Phụ cấp', 'nguoiduyetluongcontroller', 6),
 (N'Quản lý nhân sự', N'04. Lương – Phụ cấp', 'payrollconfigcontroller', 7),
 (N'Quản lý nhân sự', N'06. Báo cáo – Thống kê', 'thongkesogiocongcontroller', 1),
 (N'Quản lý nhân sự', N'06. Báo cáo – Thống kê', 'bangchamcongtheogiocontroller', 2),
 (N'Quản lý nhân sự', N'06. Báo cáo – Thống kê', 'thongkecongviecotcontroller', 3),
 (N'Quản lý nhân sự', N'06. Báo cáo – Thống kê', 'baocaonhansucongvieccontroller', 4),
 (N'Quản lý nhân sự', N'06. Báo cáo – Thống kê', 'thongkebaocaocongvieccontroller', 5);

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

/* ---------- 4. Gốc đã rỗng → tắt (không xoá) ---------- */
UPDATE g SET IsActived = 0
FROM dbo.PHANQUYEN_NHOMQUYEN g
WHERE g.ParentId IS NULL AND g.TenGoi IN (N'Thống kê', N'Lập Kế hoạch', N'Nghiệp vụ') AND ISNULL(g.IsActived, 1) = 1
  AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU m WHERE m.NhomQuyenId = g.Id)
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN c WHERE c.ParentId = g.Id);

COMMIT;
GO

/* ===================== PHỤC HỒI (chạy tay khi cần) =====================
BEGIN TRAN;
UPDATE m SET NhomQuyenId = b.NhomQuyenId, Sort = b.Sort FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_gomnhom_20261207 b ON b.ControllerName = m.ControllerName;
UPDATE g SET TenGoi = b.TenGoi, Sort = b.Sort, IsActived = b.IsActived FROM dbo.PHANQUYEN_NHOMQUYEN g JOIN dbo._bk_NHOMQUYEN_gomnhom_20261207 b ON b.Id = g.Id;
DELETE g FROM dbo.PHANQUYEN_NHOMQUYEN g WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_NHOMQUYEN_gomnhom_20261207 b WHERE b.Id = g.Id)
   AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU m WHERE m.NhomQuyenId = g.Id);
COMMIT;
*/
