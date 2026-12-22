/* ============================================================================
   09/12/2026 — TẠO NHÓM QUYỀN MẪU TỪ QUYỀN CỦA MỘT NGƯỜI
   Chủ dự án: «copy quyền của một người nào đó để tạo thành nhóm quyền mẫu để gán cho người khác».
   - Lấy QUYỀN HIỆU LỰC của người nguồn theo từng chức năng (vai trò chính | nhóm cộng dồn | cấp thêm riêng, trừ thu hẹp riêng; admin/ceo = toàn quyền).
   - Tạo một VAITRO mới tên «Nhóm · <tên>» (đúng quy ước nhóm cộng dồn) + PHANQUYEN theo mặt nạ → thành nhóm chọn được, gán cho người khác qua màn sẵn có.
   - Chỉ admin. Nhóm tạo xong admin có thể đổi tên / xoá như nhóm thường.
   ĐÃ CHẠY: DEV 09/12 ✓   PROD 10/12/2026 ✓ (chủ dự án «Chạy PROD») — md5 17D3480D khớp. Phục hồi PROD: DROP PROCEDURE dbo.sp_HT_NhomTuNguoi (trước đó PROD chưa có)
   ============================================================================ */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_NhomTuNguoi
    @iNguoi      VARCHAR(50),
    @iTaiKhoanId UNIQUEIDENTIFIER,
    @iTenNhom    NVARCHAR(200),
    @iGhiChu     NVARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @iNguoi <> 'admin' THROW 52185, N'Chỉ tài khoản admin được tạo nhóm quyền mẫu.', 1;
    IF @iTaiKhoanId IS NULL THROW 52186, N'Thiếu người nguồn để lấy quyền.', 1;
    SET @iTenNhom = LTRIM(RTRIM(ISNULL(@iTenNhom, N'')));
    IF @iTenNhom = N'' THROW 52187, N'Nhập tên nhóm quyền mẫu.', 1;

    DECLARE @ten NVARCHAR(210) = CASE WHEN @iTenNhom LIKE N'Nhóm · %' THEN @iTenNhom ELSE N'Nhóm · ' + @iTenNhom END;
    IF EXISTS (SELECT 1 FROM dbo.VAITRO WHERE TenGoi = @ten AND ISNULL(IsDeleted, 0) = 0)
        THROW 52188, N'Đã có nhóm quyền trùng tên — chọn tên khác.', 1;

    DECLARE @un VARCHAR(50) = (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId);
    IF @un IS NULL THROW 52186, N'Không tìm thấy người nguồn.', 1;
    DECLARE @mien BIT = dbo.fn_HT_QuyenRieng_MienTru(@un);   -- admin/ceo = toàn quyền mặc định

    -- quyền hiệu lực theo từng chức năng (mặt nạ 6 bit: Xem1 Thêm2 Sửa4 Xoá8 Duyệt16 TK32)
    ;WITH VT AS (SELECT ControllerName, MaChinh | MaNhom Ma FROM dbo.fn_HT_QuyenRieng_MaVaiTro(@iTaiKhoanId))
    SELECT S.ControllerName,
           CASE WHEN @mien = 1 THEN 63
                ELSE ((ISNULL(VT.Ma, 0) | ISNULL(R.MaThem, 0)) & ~ISNULL(R.MaBo, 0)) & 63 END AS Ma
    INTO #eff
    FROM (SELECT DISTINCT ControllerName FROM dbo.SYS_MENU WHERE ISNULL(IsActived, 1) = 1) S
    LEFT JOIN VT ON VT.ControllerName = S.ControllerName
    LEFT JOIN dbo.HT_QUYEN_RIENG R ON R.TaiKhoanId = @iTaiKhoanId AND R.ControllerName = S.ControllerName;
    DELETE #eff WHERE Ma = 0;

    DECLARE @soCn INT = (SELECT COUNT(*) FROM #eff);
    IF @soCn = 0 THROW 52189, N'Người này không có quyền nào để tạo nhóm mẫu.', 1;

    DECLARE @id UNIQUEIDENTIFIER = NEWID();
    INSERT dbo.VAITRO (Id, TenGoi, NgayTao, NguoiTao, IsActived, IsDeleted)
    VALUES (@id, @ten, GETDATE(), @iNguoi, 1, 0);

    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), @id, ControllerName,
           CAST(CASE WHEN Ma & 1  > 0 THEN 1 ELSE 0 END AS BIT),
           CAST(CASE WHEN Ma & 2  > 0 THEN 1 ELSE 0 END AS BIT),
           CAST(CASE WHEN Ma & 4  > 0 THEN 1 ELSE 0 END AS BIT),
           CAST(CASE WHEN Ma & 8  > 0 THEN 1 ELSE 0 END AS BIT),
           CAST(CASE WHEN Ma & 16 > 0 THEN 1 ELSE 0 END AS BIT),
           CAST(CASE WHEN Ma & 32 > 0 THEN 1 ELSE 0 END AS BIT)
    FROM #eff;

    DROP TABLE #eff;
    SELECT CAST(@id AS VARCHAR(36)) Id, @ten TenGoi, @soCn SoChucNang;
END
GO
