/* =====================================================================================================================
   hienltt: MENU + QUYỀN ĐÚNG BỘ HÌNH (3 nhóm + Chấm công – Sản lượng dự án) — 11/12/2026 khuya (phiên hienltt-menu-hinh)
   Chủ dự án (11/12 khuya, lời duyệt chạy PROD): «Cập nhật lại phân quyền các menu theo như hình … Giữ lại Nhóm Menu Chấm công - Sản lượng
   … Các menu còn lại hãy remove ra».
   GIỮ: mọi chức năng (kể cả nhóm con) của 4 nhóm gốc Quản lý Việc · Quản lý Nhân sự · Quản lý Tài chính · Chấm công – Sản lượng dự án
        (mức quyền đang có, không cấp thêm). Chức năng phụ trong nhóm (tab / lối vào của màn gốc, màn ẩn menu) giữ để màn trong hình không hỏng.
   BỎ:  mọi chức năng ngoài 4 nhóm đó mà hienltt đang có quyền (Quản lý dự án, Quản lý Tài sản, Quản trị hệ thống, Văn bản, Bán hàng…)
        + «Quản lý văn bản» (ẩn menu, nằm trong nhóm Việc).
   THAY tệp nháp quyen_hienltt_bo_ngoaihinh_11-12.sql (chỉ đã chạy DEV): 8 chức năng NS/Việc đó nằm trong 3 nhóm → nay là tab / lối vào của mục
        trong hình (Chấm công – Thu nhập, Báo cáo – Thống kê…) → trả lại như trước khi chạy tệp nháp (theo bản sao lưu của chính tệp nháp).
   Cách làm: HT_QUYEN_RIENG.MaBo = 63 (hạn chế riêng thắng mọi nhóm, kể cả «Nhóm · Ban Giám đốc»); KHÔNG đổi vai trò / nhóm dùng chung.
   Một dòng trên menu cho mỗi mục trong hình (tên, mô tả, không số) là phần FE sb-khung.js (áp mọi tài khoản; quyền quyết định ai thấy gì).
   Idempotent. Sao lưu: _bk_QUYENRIENG_hienlttmenuhinh_20261211. Phục hồi: khối cuối tệp.
   Kiểm menu: EXEC sp_HT_UYQUYEN_Menu @UserId = <Id hienltt> (fn_HT_QuyenHieuLuc_Ma không xét QUYEN_TOAN_MENU — hienltt không có trong đó).
   Đã chạy: DEV ✓ 11/12 khuya (bỏ 22; menu còn 4 nhóm: Việc 16 · NS 22 · TC 12 · CC–SL 2 hiện menu) · PROD ✓ 11/12 khuya (chủ dự án «Cho phép chạy PROD»; bỏ 38, menu PROD còn 4 nhóm: Việc 10 · NS 22 · TC 13 · CC–SL 2 dòng hiện)
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @user VARCHAR(256) = 'hienltt', @tag VARCHAR(100) = 'claude:hienltt-menu-hinh';
DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @user AND ISNULL(IsDeleted, 0) = 0);
IF @tk IS NULL BEGIN SELECT KetQua = N'Không có tài khoản ' + @user; RETURN; END;

DECLARE @goc TABLE (TenGoi NVARCHAR(200));
INSERT @goc VALUES (N'Quản lý Việc'), (N'Quản lý Nhân sự'), (N'Quản lý Tài chính'), (N'Chấm công – Sản lượng dự án');
DECLARE @boThem TABLE (ControllerName VARCHAR(200));   -- trong nhóm giữ nhưng chủ dự án bỏ (Văn bản)
INSERT @boThem VALUES ('quanlyvanbancontroller');

IF OBJECT_ID('tempdb..#giu') IS NOT NULL DROP TABLE #giu;
IF OBJECT_ID('tempdb..#bo') IS NOT NULL DROP TABLE #bo;
SELECT DISTINCT m.ControllerName INTO #giu
FROM dbo.SYS_MENU m JOIN dbo.PHANQUYEN_NHOMQUYEN n ON n.Id = m.NhomQuyenId
LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN g ON g.Id = n.ParentId
WHERE (n.TenGoi IN (SELECT TenGoi FROM @goc) OR g.TenGoi IN (SELECT TenGoi FROM @goc))
  AND m.ControllerName NOT IN (SELECT ControllerName FROM @boThem);

SELECT m.ControllerName, MaTruoc = dbo.fn_HT_QuyenHieuLuc_Ma(@user, m.ControllerName), m.TenGoi
INTO #bo
FROM (SELECT ControllerName, TenGoi = MAX(TenGoi) FROM dbo.SYS_MENU GROUP BY ControllerName) m
WHERE m.ControllerName NOT IN (SELECT ControllerName FROM #giu) AND dbo.fn_HT_QuyenHieuLuc_Ma(@user, m.ControllerName) > 0;

BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_QUYENRIENG_hienlttmenuhinh_20261211') IS NULL
        SELECT *, NgaySaoLuu = GETDATE() INTO dbo._bk_QUYENRIENG_hienlttmenuhinh_20261211 FROM dbo.HT_QUYEN_RIENG WHERE TaiKhoanId = @tk;

    -- 1) bỏ hết chức năng ngoài 4 nhóm
    UPDATE r SET MaBo = 63, MaThem = 0, LyDo = N'Chỉ menu theo bộ hình: Việc · Nhân sự · Tài chính + Chấm công – SL (chủ dự án 11/12 khuya)', NguoiSua = @tag, NgaySua = GETDATE()
    FROM dbo.HT_QUYEN_RIENG r JOIN #bo b ON b.ControllerName = r.ControllerName WHERE r.TaiKhoanId = @tk;
    INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, LyDo, NguoiSua, NgaySua)
    SELECT @tk, b.ControllerName, 63, 0, N'Chỉ menu theo bộ hình: Việc · Nhân sự · Tài chính + Chấm công – SL (chủ dự án 11/12 khuya)', @tag, GETDATE()
    FROM #bo b WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG r WHERE r.TaiKhoanId = @tk AND r.ControllerName = b.ControllerName);

    -- 2) thay tệp nháp «bỏ ngoài hình» (chỉ DEV đã chạy): chức năng trong 4 nhóm bị tệp nháp chặn → trả như trước tệp nháp
    DELETE r FROM dbo.HT_QUYEN_RIENG r JOIN #giu t ON t.ControllerName = r.ControllerName
    WHERE r.TaiKhoanId = @tk AND r.NguoiSua = 'claude:quyen-hienltt-ngoaihinh-1112';
    IF OBJECT_ID('dbo._bk_QUYENRIENG_hienlttngoaihinh_20261211') IS NOT NULL
        EXEC (N'INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem)
               SELECT k.TaiKhoanId, k.ControllerName, k.MaBo, k.LyDo, k.NguoiSua, k.NgaySua, k.MaThem
               FROM dbo._bk_QUYENRIENG_hienlttngoaihinh_20261211 k JOIN #giu t ON t.ControllerName = k.ControllerName
               WHERE k.NguoiSua <> ''claude:quyen-hienltt-ngoaihinh-1112''
                 AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG r WHERE r.TaiKhoanId = k.TaiKhoanId AND r.ControllerName = k.ControllerName)');
COMMIT;

SELECT DaBo = (SELECT COUNT(*) FROM #bo),
       ConQuyenNgoai = (SELECT COUNT(*) FROM (SELECT DISTINCT ControllerName FROM dbo.SYS_MENU) m WHERE m.ControllerName NOT IN (SELECT ControllerName FROM #giu) AND dbo.fn_HT_QuyenHieuLuc_Ma(@user, m.ControllerName) > 0),
       CoQuyenTrong = (SELECT COUNT(*) FROM #giu t WHERE dbo.fn_HT_QuyenHieuLuc_Ma(@user, t.ControllerName) > 0),
       TongTrong = (SELECT COUNT(*) FROM #giu);
SELECT ControllerName, TenGoi, MaTruoc FROM #bo ORDER BY TenGoi;
GO
/* ===== PHỤC HỒI (trả HT_QUYEN_RIENG của hienltt về trước khi chạy tệp này) =====
DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt');
BEGIN TRAN;
DELETE dbo.HT_QUYEN_RIENG WHERE TaiKhoanId = @tk;
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem)
SELECT TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem FROM dbo._bk_QUYENRIENG_hienlttmenuhinh_20261211;
COMMIT;
*/
