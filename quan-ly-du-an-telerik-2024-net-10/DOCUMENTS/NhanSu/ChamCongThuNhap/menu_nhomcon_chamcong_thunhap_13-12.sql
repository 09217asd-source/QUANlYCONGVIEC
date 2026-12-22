/* 13/12/2026 — Nhóm con «03. Chấm công – Thu nhập» (Quản lý nhân sự): xếp thứ tự 4 chức năng mới
   Chủ dự án: «Tất cả chức năng gồm chấm công, thu nhập, tiền lương nhóm thành một nhóm con trong Nhóm quản lý nhân sự, tên Chấm công - Thu nhập».
   Chạy SAU 4 script: chamcong_tuan_sysmenu_13-12.sql, thunhap_theo_vaitro_sysmenu_13-12.sql, tienluong_sysmenu_13-12.sql, (đăng ký OT).
   Chỉ đổi NhomQuyenId + Sort, không đổi quyền. Idempotent.
   ĐÃ CHẠY: DEV 13/12 · PROD ✓ 13/12 (chủ dự án «Chạy PROD») (nhóm PROD 31A90360 cùng tên). Phục hồi: Sort cũ ở bảng _bk_SYS_MENU_nhomcc_20261213. */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_SYS_MENU_nhomcc_20261213') IS NULL
    SELECT ControllerName, NhomQuyenId, Sort INTO dbo._bk_SYS_MENU_nhomcc_20261213 FROM dbo.SYS_MENU
    WHERE ControllerName IN ('chamcongnhanvien_chamcongtuancontroller','luong_thunhapcontroller','luong_tienluongcontroller','chamcongnhanvien_dangkyotcontroller');
DECLARE @Nhom uniqueidentifier = '29714B78-8D44-4660-A086-D22F8058A35C';
IF NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN WHERE Id = @Nhom) SET @Nhom = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'luong_tongthunhapcontroller');
UPDATE m SET NhomQuyenId = @Nhom, Sort = v.Sort
FROM dbo.SYS_MENU m JOIN (VALUES ('chamcongnhanvien_chamcongtuancontroller', 1), ('luong_thunhapcontroller', 2),
                                 ('luong_tienluongcontroller', 3), ('chamcongnhanvien_dangkyotcontroller', 4)) v(Ma, Sort) ON v.Ma = m.ControllerName;
/* PHỤC HỒI:
UPDATE m SET NhomQuyenId = b.NhomQuyenId, Sort = b.Sort FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_nhomcc_20261213 b ON b.ControllerName = m.ControllerName; */
