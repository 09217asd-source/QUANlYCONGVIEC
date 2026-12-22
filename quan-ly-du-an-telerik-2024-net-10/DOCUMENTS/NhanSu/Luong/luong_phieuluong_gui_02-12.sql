/* 02/12/2026 — GỬI PHIẾU LƯƠNG ĐẾN TỪNG NGƯỜI (sau khi bảng lương tháng đã duyệt / chốt chi trả)
   • HR_PHIEULUONG_GUI: mỗi dòng = phiếu lương 1 người · 1 tháng (BẢN CHỤP nội dung phiếu lúc gửi — HTML + dữ liệu), gửi đến ĐÚNG tài khoản gắn hồ sơ
     (TAIKHOAN.NhanSuId); người không có tài khoản → không gửi, báo cho người làm lương.
   • Thông báo (DUAN_THONGBAO_NHACVIEC) tới tài khoản đó; hiện cho đến khi chính người nhận bấm «Ẩn» (DaAn). Gửi lại → lần gửi +1, hiện lại.
   • Người nhận chỉ xem được phiếu CỦA MÌNH (lọc theo tài khoản đăng nhập @Nguoi phía máy chủ) — tab «Lương của tôi» ở trang chủ.
   sp_HR_PHIEULUONG: GUI (người làm lương) · DS (trạng thái gửi tháng) · TOI (danh sách của tôi) · XEM / AN / HIEN (của tôi). PROD + DEV. Chạy lại được. */
IF OBJECT_ID('dbo.HR_PHIEULUONG_GUI') IS NULL
CREATE TABLE dbo.HR_PHIEULUONG_GUI (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_PHIEULUONG_GUI PRIMARY KEY DEFAULT NEWID(),
    Nam INT NOT NULL, Thang INT NOT NULL, NhanSuId UNIQUEIDENTIFIER NOT NULL, TaiKhoanId UNIQUEIDENTIFIER NULL, UserName NVARCHAR(100) NULL,
    HoTen NVARCHAR(200) NULL, ThucLanh DECIMAL(18,2) NULL, NoiDungHtml NVARCHAR(MAX) NULL, DuLieu NVARCHAR(MAX) NULL,
    LanGui INT NOT NULL DEFAULT 1, NgayGui DATETIME NOT NULL DEFAULT GETDATE(), NguoiGui NVARCHAR(100) NULL,
    DaXem BIT NOT NULL DEFAULT 0, NgayXem DATETIME NULL, DaAn BIT NOT NULL DEFAULT 0, NgayAn DATETIME NULL, ThongBaoId UNIQUEIDENTIFIER NULL,
    IsDeleted BIT NOT NULL DEFAULT 0);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_PHIEULUONG_GUI_Ky') CREATE INDEX IX_HR_PHIEULUONG_GUI_Ky ON dbo.HR_PHIEULUONG_GUI (Nam, Thang, NhanSuId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_PHIEULUONG_GUI_User') CREATE INDEX IX_HR_PHIEULUONG_GUI_User ON dbo.HR_PHIEULUONG_GUI (UserName, Nam, Thang);
