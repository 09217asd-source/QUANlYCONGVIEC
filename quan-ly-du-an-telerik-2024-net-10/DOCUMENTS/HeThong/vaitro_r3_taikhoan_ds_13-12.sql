/* =====================================================================================================================
   R3 — tab «Tài khoản & gán quyền» /VaiTro (13/12/2026, chủ dự án «Làm R3»). Báo cáo: RaSoat_VaiTro_TaiCauTruc_13-12.md.
   dbo.sp_HT_TaiKhoan_QuyenDs: danh sách tài khoản PHÂN TRANG Ở MÁY CHỦ (cho > 10.000 TK) — thay việc tải hết (sp_HT_QuyenRieng_DanhSach,
   giữ nguyên cho chỗ khác dùng). Lọc: tìm không dấu (họ tên / tài khoản / mã NV / phòng ban), phòng ban, vai trò hoặc nhóm,
   trạng thái (hoạt động / khoá / tất cả), «có quyền <chức năng> thao tác <bit>» (qua fn_HT_QuyenHieuLuc_Bang — gộp tab «Theo nhóm quyền · quyền»),
   «có quyền riêng / nhóm cộng dồn», «có ngoại lệ có hạn» (gộp tab «Ngoại lệ có hạn»).
   Kết quả: 1) dòng trang (cùng cột sp_HT_QuyenRieng_DanhSach + MaNV, IsActived, HetHanGan)  2) Tong  3) phòng ban (lọc)
            4) vai trò / nhóm (như bộ 2 của sp_HT_QuyenRieng_DanhSach + Ma, IsSystemDefault)  5) chức năng SYS_MENU (lọc «có quyền»).
   Chỉ đọc. Idempotent. ĐÃ CHẠY: DEV ✓ 13/12 (thử 6 ca lọc 0,03–0,4 s) · PROD ✓ 13/12 «Chạy PROD» (md5 C3BB1893 = DEV; PROD 72 TK)
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TaiKhoan_QuyenDs
    @iTim NVARCHAR(200) = NULL, @iPhongBanId UNIQUEIDENTIFIER = NULL, @iVaiTroId UNIQUEIDENTIFIER = NULL, @iTrangThai INT = 1,
    @iChucNang VARCHAR(256) = NULL, @iThaoTac INT = 1, @iLoc VARCHAR(20) = NULL, @iTrang INT = 1, @iSoDong INT = 50, @iDanhMuc BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET @iTrang = CASE WHEN ISNULL(@iTrang, 1) < 1 THEN 1 ELSE @iTrang END;
    SET @iSoDong = CASE WHEN ISNULL(@iSoDong, 50) NOT BETWEEN 1 AND 500 THEN 50 ELSE @iSoDong END;
    SET @iThaoTac = CASE WHEN ISNULL(@iThaoTac, 0) & 63 = 0 THEN 1 ELSE @iThaoTac & 63 END;
    DECLARE @tim NVARCHAR(210) = N'%' + NULLIF(LTRIM(RTRIM(@iTim)), N'') + N'%', @cn VARCHAR(256) = NULLIF(LTRIM(RTRIM(@iChucNang)), '');

    DECLARE @cq TABLE (TaiKhoanId UNIQUEIDENTIFIER PRIMARY KEY);
    IF @cn IS NOT NULL
        INSERT @cq SELECT DISTINCT TaiKhoanId FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) WHERE ControllerName = @cn AND Ma & @iThaoTac = @iThaoTac
        UNION SELECT T.Id FROM dbo.TAIKHOAN T WHERE ISNULL(T.IsDeleted, 0) = 0 AND dbo.fn_HT_QuyenRieng_MienTru(T.UserName) = 1;   -- toàn quyền hệ thống

    ;WITH L AS (
        SELECT T.Id, T.UserName, T.MaNV, T.IsActived, LTRIM(CONCAT(T.HoLot, N' ', T.Ten)) HoTen, T.VaiTroId, T.DonViId, T.PhongBanId
        FROM dbo.TAIKHOAN T
        LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = T.PhongBanId
        WHERE ISNULL(T.IsDeleted, 0) = 0
          AND (@iTrangThai IS NULL OR (@iTrangThai = 1 AND ISNULL(T.IsActived, 1) = 1) OR (@iTrangThai = 0 AND ISNULL(T.IsActived, 1) = 0))
          AND (@iPhongBanId IS NULL OR T.PhongBanId = @iPhongBanId)
          AND (@iVaiTroId IS NULL OR T.VaiTroId = @iVaiTroId OR EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN N WHERE N.TaiKhoanId = T.Id AND N.VaiTroId = @iVaiTroId))
          AND (@cn IS NULL OR T.Id IN (SELECT TaiKhoanId FROM @cq))
          AND (@iLoc IS NULL OR @iLoc = ''
               OR (@iLoc = 'rieng' AND (EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG R WHERE R.TaiKhoanId = T.Id AND (R.MaThem <> 0 OR R.MaBo <> 0))
                                        OR EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN N WHERE N.TaiKhoanId = T.Id)))
               OR (@iLoc = 'hethan' AND EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG R WHERE R.TaiKhoanId = T.Id AND R.HetHan IS NOT NULL AND R.MaThem <> 0)))
          AND (@tim IS NULL OR LTRIM(CONCAT(T.HoLot, N' ', T.Ten)) LIKE @tim COLLATE Latin1_General_CI_AI OR T.UserName LIKE @tim COLLATE Latin1_General_CI_AI
               OR T.MaNV LIKE @tim COLLATE Latin1_General_CI_AI OR PB.TenGoi LIKE @tim COLLATE Latin1_General_CI_AI)),
    P AS (SELECT * FROM L ORDER BY HoTen, UserName OFFSET (@iTrang - 1) * @iSoDong ROWS FETCH NEXT @iSoDong ROWS ONLY)
    SELECT CAST(P.Id AS VARCHAR(36)) Id, P.UserName, P.MaNV, P.HoTen, CAST(ISNULL(P.IsActived, 1) AS BIT) IsActived,
           CAST(P.VaiTroId AS VARCHAR(36)) VaiTroId, V.TenGoi VaiTro, LTRIM(RTRIM(DV.TenGoi)) DonVi, PB.TenGoi PhongBan, CAST(PB.Id AS VARCHAR(36)) PhongBanId,
           CAST(dbo.fn_HT_QuyenRieng_MienTru(P.UserName) AS INT) MienTru,
           ISNULL(R.SoThem, 0) SoThem, ISNULL(R.SoBo, 0) SoBo, R.HetHanGan, ISNULL(U.SoUq, 0) SoUyQuyenNhan, NQ.NhomIds, NQ.NhomTen
    FROM P
    LEFT JOIN dbo.VAITRO V ON V.Id = P.VaiTroId AND ISNULL(V.IsDeleted, 0) = 0
    LEFT JOIN dbo.DM_DONVI DV ON DV.Id = P.DonViId
    LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = P.PhongBanId
    LEFT JOIN (SELECT TaiKhoanId, SUM(CASE WHEN MaThem <> 0 THEN 1 ELSE 0 END) SoThem, SUM(CASE WHEN MaBo <> 0 THEN 1 ELSE 0 END) SoBo,
                      MIN(CASE WHEN MaThem <> 0 THEN HetHan END) HetHanGan
               FROM dbo.HT_QUYEN_RIENG GROUP BY TaiKhoanId) R ON R.TaiKhoanId = P.Id
    LEFT JOIN (SELECT NguoiNhanId, COUNT(*) SoUq FROM dbo.fn_HT_UYQUYEN_HieuLuc() GROUP BY NguoiNhanId) U ON U.NguoiNhanId = P.Id
    OUTER APPLY (SELECT STRING_AGG(CAST(N.VaiTroId AS VARCHAR(36)), ',') NhomIds, STRING_AGG(V2.TenGoi, N', ') NhomTen
                 FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN dbo.VAITRO V2 ON V2.Id = N.VaiTroId AND ISNULL(V2.IsDeleted, 0) = 0 WHERE N.TaiKhoanId = P.Id) NQ
    ORDER BY P.HoTen, P.UserName;

    -- tổng (cùng điều kiện)
    SELECT COUNT(*) Tong FROM dbo.TAIKHOAN T LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = T.PhongBanId
    WHERE ISNULL(T.IsDeleted, 0) = 0
      AND (@iTrangThai IS NULL OR (@iTrangThai = 1 AND ISNULL(T.IsActived, 1) = 1) OR (@iTrangThai = 0 AND ISNULL(T.IsActived, 1) = 0))
      AND (@iPhongBanId IS NULL OR T.PhongBanId = @iPhongBanId)
      AND (@iVaiTroId IS NULL OR T.VaiTroId = @iVaiTroId OR EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN N WHERE N.TaiKhoanId = T.Id AND N.VaiTroId = @iVaiTroId))
      AND (@cn IS NULL OR T.Id IN (SELECT TaiKhoanId FROM @cq))
      AND (@iLoc IS NULL OR @iLoc = ''
           OR (@iLoc = 'rieng' AND (EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG R WHERE R.TaiKhoanId = T.Id AND (R.MaThem <> 0 OR R.MaBo <> 0))
                                    OR EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN N WHERE N.TaiKhoanId = T.Id)))
           OR (@iLoc = 'hethan' AND EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG R WHERE R.TaiKhoanId = T.Id AND R.HetHan IS NOT NULL AND R.MaThem <> 0)))
      AND (@tim IS NULL OR LTRIM(CONCAT(T.HoLot, N' ', T.Ten)) LIKE @tim COLLATE Latin1_General_CI_AI OR T.UserName LIKE @tim COLLATE Latin1_General_CI_AI
           OR T.MaNV LIKE @tim COLLATE Latin1_General_CI_AI OR PB.TenGoi LIKE @tim COLLATE Latin1_General_CI_AI);

    IF @iDanhMuc = 1
    BEGIN
        SELECT CAST(PB.Id AS VARCHAR(36)) Id, PB.TenGoi, COUNT(*) SoNguoi FROM dbo.TAIKHOAN T JOIN dbo.DM_PHONGBAN PB ON PB.Id = T.PhongBanId
        WHERE ISNULL(T.IsDeleted, 0) = 0 GROUP BY PB.Id, PB.TenGoi ORDER BY PB.TenGoi;
        SELECT CAST(V.Id AS VARCHAR(36)) Id, V.TenGoi, V.Ma, V.IsSystemDefault, CAST(ISNULL(V.IsActived, 1) AS BIT) IsActived,
               CAST(CASE WHEN V.TenGoi LIKE N'Nhóm ·%' THEN 1 ELSE 0 END AS BIT) LaNhom,
               (SELECT COUNT(*) FROM dbo.TAIKHOAN T WHERE T.VaiTroId = V.Id AND T.IsActived = 1 AND ISNULL(T.IsDeleted, 0) = 0) SoChinh,
               (SELECT COUNT(*) FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN dbo.TAIKHOAN T ON T.Id = N.TaiKhoanId AND T.IsActived = 1 AND ISNULL(T.IsDeleted, 0) = 0
                WHERE N.VaiTroId = V.Id) SoCongDon
        FROM dbo.VAITRO V WHERE ISNULL(V.IsDeleted, 0) = 0 ORDER BY CASE WHEN V.TenGoi LIKE N'Nhóm ·%' THEN 1 ELSE 0 END, V.TenGoi;
        SELECT S.ControllerName, S.TenGoi, N.TenGoi Nhom FROM dbo.SYS_MENU S LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN N ON N.Id = S.NhomQuyenId
        WHERE S.IsActived = 1 AND ISNULL(S.ControllerName, '') <> '' ORDER BY N.Sort, N.TenGoi, S.TenGoi;
    END
END
GO
