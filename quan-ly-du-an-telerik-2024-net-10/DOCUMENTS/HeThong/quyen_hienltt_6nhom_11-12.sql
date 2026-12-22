/* =====================================================================================================================
   QUYỀN hienltt CHỈ TRONG 6 NHÓM MENU THEO THIẾT KẾ — 11/12/2026 khuya (phiên Mô tả smartbee)
   Chủ dự án: «cập nhật quyền cho hienltt chỉ có những quyền này trong những nhóm này» (ảnh 6 nhóm: Quản lý Việc · Quản lý dự án ·
   Quản lý Nhân sự · Quản lý Tài chính · Quản lý Tài sản · Quản trị hệ thống) + «Trong nhóm Dashboard, bỏ Trang chủ và Tổng quan điều hành
   đối với hienltt» (phần Dashboard làm ở menu FE sb-khung.js — Trang chủ là trang gốc, không có mã quyền riêng).
   Cách làm: KHÔNG đổi vai trò / nhóm quyền (dùng chung nhiều người) — chỉ thêm HẠN CHẾ RIÊNG (HT_QUYEN_RIENG.MaBo = 63, bỏ hết) cho
   mọi chức năng hienltt đang có quyền mà NẰM NGOÀI 6 nhóm (vd «Chấm công – Sản lượng dự án», Quản lý văn bản, Quản lý bán hàng,
   Thống kê – Báo cáo cũ). Trong 6 nhóm: giữ nguyên mức quyền đang có (không cấp thêm).
   Hạn chế riêng thắng mọi nhóm (fn_HT_QuyenHieuLuc_Ma). Sao lưu: _bk_QUYENRIENG_hienltt6nhom_20261211. Phục hồi: khối cuối tệp.
   Chạy SAU menu_chamcong_thunhap_ve_nhansu_11-12.sql (để Chấm công – Thu nhập nằm trong nhóm Nhân sự). Idempotent. Đã chạy: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (chủ dự án «chạy PROD quyền hienltt và menu»)
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @user VARCHAR(256) = 'hienltt';
DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @user AND ISNULL(IsDeleted, 0) = 0);
IF @tk IS NULL BEGIN SELECT KetQua = N'Không có tài khoản ' + @user; RETURN; END;

-- 6 nhóm gốc theo thiết kế (nhóm gốc hoặc nhóm con của nó)
DECLARE @goc TABLE (TenGoi NVARCHAR(200));
INSERT @goc VALUES (N'Quản lý Việc'), (N'Quản lý dự án'), (N'Quản lý Nhân sự'), (N'Quản lý Tài chính'), (N'Quản lý Tài sản'), (N'Quản trị hệ thống');
SELECT DISTINCT m.ControllerName INTO #trong
FROM dbo.SYS_MENU m JOIN dbo.PHANQUYEN_NHOMQUYEN n ON n.Id = m.NhomQuyenId
LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN g ON g.Id = n.ParentId
WHERE n.TenGoi IN (SELECT TenGoi FROM @goc) OR g.TenGoi IN (SELECT TenGoi FROM @goc);

-- chức năng ngoài 6 nhóm mà hienltt đang có quyền (vai trò chính ∪ nhóm ∪ cấp thêm, chưa bị bỏ hết)
SELECT m.ControllerName, Ma = dbo.fn_HT_QuyenHieuLuc_Ma(@user, m.ControllerName), m.TenGoi
INTO #bo
FROM (SELECT DISTINCT ControllerName, TenGoi = MAX(TenGoi) OVER (PARTITION BY ControllerName) FROM dbo.SYS_MENU) m
WHERE m.ControllerName NOT IN (SELECT ControllerName FROM #trong) AND dbo.fn_HT_QuyenHieuLuc_Ma(@user, m.ControllerName) > 0;

BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_QUYENRIENG_hienltt6nhom_20261211') IS NULL
        SELECT *, NgaySaoLuu = GETDATE() INTO dbo._bk_QUYENRIENG_hienltt6nhom_20261211 FROM dbo.HT_QUYEN_RIENG WHERE TaiKhoanId = @tk;
    UPDATE r SET MaBo = 63, MaThem = 0, LyDo = N'Chỉ quyền trong 6 nhóm menu thiết kế (chủ dự án 11/12)', NguoiSua = 'claude:quyen-hienltt-1112', NgaySua = GETDATE()
    FROM dbo.HT_QUYEN_RIENG r JOIN #bo b ON b.ControllerName = r.ControllerName WHERE r.TaiKhoanId = @tk;
    INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, LyDo, NguoiSua, NgaySua)
    SELECT DISTINCT @tk, b.ControllerName, 63, 0, N'Chỉ quyền trong 6 nhóm menu thiết kế (chủ dự án 11/12)', 'claude:quyen-hienltt-1112', GETDATE()
    FROM #bo b WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG r WHERE r.TaiKhoanId = @tk AND r.ControllerName = b.ControllerName);
    -- chức năng đã chuyển VÀO 6 nhóm (vd Chấm công – Thu nhập về Nhân sự) mà lần chạy trước đã chặn → trả về như bản sao lưu
    DELETE r FROM dbo.HT_QUYEN_RIENG r JOIN #trong t ON t.ControllerName = r.ControllerName
    WHERE r.TaiKhoanId = @tk AND r.NguoiSua = 'claude:quyen-hienltt-1112';
    INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem)
    SELECT k.TaiKhoanId, k.ControllerName, k.MaBo, k.LyDo, k.NguoiSua, k.NgaySua, k.MaThem FROM dbo._bk_QUYENRIENG_hienltt6nhom_20261211 k JOIN #trong t ON t.ControllerName = k.ControllerName
    WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG r WHERE r.TaiKhoanId = k.TaiKhoanId AND r.ControllerName = k.ControllerName);
COMMIT;

SELECT DaBo = (SELECT COUNT(*) FROM #bo),
       ConQuyenNgoai = (SELECT COUNT(*) FROM (SELECT DISTINCT ControllerName FROM dbo.SYS_MENU) m WHERE m.ControllerName NOT IN (SELECT ControllerName FROM #trong) AND dbo.fn_HT_QuyenHieuLuc_Ma(@user, m.ControllerName) > 0),
       ConQuyenTrong = (SELECT COUNT(*) FROM #trong t WHERE dbo.fn_HT_QuyenHieuLuc_Ma(@user, t.ControllerName) > 0),
       TongTrong = (SELECT COUNT(*) FROM #trong);
SELECT ControllerName, TenGoi, MaTruoc = Ma FROM #bo ORDER BY TenGoi;
GO
/* ===== PHỤC HỒI (trả HT_QUYEN_RIENG của hienltt về trước khi chạy) =====
DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt');
BEGIN TRAN;
DELETE dbo.HT_QUYEN_RIENG WHERE TaiKhoanId = @tk;
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem)
SELECT TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem FROM dbo._bk_QUYENRIENG_hienltt6nhom_20261211;
COMMIT;
*/
