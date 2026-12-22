/* =====================================================================================================================
   ĐỔI TÊN NHÓM MENU «Số hóa - Chỉnh lý» (PROD) / «Chỉnh lí» (DEV) → «Chấm công – Sản lượng dự án» (07/12/2026)
   Chủ dự án: «Nhóm menu Số hoá - Chỉnh lý: bản chất là chức năng Quản lý chấm công, sản lượng triển khai kế hoạch dự án —
              hãy cập nhật lại tên cho đúng yêu cầu (kể cả các chức năng bên trong)».
   Chỉ đổi CHỮ HIỂN THỊ (SYS_MENU.TenGoi, PHANQUYEN_NHOMQUYEN.TenGoi) — không đổi controller, quyền, đường dẫn.
     Thiết lập công việc Dự Án      → Công việc dự án & quy đổi
     Cấu hình nhân sự Dự Án         → Nhân lực dự án & phân bổ
     Chấm công nhân sự / Chấm công  → Chấm công sản lượng
     Dữ liệu chấm công lao động     → (giữ — đã đổi 06/12, doiten-chamcong-laodong-0612)
     Bảng công nhân sự / Bảng công  → Bảng công dự án
     Bảng lương                     → Bảng tiền công sản lượng
   Sao lưu tên cũ vào _bk_SYS_MENU_TenGoi_20261207 / _bk_NHOMQUYEN_TenGoi_20261207 (một lần). PHỤC HỒI: khối cuối tệp.
   Đã chạy: DEV 07/12 · PROD 07/12/2026 (chủ dự án «Chạy PROD»; tên cũ sao lưu _bk_SYS_MENU_TenGoi_20261207 + _bk_NHOMQUYEN_TenGoi_20261207)
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @nhom UNIQUEIDENTIFIER = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'chamcongnhansuchinhlycontroller');
DECLARE @d TABLE (C VARCHAR(256) PRIMARY KEY, Ten NVARCHAR(200));
INSERT @d VALUES ('congvieccontroller', N'Công việc dự án & quy đổi'), ('nhansuchinhlycontroller', N'Nhân lực dự án & phân bổ'),
                 ('chamcongnhansuchinhlycontroller', N'Chấm công sản lượng'), ('bangcongcontroller', N'Bảng công dự án'),
                 ('bangluongchinhlycontroller', N'Bảng tiền công sản lượng');
IF OBJECT_ID('dbo._bk_SYS_MENU_TenGoi_20261207', 'U') IS NULL
    SELECT M.ControllerName, M.TenGoi, GETDATE() LucSaoLuu INTO dbo._bk_SYS_MENU_TenGoi_20261207 FROM dbo.SYS_MENU M JOIN @d D ON D.C = M.ControllerName;
IF OBJECT_ID('dbo._bk_NHOMQUYEN_TenGoi_20261207', 'U') IS NULL
    SELECT Id, TenGoi, GETDATE() LucSaoLuu INTO dbo._bk_NHOMQUYEN_TenGoi_20261207 FROM dbo.PHANQUYEN_NHOMQUYEN WHERE Id = @nhom;
BEGIN TRAN;
    UPDATE M SET TenGoi = D.Ten FROM dbo.SYS_MENU M JOIN @d D ON D.C = M.ControllerName WHERE M.TenGoi <> D.Ten;
    UPDATE dbo.PHANQUYEN_NHOMQUYEN SET TenGoi = N'Chấm công – Sản lượng dự án' WHERE Id = @nhom AND TenGoi <> N'Chấm công – Sản lượng dự án';
COMMIT;
SELECT N.TenGoi Nhom, M.TenGoi, M.ControllerName, M.Sort FROM dbo.SYS_MENU M JOIN dbo.PHANQUYEN_NHOMQUYEN N ON N.Id = M.NhomQuyenId WHERE M.NhomQuyenId = @nhom ORDER BY M.Sort;
/* PHỤC HỒI:
UPDATE M SET TenGoi = B.TenGoi FROM dbo.SYS_MENU M JOIN dbo._bk_SYS_MENU_TenGoi_20261207 B ON B.ControllerName = M.ControllerName;
UPDATE N SET TenGoi = B.TenGoi FROM dbo.PHANQUYEN_NHOMQUYEN N JOIN dbo._bk_NHOMQUYEN_TenGoi_20261207 B ON B.Id = N.Id;
*/
