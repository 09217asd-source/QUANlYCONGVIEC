/* Phase 21b (30/11/2026) — gắn khách cho 6 dự án PROD còn thiếu ChuDauTuId sau phase21 (người dùng giao "tự động hoá, kiểm tra sau").
   - ttdnd, seo (khách ghi "dnd")            → tạo khách "Công ty DND"
   - SHHT-DongThap, SHHT-TraVinh ("FSI")      → tạo khách "Công ty FSI"
   - CAMERA-XUYENMOC                          → khách có sẵn "Văn phòng HĐND và UBND xã Xuyên Mộc" (mã xm)
   - CAMERA-TRANGBOM                          → khách có sẵn "Ban Quản lý dự án huyện Trảng Bom" (mã bqltb)
   Đổi ý: sửa trên màn dự án (chọn khách khác) hoặc dùng Gộp khách ở danh mục. Chạy được nhiều lần. */
SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @u varchar(256) = 'thongnhat-kh';
DECLARE @dnd uniqueidentifier = (SELECT TOP 1 Id FROM dbo.DM_CHUDAUTU WHERE ISNULL(IsDeleted,0)=0 AND TenToChuc = N'Công ty DND');
IF @dnd IS NULL BEGIN SET @dnd = NEWID();
    INSERT INTO dbo.DM_CHUDAUTU (Id, MaToChuc, TenToChuc, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted) VALUES (@dnd, 'DND', N'Công ty DND', GETDATE(), @u, GETDATE(), @u, 1, 0); END
DECLARE @fsi uniqueidentifier = (SELECT TOP 1 Id FROM dbo.DM_CHUDAUTU WHERE ISNULL(IsDeleted,0)=0 AND TenToChuc = N'Công ty FSI');
IF @fsi IS NULL BEGIN SET @fsi = NEWID();
    INSERT INTO dbo.DM_CHUDAUTU (Id, MaToChuc, TenToChuc, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted) VALUES (@fsi, 'FSI', N'Công ty FSI', GETDATE(), @u, GETDATE(), @u, 1, 0); END
DECLARE @xm uniqueidentifier = (SELECT TOP 1 Id FROM dbo.DM_CHUDAUTU WHERE ISNULL(IsDeleted,0)=0 AND MaToChuc = 'xm');
DECLARE @tb uniqueidentifier = (SELECT TOP 1 Id FROM dbo.DM_CHUDAUTU WHERE ISNULL(IsDeleted,0)=0 AND MaToChuc = 'bqltb');
UPDATE d SET ChuDauTuId = m.Kh, NgaySua = GETDATE(), NguoiSua = @u
FROM dbo.DUAN_QUANLYDUAN d JOIN (VALUES ('ttdnd', @dnd), ('seo', @dnd), ('SHHT-DongThap', @fsi), ('SHHT-TraVinh', @fsi), ('CAMERA-XUYENMOC', @xm), ('CAMERA-TRANGBOM', @tb)) m(Ma, Kh) ON m.Ma = d.MaDuAn
WHERE ISNULL(d.IsDeleted,0) = 0 AND d.ChuDauTuId IS NULL AND m.Kh IS NOT NULL;
UPDATE d SET ChuDauTu = LEFT(c.TenToChuc, 500) FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.DM_CHUDAUTU c ON c.Id = d.ChuDauTuId
WHERE ISNULL(d.IsDeleted,0) = 0 AND ISNULL(d.ChuDauTu, N'') <> LEFT(c.TenToChuc, 500);
COMMIT;
GO
