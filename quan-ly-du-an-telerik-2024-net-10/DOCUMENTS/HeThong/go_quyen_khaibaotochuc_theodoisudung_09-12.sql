/* =====================================================================================================================
   GỠ QUYỀN 2 CHỨC NĂNG VỀ CHỈ-ADMIN (09/12/2026) — gỡ HẾT quyền (cả Xem) cho non-admin
   Chủ dự án 09/12: «bỏ những quyền đối những chức năng của người dùng (trừ admin) trên PROD:
     thongtinnhansu/khaibaotochuc ; nhatky/theodoisudung».
   Hai controller RIÊNG (không đụng màn HR chính thongtinnhansucontroller):
     - thongtinnhansu_khaibaotochuccontroller (Cơ cấu tổ chức) — màn khai báo tổ chức, quản trị.
     - nhatky_theodoisudungcontroller (Theo dõi sử dụng) — nhật ký kiểm toán, quản trị.
   admin vẫn toàn quyền (BE AttributePermission bỏ kiểm khi UserName='admin') → không cần dòng PHANQUYEN.
   Gỡ HẾT (bit 63 = Xem+Thêm+Sửa+Xoá+Duyệt+Thống kê) ở MỌI vai trò/nhóm (PHANQUYEN) và MỌI quyền riêng cấp thêm (MaThem).
   Idempotent (chạy lại = 0). Sao lưu (chỉ dòng đổi): _bk_PHANQUYEN_2cn_20261209, _bk_QUYENRIENG_2cn_20261209. Phục hồi: khối cuối tệp.
   Đã chạy: DEV __/__ ; PROD __/__ (chủ dự án 09/12 nêu rõ «trên PROD»).
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @c TABLE (C VARCHAR(256) PRIMARY KEY, Bo INT);
INSERT @c VALUES ('thongtinnhansu_khaibaotochuccontroller', 63), ('nhatky_theodoisudungcontroller', 63);

BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_PHANQUYEN_2cn_20261209') IS NULL
        SELECT p.*, NgaySaoLuu = GETDATE() INTO dbo._bk_PHANQUYEN_2cn_20261209
        FROM dbo.PHANQUYEN p JOIN @c c ON c.C = p.ControllerName
        WHERE p.IsXem = 1 OR p.IsThem = 1 OR p.IsCapNhat = 1 OR p.IsXoa = 1 OR p.IsDuyet = 1 OR p.IsThongKe = 1;
    IF OBJECT_ID('dbo._bk_QUYENRIENG_2cn_20261209') IS NULL
        SELECT r.*, NgaySaoLuu = GETDATE() INTO dbo._bk_QUYENRIENG_2cn_20261209
        FROM dbo.HT_QUYEN_RIENG r JOIN @c c ON c.C = r.ControllerName WHERE ISNULL(r.MaThem, 0) & c.Bo <> 0;

    UPDATE p SET IsXem = 0, IsThem = 0, IsCapNhat = 0, IsXoa = 0, IsDuyet = 0, IsThongKe = 0
    FROM dbo.PHANQUYEN p JOIN @c c ON c.C = p.ControllerName
    WHERE p.IsXem = 1 OR p.IsThem = 1 OR p.IsCapNhat = 1 OR p.IsXoa = 1 OR p.IsDuyet = 1 OR p.IsThongKe = 1;
    DECLARE @soPq INT = @@ROWCOUNT;

    UPDATE r SET MaThem = ISNULL(r.MaThem, 0) & ~c.Bo,
                 LyDo = LEFT(ISNULL(r.LyDo + N' · ', N'') + N'gỡ quyền 2 chức năng 09/12', 500),
                 NguoiSua = 'claude:go-2cn', NgaySua = GETDATE()
    FROM dbo.HT_QUYEN_RIENG r JOIN @c c ON c.C = r.ControllerName WHERE ISNULL(r.MaThem, 0) & c.Bo <> 0;
    DECLARE @soQr INT = @@ROWCOUNT;
COMMIT;

SELECT DongPhanQuyenDoi = @soPq, DongQuyenRiengDoi = @soQr;
-- Kiểm: còn ai ngoài admin có quyền 2 chức năng này? (kỳ vọng 0)
SELECT ConLai = COUNT(*) FROM dbo.PHANQUYEN p JOIN @c c ON c.C = p.ControllerName
WHERE p.IsXem = 1 OR p.IsThem = 1 OR p.IsCapNhat = 1 OR p.IsXoa = 1 OR p.IsDuyet = 1 OR p.IsThongKe = 1;

/* ===== PHỤC HỒI (bỏ comment để chạy) =====
BEGIN TRAN;
  UPDATE p SET IsXem=b.IsXem, IsThem=b.IsThem, IsCapNhat=b.IsCapNhat, IsXoa=b.IsXoa, IsDuyet=b.IsDuyet, IsThongKe=b.IsThongKe
  FROM dbo.PHANQUYEN p JOIN dbo._bk_PHANQUYEN_2cn_20261209 b ON b.Id = p.Id;
  UPDATE r SET MaThem=b.MaThem, LyDo=b.LyDo, NguoiSua=b.NguoiSua, NgaySua=b.NgaySua
  FROM dbo.HT_QUYEN_RIENG r JOIN dbo._bk_QUYENRIENG_2cn_20261209 b ON b.TaiKhoanId=r.TaiKhoanId AND b.ControllerName=r.ControllerName;
COMMIT;
*/
