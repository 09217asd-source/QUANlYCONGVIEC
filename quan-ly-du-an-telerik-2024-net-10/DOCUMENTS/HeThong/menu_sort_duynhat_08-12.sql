/* ============================================================
   08/12/2026 — ĐÁNH LẠI Sort DUY NHẤT CHO 5 NHÓM MENU (bỏ Sort trùng)
   Chủ dự án «làm tiếp việc còn dở» (nguyên tắc không rối): 5 nhóm menu đang có
   nhiều mục CÙNG Sort → thứ tự hiển thị không xác định. Đánh lại Sort liên tục
   duy nhất, GIỮ ĐÚNG thứ tự đang thấy (ORDER BY Sort, TenGoi). Chỉ đổi Sort —
   không thêm/xoá/ẩn, không đổi quyền.
   Nhóm: Quản lý bán hàng, Quản lý tài sản, Quản lý văn bản, Tài chính,
   Thống kê - Báo cáo.
   Idempotent. Đã chạy DEV: 08/12/2026 ; PROD: 08/12/2026
   ============================================================ */
SET NOCOUNT ON;

IF OBJECT_ID('dbo._bk_SYS_MENU_sort5nhom_20261208','U') IS NULL
    SELECT m.ControllerName, m.Sort, m.NhomQuyenId
    INTO dbo._bk_SYS_MENU_sort5nhom_20261208
    FROM SYS_MENU m JOIN PHANQUYEN_NHOMQUYEN n ON n.Id=m.NhomQuyenId
    WHERE n.TenGoi IN (N'Quản lý bán hàng',N'Quản lý tài sản',N'Quản lý văn bản',N'Tài chính',N'Thống kê - Báo cáo');

;WITH x AS (
    SELECT m.ControllerName,
           ROW_NUMBER() OVER (PARTITION BY m.NhomQuyenId ORDER BY m.Sort, m.TenGoi) AS rn
    FROM SYS_MENU m JOIN PHANQUYEN_NHOMQUYEN n ON n.Id=m.NhomQuyenId
    WHERE m.IsShowMenu=1
      AND n.TenGoi IN (N'Quản lý bán hàng',N'Quản lý tài sản',N'Quản lý văn bản',N'Tài chính',N'Thống kê - Báo cáo')
)
UPDATE m SET m.Sort = x.rn
FROM SYS_MENU m JOIN x ON x.ControllerName = m.ControllerName;

/* KIỂM TRA: không còn Sort trùng trong 5 nhóm (đang hiện) */
SELECT n.TenGoi AS Nhom, m.Sort, COUNT(*) AS SoMuc
FROM SYS_MENU m JOIN PHANQUYEN_NHOMQUYEN n ON n.Id=m.NhomQuyenId
WHERE m.IsShowMenu=1 AND n.TenGoi IN (N'Quản lý bán hàng',N'Quản lý tài sản',N'Quản lý văn bản',N'Tài chính',N'Thống kê - Báo cáo')
GROUP BY n.TenGoi, m.Sort HAVING COUNT(*)>1;

/* ============================================================
   PHỤC HỒI: UPDATE m SET m.Sort=b.Sort FROM SYS_MENU m
   JOIN dbo._bk_SYS_MENU_sort5nhom_20261208 b ON b.ControllerName=m.ControllerName;
   ============================================================ */
