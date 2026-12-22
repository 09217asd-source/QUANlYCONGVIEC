/* 07/12/2026 — sp_CL_CHAMNHANH: thêm lệnh CHỈ ĐỌC «the-ma» (NhanSuIds[] → thẻ QR riêng CANHAN đang hiệu lực, chỉ thẻ thuộc dự án người xem có quyền
   chấm công: fn_CL_CHAMNHANH_Quyen & 1; không sinh token, không ghi dữ liệu) cho helper FE SBChamNhanh.qrNguoi (nguyentac-qr-duan-nguoilaodong-0712).
   CÁCH VÁ: đọc OBJECT_DEFINITION hiện có của DB đang chạy, chèn khối the-ma trước «QUẢN LÝ MÃ CHẤM CÔNG CÁC DỰ ÁN» rồi ALTER
   → không đè thay đổi của phiên khác (DEV 07/12 đã có bản quyền riêng fn_HT_QuyenHieuLuc_Ma, PROD chưa). Idempotent: đã có 'the-ma' thì bỏ qua.
   Đổi: CHỈ dbo.sp_CL_CHAMNHANH.
   Sao lưu tự động: bảng dbo._bk_sp_CL_CHAMNHANH_20261207 (định nghĩa trước khi vá).
   PHỤC HỒI: khối chú thích cuối tệp.
   ĐÃ CHẠY: DEV 07/12/2026; PROD 07/12/2026 ✓ (chủ dự án «Chạy lên PROD»): +21 dòng / −0, md5 PROD = DEV 020ABDAB1300860DB787EAB76BB0980B, ca thử chỉ đọc ceo 3 thẻ / không quyền [] , LOG/THE không đổi. */
SET NOCOUNT ON;
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_CL_CHAMNHANH'));
IF @d IS NULL THROW 50001, N'Không thấy dbo.sp_CL_CHAMNHANH', 1;
IF CHARINDEX(N'@iLenh = ''the-ma''', @d) > 0
BEGIN PRINT N'Đã có the-ma — bỏ qua.'; RETURN; END
DECLARE @moc NVARCHAR(200) = N'    /* ---------- QUẢN LÝ MÃ CHẤM CÔNG CÁC DỰ ÁN CÔNG TY';
IF (LEN(@d) - LEN(REPLACE(@d, @moc, N''))) / LEN(@moc) <> 1 THROW 50002, N'Không thấy (hoặc thấy nhiều) điểm chèn — không vá.', 1;
IF OBJECT_ID(N'dbo._bk_sp_CL_CHAMNHANH_20261207') IS NULL CREATE TABLE dbo._bk_sp_CL_CHAMNHANH_20261207 (Id INT IDENTITY PRIMARY KEY, LuuLuc DATETIME DEFAULT GETDATE(), DinhNghia NVARCHAR(MAX));
INSERT dbo._bk_sp_CL_CHAMNHANH_20261207 (DinhNghia) VALUES (@d);
DECLARE @blk NVARCHAR(MAX) = N'    /* ---------- 07/12: THẺ RIÊNG THEO DANH SÁCH NGƯỜI (helper SBChamNhanh.qrNguoi ở hồ sơ / ngăn xem / NSCL — màn không có dự án) ----------
       CHỈ ĐỌC, không sinh token; chỉ thẻ CANHAN đang hiệu lực thuộc dự án người xem có quyền chấm công (bit 1). Tối đa 500 người / lần. */
    IF @iLenh = ''the-ma''
    BEGIN
        IF @u LIKE N''ns:%'' THROW 51319, N''Lệnh không hợp lệ.'', 1;
        DECLARE @tmNs TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @tmNs SELECT DISTINCT TOP (500) x.Id FROM OPENJSON(@j, ''$.NhanSuIds'') o
            CROSS APPLY (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.value) AS Id) x WHERE x.Id IS NOT NULL;
        SET @kq = (
            SELECT CAST(th.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, th.Token, CONVERT(VARCHAR(10), th.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), th.HetHan, 23) AS HetHan,
                   CAST(th.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn
            FROM @tmNs n
            CROSS APPLY (SELECT TOP 1 x.NhanSuId, x.Token, x.HieuLucTu, x.HetHan, x.DuAnId FROM dbo.CL_CHAMNHANH_THE x
                         WHERE x.NhanSuId = n.NhanSuId AND x.TrangThai = 1 AND x.Loai = ''CANHAN'' ORDER BY x.NgayCap DESC) th
            JOIN dbo.THONGTINNHANSU t ON t.Id = th.NhanSuId
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = th.DuAnId
            WHERE th.DuAnId IS NOT NULL AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, th.DuAnId) & 1) = 1
            FOR JSON PATH);
        SELECT ISNULL(@kq, N''[]'') AS Json; RETURN;
    END

';
SET @d = REPLACE(@d, @moc, @blk + @moc);
SET @d = STUFF(@d, PATINDEX(N'%CREATE%PROCEDURE%dbo.sp_CL_CHAMNHANH%', @d), 6, N'ALTER');
EXEC sys.sp_executesql @d;
PRINT N'Đã thêm the-ma.';
GO
/* ===== PHỤC HỒI (chạy riêng khi cần) =====
DECLARE @g NVARCHAR(MAX) = (SELECT TOP 1 DinhNghia FROM dbo._bk_sp_CL_CHAMNHANH_20261207 ORDER BY Id);
SET @g = STUFF(@g, PATINDEX(N'%CREATE%PROCEDURE%dbo.sp_CL_CHAMNHANH%', @g), 6, N'ALTER');
EXEC sys.sp_executesql @g;
*/
