/* =====================================================================================================
   «QUYỀN NGƯỜI CHỦ TRÌ» THÀNH CHỨC NĂNG ADMIN PHÂN CÔNG (12/12/2026)
   Chủ dự án: «Mọi quyền đều được admin chủ động phân công được hết» → «Chuyển thành quyền admin» (ngoại lệ chủ trì toàn quyền dự án mình, 07/12).
   · SYS_MENU 'duan_chutricontroller' «Dự án · Quyền người chủ trì (dự án mình chủ trì)» — không hiện menu, đủ 6 cột Xem/Thêm/Sửa/Xoá/Duyệt/Thống kê.
     Người CHỦ TRÌ một dự án chỉ được thêm thao tác nào trên đúng dự án đó khi admin cấp cột tương ứng ở chức năng này
     (Phân quyền vai trò / nhóm / từng người; bớt riêng từng người ở «Phân quyền từng người»).
   · Cấp sẵn đủ 6 cột cho NHÓM NỀN mọi tài khoản đều nhận («Cá nhân (tối giản)», NHOMQUYEN_MACDINH) → hôm nay không ai mất quyền;
     admin chỉnh một chỗ ở /VaiTro › nhóm nền, hoặc bớt riêng từng người.
   · fn_DUAN_ChuTri_Ma(@u) = mã quyền hiệu lực của chức năng; chức năng chưa có / tắt (IsActived=0) → 63 (như trước, chưa phân cấp).
   · BE/Helper/ChuTriQuyen.cs (ChoPhep / ChoPhepDanhSachCuaToi / LaChuTri) + route ChuTriCuaToi + FE QuyenTheoDuAn đọc mã này.
   · Chưa đổi: thủ tục SQL tự xét chủ trì (sp_CL_ThieuCCDuAn, sp_DUAN_BaoCao_CauHinh, sp_DUAN_DOITAC, fn_QCV_ChotKy_CoQuyen, đồng bộ chủ trì → quản lý chấm công).
   Idempotent. Tắt nhanh: UPDATE SYS_MENU SET IsActived=0 WHERE ControllerName='duan_chutricontroller'. Gỡ hẳn: khối cuối tệp.
   ĐÃ CHẠY: DEV 12/12 ✓ · PROD 12/12 ✓ (md5 337FD8B9 khớp, 0 TK mất quyền chủ trì)
   ===================================================================================================== */
SET NOCOUNT ON;
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_ChuTri_Ma (@u NVARCHAR(100))
RETURNS INT
AS
BEGIN
    /* Thao tác người chủ trì được thêm trên dự án mình chủ trì (bit 1 Xem · 2 Thêm · 4 Sửa · 8 Xoá · 16 Duyệt · 32 Thống kê) — do admin cấp. */
    IF LOWER(LTRIM(RTRIM(ISNULL(@u, N'')))) = N'admin' RETURN 63;   -- admin toàn quyền hệ thống
    IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'duan_chutricontroller' AND IsActived = 1) RETURN 63;
    RETURN ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(LTRIM(RTRIM(ISNULL(@u, N''))), 'duan_chutricontroller'), 0);
END
GO
SET XACT_ABORT ON;
BEGIN TRAN;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'duan_chutricontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT 'duan_chutricontroller', 'duan', 'chutri', N'Dự án · Quyền người chủ trì (dự án mình chủ trì)', g.NhomQuyenId, 98, 1, 1, 1, 1, 1, 1, 1, 0
    FROM dbo.SYS_MENU g WHERE g.ControllerName = 'quanlyduancontroller';
PRINT N'Thêm chức năng: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
-- Cấp sẵn MỘT chỗ: nhóm nền mọi tài khoản đều nhận (HT_CAUHINH_CHUNG NHOMQUYEN_MACDINH, hiện «Cá nhân (tối giản)») → admin chỉnh một lần ở
-- /VaiTro › nhóm nền; muốn khác cho ai thì bỏ ở «Phân quyền từng người» (hạn chế riêng thắng mọi nhóm).
-- Bản DEV chạy lần đầu đã rải cho mọi vai trò chính → gỡ các dòng đó (chỉ dòng chưa ai sửa: đủ 6 cột), giữ dòng nhóm nền.
DECLARE @nen UNIQUEIDENTIFIER = (SELECT TOP 1 v.Id FROM dbo.VAITRO v JOIN dbo.HT_CAUHINH_CHUNG c ON c.Khoa = 'NHOMQUYEN_MACDINH' AND v.TenGoi = c.GiaTri);
IF @nen IS NULL THROW 51901, N'Không tìm thấy nhóm nền NHOMQUYEN_MACDINH.', 1;
DELETE dbo.PHANQUYEN WHERE ControllerName = 'duan_chutricontroller' AND VaiTroId <> @nen
   AND IsXem = 1 AND IsThem = 1 AND IsCapNhat = 1 AND IsXoa = 1 AND IsDuyet = 1 AND IsThongKe = 1;
PRINT N'Gỡ dòng rải lần đầu: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), @nen, 'duan_chutricontroller', 1, 1, 1, 1, 1, 1
WHERE EXISTS (SELECT 1 FROM dbo.SYS_MENU m WHERE m.ControllerName = 'duan_chutricontroller')
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.VaiTroId = @nen AND x.ControllerName = 'duan_chutricontroller');
PRINT N'Cấp sẵn nhóm nền: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
COMMIT;
GO
/* ---- GỠ HẲN ----
   DELETE dbo.HT_QUYEN_RIENG WHERE ControllerName = 'duan_chutricontroller';
   DELETE dbo.PHANQUYEN WHERE ControllerName = 'duan_chutricontroller';
   DELETE dbo.SYS_MENU WHERE ControllerName = 'duan_chutricontroller';
   DROP FUNCTION dbo.fn_DUAN_ChuTri_Ma;   -- BE mới gặp lỗi gọi hàm → coi như 63 (như trước)
*/
