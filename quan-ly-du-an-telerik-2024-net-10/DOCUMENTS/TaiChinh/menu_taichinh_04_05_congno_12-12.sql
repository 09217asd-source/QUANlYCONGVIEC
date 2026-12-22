/* =====================================================================================================
   MENU «Quản lý Tài chính» bổ sung theo «Mô tả smartbee» (hình cây Tài chính) — 12/12/2026
   Chủ dự án 12/12: «xây dựng làm tiếp các màn hình còn lại phù hợp với mô tả của nó và bổ sung thêm chức năng vào các nhóm chức năng theo mô tả».
   Chỉ THÊM 3 mục mới (không chuyển / ẩn / đổi tên mục sẵn có):
     · 03. Thu – Chi           › «Công nợ»                            → /ChiPhiDuAn/CongNo (chuyển tới sheet Công nợ của Tài chính › Điều hành)
     · 04. Lợi nhuận – Phân phối › «Lợi nhuận – Phân phối» (đứng đầu) → /ChiPhiDuAn/LoiNhuanPhanPhoi (màn mới 4.4)
     · 05. Báo cáo – Thống kê  › «Tổng hợp – Đối chiếu – Quyết toán»  → /ChiPhiDuAn/TongHopTaiChinh (màn mới 4.5)
   PHANQUYEN: chép quyền Xem của «Tổng quan» tài chính (dashboardtaichinhcontroller) — cùng người thấy, KHÔNG quyền mới. Số liệu trong màn BE vẫn kiểm
   (Xem Bảng lương, mucXem ≥ 2) như Tổng quan. hienltt có QUYEN_TOAN_MENU → tự thấy.
   Idempotent (nhóm con nhận theo tên dưới gốc «Quản lý Tài chính»). Phục hồi: khối cuối tệp.
   ĐÃ CHẠY: DEV ✓ 12/12 (3 mục + 3 quyền Xem; chạy lại không trùng) · PROD ✓ 12/12 (3 mục, mỗi mục 10 vai trò Xem = Tổng quan tài chính)
   ===================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @goc UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Quản lý Tài chính' AND ParentId IS NULL);
IF @goc IS NULL THROW 51000, N'Không thấy nhóm gốc «Quản lý Tài chính»', 1;

DECLARE @moi TABLE (C VARCHAR(200), Action VARCHAR(100), Ten NVARCHAR(200), Nhom NVARCHAR(200), Sort INT);
INSERT @moi VALUES
 ('chiphiduan_congnocontroller',           'congno',           N'Công nợ',                            N'03. Thu – Chi',             8),
 ('chiphiduan_loinhuanphanphoicontroller', 'loinhuanphanphoi', N'Lợi nhuận – Phân phối',              N'04. Lợi nhuận – Phân phối', 0),
 ('chiphiduan_tonghoptaichinhcontroller',  'tonghoptaichinh',  N'Tổng hợp – Đối chiếu – Quyết toán',  N'05. Báo cáo – Thống kê',    0);

IF EXISTS (SELECT 1 FROM @moi d WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN c WHERE c.ParentId = @goc AND c.TenGoi = d.Nhom))
    THROW 51001, N'Thiếu nhóm con 03 / 04 / 05 dưới «Quản lý Tài chính» — chạy menu_theo_thietke_11-12.sql trước', 1;

INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT d.C, 'chiphiduan', d.Action, d.Ten, c.Id, d.Sort, 1, 0, 0, 0, 0, 0, 1, 1
FROM @moi d JOIN dbo.PHANQUYEN_NHOMQUYEN c ON c.ParentId = @goc AND c.TenGoi = d.Nhom
WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = d.C);
PRINT N'Thêm mục menu: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));

INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), q.VaiTroId, d.C, 1, 0, 0, 0, 0, 0
FROM dbo.PHANQUYEN q CROSS JOIN @moi d
WHERE q.ControllerName = 'dashboardtaichinhcontroller' AND q.IsXem = 1
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.ControllerName = d.C AND x.VaiTroId = q.VaiTroId);
PRINT N'Chép quyền Xem: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
COMMIT;
GO
/* ---- PHỤC HỒI ----
BEGIN TRAN;
DELETE FROM dbo.PHANQUYEN WHERE ControllerName IN ('chiphiduan_congnocontroller', 'chiphiduan_loinhuanphanphoicontroller', 'chiphiduan_tonghoptaichinhcontroller');
DELETE FROM dbo.SYS_MENU  WHERE ControllerName IN ('chiphiduan_congnocontroller', 'chiphiduan_loinhuanphanphoicontroller', 'chiphiduan_tonghoptaichinhcontroller');
COMMIT;
*/
