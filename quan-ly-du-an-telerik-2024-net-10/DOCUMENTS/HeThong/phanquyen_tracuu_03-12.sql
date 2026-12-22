/* =====================================================================================================================
   03/12/2026 — VAI TRÒ › TRA CỨU PHÂN QUYỀN HAI CHIỀU (cho hệ thống > 10.000 tài khoản: lọc + phân trang + tổng hợp phía máy chủ)
   Mô hình hiện có: TAIKHOAN.VaiTroId → PHANQUYEN (VaiTroId, ControllerName, IsXem/IsThem/IsCapNhat/IsXoa/IsDuyet/IsThongKe)
                    SYS_MENU (ControllerName → TenGoi, NhomQuyenId) → PHANQUYEN_NHOMQUYEN (nhóm quyền).
   (A) sp_HT_PhanQuyen_TheoNguoi  : lọc đơn vị / phòng ban / cá nhân → danh sách tài khoản (trang) + vai trò, tổng hợp nhóm quyền & quyền của nhóm lọc
   (B) sp_HT_PhanQuyen_CuaTaiKhoan: 1 tài khoản → nhóm quyền → quyền cụ thể (Xem/Thêm/Sửa/Xoá/Duyệt/Thống kê)
   (C) sp_HT_PhanQuyen_TheoQuyen  : chọn nhóm quyền / quyền (+ thao tác) → đơn vị / phòng ban / cá nhân đang có quyền (tổng hợp + trang)
   Chỉ đọc. Quyền: BE VaiTroController (XEM) — dùng chung quyền trang Vai trò. CREATE OR ALTER — y hệt PROD + DEV.
   ===================================================================================================================== */
CREATE OR ALTER FUNCTION dbo.fn_HT_PQ_CoThaoTac (@Xem BIT, @Them BIT, @Sua BIT, @Xoa BIT, @Duyet BIT, @TK BIT, @ThaoTac VARCHAR(10))
RETURNS BIT
AS
BEGIN
    RETURN CASE ISNULL(@ThaoTac, '')
        WHEN '' THEN CASE WHEN @Xem = 1 OR @Them = 1 OR @Sua = 1 OR @Xoa = 1 OR @Duyet = 1 OR @TK = 1 THEN 1 ELSE 0 END
        WHEN 'XEM' THEN @Xem WHEN 'THEM' THEN @Them WHEN 'SUA' THEN @Sua WHEN 'XOA' THEN @Xoa WHEN 'DUYET' THEN @Duyet WHEN 'TK' THEN @TK ELSE 0 END;
END
GO

