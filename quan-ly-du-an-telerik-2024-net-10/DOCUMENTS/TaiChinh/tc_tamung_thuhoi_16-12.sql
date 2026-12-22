-- 16/12/2026 — «TẠM ỨNG VÀ THU HỒI» tệp 1/3: bảng + hàm + thủ tục (chủ dự án: «làm lại chức năng mới, vẫn giữ chức năng cũ: đề nghị tạm ứng, thu hồi tạm ứng
-- giống các công ty lớn» → «Làm theo mẫu»). Phiếu tạm ứng + luồng duyệt 4 bước giữ nguyên; thêm phần theo dõi tiền đã chi ra.
--   TC_TAMUNG_THUHOI     mỗi lần thu hồi một dòng: HD = quyết toán bằng hoá đơn, NOP = nộp lại tiền; kế toán xác nhận từng lần; trừ dần tới hết.
--   TC_TAMUNG_GIAHAN     xin lùi hạn quyết toán, có người duyệt.   TC_TAMUNG_THUHOI_LS  nhật ký mọi thao tác.
--   fn_TC_TamUng_SoDu()  MỘT NGUỒN số dư: còn phải thu, hạn, đang chờ xác nhận (dùng ở màn mới, cảnh báo người duyệt, nhắc, khoản treo dự án).
--   sp_TC_TamUng_ThuHoi  lệnh của màn /QuanLyTamUng/ThuHoi.   sp_TC_TamUng_GuiNhac  nhắc trước hạn / đến hạn / quá hạn / báo cấp trên (NhacVanHanh 30').
-- Phiếu hoàn ứng cũ (DM_QUANLYTHANHTOANTAMUNG): đã duyệt = đã quyết toán, chỉ còn phải thu phần thừa khi kế toán chưa «Đã quyết toán»; đang chạy thì không ghi lần mới;
--   bị từ chối thì coi như không có.
-- Thứ tự: tệp này → tc_tamung_thuhoi_lienthong_16-12.sql → tc_tamung_thuhoi_quyen_16-12.sql.
-- Đã chạy: DEV 16/12/2026. PROD ✓ 16/12/2026 (chủ dự án «Chạy PROD, đóng gói»), KHÔNG chạy lại.
-- Phục hồi: khối cuối tệp.
SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.TC_TAMUNG_THUHOI') IS NULL
CREATE TABLE dbo.TC_TAMUNG_THUHOI (
    Id         UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TC_TAMUNG_THUHOI PRIMARY KEY DEFAULT NEWID(),
    TamUngId   UNIQUEIDENTIFIER NOT NULL,
    Kieu       VARCHAR(4)  NOT NULL CONSTRAINT CK_TC_TAMUNG_THUHOI_Kieu CHECK (Kieu IN ('HD', 'NOP')),
    HinhThuc   VARCHAR(4)  NULL,               -- NOP: CK chuyển khoản · TM tiền mặt · TL đã trừ lương (chỉ kế toán ghi)
    SoTien     DECIMAL(18, 0) NOT NULL CONSTRAINT CK_TC_TAMUNG_THUHOI_SoTien CHECK (SoTien > 0),
    Ngay       DATE NOT NULL,                  -- ngày hoá đơn / ngày nộp
    SoChungTu  NVARCHAR(100) NULL,
    NoiDung    NVARCHAR(500) NULL,
    TrangThai  TINYINT NOT NULL DEFAULT 0,     -- 0 chờ xác nhận · 1 đã xác nhận · 2 từ chối · 3 đã rút · 4 bỏ xác nhận
    NguoiGui   NVARCHAR(256) NOT NULL, NgayGui DATETIME NOT NULL DEFAULT GETDATE(),
    NguoiXuLy  NVARCHAR(256) NULL, NgayXuLy DATETIME NULL, LyDo NVARCHAR(500) NULL);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TC_TAMUNG_THUHOI_TamUng')
    CREATE INDEX IX_TC_TAMUNG_THUHOI_TamUng ON dbo.TC_TAMUNG_THUHOI (TamUngId, TrangThai) INCLUDE (Kieu, SoTien);
IF OBJECT_ID('dbo.TC_TAMUNG_GIAHAN') IS NULL
CREATE TABLE dbo.TC_TAMUNG_GIAHAN (
    Id        UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TC_TAMUNG_GIAHAN PRIMARY KEY DEFAULT NEWID(),
    TamUngId  UNIQUEIDENTIFIER NOT NULL,
    HanCu     DATE NOT NULL, HanMoi DATE NOT NULL, LyDo NVARCHAR(500) NOT NULL,
    TrangThai TINYINT NOT NULL DEFAULT 0,      -- 0 chờ duyệt · 1 đồng ý · 2 không đồng ý · 3 đã rút
    NguoiGui  NVARCHAR(256) NOT NULL, NgayGui DATETIME NOT NULL DEFAULT GETDATE(),
    NguoiXuLy NVARCHAR(256) NULL, NgayXuLy DATETIME NULL, LyDoXuLy NVARCHAR(500) NULL);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TC_TAMUNG_GIAHAN_TamUng')
    CREATE INDEX IX_TC_TAMUNG_GIAHAN_TamUng ON dbo.TC_TAMUNG_GIAHAN (TamUngId, TrangThai, NgayXuLy) INCLUDE (HanMoi);
IF OBJECT_ID('dbo.TC_TAMUNG_THUHOI_LS') IS NULL
CREATE TABLE dbo.TC_TAMUNG_THUHOI_LS (
    Id BIGINT IDENTITY CONSTRAINT PK_TC_TAMUNG_THUHOI_LS PRIMARY KEY, TamUngId UNIQUEIDENTIFIER NULL, RefId UNIQUEIDENTIFIER NULL,
    Viec NVARCHAR(100) NOT NULL, SoTien DECIMAL(18, 0) NULL, GhiChu NVARCHAR(1000) NULL, Nguoi NVARCHAR(256) NOT NULL, Ngay DATETIME NOT NULL DEFAULT GETDATE());
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TC_TAMUNG_THUHOI_LS_TamUng') CREATE INDEX IX_TC_TAMUNG_THUHOI_LS_TamUng ON dbo.TC_TAMUNG_THUHOI_LS (TamUngId, Ngay);
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TC_TAMUNG_THUHOI')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, NguoiSua) VALUES ('TC_TAMUNG_THUHOI', N'{"Bat":1,"SoNgay":30,"NhacTruoc":3,"NhacLai":7,"LeoThang":15}', 'claude:tamung-thuhoi');
GO
CREATE OR ALTER FUNCTION dbo.fn_TC_TamUngQD (@iTen VARCHAR(20), @iMacDinh INT)
RETURNS INT
AS
BEGIN
    -- quy định tạm ứng (khoá TC_TAMUNG_THUHOI): Bat · SoNgay · NhacTruoc · NhacLai · LeoThang; thiếu / sai → @iMacDinh
    DECLARE @g NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'TC_TAMUNG_THUHOI');
    IF @g IS NULL OR ISJSON(@g) = 0 RETURN @iMacDinh;
    RETURN ISNULL(TRY_CAST(JSON_VALUE(@g, '$.' + @iTen) AS INT), @iMacDinh);
