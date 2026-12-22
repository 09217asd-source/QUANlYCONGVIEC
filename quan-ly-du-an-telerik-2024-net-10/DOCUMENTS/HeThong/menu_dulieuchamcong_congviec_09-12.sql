-- 09/12/2026: Đưa menu «Dữ liệu chấm công» (dulieuchamcongcontroller) vào nhóm «Công việc».
-- Nhóm «Công việc» Id = A39FBD7C-EAEC-48B2-8DF9-04AFDF21A9F4 (giống nhau DEV + PROD).
-- Idempotent (chạy lại = 0 dòng). Sao lưu NhomQuyenId cũ + Sort để phục hồi.
-- ĐÃ CHẠY: DEV 09/12/2026 ✓ , PROD 09/12/2026 ✓ (idempotent, chạy lại 0 đổi). Nhóm cũ PROD = 31A90360-A3B3-461F-A3B7-C768A75AEA2E.
SET NOCOUNT ON;

-- 1) Sao lưu dòng menu hiện tại (nhóm cũ) trước khi đổi
IF OBJECT_ID('dbo._bk_SYS_MENU_dulieuchamcong_20261209') IS NULL
    SELECT ControllerName,
           CAST(NhomQuyenId AS VARCHAR(36)) AS NhomQuyenId_cu,
           Sort AS Sort_cu
    INTO dbo._bk_SYS_MENU_dulieuchamcong_20261209
    FROM SYS_MENU
    WHERE ControllerName = 'dulieuchamcongcontroller';

-- 2) Chuyển sang nhóm «Công việc» (chỉ khi chưa đúng nhóm → idempotent)
UPDATE SYS_MENU
   SET NhomQuyenId = 'A39FBD7C-EAEC-48B2-8DF9-04AFDF21A9F4'
 WHERE ControllerName = 'dulieuchamcongcontroller'
   AND (NhomQuyenId IS NULL OR NhomQuyenId <> 'A39FBD7C-EAEC-48B2-8DF9-04AFDF21A9F4');

-- 3) Kiểm tra sau khi chạy
SELECT m.ControllerName, m.TenGoi, n.TenGoi AS Nhom,
       CAST(m.NhomQuyenId AS VARCHAR(36)) AS NhomQuyenId, m.Sort, m.IsActived, m.IsShowMenu
FROM SYS_MENU m
LEFT JOIN PHANQUYEN_NHOMQUYEN n ON m.NhomQuyenId = n.Id
WHERE m.ControllerName = 'dulieuchamcongcontroller';
GO

-- ===== PHỤC HỒI (chạy tay nếu cần đưa về nhóm cũ) =====
-- UPDATE m SET m.NhomQuyenId = TRY_CONVERT(uniqueidentifier, b.NhomQuyenId_cu), m.Sort = b.Sort_cu
--   FROM SYS_MENU m
--   JOIN dbo._bk_SYS_MENU_dulieuchamcong_20261209 b ON m.ControllerName = b.ControllerName;
