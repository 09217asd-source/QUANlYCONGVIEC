/* 02/12/2026 — GỘP 8 cặp trùng sau khi nhập chi trả thời vụ từ Drive: dòng kế thừa lương khoán (Nguon 'ke-thua-lk') trùng người + tháng + số tiền với dòng lô CK (Nguon 'drive-ck').
   Giữ dòng drive-ck (có STK, minh chứng), chuyển KhoanId của dòng kế thừa sang; dòng kế thừa xoá mềm. Lịch sử HR_THOIVU_CHITRA_LS (SUA + XOA, cùng LanId) → phục hồi theo lần. Chỉ PROD (DEV không có dữ liệu). Chạy lại được. */
SET XACT_ABORT ON;
DECLARE @Lan UNIQUEIDENTIFIER = NEWID(), @Nguoi NVARCHAR(100) = N'ceo';
DECLARE @P TABLE (KeThua UNIQUEIDENTIFIER, Drive UNIQUEIDENTIFIER, KhoanId UNIQUEIDENTIFIER);
INSERT @P SELECT a.Id, x.Id, a.KhoanId FROM dbo.HR_THOIVU_CHITRA a
CROSS APPLY (SELECT TOP 1 b.Id FROM dbo.HR_THOIVU_CHITRA b WHERE b.IsDeleted = 0 AND b.Nguon = N'drive-ck' AND b.Nam = a.Nam AND b.Thang = a.Thang AND b.ThanhTien = a.ThanhTien
             AND dbo.fn_HR_THOIVU_TenKhop(b.HoTen) COLLATE Latin1_General_CI_AI = dbo.fn_HR_THOIVU_TenKhop(a.HoTen) COLLATE Latin1_General_CI_AI ORDER BY b.NgayTao) x
WHERE a.IsDeleted = 0 AND a.Nguon = N'ke-thua-lk' AND a.Nam = 2026;
DECLARE @Cu TABLE (Id UNIQUEIDENTIFIER, Snap NVARCHAR(MAX));
INSERT @Cu SELECT t.Id, (SELECT t2.* FROM dbo.HR_THOIVU_CHITRA t2 WHERE t2.Id = t.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) FROM dbo.HR_THOIVU_CHITRA t WHERE t.Id IN (SELECT Drive FROM @P UNION SELECT KeThua FROM @P);
BEGIN TRAN;
UPDATE t SET KhoanId = COALESCE(t.KhoanId, p.KhoanId), GhiChu = LEFT(ISNULL(t.GhiChu + N' · ', N'') + N'Đã gộp dòng kế thừa lương khoán trùng', 1000), NguoiSua = @Nguoi, NgaySua = GETDATE()
FROM dbo.HR_THOIVU_CHITRA t JOIN @P p ON p.Drive = t.Id;
INSERT dbo.HR_THOIVU_CHITRA_LS (LanId, Bang, RefId, Nam, Thang, ThaoTac, SnapCu, SnapMoi, LyDo, Nguoi, Truong)
SELECT @Lan, 'TV', t.Id, t.Nam, t.Thang, 'SUA', c.Snap, (SELECT t2.* FROM dbo.HR_THOIVU_CHITRA t2 WHERE t2.Id = t.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), N'Gộp dòng trùng (kế thừa lương khoán ↔ lô CK Drive)', @Nguoi, N'KhoanId,GhiChu'
FROM dbo.HR_THOIVU_CHITRA t JOIN @P p ON p.Drive = t.Id JOIN @Cu c ON c.Id = t.Id;
INSERT dbo.HR_THOIVU_CHITRA_LS (LanId, Bang, RefId, Nam, Thang, ThaoTac, SnapCu, LyDo, Nguoi)
SELECT @Lan, 'TV', t.Id, t.Nam, t.Thang, 'XOA', c.Snap, N'Trùng với dòng lô CK Drive (đã gộp, giữ liên kết lương khoán)', @Nguoi FROM dbo.HR_THOIVU_CHITRA t JOIN @P p ON p.KeThua = t.Id JOIN @Cu c ON c.Id = t.Id;
UPDATE t SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE() FROM dbo.HR_THOIVU_CHITRA t JOIN @P p ON p.KeThua = t.Id;
COMMIT;
SELECT SoCap = (SELECT COUNT(*) FROM @P), LanId = @Lan;
