/* ============================================================================
   «Điểm danh hôm nay» thành CHỨC NĂNG SYS_MENU trong nhóm «Chấm công – Sản lượng dự án» — 12/12/2026
   Chủ dự án 12/12 tối: «Trong nhóm Chấm công – Sản lượng: bổ sung thêm chức năng menu Điểm danh hôm nay cho Ban Giám đốc».
   Theo nguyên tắc 12/12 «mọi quyền do admin chủ động phân công» (DOCUMENTS/ClaudeMemory/nguyentac-quyen-admin-phancong-1212.md):
   - Dòng SYS_MENU 'home_menudiemdanhhomnaycontroller' (home/menudiemdanhhomnay, chỉ cột Xem, IsShowMenu = 1, nhóm Chấm công – SL).
     FE HomeController.DiemDanhHomNay.cs chuyển /Home/MenuDiemDanhHomNay → /Home/Index?sbddhn=1 (sb-ddhn.js tự mở bảng; bấm từ menu mở tại chỗ).
     Admin bật / tắt ở Quản trị hệ thống › Vai trò (Phân quyền vai trò / nhóm / từng người), dòng «Điểm danh hôm nay».
   - dbo.fn_CC_DDHN_CoQuyen = ceo  HOẶC  uỷ quyền từ ceo như cũ  HOẶC  quyền Xem chức năng mới (fn_HT_QuyenHieuLuc_Ma — vai trò ∪ nhóm ∪ cấp riêng
     − hạn chế riêng)  HOẶC  admin (toàn quyền hệ thống theo luật chung fn_HT_QuyenRieng_MienTru — menu admin vốn dựng đủ SYS_MENU). Biểu tượng 🕘 header + mục menu + mọi lệnh ddhn-* đều theo hàm này. Quản lý uỷ quyền (QuanLy) và chuông nhắc hằng ngày
     (ddhn-nhac: ceo + người nhận uỷ quyền) KHÔNG đổi.
   - Cấp sẵn Xem bằng sp_HT_QuyenRieng_Luu (HT_QUYEN_RIENG.MaThem, nhật ký _LS, lô phục hồi; sao lưu _bk_HT_QUYEN_RIENG_ddhn_20261212) cho Ban Giám đốc
     (fn_QCV_LaBanGiamDoc, Cấu hình chung) trừ admin (toàn quyền sẵn): PROD 12/12 = ceo, hienltt. Chỉ cấp khi dòng SYS_MENU vừa thêm (chạy lại không cấp lại).
   Không vai trò nào đổi quyền. Chạy SQL trước hay sau deploy FE đều được (FE cũ: mục menu mở /Home/MenuDiemDanhHomNay chưa có → nên deploy FE cùng đợt;
   nếu SQL chạy trước FE thì mục menu hiện cho ceo/hienltt nhưng bấm ra trang 404 tới khi deploy FE).
   Idempotent.
   ĐÃ CHẠY: DEV ✓ 12/12 · PROD ✓ 12/12 (chủ dự án «chạy PROD»; cấp ceo + hienltt 2 lô; xem được ceo, admin, hienltt; md5 hàm DEV = PROD A5F4D755, trước sửa A97BEF3B)
   PHỤC HỒI (cuối tệp).
   ============================================================================ */
SET NOCOUNT ON;
DECLARE @Ma varchar(100) = 'home_menudiemdanhhomnaycontroller';
DECLARE @Nhom uniqueidentifier = ISNULL((SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'chamcongnhansuchinhlycontroller'),
                                        'D1EC8751-31B9-4BEF-8F89-DE5D99DC8739');   -- nhóm «Chấm công – Sản lượng dự án»

-- 0. Sao lưu (một lần)
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_ddhn_20261212') IS NULL SELECT * INTO dbo._bk_HT_QUYEN_RIENG_ddhn_20261212 FROM dbo.HT_QUYEN_RIENG;

-- 1. Dòng SYS_MENU (cấp sẵn CHỈ khi dòng vừa thêm lần này — chạy lại không cấp lại cho người admin đã tắt)
DECLARE @Moi bit = 0;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma)
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES (@Ma, 'home', 'menudiemdanhhomnay', N'Điểm danh hôm nay', @Nhom, 10, 1, 0, 0, 0, 0, 0, 1, 1);
    SET @Moi = 1;
END

-- 2. Ban Giám đốc (Cấu hình chung BAN_GIAMDOC: PROD = ceo, admin, hienltt) trừ admin (toàn quyền, sp_HT_QuyenRieng_Luu không nhận admin)
DECLARE @Cap TABLE (TaiKhoanId uniqueidentifier, UserName varchar(256));
INSERT @Cap
SELECT a.Id, a.UserName FROM dbo.TAIKHOAN a
WHERE @Moi = 1 AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.UserName IS NOT NULL
  AND dbo.fn_HT_QuyenRieng_MienTru(a.UserName) = 0
  AND dbo.fn_QCV_LaBanGiamDoc(a.UserName) = 1;

