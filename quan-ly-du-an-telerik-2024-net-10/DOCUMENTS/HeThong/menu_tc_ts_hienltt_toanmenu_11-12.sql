/* ============================================================================
   Menu theo thiết kế «Mô tả smartbee» — 3 mục còn thiếu + hienltt toàn bộ menu (11/12/2026)
   Chủ dự án 11/12: «hoàn thiện code các màn hình và gắn vào menu (chú ý toàn bộ menu mặc định gắn phân quyền với tài khoản hienltt)»
     → chọn «Toàn bộ menu» cho hienltt (gỡ cả hạn chế riêng, mục menu mới sau này tự có) + «Gắn vào màn sẵn có» cho 3 mục thiếu.
   1. Quản lý Tài chính › «04. Lợi nhuận – Phân phối» › «Lãi lỗ – Phân phối dự án» → /QuanLyDuAn/DashboardTaiChinh (màn sẵn có,
      tự chuyển tab #tai-chinh của Tổng quan dự án). Quyền chép từ «Tổng quan» tài chính (dashboardtaichinhcontroller).
   2. Quản lý Tài chính › «05. Báo cáo – Thống kê» › mục sẵn có «Thống kê quản lý chi» (thongkequanlychicontroller, đang ẩn trong nhóm cũ
      «Thống kê - Báo cáo») chuyển vào đây, hiện menu, đổi tên «Báo cáo – Thống kê tài chính» (mở nhóm tab Tài chính / Phiếu chi / Lợi nhuận
      bán hàng qua sbTabNhom). Quyền giữ nguyên.
   3. Quản lý Tài sản › «05. Báo cáo – Thống kê» › «Báo cáo – Thống kê tài sản» → /ThongTinTaiSan/BaoCao (FE partial chuyển
      /ThongTinTaiSan/Index#quan-ly: thẻ thống kê + bảng quản lý + cảnh báo luân chuyển). Quyền chép từ thongtintaisancontroller.
   4. Cấu hình HT_CAUHINH_CHUNG 'QUYEN_TOAN_MENU' {"Bat":true,"TaiKhoan":["hienltt"]}: tài khoản trong danh sách được cấp thêm ĐỦ thao tác
      mọi mục SYS_MENU đang hoạt động (kể cả mục thêm sau này — đọc sống, không chép dòng) và KHÔNG bị hạn chế riêng (fn_HT_QuyenRieng_Bo).
      Chỉ đổi fn_HT_QuyenRieng_Them / fn_HT_QuyenRieng_Bo (thêm nhánh cho danh sách) — người ngoài danh sách không đổi (kiểm checksum).
      Tắt: sửa Bat=false hoặc bỏ tên khỏi TaiKhoan. Dữ liệu HT_QUYEN_RIENG của hienltt GIỮ nguyên (bật lại khi tắt cấu hình).
   Idempotent. Sao lưu định nghĩa 2 hàm trước khi sửa: scratchpad bk_fn_HT_QuyenRieng_*_20261211.sql (md5 cũ Them D231776F, Bo FF625F66 DEV = PROD).
   ĐÃ CHẠY: DEV 11/12 · PROD ✓ 11/12 (chủ dự án «Chạy PROD»; md5 DEV = PROD: QuyenToanMenu AFDC2E8D, Them 10FBFB4D, Bo C8C7E1B1; 73 TK chỉ hienltt đổi; menu cũ thongkequanlychi: NhomQuyenId 6D8AA260-0382-4EF3-9C3F-4790D0DD37DA, Sort 20, IsShowMenu 0)
   ============================================================================ */
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
BEGIN TRAN;

/* ---------- 0. Cấu hình ---------- */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'QUYEN_TOAN_MENU')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('QUYEN_TOAN_MENU', '{"Bat":true,"TaiKhoan":["hienltt"]}',
            N'Tài khoản được toàn bộ menu (đủ thao tác mọi mục SYS_MENU đang hoạt động, kể cả mục thêm sau này; không áp hạn chế riêng). TaiKhoan: danh sách UserName.',
            'claude:mota-smartbee-1112', GETDATE());

/* ---------- 1. Nhóm con ---------- */
DECLARE @con TABLE (Goc NVARCHAR(200), Ten NVARCHAR(200), Sort INT, Icon VARCHAR(100));
INSERT @con VALUES
 (N'Quản lý Tài chính', N'04. Lợi nhuận – Phân phối', 4, NULL),
 (N'Quản lý Tài chính', N'05. Báo cáo – Thống kê',     5, NULL),
 (N'Quản lý Tài sản',   N'05. Báo cáo – Thống kê',     5, NULL);
