/* CHUYỂN 5 DỰ ÁN ĐANG GẮN SAI ĐƠN VỊ HINOVA (16/12/2026) — chủ dự án «Chuyển rồi áp».
   O2, KT_CQD, DTI-DNI → O2 VIỆT NAM; ttdnd, seo → DND. Kèm đơn vị của công việc thuộc 5 dự án (DUAN_QUANLYCONGVIEC.DonViId).
   Nhận theo Id (PROD). KHÔNG đụng: DTI_DNI (gạch dưới, dự án khác), chứng từ tài chính (DonViId của phiếu = pháp nhân chi trả).
   Sao lưu _bk_DUAN_DONVI_5duan_20261216. Chạy lại không đổi gì thêm. CHỈ PROD (DEV không có 5 dự án này). ĐÃ CHẠY PROD 16/12: 5 dự án + 149 công việc. */
SET NOCOUNT ON; SET XACT_ABORT ON;
IF OBJECT_ID('dbo._bk_DUAN_DONVI_5duan_20261216') IS NULL
    CREATE TABLE dbo._bk_DUAN_DONVI_5duan_20261216 (Bang sysname, Id uniqueidentifier, DonViIdCu uniqueidentifier NULL, DonViIdMoi uniqueidentifier, Luc datetime DEFAULT GETDATE(), PRIMARY KEY (Bang, Id));
DECLARE @o2 uniqueidentifier = '2F0EB54E-3FE2-4AD7-A6C8-9F35D4A1A55B', @dnd uniqueidentifier = 'DA90BCED-D5BB-4B69-BDE7-0CBE4F1FF00C', @hnv uniqueidentifier = '06F58867-F9A1-4F3D-84A9-7C78352ED824';
DECLARE @m TABLE (Id uniqueidentifier PRIMARY KEY, Ma nvarchar(50), Moi uniqueidentifier);
INSERT @m VALUES ('485FE3E2-4BF4-4EAE-B5A1-F3E169AD671A', N'O2', @o2), ('D394564D-B270-448E-B38B-F365939C08F4', N'KT_CQD', @o2), ('41184306-77E3-4BF5-9F60-EC19BF60FD93', N'DTI-DNI', @o2),
                 ('06D3C32B-0D00-4E5A-BB33-1E106D063874', N'ttdnd', @dnd), ('7CC86C1F-F7AD-4E17-9A06-EBCF578A9D66', N'seo', @dnd);
IF (SELECT COUNT(*) FROM @m m JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = m.Id AND d.MaDuAn = m.Ma) <> 5 THROW 51990, N'Không đủ 5 dự án đúng mã — dừng.', 1;
BEGIN TRAN;
    INSERT dbo._bk_DUAN_DONVI_5duan_20261216 (Bang, Id, DonViIdCu, DonViIdMoi)
        SELECT 'DUAN_QUANLYDUAN', d.Id, d.DonViId, m.Moi FROM @m m JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = m.Id WHERE d.DonViId = @hnv
        UNION ALL SELECT 'DUAN_QUANLYCONGVIEC', v.Id, v.DonViId, m.Moi FROM @m m JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.DuAnId = m.Id WHERE v.DonViId = @hnv
        EXCEPT SELECT Bang, Id, DonViIdCu, DonViIdMoi FROM dbo._bk_DUAN_DONVI_5duan_20261216;
    UPDATE d SET DonViId = b.DonViIdMoi FROM dbo.DUAN_QUANLYDUAN d JOIN dbo._bk_DUAN_DONVI_5duan_20261216 b ON b.Bang = 'DUAN_QUANLYDUAN' AND b.Id = d.Id WHERE d.DonViId = @hnv;
    UPDATE v SET DonViId = b.DonViIdMoi FROM dbo.DUAN_QUANLYCONGVIEC v JOIN dbo._bk_DUAN_DONVI_5duan_20261216 b ON b.Bang = 'DUAN_QUANLYCONGVIEC' AND b.Id = v.Id WHERE v.DonViId = @hnv;
COMMIT;
SELECT d.MaDuAn, x.TenGoi, (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.DuAnId = d.Id AND v.DonViId = d.DonViId) ViecDung, (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.DuAnId = d.Id AND ISNULL(v.DonViId, @hnv) <> d.DonViId) ViecLech
FROM @m m JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = m.Id JOIN dbo.DM_DONVI x ON x.Id = d.DonViId;
GO
/* PHỤC HỒI (bỏ chú thích):
UPDATE d SET DonViId = b.DonViIdCu FROM dbo.DUAN_QUANLYDUAN d JOIN dbo._bk_DUAN_DONVI_5duan_20261216 b ON b.Bang = 'DUAN_QUANLYDUAN' AND b.Id = d.Id WHERE d.DonViId = b.DonViIdMoi;
UPDATE v SET DonViId = b.DonViIdCu FROM dbo.DUAN_QUANLYCONGVIEC v JOIN dbo._bk_DUAN_DONVI_5duan_20261216 b ON b.Bang = 'DUAN_QUANLYCONGVIEC' AND b.Id = v.Id WHERE v.DonViId = b.DonViIdMoi;
*/
