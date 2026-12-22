/* ============================================================
   08/12/2026 — PHẦN 2: CHUYỂN NỐT 3 DANH MỤC CÒN LẠI SANG NHÓM «Danh mục»
   Chủ dự án «Chuyển nốt cả 3»: đưa nốt 3 danh mục còn lại trong nhóm con
   «07. Danh mục – Thiết lập» (FF4C1EED-...) sang nhóm «Danh mục» hệ thống
   (26C0A9B6-...) → nhóm con QL nhân sự TRỐNG HẲN, gom về một nơi.
   3 danh mục: Loại hợp đồng lao động, Hệ số lương, Quốc tịch.
   Chỉ đổi NhomQuyenId + Sort — KHÔNG tạo mới, KHÔNG đổi phân quyền.
   Idempotent. Đã chạy DEV: 08/12/2026 ; PROD: 08/12/2026
   ============================================================ */
SET NOCOUNT ON;

DECLARE @NHOM_DM uniqueidentifier = '26C0A9B6-F8DD-445B-AA1A-F80A0DECFD78'; -- «Danh mục» (hệ thống)

/* -------- SAO LƯU (chỉ tạo lần đầu) -------- */
IF OBJECT_ID('dbo._bk_SYS_MENU_dmns_danhmuc_p2_20261208','U') IS NULL
    SELECT ControllerName, NhomQuyenId, Sort
    INTO dbo._bk_SYS_MENU_dmns_danhmuc_p2_20261208
    FROM SYS_MENU
    WHERE ControllerName IN ('loaihopdonglaodongcontroller','hesoluongcontroller','quoctichcontroller');

/* -------- DI DỜI (nối tiếp sau 8 mục đợt 1, Sort 23–30) -------- */
UPDATE SYS_MENU SET NhomQuyenId=@NHOM_DM, Sort=31 WHERE ControllerName='loaihopdonglaodongcontroller';
UPDATE SYS_MENU SET NhomQuyenId=@NHOM_DM, Sort=32 WHERE ControllerName='hesoluongcontroller';
UPDATE SYS_MENU SET NhomQuyenId=@NHOM_DM, Sort=33 WHERE ControllerName='quoctichcontroller';

/* -------- KIỂM TRA: nhóm cũ phải TRỐNG -------- */
SELECT N'Nhóm cũ FF4C1EED còn' AS Loai, COUNT(*) AS SoMuc
FROM SYS_MENU WHERE NhomQuyenId='FF4C1EED-7578-4A8A-9230-73CA6A7B46A3';
SELECT ControllerName, TenGoi, Sort
FROM SYS_MENU
WHERE ControllerName IN ('loaihopdonglaodongcontroller','hesoluongcontroller','quoctichcontroller')
ORDER BY Sort;

/* ============================================================
   KHỐI PHỤC HỒI:
   UPDATE m SET m.NhomQuyenId=b.NhomQuyenId, m.Sort=b.Sort
   FROM SYS_MENU m JOIN dbo._bk_SYS_MENU_dmns_danhmuc_p2_20261208 b
     ON b.ControllerName=m.ControllerName;
   -- DROP TABLE dbo._bk_SYS_MENU_dmns_danhmuc_p2_20261208;
   ============================================================ */
