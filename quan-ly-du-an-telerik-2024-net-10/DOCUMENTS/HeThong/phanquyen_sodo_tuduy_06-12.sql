/* =====================================================================================================================
   06/12/2026 — CẤU HÌNH HỆ THỐNG › tab «Sơ đồ phân quyền»: sơ đồ tư duy phân quyền chức năng toàn bộ người dùng
   Vai trò (VAITRO) → tài khoản (TAIKHOAN.VaiTroId) → chức năng (SYS_MENU) → quyền Xem/Thêm/Sửa/Xoá/Duyệt/Thống kê (PHANQUYEN)
   + uỷ quyền đang hiệu lực (fn_HT_UYQUYEN_HieuLuc + HT_UYQUYEN_PHAMVI) + đặc quyền ceo/admin (dbo.fn_HT_LaCeo, cờ ADMIN_LA_CEO).
   Quyền phân hệ dùng chung (MODELS.COMMON.PhanHeQuyen) do BE gửi kèm (danh sách ở C#, không ở DB).
   CHỈ ĐỌC. Quyền: BE CauHinhHeThongController (XEM) — dùng chung quyền trang Cấu hình hệ thống; FE/BE chỉ cho ceo/admin (fn_HT_LaCeo).
   CREATE OR ALTER — y hệt PROD + DEV.
   Đã chạy: DEV 06/12/2026  ·  PROD 06/12/2026 (chủ dự án «chạy PROD»; md5 6DF8FEFAD38B8B4C8220DDC832F38CD4 = DEV; chỉ đọc — PROD: 17 vai trò, 79 TK, 132 chức năng)
   R1 tổng · R2 vai trò · R3 tài khoản · R4 quyền theo vai trò · R5 chức năng (SYS_MENU) · R6 uỷ quyền hiệu lực · R7 quyền riêng thu hẹp (07/12)
   07/12/2026: thêm R7 — DEV 07/12; PROD 07/12/2026 (chủ dự án «Chạy lên PROD»; md5 OBJECT_DEFINITION DEV = PROD 22/22 đối tượng; quyền hiệu lực 25 TK PROD y hệt trước; sao lưu _saoluu_quyen_rieng_PROD_truoc_chay_07-12.sql) — md5 sp_HT_PhanQuyen_SoDo 34DB3278A1735E08B5C739E9759551F7
   Ma = bit: 1 Xem · 2 Thêm · 4 Sửa · 8 Xoá · 16 Duyệt · 32 Thống kê
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhanQuyen_SoDo
AS
BEGIN
    SET NOCOUNT ON;

    SELECT t.Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, t.VaiTroId, t.DonViId, t.PhongBanId
    INTO #tk
    FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1;

    SELECT p.VaiTroId, p.ControllerName,
           CASE WHEN p.IsXem = 1 THEN 1 ELSE 0 END + CASE WHEN p.IsThem = 1 THEN 2 ELSE 0 END + CASE WHEN p.IsCapNhat = 1 THEN 4 ELSE 0 END
         + CASE WHEN p.IsXoa = 1 THEN 8 ELSE 0 END + CASE WHEN p.IsDuyet = 1 THEN 16 ELSE 0 END + CASE WHEN p.IsThongKe = 1 THEN 32 ELSE 0 END Ma
    INTO #q
    FROM dbo.PHANQUYEN p
    JOIN dbo.VAITRO v ON v.Id = p.VaiTroId AND ISNULL(v.IsDeleted, 0) = 0;
    DELETE #q WHERE Ma = 0;

    SELECT u.Id, u.NguoiUyQuyenId, u.NguoiNhanId, u.ToanBo, u.ChoLamThay, u.TuNgay, u.DenNgay INTO #uq FROM dbo.fn_HT_UYQUYEN_HieuLuc() u;

    -- R1: tổng + cờ
    SELECT (SELECT COUNT(*) FROM dbo.VAITRO WHERE ISNULL(IsDeleted, 0) = 0) SoVaiTro,
           (SELECT COUNT(*) FROM #tk) SoTaiKhoan,
           (SELECT COUNT(*) FROM #tk WHERE VaiTroId IS NULL) ChuaCoVaiTro,
           (SELECT COUNT(*) FROM dbo.SYS_MENU WHERE ISNULL(IsActived, 1) = 1) SoChucNang,
           (SELECT COUNT(*) FROM #uq) SoUyQuyen,
           CAST(dbo.fn_HT_LaCeo(N'admin') AS INT) AdminLaCeo,
           (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'ADMIN_LA_CEO') CoAdminLaCeo;

    -- R2: vai trò
    SELECT v.Id, v.TenGoi, CAST(ISNULL(v.IsActived, 1) AS BIT) IsActived,
           (SELECT COUNT(*) FROM #tk k WHERE k.VaiTroId = v.Id) SoTaiKhoan,
           (SELECT COUNT(*) FROM #q q WHERE q.VaiTroId = v.Id) SoQuyen
    FROM dbo.VAITRO v WHERE ISNULL(v.IsDeleted, 0) = 0
    ORDER BY v.TenGoi;

    -- R3: tài khoản còn hoạt động
    SELECT k.Id, k.UserName, k.HoTen, k.VaiTroId, LTRIM(RTRIM(dv.TenGoi)) DonVi, pb.TenGoi PhongBan, CAST(dbo.fn_HT_LaCeo(k.UserName) AS INT) LaCeo
    FROM #tk k LEFT JOIN dbo.DM_DONVI dv ON dv.Id = k.DonViId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = k.PhongBanId
    ORDER BY k.HoTen, k.UserName;

    -- R4: quyền theo vai trò
    SELECT q.VaiTroId, q.ControllerName, q.Ma FROM #q q;

    -- R5: chức năng (menu quyền) + nhóm quyền (cha/con)
    SELECT m.ControllerName, m.TenGoi, LOWER(m.Controller) Controller, LOWER(m.Action) [Action], m.NhomQuyenId, nq.TenGoi NhomQuyen, nq.Sort NhomSort,
           ncha.TenGoi NhomCha, m.Sort MucSort, CAST(ISNULL(m.IsShowMenu, 0) AS BIT) IsShowMenu,
           CASE WHEN m.CoXem = 1 THEN 1 ELSE 0 END + CASE WHEN m.CoThem = 1 THEN 2 ELSE 0 END + CASE WHEN m.CoCapNhat = 1 THEN 4 ELSE 0 END
         + CASE WHEN m.CoXoa = 1 THEN 8 ELSE 0 END + CASE WHEN m.CoDuyet = 1 THEN 16 ELSE 0 END + CASE WHEN m.CoThongKe = 1 THEN 32 ELSE 0 END CoMa
    FROM dbo.SYS_MENU m
    LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN nq ON nq.Id = m.NhomQuyenId
    LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN ncha ON ncha.Id = nq.ParentId
    WHERE ISNULL(m.IsActived, 1) = 1
    ORDER BY ISNULL(nq.Sort, 9999), nq.TenGoi, ISNULL(m.Sort, 9999), m.TenGoi;

    -- R6: uỷ quyền đang hiệu lực (+ phạm vi khi không toàn bộ)
    SELECT u.Id, u.NguoiUyQuyenId, u.NguoiNhanId, u.ToanBo, u.ChoLamThay, u.TuNgay, u.DenNgay,
           (SELECT COUNT(*) FROM dbo.HT_UYQUYEN_PHAMVI p WHERE p.UyQuyenId = u.Id) SoPhamVi,
           (SELECT STRING_AGG(CAST(p.ControllerName AS NVARCHAR(MAX)), N',') FROM dbo.HT_UYQUYEN_PHAMVI p WHERE p.UyQuyenId = u.Id) PhamVi
    FROM #uq u
    ORDER BY u.TuNgay DESC;

    -- R7 (07/12/2026): quyền riêng thu hẹp từng người (HT_QUYEN_RIENG — quyen_rieng_canhan_07-12.sql); bảng chưa có → bỏ qua
    IF OBJECT_ID('dbo.HT_QUYEN_RIENG', 'U') IS NOT NULL
        IF COL_LENGTH('dbo.HT_QUYEN_RIENG', 'MaThem') IS NOT NULL   -- 07/12 lượt 3: + cấp thêm riêng
            EXEC (N'SELECT r.TaiKhoanId, r.ControllerName, r.MaBo, r.MaThem FROM dbo.HT_QUYEN_RIENG r WHERE r.MaBo <> 0 OR r.MaThem <> 0');
        ELSE
            EXEC (N'SELECT r.TaiKhoanId, r.ControllerName, r.MaBo, 0 MaThem FROM dbo.HT_QUYEN_RIENG r WHERE r.MaBo <> 0');
END
GO
