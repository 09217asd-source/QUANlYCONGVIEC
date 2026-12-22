/* =====================================================================
   ĐA ĐƠN VỊ (12/12/2026): SỬA 2 TÀI KHOẢN LỆCH ĐƠN VỊ GIỮA TÀI KHOẢN ↔ HỒ SƠ NHÂN SỰ
   Chủ dự án 12/12: «giaobtq thuộc DND, haota thuộc HINOVA» (hồ sơ nhân sự đã đúng; chỉ tài khoản lệch).
   Sửa: TAIKHOAN_DONVI.DonViId + TAIKHOAN.DonViId (trigger trg_TAIKHOAN_DongBoDonVi tự đặt IsMacDinh). Giữ IsXemTatCa / vai trò / trạng thái khoá.
   Không đổi: 12 công việc hai người tạo (theo đơn vị dự án HINOVA — Đợt 1).
   Đo 12/12 (PROD): cả hai tài khoản đang KHOÁ (IsActived = 0); DEV không có hai tài khoản này (chạy DEV = không đổi gì).
   Sao lưu: dbo._bk_TAIKHOAN_DONVI_lech_20261212 (dòng TAIKHOAN_DONVI + TAIKHOAN.DonViId cũ).
   PHỤC HỒI:
     UPDATE m SET DonViId = b.DonViIdCu FROM dbo.TAIKHOAN_DONVI m JOIN dbo._bk_TAIKHOAN_DONVI_lech_20261212 b ON b.Id = m.Id;
     UPDATE t SET DonViId = b.TK_DonViIdCu FROM dbo.TAIKHOAN t JOIN dbo._bk_TAIKHOAN_DONVI_lech_20261212 b ON b.TaiKhoanId = t.Id;
   Idempotent. Chạy: DEV 12/12 ✓ (không có 2 tài khoản → 0 dòng) · PROD 12/12 ✓ (chủ dự án «Chạy PROD»): 2 dòng TAIKHOAN_DONVI + 2 TAIKHOAN.DonViId,
     kiểm kết nối mới: giaobtq = DND, haota = HINOVA, vẫn khoá, giữ «xem tất cả»; còn 0 tài khoản lệch đơn vị với hồ sơ; sao lưu 2 dòng.
   ===================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
GO
DECLARE @DND uniqueidentifier = (SELECT TOP 1 Id FROM dbo.DM_DONVI WHERE ISNULL(IsDeleted, 0) = 0 AND TenGoi LIKE N'%CÔNG NGHỆ DND%'),
        @HINOVA uniqueidentifier = (SELECT TOP 1 Id FROM dbo.DM_DONVI WHERE ISNULL(IsDeleted, 0) = 0 AND TenGoi LIKE N'%CÔNG NGHỆ HINOVA%');
DECLARE @S TABLE (UserName nvarchar(100), DonViDung uniqueidentifier);
INSERT @S VALUES (N'giaobtq', @DND), (N'haota', @HINOVA);

IF OBJECT_ID('dbo._bk_TAIKHOAN_DONVI_lech_20261212') IS NULL
    CREATE TABLE dbo._bk_TAIKHOAN_DONVI_lech_20261212 (Id uniqueidentifier PRIMARY KEY, TaiKhoanId uniqueidentifier, UserName nvarchar(100),
        DonViIdCu uniqueidentifier, TK_DonViIdCu uniqueidentifier, DonViIdMoi uniqueidentifier, Luc datetime DEFAULT GETDATE());

BEGIN TRAN;
    INSERT dbo._bk_TAIKHOAN_DONVI_lech_20261212 (Id, TaiKhoanId, UserName, DonViIdCu, TK_DonViIdCu, DonViIdMoi)
    SELECT m.Id, t.Id, t.UserName, m.DonViId, t.DonViId, s.DonViDung
    FROM dbo.TAIKHOAN t JOIN @S s ON s.UserName = t.UserName
    JOIN dbo.TAIKHOAN_DONVI m ON m.TaiKhoanId = t.Id AND m.IsDangChon = 1
    WHERE s.DonViDung IS NOT NULL AND m.DonViId <> s.DonViDung
      AND NOT EXISTS (SELECT 1 FROM dbo._bk_TAIKHOAN_DONVI_lech_20261212 b WHERE b.Id = m.Id);

    UPDATE m SET DonViId = s.DonViDung, NgaySua = GETDATE(), NguoiSua = 'claude:dadonvi-1212'
    FROM dbo.TAIKHOAN_DONVI m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId JOIN @S s ON s.UserName = t.UserName
    WHERE m.IsDangChon = 1 AND s.DonViDung IS NOT NULL AND m.DonViId <> s.DonViDung
      AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI x WHERE x.TaiKhoanId = t.Id AND x.DonViId = s.DonViDung);
    SELECT N'TAIKHOAN_DONVI đã sửa' AS Muc, @@ROWCOUNT AS SoDong;

    UPDATE t SET DonViId = s.DonViDung
    FROM dbo.TAIKHOAN t JOIN @S s ON s.UserName = t.UserName
    WHERE s.DonViDung IS NOT NULL AND (t.DonViId IS NULL OR t.DonViId <> s.DonViDung);
    SELECT N'TAIKHOAN.DonViId đã sửa' AS Muc, @@ROWCOUNT AS SoDong;
COMMIT;
GO
SELECT t.UserName, dt.TenGoi AS DonViTaiKhoan, dm.TenGoi AS DonViThanhVien, m.IsDangChon, m.IsMacDinh, m.IsXemTatCa, dn.TenGoi AS DonViHoSo
FROM dbo.TAIKHOAN t
LEFT JOIN dbo.DM_DONVI dt ON dt.Id = t.DonViId
LEFT JOIN dbo.TAIKHOAN_DONVI m ON m.TaiKhoanId = t.Id
LEFT JOIN dbo.DM_DONVI dm ON dm.Id = m.DonViId
LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
LEFT JOIN dbo.DM_DONVI dn ON dn.Id = n.DonViId
WHERE t.UserName IN (N'giaobtq', N'haota');
SELECT N'Tài khoản lệch đơn vị với hồ sơ còn lại' AS Muc, COUNT(*) AS SoLuong
FROM dbo.TAIKHOAN t JOIN dbo.TAIKHOAN_DONVI m ON m.TaiKhoanId = t.Id AND m.IsDangChon = 1 AND m.IsActived = 1
JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId WHERE t.IsDeleted = 0 AND n.DonViId <> m.DonViId;
GO
