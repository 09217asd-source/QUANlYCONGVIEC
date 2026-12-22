/* CHUYỂN DỰ ÁN dti_hy HINOVA → O2 (16/12/2026) — chủ dự án «dự án này của công ty O2, hãy cập nhật»; hợp đồng 2326/HĐTV-O2-SKHCN, nhà thầu O2. Kèm đơn vị của công việc thuộc dự án.
   Không đụng chứng từ tài chính. Sao lưu chung bảng _bk_DUAN_DONVI_5duan_20261216 (chạy sau chuyen_5duan_o2_dnd_16-12.sql). Chạy lại không đổi gì thêm. CHỈ PROD. ĐÃ CHẠY PROD 16/12 chiều. */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @id uniqueidentifier = '12ADED33-B370-4E24-A13C-C2EBB590E55A', @o2 uniqueidentifier = '2F0EB54E-3FE2-4AD7-A6C8-9F35D4A1A55B', @hnv uniqueidentifier = '06F58867-F9A1-4F3D-84A9-7C78352ED824';
IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @id AND MaDuAn = N'dti_hy') THROW 51990, N'Không đúng dự án dti_hy — dừng.', 1;
BEGIN TRAN;
    INSERT dbo._bk_DUAN_DONVI_5duan_20261216 (Bang, Id, DonViIdCu, DonViIdMoi)
        SELECT x.Bang, x.Id, x.DonViId, @o2
        FROM (SELECT CAST('DUAN_QUANLYDUAN' AS sysname) Bang, Id, DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @id
              UNION ALL SELECT 'DUAN_QUANLYCONGVIEC', Id, DonViId FROM dbo.DUAN_QUANLYCONGVIEC WHERE DuAnId = @id) x
        WHERE x.DonViId = @hnv AND NOT EXISTS (SELECT 1 FROM dbo._bk_DUAN_DONVI_5duan_20261216 b WHERE b.Bang = x.Bang AND b.Id = x.Id);
    UPDATE dbo.DUAN_QUANLYDUAN SET DonViId = @o2 WHERE Id = @id AND DonViId = @hnv;
    UPDATE dbo.DUAN_QUANLYCONGVIEC SET DonViId = @o2 WHERE DuAnId = @id AND DonViId = @hnv;
COMMIT;
SELECT d.MaDuAn, x.TenGoi, (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.DuAnId = d.Id AND v.DonViId = @o2) ViecO2, (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.DuAnId = d.Id AND ISNULL(v.DonViId, @hnv) <> @o2) ViecLech,
       (SELECT COUNT(*) FROM dbo._bk_DUAN_DONVI_5duan_20261216) TongSaoLuu FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.DM_DONVI x ON x.Id = d.DonViId WHERE d.Id = @id;
GO
/* PHỤC HỒI (bỏ chú thích):
UPDATE d SET DonViId = b.DonViIdCu FROM dbo.DUAN_QUANLYDUAN d JOIN dbo._bk_DUAN_DONVI_5duan_20261216 b ON b.Bang = 'DUAN_QUANLYDUAN' AND b.Id = d.Id WHERE d.Id = '12ADED33-B370-4E24-A13C-C2EBB590E55A';
UPDATE v SET DonViId = b.DonViIdCu FROM dbo.DUAN_QUANLYCONGVIEC v JOIN dbo._bk_DUAN_DONVI_5duan_20261216 b ON b.Bang = 'DUAN_QUANLYCONGVIEC' AND b.Id = v.Id WHERE v.DuAnId = '12ADED33-B370-4E24-A13C-C2EBB590E55A';
*/
