/* =====================================================================================================================
   MENU «CHẤM CÔNG – SẢN LƯỢNG DỰ ÁN» › «Thống kê báo cáo chấm công» (09/12/2026)
   Chủ dự án: «trong view chamcongnhansuchinhly: hãy đưa các tab Nhật ký, Tổng quan vào chức năng mới Thống kê báo cáo và đưa vào
   Nhóm Chấm công – sản lượng này luôn».
   · Màn: /ChamCongNhanSuDuAn/ThongKeBaoCao (FE ChamCongNhanSuDuAnController.ThongKeBaoCao.cs + Views/ChamCongNhanSuDuAn/ThongKeBaoCao.cshtml)
     — CẦN DEPLOY FE trước khi bấm mục mới.
   · Theo mẫu menu_chamcong_sanluong_bosung_07-12.sql: SYS_MENU dòng riêng '<controller>_<action>controller' (chỉ để hiện menu)
     + PHANQUYEN chép y quyền Xem màn gốc «chamcongnhansuchinhlycontroller» (ai vào được Chấm công sản lượng thì thấy mục). Không quyền mới.
   · SYS_MENU.Controller giữ 'chamcongnhansuchinhly' như các dòng khác của màn (FE ánh xạ sang /ChamCongNhanSuDuAn — TenControllerMoi).
   · Đặt ngay sau «Chấm công sản lượng» (dời Sort các mục sau +1). Idempotent. Sao lưu Sort: _bk_SYS_MENU_ccsl_tkbc_20261209.
   Đã chạy: DEV 09/12/2026 ✓ · PROD 09/12/2026 ✓ (chủ dự án «Chạy PROD»; 1 mục menu + 11 dòng quyền chép từ màn gốc)
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @nhom UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Chấm công – Sản lượng dự án' AND ISNULL(IsActived, 1) = 1);
IF @nhom IS NULL THROW 50001, N'Không thấy nhóm menu «Chấm công – Sản lượng dự án».', 1;
DECLARE @moi VARCHAR(100) = 'chamcongnhansuchinhly_thongkebaocaocontroller', @goc VARCHAR(100) = 'chamcongnhansuchinhlycontroller';
DECLARE @sortGoc INT = (SELECT TOP 1 Sort FROM dbo.SYS_MENU WHERE ControllerName = @goc AND NhomQuyenId = @nhom);
IF @sortGoc IS NULL THROW 50002, N'Không thấy mục «Chấm công sản lượng» trong nhóm.', 1;

BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_SYS_MENU_ccsl_tkbc_20261209') IS NULL
        SELECT ControllerName, NhomQuyenId, Sort, NgaySaoLuu = GETDATE() INTO dbo._bk_SYS_MENU_ccsl_tkbc_20261209 FROM dbo.SYS_MENU WHERE NhomQuyenId = @nhom;

    DECLARE @soMenu INT = 0;
    IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @moi)
    BEGIN
        UPDATE dbo.SYS_MENU SET Sort = Sort + 1 WHERE NhomQuyenId = @nhom AND Sort > @sortGoc;
        INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
        VALUES (@moi, 'chamcongnhansuchinhly', 'thongkebaocao', N'Thống kê báo cáo chấm công', @nhom, @sortGoc + 1, 1, 0, 0, 0, 0, 0, 1, 1);
        SET @soMenu = @@ROWCOUNT;
    END

    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), q.VaiTroId, @moi, q.IsXem, 0, 0, 0, 0, 0
    FROM dbo.PHANQUYEN q
    WHERE q.ControllerName = @goc AND q.IsXem = 1
      AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.ControllerName = @moi AND x.VaiTroId = q.VaiTroId);
    DECLARE @soPq INT = @@ROWCOUNT;
COMMIT;

SELECT MenuThem = @soMenu, PhanQuyenThem = @soPq;
SELECT m.Sort, m.TenGoi, m.ControllerName, '/' + m.Controller + '/' + m.Action AS Url,
       SoVaiTroThay = (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.ControllerName = m.ControllerName AND p.IsXem = 1)
FROM dbo.SYS_MENU m WHERE m.NhomQuyenId = @nhom AND m.IsActived = 1 ORDER BY m.Sort;

/* ===== PHỤC HỒI =====
BEGIN TRAN;
  DELETE dbo.PHANQUYEN WHERE ControllerName = 'chamcongnhansuchinhly_thongkebaocaocontroller';
  DELETE dbo.SYS_MENU  WHERE ControllerName = 'chamcongnhansuchinhly_thongkebaocaocontroller';
  UPDATE m SET Sort = b.Sort FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_ccsl_tkbc_20261209 b ON b.ControllerName = m.ControllerName;
COMMIT;
*/