INSERT dbo.PHANQUYEN_NHOMQUYEN (Id, TenGoi, Sort, Icon, IsActived, ParentId)
SELECT NEWID(), x.Ten, x.Sort, x.Icon, 1, p.Id
FROM @con x JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.TenGoi = x.Goc AND p.ParentId IS NULL AND p.IsActived = 1
WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN c WHERE c.ParentId = p.Id AND c.TenGoi = x.Ten);

DECLARE @tcLn UNIQUEIDENTIFIER = (SELECT TOP 1 c.Id FROM dbo.PHANQUYEN_NHOMQUYEN c JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.Id = c.ParentId
                                  WHERE p.TenGoi = N'Quản lý Tài chính' AND p.ParentId IS NULL AND c.TenGoi = N'04. Lợi nhuận – Phân phối');
DECLARE @tcBc UNIQUEIDENTIFIER = (SELECT TOP 1 c.Id FROM dbo.PHANQUYEN_NHOMQUYEN c JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.Id = c.ParentId
                                  WHERE p.TenGoi = N'Quản lý Tài chính' AND p.ParentId IS NULL AND c.TenGoi = N'05. Báo cáo – Thống kê');
DECLARE @tsBc UNIQUEIDENTIFIER = (SELECT TOP 1 c.Id FROM dbo.PHANQUYEN_NHOMQUYEN c JOIN dbo.PHANQUYEN_NHOMQUYEN p ON p.Id = c.ParentId
                                  WHERE p.TenGoi = N'Quản lý Tài sản' AND p.ParentId IS NULL AND c.TenGoi = N'05. Báo cáo – Thống kê');
IF @tcLn IS NULL OR @tcBc IS NULL OR @tsBc IS NULL THROW 52901, N'Không tìm thấy nhóm menu Tài chính / Tài sản', 1;

/* ---------- 2. Mục mới (chép quyền Xem màn gốc) ---------- */
DECLARE @moi TABLE (Moi VARCHAR(100), Goc VARCHAR(100), Controller VARCHAR(100), Action VARCHAR(100), TenGoi NVARCHAR(200), Nhom UNIQUEIDENTIFIER, Sort INT);
INSERT @moi VALUES
 ('quanlyduan_dashboardtaichinhcontroller', 'dashboardtaichinhcontroller', 'quanlyduan',     'dashboardtaichinh', N'Lãi lỗ – Phân phối dự án',   @tcLn, 1),
 ('thongtintaisan_baocaocontroller',        'thongtintaisancontroller',    'thongtintaisan', 'baocao',            N'Báo cáo – Thống kê tài sản', @tsBc, 1);
INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT d.Moi, d.Controller, d.Action, d.TenGoi, d.Nhom, d.Sort, 1, 0, 0, 0, 0, 0, 1, 1
FROM @moi d
WHERE EXISTS (SELECT 1 FROM dbo.SYS_MENU g WHERE g.ControllerName = d.Goc AND g.IsActived = 1)
  AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = d.Moi);
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), q.VaiTroId, d.Moi, 1, 0, 0, 0, 0, 0
FROM @moi d JOIN (SELECT DISTINCT VaiTroId, ControllerName FROM dbo.PHANQUYEN WHERE IsXem = 1) q ON q.ControllerName = d.Goc
WHERE EXISTS (SELECT 1 FROM dbo.SYS_MENU x WHERE x.ControllerName = d.Moi)
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.ControllerName = d.Moi AND x.VaiTroId = q.VaiTroId);

/* ---------- 3. Mục sẵn có «Thống kê quản lý chi» → Tài chính › 05 ---------- */
UPDATE dbo.SYS_MENU SET NhomQuyenId = @tcBc, Sort = 1, IsShowMenu = 1, TenGoi = N'Báo cáo – Thống kê tài chính'
WHERE ControllerName = 'thongkequanlychicontroller' AND IsActived = 1
  AND (NhomQuyenId <> @tcBc OR ISNULL(IsShowMenu, 0) = 0 OR TenGoi <> N'Báo cáo – Thống kê tài chính');

COMMIT;
GO