GO
/* [02/12] phiếu lương hiện / gửi được khi tháng ĐÃ DUYỆT (fn_HR_LUONG_DaDuyet) HOẶC ĐÃ CHI TRẢ (fn_HR_LUONG_KhoaChiTra); FE tự gửi ngay khi duyệt / xác nhận chi trả */
CREATE OR ALTER FUNCTION dbo.fn_HR_PHIEULUONG_Hien (@Nam INT, @Thang INT) RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1 OR dbo.fn_HR_LUONG_DaDuyet(@Nam, @Thang) = 1 THEN 1 ELSE 0 END;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_PHIEULUONG
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'TOI')),
            @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER), @U NVARCHAR(100) = LOWER(LTRIM(RTRIM(ISNULL(@Nguoi, N''))));

    /* ---------- GUI {Nam, Thang, Dong:[{NhanSuId, HoTen, ThucLanh, Html, DuLieu}], ChiNhung:[NhanSuId] } — chỉ khi tháng đã duyệt hoặc đã chốt chi trả ---------- */
    IF @HD = 'GUI'
    BEGIN
        IF @Nam IS NULL OR @Thang IS NULL THROW 52101, N'Thiếu kỳ lương.', 1;
        IF dbo.fn_HR_PHIEULUONG_Hien(@Nam, @Thang) = 0
            THROW 52102, N'Tháng chưa DUYỆT hoặc CHI TRẢ lương — phiếu lương chỉ gửi / hiện cho từng người sau khi bảng lương được duyệt hoặc đã chi.', 1;
        DECLARE @D TABLE (NhanSuId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), ThucLanh DECIMAL(18,2), Html NVARCHAR(MAX), DuLieu NVARCHAR(MAX), TkId UNIQUEIDENTIFIER, UserName NVARCHAR(100), CuId UNIQUEIDENTIFIER);
        INSERT @D (NhanSuId, HoTen, ThucLanh, Html, DuLieu)
        SELECT TRY_CAST(JSON_VALUE(j.value, '$.NhanSuId') AS UNIQUEIDENTIFIER), JSON_VALUE(j.value, '$.HoTen'), TRY_CAST(JSON_VALUE(j.value, '$.ThucLanh') AS DECIMAL(18,2)),
               JSON_VALUE(j.value, '$.Html'), JSON_QUERY(j.value, '$.DuLieu')
        FROM OPENJSON(@ThamSo, '$.Dong') j;
        DELETE FROM @D WHERE NhanSuId IS NULL;
        -- đúng tài khoản gắn hồ sơ (một nhân sự có thể có nhiều tài khoản: lấy tài khoản đang hoạt động, mới nhất)
        UPDATE d SET TkId = t.Id, UserName = t.UserName
        FROM @D d CROSS APPLY (SELECT TOP 1 k.Id, k.UserName FROM dbo.TAIKHOAN k WHERE k.NhanSuId = d.NhanSuId AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY ISNULL(k.IsActived, 0) DESC, k.NgayTao DESC) t;
        UPDATE d SET CuId = g.Id FROM @D d JOIN dbo.HR_PHIEULUONG_GUI g ON g.Nam = @Nam AND g.Thang = @Thang AND g.NhanSuId = d.NhanSuId AND g.IsDeleted = 0;
        DECLARE @Url NVARCHAR(500) = N'/Home/Index?tab=luongtoi&nam=' + CAST(@Nam AS NVARCHAR(4)) + N'&thang=' + CAST(@Thang AS NVARCHAR(2));
        BEGIN TRAN;
        -- gửi lại: ẩn thông báo cũ, cập nhật bản chụp, lần gửi +1
        UPDATE n SET DaAn = 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN dbo.HR_PHIEULUONG_GUI g ON g.ThongBaoId = n.Id JOIN @D d ON d.CuId = g.Id WHERE d.TkId IS NOT NULL;
        UPDATE g SET HoTen = d.HoTen, ThucLanh = d.ThucLanh, NoiDungHtml = d.Html, DuLieu = d.DuLieu, TaiKhoanId = d.TkId, UserName = d.UserName,
                     LanGui = g.LanGui + 1, NgayGui = GETDATE(), NguoiGui = @Nguoi, DaXem = 0, NgayXem = NULL, DaAn = 0, NgayAn = NULL, ThongBaoId = NEWID()
        FROM dbo.HR_PHIEULUONG_GUI g JOIN @D d ON d.CuId = g.Id WHERE d.TkId IS NOT NULL;
        INSERT dbo.HR_PHIEULUONG_GUI (Nam, Thang, NhanSuId, TaiKhoanId, UserName, HoTen, ThucLanh, NoiDungHtml, DuLieu, NguoiGui, ThongBaoId)
        SELECT @Nam, @Thang, d.NhanSuId, d.TkId, d.UserName, d.HoTen, d.ThucLanh, d.Html, d.DuLieu, @Nguoi, NEWID() FROM @D d WHERE d.TkId IS NOT NULL AND d.CuId IS NULL;
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT g.ThongBaoId, '00000000-0000-0000-0000-000000000000', g.TaiKhoanId, 'NHAC', N'💰 Phiếu lương tháng ' + CAST(@Thang AS NVARCHAR(2)) + N'/' + CAST(@Nam AS NVARCHAR(4)),
               (SELECT Nd = N'Phiếu lương tháng ' + CAST(@Thang AS NVARCHAR(2)) + N'/' + CAST(@Nam AS NVARCHAR(4)) + N' của ' + ISNULL(g.HoTen, N'bạn') + N' đã được gửi. Bấm để xem (chỉ bạn xem được). Thông báo giữ đến khi bạn bấm «Ẩn».',
                       Kieu = 'DENKHIAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Url, 1, 0, 0, GETDATE(), @Nguoi, GETDATE()
        FROM dbo.HR_PHIEULUONG_GUI g JOIN @D d ON d.NhanSuId = g.NhanSuId WHERE g.Nam = @Nam AND g.Thang = @Thang AND g.IsDeleted = 0 AND d.TkId IS NOT NULL;
        COMMIT;
        SELECT (SELECT Nam = @Nam, Thang = @Thang, SoGui = (SELECT COUNT(*) FROM @D WHERE TkId IS NOT NULL),
                       KhongTaiKhoan = JSON_QUERY(ISNULL((SELECT d.NhanSuId, d.HoTen FROM @D d WHERE d.TkId IS NULL FOR JSON PATH), '[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    /* ---------- XEM / AN / HIEN {Id} — chỉ phiếu của chính tài khoản đăng nhập ---------- */
    IF @HD IN ('XEM', 'AN', 'HIEN')
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_PHIEULUONG_GUI WHERE Id = @Id AND IsDeleted = 0 AND LOWER(UserName) = @U AND dbo.fn_HR_PHIEULUONG_Hien(Nam, Thang) = 1) THROW 52103, N'Không có phiếu lương này cho tài khoản của bạn.', 1;
        IF @HD = 'XEM'
        BEGIN
            UPDATE dbo.HR_PHIEULUONG_GUI SET DaXem = 1, NgayXem = ISNULL(NgayXem, GETDATE()) WHERE Id = @Id;
            UPDATE n SET DaDoc = 1, NgayDoc = ISNULL(n.NgayDoc, GETDATE()) FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN dbo.HR_PHIEULUONG_GUI g ON g.ThongBaoId = n.Id WHERE g.Id = @Id;
            SELECT (SELECT g.Id, g.Nam, g.Thang, g.HoTen, g.ThucLanh, g.NoiDungHtml, g.LanGui, NgayGui = CONVERT(VARCHAR(16), g.NgayGui, 120), g.DaAn
                    FROM dbo.HR_PHIEULUONG_GUI g WHERE g.Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        UPDATE dbo.HR_PHIEULUONG_GUI SET DaAn = CASE WHEN @HD = 'AN' THEN 1 ELSE 0 END, NgayAn = CASE WHEN @HD = 'AN' THEN GETDATE() END, DaXem = CASE WHEN @HD = 'AN' THEN 1 ELSE DaXem END WHERE Id = @Id;
        UPDATE n SET DaAn = CASE WHEN @HD = 'AN' THEN 1 ELSE 0 END, DaDoc = 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN dbo.HR_PHIEULUONG_GUI g ON g.ThongBaoId = n.Id WHERE g.Id = @Id;
        SET @HD = 'TOI';
    END
    /* ---------- [02/12] CT {Nam, Thang}: chi tiết ĐÃ CHI TRẢ của chính tôi trong 1 tháng đã chốt (lương chính thức · lương CTV · từng lần chi thời vụ) ---------- */
    DECLARE @NsToi UNIQUEIDENTIFIER = (SELECT TOP 1 k.NhanSuId FROM dbo.TAIKHOAN k WHERE LOWER(k.UserName) = @U AND ISNULL(k.IsDeleted, 0) = 0 AND k.NhanSuId IS NOT NULL);
    IF @HD = 'CT'
    BEGIN
        IF @NsToi IS NULL OR @Nam IS NULL OR @Thang IS NULL OR dbo.fn_HR_PHIEULUONG_Hien(@Nam, @Thang) = 0 THROW 52105, N'Tháng chưa duyệt / chi trả lương hoặc tài khoản chưa gắn hồ sơ nhân sự.', 1;
        SELECT (SELECT Nam = @Nam, Thang = @Thang, n.HoTen, n.MaNhanSu, ChucVu = cv.TenChucVu, Cty = dv.TenGoi, DiaChi = dv.DiaChi, n.NganHang, n.SoTaiKhoan,
                Lmin = (SELECT TOP 1 c.LuongToiThieuVung FROM dbo.HR_CAUHINH_LUONG c WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.Nam * 12 + c.Thang <= @Nam * 12 + @Thang ORDER BY c.Nam DESC, c.Thang DESC),
                Bac = JSON_QUERY((SELECT TOP 1 q.BacLuongText, q.BacLuong, q.TongBac, q.HeSoLuong FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = @NsToi AND ISNULL(q.IsDeleted, 0) = 0
                                  AND q.TuNgay <= EOMONTH(DATEFROMPARTS(@Nam, @Thang, 1)) AND (q.DenNgay IS NULL OR q.DenNgay >= DATEFROMPARTS(@Nam, @Thang, 1)) ORDER BY q.TuNgay DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                Luong = JSON_QUERY((SELECT TOP 1 b.SoNgayCongChuan, b.SoNgayCongThucTe, b.LuongTinhLuong, b.LuongTheoNgayCong, b.PhuCapAnTrua, b.PhuCapChuyenCan, b.PhuCapDienThoai, b.PhuCapXangXe,
                                           b.PhuCapCongTacPhiThuongXuyen, b.PhuCapDocHai, b.PhuCapKhac, b.OvertimeAmount, b.KpiAmount, b.ThuongKhac, b.TongThuNhap, b.BhxhNlD, b.BhytNlD, b.BhtnNlD,
                                           b.CongDoanNlD, b.TongBaoHiemNlD, b.ThueTncn, b.TamUng, b.KhauTruKhac, b.ThucLinh
                                    FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = @NsToi AND b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0
                                      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k2 WHERE k2.NhanSuId = b.NhanSuId AND k2.Nam = b.Nam AND k2.Thang = b.Thang AND ISNULL(k2.IsDeleted, 0) = 0) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                Khoan = JSON_QUERY((SELECT TOP 1 k.MucTienCongKhoan, k.SoNgayCong, k.ThanhTien, k.NgayNghiTangThem, k.TongThucLanh, k.GhiChu
                                    FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = @NsToi AND k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                ThoiVu = JSON_QUERY(ISNULL((SELECT t.NoiDung, t.SoLuong, t.DonGia, t.ThanhTien, t.ThueTncn, ThucNhan = ISNULL(t.ThucNhan, t.ThanhTien), NgayChi = CONVERT(VARCHAR(10), t.NgayChi, 23),
                                                   DuAn = d.TenDuAn
                                            FROM dbo.HR_THOIVU_CHITRA t LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnId
                                            WHERE t.NhanSuId = @NsToi AND t.Nam = @Nam AND t.Thang = @Thang AND t.IsDeleted = 0
                                              AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k3 WHERE k3.Id = t.KhoanId AND ISNULL(k3.IsDeleted, 0) = 0) ORDER BY t.NgayChi, t.ThuTu FOR JSON PATH), '[]'))
                FROM dbo.THONGTINNHANSU n LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId LEFT JOIN dbo.DM_DONVI dv ON dv.Id = n.DonViId WHERE n.Id = @NsToi
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    /* ---------- TOI {Nam?}: phiếu của tôi (không kèm nội dung) + số đang hiện thông báo
                 [02/12] + ChiTra: MỌI tháng đã chốt có khoản chi cho tôi (kể cả tháng chưa phát phiếu) — chỉ của chính tài khoản đăng nhập ---------- */
    IF @HD = 'TOI'
    BEGIN
        SELECT (SELECT TaiKhoan = @U, CoHoSo = CAST(CASE WHEN @NsToi IS NULL THEN 0 ELSE 1 END AS BIT),
                ChiTra = JSON_QUERY(ISNULL((SELECT x.Nam, x.Thang, Luong = SUM(x.Luong), Ctv = SUM(x.Ctv), ThoiVu = SUM(x.ThoiVu), SoLanThoiVu = SUM(x.SoTv), TongNhan = SUM(x.Luong + x.Ctv + x.ThoiVu),
                                                   PhieuId = (SELECT TOP 1 g.Id FROM dbo.HR_PHIEULUONG_GUI g WHERE g.IsDeleted = 0 AND LOWER(g.UserName) = @U AND g.Nam = x.Nam AND g.Thang = x.Thang)
                                            FROM (SELECT b.Nam, b.Thang, Luong = ISNULL(b.ThucLinh, 0), Ctv = 0, ThoiVu = 0, SoTv = 0 FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = @NsToi AND ISNULL(b.IsDeleted, 0) = 0
                                                        AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k2 WHERE k2.NhanSuId = b.NhanSuId AND k2.Nam = b.Nam AND k2.Thang = b.Thang AND ISNULL(k2.IsDeleted, 0) = 0)   -- CTV: dòng bảng lương chỉ là trung gian giờ công, tiền thật = lương khoán
                                                  UNION ALL SELECT k.Nam, k.Thang, 0, ISNULL(k.TongThucLanh, 0), 0, 0 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = @NsToi AND ISNULL(k.IsDeleted, 0) = 0
                                                  UNION ALL SELECT t.Nam, t.Thang, 0, 0, ISNULL(t.ThucNhan, t.ThanhTien), 1 FROM dbo.HR_THOIVU_CHITRA t WHERE t.NhanSuId = @NsToi AND t.IsDeleted = 0
                                                        AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k3 WHERE k3.Id = t.KhoanId AND ISNULL(k3.IsDeleted, 0) = 0)) x   -- [02/12] dòng kế thừa từ lương khoán = cùng khoản tiền → không cộng đôi
                                            WHERE @NsToi IS NOT NULL AND (@Nam IS NULL OR x.Nam = @Nam) AND dbo.fn_HR_PHIEULUONG_Hien(x.Nam, x.Thang) = 1
                                            GROUP BY x.Nam, x.Thang ORDER BY x.Nam DESC, x.Thang DESC FOR JSON PATH), '[]')),
                Dong = JSON_QUERY(ISNULL((SELECT g.Id, g.Nam, g.Thang, g.HoTen, g.ThucLanh, g.LanGui, NgayGui = CONVERT(VARCHAR(16), g.NgayGui, 120), g.DaXem, g.DaAn
                                          FROM dbo.HR_PHIEULUONG_GUI g WHERE g.IsDeleted = 0 AND LOWER(g.UserName) = @U AND (@Nam IS NULL OR g.Nam = @Nam)
                                            AND dbo.fn_HR_PHIEULUONG_Hien(g.Nam, g.Thang) = 1   -- chỉ tháng đã chốt (mở khoá lại → tạm ẩn)
                                          ORDER BY g.Nam DESC, g.Thang DESC FOR JSON PATH), '[]')),
                SoDangHien = (SELECT COUNT(*) FROM dbo.HR_PHIEULUONG_GUI g WHERE g.IsDeleted = 0 AND LOWER(g.UserName) = @U AND g.DaAn = 0 AND dbo.fn_HR_PHIEULUONG_Hien(g.Nam, g.Thang) = 1)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    /* ---------- DS {Nam, Thang}: trạng thái gửi của tháng (người làm lương) ---------- */
    IF @HD = 'DS'
    BEGIN
        SELECT (SELECT Nam = @Nam, Thang = @Thang, DaChot = CAST(dbo.fn_HR_PHIEULUONG_Hien(@Nam, @Thang) AS BIT), DaChi = CAST(dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) AS BIT), DaDuyet = CAST(dbo.fn_HR_LUONG_DaDuyet(@Nam, @Thang) AS BIT),
                Dong = JSON_QUERY(ISNULL((SELECT g.NhanSuId, g.HoTen, g.UserName, g.ThucLanh, g.LanGui, NgayGui = CONVERT(VARCHAR(16), g.NgayGui, 120), g.NguoiGui, g.DaXem,
                                                 NgayXem = CONVERT(VARCHAR(16), g.NgayXem, 120), g.DaAn
                                          FROM dbo.HR_PHIEULUONG_GUI g WHERE g.IsDeleted = 0 AND g.Nam = @Nam AND g.Thang = @Thang ORDER BY g.HoTen FOR JSON PATH), '[]')),
                TaiKhoan = JSON_QUERY(ISNULL((SELECT k.NhanSuId, k.UserName FROM dbo.TAIKHOAN k WHERE ISNULL(k.IsDeleted, 0) = 0 AND k.NhanSuId IS NOT NULL FOR JSON PATH), '[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    THROW 52104, N'Thao tác không hợp lệ.', 1;
END
GO
/* [02/12] CỔNG TỰ XEM (mọi tài khoản đăng nhập, cầu nối pl-toi): chỉ TOI / CT / XEM / AN / HIEN — luôn lọc theo @Nguoi phía máy chủ */
CREATE OR ALTER PROCEDURE dbo.sp_HR_PHIEULUONG_Toi
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(@Nguoi, N'') = N'' THROW 52106, N'Chưa đăng nhập.', 1;
    IF UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'TOI')) NOT IN ('TOI', 'CT', 'XEM', 'AN', 'HIEN') THROW 52107, N'Thao tác không hợp lệ.', 1;
    EXEC dbo.sp_HR_PHIEULUONG @ThamSo = @ThamSo, @Nguoi = @Nguoi;
END
GO
