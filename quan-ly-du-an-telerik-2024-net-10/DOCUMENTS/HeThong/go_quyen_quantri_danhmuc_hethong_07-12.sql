/* =====================================================================================================================
   GỠ QUYỀN QUẢN TRỊ: DANH MỤC · HỆ THỐNG · QUẢN TRỊ · MENU — CHỈ CÒN TÀI KHOẢN admin (07/12/2026 khuya)
   Chủ dự án: «hãy remove ra tất cả những ai có quyền quản lý danh mục, hệ thống, admininstrator và menu (trừ tài khoản admin)».
   admin vẫn toàn quyền (BE AttributePermission bỏ qua kiểm khi UserName = admin) → không cần dòng PHANQUYEN.
   Áp cho MỌI vai trò / nhóm quyền (PHANQUYEN) và MỌI quyền riêng cấp thêm (HT_QUYEN_RIENG.MaThem):
     A. Bỏ HẾT (cả Xem) — màn quản trị thuần: Vai trò (phân quyền), Loại tài khoản, Cài đặt bảo mật, Nhật ký, Theo dõi sử dụng.
     B. Bỏ quyền QUẢN LÝ (Thêm 2 · Sửa 4 · Xoá 8 · Duyệt 16), GIỮ Xem/Thống kê — vì màn nghiệp vụ còn gọi API đọc của các chức năng này:
        Tài khoản (get-phong-ban-by-id cần Xem), Cấu hình hệ thống (chung-doc, hướng dẫn cần Xem),
        mọi danh mục thuộc nhóm menu «Danh mục» và «07. Danh mục – Thiết lập» (combobox/tra cứu cần Xem).
     Không đụng: «Thông báo» (bảng tin / chat / ghi chú mọi người dùng), «Quản lý xe», «Báo cáo công tác», «Đăng ký lịch công tác» (nghiệp vụ, chỉ nằm trong nhóm menu Danh mục).
     Menu (/Menu), Nhóm quyền (/NhomQuyen), Email: không có dòng PHANQUYEN nào → đã chỉ admin.
   LƯU Ý: chạy lại `phanquyen_nhomchucnang_07-12.sql` sẽ CẤP LẠI quyền danh mục cho các «Nhóm · …» → sau đó phải chạy lại tệp này.
   Idempotent. Sao lưu: _bk_PHANQUYEN_quantri_20261207, _bk_QUYENRIENG_quantri_20261207 (chỉ dòng bị đổi). Phục hồi: khối cuối tệp.
   Đã chạy: DEV 07/12/2026 ✓ (43 chức năng, 138 dòng PHANQUYEN + 4 quyền riêng; lần 2 = 0; sau chạy không ai ngoài admin còn quyền) · PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD cả hai»; 40 chức năng, 182 dòng PHANQUYEN + 2 quyền riêng; trước 33 người có quyền → sau 0 ngoài admin; chạy lại = 0)
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @c TABLE (C VARCHAR(256) PRIMARY KEY, Bo INT);   -- Bo = bit bị gỡ
INSERT @c VALUES ('vaitrocontroller',63),('loaitaikhoancontroller',63),('caidatbaomatcontroller',63),('nhatkycontroller',63),('nhatky_theodoisudungcontroller',63),
                 ('taikhoancontroller',30),('cauhinhhethongcontroller',30);
INSERT @c SELECT DISTINCT m.ControllerName, 30
FROM dbo.SYS_MENU m JOIN dbo.PHANQUYEN_NHOMQUYEN n ON n.Id = m.NhomQuyenId
WHERE m.IsActived = 1 AND n.TenGoi IN (N'Danh mục', N'07. Danh mục – Thiết lập')
  AND m.ControllerName NOT IN ('quanlyxecontroller', 'baocaocongtaccontroller', 'dangkylichcongtac_thanhphan')
  AND m.ControllerName NOT IN (SELECT C FROM @c);

BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_PHANQUYEN_quantri_20261207') IS NULL
        SELECT p.*, NgaySaoLuu = GETDATE() INTO dbo._bk_PHANQUYEN_quantri_20261207
        FROM dbo.PHANQUYEN p JOIN @c c ON c.C = p.ControllerName
        WHERE (c.Bo & 1 = 1 AND (p.IsXem = 1 OR p.IsThongKe = 1)) OR p.IsThem = 1 OR p.IsCapNhat = 1 OR p.IsXoa = 1 OR p.IsDuyet = 1;
    IF OBJECT_ID('dbo._bk_QUYENRIENG_quantri_20261207') IS NULL
        SELECT r.*, NgaySaoLuu = GETDATE() INTO dbo._bk_QUYENRIENG_quantri_20261207
        FROM dbo.HT_QUYEN_RIENG r JOIN @c c ON c.C = r.ControllerName WHERE ISNULL(r.MaThem, 0) & c.Bo <> 0;

    UPDATE p SET IsThem = 0, IsCapNhat = 0, IsXoa = 0, IsDuyet = 0,
                 IsXem = CASE WHEN c.Bo & 1 = 1 THEN 0 ELSE p.IsXem END, IsThongKe = CASE WHEN c.Bo & 32 = 32 THEN 0 ELSE p.IsThongKe END
    FROM dbo.PHANQUYEN p JOIN @c c ON c.C = p.ControllerName
    WHERE (c.Bo & 1 = 1 AND (p.IsXem = 1 OR p.IsThongKe = 1)) OR p.IsThem = 1 OR p.IsCapNhat = 1 OR p.IsXoa = 1 OR p.IsDuyet = 1;
    DECLARE @soPq INT = @@ROWCOUNT;

    UPDATE r SET MaThem = ISNULL(r.MaThem, 0) & ~c.Bo, LyDo = LEFT(ISNULL(r.LyDo + N' · ', N'') + N'gỡ quyền quản trị 07/12', 500), NguoiSua = 'claude:go-quantri', NgaySua = GETDATE()
    FROM dbo.HT_QUYEN_RIENG r JOIN @c c ON c.C = r.ControllerName WHERE ISNULL(r.MaThem, 0) & c.Bo <> 0;
    DECLARE @soQr INT = @@ROWCOUNT;
COMMIT;
SELECT SoChucNang = (SELECT COUNT(*) FROM @c), DongPhanQuyenDoi = @soPq, DongQuyenRiengDoi = @soQr;

/* ===== PHỤC HỒI =====
BEGIN TRAN;
  UPDATE p SET IsXem = b.IsXem, IsThem = b.IsThem, IsCapNhat = b.IsCapNhat, IsXoa = b.IsXoa, IsDuyet = b.IsDuyet, IsThongKe = b.IsThongKe
  FROM dbo.PHANQUYEN p JOIN dbo._bk_PHANQUYEN_quantri_20261207 b ON b.Id = p.Id;
  UPDATE r SET MaThem = b.MaThem, LyDo = b.LyDo, NguoiSua = b.NguoiSua, NgaySua = b.NgaySua
  FROM dbo.HT_QUYEN_RIENG r JOIN dbo._bk_QUYENRIENG_quantri_20261207 b ON b.TaiKhoanId = r.TaiKhoanId AND b.ControllerName = r.ControllerName;
COMMIT;
*/
