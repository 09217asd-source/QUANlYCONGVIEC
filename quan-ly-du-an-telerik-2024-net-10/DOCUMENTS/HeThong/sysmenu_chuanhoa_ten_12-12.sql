/* ============================================================================
   P0-2 — Chuẩn hoá tên / cờ SYS_MENU (12/12/2026)
   Báo cáo: DOCUMENTS/HeThong/RaSoat_QuyenSYSMENU_12-12.md mục 5 + 8. Chủ dự án «Làm P0 trước» (12/12 tối).
   Mục đích: admin nhìn danh sách chức năng ở /VaiTro/Index phân biệt được từng dòng (không còn 2–3 dòng cùng tên, tên viết sai).

   CHỈ đổi dòng KHÔNG hiện ở menu trái (IsShowMenu = 0 hoặc IsActived = 0) → menu trái người dùng không đổi chữ.
   Không đổi: home_dieuhanhcontroller «Tổng quan» (chủ dự án chọn 12/12); 4 dòng «Tổng quan» đang hiện menu ở 4 nhóm khác nhau
   (dashboardcongviec / dashboardduan / dashboardnhansu / dashboardtaichinh — mỗi nhóm một mục, giữ; ở /VaiTro đã có tên nhóm đi kèm).
     • TenGoi:   homecontroller «Tổng quan» → «Trang chủ» · theodoiduancontroller «Theo dõi dự án» → «Theo dõi dự án (màn cũ)»
                 quanlicongviecchitietcontroller → «Quản lý công việc chi tiết» · baocaocongtaccontroller → «Báo cáo công tác»
                 lienthongmaychamcongcontroller «Chấm công» → «Liên thông máy chấm công» · payrollallowancecontroller «Phụ cấp» → «Phụ cấp (màn Payroll cũ)»
                 quanlycongviec_loi_testcontroller → «Quản lý công việc (bản thử lỗi)» · thongketaichinhcontroller «Dashboard» → «Thống kê tài chính (cũ)»
                 thongkebaocaocongvieccanhan «Thông kê…» → «Thống kê số giờ công việc cá nhân (cũ)»
                 thongkeduancontroller (đã tắt) «Tổng quan» → «Thống kê dự án (cũ)»
                 nhansungaylamvieccontroller «Quản lý ngày công » → bỏ dấu cách cuối (chữ menu như cũ)
     • dangkylichcongtac_thanhphan (dòng hỏng: Controller sai, không cờ nào, không code nào dùng; dòng thật là dangkylichcongtac_thanhphancontroller)
                 → IsActived = 0, TenGoi «(dòng hỏng — không dùng)»
     • thongkebaocaocongvieccontroller: CoXem = 1 (6 vai trò đã có dòng PHANQUYEN; trước đó admin không bật/tắt được ô Xem ở /VaiTro)
   Quyền hiệu lực: kiểm bằng sp_HT_Quyen_ChupAnh / sp_HT_Quyen_SoSanh (quyen_chupanh_sosanh_12-12.sql) trước – sau: phải 0 dòng khác.
   Idempotent. ĐÃ CHẠY: DEV ✓ 12/12 (12 dòng đổi, so ảnh chụp 0 khác / 50 TK) · PROD ✓ 12/12 «chạy PROD» (11 dòng đổi tên + cắt dấu cách + tắt dòng hỏng + CoXem; so ảnh chụp 0 khác / 72 TK)
   PHỤC HỒI: cuối tệp.
   ============================================================================ */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_SYS_MENU_chuanhoa_20261212') IS NULL SELECT * INTO dbo._bk_SYS_MENU_chuanhoa_20261212 FROM dbo.SYS_MENU;

