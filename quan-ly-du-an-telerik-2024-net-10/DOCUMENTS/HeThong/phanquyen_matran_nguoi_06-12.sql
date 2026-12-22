/* =====================================================================================================================
   06/12/2026 — VAI TRÒ › «BẢNG QUYỀN THEO NGƯỜI»: ai có quyền gì, chức năng gì — mỗi dòng một người, mỗi cột một chức năng
   (chủ dự án: «bổ sung thêm cho thấy những ai có quyền gì, chức năng gì theo từng người»).
   Cùng nguồn với tra cứu 03/12 (phanquyen_tracuu_03-12.sql): TAIKHOAN.VaiTroId → PHANQUYEN → SYS_MENU → PHANQUYEN_NHOMQUYEN.
   Chỉ đọc. Quyền: BE VaiTroController (XEM) — dùng chung quyền trang Vai trò. CREATE OR ALTER — y hệt PROD + DEV.
   Đã chạy: DEV 06/12/2026  ·  PROD 06/12/2026 (chủ dự án duyệt «Chạy lên PROD»; md5 khớp DEV; chỉ đọc)
   R1 người (trang) · R2 tổng · R3 cột chức năng (của cả nhóm lọc) · R4 ô quyền theo vai trò của người trong trang
   Ma = bit: 1 Xem · 2 Thêm · 4 Sửa · 8 Xoá · 16 Duyệt · 32 Thống kê
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhanQuyen_MaTran
    @iDonViId UNIQUEIDENTIFIER = NULL, @iPhongBanId UNIQUEIDENTIFIER = NULL, @iVaiTroId UNIQUEIDENTIFIER = NULL, @iTim NVARCHAR(200) = NULL,
    @iConHoatDong BIT = 1, @iNhomQuyenId UNIQUEIDENTIFIER = NULL, @iThaoTac VARCHAR(10) = NULL, @iTrang INT = 1, @iSoDong INT = 50
AS
BEGIN
    SET NOCOUNT ON;
    SET @iTim = NULLIF(LTRIM(RTRIM(@iTim)), N''); SET @iThaoTac = NULLIF(LTRIM(RTRIM(@iThaoTac)), '');
    SET @iTrang = CASE WHEN ISNULL(@iTrang, 1) < 1 THEN 1 ELSE @iTrang END;
    SET @iSoDong = CASE WHEN ISNULL(@iSoDong, 50) NOT BETWEEN 10 AND 2000 THEN 50 ELSE @iSoDong END;

    SELECT t.Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, t.DonViId, t.PhongBanId, t.VaiTroId INTO #tk
    FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND (@iConHoatDong IS NULL OR ISNULL(t.IsActived, 1) = @iConHoatDong)
      AND (@iDonViId IS NULL OR t.DonViId = @iDonViId) AND (@iPhongBanId IS NULL OR t.PhongBanId = @iPhongBanId) AND (@iVaiTroId IS NULL OR t.VaiTroId = @iVaiTroId)
      AND (@iTim IS NULL OR t.UserName LIKE N'%' + @iTim + N'%' OR CONCAT(t.HoLot, N' ', t.Ten) LIKE N'%' + @iTim + N'%' OR t.Email LIKE N'%' + @iTim + N'%');

    -- quyền (theo vai trò) trong phạm vi lọc nhóm quyền / thao tác
    SELECT p.VaiTroId, p.ControllerName, ISNULL(m.TenGoi, p.ControllerName) Quyen, m.NhomQuyenId, ISNULL(nq.TenGoi, N'(ngoài menu)') NhomQuyen, nq.Sort NhomSort, m.Sort MucSort,
           CASE WHEN p.IsXem = 1 THEN 1 ELSE 0 END + CASE WHEN p.IsThem = 1 THEN 2 ELSE 0 END + CASE WHEN p.IsCapNhat = 1 THEN 4 ELSE 0 END
         + CASE WHEN p.IsXoa = 1 THEN 8 ELSE 0 END + CASE WHEN p.IsDuyet = 1 THEN 16 ELSE 0 END + CASE WHEN p.IsThongKe = 1 THEN 32 ELSE 0 END Ma
    INTO #q
    FROM dbo.PHANQUYEN p
    LEFT JOIN dbo.SYS_MENU m ON m.ControllerName = p.ControllerName LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN nq ON nq.Id = m.NhomQuyenId
    WHERE p.VaiTroId IN (SELECT DISTINCT VaiTroId FROM #tk WHERE VaiTroId IS NOT NULL)
      AND dbo.fn_HT_PQ_CoThaoTac(p.IsXem, p.IsThem, p.IsCapNhat, p.IsXoa, p.IsDuyet, p.IsThongKe, @iThaoTac) = 1
      AND (@iNhomQuyenId IS NULL OR m.NhomQuyenId = @iNhomQuyenId OR nq.ParentId = @iNhomQuyenId);

    -- R1: trang người
    SELECT k.Id, k.UserName, k.HoTen, LTRIM(RTRIM(dv.TenGoi)) DonVi, pb.TenGoi PhongBan, k.VaiTroId, v.TenGoi VaiTro,
           (SELECT COUNT(*) FROM #q q WHERE q.VaiTroId = k.VaiTroId) SoQuyen
    FROM #tk k LEFT JOIN dbo.DM_DONVI dv ON dv.Id = k.DonViId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = k.PhongBanId LEFT JOIN dbo.VAITRO v ON v.Id = k.VaiTroId
    ORDER BY dv.TenGoi, pb.TenGoi, k.HoTen
    OFFSET (@iTrang - 1) * @iSoDong ROWS FETCH NEXT @iSoDong ROWS ONLY;
    -- R2: tổng
    SELECT COUNT(*) Tong, SUM(CASE WHEN VaiTroId IS NULL THEN 1 ELSE 0 END) ChuaCoVaiTro FROM #tk;
    -- R3: cột chức năng (số người trong nhóm lọc có chức năng)
    SELECT q.NhomQuyenId, q.NhomQuyen, q.NhomSort, q.ControllerName, q.Quyen, MIN(q.MucSort) MucSort, COUNT(DISTINCT k.Id) SoTaiKhoan
    FROM #q q JOIN #tk k ON k.VaiTroId = q.VaiTroId
    GROUP BY q.NhomQuyenId, q.NhomQuyen, q.NhomSort, q.ControllerName, q.Quyen
    ORDER BY ISNULL(q.NhomSort, 9999), q.NhomQuyen, ISNULL(MIN(q.MucSort), 9999), q.Quyen;
    -- R4: ô quyền của các vai trò có trong trang
    SELECT q.VaiTroId, q.ControllerName, q.Ma FROM #q q
    WHERE q.VaiTroId IN (SELECT k.VaiTroId FROM #tk k LEFT JOIN dbo.DM_DONVI dv ON dv.Id = k.DonViId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = k.PhongBanId
                         ORDER BY dv.TenGoi, pb.TenGoi, k.HoTen OFFSET (@iTrang - 1) * @iSoDong ROWS FETCH NEXT @iSoDong ROWS ONLY);
END
GO