END
GO
CREATE OR ALTER FUNCTION dbo.fn_TC_TamUng_SoDu ()
RETURNS TABLE
AS RETURN
(
    -- 16/12/2026: số dư từng khoản tạm ứng ĐÃ CHI (không gồm tạm ứng lương). Đọc qua DM_QUANLYTAMUNG nên tự theo đơn vị đang chọn.
    SELECT t.Id TamUngId, Nguoi = CAST(t.NguoiYeuCau AS NVARCHAR(256)), SoTien = CAST(ISNULL(t.SoTienTamUng, 0) AS DECIMAL(18, 0)), t.TruongPhongId, t.DuAnId,
           NgayChi = CAST(ISNULL(c.Ngay, t.NgayTao) AS DATE), Han = h.Han,
           th.DaHD, th.DaNop, th.Cho, th.SoCho,
           TTId = tt.Id, TTDuyet = CAST(ISNULL(tt.IsDuyet, 0) AS BIT), TTXong = CAST(CASE WHEN tt.IsDuyet = 1 AND tt.TrangThaiThuHoiId = 1 THEN 1 ELSE 0 END AS BIT),
           TTThua = CAST(ISNULL(tt.SoTienThanhToanTamUngThua, 0) AS DECIMAL(18, 0)), x.ConLai, GiaHanCho = CAST(CASE WHEN gc.Id IS NULL THEN 0 ELSE 1 END AS BIT)
    FROM dbo.DM_QUANLYTAMUNG t
    OUTER APPLY (SELECT MAX(l.NgayTao) Ngay FROM dbo.DM_QUANLYTAMUNG_LICHSU l WHERE l.QuanLyTamUngId = t.Id AND l.Action = N'Đã chi') c
    OUTER APPLY (SELECT DaHD = ISNULL(SUM(CASE WHEN r.TrangThai = 1 AND r.Kieu = 'HD' THEN r.SoTien END), 0), DaNop = ISNULL(SUM(CASE WHEN r.TrangThai = 1 AND r.Kieu = 'NOP' THEN r.SoTien END), 0),
                        Cho = ISNULL(SUM(CASE WHEN r.TrangThai = 0 THEN r.SoTien END), 0), SoCho = ISNULL(SUM(CASE WHEN r.TrangThai = 0 THEN 1 END), 0)
                 FROM dbo.TC_TAMUNG_THUHOI r WHERE r.TamUngId = t.Id) th
    OUTER APPLY (SELECT TOP 1 p.Id, p.IsDuyet, p.TrangThaiThuHoiId, p.SoTienThanhToanTamUngThua FROM dbo.DM_QUANLYTHANHTOANTAMUNG p
                 WHERE p.TamUngId = t.Id AND ISNULL(p.isDeleted, 0) = 0
                   AND NOT EXISTS (SELECT 1 FROM dbo.TC_DUYET_PHIEU_TUCHOI k WHERE k.Loai = 'TT' AND k.RefId = p.Id)
                 ORDER BY ISNULL(p.IsDuyet, 0) DESC, p.NgayTao DESC) tt
    OUTER APPLY (SELECT TOP 1 g.HanMoi FROM dbo.TC_TAMUNG_GIAHAN g WHERE g.TamUngId = t.Id AND g.TrangThai = 1 ORDER BY g.NgayXuLy DESC) gh
    OUTER APPLY (SELECT TOP 1 g.Id FROM dbo.TC_TAMUNG_GIAHAN g WHERE g.TamUngId = t.Id AND g.TrangThai = 0) gc
    CROSS APPLY (SELECT Han = ISNULL(gh.HanMoi, DATEADD(DAY, dbo.fn_TC_TamUngQD('SoNgay', 30), CAST(ISNULL(c.Ngay, t.NgayTao) AS DATE)))) h
    CROSS APPLY (SELECT Goc = CASE WHEN tt.IsDuyet = 1 AND tt.TrangThaiThuHoiId = 1 THEN 0 WHEN tt.IsDuyet = 1 THEN ISNULL(tt.SoTienThanhToanTamUngThua, 0) ELSE ISNULL(t.SoTienTamUng, 0) END) g0
    CROSS APPLY (SELECT ConLai = CAST(CASE WHEN g0.Goc > th.DaHD + th.DaNop THEN g0.Goc - th.DaHD - th.DaNop ELSE 0 END AS DECIMAL(18, 0))) x
    WHERE ISNULL(t.isDeleted, 0) = 0 AND t.IsDuyet = 1 AND t.TrangThaiChiId = 1 AND ISNULL(t.IsTamUngLuong, 0) = 0
)
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_TamUng_CoThuHoi
    @iTamUngId UNIQUEIDENTIFIER
AS
BEGIN
    -- phiếu hoàn ứng kiểu cũ hỏi trước khi lưu: khoản đã quyết toán ở màn «Tạm ứng và thu hồi» (chờ / đã xác nhận) thì trả một dòng → không cho lập
    SET NOCOUNT ON;
    SELECT t.Id FROM dbo.DM_QUANLYTAMUNG t WHERE t.Id = @iTamUngId AND EXISTS (SELECT 1 FROM dbo.TC_TAMUNG_THUHOI r WHERE r.TamUngId = t.Id AND r.TrangThai IN (0, 1));
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_TamUng_ThuHoi
    @iLenh VARCHAR(20),
    @iUser NVARCHAR(256),
    @iJson NVARCHAR(MAX) = NULL
