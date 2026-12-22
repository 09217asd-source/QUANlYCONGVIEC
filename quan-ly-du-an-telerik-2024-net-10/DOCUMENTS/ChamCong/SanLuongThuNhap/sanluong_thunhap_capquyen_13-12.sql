/* =====================================================================================================================
   «Sản lượng – Thu nhập» (chamcongnhanvien_sanluongthunhapcontroller): cấp quyền XEM cho mọi người đang có quyền Xem
   một chức năng trong nhóm «Chấm công – Sản lượng dự án» (chủ dự án 13/12: «gắn quyền chức năng này cho những ai đang có
   quyền những chức năng chấm công sản lượng trên PROD»).
   - Vai trò / nhóm quyền có Xem một chức năng cùng nhóm SYS_MENU → thêm Xem màn này (PHANQUYEN), trừ vai trò
     «Cộng tác viên / thời vụ» (người tự chấm QR, không xem thu nhập cả dự án — admin bật tay ở /VaiTro nếu cần).
   - Người có Xem chức năng cùng nhóm qua quyền riêng (HT_QUYEN_RIENG.MaThem) mà vẫn chưa có → cấp thêm Xem riêng.
   - Không đụng người bị chặn riêng màn này (MaBo); không đổi Thêm / Sửa / Duyệt; chỉ cộng thêm, không ai mất quyền.
   Dữ liệu vẫn lọc theo dự án người xem có quyền (sp_CL_SANLUONG_THUNHAP / fn_CL_SL_Quyen).
   Idempotent. ĐÃ CHẠY: DEV ✓ 13/12 · PROD ✓ 13/12 (xem ghi chú sanluong-thunhap-1312.md)
   Phục hồi: khối cuối tệp.
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
IF OBJECT_ID('dbo._bk_PHANQUYEN_sltn4_20261213') IS NULL
    SELECT * INTO dbo._bk_PHANQUYEN_sltn4_20261213 FROM dbo.PHANQUYEN WHERE ControllerName = 'chamcongnhanvien_sanluongthunhapcontroller';
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_sltn4_20261213') IS NULL
    SELECT * INTO dbo._bk_HT_QUYEN_RIENG_sltn4_20261213 FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'chamcongnhanvien_sanluongthunhapcontroller';
GO
BEGIN TRAN;
DECLARE @C varchar(300) = 'chamcongnhanvien_sanluongthunhapcontroller';
DECLARE @Nhom TABLE (ControllerName varchar(300) PRIMARY KEY);
INSERT @Nhom SELECT DISTINCT M.ControllerName FROM dbo.SYS_MENU M
WHERE M.NhomQuyenId = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = @C)
  AND M.ControllerName <> @C AND ISNULL(M.ControllerName, '') <> '' AND M.IsActived = 1;

DECLARE @Truoc int = (SELECT COUNT(DISTINCT UserName) FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) WHERE ControllerName = @C AND Ma & 1 = 1);

-- 1) Vai trò / nhóm quyền
DECLARE @VT TABLE (VaiTroId uniqueidentifier PRIMARY KEY);
INSERT @VT SELECT DISTINCT P.VaiTroId FROM dbo.PHANQUYEN P JOIN dbo.VAITRO V ON V.Id = P.VaiTroId AND ISNULL(V.IsDeleted, 0) = 0
WHERE P.IsXem = 1 AND P.ControllerName IN (SELECT ControllerName FROM @Nhom)
  AND V.TenGoi <> N'Cộng tác viên / thời vụ'
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN Q WHERE Q.VaiTroId = P.VaiTroId AND Q.ControllerName = @C AND Q.IsXem = 1);
UPDATE Q SET IsXem = 1 FROM dbo.PHANQUYEN Q JOIN @VT V ON V.VaiTroId = Q.VaiTroId WHERE Q.ControllerName = @C;
INSERT dbo.PHANQUYEN (VaiTroId, ControllerName, IsXem)
SELECT V.VaiTroId, @C, 1 FROM @VT V WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN Q WHERE Q.VaiTroId = V.VaiTroId AND Q.ControllerName = @C);
DECLARE @SoVT int = (SELECT COUNT(*) FROM @VT);

-- 2) Người có Xem chức năng cùng nhóm (kể cả qua quyền riêng) mà vẫn chưa có Xem màn này, không bị chặn riêng
DECLARE @TK TABLE (TaiKhoanId uniqueidentifier PRIMARY KEY);
INSERT @TK SELECT DISTINCT B.TaiKhoanId FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) B
JOIN dbo.TAIKHOAN T ON T.Id = B.TaiKhoanId AND ISNULL(T.IsDeleted, 0) = 0
WHERE B.Ma & 1 = 1 AND B.ControllerName IN (SELECT ControllerName FROM @Nhom)
  AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenHieuLuc_Bang(T.UserName) X WHERE X.ControllerName = @C AND X.Ma & 1 = 1)
  AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG R WHERE R.TaiKhoanId = B.TaiKhoanId AND R.ControllerName = @C AND ISNULL(R.MaBo, 0) <> 0);
UPDATE R SET MaThem = ISNULL(R.MaThem, 0) | 1, NguoiSua = 'claude:sltn-capquyen', NgaySua = GETDATE(),
       LyDo = N'13/12/2026 Sản lượng – Thu nhập: có quyền Xem chức năng nhóm Chấm công – Sản lượng dự án'
FROM dbo.HT_QUYEN_RIENG R JOIN @TK K ON K.TaiKhoanId = R.TaiKhoanId WHERE R.ControllerName = @C;
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, LyDo, NguoiSua, NgaySua)
SELECT K.TaiKhoanId, @C, 0, 1, N'13/12/2026 Sản lượng – Thu nhập: có quyền Xem chức năng nhóm Chấm công – Sản lượng dự án', 'claude:sltn-capquyen', GETDATE()
FROM @TK K WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG R WHERE R.TaiKhoanId = K.TaiKhoanId AND R.ControllerName = @C);

DECLARE @Sau int = (SELECT COUNT(DISTINCT UserName) FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) WHERE ControllerName = @C AND Ma & 1 = 1);
COMMIT;
SELECT VaiTroThem = @SoVT, NguoiQuyenRieng = (SELECT COUNT(*) FROM @TK), TKXemTruoc = @Truoc, TKXemSau = @Sau,
       NguoiCapRieng = (SELECT STRING_AGG(T.UserName, ',') FROM @TK K JOIN dbo.TAIKHOAN T ON T.Id = K.TaiKhoanId);
GO

/* ---------- PHỤC HỒI (chạy tay khi cần) ----------
BEGIN TRAN;
DELETE FROM dbo.PHANQUYEN WHERE ControllerName = 'chamcongnhanvien_sanluongthunhapcontroller';
INSERT dbo.PHANQUYEN SELECT * FROM dbo._bk_PHANQUYEN_sltn4_20261213;
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'chamcongnhanvien_sanluongthunhapcontroller';
INSERT dbo.HT_QUYEN_RIENG SELECT * FROM dbo._bk_HT_QUYEN_RIENG_sltn4_20261213;
COMMIT;
*/
