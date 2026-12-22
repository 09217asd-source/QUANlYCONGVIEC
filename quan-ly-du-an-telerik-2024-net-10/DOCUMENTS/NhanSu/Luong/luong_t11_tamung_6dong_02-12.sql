/* 02/12/2026 — T11/2026 (chưa chi, chưa duyệt): tạm ứng dự án theo quy tắc mới (số đã chi 3 tháng T8–T10, bằng nhau → mặc định, khác → trống)
   cho 6 dòng còn mang tạm ứng theo dự án do job ghi: Kim (500.000 — T8–T10 đều 500.000) và 5 dòng nhóm CTV/khoán (→ 0; tạm ứng ở các dòng này
   không cộng vào thực lĩnh). Bản gốc từng dòng → HR_SOLUONG_GHIBL_LS (phục hồi ở «Kiểm tra liên kết» › lịch sử khắc phục). Người dùng duyệt «Theo quy tắc mới». */
IF OBJECT_ID('dbo._bk_bl_t11_tamung6_20261202') IS NULL SELECT * INTO dbo._bk_bl_t11_tamung6_20261202 FROM dbo.HR_BANGLUONG_THANG WHERE Nam = 2026 AND Thang = 11;
GO
SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @D TABLE (Id UNIQUEIDENTIFIER, Moi DECIMAL(18,2));
INSERT @D VALUES ('8AC117A0-1549-45F4-952D-550BADC5E501', 500000), ('B1078216-6C12-4018-BF19-3F9C077ACB34', 0), ('05CE2E25-33F9-4B67-8618-DD381119D08F', 0),
                 ('0C00092E-BA8D-4211-9FAC-FAC6BEE56EB5', 0), ('07CF7137-9F05-418E-9EC0-EF659B880F5E', 0), ('2919E5A0-29AB-499B-B14E-FC41A7701267', 0);
DECLARE @G TABLE (Id UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, Goc NVARCHAR(MAX));
INSERT @G SELECT b.Id, b.NhanSuId, (SELECT b2.* FROM dbo.HR_BANGLUONG_THANG b2 WHERE b2.Id = b.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
FROM dbo.HR_BANGLUONG_THANG b JOIN @D d ON d.Id = b.Id WHERE b.Nam = 2026 AND b.Thang = 11 AND ISNULL(b.TrangThaiDuyet, 0) < 2;
-- Kim: tạm ứng nằm trong tổng thu nhập / thực lĩnh → điều chỉnh theo chênh lệch; dòng khoán: chỉ bỏ số treo
UPDATE b SET TongThuNhap = CASE WHEN ISNULL(b.LuongTheoNgayCong, 0) = 0 AND b.TongThuNhap = b.PhuCapKhac THEN d.Moi ELSE b.TongThuNhap END,
             ThucLinh = CASE WHEN ISNULL(b.LuongTheoNgayCong, 0) = 0 AND b.TongThuNhap = b.PhuCapKhac THEN b.ThucLinh - b.PhuCapKhac + d.Moi ELSE b.ThucLinh END,
             PhuCapKhac = d.Moi, NgaySua = GETDATE(), NguoiSua = N'ceo'
FROM dbo.HR_BANGLUONG_THANG b JOIN @D d ON d.Id = b.Id JOIN @G g ON g.Id = b.Id;
INSERT dbo.HR_SOLUONG_GHIBL_LS (BangLuongId, NhanSuId, Nam, Thang, GocJson, MoiJson, LyDo, NguoiSua)
SELECT g.Id, g.NhanSuId, 2026, 11, g.Goc, (SELECT b.* FROM dbo.HR_BANGLUONG_THANG b WHERE b.Id = g.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
       N'Tạm ứng dự án T11 theo quy tắc mới (3 tháng đã chi T8–T10; khác → trống) — thay số tạm ứng theo dự án do job ghi', N'ceo'
FROM @G g;
SELECT SoDong = @@ROWCOUNT;
COMMIT;
GO
