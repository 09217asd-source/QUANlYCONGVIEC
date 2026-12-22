/* =====================================================================================================================
   «Nhóm · Hỗ trợ quản lý (như admin)» + gán hieutc (Từ Công Hiếu) — 10/12/2026
   Chủ dự án: «phân cho hieutc được thực hiện như quyền admin các chức năng để phụ công tác quản lý trên PROD»
   → chọn «Nghiệp vụ như admin»: cộng MỌI chức năng nghiệp vụ đủ thao tác (Xem/Thêm/Sửa/Xoá/Duyệt/Thống kê theo SYS_MENU.Co*),
     nhưng phần QUẢN TRỊ vẫn chỉ admin (giữ quy tắc 07/12 + 09/12):
       • nhóm menu «Hệ thống» (vaitro, loaitaikhoan, caidatbaomat, taikhoan, cauhinhhethong, nhatky, nhatky_theodoisudung) + Cơ cấu tổ chức
         (thongtinnhansu_khaibaotochuc) → KHÔNG cấp;
       • danh mục con (cùng tiêu chí khoa_danhmuc_con_chi_admin_09-12.sql: nhóm «Danh mục»/«07. Danh mục – Thiết lập», trừ xe / báo cáo /
         đăng ký lịch + 6 màn làm việc giữ mở) → chỉ Xem + Thống kê.
   Cơ chế: nhóm cộng dồn HT_TAIKHOAN_NHOMQUYEN (vai trò tên «Nhóm · …») — chỉ CỘNG, không bớt quyền nào hiện có; vai trò chính giữ nguyên.
   Hạn chế riêng HT_QUYEN_RIENG của hieutc (PROD: dashboardtaichinh bỏ 63) KHÔNG đụng — hạn chế riêng thắng mọi nhóm.
   Chức năng viết cứng theo fn_HT_LaCeo / UserName = 'admin' trong code không đi theo nhóm (không đổi).
   Idempotent: chạy lại → cập nhật lại bộ quyền của nhóm theo SYS_MENU hiện tại, không trùng dòng.
   Đã chạy: DEV 10/12 · PROD 10/12 (chủ dự án yêu cầu trực tiếp trên PROD).
   Phục hồi (bỏ toàn bộ):
     DELETE n FROM dbo.HT_TAIKHOAN_NHOMQUYEN n JOIN dbo.VAITRO v ON v.Id = n.VaiTroId WHERE v.TenGoi = N'Nhóm · Hỗ trợ quản lý (như admin)';
     DELETE p FROM dbo.PHANQUYEN p JOIN dbo.VAITRO v ON v.Id = p.VaiTroId WHERE v.TenGoi = N'Nhóm · Hỗ trợ quản lý (như admin)';
     UPDATE dbo.VAITRO SET IsDeleted = 1, IsActived = 0, NgayXoa = GETDATE(), NguoiXoa = 'phuchoi' WHERE TenGoi = N'Nhóm · Hỗ trợ quản lý (như admin)';
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @ten NVARCHAR(200) = N'Nhóm · Hỗ trợ quản lý (như admin)', @u NVARCHAR(50) = N'claude:hotro-ql-1012';
DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hieutc' AND ISNULL(IsDeleted, 0) = 0);
IF @tk IS NULL THROW 50001, N'Không thấy tài khoản hieutc.', 1;

DECLARE @giuMo TABLE (C VARCHAR(256) PRIMARY KEY);
INSERT @giuMo VALUES ('congvieccontroller'),('hesoluongcontroller'),('kehoachmaucontroller'),('kehoachmau_chitietcontroller'),('giaidoanduancontroller'),('congviectronggiaidoancontroller');
DECLARE @dm TABLE (C VARCHAR(256) PRIMARY KEY);   -- danh mục con: chỉ Xem + Thống kê
INSERT @dm SELECT DISTINCT m.ControllerName FROM dbo.SYS_MENU m JOIN dbo.PHANQUYEN_NHOMQUYEN n ON n.Id = m.NhomQuyenId
WHERE m.IsActived = 1 AND n.TenGoi IN (N'Danh mục', N'07. Danh mục – Thiết lập')
  AND m.ControllerName NOT IN ('quanlyxecontroller', 'baocaocongtaccontroller', 'dangkylichcongtac_thanhphan') AND m.ControllerName NOT IN (SELECT C FROM @giuMo);
DECLARE @qt TABLE (C VARCHAR(256) PRIMARY KEY);   -- quản trị: không cấp
INSERT @qt SELECT DISTINCT m.ControllerName FROM dbo.SYS_MENU m JOIN dbo.PHANQUYEN_NHOMQUYEN n ON n.Id = m.NhomQuyenId WHERE n.TenGoi = N'Hệ thống' AND m.ControllerName IS NOT NULL;
INSERT @qt SELECT C FROM (VALUES ('vaitrocontroller'),('loaitaikhoancontroller'),('caidatbaomatcontroller'),('taikhoancontroller'),('cauhinhhethongcontroller'),
                                 ('nhatkycontroller'),('nhatky_theodoisudungcontroller'),('thongtinnhansu_khaibaotochuccontroller')) v(C) WHERE C NOT IN (SELECT C FROM @qt);

-- bộ quyền: mọi chức năng trong SYS_MENU (bit theo Co*) ∪ chức năng chỉ có trong PHANQUYEN (đủ bit)
DECLARE @q TABLE (C VARCHAR(256) PRIMARY KEY, X BIT, T BIT, S BIT, Xo BIT, D BIT, TK BIT);
INSERT @q SELECT m.ControllerName, MAX(CAST(ISNULL(m.CoXem, 1) AS INT)), MAX(CAST(ISNULL(m.CoThem, 1) AS INT)), MAX(CAST(ISNULL(m.CoCapNhat, 1) AS INT)),
                 MAX(CAST(ISNULL(m.CoXoa, 1) AS INT)), MAX(CAST(ISNULL(m.CoDuyet, 1) AS INT)), MAX(CAST(ISNULL(m.CoThongKe, 1) AS INT))
FROM dbo.SYS_MENU m WHERE m.IsActived = 1 AND NULLIF(m.ControllerName, '') IS NOT NULL GROUP BY m.ControllerName;
INSERT @q SELECT DISTINCT p.ControllerName, 1, 1, 1, 1, 1, 1 FROM dbo.PHANQUYEN p
WHERE NULLIF(p.ControllerName, '') IS NOT NULL AND p.ControllerName NOT LIKE 'qr:%' AND p.ControllerName NOT IN (SELECT C FROM @q);
DELETE @q WHERE C IN (SELECT C FROM @qt);
UPDATE @q SET T = 0, S = 0, Xo = 0, D = 0 WHERE C IN (SELECT C FROM @dm);
UPDATE @q SET X = 1;   -- có dòng là được xem

BEGIN TRAN;
    DECLARE @vt UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = @ten AND ISNULL(IsDeleted, 0) = 0);
    IF @vt IS NULL
    BEGIN
        SET @vt = NEWID();
        INSERT dbo.VAITRO (Id, TenGoi, NgayTao, NguoiTao, IsActived, IsDeleted) VALUES (@vt, @ten, GETDATE(), @u, 1, 0);
    END
    DELETE dbo.PHANQUYEN WHERE VaiTroId = @vt AND ControllerName NOT IN (SELECT C FROM @q);
    UPDATE p SET IsXem = q.X, IsThem = q.T, IsCapNhat = q.S, IsXoa = q.Xo, IsDuyet = q.D, IsThongKe = q.TK
    FROM dbo.PHANQUYEN p JOIN @q q ON q.C = p.ControllerName WHERE p.VaiTroId = @vt;
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), @vt, q.C, q.X, q.T, q.S, q.Xo, q.D, q.TK FROM @q q
    WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @vt AND p.ControllerName = q.C);
    IF NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN WHERE TaiKhoanId = @tk AND VaiTroId = @vt)
        INSERT dbo.HT_TAIKHOAN_NHOMQUYEN (TaiKhoanId, VaiTroId, NguoiSua, NgaySua) VALUES (@tk, @vt, @u, GETDATE());
COMMIT;

SELECT (SELECT COUNT(*) FROM dbo.PHANQUYEN WHERE VaiTroId = @vt) AS SoChucNang,
       (SELECT COUNT(*) FROM dbo.PHANQUYEN WHERE VaiTroId = @vt AND IsThem = 0 AND IsCapNhat = 0) AS SoChiXem,
       (SELECT COUNT(*) FROM dbo.PHANQUYEN p JOIN @qt q ON q.C = p.ControllerName WHERE p.VaiTroId = @vt) AS SoQuanTriLot,
       (SELECT COUNT(*) FROM dbo.HT_TAIKHOAN_NHOMQUYEN WHERE VaiTroId = @vt) AS SoNguoi;