AS
BEGIN
    /* ds · chitiet {Id} · canhbao {Id = phiếu tạm ứng đang duyệt / đang lập, hoặc rỗng = chính tôi}
       gui {TamUngId, Kieu, HinhThuc, SoTien, Ngay, SoChungTu, NoiDung} · xacnhan {Ids} · tuchoi {Id, LyDo} · rut {Id} · huy {Id, LyDo}
       giahan {TamUngId, HanMoi, LyDo} · giahan-xl {Id, Duyet, LyDo} · giahan-rut {Id} · nhac {Nguoi} · quydinh · quydinh-luu {…}
       tep {Id, Ghi}: quyền xem / thêm tệp của một lần thu hồi (BE gọi trước khi đọc ghi kho tệp) */
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @toi UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUser AND ISNULL(IsDeleted, 0) = 0);
    IF @toi IS NULL THROW 54200, N'Vui lòng đăng nhập.', 1;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    IF ISJSON(@iJson) = 0 THROW 54201, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @ceo BIT = dbo.fn_HT_LaCeo(@iUser), @chi BIT = dbo.fn_TC_LaNguoiChi(@iUser), @bg DATETIME = GETDATE(), @nay DATE = GETDATE(), @loi NVARCHAR(500);
    DECLARE @het BIT = CASE WHEN @chi = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUser, 'taichinh_xemmoiphongcontroller') & 1 = 1
                                 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUser, 'taichinh_duyetthayphieucontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER), @tu UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.TamUngId') AS UNIQUEIDENTIFIER),
            @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
    DECLARE @url NVARCHAR(200) = N'/QuanLyTamUng/ThuHoi?khoan=';
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    CREATE TABLE #Bo (SoChuong INT);

    /* ---------- quy định ---------- */
    IF @iLenh = 'quydinh-luu'
    BEGIN
        IF @ceo = 0 THROW 54202, N'Chỉ CEO hoặc quản trị được đổi quy định.', 1;
        DECLARE @sn INT = TRY_CAST(JSON_VALUE(@iJson, '$.SoNgay') AS INT), @nt INT = TRY_CAST(JSON_VALUE(@iJson, '$.NhacTruoc') AS INT),
                @nl INT = TRY_CAST(JSON_VALUE(@iJson, '$.NhacLai') AS INT), @lt INT = TRY_CAST(JSON_VALUE(@iJson, '$.LeoThang') AS INT),
                @bat INT = CASE WHEN JSON_VALUE(@iJson, '$.Bat') IN ('false', '0') THEN 0 ELSE 1 END;
        IF @sn IS NULL OR @sn NOT BETWEEN 1 AND 365 THROW 54203, N'Hạn quyết toán phải từ 1 đến 365 ngày.', 1;
        IF @nt IS NULL OR @nt NOT BETWEEN 0 AND 30 THROW 54203, N'Nhắc trước hạn phải từ 0 đến 30 ngày.', 1;
        IF @nl IS NULL OR @nl NOT BETWEEN 1 AND 60 THROW 54203, N'Nhắc lại phải từ 1 đến 60 ngày.', 1;
        IF @lt IS NULL OR @lt NOT BETWEEN 1 AND 365 THROW 54203, N'Báo cấp trên phải từ 1 đến 365 ngày.', 1;
        DECLARE @gMoi NVARCHAR(MAX) = (SELECT Bat = @bat, SoNgay = @sn, NhacTruoc = @nt, NhacLai = @nl, LeoThang = @lt FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                @gCu NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TC_TAMUNG_THUHOI');
        BEGIN TRAN;
        UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @gMoi, NguoiSua = @iUser, NgaySua = @bg WHERE Khoa = 'TC_TAMUNG_THUHOI';
        IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, NguoiSua) VALUES ('TC_TAMUNG_THUHOI', @gMoi, @iUser);
        INSERT dbo.TC_TAMUNG_THUHOI_LS (Viec, GhiChu, Nguoi) VALUES (N'Đổi quy định', LEFT(CONCAT(@gCu, N' → ', @gMoi), 1000), @iUser);
        COMMIT;
        SET @iLenh = 'quydinh';
    END
    IF @iLenh = 'quydinh'
    BEGIN
        SELECT Bat = dbo.fn_TC_TamUngQD('Bat', 1), SoNgay = dbo.fn_TC_TamUngQD('SoNgay', 30), NhacTruoc = dbo.fn_TC_TamUngQD('NhacTruoc', 3),
               NhacLai = dbo.fn_TC_TamUngQD('NhacLai', 7), LeoThang = dbo.fn_TC_TamUngQD('LeoThang', 15), DuocSua = @ceo;
        RETURN;
    END

    /* ---------- cảnh báo khi xin / duyệt tạm ứng mới ---------- */
    IF @iLenh = 'canhbao'
    BEGIN
        DECLARE @ai NVARCHAR(256) = @iUser;
        IF @id IS NOT NULL
        BEGIN
            SET @ai = NULL;
            SELECT @ai = CAST(t.NguoiYeuCau AS NVARCHAR(256)) FROM dbo.DM_QUANLYTAMUNG t
            WHERE t.Id = @id AND (@het = 1 OR t.NguoiYeuCau = @iUser OR @toi IN (t.TruongPhongId, t.KeToanId, t.TongGiamDocId, t.NguoiXacNhanId));
        END
        SELECT Nguoi = @ai, SoKhoan = COUNT(*), ConLai = ISNULL(SUM(s.ConLai), 0), SoQuaHan = ISNULL(SUM(CASE WHEN s.Han < @nay THEN 1 END), 0),
               TienQuaHan = ISNULL(SUM(CASE WHEN s.Han < @nay THEN s.ConLai END), 0), LauNhat = ISNULL(MAX(CASE WHEN s.Han < @nay THEN DATEDIFF(DAY, s.Han, @nay) END), 0)
        FROM dbo.fn_TC_TamUng_SoDu() s WHERE s.Nguoi = @ai AND s.ConLai > 0 AND (@id IS NULL OR s.TamUngId <> @id);
        RETURN;
    END

    /* ---------- danh sách ---------- */
    IF @iLenh = 'ds'
    BEGIN
        SELECT s.* INTO #S FROM dbo.fn_TC_TamUng_SoDu() s WHERE @het = 1 OR s.Nguoi = @iUser OR s.TruongPhongId = @toi;
        SELECT Id = s.TamUngId, So = t.SoTamUng, s.Nguoi, TenNguoi = COALESCE(NULLIF(LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))), N''), s.Nguoi), NoiDung = LEFT(ISNULL(t.LyDo, t.GhiChu), 300),
               s.DuAnId, d.MaDuAn, d.TenDuAn, s.SoTien, s.NgayChi, s.Han, QuaHan = CASE WHEN s.ConLai > 0 THEN DATEDIFF(DAY, s.Han, @nay) ELSE 0 END,
               s.DaHD, s.DaNop, s.Cho, s.SoCho, s.ConLai, s.TTId, s.TTDuyet, s.TTXong, s.GiaHanCho,
               CuaToi = CAST(CASE WHEN s.Nguoi = @iUser THEN 1 ELSE 0 END AS BIT),
               DuocNhac = CAST(CASE WHEN s.Nguoi <> @iUser AND (@chi = 1 OR s.TruongPhongId = @toi) AND s.ConLai > 0 THEN 1 ELSE 0 END AS BIT)
        FROM #S s JOIN dbo.DM_QUANLYTAMUNG t ON t.Id = s.TamUngId
        LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = s.DuAnId LEFT JOIN dbo.TAIKHOAN a ON a.UserName = s.Nguoi AND ISNULL(a.IsDeleted, 0) = 0
        ORDER BY CASE WHEN s.ConLai > 0 THEN 0 ELSE 1 END, s.Han;
        -- các lần thu hồi đang chờ kế toán xác nhận (tôi được xác nhận)
        SELECT r.Id, r.TamUngId, r.Kieu, r.HinhThuc, r.SoTien, r.Ngay, r.SoChungTu, r.NoiDung, r.NgayGui, s.Nguoi, TenNguoi = COALESCE(NULLIF(LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))), N''), s.Nguoi),
               LyDoTamUng = LEFT(t.LyDo, 200), s.ConLai, SoTep = (SELECT COUNT(*) FROM dbo.KT_DINHKEM k WHERE k.RefType = 'TUTH' AND k.RefId = r.Id AND k.IsDeleted = 0)
        FROM dbo.TC_TAMUNG_THUHOI r JOIN #S s ON s.TamUngId = r.TamUngId JOIN dbo.DM_QUANLYTAMUNG t ON t.Id = s.TamUngId LEFT JOIN dbo.TAIKHOAN a ON a.UserName = s.Nguoi AND ISNULL(a.IsDeleted, 0) = 0
        WHERE r.TrangThai = 0 AND @chi = 1 AND (s.Nguoi <> @iUser OR @ceo = 1) ORDER BY r.NgayGui;
        -- xin gia hạn đang chờ tôi
        SELECT g.Id, g.TamUngId, g.HanCu, g.HanMoi, g.LyDo, g.NgayGui, s.Nguoi, TenNguoi = COALESCE(NULLIF(LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))), N''), s.Nguoi), LyDoTamUng = LEFT(t.LyDo, 200), s.ConLai
        FROM dbo.TC_TAMUNG_GIAHAN g JOIN #S s ON s.TamUngId = g.TamUngId JOIN dbo.DM_QUANLYTAMUNG t ON t.Id = s.TamUngId LEFT JOIN dbo.TAIKHOAN a ON a.UserName = s.Nguoi AND ISNULL(a.IsDeleted, 0) = 0
        WHERE g.TrangThai = 0 AND s.ConLai > 0 AND (@chi = 1 OR s.TruongPhongId = @toi) AND (s.Nguoi <> @iUser OR @ceo = 1) ORDER BY g.NgayGui;
        SELECT LaNguoiChi = @chi, LaCeo = @ceo, XemHet = @het, SoNgay = dbo.fn_TC_TamUngQD('SoNgay', 30), LeoThang = dbo.fn_TC_TamUngQD('LeoThang', 15);
        RETURN;
    END

    /* ---------- nhắc một người ---------- */
    IF @iLenh = 'nhac'
    BEGIN
        DECLARE @ng NVARCHAR(256) = JSON_VALUE(@iJson, '$.Nguoi');
        INSERT #NhacGui
        SELECT a.Id, CONCAT(N'Nhắc quyết toán tạm ứng: còn ', FORMAT(SUM(s.ConLai), N'#,0', 'vi-VN'), N' đ'),
               CONCAT(N'Bạn đang giữ ', COUNT(*), N' khoản tạm ứng chưa quyết toán', CASE WHEN SUM(CASE WHEN s.Han < @nay THEN 1 ELSE 0 END) > 0 THEN CONCAT(N', ', SUM(CASE WHEN s.Han < @nay THEN 1 ELSE 0 END), N' khoản đã quá hạn') ELSE N'' END,
                      N'. Gửi hoá đơn hoặc nộp lại tiền chưa dùng.'),
               N'/QuanLyTamUng/ThuHoi?muc=toi', 'warn', CONCAT(N'TUTH-NHAC|', CONVERT(CHAR(8), @bg, 112))
        FROM dbo.fn_TC_TamUng_SoDu() s JOIN dbo.TAIKHOAN a ON a.UserName = s.Nguoi AND ISNULL(a.IsDeleted, 0) = 0
        WHERE s.Nguoi = @ng AND s.Nguoi <> @iUser AND s.ConLai > 0 AND (@chi = 1 OR s.TruongPhongId = @toi) GROUP BY a.Id;
        IF NOT EXISTS (SELECT 1 FROM #NhacGui) THROW 54205, N'Không có khoản nào để nhắc, hoặc bạn không được nhắc người này.', 1;
        INSERT #Bo EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'tamungthuhoi', @iLoaiNhac = N'TAICHINH';
        IF (SELECT SUM(SoChuong) FROM #Bo) = 0 THROW 54206, N'Hôm nay đã nhắc người này rồi.', 1;
        INSERT dbo.TC_TAMUNG_THUHOI_LS (TamUngId, Viec, Nguoi) SELECT s.TamUngId, N'Nhắc quyết toán', @iUser FROM dbo.fn_TC_TamUng_SoDu() s WHERE s.Nguoi = @ng AND s.ConLai > 0 AND (@chi = 1 OR s.TruongPhongId = @toi);
        SELECT So = 1;
        RETURN;
    END

    /* ---------- xác nhận nhiều lần thu hồi ---------- */
    IF @iLenh = 'xacnhan'
    BEGIN
        IF @chi = 0 THROW 54207, N'Chỉ kế toán hoặc CEO được xác nhận.', 1;
        SELECT DISTINCT Id = TRY_CAST(j.value AS UNIQUEIDENTIFIER) INTO #I FROM OPENJSON(@iJson, '$.Ids') j WHERE TRY_CAST(j.value AS UNIQUEIDENTIFIER) IS NOT NULL;
        DECLARE @n INT = (SELECT COUNT(*) FROM #I);
        IF @n = 0 THROW 54208, N'Chưa chọn khoản nào.', 1;
        BEGIN TRAN;
        EXEC sp_getapplock @Resource = 'TC_TAMUNG_THUHOI', @LockMode = 'Exclusive', @LockTimeout = 15000;
        SELECT r.Id, r.TamUngId, r.SoTien, r.Kieu, s.Nguoi, s.ConLai, s.TTId, s.TTDuyet, r.TrangThai INTO #X
        FROM #I i JOIN dbo.TC_TAMUNG_THUHOI r ON r.Id = i.Id JOIN dbo.fn_TC_TamUng_SoDu() s ON s.TamUngId = r.TamUngId;
        IF (SELECT COUNT(*) FROM #X) < @n SET @loi = N'Có khoản không tìm thấy. Tải lại danh sách rồi thử lại.';
        ELSE IF EXISTS (SELECT 1 FROM #X WHERE TrangThai <> 0) SET @loi = N'Có khoản đã được xử lý trước đó. Tải lại danh sách rồi thử lại.';
        ELSE IF @ceo = 0 AND EXISTS (SELECT 1 FROM #X WHERE Nguoi = @iUser) SET @loi = N'Bạn không tự xác nhận khoản của mình. Nhờ kế toán khác hoặc CEO.';
        ELSE IF EXISTS (SELECT 1 FROM #X GROUP BY TamUngId, ConLai HAVING SUM(SoTien) > ConLai) SET @loi = N'Số thu hồi lớn hơn số còn phải thu. Tải lại danh sách rồi kiểm tra.';
        IF @loi IS NOT NULL BEGIN ROLLBACK; THROW 54209, @loi, 1; END
        UPDATE r SET TrangThai = 1, NguoiXuLy = @iUser, NgayXuLy = @bg FROM dbo.TC_TAMUNG_THUHOI r JOIN #X x ON x.Id = r.Id;
        INSERT dbo.TC_TAMUNG_THUHOI_LS (TamUngId, RefId, Viec, SoTien, Nguoi) SELECT TamUngId, Id, CASE Kieu WHEN 'HD' THEN N'Xác nhận hoá đơn' ELSE N'Xác nhận đã nhận tiền' END, SoTien, @iUser FROM #X;
        GOTO dong_phieu_cu;
    END

    /* ---------- các lệnh trên một khoản ---------- */
    DECLARE @kieu VARCHAR(4), @soTien DECIMAL(18, 0), @tt TINYINT, @gui NVARCHAR(256);
    IF @iLenh IN ('tuchoi', 'rut', 'huy', 'tep') SELECT @tu = TamUngId, @kieu = Kieu, @soTien = SoTien, @tt = TrangThai, @gui = NguoiGui FROM dbo.TC_TAMUNG_THUHOI WHERE Id = @id;
    ELSE IF @iLenh IN ('giahan-xl', 'giahan-rut') SELECT @tu = TamUngId, @tt = TrangThai, @gui = NguoiGui FROM dbo.TC_TAMUNG_GIAHAN WHERE Id = @id;
    ELSE IF @iLenh = 'chitiet' SET @tu = ISNULL(@tu, @id);
    ELSE IF @iLenh NOT IN ('gui', 'giahan') THROW 54210, N'Lệnh không hợp lệ.', 1;

    DECLARE @nguoi NVARCHAR(256), @tp UNIQUEIDENTIFIER, @con DECIMAL(18, 0), @cho DECIMAL(18, 0), @han DATE, @ttId UNIQUEIDENTIFIER, @ttDuyet BIT, @ttXong BIT, @giaHanCho BIT, @laTP BIT;
    IF @iLenh NOT IN ('chitiet', 'tep')
    BEGIN
        BEGIN TRAN;
        EXEC sp_getapplock @Resource = 'TC_TAMUNG_THUHOI', @LockMode = 'Exclusive', @LockTimeout = 15000;   -- hai người bấm cùng lúc
        IF @iLenh IN ('tuchoi', 'rut', 'huy') SELECT @tt = TrangThai FROM dbo.TC_TAMUNG_THUHOI WHERE Id = @id;
        IF @iLenh IN ('giahan-xl', 'giahan-rut') SELECT @tt = TrangThai FROM dbo.TC_TAMUNG_GIAHAN WHERE Id = @id;
    END
    SELECT @nguoi = Nguoi, @tp = TruongPhongId, @con = ConLai, @cho = Cho, @han = Han, @ttId = TTId, @ttDuyet = TTDuyet, @ttXong = TTXong, @giaHanCho = GiaHanCho
    FROM dbo.fn_TC_TamUng_SoDu() WHERE TamUngId = @tu AND (@het = 1 OR Nguoi = @iUser OR TruongPhongId = @toi);
    IF @nguoi IS NULL BEGIN IF @@TRANCOUNT > 0 ROLLBACK; THROW 54211, N'Không tìm thấy khoản tạm ứng đã chi này, hoặc bạn không được xem.', 1; END
    SET @laTP = CASE WHEN @tp = @toi THEN 1 ELSE 0 END;
    DECLARE @uId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @nguoi AND ISNULL(IsDeleted, 0) = 0),
            @ten NVARCHAR(256) = (SELECT TOP 1 COALESCE(NULLIF(LTRIM(RTRIM(CONCAT(HoLot, N' ', Ten))), N''), UserName) FROM dbo.TAIKHOAN WHERE UserName = @nguoi AND ISNULL(IsDeleted, 0) = 0);

    IF @iLenh = 'tep'
    BEGIN   -- thêm / xoá tệp: người gửi hoặc người nhận tạm ứng khi còn chờ; kế toán lúc nào cũng thêm được
        IF JSON_VALUE(@iJson, '$.Ghi') IN ('true', '1') AND NOT (@chi = 1 OR (@tt = 0 AND @iUser IN (@gui, @nguoi))) THROW 54212, N'Khoản này đã được xử lý nên không đổi tệp được.', 1;
        SELECT DuocGhi = CAST(CASE WHEN @chi = 1 OR (@tt = 0 AND @iUser IN (@gui, @nguoi)) THEN 1 ELSE 0 END AS BIT);
        RETURN;
    END

    IF @iLenh = 'gui'
    BEGIN
        SELECT @kieu = UPPER(JSON_VALUE(@iJson, '$.Kieu')), @soTien = TRY_CAST(JSON_VALUE(@iJson, '$.SoTien') AS DECIMAL(18, 0));
        DECLARE @ht VARCHAR(4) = UPPER(JSON_VALUE(@iJson, '$.HinhThuc')), @ngay DATE = TRY_CAST(LEFT(JSON_VALUE(@iJson, '$.Ngay'), 10) AS DATE),
                @so NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.SoChungTu'))), N''), @nd NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.NoiDung'))), N'');
        DECLARE @tuDuyet BIT = CASE WHEN @chi = 1 AND (@nguoi <> @iUser OR @ceo = 1) THEN 1 ELSE 0 END, @duoc DECIMAL(18, 0) = @con - @cho;
        IF @kieu IS NULL OR @kieu NOT IN ('HD', 'NOP') SET @loi = N'Chọn quyết toán hoá đơn hoặc nộp lại tiền.';
        ELSE IF @nguoi <> @iUser AND @chi = 0 SET @loi = N'Chỉ người nhận tạm ứng hoặc kế toán được ghi.';
        ELSE IF @ttId IS NOT NULL AND @ttDuyet = 0 SET @loi = N'Khoản này đang có phiếu hoàn ứng chờ duyệt. Xử lý xong phiếu đó rồi ghi tiếp.';
        ELSE IF @con <= 0 SET @loi = N'Khoản này đã quyết toán xong.';
        ELSE IF @kieu = 'HD' AND @ttDuyet = 1 SET @loi = N'Khoản này đã quyết toán hoá đơn, chỉ còn nộp lại phần tiền thừa.';
        ELSE IF @soTien IS NULL OR @soTien <= 0 SET @loi = N'Nhập số tiền lớn hơn 0.';
        ELSE IF @duoc <= 0 SET @loi = N'Số còn lại đã được gửi đủ và đang chờ kế toán xác nhận.';
        ELSE IF @soTien > @duoc SET @loi = CONCAT(N'Số tiền lớn hơn số còn phải thu (', FORMAT(@duoc, N'#,0', 'vi-VN'), N' đ). Phần chi vượt thì lập đề nghị thanh toán.');
        ELSE IF @ngay IS NULL SET @loi = N'Chọn ngày.';
        ELSE IF @ngay > @nay SET @loi = N'Ngày không được ở tương lai.';
        ELSE IF @kieu = 'HD' AND @nd IS NULL SET @loi = N'Ghi nội dung chi.';
        ELSE IF @kieu = 'NOP' AND (@ht IS NULL OR @ht NOT IN ('CK', 'TM', 'TL')) SET @loi = N'Chọn chuyển khoản hay tiền mặt.';
        ELSE IF @ht = 'TL' AND @chi = 0 SET @loi = N'Chỉ kế toán ghi được khoản đã trừ lương.';
        ELSE IF @so IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.TC_TAMUNG_THUHOI WHERE TamUngId = @tu AND Kieu = @kieu AND SoChungTu = @so AND SoTien = @soTien AND TrangThai IN (0, 1)) SET @loi = N'Chứng từ này đã ghi ở khoản này rồi.';
        IF @loi IS NOT NULL BEGIN ROLLBACK; THROW 54213, @loi, 1; END
        SET @id = NEWID();
        INSERT dbo.TC_TAMUNG_THUHOI (Id, TamUngId, Kieu, HinhThuc, SoTien, Ngay, SoChungTu, NoiDung, TrangThai, NguoiGui, NguoiXuLy, NgayXuLy)
        VALUES (@id, @tu, @kieu, CASE WHEN @kieu = 'NOP' THEN @ht END, @soTien, @ngay, @so, @nd, @tuDuyet, @iUser, CASE WHEN @tuDuyet = 1 THEN @iUser END, CASE WHEN @tuDuyet = 1 THEN @bg END);
        INSERT dbo.TC_TAMUNG_THUHOI_LS (TamUngId, RefId, Viec, SoTien, GhiChu, Nguoi)
        VALUES (@tu, @id, CONCAT(CASE @kieu WHEN 'HD' THEN N'Gửi hoá đơn' ELSE N'Nộp lại tiền' END, CASE WHEN @tuDuyet = 1 THEN N', kế toán ghi nhận' ELSE N'' END), @soTien, LEFT(CONCAT(@so, N' ', @nd), 1000), @iUser);
        IF @tuDuyet = 0
            INSERT #NhacGui SELECT a.Id, CONCAT(@ten, CASE @kieu WHEN 'HD' THEN N' gửi hoá đơn quyết toán ' ELSE N' nộp lại tạm ứng ' END, FORMAT(@soTien, N'#,0', 'vi-VN'), N' đ'), N'Kiểm tra rồi xác nhận để trừ vào khoản tạm ứng.',
                   N'/QuanLyTamUng/ThuHoi?muc=duyet', 'info', CONCAT(N'TUTH-GUI|', CAST(@id AS VARCHAR(36)))
            FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND ISNULL(a.IsTaiKhoanKeToan, 0) = 1 AND a.Id <> @toi AND a.UserName <> @nguoi;
        IF @tuDuyet = 0 AND NOT EXISTS (SELECT 1 FROM #NhacGui)   -- công ty chưa có kế toán khác → CEO
            INSERT #NhacGui SELECT Id, CONCAT(@ten, N' gửi quyết toán tạm ứng ', FORMAT(@soTien, N'#,0', 'vi-VN'), N' đ'), N'Kiểm tra rồi xác nhận để trừ vào khoản tạm ứng.', N'/QuanLyTamUng/ThuHoi?muc=duyet', 'info', CONCAT(N'TUTH-GUI|', CAST(@id AS VARCHAR(36)))
            FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0 AND Id <> @toi;
        IF @tuDuyet = 1 GOTO dong_phieu_cu;
        GOTO xong;
    END

    IF @iLenh IN ('tuchoi', 'huy')
    BEGIN
        IF @chi = 0 SET @loi = N'Chỉ kế toán hoặc CEO được làm việc này.';
        ELSE IF @ceo = 0 AND @nguoi = @iUser SET @loi = N'Bạn không tự xử lý khoản của mình. Nhờ kế toán khác hoặc CEO.';
        ELSE IF @lyDo IS NULL SET @loi = N'Nhập lý do.';
        ELSE IF @iLenh = 'tuchoi' AND @tt <> 0 OR @iLenh = 'huy' AND @tt <> 1 SET @loi = N'Khoản này đã được xử lý trước đó. Tải lại danh sách.';
        IF @loi IS NOT NULL BEGIN ROLLBACK; THROW 54214, @loi, 1; END
        UPDATE dbo.TC_TAMUNG_THUHOI SET TrangThai = CASE @iLenh WHEN 'huy' THEN 4 ELSE 2 END, LyDo = @lyDo, NguoiXuLy = @iUser, NgayXuLy = @bg WHERE Id = @id;
        INSERT dbo.TC_TAMUNG_THUHOI_LS (TamUngId, RefId, Viec, SoTien, GhiChu, Nguoi) VALUES (@tu, @id, CASE @iLenh WHEN 'huy' THEN N'Bỏ xác nhận' ELSE N'Không nhận' END, @soTien, @lyDo, @iUser);
        IF @iLenh = 'huy' AND @ttXong = 1 AND @ttId IS NOT NULL
        BEGIN
            UPDATE dbo.DM_QUANLYTHANHTOANTAMUNG SET TrangThaiThuHoiId = 0, NguoiSua = @iUser, NgaySua = @bg WHERE Id = @ttId;
            INSERT dbo.DM_QUANLYTHANHTOANTAMUNG_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyThanhToanTamUngId, Action, NguoiThaoTacId, LyDoTraVe) VALUES (NEWID(), @bg, @uId, @ttId, N'Bỏ đánh dấu đã quyết toán', @toi, @lyDo);
        END
        INSERT #NhacGui SELECT @uId, CONCAT(CASE @iLenh WHEN 'huy' THEN N'Kế toán bỏ xác nhận ' ELSE N'Kế toán không nhận ' END, CASE @kieu WHEN 'HD' THEN N'hoá đơn ' ELSE N'tiền nộp lại ' END, FORMAT(@soTien, N'#,0', 'vi-VN'), N' đ'), CONCAT(N'Lý do: ', @lyDo),
               CONCAT(@url, LOWER(CAST(@tu AS VARCHAR(36)))), 'warn', CONCAT(N'TUTH-XL|', CAST(@id AS VARCHAR(36)), N'|', @iLenh) WHERE @uId <> @toi;
        GOTO xong;
    END

    IF @iLenh = 'rut'
    BEGIN
        IF @iUser NOT IN (@gui, @nguoi) SET @loi = N'Chỉ người gửi được rút lại.'; ELSE IF @tt <> 0 SET @loi = N'Kế toán đã xử lý khoản này nên không rút lại được.';
        IF @loi IS NOT NULL BEGIN ROLLBACK; THROW 54215, @loi, 1; END
        UPDATE dbo.TC_TAMUNG_THUHOI SET TrangThai = 3, NguoiXuLy = @iUser, NgayXuLy = @bg WHERE Id = @id;
        INSERT dbo.TC_TAMUNG_THUHOI_LS (TamUngId, RefId, Viec, SoTien, Nguoi) VALUES (@tu, @id, N'Rút lại', @soTien, @iUser);
        GOTO xong;
    END

    IF @iLenh = 'giahan'
    BEGIN
        DECLARE @hm DATE = TRY_CAST(LEFT(JSON_VALUE(@iJson, '$.HanMoi'), 10) AS DATE), @gTu BIT = CASE WHEN @nguoi <> @iUser AND (@chi = 1 OR @laTP = 1) OR @ceo = 1 THEN 1 ELSE 0 END;
        IF @nguoi <> @iUser AND @chi = 0 AND @laTP = 0 SET @loi = N'Chỉ người nhận tạm ứng, trưởng phòng hoặc kế toán được gia hạn.';
        ELSE IF @con <= 0 SET @loi = N'Khoản này đã quyết toán xong.';
        ELSE IF @giaHanCho = 1 SET @loi = N'Đang có đề nghị gia hạn chờ duyệt.';
        ELSE IF @hm IS NULL SET @loi = N'Chọn hạn mới.';
        ELSE IF @hm <= @nay OR @hm <= @han SET @loi = CONCAT(N'Hạn mới phải sau hôm nay và sau hạn cũ (', CONVERT(VARCHAR(10), @han, 103), N').');
        ELSE IF @hm > DATEADD(DAY, 180, @nay) SET @loi = N'Gia hạn tối đa 180 ngày kể từ hôm nay.';
        ELSE IF @lyDo IS NULL SET @loi = N'Nhập lý do.';
        IF @loi IS NOT NULL BEGIN ROLLBACK; THROW 54216, @loi, 1; END
        SET @id = NEWID();
        INSERT dbo.TC_TAMUNG_GIAHAN (Id, TamUngId, HanCu, HanMoi, LyDo, TrangThai, NguoiGui, NguoiXuLy, NgayXuLy) VALUES (@id, @tu, @han, @hm, @lyDo, @gTu, @iUser, CASE WHEN @gTu = 1 THEN @iUser END, CASE WHEN @gTu = 1 THEN @bg END);
        INSERT dbo.TC_TAMUNG_THUHOI_LS (TamUngId, RefId, Viec, GhiChu, Nguoi) VALUES (@tu, @id, CASE WHEN @gTu = 1 THEN N'Gia hạn' ELSE N'Xin gia hạn' END, CONCAT(N'Đến ', CONVERT(VARCHAR(10), @hm, 103), N': ', @lyDo), @iUser);
        IF @gTu = 0
            INSERT #NhacGui SELECT a.Id, CONCAT(@ten, N' xin gia hạn tạm ứng đến ', CONVERT(VARCHAR(10), @hm, 103)), CONCAT(N'Còn phải thu ', FORMAT(@con, N'#,0', 'vi-VN'), N' đ. Lý do: ', @lyDo), N'/QuanLyTamUng/ThuHoi?muc=duyet', 'info', CONCAT(N'TUTH-GH|', CAST(@id AS VARCHAR(36)))
            FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.Id <> @toi AND (a.Id = @tp OR ISNULL(a.IsTaiKhoanKeToan, 0) = 1);
        ELSE INSERT #NhacGui SELECT @uId, CONCAT(N'Tạm ứng được gia hạn đến ', CONVERT(VARCHAR(10), @hm, 103)), @lyDo, CONCAT(@url, LOWER(CAST(@tu AS VARCHAR(36)))), 'info', CONCAT(N'TUTH-GH|', CAST(@id AS VARCHAR(36))) WHERE @uId <> @toi;
        GOTO xong;
    END

    IF @iLenh IN ('giahan-xl', 'giahan-rut')
    BEGIN
        DECLARE @dy BIT = CASE WHEN JSON_VALUE(@iJson, '$.Duyet') IN ('true', '1') THEN 1 ELSE 0 END, @moi DATE = (SELECT HanMoi FROM dbo.TC_TAMUNG_GIAHAN WHERE Id = @id);
        IF @tt <> 0 SET @loi = N'Đề nghị này đã được xử lý trước đó. Tải lại danh sách.';
        ELSE IF @iLenh = 'giahan-rut' AND @iUser NOT IN (@gui, @nguoi) SET @loi = N'Chỉ người gửi được rút lại.';
        ELSE IF @iLenh = 'giahan-xl' AND @chi = 0 AND @laTP = 0 SET @loi = N'Chỉ trưởng phòng, kế toán hoặc CEO được duyệt gia hạn.';
        ELSE IF @iLenh = 'giahan-xl' AND @nguoi = @iUser AND @ceo = 0 SET @loi = N'Bạn không tự duyệt gia hạn cho mình.';
        ELSE IF @iLenh = 'giahan-xl' AND @dy = 0 AND @lyDo IS NULL SET @loi = N'Nhập lý do.';
        IF @loi IS NOT NULL BEGIN ROLLBACK; THROW 54217, @loi, 1; END
        UPDATE dbo.TC_TAMUNG_GIAHAN SET TrangThai = CASE WHEN @iLenh = 'giahan-rut' THEN 3 WHEN @dy = 1 THEN 1 ELSE 2 END, NguoiXuLy = @iUser, NgayXuLy = @bg, LyDoXuLy = @lyDo WHERE Id = @id;
        INSERT dbo.TC_TAMUNG_THUHOI_LS (TamUngId, RefId, Viec, GhiChu, Nguoi) VALUES (@tu, @id, CASE WHEN @iLenh = 'giahan-rut' THEN N'Rút đề nghị gia hạn' WHEN @dy = 1 THEN N'Đồng ý gia hạn' ELSE N'Không đồng ý gia hạn' END, CONCAT(N'Đến ', CONVERT(VARCHAR(10), @moi, 103), N': ' + @lyDo), @iUser);
        IF @iLenh = 'giahan-xl' INSERT #NhacGui SELECT @uId, CASE WHEN @dy = 1 THEN CONCAT(N'Đã đồng ý gia hạn tạm ứng đến ', CONVERT(VARCHAR(10), @moi, 103)) ELSE N'Không đồng ý gia hạn tạm ứng' END, ISNULL(N'Lý do: ' + @lyDo, N''),
               CONCAT(@url, LOWER(CAST(@tu AS VARCHAR(36)))), CASE WHEN @dy = 1 THEN 'info' ELSE 'warn' END, CONCAT(N'TUTH-GHXL|', CAST(@id AS VARCHAR(36))) WHERE @uId <> @toi;
        GOTO xong;
    END

    /* ---------- chi tiết ---------- */
    SELECT Id = s.TamUngId, So = t.SoTamUng, s.Nguoi, TenNguoi = @ten, NoiDung = ISNULL(t.LyDo, t.GhiChu), s.DuAnId, d.MaDuAn, d.TenDuAn, s.SoTien, s.NgayChi, s.Han,
           QuaHan = CASE WHEN s.ConLai > 0 THEN DATEDIFF(DAY, s.Han, @nay) ELSE 0 END, s.DaHD, s.DaNop, s.Cho, s.ConLai, s.TTId, s.TTDuyet, s.TTXong, s.TTThua, s.GiaHanCho,
           CuaToi = CAST(CASE WHEN s.Nguoi = @iUser THEN 1 ELSE 0 END AS BIT), LaNguoiChi = @chi,
           DuocGhi = CAST(CASE WHEN s.ConLai > s.Cho AND (s.Nguoi = @iUser OR @chi = 1) AND (s.TTId IS NULL OR s.TTDuyet = 1) THEN 1 ELSE 0 END AS BIT),
           DuocGiaHan = CAST(CASE WHEN s.ConLai > 0 AND s.GiaHanCho = 0 AND (s.Nguoi = @iUser OR @chi = 1 OR @laTP = 1) THEN 1 ELSE 0 END AS BIT),
           DuocXacNhan = CAST(CASE WHEN @chi = 1 AND (s.Nguoi <> @iUser OR @ceo = 1) THEN 1 ELSE 0 END AS BIT),
           DuocDuyetHan = CAST(CASE WHEN (@chi = 1 OR @laTP = 1) AND (s.Nguoi <> @iUser OR @ceo = 1) THEN 1 ELSE 0 END AS BIT)
    FROM dbo.fn_TC_TamUng_SoDu() s JOIN dbo.DM_QUANLYTAMUNG t ON t.Id = s.TamUngId LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = s.DuAnId WHERE s.TamUngId = @tu;
    SELECT r.Id, r.Kieu, r.HinhThuc, r.SoTien, r.Ngay, r.SoChungTu, r.NoiDung, r.TrangThai, r.NguoiGui, r.NgayGui, r.NguoiXuLy, r.NgayXuLy, r.LyDo, LaNguoiGui = CAST(CASE WHEN @iUser IN (r.NguoiGui, @nguoi) THEN 1 ELSE 0 END AS BIT),
           SoTep = (SELECT COUNT(*) FROM dbo.KT_DINHKEM k WHERE k.RefType = 'TUTH' AND k.RefId = r.Id AND k.IsDeleted = 0)
    FROM dbo.TC_TAMUNG_THUHOI r WHERE r.TamUngId = @tu ORDER BY r.NgayGui;
    SELECT g.Id, g.HanCu, g.HanMoi, g.LyDo, g.TrangThai, g.NguoiGui, g.NgayGui, g.NguoiXuLy, g.LyDoXuLy FROM dbo.TC_TAMUNG_GIAHAN g WHERE g.TamUngId = @tu ORDER BY g.NgayGui;
    SELECT l.Viec, l.SoTien, l.GhiChu, l.Ngay, Nguoi = COALESCE(NULLIF(LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))), N''), l.Nguoi) FROM dbo.TC_TAMUNG_THUHOI_LS l
    LEFT JOIN dbo.TAIKHOAN a ON a.UserName = l.Nguoi AND ISNULL(a.IsDeleted, 0) = 0 WHERE l.TamUngId = @tu ORDER BY l.Ngay DESC, l.Id DESC;
    RETURN;

