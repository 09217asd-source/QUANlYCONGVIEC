/* 02/12/2026 — kiểm tra dữ liệu: 30 cặp trùng T10 (cùng người · tháng · số tiền · dự án, 2 tệp khác nhau: «ck all dự án số hoa (new)» và tệp từng dự án)
   do Google Sheets bỏ số 0 đầu của số tài khoản ở một số tệp → lần khử trùng theo STK không nhận ra. Giữ 1 dòng (ưu tiên tệp từng dự án), STK lấy bản có số 0 đầu;
   dòng kia xoá mềm. Lịch sử HR_THOIVU_CHITRA_LS (SUA + XOA chung LanId) → phục hồi theo lần. CHỈ PROD. Chạy lại được.
   CHỜ NGƯỜI DÙNG DUYỆT trước khi chạy. */
SET XACT_ABORT ON;
DECLARE @Lan UNIQUEIDENTIFIER = NEWID(), @Nguoi NVARCHAR(100) = N'ceo';
;WITH x AS (SELECT t.Id, t.SoTaiKhoan, k = CONCAT(t.Thang, N'|', dbo.fn_HR_THOIVU_TenKhop(t.HoTen), N'|', t.ThanhTien, N'|', t.DuAnId),
                   rn = ROW_NUMBER() OVER (PARTITION BY t.Thang, dbo.fn_HR_THOIVU_TenKhop(t.HoTen), t.ThanhTien, t.DuAnId ORDER BY CASE WHEN f.TenFile LIKE N'ck all%' THEN 1 ELSE 0 END, t.NgayTao, t.Id),
                   n = COUNT(*) OVER (PARTITION BY t.Thang, dbo.fn_HR_THOIVU_TenKhop(t.HoTen), t.ThanhTien, t.DuAnId)
            FROM dbo.HR_THOIVU_CHITRA t LEFT JOIN dbo.HR_LUONG_TEPCHITRA f ON f.Id = t.TepId WHERE t.IsDeleted = 0 AND t.Nam = 2026 AND t.Nguon = N'drive-ck')
SELECT * INTO #D FROM x WHERE n = 2;
DECLARE @Cu TABLE (Id UNIQUEIDENTIFIER, Snap NVARCHAR(MAX));
INSERT @Cu SELECT d.Id, (SELECT t.* FROM dbo.HR_THOIVU_CHITRA t WHERE t.Id = d.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) FROM #D d;
BEGIN TRAN;
UPDATE t SET SoTaiKhoan = (SELECT TOP 1 b.SoTaiKhoan FROM #D b WHERE b.k = a.k ORDER BY LEN(b.SoTaiKhoan) DESC), GhiChu = LEFT(ISNULL(t.GhiChu + N' · ', N'') + N'Đã gộp dòng trùng (2 lô CK)', 1000), NguoiSua = @Nguoi, NgaySua = GETDATE()
FROM dbo.HR_THOIVU_CHITRA t JOIN #D a ON a.Id = t.Id AND a.rn = 1;
INSERT dbo.HR_THOIVU_CHITRA_LS (LanId, Bang, RefId, Nam, Thang, ThaoTac, SnapCu, SnapMoi, LyDo, Nguoi, Truong)
SELECT @Lan, 'TV', t.Id, t.Nam, t.Thang, 'SUA', c.Snap, (SELECT t2.* FROM dbo.HR_THOIVU_CHITRA t2 WHERE t2.Id = t.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), N'Gộp dòng trùng T10 (STK mất số 0 đầu)', @Nguoi, N'SoTaiKhoan,GhiChu'
FROM dbo.HR_THOIVU_CHITRA t JOIN #D a ON a.Id = t.Id AND a.rn = 1 JOIN @Cu c ON c.Id = t.Id;
INSERT dbo.HR_THOIVU_CHITRA_LS (LanId, Bang, RefId, Nam, Thang, ThaoTac, SnapCu, LyDo, Nguoi)
SELECT @Lan, 'TV', t.Id, t.Nam, t.Thang, 'XOA', c.Snap, N'Trùng dòng (2 lô CK cùng người · số tiền) — đã gộp', @Nguoi FROM dbo.HR_THOIVU_CHITRA t JOIN #D a ON a.Id = t.Id AND a.rn = 2 JOIN @Cu c ON c.Id = t.Id;
UPDATE t SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE() FROM dbo.HR_THOIVU_CHITRA t JOIN #D a ON a.Id = t.Id AND a.rn = 2;
COMMIT;
SELECT SoXoa = (SELECT COUNT(*) FROM #D WHERE rn = 2), LanId = @Lan;
DROP TABLE #D;
