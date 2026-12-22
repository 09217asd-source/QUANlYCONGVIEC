/* ============================================================
   08/12/2026 — DI DỜI 8 DANH MỤC NHÂN SỰ SANG NHÓM «Danh mục» HỆ THỐNG
   Chủ dự án: đưa các danh mục đang nằm trong nhóm con «07. Danh mục – Thiết lập»
   (của Quản lý nhân sự, FF4C1EED-...) sang nhóm «Danh mục» cấp hệ thống
   (26C0A9B6-...). KHÔNG tạo nhóm/màn mới — chỉ đổi NhomQuyenId + Sort của menu.
   An toàn: NhomQuyenId chỉ dùng để GOM/HIỂN THỊ menu; phân quyền vai trò nằm ở
   bảng PHANQUYEN theo ControllerName → đổi nhóm KHÔNG đổi ai được xem.
   8 danh mục: Chức danh, Nhóm chức danh, Hình thức đào tạo (bồi dưỡng),
   Hình thức khen thưởng, Danh hiệu khen thưởng (thi đua), Dân tộc, Tôn giáo,
   Mối quan hệ gia đình.
   Idempotent — chạy lại nhiều lần vẫn đúng. Đã chạy DEV: 08/12/2026 ; PROD: 08/12/2026
   ============================================================ */
SET NOCOUNT ON;

DECLARE @NHOM_DM  uniqueidentifier = '26C0A9B6-F8DD-445B-AA1A-F80A0DECFD78'; -- «Danh mục» (hệ thống)
DECLARE @NHOM_NS  uniqueidentifier = 'FF4C1EED-7578-4A8A-9230-73CA6A7B46A3'; -- «07. Danh mục – Thiết lập» (con QL nhân sự)

/* -------- SAO LƯU trạng thái hiện tại (chỉ tạo lần đầu) -------- */
IF OBJECT_ID('dbo._bk_SYS_MENU_dmns_danhmuc_20261208','U') IS NULL
    SELECT ControllerName, NhomQuyenId, Sort
    INTO dbo._bk_SYS_MENU_dmns_danhmuc_20261208
    FROM SYS_MENU
    WHERE ControllerName IN (
        'chucdanhcontroller','nhomchucdanhcontroller','hinhthucdaotaocontroller',
        'hinhthuckhenthuongcontroller','danhhieukhenthuongcontroller',
        'dantoccontroller','tongiaocontroller','moiquanhecontroller');

/* -------- DI DỜI: đổi nhóm + sắp xếp nối tiếp sau danh mục hiện có -------- */
UPDATE SYS_MENU SET NhomQuyenId=@NHOM_DM, Sort=23 WHERE ControllerName='chucdanhcontroller';
UPDATE SYS_MENU SET NhomQuyenId=@NHOM_DM, Sort=24 WHERE ControllerName='nhomchucdanhcontroller';
UPDATE SYS_MENU SET NhomQuyenId=@NHOM_DM, Sort=25 WHERE ControllerName='hinhthucdaotaocontroller';
UPDATE SYS_MENU SET NhomQuyenId=@NHOM_DM, Sort=26 WHERE ControllerName='hinhthuckhenthuongcontroller';
UPDATE SYS_MENU SET NhomQuyenId=@NHOM_DM, Sort=27 WHERE ControllerName='danhhieukhenthuongcontroller';
UPDATE SYS_MENU SET NhomQuyenId=@NHOM_DM, Sort=28 WHERE ControllerName='dantoccontroller';
UPDATE SYS_MENU SET NhomQuyenId=@NHOM_DM, Sort=29 WHERE ControllerName='tongiaocontroller';
UPDATE SYS_MENU SET NhomQuyenId=@NHOM_DM, Sort=30 WHERE ControllerName='moiquanhecontroller';

/* -------- KIỂM TRA -------- */
SELECT ControllerName, TenGoi, CAST(NhomQuyenId AS VARCHAR(36)) AS NhomId, Sort
FROM SYS_MENU
WHERE ControllerName IN (
    'chucdanhcontroller','nhomchucdanhcontroller','hinhthucdaotaocontroller',
    'hinhthuckhenthuongcontroller','danhhieukhenthuongcontroller',
    'dantoccontroller','tongiaocontroller','moiquanhecontroller')
ORDER BY Sort;

/* ============================================================
   KHỐI PHỤC HỒI (chạy khi cần trả lại nhóm cũ):
   UPDATE m SET m.NhomQuyenId=b.NhomQuyenId, m.Sort=b.Sort
   FROM SYS_MENU m JOIN dbo._bk_SYS_MENU_dmns_danhmuc_20261208 b
     ON b.ControllerName=m.ControllerName;
   -- DROP TABLE dbo._bk_SYS_MENU_dmns_danhmuc_20261208;
   ============================================================ */
