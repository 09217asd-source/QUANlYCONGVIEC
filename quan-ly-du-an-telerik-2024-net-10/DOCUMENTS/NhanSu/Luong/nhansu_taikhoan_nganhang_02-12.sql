/* 02/12/2026 — TÀI KHOẢN NGÂN HÀNG nhận lương: sửa ngay trên sheet «Phiếu lương» → ghi thẳng THONGTINNHANSU
   (SoTaiKhoan, NganHang, ChiNhanh, ChuTaiKhoan), lưu vết từng trường vào nhật ký hồ sơ dùng chung HR_NHANSU_DONGBO_LOG
   (cũ → mới, người, giờ, nguồn), phục hồi một lần sửa hoặc phục hồi BẢN GỐC (giá trị trước lần sửa đầu tiên).
   sp_HR_NHANSU_TaiKhoanNH {HanhDong: DS | LS | GHI | PHUCHOI}
     DS                       → mọi nhân sự: tài khoản hiện tại + số lần sửa + KhacGoc; danh mục ngân hàng (gợi ý).
     LS {NhanSuId}            → lịch sử sửa tài khoản của người.
     GHI {NhanSuId, SoTaiKhoan, NganHang, ChiNhanh, ChuTaiKhoan, LyDo}
     PHUCHOI {LogId} | {NhanSuId, VeGoc: 1}
   Số tiền lương các tháng không đổi (chỉ thông tin chuyển khoản) nên không chặn theo kỳ đã chi trả. Cầu nối ns-taikhoan. PROD + DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NHANSU_TaiKhoanNH
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Ns UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER),
            @LogId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.LogId') AS UNIQUEIDENTIFIER),
            @VeGoc BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.VeGoc') AS BIT), 0),
            @LyDo NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N''),
            @NguonGhi NVARCHAR(400);
    DECLARE @F TABLE (Truong VARCHAR(30) PRIMARY KEY);
    INSERT @F VALUES ('SoTaiKhoan'), ('NganHang'), ('ChiNhanh'), ('ChuTaiKhoan');

    IF @HD IN ('LS', 'GHI') AND (@Ns IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @Ns AND ISNULL(IsDeleted, 0) = 0))
        THROW 51401, N'Không tìm thấy nhân sự.', 1;

    IF @HD = 'GHI'
    BEGIN
        DECLARE @Stk NVARCHAR(100) = NULLIF(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.SoTaiKhoan'))), N' ', N''), N'.', N''), N'-', N''), N''),
                @Nh NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.NganHang'))), N''),
                @Cn NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.ChiNhanh'))), N''),
                @Chu NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.ChuTaiKhoan'))), N'');
        IF @Stk IS NOT NULL AND (@Stk LIKE N'%[^0-9A-Za-z]%' OR LEN(@Stk) NOT BETWEEN 5 AND 30) THROW 51402, N'Số tài khoản chỉ gồm chữ số / chữ cái, dài 5–30 ký tự.', 1;
        IF @Stk IS NOT NULL AND @Nh IS NULL THROW 51403, N'Chọn / nhập ngân hàng cho số tài khoản.', 1;
        SET @NguonGhi = LEFT(N'Phiếu lương: sửa tài khoản ngân hàng' + ISNULL(N' — ' + @LyDo, N''), 400);
        DECLARE @Moi TABLE (Truong VARCHAR(30), Cu NVARCHAR(MAX), Moi NVARCHAR(MAX));
        INSERT @Moi (Truong, Cu, Moi)
        SELECT v.Truong, v.Cu, v.Moi FROM dbo.THONGTINNHANSU n
        CROSS APPLY (VALUES ('SoTaiKhoan', n.SoTaiKhoan, @Stk), ('NganHang', n.NganHang, @Nh), ('ChiNhanh', n.ChiNhanh, @Cn), ('ChuTaiKhoan', n.ChuTaiKhoan, @Chu)) v (Truong, Cu, Moi)
        WHERE n.Id = @Ns AND ISNULL(v.Cu, N'') <> ISNULL(v.Moi, N'');
        IF NOT EXISTS (SELECT 1 FROM @Moi) THROW 51404, N'Không có thay đổi.', 1;
        BEGIN TRAN;
        INSERT dbo.HR_NHANSU_DONGBO_LOG (Id, NhanSuId, Truong, GiaTriCu, GiaTriMoi, Nguon, NgayTao, NguoiTao, DaPhucHoi)
        SELECT NEWID(), @Ns, m.Truong, m.Cu, m.Moi, @NguonGhi, GETDATE(), LEFT(@Nguoi, 100), 0 FROM @Moi m;
        UPDATE dbo.THONGTINNHANSU SET SoTaiKhoan = @Stk, NganHang = @Nh, ChiNhanh = @Cn, ChuTaiKhoan = @Chu WHERE Id = @Ns;
        COMMIT;
        SET @HD = 'LS';
    END
    ELSE IF @HD = 'PHUCHOI'
    BEGIN
        DECLARE @Ve TABLE (Truong VARCHAR(30), GiaTri NVARCHAR(MAX));
        IF @LogId IS NOT NULL
        BEGIN
            SELECT @Ns = l.NhanSuId FROM dbo.HR_NHANSU_DONGBO_LOG l JOIN @F f ON f.Truong = l.Truong WHERE l.Id = @LogId AND l.DaPhucHoi = 0;
            IF @Ns IS NULL THROW 51405, N'Không có lần sửa này (hoặc đã phục hồi).', 1;
            INSERT @Ve SELECT l.Truong, l.GiaTriCu FROM dbo.HR_NHANSU_DONGBO_LOG l WHERE l.Id = @LogId;
            SET @NguonGhi = N'Phục hồi lần sửa tài khoản';
        END
        ELSE
        BEGIN
            IF @Ns IS NULL OR @VeGoc = 0 THROW 51406, N'Chọn lần sửa hoặc phục hồi bản gốc.', 1;
            -- bản gốc = giá trị cũ của lần sửa ĐẦU TIÊN từng trường
            INSERT @Ve SELECT f.Truong, g.GiaTriCu FROM @F f
            CROSS APPLY (SELECT TOP 1 l.GiaTriCu FROM dbo.HR_NHANSU_DONGBO_LOG l WHERE l.NhanSuId = @Ns AND l.Truong = f.Truong ORDER BY l.NgayTao, l.Id) g;
            IF NOT EXISTS (SELECT 1 FROM @Ve) THROW 51407, N'Tài khoản chưa từng sửa — đang là bản gốc.', 1;
            SET @NguonGhi = N'Phục hồi bản gốc tài khoản';
        END
        DELETE v FROM @Ve v JOIN dbo.THONGTINNHANSU n ON n.Id = @Ns
        WHERE ISNULL(v.GiaTri, N'') = ISNULL(CASE v.Truong WHEN 'SoTaiKhoan' THEN n.SoTaiKhoan WHEN 'NganHang' THEN n.NganHang WHEN 'ChiNhanh' THEN n.ChiNhanh ELSE n.ChuTaiKhoan END, N'');
        BEGIN TRAN;
        INSERT dbo.HR_NHANSU_DONGBO_LOG (Id, NhanSuId, Truong, GiaTriCu, GiaTriMoi, Nguon, NgayTao, NguoiTao, DaPhucHoi)
        SELECT NEWID(), @Ns, v.Truong, CASE v.Truong WHEN 'SoTaiKhoan' THEN n.SoTaiKhoan WHEN 'NganHang' THEN n.NganHang WHEN 'ChiNhanh' THEN n.ChiNhanh ELSE n.ChuTaiKhoan END,
               v.GiaTri, @NguonGhi, GETDATE(), LEFT(@Nguoi, 100), 0
        FROM @Ve v JOIN dbo.THONGTINNHANSU n ON n.Id = @Ns;
        UPDATE n SET SoTaiKhoan = CASE WHEN EXISTS (SELECT 1 FROM @Ve WHERE Truong = 'SoTaiKhoan') THEN (SELECT GiaTri FROM @Ve WHERE Truong = 'SoTaiKhoan') ELSE n.SoTaiKhoan END,
                     NganHang = CASE WHEN EXISTS (SELECT 1 FROM @Ve WHERE Truong = 'NganHang') THEN (SELECT GiaTri FROM @Ve WHERE Truong = 'NganHang') ELSE n.NganHang END,
                     ChiNhanh = CASE WHEN EXISTS (SELECT 1 FROM @Ve WHERE Truong = 'ChiNhanh') THEN (SELECT GiaTri FROM @Ve WHERE Truong = 'ChiNhanh') ELSE n.ChiNhanh END,
                     ChuTaiKhoan = CASE WHEN EXISTS (SELECT 1 FROM @Ve WHERE Truong = 'ChuTaiKhoan') THEN (SELECT GiaTri FROM @Ve WHERE Truong = 'ChuTaiKhoan') ELSE n.ChuTaiKhoan END
        FROM dbo.THONGTINNHANSU n WHERE n.Id = @Ns;
        IF @LogId IS NOT NULL UPDATE dbo.HR_NHANSU_DONGBO_LOG SET DaPhucHoi = 1 WHERE Id = @LogId;
        ELSE UPDATE l SET DaPhucHoi = 1 FROM dbo.HR_NHANSU_DONGBO_LOG l JOIN @F f ON f.Truong = l.Truong WHERE l.NhanSuId = @Ns AND l.Nguon NOT LIKE N'Phục hồi bản gốc%';
        COMMIT;
        SET @HD = 'LS';
    END

    IF @HD = 'LS'
        SELECT (SELECT NhanSuId = n.Id, n.HoTen, n.MaNhanSu, n.SoTaiKhoan, n.NganHang, n.ChiNhanh, n.ChuTaiKhoan,
                LichSu = JSON_QUERY(ISNULL((SELECT l.Id, l.Truong, l.GiaTriCu, l.GiaTriMoi, l.Nguon, Nguoi = l.NguoiTao, Ngay = CONVERT(VARCHAR(16), l.NgayTao, 120), l.DaPhucHoi
                                            FROM dbo.HR_NHANSU_DONGBO_LOG l JOIN @F f ON f.Truong = l.Truong WHERE l.NhanSuId = n.Id ORDER BY l.NgayTao DESC, l.Truong FOR JSON PATH), '[]'))
            FROM dbo.THONGTINNHANSU n WHERE n.Id = @Ns FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
    ELSE
        SELECT (SELECT
            NhanSu = JSON_QUERY(ISNULL((SELECT NhanSuId = n.Id, n.HoTen, n.MaNhanSu, n.SoTaiKhoan, n.NganHang, n.ChiNhanh, n.ChuTaiKhoan,
                                               SoLanSua = (SELECT COUNT(*) FROM dbo.HR_NHANSU_DONGBO_LOG l JOIN @F f ON f.Truong = l.Truong WHERE l.NhanSuId = n.Id)
                                        FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 0 FOR JSON PATH), '[]')),
            NganHang = JSON_QUERY(ISNULL((SELECT b.TenGoi, b.TenVietTat FROM dbo.DM_NGANHANG b WHERE ISNULL(b.IsDeleted, 0) = 0 ORDER BY b.TenVietTat FOR JSON PATH), '[]'))
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
-- cầu nối ĐỌC (ns-taikhoan-ds): chỉ DS / LS
CREATE OR ALTER PROCEDURE dbo.sp_HR_NHANSU_TaiKhoanNH_Doc
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')) NOT IN ('DS', 'LS') THROW 51420, N'Thao tác ghi phải qua quyền sửa.', 1;
    EXEC dbo.sp_HR_NHANSU_TaiKhoanNH @ThamSo, @Nguoi;
END
GO
