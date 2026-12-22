/* =====================================================================================================================
   KHOÁ DANH MỤC CON VỀ CHỈ-ADMIN (09/12/2026) — gỡ Thêm/Sửa/Xoá/Duyệt, GIỮ Xem
   Chủ dự án 09/12: «mặc định Home/DanhMuc chỉ admin» → khoá các MÀN DANH MỤC CON về admin quản lý.
   (Home/DanhMuc chặn non-admin đã làm bằng code: HomeController.DanhMuc + LeftMenu. Tệp này khoá các màn danh mục con.)
   Chủ dự án CHỌN «Loại trừ màn làm việc»: GIỮ MỞ như hiện tại 6 màn vừa mở gần đây (KHÔNG khoá):
     congvieccontroller (Công việc dự án & quy đổi — 07/12 vừa mở cho Chấm công/QL chấm công dự án/Tài chính–Kế toán),
     hesoluongcontroller (Hệ số lương — ceo đang Duyệt), kehoachmaucontroller, kehoachmau_chitietcontroller,
     giaidoanduancontroller, congviectronggiaidoancontroller.
   admin vẫn toàn quyền (BE AttributePermission bỏ kiểm khi UserName='admin') → không cần dòng PHANQUYEN cho admin.
   Áp cho MỌI vai trò/nhóm (PHANQUYEN) và MỌI quyền riêng cấp thêm (HT_QUYEN_RIENG.MaThem):
     - Gỡ Thêm(2)·Sửa(4)·Xoá(8)·Duyệt(16) = bit 30; GIỮ Xem(1)/Thống kê(32) vì combobox/tra cứu đọc dùng chung.
   Phạm vi = controller nhóm menu «Danh mục» / «07. Danh mục – Thiết lập», TRỪ nghiệp vụ (xe/báo cáo/đăng ký lịch)
     và TRỪ 6 màn làm việc giữ mở ở trên.
   KHÔNG đụng: vai trò, cấu hình hệ thống, tài khoản, loại tài khoản, cài đặt bảo mật, nhật ký, theo dõi sử dụng
     (đã phục hồi 08/12 theo yêu cầu chủ dự án — ngoài phạm vi lần này).
   Idempotent (chạy lại = 0). Sao lưu (chỉ dòng bị đổi): _bk_PHANQUYEN_dmcon_20261209, _bk_QUYENRIENG_dmcon_20261209. Phục hồi: khối cuối tệp.
   Đã chạy: DEV __/__ ; PROD __/__ (chủ dự án 09/12 «Khoá DM con PROD» + chọn loại trừ màn làm việc).
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @giuMo TABLE (C VARCHAR(256) PRIMARY KEY);
INSERT @giuMo VALUES
  ('congvieccontroller'),('hesoluongcontroller'),('kehoachmaucontroller'),
  ('kehoachmau_chitietcontroller'),('giaidoanduancontroller'),('congviectronggiaidoancontroller');

DECLARE @c TABLE (C VARCHAR(256) PRIMARY KEY, Bo INT);   -- Bo = bit bị gỡ (30 = Thêm+Sửa+Xoá+Duyệt)
INSERT @c (C, Bo)
SELECT DISTINCT m.ControllerName, 30
FROM dbo.SYS_MENU m JOIN dbo.PHANQUYEN_NHOMQUYEN n ON n.Id = m.NhomQuyenId
WHERE m.IsActived = 1 AND n.TenGoi IN (N'Danh mục', N'07. Danh mục – Thiết lập')
  AND m.ControllerName NOT IN ('quanlyxecontroller', 'baocaocongtaccontroller', 'dangkylichcongtac_thanhphan')
  AND m.ControllerName NOT IN (SELECT C FROM @giuMo);

BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_PHANQUYEN_dmcon_20261209') IS NULL
        SELECT p.*, NgaySaoLuu = GETDATE() INTO dbo._bk_PHANQUYEN_dmcon_20261209
        FROM dbo.PHANQUYEN p JOIN @c c ON c.C = p.ControllerName
        WHERE p.IsThem = 1 OR p.IsCapNhat = 1 OR p.IsXoa = 1 OR p.IsDuyet = 1;
    IF OBJECT_ID('dbo._bk_QUYENRIENG_dmcon_20261209') IS NULL
        SELECT r.*, NgaySaoLuu = GETDATE() INTO dbo._bk_QUYENRIENG_dmcon_20261209
        FROM dbo.HT_QUYEN_RIENG r JOIN @c c ON c.C = r.ControllerName WHERE ISNULL(r.MaThem, 0) & c.Bo <> 0;

    UPDATE p SET IsThem = 0, IsCapNhat = 0, IsXoa = 0, IsDuyet = 0
    FROM dbo.PHANQUYEN p JOIN @c c ON c.C = p.ControllerName
    WHERE p.IsThem = 1 OR p.IsCapNhat = 1 OR p.IsXoa = 1 OR p.IsDuyet = 1;
    DECLARE @soPq INT = @@ROWCOUNT;

    UPDATE r SET MaThem = ISNULL(r.MaThem, 0) & ~c.Bo,
                 LyDo = LEFT(ISNULL(r.LyDo + N' · ', N'') + N'khoá danh mục con 09/12', 500),
                 NguoiSua = 'claude:khoa-dmcon', NgaySua = GETDATE()
    FROM dbo.HT_QUYEN_RIENG r JOIN @c c ON c.C = r.ControllerName WHERE ISNULL(r.MaThem, 0) & c.Bo <> 0;
    DECLARE @soQr INT = @@ROWCOUNT;
COMMIT;

SELECT SoControllerKhoa = (SELECT COUNT(*) FROM @c), DongPhanQuyenDoi = @soPq, DongQuyenRiengDoi = @soQr;
-- Kiểm: còn vai trò/nhóm nào ngoài admin có quyền quản lý danh mục con? (kỳ vọng 0)
SELECT ConLai = COUNT(*) FROM dbo.PHANQUYEN p JOIN @c c ON c.C = p.ControllerName
WHERE p.IsThem = 1 OR p.IsCapNhat = 1 OR p.IsXoa = 1 OR p.IsDuyet = 1;

/* ===== PHỤC HỒI (bỏ comment để chạy) =====
BEGIN TRAN;
  UPDATE p SET IsThem = b.IsThem, IsCapNhat = b.IsCapNhat, IsXoa = b.IsXoa, IsDuyet = b.IsDuyet
  FROM dbo.PHANQUYEN p JOIN dbo._bk_PHANQUYEN_dmcon_20261209 b ON b.Id = p.Id;
  UPDATE r SET MaThem = b.MaThem, LyDo = b.LyDo, NguoiSua = b.NguoiSua, NgaySua = b.NgaySua
  FROM dbo.HT_QUYEN_RIENG r JOIN dbo._bk_QUYENRIENG_dmcon_20261209 b ON b.TaiKhoanId = r.TaiKhoanId AND b.ControllerName = r.ControllerName;
COMMIT;
*/