dong_phieu_cu:
    -- khoản đi theo phiếu hoàn ứng cũ: thu đủ phần thừa thì phiếu đó cũng «Đã quyết toán»
    CREATE TABLE #K (Id UNIQUEIDENTIFIER, TamUngId UNIQUEIDENTIFIER, SoTien DECIMAL(18, 0), Kieu VARCHAR(4), Nguoi NVARCHAR(256));
    IF @iLenh = 'xacnhan' INSERT #K SELECT Id, TamUngId, SoTien, Kieu, Nguoi FROM #X; ELSE INSERT #K VALUES (@id, @tu, @soTien, @kieu, @nguoi);
    SELECT DISTINCT s.TTId, k.Nguoi INTO #D FROM #K k JOIN dbo.fn_TC_TamUng_SoDu() s ON s.TamUngId = k.TamUngId WHERE s.TTDuyet = 1 AND s.TTXong = 0 AND s.ConLai = 0;
    UPDATE p SET TrangThaiThuHoiId = 1, NguoiSua = @iUser, NgaySua = @bg FROM dbo.DM_QUANLYTHANHTOANTAMUNG p JOIN #D d ON d.TTId = p.Id;
    INSERT dbo.DM_QUANLYTHANHTOANTAMUNG_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyThanhToanTamUngId, Action, NguoiThaoTacId, LyDoTraVe)
    SELECT NEWID(), @bg, a.Id, d.TTId, N'Đã quyết toán', @toi, N'Đã nộp đủ tiền thừa' FROM #D d LEFT JOIN dbo.TAIKHOAN a ON a.UserName = d.Nguoi AND ISNULL(a.IsDeleted, 0) = 0;
    INSERT #NhacGui
    SELECT a.Id, CONCAT(CASE k.Kieu WHEN 'HD' THEN N'Kế toán đã nhận hoá đơn ' ELSE N'Kế toán đã nhận tiền nộp lại ' END, FORMAT(k.SoTien, N'#,0', 'vi-VN'), N' đ'),
           CASE WHEN s.ConLai > 0 THEN CONCAT(N'Khoản này còn phải quyết toán ', FORMAT(s.ConLai, N'#,0', 'vi-VN'), N' đ.') ELSE N'Khoản tạm ứng này đã quyết toán xong.' END,
           CONCAT(@url, LOWER(CAST(k.TamUngId AS VARCHAR(36)))), 'info', CONCAT(N'TUTH-XN|', CAST(k.Id AS VARCHAR(36)))
    FROM #K k JOIN dbo.fn_TC_TamUng_SoDu() s ON s.TamUngId = k.TamUngId JOIN dbo.TAIKHOAN a ON a.UserName = k.Nguoi AND ISNULL(a.IsDeleted, 0) = 0 WHERE a.Id <> @toi;