/* (A) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhanQuyen_TheoNguoi
    @iDonViId UNIQUEIDENTIFIER = NULL, @iPhongBanId UNIQUEIDENTIFIER = NULL, @iVaiTroId UNIQUEIDENTIFIER = NULL, @iTim NVARCHAR(200) = NULL,
    @iConHoatDong BIT = 1, @iTrang INT = 1, @iSoDong INT = 50
AS
BEGIN
    SET NOCOUNT ON;
    SET @iTim = NULLIF(LTRIM(RTRIM(@iTim)), N''); SET @iTrang = CASE WHEN ISNULL(@iTrang, 1) < 1 THEN 1 ELSE @iTrang END; SET @iSoDong = CASE WHEN ISNULL(@iSoDong, 50) NOT BETWEEN 10 AND 500 THEN 50 ELSE @iSoDong END;
    SELECT t.Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, t.Email, t.DonViId, t.PhongBanId, t.VaiTroId, t.IsActived INTO #tk
    FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND (@iConHoatDong IS NULL OR ISNULL(t.IsActived, 1) = @iConHoatDong)
      AND (@iDonViId IS NULL OR t.DonViId = @iDonViId) AND (@iPhongBanId IS NULL OR t.PhongBanId = @iPhongBanId) AND (@iVaiTroId IS NULL OR t.VaiTroId = @iVaiTroId)
      AND (@iTim IS NULL OR t.UserName LIKE N'%' + @iTim + N'%' OR CONCAT(t.HoLot, N' ', t.Ten) LIKE N'%' + @iTim + N'%' OR t.Email LIKE N'%' + @iTim + N'%');
    -- R1: trang tài khoản
    SELECT k.Id, k.UserName, k.HoTen, k.Email, LTRIM(RTRIM(dv.TenGoi)) DonVi, pb.TenGoi PhongBan, k.VaiTroId, v.TenGoi VaiTro, k.IsActived,
           (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.VaiTroId = k.VaiTroId AND dbo.fn_HT_PQ_CoThaoTac(p.IsXem, p.IsThem, p.IsCapNhat, p.IsXoa, p.IsDuyet, p.IsThongKe, NULL) = 1) SoQuyen
    FROM #tk k LEFT JOIN dbo.DM_DONVI dv ON dv.Id = k.DonViId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = k.PhongBanId LEFT JOIN dbo.VAITRO v ON v.Id = k.VaiTroId
    ORDER BY dv.TenGoi, pb.TenGoi, k.HoTen
    OFFSET (@iTrang - 1) * @iSoDong ROWS FETCH NEXT @iSoDong ROWS ONLY;
    -- R2: tổng
    SELECT COUNT(*) Tong, SUM(CASE WHEN VaiTroId IS NULL THEN 1 ELSE 0 END) ChuaCoVaiTro FROM #tk;
    -- R3: vai trò trong nhóm lọc
    SELECT k.VaiTroId, ISNULL(v.TenGoi, N'(chưa gán vai trò)') VaiTro, COUNT(*) SoTaiKhoan FROM #tk k LEFT JOIN dbo.VAITRO v ON v.Id = k.VaiTroId GROUP BY k.VaiTroId, v.TenGoi ORDER BY COUNT(*) DESC;
    -- R4: nhóm quyền → quyền cụ thể mà nhóm lọc đang có (số tài khoản có quyền, theo từng thao tác)
    SELECT ISNULL(nq.TenGoi, N'(ngoài menu)') NhomQuyen, nq.Sort, p.ControllerName, ISNULL(m.TenGoi, p.ControllerName) Quyen,
           COUNT(DISTINCT k.Id) SoTaiKhoan,
           COUNT(DISTINCT CASE WHEN p.IsXem = 1 THEN k.Id END) Xem, COUNT(DISTINCT CASE WHEN p.IsThem = 1 THEN k.Id END) Them,
           COUNT(DISTINCT CASE WHEN p.IsCapNhat = 1 THEN k.Id END) Sua, COUNT(DISTINCT CASE WHEN p.IsXoa = 1 THEN k.Id END) Xoa,
           COUNT(DISTINCT CASE WHEN p.IsDuyet = 1 THEN k.Id END) Duyet, COUNT(DISTINCT CASE WHEN p.IsThongKe = 1 THEN k.Id END) ThongKe
    FROM #tk k JOIN dbo.PHANQUYEN p ON p.VaiTroId = k.VaiTroId
    LEFT JOIN dbo.SYS_MENU m ON m.ControllerName = p.ControllerName LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN nq ON nq.Id = m.NhomQuyenId
    WHERE dbo.fn_HT_PQ_CoThaoTac(p.IsXem, p.IsThem, p.IsCapNhat, p.IsXoa, p.IsDuyet, p.IsThongKe, NULL) = 1
    GROUP BY nq.TenGoi, nq.Sort, p.ControllerName, m.TenGoi
    ORDER BY ISNULL(nq.Sort, 9999), nq.TenGoi, Quyen;
END
GO

/* (B) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhanQuyen_CuaTaiKhoan
    @iTaiKhoanId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT t.Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, LTRIM(RTRIM(dv.TenGoi)) DonVi, pb.TenGoi PhongBan, v.TenGoi VaiTro, t.VaiTroId
    FROM dbo.TAIKHOAN t LEFT JOIN dbo.DM_DONVI dv ON dv.Id = t.DonViId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId LEFT JOIN dbo.VAITRO v ON v.Id = t.VaiTroId
    WHERE t.Id = @iTaiKhoanId;
    SELECT ISNULL(nq.TenGoi, N'(ngoài menu)') NhomQuyen, nq.Sort, p.ControllerName, ISNULL(m.TenGoi, p.ControllerName) Quyen,
           p.IsXem Xem, p.IsThem Them, p.IsCapNhat Sua, p.IsXoa Xoa, p.IsDuyet Duyet, p.IsThongKe ThongKe
    FROM dbo.TAIKHOAN t JOIN dbo.PHANQUYEN p ON p.VaiTroId = t.VaiTroId
    LEFT JOIN dbo.SYS_MENU m ON m.ControllerName = p.ControllerName LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN nq ON nq.Id = m.NhomQuyenId
    WHERE t.Id = @iTaiKhoanId AND dbo.fn_HT_PQ_CoThaoTac(p.IsXem, p.IsThem, p.IsCapNhat, p.IsXoa, p.IsDuyet, p.IsThongKe, NULL) = 1
    ORDER BY ISNULL(nq.Sort, 9999), nq.TenGoi, Quyen;
END
GO

/* (C) @iThaoTac: NULL = có bất kỳ thao tác · XEM · THEM · SUA · XOA · DUYET · TK */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhanQuyen_TheoQuyen
    @iNhomQuyenId UNIQUEIDENTIFIER = NULL, @iControllerName VARCHAR(200) = NULL, @iThaoTac VARCHAR(10) = NULL,
    @iDonViId UNIQUEIDENTIFIER = NULL, @iPhongBanId UNIQUEIDENTIFIER = NULL, @iTim NVARCHAR(200) = NULL, @iConHoatDong BIT = 1, @iTrang INT = 1, @iSoDong INT = 50
