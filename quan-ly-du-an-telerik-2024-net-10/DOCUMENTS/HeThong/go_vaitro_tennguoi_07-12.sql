/* =====================================================================================================================
   GỠ VAI TRÒ MANG TÊN NGƯỜI (07/12/2026) — chủ dự án «Gỡ các vai trò mang tên người» (sau khi áp mẫu vị trí, MauViTri_ApPROD_07-12.md)
   Vai trò: «Developer - Nhi», «Developer - Vunx», «Triển khai  - Kim», «Trưởng phòng - For - Trâm» — 0 tài khoản dùng làm vai trò chính.
   Vướng: TAIKHOAN_DONVI.VaiTroId (vai trò theo đơn vị) vẫn giữ vai trò cũ vì trigger trg_TAIKHOAN_DongBoDonVi đang TẮT (02/12);
          sp_TAIKHOAN_DONVI_ChuyenDonVi (nút chuyển đơn vị) chép TAIKHOAN_DONVI.VaiTroId ngược vào TAIKHOAN.VaiTroId → bấm chuyển đơn vị
          sẽ đè mẫu vị trí. Mọi tài khoản PROD chỉ có 1 đơn vị → đồng bộ TAIKHOAN_DONVI.VaiTroId = TAIKHOAN.VaiTroId (đúng việc trigger làm).
   Các bước: (1) sao lưu _bk_TAIKHOAN_DONVI_VaiTro_20261207 + _bk_VAITRO_tennguoi_20261207 (một lần)
             (2) đồng bộ vai trò theo đơn vị (chỉ tài khoản có đúng 1 đơn vị)
             (3) xoá mềm 4 vai trò (IsDeleted = 1, IsActived = 0) — PHANQUYEN giữ nguyên để phục hồi được; chỉ gỡ khi không còn ai tham chiếu.
   Không đổi quyền hiệu lực của ai (kiểm trước/sau sp_HT_UYQUYEN_QuyenHieuLuc).
   PHỤC HỒI (bỏ comment):
     UPDATE V SET IsDeleted = 0, IsActived = B.IsActived FROM dbo.VAITRO V JOIN dbo._bk_VAITRO_tennguoi_20261207 B ON B.Id = V.Id;
     UPDATE D SET VaiTroId = B.VaiTroId FROM dbo.TAIKHOAN_DONVI D JOIN dbo._bk_TAIKHOAN_DONVI_VaiTro_20261207 B ON B.Id = D.Id;
   Đã chạy: PROD 07/12/2026 (chủ dự án yêu cầu) · DEV: không có 4 vai trò này (chỉ bước 2 có tác dụng)
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @go TABLE (Ten NVARCHAR(200));
INSERT @go VALUES (N'Developer - Nhi'), (N'Developer - Vunx'), (N'Triển khai  - Kim'), (N'Trưởng phòng - For - Trâm');

IF OBJECT_ID('dbo._bk_TAIKHOAN_DONVI_VaiTro_20261207', 'U') IS NULL
    SELECT Id, TaiKhoanId, DonViId, VaiTroId, GETDATE() LucSaoLuu INTO dbo._bk_TAIKHOAN_DONVI_VaiTro_20261207 FROM dbo.TAIKHOAN_DONVI;
IF OBJECT_ID('dbo._bk_VAITRO_tennguoi_20261207', 'U') IS NULL
    SELECT V.*, GETDATE() LucSaoLuu INTO dbo._bk_VAITRO_tennguoi_20261207 FROM dbo.VAITRO V WHERE V.TenGoi IN (SELECT Ten FROM @go) AND ISNULL(V.IsDeleted, 0) = 0;

BEGIN TRAN;
    UPDATE D SET VaiTroId = T.VaiTroId
    FROM dbo.TAIKHOAN_DONVI D JOIN dbo.TAIKHOAN T ON T.Id = D.TaiKhoanId
    WHERE T.VaiTroId IS NOT NULL AND ISNULL(D.VaiTroId, '00000000-0000-0000-0000-000000000000') <> T.VaiTroId
      AND (SELECT COUNT(*) FROM dbo.TAIKHOAN_DONVI X WHERE X.TaiKhoanId = D.TaiKhoanId) = 1;

    UPDATE V SET IsDeleted = 1, IsActived = 0
    FROM dbo.VAITRO V
    WHERE V.TenGoi IN (SELECT Ten FROM @go) AND ISNULL(V.IsDeleted, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN T WHERE T.VaiTroId = V.Id)
      AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI D WHERE D.VaiTroId = V.Id)
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN N WHERE N.VaiTroId = V.Id);
COMMIT;

SELECT V.TenGoi, V.IsDeleted, V.IsActived FROM dbo.VAITRO V WHERE V.TenGoi IN (SELECT Ten FROM @go);
SELECT COUNT(*) DonViLechVaiTro FROM dbo.TAIKHOAN_DONVI D JOIN dbo.TAIKHOAN T ON T.Id = D.TaiKhoanId WHERE D.VaiTroId <> T.VaiTroId;
