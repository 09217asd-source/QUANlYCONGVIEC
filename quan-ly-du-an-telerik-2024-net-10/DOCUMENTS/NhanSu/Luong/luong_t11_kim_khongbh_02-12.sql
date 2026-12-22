/* 02/12/2026 — Kim T11/2026 (0 công, chưa chi, chưa duyệt): người dùng chọn «Không trừ BH» → BH NLĐ = 0 (bỏ dấu «giữ BH» đỏ tự động),
   thực lĩnh = tạm ứng dự án 500.000; thu nhập chịu thuế = tổng thu nhập. Bản gốc → HR_SOLUONG_GHIBL_LS (phục hồi được). */
SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @Id UNIQUEIDENTIFIER = '8AC117A0-1549-45F4-952D-550BADC5E501';
DECLARE @Goc NVARCHAR(MAX) = (SELECT b.* FROM dbo.HR_BANGLUONG_THANG b WHERE b.Id = @Id AND b.Nam = 2026 AND b.Thang = 11 AND ISNULL(b.TrangThaiDuyet, 0) < 2 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
IF @Goc IS NULL THROW 51990, N'Dòng không tồn tại / đã duyệt.', 1;
UPDATE dbo.HR_BANGLUONG_THANG SET BhxhNlD = 0, BhytNlD = 0, BhtnNlD = 0, TongBaoHiemNlD = 0, ThuNhapChiuThue = TongThuNhap,
       ThucLinh = TongThuNhap - ISNULL(TamUng, 0) - ISNULL(ThueTncn, 0), NgaySua = GETDATE(), NguoiSua = N'ceo'
WHERE Id = @Id;
INSERT dbo.HR_SOLUONG_GHIBL_LS (BangLuongId, NhanSuId, Nam, Thang, GocJson, MoiJson, LyDo, NguoiSua)
SELECT b.Id, b.NhanSuId, 2026, 11, @Goc, (SELECT b2.* FROM dbo.HR_BANGLUONG_THANG b2 WHERE b2.Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
       N'T11 không có công → không trừ BH NLĐ (người dùng chọn «Không trừ BH»); thực lĩnh = tạm ứng dự án', N'ceo'
FROM dbo.HR_BANGLUONG_THANG b WHERE b.Id = @Id;
COMMIT;
GO
SELECT TongBaoHiemNlD, ThucLinh, TongThuNhap, ThuNhapChiuThue FROM dbo.HR_BANGLUONG_THANG WHERE Id = '8AC117A0-1549-45F4-952D-550BADC5E501';
GO