DECLARE @Ten TABLE (Ma varchar(256) PRIMARY KEY, Cu nvarchar(500), Moi nvarchar(500));
INSERT @Ten VALUES
 ('homecontroller',                    N'Tổng quan',                          N'Trang chủ'),
 ('theodoiduancontroller',             N'Theo dõi dự án',                     N'Theo dõi dự án (màn cũ)'),
 ('quanlicongviecchitietcontroller',   N'quản lí công việc chi tiết',         N'Quản lý công việc chi tiết'),
 ('baocaocongtaccontroller',           N'Báo Cáo Công Tác',                   N'Báo cáo công tác'),
 ('lienthongmaychamcongcontroller',    N'Chấm công',                          N'Liên thông máy chấm công'),
 ('payrollallowancecontroller',        N'Phụ cấp',                            N'Phụ cấp (màn Payroll cũ)'),
 ('quanlycongviec_loi_testcontroller', N'Quản lý công việc test lỗi',         N'Quản lý công việc (bản thử lỗi)'),
 ('thongketaichinhcontroller',         N'Dashboard',                          N'Thống kê tài chính (cũ)'),
 ('thongkebaocaocongvieccanhan',       N'Thông kê số giờ công việc cá nhân',  N'Thống kê số giờ công việc cá nhân (cũ)'),
 ('thongkeduancontroller',             N'Tổng quan',                          N'Thống kê dự án (cũ)'),
 ('dangkylichcongtac_thanhphan',       N'Đăng KY LICH CONG TAC NEW',          N'(dòng hỏng — không dùng)');

-- Chỉ đổi khi tên còn đúng tên cũ (admin đã tự sửa thì giữ) và dòng không hiện menu
UPDATE m SET TenGoi = t.Moi
FROM dbo.SYS_MENU m JOIN @Ten t ON t.Ma = m.ControllerName
WHERE m.TenGoi = t.Cu AND (ISNULL(m.IsShowMenu, 1) = 0 OR ISNULL(m.IsActived, 1) = 0 OR m.ControllerName = 'dangkylichcongtac_thanhphan');
SELECT DoiTen = @@ROWCOUNT;

UPDATE dbo.SYS_MENU SET TenGoi = RTRIM(LTRIM(TenGoi)) WHERE DATALENGTH(TenGoi) <> DATALENGTH(RTRIM(LTRIM(TenGoi)));   -- so DATALENGTH: phép «<>» của SQL Server bỏ qua dấu cách cuối
SELECT CatDauCach = @@ROWCOUNT;

UPDATE dbo.SYS_MENU SET IsActived = 0
WHERE ControllerName = 'dangkylichcongtac_thanhphan' AND Controller = 'dangkylichcongtac_thanhphancontroller' AND IsActived = 1;
SELECT TatDongHong = @@ROWCOUNT;

UPDATE dbo.SYS_MENU SET CoXem = 1 WHERE ControllerName = 'thongkebaocaocongvieccontroller' AND ISNULL(CoXem, 0) = 0;
SELECT BatCoXem = @@ROWCOUNT;

-- Kiểm: tên trùng còn lại giữa các dòng đang hoạt động
SELECT TenGoi, SoDong = COUNT(*), Ma = STRING_AGG(ControllerName, ', ')
FROM dbo.SYS_MENU WHERE IsActived = 1 GROUP BY TenGoi HAVING COUNT(*) > 1;
GO

/* ===== PHỤC HỒI =====
UPDATE m SET TenGoi = b.TenGoi, IsActived = b.IsActived, CoXem = b.CoXem
FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_chuanhoa_20261212 b ON b.ControllerName = m.ControllerName
WHERE m.ControllerName IN ('homecontroller', 'theodoiduancontroller', 'quanlicongviecchitietcontroller', 'baocaocongtaccontroller',
      'lienthongmaychamcongcontroller', 'payrollallowancecontroller', 'quanlycongviec_loi_testcontroller', 'thongketaichinhcontroller',
      'thongkebaocaocongvieccanhan', 'thongkeduancontroller', 'dangkylichcongtac_thanhphan', 'nhansungaylamvieccontroller', 'thongkebaocaocongvieccontroller');
*/
