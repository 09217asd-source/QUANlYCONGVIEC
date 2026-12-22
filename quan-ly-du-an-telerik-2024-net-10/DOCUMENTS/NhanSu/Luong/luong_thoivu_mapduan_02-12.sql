/* 02/12/2026 — người dùng duyệt «Ghi theo đề xuất»: sửa dự án của tệp chứng từ + chi phí dự án import-drive cũ
   TUDN → 26.shtudn (trước để 26.clshlonghai) · DULT (thư mục «chi CTV - DULT») → CL_DU_longthanh (trước để Lái Thiêu) · SH AG → SH-SNVAG-2025-2026.
   Tệp: lịch sử HR_LUONG_TEPCHITRA_LS (SUA). Chi phí: lịch sử HR_THOIVU_CHITRA_LS (Bang CP, SUA) + sao lưu _bk_cp_tudn_20261202. CHỈ PROD (DEV không có các dự án này). */
SET XACT_ABORT ON;
DECLARE @Nguoi NVARCHAR(100) = N'ceo', @LanT UNIQUEIDENTIFIER = NEWID(), @LanC UNIQUEIDENTIFIER = NEWID();
DECLARE @TUDN UNIQUEIDENTIFIER = (SELECT Id FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn = N'26.shtudn' AND ISNULL(IsDeleted,0)=0),
        @DULT UNIQUEIDENTIFIER = (SELECT Id FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn = N'CL_DU_longthanh' AND ISNULL(IsDeleted,0)=0),
        @SHAG UNIQUEIDENTIFIER = (SELECT Id FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn = N'SH-SNVAG-2025-2026' AND ISNULL(IsDeleted,0)=0);
IF @TUDN IS NULL OR @DULT IS NULL OR @SHAG IS NULL THROW 51990, N'Thiếu dự án đích.', 1;
DECLARE @T TABLE (Id UNIQUEIDENTIFIER, Moi UNIQUEIDENTIFIER, Snap NVARCHAR(MAX));
INSERT @T SELECT t.Id, x.Moi, (SELECT t2.Id, t2.Nam, t2.Thang, t2.ThangDen, t2.Loai, t2.DuAnId, t2.TenFile, t2.GhiChu FROM dbo.HR_LUONG_TEPCHITRA t2 WHERE t2.Id = t.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
FROM dbo.HR_LUONG_TEPCHITRA t
CROSS APPLY (SELECT Moi = CASE WHEN t.TenFile LIKE N'%TUDN%' OR t.ThuMuc LIKE N'%TUDN%' AND t.TenFile NOT LIKE N'%long h_i%' THEN @TUDN
                               WHEN t.ThuMuc LIKE N'%chi CTV - DULT%' OR t.TenFile LIKE N'%DULT%' THEN @DULT
                               WHEN t.TenFile LIKE N'%an giang%' OR t.TenFile LIKE N'%SHAG%' OR t.TenFile LIKE N'%SH AG%' OR t.TenFile LIKE N'%snv AG%' OR t.ThuMuc LIKE N'%SH AG%' THEN @SHAG END) x
WHERE t.IsDeleted = 0 AND t.Loai IN ('THOIVU', 'CK_CTV', 'CHIPHI') AND x.Moi IS NOT NULL AND ISNULL(t.DuAnId, '00000000-0000-0000-0000-000000000000') <> x.Moi;
IF OBJECT_ID('dbo._bk_cp_tudn_20261202') IS NULL
    SELECT c.* INTO dbo._bk_cp_tudn_20261202 FROM dbo.DUAN_CHIPHI_TUCHI c WHERE c.GhiChu = N'import-drive' AND c.NoiDungChi LIKE N'%TUDN%';
DECLARE @C TABLE (Id UNIQUEIDENTIFIER, Snap NVARCHAR(MAX), Nam INT, Thang INT);
INSERT @C SELECT c.Id, (SELECT c2.* FROM dbo.DUAN_CHIPHI_TUCHI c2 WHERE c2.Id = c.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), YEAR(c.NgayChi), MONTH(c.NgayChi)
FROM dbo.DUAN_CHIPHI_TUCHI c WHERE c.GhiChu = N'import-drive' AND c.NoiDungChi LIKE N'%TUDN%' AND c.DuAnId <> @TUDN AND ISNULL(c.IsDeleted, 0) = 0;
BEGIN TRAN;
UPDATE t SET DuAnId = x.Moi, NguoiSua = @Nguoi, NgaySua = GETDATE() FROM dbo.HR_LUONG_TEPCHITRA t JOIN @T x ON x.Id = t.Id;
INSERT dbo.HR_LUONG_TEPCHITRA_LS (LanId, TepId, ThaoTac, SnapCu, SnapMoi, LyDo, Nguoi)
SELECT @LanT, x.Id, 'SUA', x.Snap, (SELECT t.Id, t.Nam, t.Thang, t.ThangDen, t.Loai, t.DuAnId, t.TenFile, t.GhiChu FROM dbo.HR_LUONG_TEPCHITRA t WHERE t.Id = x.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
       N'Sửa dự án tệp (TUDN → 26.shtudn · DULT → Đảng ủy Long Thành · SH AG → Số hóa SNV An Giang) — người dùng duyệt', @Nguoi FROM @T x;
UPDATE c SET DuAnId = @TUDN, NguoiSua = (SELECT TOP 1 NguoiSua FROM dbo.DUAN_CHIPHI_TUCHI WHERE Id = c.Id), NgaySua = GETDATE() FROM dbo.DUAN_CHIPHI_TUCHI c JOIN @C x ON x.Id = c.Id;
INSERT dbo.HR_THOIVU_CHITRA_LS (LanId, Bang, RefId, Nam, Thang, ThaoTac, SnapCu, SnapMoi, LyDo, Nguoi)
SELECT @LanC, 'CP', x.Id, x.Nam, x.Thang, 'SUA', x.Snap, (SELECT c.* FROM dbo.DUAN_CHIPHI_TUCHI c WHERE c.Id = x.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
       N'Chi phí CTV TUDN chuyển từ 26.clshlonghai sang 26.shtudn (Tỉnh ủy Đồng Nai) — người dùng duyệt', @Nguoi FROM @C x;
COMMIT;
SELECT SoTep = (SELECT COUNT(*) FROM @T), SoChiPhi = (SELECT COUNT(*) FROM @C), LanTep = @LanT, LanChiPhi = @LanC;
