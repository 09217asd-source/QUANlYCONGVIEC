/* =====================================================================================================================
   R4 — /VaiTro tab «Danh mục» › «Rà soát màn thiếu chức năng» (13/12/2026, chủ dự án «Làm R4»). Báo cáo: RaSoat_VaiTro_TaiCauTruc_13-12.md.
   dbo.sp_HT_SysMenu_DanhSach: mọi dòng SYS_MENU (cả dòng tắt) + nhóm quyền + số vai trò đang cấp — FE đối chiếu với danh sách màn
   (action GET có view biên dịch) để báo «màn chưa có dòng chức năng» và «dòng chức năng không có màn». Chỉ đọc. Idempotent.
   (Tab «Lịch sử thay đổi» dùng dbo.sp_HT_PhanQuyen_NhatKy đã có từ R1.)
   ĐÃ CHẠY: DEV ✓ 13/12 (243 dòng) · PROD ✓ 13/12 «Chạy PROD» (md5 FB0A50DD = DEV, 243 dòng)
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HT_SysMenu_DanhSach
AS
BEGIN
    SET NOCOUNT ON;
    SELECT LTRIM(RTRIM(S.ControllerName)) ControllerName, LOWER(LTRIM(RTRIM(S.Controller))) Controller, LOWER(LTRIM(RTRIM(S.Action))) Action, S.TenGoi,
           CAST(ISNULL(S.IsActived, 1) AS BIT) IsActived, CAST(ISNULL(S.IsShowMenu, 0) AS BIT) IsShowMenu, LTRIM(RTRIM(N.TenGoi)) Nhom,
           (SELECT COUNT(*) FROM dbo.PHANQUYEN P JOIN dbo.VAITRO V ON V.Id = P.VaiTroId AND ISNULL(V.IsDeleted, 0) = 0
            WHERE P.ControllerName = S.ControllerName
              AND (P.IsXem = 1 OR P.IsThem = 1 OR P.IsCapNhat = 1 OR P.IsXoa = 1 OR P.IsDuyet = 1 OR P.IsThongKe = 1)) SoVaiTro
    FROM dbo.SYS_MENU S LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN N ON N.Id = S.NhomQuyenId
    ORDER BY N.Sort, N.TenGoi, S.TenGoi;
END
GO
