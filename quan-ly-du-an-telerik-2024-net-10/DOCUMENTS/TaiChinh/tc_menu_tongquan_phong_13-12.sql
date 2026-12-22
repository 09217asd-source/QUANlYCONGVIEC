/* =====================================================================================================
   MENU «QUẢN LÝ TÀI CHÍNH» (hình 1) + «TỔNG QUAN PHÂN BỔ – PHÒNG MÌNH» cho Trưởng phòng (hình 3) — 13/12/2026
   Chủ dự án duyệt «Làm cả hai» (DOCUMENTS/TaiChinh/DeXuat_MenuTaiChinh_TongQuanPhanBo_13-12.md).
   ĐÃ CHẠY: DEV ✓ 13/12 · PROD ✓ 13/12 (chủ dự án «Chạy PROD»)

   1) Dời 2 chức năng vào đúng mục (QUYỀN KHÔNG ĐỔI — chỉ đổi NhomQuyenId / Sort):
      · «Kế toán · Định mức chi phí dự án» (ketoan_dinhmucchiphicontroller): gốc nhóm Quản lý Tài chính → «02. Kế hoạch tài chính»
      · «Báo cáo – Thống kê tài chính» (thongkequanlychicontroller): nhóm «Thống kê - Báo cáo» → «05. Báo cáo – Thống kê» (Quản lý Tài chính)
      Sao lưu dòng cũ: _bk_SYS_MENU_tcmenu_20261213.
   2) Chức năng mới «Tổng quan phân bổ – phòng mình» (chiphiduan_tongquanphongcontroller → /ChiPhiDuAn/TongQuanPhong), mục «04. Lợi nhuận – Phân phối»,
      chỉ Xem. KHÔNG cấp sẵn cho ai ngoài vai trò «Admin · Toàn quyền» — admin bật cho Trưởng phòng ở /VaiTro (mọi quyền do admin phân công).
      Người có chức năng này: thấy % đạt kế hoạch của công ty (không số tiền), bảng tỷ lệ chia mọi phòng (quy chế công khai), số tiền CHỈ phòng mình
      (phòng = hồ sơ nhân sự của tài khoản). BE tính ở máy chủ (CORE LaiLoDuAnService.TongQuanPhong.cs), không gửi số tiền công ty xuống trình duyệt.
   3) Không thêm quyền / bảng / thủ tục khác. Quyền xem bản Ban Giám đốc = dòng có sẵn «Dashboard tài chính · Tổng quan» (đã đúng 5 người đang thấy) — chỉ code.
   Idempotent. Phục hồi: khối cuối tệp.
   ===================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @Goc UNIQUEIDENTIFIER = (SELECT TOP 1 n.ParentId FROM dbo.SYS_MENU m JOIN dbo.PHANQUYEN_NHOMQUYEN n ON n.Id = m.NhomQuyenId
                                 WHERE m.ControllerName = 'chiphiduan_loinhuanphanphoicontroller');
DECLARE @N02 UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE ParentId = @Goc AND TenGoi LIKE N'02.%');
DECLARE @N04 UNIQUEIDENTIFIER = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'chiphiduan_loinhuanphanphoicontroller');
DECLARE @N05 UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE ParentId = @Goc AND TenGoi LIKE N'05.%');
IF @Goc IS NULL OR @N02 IS NULL OR @N04 IS NULL OR @N05 IS NULL THROW 53901, N'Không tìm thấy nhóm 02 / 04 / 05 của Quản lý Tài chính.', 1;

IF OBJECT_ID('dbo._bk_SYS_MENU_tcmenu_20261213') IS NULL
    SELECT ControllerName, NhomQuyenId, Sort, GETDATE() NgaySaoLuu INTO dbo._bk_SYS_MENU_tcmenu_20261213
    FROM dbo.SYS_MENU WHERE ControllerName IN ('ketoan_dinhmucchiphicontroller', 'thongkequanlychicontroller');

BEGIN TRAN;
UPDATE dbo.SYS_MENU SET NhomQuyenId = @N02, Sort = 8 WHERE ControllerName = 'ketoan_dinhmucchiphicontroller' AND NhomQuyenId <> @N02;
UPDATE dbo.SYS_MENU SET NhomQuyenId = @N05, Sort = 0 WHERE ControllerName = 'thongkequanlychicontroller' AND NhomQuyenId <> @N05;

IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'chiphiduan_tongquanphongcontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('chiphiduan_tongquanphongcontroller', 'chiphiduan', 'tongquanphong', N'Tổng quan phân bổ – phòng mình', @N04, 2, 1, 0, 0, 0, 0, 0, 1, 1);

DECLARE @VtAdmin UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE Ma = 'ADMIN_TOANQUYEN');
IF @VtAdmin IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN WHERE VaiTroId = @VtAdmin AND ControllerName = 'chiphiduan_tongquanphongcontroller')
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    VALUES (NEWID(), @VtAdmin, 'chiphiduan_tongquanphongcontroller', 1, 0, 0, 0, 0, 0);
COMMIT;

SELECT n.TenGoi Nhom, m.ControllerName, m.TenGoi, m.Sort,
       (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.ControllerName = m.ControllerName AND p.IsXem = 1) SoVaiTroXem
FROM dbo.SYS_MENU m JOIN dbo.PHANQUYEN_NHOMQUYEN n ON n.Id = m.NhomQuyenId
WHERE m.ControllerName IN ('ketoan_dinhmucchiphicontroller', 'thongkequanlychicontroller', 'chiphiduan_tongquanphongcontroller');
GO

/* ===================== PHỤC HỒI =====================
UPDATE m SET m.NhomQuyenId = b.NhomQuyenId, m.Sort = b.Sort FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_tcmenu_20261213 b ON b.ControllerName = m.ControllerName;
DELETE FROM dbo.PHANQUYEN      WHERE ControllerName = 'chiphiduan_tongquanphongcontroller';
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'chiphiduan_tongquanphongcontroller';
DELETE FROM dbo.SYS_MENU       WHERE ControllerName = 'chiphiduan_tongquanphongcontroller';
======================================================= */