xong:
    IF @@TRANCOUNT > 0 COMMIT;
    BEGIN TRY   -- lỗi báo tin không làm hỏng việc đã ghi
        IF EXISTS (SELECT 1 FROM #NhacGui) INSERT #Bo EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'tamungthuhoi', @iLoaiNhac = N'TAICHINH';
    END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; END CATCH
    SELECT Id = @id, TamUngId = @tu, So = ISNULL(@n, 1);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_TamUng_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    /* Mỗi người một chuông gộp. Trước hạn @nt ngày · đúng hạn · quá hạn cứ @nl ngày một lần (tính từ khoản quá hạn lâu nhất).
       Quá hạn từ @lt ngày: thêm trưởng phòng của phiếu + CEO + chủ trì dự án + người được uỷ quyền theo dõi, mỗi tuần một chuông. Thay phần nhắc tạm ứng treo hằng ngày của sp_DUAN_KhoanTreo. */
    SET NOCOUNT ON;
    IF dbo.fn_TC_TamUngQD('Bat', 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    IF DATEPART(HOUR, @bg) < 8 RETURN;
    DECLARE @nay DATE = @bg, @nt INT = dbo.fn_TC_TamUngQD('NhacTruoc', 3), @nl INT = dbo.fn_TC_TamUngQD('NhacLai', 7), @lt INT = dbo.fn_TC_TamUngQD('LeoThang', 15),
            @tuan VARCHAR(10) = CONCAT(YEAR(DATEADD(DAY, 3 - (DATEPART(WEEKDAY, @bg) + @@DATEFIRST - 2) % 7, @bg)), '-W', DATEPART(ISO_WEEK, @bg));
    IF @nl < 1 SET @nl = 7;
    SELECT s.TamUngId, s.ConLai, s.Han, s.TruongPhongId, s.DuAnId, UserId = a.Id, Ten = COALESCE(NULLIF(LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))), N''), a.UserName), Qua = DATEDIFF(DAY, s.Han, @nay)
    INTO #S FROM dbo.fn_TC_TamUng_SoDu() s JOIN dbo.TAIKHOAN a ON a.UserName = s.Nguoi AND ISNULL(a.IsDeleted, 0) = 0
    WHERE s.ConLai > s.Cho;   -- đã gửi đủ, đang chờ kế toán thì không nhắc người nhận
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    INSERT #NhacGui
    SELECT UserId, CONCAT(N'Tạm ứng sắp đến hạn quyết toán: ', FORMAT(SUM(ConLai), N'#,0', 'vi-VN'), N' đ'), CONCAT(COUNT(*), N' khoản, hạn gần nhất ', CONVERT(VARCHAR(10), MIN(Han), 103), N'. Gửi hoá đơn hoặc nộp lại tiền chưa dùng.'),
           N'/QuanLyTamUng/ThuHoi?muc=toi', 'info', CONCAT(N'TUTH-TRUOC|', CONVERT(CHAR(8), MIN(Han), 112))
    FROM #S WHERE @nt > 0 AND Qua BETWEEN -@nt AND -1 GROUP BY UserId
    UNION ALL
    SELECT UserId, CONCAT(N'Hôm nay đến hạn quyết toán tạm ứng: ', FORMAT(SUM(ConLai), N'#,0', 'vi-VN'), N' đ'), CONCAT(COUNT(*), N' khoản. Gửi hoá đơn, nộp lại tiền, hoặc xin gia hạn.'),
           N'/QuanLyTamUng/ThuHoi?muc=toi', 'warn', CONCAT(N'TUTH-DEN|', CONVERT(CHAR(8), @nay, 112))
    FROM #S WHERE Qua = 0 GROUP BY UserId
    UNION ALL
    SELECT UserId, CONCAT(N'Tạm ứng quá hạn quyết toán: ', FORMAT(SUM(ConLai), N'#,0', 'vi-VN'), N' đ'), CONCAT(COUNT(*), N' khoản, lâu nhất quá ', MAX(Qua), N' ngày. Gửi hoá đơn, nộp lại tiền, hoặc xin gia hạn.'),
           N'/QuanLyTamUng/ThuHoi?muc=toi', 'bad', CONCAT(N'TUTH-QUA|', CONVERT(CHAR(8), MIN(Han), 112), N'|', (MAX(Qua) - 1) / @nl)
    FROM #S WHERE Qua > 0 GROUP BY UserId;
    -- người nhận của nhắc «tạm ứng treo» cũ: chủ trì dự án + người ceo uỷ quyền theo dõi khoản chưa chi
    SELECT DISTINCT UserId = TRY_CAST(j.value AS UNIQUEIDENTIFIER) INTO #ql FROM dbo.vw_HT_CauHinhHieuLuc c CROSS APPLY OPENJSON(c.GiaTri, '$.NguoiNhan') j WHERE c.Khoa = 'TC_CHUACHI' AND ISJSON(c.GiaTri) = 1;
    INSERT #NhacGui
    SELECT n.UserId, CONCAT(N'Tạm ứng quá hạn trên ', @lt, N' ngày: ', FORMAT(SUM(s.ConLai), N'#,0', 'vi-VN'), N' đ'), CONCAT(COUNT(DISTINCT s.UserId), N' người, ', COUNT(*), N' khoản, lâu nhất quá ', MAX(s.Qua), N' ngày.'),
           N'/QuanLyTamUng/ThuHoi?muc=thu', 'warn', CONCAT(N'TUTH-LEO|', @tuan)
    FROM #S s CROSS APPLY (SELECT s.TruongPhongId UserId UNION SELECT Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0
                           UNION SELECT d.NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = s.DuAnId
                           UNION SELECT l.UserId FROM #ql l WHERE s.DuAnId IS NULL OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_DuocThay(l.UserId, s.DuAnId))) n
    WHERE s.Qua >= @lt AND n.UserId IS NOT NULL AND n.UserId <> s.UserId GROUP BY n.UserId;
    IF EXISTS (SELECT 1 FROM #NhacGui) EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'tamungthuhoi', @iLoaiNhac = N'TAICHINH';
END
GO
/* ===== PHỤC HỒI ===== (chạy phục hồi tệp liên thông + quyền trước)
DROP PROCEDURE dbo.sp_TC_TamUng_GuiNhac; DROP PROCEDURE dbo.sp_TC_TamUng_ThuHoi; DROP PROCEDURE dbo.sp_TC_TamUng_CoThuHoi; DROP FUNCTION dbo.fn_TC_TamUng_SoDu; DROP FUNCTION dbo.fn_TC_TamUngQD;
DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TC_TAMUNG_THUHOI';
-- giữ 3 bảng nếu đã có dữ liệu; chưa dùng thì: DROP TABLE dbo.TC_TAMUNG_THUHOI, dbo.TC_TAMUNG_GIAHAN, dbo.TC_TAMUNG_THUHOI_LS;
*/