-- 3. Ghi qua sp_HT_QuyenRieng_Luu (mỗi người một lô, có nhật ký HT_QUYEN_RIENG_LS — phục hồi theo lô ở Phân quyền từng người)
DECLARE @Id uniqueidentifier, @Json nvarchar(max);
DECLARE @KQ TABLE (SoThayDoi int, Lo varchar(36), UserName varchar(256));
DECLARE cu CURSOR LOCAL FAST_FORWARD FOR
    SELECT c.TaiKhoanId, (SELECT @Ma AS c, 1 | ISNULL(r.MaThem, 0) AS t FOR JSON PATH)
    FROM @Cap c LEFT JOIN dbo.HT_QUYEN_RIENG r ON r.TaiKhoanId = c.TaiKhoanId AND r.ControllerName = @Ma;
OPEN cu; FETCH NEXT FROM cu INTO @Id, @Json;
WHILE @@FETCH_STATUS = 0
BEGIN
    INSERT @KQ EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @Id, @iJson = @Json,
        @iLyDo = N'12/12/2026 chủ dự án: «Điểm danh hôm nay» thành chức năng menu nhóm Chấm công – Sản lượng cho Ban Giám đốc — cấp sẵn Xem';
    FETCH NEXT FROM cu INTO @Id, @Json;
END
CLOSE cu; DEALLOCATE cu;
SELECT DongMoi = @Moi, SoNguoiCap = (SELECT COUNT(*) FROM @Cap), Nguoi = (SELECT STRING_AGG(UserName, ', ') FROM @Cap), SoLo = (SELECT COUNT(*) FROM @KQ WHERE SoThayDoi > 0);
GO

/* Có quyền xem «Điểm danh hôm nay»: ceo · uỷ quyền còn hiệu lực từ ceo (toàn bộ / phạm vi 'diemdanhhomnay') ·
   quyền Xem chức năng SYS_MENU 'home_menudiemdanhhomnaycontroller' (admin phân công ở Phân quyền) · admin (toàn quyền hệ thống) */
CREATE OR ALTER FUNCTION dbo.fn_CC_DDHN_CoQuyen (@u NVARCHAR(256))
RETURNS BIT
AS
BEGIN
    IF dbo.fn_HT_LaCeo(@u) = 1 RETURN 1;
    IF EXISTS (SELECT 1
               FROM dbo.TAIKHOAN me
               JOIN dbo.fn_HT_UYQUYEN_HieuLuc() U ON U.NguoiNhanId = me.Id
               JOIN dbo.TAIKHOAN a ON a.Id = U.NguoiUyQuyenId
               WHERE me.UserName = @u AND ISNULL(me.IsDeleted, 0) = 0 AND ISNULL(me.IsActived, 1) = 1
                 AND dbo.fn_HT_LaCeo(a.UserName) = 1
                 AND (U.ToanBo = 1 OR EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN_PHAMVI P WHERE P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay' AND P.IsXem = 1)))
        RETURN 1;
    -- 12/12/2026: chức năng SYS_MENU (Phân quyền vai trò / nhóm / từng người) — tài khoản còn hoạt động
    IF EXISTS (SELECT 1 FROM dbo.TAIKHOAN me WHERE me.UserName = @u AND ISNULL(me.IsDeleted, 0) = 0 AND ISNULL(me.IsActived, 1) = 1
               AND (dbo.fn_HT_QuyenRieng_MienTru(me.UserName) = 1   -- admin toàn quyền hệ thống (luật chung, như FE ToanQuyenCeo / menu admin)
                    OR dbo.fn_HT_QuyenHieuLuc_Ma(me.UserName, 'home_menudiemdanhhomnaycontroller') & 1 = 1))
        RETURN 1;
    RETURN 0;
END
GO

-- Kiểm: ai xem được «Điểm danh hôm nay» + nguồn
SELECT a.UserName, dbo.fn_CC_DDHN_CoQuyen(a.UserName) AS Xem, dbo.fn_HT_LaCeo(a.UserName) AS LaCeo,
       dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'home_menudiemdanhhomnaycontroller') AS MaQuyen, dbo.fn_QCV_LaBanGiamDoc(a.UserName) AS BanGiamDoc
FROM dbo.TAIKHOAN a
WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND dbo.fn_CC_DDHN_CoQuyen(a.UserName) = 1;
GO

/* ===== PHỤC HỒI =====
-- 1) bỏ quyền riêng đã cấp (chỉ chức năng này; bản sao lưu trước không có dòng nào của nó):
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'home_menudiemdanhhomnaycontroller';
DELETE FROM dbo.PHANQUYEN      WHERE ControllerName = 'home_menudiemdanhhomnaycontroller';
DELETE FROM dbo.SYS_MENU       WHERE ControllerName = 'home_menudiemdanhhomnaycontroller';
-- 2) hàm về bản 11/12: chạy lại đoạn fn_CC_DDHN_CoQuyen trong DOCUMENTS/ChamCong/CongTy/cc_diemdanh_homnay_ceo_11-12.sql
--    (nếu chưa làm bước 2, hàm vẫn chạy đúng: không còn dòng quyền → chỉ ceo / uỷ quyền / admin)
*/