/* ---------- 4. Toàn bộ menu cho tài khoản trong cấu hình QUYEN_TOAN_MENU ---------- */
CREATE OR ALTER FUNCTION dbo.fn_HT_QuyenToanMenu(@UserName VARCHAR(256))
RETURNS BIT
AS
BEGIN
    -- 11/12/2026: tài khoản có trong HT_CAUHINH_CHUNG 'QUYEN_TOAN_MENU' (Bat = true) → toàn bộ menu
    RETURN CASE WHEN EXISTS (
        SELECT 1 FROM dbo.HT_CAUHINH_CHUNG C CROSS APPLY OPENJSON(C.GiaTri, '$.TaiKhoan') J
        WHERE C.Khoa = 'QUYEN_TOAN_MENU' AND ISJSON(C.GiaTri) = 1 AND JSON_VALUE(C.GiaTri, '$.Bat') = 'true'
          AND LOWER(LTRIM(RTRIM(J.[value]))) = LOWER(LTRIM(RTRIM(ISNULL(@UserName, ''))))) THEN 1 ELSE 0 END;
END
GO

/* 07/12 lượt 3: phần CẤP THÊM riêng đang có hiệu lực (bỏ qua admin — đã toàn quyền)
   11/12: + tài khoản «toàn bộ menu» (QUYEN_TOAN_MENU) = đủ 6 thao tác mọi mục SYS_MENU đang hoạt động; gộp OR theo màn (không dòng trùng) */
CREATE OR ALTER FUNCTION dbo.fn_HT_QuyenRieng_Them(@UserId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
    SELECT X.ControllerName, MAX(X.MaThem & 1) | MAX(X.MaThem & 2) | MAX(X.MaThem & 4) | MAX(X.MaThem & 8) | MAX(X.MaThem & 16) | MAX(X.MaThem & 32) MaThem
    FROM (
        SELECT R.ControllerName, R.MaThem
        FROM dbo.HT_QUYEN_RIENG R
        JOIN dbo.TAIKHOAN T ON T.Id = R.TaiKhoanId
        WHERE R.TaiKhoanId = @UserId AND R.MaThem <> 0 AND dbo.fn_HT_QuyenRieng_MienTru(T.UserName) = 0
        UNION ALL
        SELECT SM.ControllerName, 63
        FROM dbo.SYS_MENU SM
        JOIN dbo.TAIKHOAN T ON T.Id = @UserId
        WHERE SM.IsActived = 1 AND ISNULL(SM.ControllerName, '') <> ''
          AND dbo.fn_HT_QuyenRieng_MienTru(T.UserName) = 0 AND dbo.fn_HT_QuyenToanMenu(T.UserName) = 1
    ) X
    GROUP BY X.ControllerName;
GO

/* Phần thu hẹp đang có hiệu lực của một tài khoản (bỏ qua admin)
   11/12: bỏ qua cả tài khoản «toàn bộ menu» (QUYEN_TOAN_MENU) — dữ liệu hạn chế giữ nguyên, tắt cấu hình là áp lại */
CREATE OR ALTER FUNCTION dbo.fn_HT_QuyenRieng_Bo(@UserId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
    SELECT R.ControllerName, R.MaBo
    FROM dbo.HT_QUYEN_RIENG R
    JOIN dbo.TAIKHOAN T ON T.Id = R.TaiKhoanId
    WHERE R.TaiKhoanId = @UserId AND R.MaBo <> 0 AND dbo.fn_HT_QuyenRieng_MienTru(T.UserName) = 0
      AND dbo.fn_HT_QuyenToanMenu(T.UserName) = 0;
GO

/* ---------- Phục hồi ----------
   - Tắt toàn bộ menu: UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = '{"Bat":false,"TaiKhoan":["hienltt"]}' WHERE Khoa = 'QUYEN_TOAN_MENU';
   - Hàm cũ: chạy lại scratchpad bk_fn_HT_QuyenRieng_Them/_Bo_20261211.sql (CREATE OR ALTER).
   - Menu: DELETE PHANQUYEN + SYS_MENU WHERE ControllerName IN ('quanlyduan_dashboardtaichinhcontroller','thongtintaisan_baocaocontroller');
     thongkequanlychicontroller: trả NhomQuyenId cũ (nhóm «Thống kê - Báo cáo»), IsShowMenu = 0, TenGoi = N'Thống kê quản lý chi'. */
