/* =====================================================================================================================
   hienltt: MỞ LẠI nhóm «Chấm công – Sản lượng dự án» — 11/12/2026 khuya (phiên Mô tả smartbee)
   Chủ dự án: «cấu hình đúng và đủ những menu như hình cho tài khoản hienltt, các chức năng khác bỏ ra (trừ nhóm menu Chấm công – Sản lượng)
   trên PROD» → giữ 6 nhóm (Việc, Dự án, Nhân sự, Tài chính, Tài sản, Quản trị) + Chấm công – Sản lượng dự án.
   · Xoá các dòng hạn chế riêng do quyen_hienltt_6nhom_11-12.sql tạo (NguoiSua 'claude:quyen-hienltt-1112') cho chức năng thuộc nhóm
     Chấm công – Sản lượng dự án (11 chức năng; trước đó hienltt không có dòng riêng nào ở các chức năng này → xoá = trả nguyên trạng).
   · Chạy CÙNG quyen_hienltt_bo_toanmenu_11-12.sql (gỡ hienltt khỏi QUYEN_TOAN_MENU) để hạn chế riêng các nhóm khác có hiệu lực.
   · Sao lưu: _bk_QUYENRIENG_hienlttccsl_20261211.  Idempotent.
   Phục hồi:
     INSERT dbo.HT_QUYEN_RIENG SELECT * FROM dbo._bk_QUYENRIENG_hienlttccsl_20261211 B
     WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG R WHERE R.TaiKhoanId = B.TaiKhoanId AND R.ControllerName = B.ControllerName);
   Đã chạy: DEV ✓ · PROD ✓ 11/12 khuya (gỡ 11 dòng; menu hienltt PROD = 6 nhóm + Chấm công – SL)
   ===================================================================================================================== */
SET NOCOUNT ON;
DECLARE @tk UNIQUEIDENTIFIER = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt');
;WITH G AS (SELECT Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi LIKE N'Chấm công – Sản lượng%' AND ParentId IS NULL
            UNION ALL SELECT n.Id FROM dbo.PHANQUYEN_NHOMQUYEN n JOIN G ON n.ParentId = G.Id)
SELECT R.* INTO #bo FROM dbo.HT_QUYEN_RIENG R
WHERE R.TaiKhoanId = @tk AND R.NguoiSua = 'claude:quyen-hienltt-1112'
  AND R.ControllerName IN (SELECT SM.ControllerName FROM dbo.SYS_MENU SM WHERE SM.NhomQuyenId IN (SELECT Id FROM G));
IF OBJECT_ID('dbo._bk_QUYENRIENG_hienlttccsl_20261211') IS NULL
    SELECT * INTO dbo._bk_QUYENRIENG_hienlttccsl_20261211 FROM #bo;
DELETE R FROM dbo.HT_QUYEN_RIENG R JOIN #bo B ON B.TaiKhoanId = R.TaiKhoanId AND B.ControllerName = R.ControllerName;
SELECT COUNT(*) AS DaGo FROM #bo;
GO