AS
BEGIN
    SET NOCOUNT ON;
    SET @iTim = NULLIF(LTRIM(RTRIM(@iTim)), N''); SET @iControllerName = NULLIF(LTRIM(RTRIM(@iControllerName)), '');
    SET @iTrang = CASE WHEN ISNULL(@iTrang, 1) < 1 THEN 1 ELSE @iTrang END; SET @iSoDong = CASE WHEN ISNULL(@iSoDong, 50) NOT BETWEEN 10 AND 500 THEN 50 ELSE @iSoDong END;
    -- vai trò có quyền theo điều kiện
    SELECT DISTINCT p.VaiTroId INTO #vt
    FROM dbo.PHANQUYEN p LEFT JOIN dbo.SYS_MENU m ON m.ControllerName = p.ControllerName
    WHERE (@iControllerName IS NULL OR p.ControllerName = @iControllerName) AND (@iNhomQuyenId IS NULL OR m.NhomQuyenId = @iNhomQuyenId)
      AND dbo.fn_HT_PQ_CoThaoTac(p.IsXem, p.IsThem, p.IsCapNhat, p.IsXoa, p.IsDuyet, p.IsThongKe, @iThaoTac) = 1;
    SELECT t.Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, t.DonViId, t.PhongBanId, t.VaiTroId INTO #tk
    FROM dbo.TAIKHOAN t JOIN #vt v ON v.VaiTroId = t.VaiTroId
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND (@iConHoatDong IS NULL OR ISNULL(t.IsActived, 1) = @iConHoatDong)
      AND (@iDonViId IS NULL OR t.DonViId = @iDonViId) AND (@iPhongBanId IS NULL OR t.PhongBanId = @iPhongBanId)
      AND (@iTim IS NULL OR t.UserName LIKE N'%' + @iTim + N'%' OR CONCAT(t.HoLot, N' ', t.Ten) LIKE N'%' + @iTim + N'%');
    -- R1: theo đơn vị → phòng ban (số tài khoản có quyền / tổng tài khoản của phòng)
    SELECT k.DonViId, LTRIM(RTRIM(dv.TenGoi)) DonVi, k.PhongBanId, ISNULL(pb.TenGoi, N'(chưa gán phòng)') PhongBan, COUNT(*) SoCoQuyen,
           (SELECT COUNT(*) FROM dbo.TAIKHOAN x WHERE ISNULL(x.IsDeleted, 0) = 0 AND (@iConHoatDong IS NULL OR ISNULL(x.IsActived, 1) = @iConHoatDong)
                AND ISNULL(x.PhongBanId, '00000000-0000-0000-0000-000000000000') = ISNULL(k.PhongBanId, '00000000-0000-0000-0000-000000000000')
                AND ISNULL(x.DonViId, '00000000-0000-0000-0000-000000000000') = ISNULL(k.DonViId, '00000000-0000-0000-0000-000000000000')) TongPhong
    FROM #tk k LEFT JOIN dbo.DM_DONVI dv ON dv.Id = k.DonViId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = k.PhongBanId
    GROUP BY k.DonViId, dv.TenGoi, k.PhongBanId, pb.TenGoi ORDER BY dv.TenGoi, pb.TenGoi;
    -- R2: vai trò cấp quyền này
    SELECT k.VaiTroId, v.TenGoi VaiTro, COUNT(*) SoTaiKhoan FROM #tk k LEFT JOIN dbo.VAITRO v ON v.Id = k.VaiTroId GROUP BY k.VaiTroId, v.TenGoi ORDER BY COUNT(*) DESC;
    -- R3: trang cá nhân
    SELECT k.Id, k.UserName, k.HoTen, LTRIM(RTRIM(dv.TenGoi)) DonVi, pb.TenGoi PhongBan, v.TenGoi VaiTro
    FROM #tk k LEFT JOIN dbo.DM_DONVI dv ON dv.Id = k.DonViId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = k.PhongBanId LEFT JOIN dbo.VAITRO v ON v.Id = k.VaiTroId
    ORDER BY dv.TenGoi, pb.TenGoi, k.HoTen OFFSET (@iTrang - 1) * @iSoDong ROWS FETCH NEXT @iSoDong ROWS ONLY;
    -- R4: tổng
    SELECT COUNT(*) Tong FROM #tk;
    -- R5: danh mục để chọn (nhóm quyền → quyền)
    SELECT CAST(nq.Id AS VARCHAR(36)) NhomQuyenId, nq.TenGoi NhomQuyen, nq.Sort, m.ControllerName, m.TenGoi Quyen
    FROM dbo.SYS_MENU m LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN nq ON nq.Id = m.NhomQuyenId
    WHERE ISNULL(m.IsActived, 1) = 1 ORDER BY ISNULL(nq.Sort, 9999), nq.TenGoi, m.TenGoi;
