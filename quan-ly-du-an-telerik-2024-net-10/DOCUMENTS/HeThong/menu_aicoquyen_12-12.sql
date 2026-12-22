/* ============================================================================
   «Ai đang có quyền» một chức năng SYS_MENU — màn Menu & chức năng (/Menu, nút 👥 trên dòng) — 12/12/2026
   Theo yêu cầu «menu ngoài SYS_MENU vào SYS_MENU» (DOCUMENTS/HeThong/RaSoat_MenuNgoaiSYSMENU_12-12.md mục 2): /Menu là màn quản lý chức năng sẵn có,
   bổ sung xem ai đang có quyền + nguồn quyền (vai trò chính / nhóm quyền / cấp thêm riêng / bị bỏ riêng), liên kết sang Phân quyền từng người.
   sp_HT_PhanQuyen_TheoQuyen sẵn có chỉ tính vai trò (không tính nhóm / quyền riêng) → không dùng cho việc này.
   Quyền hiệu lực = cùng công thức dbo.fn_HT_QuyenHieuLuc_Ma (không tính uỷ quyền có thời hạn). admin luôn toàn quyền (ghi chú LaAdmin).
   CHỈ ĐỌC. Gọi qua BE api/vaitro/tracuu-aicoquyen (quyền Xem trang Vai trò). Idempotent (CREATE OR ALTER).
   ĐÃ CHẠY: DEV ✓ 12/12 · PROD ✓ 12/12 («chạy PROD» của chủ dự án; md5 OBJECT_DEFINITION DEV = PROD)
   PHỤC HỒI: DROP PROCEDURE dbo.sp_HT_Menu_AiCoQuyen;
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_HT_Menu_AiCoQuyen
    @iControllerName VARCHAR(256), @iConHoatDong BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @c VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iControllerName, ''))));
    IF @c = '' THROW 52500, N'Chọn chức năng.', 1;

    SELECT ControllerName, TenGoi, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsShowMenu, IsActived,
           NhomQuyen = (SELECT TenGoi FROM dbo.PHANQUYEN_NHOMQUYEN WHERE Id = SM.NhomQuyenId)
    FROM dbo.SYS_MENU SM WHERE ControllerName = @c;

    SELECT TaiKhoanId = CAST(T.Id AS VARCHAR(36)), T.UserName, HoTen = ISNULL(NULLIF(LTRIM(RTRIM(CONCAT(T.HoLot, N' ', T.Ten))), N''), T.UserName),
           VaiTro = V.TenGoi, LaAdmin = CASE WHEN LOWER(T.UserName) = 'admin' THEN 1 ELSE 0 END,
           ConHoatDong = CASE WHEN ISNULL(T.IsActived, 1) = 1 THEN 1 ELSE 0 END,
           MaVaiTro = ISNULL(Q.MaChinh, 0), MaNhom = ISNULL(Q.MaNhom, 0), MaThem = ISNULL(R.MaThem, 0),
           MaBo = CASE WHEN ISNULL(R.MaBo, 0) & 1 = 1 THEN 63 ELSE ISNULL(R.MaBo, 0) END,
           Ma = CASE WHEN LOWER(T.UserName) = 'admin' THEN 63
                     ELSE ((ISNULL(Q.MaChinh, 0) | ISNULL(Q.MaNhom, 0) | ISNULL(R.MaThem, 0)) & ~(CASE WHEN ISNULL(R.MaBo, 0) & 1 = 1 THEN 63 ELSE ISNULL(R.MaBo, 0) END)) & 63 END
    FROM dbo.TAIKHOAN T
    LEFT JOIN dbo.VAITRO V ON V.Id = T.VaiTroId
    OUTER APPLY (SELECT ControllerName, MaChinh, MaNhom FROM dbo.fn_HT_QuyenRieng_MaVaiTro(T.Id) WHERE ControllerName = @c) Q
    LEFT JOIN dbo.HT_QUYEN_RIENG R ON R.TaiKhoanId = T.Id AND R.ControllerName = @c
    WHERE ISNULL(T.IsDeleted, 0) = 0 AND T.UserName IS NOT NULL
      AND (ISNULL(@iConHoatDong, 1) = 0 OR ISNULL(T.IsActived, 1) = 1)
      AND (LOWER(T.UserName) = 'admin' OR Q.ControllerName IS NOT NULL OR R.TaiKhoanId IS NOT NULL)   -- có liên quan (kể cả người bị bỏ riêng)
    ORDER BY CASE WHEN LOWER(T.UserName) = 'admin' THEN 0 ELSE 1 END, T.UserName;
END
GO
