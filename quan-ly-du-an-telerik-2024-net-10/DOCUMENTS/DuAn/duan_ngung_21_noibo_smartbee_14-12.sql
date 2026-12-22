/* =====================================================================================
   Rà «Chưa có HĐ» (14/12/2026) — chủ dự án chọn:
     (1) 21 dự án không còn hoạt động từ 2025 → Ngừng (TrangThaiDuAnId = 6 «Kết thúc»)
     (2) sp.smartbee → dự án nội bộ (DUAN_QUANTRI_CO.LaNoiBo = 1, qua sp_DUAN_QuanTriChiPhi NOIBO_LUU, có _LS)
     (sh_nt / off.up_hnddn «trùng»: để nguyên theo chủ dự án)
   Idempotent. Sao lưu _bk_DUAN_QUANLYDUAN_20261214_ngung (Id, TrangThaiDuAnId cũ).
   Nhật ký DUAN_QUANLYDUAN_THAOTAC_LOG DOI_TRANGTHAI, Nguoi 'claude:ngung-1412'.
   Đã chạy: DEV 14/12/2026 · PROD 14/12/2026
   ===================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @Nguoi NVARCHAR(200) = N'claude:ngung-1412';
DECLARE @ma TABLE (Ma NVARCHAR(200) PRIMARY KEY);
INSERT @ma VALUES (N'NHNN-TW'), (N'NHNN-VIETNAM'), (N'SHHT-DongThap'), (N'SHHT-TanPhuoc'), (N'SHHT-AnGiang'), (N'SHHT-TraVinh'),
  (N'CAMERA-TRANGBOM'), (N'CAMERA-XUYENMOC'), (N'LOP4_LOP8_CHAUDUC'), (N'TVS-TCT-BRVT'), (N'CTT-TUTraVinh'), (N'CTT-TTUDongNai'),
  (N'PHKG-TUTV'), (N'MOHINH 4.0 TCT BRVT'), (N'HOANGLAM2025'), (N'VKS-HIDAY'), (N'KT'), (N'TBDAUCUOI-DONGNAI'), (N'HND-QN'),
  (N'CTT_BANPHONGTRAO_HAIPHONG'), (N'DKKM-DongNai');

IF OBJECT_ID('dbo._bk_DUAN_QUANLYDUAN_20261214_ngung') IS NULL
    CREATE TABLE dbo._bk_DUAN_QUANLYDUAN_20261214_ngung (
        Id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY, MaDuAn NVARCHAR(200) NULL, TrangThaiDuAnId INT NULL,
        NgaySaoLuu DATETIME NOT NULL DEFAULT GETDATE());

BEGIN TRAN;
DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, TTCu INT NULL);
INSERT @ds (Id, TTCu)
SELECT d.Id, d.TrangThaiDuAnId FROM dbo.DUAN_QUANLYDUAN d JOIN @ma m ON m.Ma = d.MaDuAn
WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) <> 6;

INSERT dbo._bk_DUAN_QUANLYDUAN_20261214_ngung (Id, MaDuAn, TrangThaiDuAnId)
SELECT d.Id, d.MaDuAn, d.TrangThaiDuAnId FROM dbo.DUAN_QUANLYDUAN d JOIN @ds s ON s.Id = d.Id
WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_DUAN_QUANLYDUAN_20261214_ngung b WHERE b.Id = d.Id);

UPDATE d SET d.TrangThaiDuAnId = 6 FROM dbo.DUAN_QUANLYDUAN d JOIN @ds s ON s.Id = d.Id;

INSERT dbo.DUAN_QUANLYDUAN_THAOTAC_LOG (DuAnId, HanhDong, NoiDung, Nguoi, NgayTao)
SELECT s.Id, 'DOI_TRANGTHAI',
       N'{"TrangThaiTruoc":' + ISNULL(CAST(s.TTCu AS VARCHAR(10)), 'null') + N',"TrangThaiSau":6,"LyDo":"Không hoạt động từ 2025, chưa có HĐ → ngừng (chủ dự án 14/12)"}',
       @Nguoi, GETDATE()
FROM @ds s;
COMMIT;
SELECT COUNT(*) AS SoDuAnNgung FROM @ds;

-- (2) sp.smartbee → nội bộ
DECLARE @sb UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn = N'sp.smartbee' AND ISNULL(IsDeleted, 0) = 0);
IF @sb IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO WHERE DuAnId = @sb AND LaNoiBo = 1)
BEGIN
    DECLARE @j NVARCHAR(MAX) = N'[{"DuAnId":"' + CAST(@sb AS NVARCHAR(36)) + N'","LaNoiBo":true,"GhiChu":"Sản phẩm nội bộ SmartBee (chủ dự án 14/12)"}]';
    EXEC dbo.sp_DUAN_QuanTriChiPhi @iLenh = 'NOIBO_LUU', @iUserName = @Nguoi, @iSuaKT = 1, @iDanhSach = @j;
END
GO

/* ------------------------- KHỐI PHỤC HỒI (chạy tay khi cần) -------------------------
BEGIN TRAN;
UPDATE d SET d.TrangThaiDuAnId = b.TrangThaiDuAnId
FROM dbo.DUAN_QUANLYDUAN d JOIN dbo._bk_DUAN_QUANLYDUAN_20261214_ngung b ON b.Id = d.Id WHERE d.TrangThaiDuAnId = 6;
DELETE dbo.DUAN_QUANLYDUAN_THAOTAC_LOG WHERE Nguoi = N'claude:ngung-1412';
COMMIT;
DECLARE @sb UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn = N'sp.smartbee' AND ISNULL(IsDeleted, 0) = 0);
DECLARE @j NVARCHAR(MAX) = N'[{"DuAnId":"' + CAST(@sb AS NVARCHAR(36)) + N'","LaNoiBo":false}]';
EXEC dbo.sp_DUAN_QuanTriChiPhi @iLenh = 'NOIBO_LUU', @iUserName = N'claude:ngung-1412-phuchoi', @iSuaKT = 1, @iDanhSach = @j;
------------------------------------------------------------------------------------- */