END
GO

/* (D) danh mục cho bộ lọc: đơn vị · phòng ban (kèm số tài khoản) · vai trò · nhóm quyền → quyền */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhanQuyen_DanhMuc
AS
BEGIN
    SET NOCOUNT ON;
    SELECT d.Id, LTRIM(RTRIM(d.TenGoi)) Ten, (SELECT COUNT(*) FROM dbo.TAIKHOAN t WHERE t.DonViId = d.Id AND ISNULL(t.IsDeleted, 0) = 0) SoTaiKhoan
    FROM dbo.DM_DONVI d WHERE ISNULL(d.IsDeleted, 0) = 0 ORDER BY d.TenGoi;
    SELECT p.Id, p.DonViId, p.TenGoi Ten, (SELECT COUNT(*) FROM dbo.TAIKHOAN t WHERE t.PhongBanId = p.Id AND ISNULL(t.IsDeleted, 0) = 0) SoTaiKhoan
    FROM dbo.DM_PHONGBAN p WHERE ISNULL(p.IsDeleted, 0) = 0 ORDER BY p.TenGoi;
    SELECT v.Id, v.TenGoi Ten, (SELECT COUNT(*) FROM dbo.TAIKHOAN t WHERE t.VaiTroId = v.Id AND ISNULL(t.IsDeleted, 0) = 0) SoTaiKhoan
    FROM dbo.VAITRO v WHERE ISNULL(v.IsDeleted, 0) = 0 ORDER BY v.TenGoi;
    SELECT CAST(nq.Id AS VARCHAR(36)) NhomQuyenId, ISNULL(nq.TenGoi, N'(ngoài nhóm)') NhomQuyen, nq.Sort, m.ControllerName, m.TenGoi Quyen
    FROM dbo.SYS_MENU m LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN nq ON nq.Id = m.NhomQuyenId
    WHERE ISNULL(m.IsActived, 1) = 1 ORDER BY ISNULL(nq.Sort, 9999), nq.TenGoi, m.TenGoi;
END
GO
