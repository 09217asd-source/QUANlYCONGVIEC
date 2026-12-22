/* =====================================================================================================
   TẠM ỨNG – QUYẾT TOÁN · TU-A — trang «Đề nghị tạm ứng» (DOCUMENTS/TaiChinh/DeXuat_TamUng_QuyetToan_13-12.md) — 13/12/2026
   Chủ dự án chọn «Tạm ứng – Quyết toán» sau Kế hoạch tài chính Đợt C.

   KHÔNG ALTER bảng EF (DM_QUANLYTAMUNG / _CHITIET / DM_QUANLYTHANHTOANTAMUNG…): số tiền, duyệt, đính kèm vẫn ghi qua BE cũ.
   Thêm:
     · TC_TAMUNG_DONG (+ _LS): phần mở rộng theo dòng chi tiết — khoản mục chi phí (cùng danh mục phân loại chi phí Đợt 8:
       THUENGOAI / VATTU / NHANCONG / KHAC_TK / XT_A / XT_B / VH), TK Nợ / TK Có (gợi ý 141 / 111 — sửa được), ghi chú kế toán.
       Loai 'TU' = dòng đề nghị tạm ứng (DM_QUANLYTAMUNG_CHITIET), 'TT' = dòng thanh toán tạm ứng (để TU-B).
     · sp_TC_TamUng (@iLenh, @iJson, @iNguoi):
         tong     {DuAnId, Id?}  tổng quan tạm ứng dự án: kế hoạch chi phí (bản mới nhất), đã đề nghị / đã duyệt / đã thanh toán / còn treo,
                                 danh sách tạm ứng của dự án (lọc đa đơn vị theo RLS sẵn có).
         dong     {Id}           dòng chi tiết + phần mở rộng + định khoản tổng hợp + tiến độ xử lý (DM_QUANLYTAMUNG_LICHSU sẵn có).
         luu-dong {Id, Dong:[{ChiTietId, KhoanMuc, TKNo, TKCo, GhiChu}]}  — BE kiểm quyền Cập nhật «Quản lý tạm ứng»; ghi _LS mỗi dòng đổi.
         ls       {Id}           lịch sử phần mở rộng.
         tt-tong / tt-dong / tt-luu / tt-ls — TU-B trang «Thanh toán tạm ứng» (dòng Loai 'TT'; xem khối trong thủ tục).
   Chỉ phân loại / định khoản, không đổi số tiền. Lỗi 52341–52345. Idempotent.
   ĐÃ CHẠY: DEV ✓ 13/12/2026 · PROD ✓ 13/12/2026 (md5 sp_TC_TamUng 64AF6D70 khớp)
   ===================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.TC_TAMUNG_DONG') IS NULL
CREATE TABLE dbo.TC_TAMUNG_DONG (
    Loai      CHAR(2)          NOT NULL,                 -- TU | TT
    ChiTietId UNIQUEIDENTIFIER NOT NULL,
    PhieuId   UNIQUEIDENTIFIER NOT NULL,                 -- DM_QUANLYTAMUNG.Id / DM_QUANLYTHANHTOANTAMUNG.Id
    KhoanMuc  VARCHAR(12)      NULL,
    TKNo      VARCHAR(12)      NULL,
    TKCo      VARCHAR(12)      NULL,
    GhiChu    NVARCHAR(500)    NULL,
    NguoiSua  NVARCHAR(256)    NULL,
    NgaySua   DATETIME         NULL,
    CONSTRAINT PK_TC_TAMUNG_DONG PRIMARY KEY (Loai, ChiTietId)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TC_TAMUNG_DONG_PHIEU')
    CREATE INDEX IX_TC_TAMUNG_DONG_PHIEU ON dbo.TC_TAMUNG_DONG (Loai, PhieuId);
GO
IF OBJECT_ID('dbo.TC_TAMUNG_DONG_LS') IS NULL
CREATE TABLE dbo.TC_TAMUNG_DONG_LS (
    Id        BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_TC_TAMUNG_DONG_LS PRIMARY KEY,
    Loai      CHAR(2)          NOT NULL,
    ChiTietId UNIQUEIDENTIFIER NOT NULL,
    PhieuId   UNIQUEIDENTIFIER NOT NULL,
    TruocJson NVARCHAR(1000)   NULL,
    SauJson   NVARCHAR(1000)   NULL,
    Nguoi     NVARCHAR(256)    NULL,
    Ngay      DATETIME         NOT NULL CONSTRAINT DF_TC_TAMUNG_DONG_LS DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TC_TAMUNG_DONG_LS')
    CREATE INDEX IX_TC_TAMUNG_DONG_LS ON dbo.TC_TAMUNG_DONG_LS (Loai, PhieuId, Ngay DESC);
GO

CREATE OR ALTER PROCEDURE dbo.sp_TC_TamUng
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0) THROW 52341, N'Vui lòng đăng nhập.', 1;
    IF ISJSON(ISNULL(@iJson, N'{}')) = 0 THROW 52342, N'Dữ liệu gửi lên không hợp lệ.', 1;
    SET @iJson = ISNULL(@iJson, N'{}');
    DECLARE @lenh VARCHAR(20) = LOWER(LTRIM(RTRIM(ISNULL(@iLenh, ''))));
    DECLARE @id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER);
    DECLARE @duAn UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER);
    DECLARE @KM TABLE (Ma VARCHAR(12) PRIMARY KEY, Ten NVARCHAR(100), Nhom VARCHAR(4), TT INT);
    INSERT @KM VALUES ('THUENGOAI', N'Thuê ngoài', 'TK', 1), ('VATTU', N'Vật tư / thiết bị', 'TK', 2), ('NHANCONG', N'Nhân công', 'TK', 3),
                      ('KHAC_TK', N'Triển khai khác', 'TK', 4), ('XT_A', N'Xúc tiến · tư vấn / môi giới', 'XT', 5),
                      ('XT_B', N'Xúc tiến · kênh / đại lý / thưởng doanh số', 'XT', 6), ('VH', N'Vận hành, công tác & quản lý', 'VH', 7);

    /* ================= TU-B: thanh toán tạm ứng (Loai 'TT') =================
       tt-tong {Id?, TamUngId?}  tạm ứng gốc: số đã tạm ứng, các lần thanh toán đã duyệt (trừ phiếu đang mở), còn lại, dòng đề nghị gốc
       tt-dong {Id}             dòng thanh toán + khoản mục / TK (mặc định kế thừa dòng tạm ứng gốc cùng nội dung; TK Nợ theo khoản mục 154 / 642, Có 141)
                                + định khoản đề nghị (chi phí – 141, hoàn trả 111 – 141, chi bổ sung 141 – 111 theo cột Thừa / Bổ sung sẵn có) + tiến độ xử lý
       tt-luu  {Id, Dong:[…]}   như luu-dong cho dòng thanh toán · tt-ls {Id} */
    IF @lenh LIKE 'tt-%'
    BEGIN
        DECLARE @tu UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.TamUngId') AS UNIQUEIDENTIFIER);
        IF @id IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYTHANHTOANTAMUNG WHERE Id = @id AND ISNULL(isDeleted, 0) = 0)
                THROW 52343, N'Không tìm thấy phiếu thanh toán tạm ứng (hoặc bạn không xem được đơn vị của phiếu này).', 1;
            IF @tu IS NULL SELECT @tu = TamUngId FROM dbo.DM_QUANLYTHANHTOANTAMUNG WHERE Id = @id;
        END
        DECLARE @TKNoKM TABLE (Ma VARCHAR(12) PRIMARY KEY, TK VARCHAR(12));
        INSERT @TKNoKM VALUES ('THUENGOAI', '154'), ('VATTU', '154'), ('NHANCONG', '154'), ('KHAC_TK', '154'), ('XT_A', '642'), ('XT_B', '642'), ('VH', '642');

        IF @lenh = 'tt-tong'
        BEGIN
            IF @tu IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYTAMUNG WHERE Id = @tu AND ISNULL(isDeleted, 0) = 0)
            BEGIN SELECT (SELECT CoTamUng = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
            SELECT (SELECT CoTamUng = 1, TamUngId = CAST(t.Id AS VARCHAR(36)), t.SoTamUng, Ngay = CONVERT(VARCHAR(10), COALESCE(t.NgayTamUng, t.NgayTao), 120), t.NguoiYeuCau, t.LyDo,
                       SoTien = ISNULL(t.SoTienTamUng, 0), IsDuyet = ISNULL(t.IsDuyet, 0), TrangThaiChiId = ISNULL(t.TrangThaiChiId, 0),
                       DuAnId = CAST(t.DuAnId AS VARCHAR(36)), d.MaDuAn, d.TenDuAn,
                       DaThanhToanKhac = ISNULL((SELECT SUM(ISNULL(p.SoTienThanhToanTamUng, 0)) FROM dbo.DM_QUANLYTHANHTOANTAMUNG p
                                                 WHERE p.TamUngId = t.Id AND ISNULL(p.isDeleted, 0) = 0 AND ISNULL(p.IsDuyet, 0) = 1 AND p.Id <> ISNULL(@id, '00000000-0000-0000-0000-000000000000')), 0),
                       LanThanhToan = JSON_QUERY(ISNULL((SELECT Id = CAST(p.Id AS VARCHAR(36)), p.SoThanhToanTamUng, Ngay = CONVERT(VARCHAR(10), COALESCE(p.NgayThanhToanTamUng, p.NgayTao), 120),
                                                                SoTien = ISNULL(p.SoTienThanhToanTamUng, 0), IsDuyet = ISNULL(p.IsDuyet, 0), LaPhieuNay = CASE WHEN p.Id = @id THEN 1 ELSE 0 END
                                                         FROM dbo.DM_QUANLYTHANHTOANTAMUNG p WHERE p.TamUngId = t.Id AND ISNULL(p.isDeleted, 0) = 0 ORDER BY p.NgayTao FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')),
                       DongTamUng = JSON_QUERY(ISNULL((SELECT c.NoiDung, ThanhTien = ISNULL(c.ThanhTien, 0), x.KhoanMuc, KhoanTen = k.Ten
                                                       FROM dbo.DM_QUANLYTAMUNG_CHITIET c LEFT JOIN dbo.TC_TAMUNG_DONG x ON x.Loai = 'TU' AND x.ChiTietId = c.Id LEFT JOIN @KM k ON k.Ma = x.KhoanMuc
                                                       WHERE c.QuanLyTamUngId = t.Id ORDER BY c.NgayTao, c.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]'))
                    FROM dbo.DM_QUANLYTAMUNG t LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnId WHERE t.Id = @tu
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
            RETURN;
        END
        IF @id IS NULL THROW 52342, N'Thiếu phiếu thanh toán tạm ứng.', 1;

        IF @lenh = 'tt-luu'
        BEGIN
            DECLARE @DT TABLE (ChiTietId UNIQUEIDENTIFIER PRIMARY KEY, KhoanMuc VARCHAR(12), TKNo VARCHAR(12), TKCo VARCHAR(12), GhiChu NVARCHAR(500));
            INSERT @DT
            SELECT TRY_CAST(ChiTietId AS UNIQUEIDENTIFIER), NULLIF(LTRIM(RTRIM(KhoanMuc)), ''), NULLIF(LTRIM(RTRIM(TKNo)), ''), NULLIF(LTRIM(RTRIM(TKCo)), ''), NULLIF(LTRIM(RTRIM(GhiChu)), N'')
            FROM OPENJSON(@iJson, '$.Dong') WITH (ChiTietId VARCHAR(40), KhoanMuc VARCHAR(20), TKNo VARCHAR(20), TKCo VARCHAR(20), GhiChu NVARCHAR(500))
            WHERE TRY_CAST(ChiTietId AS UNIQUEIDENTIFIER) IS NOT NULL;
            IF EXISTS (SELECT 1 FROM @DT d WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYTHANHTOANTAMUNG_CHITIET c WHERE c.Id = d.ChiTietId AND c.QuanLyThanhToanTamUngId = @id AND ISNULL(c.IsDeleted, 0) = 0))
                THROW 52344, N'Có dòng không thuộc phiếu thanh toán này — tải lại trang rồi thử lại.', 1;
            IF EXISTS (SELECT 1 FROM @DT WHERE KhoanMuc IS NOT NULL AND KhoanMuc NOT IN (SELECT Ma FROM @KM)) THROW 52345, N'Khoản mục chi phí không hợp lệ.', 1;
            IF EXISTS (SELECT 1 FROM @DT WHERE TKNo LIKE '%[^0-9]%' OR TKCo LIKE '%[^0-9]%') THROW 52345, N'Tài khoản Nợ / Có chỉ gồm chữ số (vd 154, 642, 141).', 1;
            BEGIN TRAN;
            INSERT dbo.TC_TAMUNG_DONG_LS (Loai, ChiTietId, PhieuId, TruocJson, SauJson, Nguoi)
            SELECT 'TT', d.ChiTietId, @id, (SELECT o.KhoanMuc, o.TKNo, o.TKCo, o.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   (SELECT d.KhoanMuc, d.TKNo, d.TKCo, d.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @u
            FROM @DT d LEFT JOIN dbo.TC_TAMUNG_DONG o ON o.Loai = 'TT' AND o.ChiTietId = d.ChiTietId
            WHERE o.ChiTietId IS NULL OR ISNULL(o.KhoanMuc, '') <> ISNULL(d.KhoanMuc, '') OR ISNULL(o.TKNo, '') <> ISNULL(d.TKNo, '')
               OR ISNULL(o.TKCo, '') <> ISNULL(d.TKCo, '') OR ISNULL(o.GhiChu, N'') <> ISNULL(d.GhiChu, N'');
            MERGE dbo.TC_TAMUNG_DONG AS t USING (SELECT * FROM @DT) AS s ON t.Loai = 'TT' AND t.ChiTietId = s.ChiTietId
            WHEN MATCHED AND (ISNULL(t.KhoanMuc, '') <> ISNULL(s.KhoanMuc, '') OR ISNULL(t.TKNo, '') <> ISNULL(s.TKNo, '') OR ISNULL(t.TKCo, '') <> ISNULL(s.TKCo, '') OR ISNULL(t.GhiChu, N'') <> ISNULL(s.GhiChu, N''))
                THEN UPDATE SET KhoanMuc = s.KhoanMuc, TKNo = s.TKNo, TKCo = s.TKCo, GhiChu = s.GhiChu, NguoiSua = @u, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (Loai, ChiTietId, PhieuId, KhoanMuc, TKNo, TKCo, GhiChu, NguoiSua, NgaySua) VALUES ('TT', s.ChiTietId, @id, s.KhoanMuc, s.TKNo, s.TKCo, s.GhiChu, @u, GETDATE());
            COMMIT;
            SET @lenh = 'tt-dong';
        END

        IF @lenh = 'tt-ls'
        BEGIN
            SELECT (SELECT Ds = JSON_QUERY(ISNULL((
                        SELECT TOP 100 l.Nguoi, Ngay = CONVERT(VARCHAR(16), l.Ngay, 120), NoiDung = LEFT(c.NoiDung, 200), l.TruocJson, l.SauJson
                        FROM dbo.TC_TAMUNG_DONG_LS l LEFT JOIN dbo.DM_QUANLYTHANHTOANTAMUNG_CHITIET c ON c.Id = l.ChiTietId
                        WHERE l.Loai = 'TT' AND l.PhieuId = @id ORDER BY l.Ngay DESC, l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]'))
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        IF @lenh <> 'tt-dong' THROW 52342, N'Lệnh không hợp lệ.', 1;

        /* dòng thanh toán: khoản mục kế thừa dòng tạm ứng gốc cùng nội dung khi chưa lưu */
        SELECT c.Id, c.NoiDung, c.DonViTinh, c.SoLan, c.DonGia, ThanhTien = ISNULL(c.ThanhTien, 0), c.NgayTao,
               KhoanMuc = COALESCE(x.KhoanMuc, g.KhoanMuc), DaLuu = CASE WHEN x.ChiTietId IS NULL THEN 0 ELSE 1 END, x.TKNo, x.TKCo, x.GhiChu, x.NguoiSua, x.NgaySua,
               DaTamUng = g.ThanhTien
        INTO #TT
        FROM dbo.DM_QUANLYTHANHTOANTAMUNG_CHITIET c
        LEFT JOIN dbo.TC_TAMUNG_DONG x ON x.Loai = 'TT' AND x.ChiTietId = c.Id
        OUTER APPLY (SELECT TOP 1 gx.KhoanMuc, gc.ThanhTien FROM dbo.DM_QUANLYTAMUNG_CHITIET gc LEFT JOIN dbo.TC_TAMUNG_DONG gx ON gx.Loai = 'TU' AND gx.ChiTietId = gc.Id
                     WHERE gc.QuanLyTamUngId = @tu AND LTRIM(RTRIM(gc.NoiDung)) = LTRIM(RTRIM(c.NoiDung)) ORDER BY gc.NgayTao) g
        WHERE c.QuanLyThanhToanTamUngId = @id AND ISNULL(c.IsDeleted, 0) = 0;
        UPDATE t SET TKNo = COALESCE(t.TKNo, k.TK, '154'), TKCo = COALESCE(t.TKCo, '141') FROM #TT t LEFT JOIN @TKNoKM k ON k.Ma = t.KhoanMuc;

        SELECT (SELECT Id = CAST(p.Id AS VARCHAR(36)), p.SoThanhToanTamUng, TamUngId = CAST(p.TamUngId AS VARCHAR(36)),
                   SoTien = ISNULL(p.SoTienThanhToanTamUng, 0), TamUngKyTruoc = ISNULL(p.SoTienTamUngKyTruoc, 0),
                   Thua = ISNULL(p.SoTienThanhToanTamUngThua, 0), BoSung = COALESCE(NULLIF(p.SoTienThanhToanTamUngDeNghi, 0), p.SoTienThanhToanTamUngBoXung, 0),
                   IsDuyet = ISNULL(p.IsDuyet, 0), TrangThaiThuHoiId = ISNULL(p.TrangThaiThuHoiId, 0),
                   DanhMucKhoan = JSON_QUERY((SELECT Ma, Ten, Nhom FROM @KM ORDER BY TT FOR JSON PATH)),
                   Dong = JSON_QUERY(ISNULL((SELECT ChiTietId = CAST(t.Id AS VARCHAR(36)), t.NoiDung, t.DonViTinh, SoLuong = t.SoLan, t.DonGia, t.ThanhTien, t.DaTamUng,
                                                    t.KhoanMuc, KhoanTen = k.Ten, t.TKNo, t.TKCo, GhiChuKT = t.GhiChu, t.DaLuu, t.NguoiSua, NgaySua = CONVERT(VARCHAR(16), t.NgaySua, 120)
                                             FROM #TT t LEFT JOIN @KM k ON k.Ma = t.KhoanMuc ORDER BY t.NgayTao, t.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')),
                   TienDo = JSON_QUERY(ISNULL((
                        SELECT TOP 30 l.Action, Ngay = CONVERT(VARCHAR(16), l.NgayTao, 120), l.LyDoTraVe,
                               NguoiLam = (SELECT TOP 1 COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), a.Ten, a.UserName) FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId WHERE a.Id = l.NguoiThaoTacId),
                               NguoiNhan = (SELECT TOP 1 COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), a.Ten, a.UserName) FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId WHERE a.Id = l.NguoiNhanId)
                        FROM dbo.DM_QUANLYTHANHTOANTAMUNG_LICHSU l WHERE l.QuanLyThanhToanTamUngId = p.Id ORDER BY l.NgayTao FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]'))
                FROM dbo.DM_QUANLYTHANHTOANTAMUNG p WHERE p.Id = @id
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END

    IF @id IS NOT NULL AND @lenh IN ('dong', 'luu-dong', 'ls', 'tong')
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYTAMUNG WHERE Id = @id AND ISNULL(isDeleted, 0) = 0)
            THROW 52343, N'Không tìm thấy đề nghị tạm ứng (hoặc bạn không xem được đơn vị của phiếu này).', 1;
        IF @duAn IS NULL SELECT @duAn = NULLIF(DuAnId, '00000000-0000-0000-0000-000000000000') FROM dbo.DM_QUANLYTAMUNG WHERE Id = @id;
    END

    /* ================= tong ================= */
    IF @lenh = 'tong'
    BEGIN
        IF @duAn IS NULL
        BEGIN
            SELECT (SELECT CoDuAn = 0, DanhMucKhoan = JSON_QUERY((SELECT Ma, Ten, Nhom FROM @KM ORDER BY TT FOR JSON PATH)) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        DECLARE @kh DECIMAL(18, 0) = (SELECT TOP 1 x.TongChiPhiKeHoach FROM dbo.DUAN_KEHOACH_CHIPHI x
                                      WHERE x.DuAnId = @duAn AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY ISNULL(x.PhienBan, 0) DESC, ISNULL(x.NgaySua, x.NgayTao) DESC);
        CREATE TABLE #T (Id UNIQUEIDENTIFIER PRIMARY KEY, So NVARCHAR(100), Ngay DATETIME, NguoiYeuCau NVARCHAR(500), LyDo NVARCHAR(MAX),
                         SoTien DECIMAL(18, 0), IsDuyet BIT, TrangThaiChiId INT, DaTT DECIMAL(18, 0), SoPhieuTT INT);
        INSERT #T (Id, So, Ngay, NguoiYeuCau, LyDo, SoTien, IsDuyet, TrangThaiChiId)
        SELECT t.Id, t.SoTamUng, COALESCE(t.NgayTamUng, t.NgayTao), t.NguoiYeuCau, t.LyDo, ISNULL(t.SoTienTamUng, 0), ISNULL(t.IsDuyet, 0), ISNULL(t.TrangThaiChiId, 0)
        FROM dbo.DM_QUANLYTAMUNG t WHERE t.DuAnId = @duAn AND ISNULL(t.isDeleted, 0) = 0;
        UPDATE x SET DaTT = ISNULL(s.Tien, 0), SoPhieuTT = ISNULL(s.SoPhieu, 0)
        FROM #T x OUTER APPLY (SELECT SUM(ISNULL(p.SoTienThanhToanTamUng, 0)) Tien, COUNT(*) SoPhieu FROM dbo.DM_QUANLYTHANHTOANTAMUNG p
                               WHERE p.TamUngId = x.Id AND ISNULL(p.isDeleted, 0) = 0 AND ISNULL(p.IsDuyet, 0) = 1) s;
        SELECT (SELECT CoDuAn = 1, DuAnId = CAST(d.Id AS VARCHAR(36)), d.MaDuAn, d.TenDuAn,
                   KeHoachChiPhi = @kh,
                   DaDeNghi = (SELECT SUM(SoTien) FROM #T),
                   DaDuyet = (SELECT SUM(SoTien) FROM #T WHERE IsDuyet = 1),
                   DaChi = (SELECT SUM(SoTien) FROM #T WHERE IsDuyet = 1 AND TrangThaiChiId = 1),
                   DaThanhToan = (SELECT SUM(DaTT) FROM #T),
                   ConTreo = (SELECT SUM(CASE WHEN SoTien > DaTT THEN SoTien - DaTT ELSE 0 END) FROM #T WHERE IsDuyet = 1),
                   SoTreoQuaHan = (SELECT COUNT(*) FROM #T WHERE IsDuyet = 1 AND SoTien > DaTT AND Ngay < DATEADD(DAY, -30, GETDATE())),
                   DanhMucKhoan = JSON_QUERY((SELECT Ma, Ten, Nhom FROM @KM ORDER BY TT FOR JSON PATH)),
                   Ds = JSON_QUERY(ISNULL((SELECT TOP 40 Id = CAST(Id AS VARCHAR(36)), So, Ngay = CONVERT(VARCHAR(10), Ngay, 120), NguoiYeuCau, LyDo = LEFT(LyDo, 200),
                                                  SoTien, IsDuyet, TrangThaiChiId, DaTT, SoPhieuTT, LaPhieuNay = CASE WHEN Id = @id THEN 1 ELSE 0 END
                                           FROM #T ORDER BY Ngay DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]'))
                FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @duAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END

    IF @id IS NULL THROW 52342, N'Thiếu phiếu tạm ứng.', 1;

    /* ================= luu-dong ================= */
    IF @lenh = 'luu-dong'
    BEGIN
        DECLARE @D TABLE (ChiTietId UNIQUEIDENTIFIER PRIMARY KEY, KhoanMuc VARCHAR(12), TKNo VARCHAR(12), TKCo VARCHAR(12), GhiChu NVARCHAR(500));
        INSERT @D
        SELECT TRY_CAST(ChiTietId AS UNIQUEIDENTIFIER), NULLIF(LTRIM(RTRIM(KhoanMuc)), ''), NULLIF(LTRIM(RTRIM(TKNo)), ''), NULLIF(LTRIM(RTRIM(TKCo)), ''), NULLIF(LTRIM(RTRIM(GhiChu)), N'')
        FROM OPENJSON(@iJson, '$.Dong') WITH (ChiTietId VARCHAR(40), KhoanMuc VARCHAR(20), TKNo VARCHAR(20), TKCo VARCHAR(20), GhiChu NVARCHAR(500))
        WHERE TRY_CAST(ChiTietId AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF EXISTS (SELECT 1 FROM @D d WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYTAMUNG_CHITIET c WHERE c.Id = d.ChiTietId AND c.QuanLyTamUngId = @id))
            THROW 52344, N'Có dòng không thuộc phiếu tạm ứng này — tải lại trang rồi thử lại.', 1;
        IF EXISTS (SELECT 1 FROM @D WHERE KhoanMuc IS NOT NULL AND KhoanMuc NOT IN (SELECT Ma FROM @KM))
            THROW 52345, N'Khoản mục chi phí không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM @D WHERE TKNo LIKE '%[^0-9]%' OR TKCo LIKE '%[^0-9]%')
            THROW 52345, N'Tài khoản Nợ / Có chỉ gồm chữ số (vd 141, 1111, 112).', 1;
        BEGIN TRAN;
        INSERT dbo.TC_TAMUNG_DONG_LS (Loai, ChiTietId, PhieuId, TruocJson, SauJson, Nguoi)
        SELECT 'TU', d.ChiTietId, @id,
               (SELECT o.KhoanMuc, o.TKNo, o.TKCo, o.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT d.KhoanMuc, d.TKNo, d.TKCo, d.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @u
        FROM @D d LEFT JOIN dbo.TC_TAMUNG_DONG o ON o.Loai = 'TU' AND o.ChiTietId = d.ChiTietId
        WHERE ISNULL(o.KhoanMuc, '') <> ISNULL(d.KhoanMuc, '') OR ISNULL(o.TKNo, '') <> ISNULL(d.TKNo, '')
           OR ISNULL(o.TKCo, '') <> ISNULL(d.TKCo, '') OR ISNULL(o.GhiChu, N'') <> ISNULL(d.GhiChu, N'');
        MERGE dbo.TC_TAMUNG_DONG AS t
        USING (SELECT * FROM @D) AS s ON t.Loai = 'TU' AND t.ChiTietId = s.ChiTietId
        WHEN MATCHED AND (ISNULL(t.KhoanMuc, '') <> ISNULL(s.KhoanMuc, '') OR ISNULL(t.TKNo, '') <> ISNULL(s.TKNo, '')
                          OR ISNULL(t.TKCo, '') <> ISNULL(s.TKCo, '') OR ISNULL(t.GhiChu, N'') <> ISNULL(s.GhiChu, N''))
            THEN UPDATE SET KhoanMuc = s.KhoanMuc, TKNo = s.TKNo, TKCo = s.TKCo, GhiChu = s.GhiChu, NguoiSua = @u, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (Loai, ChiTietId, PhieuId, KhoanMuc, TKNo, TKCo, GhiChu, NguoiSua, NgaySua)
            VALUES ('TU', s.ChiTietId, @id, s.KhoanMuc, s.TKNo, s.TKCo, s.GhiChu, @u, GETDATE());
        COMMIT;
        SET @lenh = 'dong';
    END

    IF @lenh = 'ls'
    BEGIN
        SELECT (SELECT Ds = JSON_QUERY(ISNULL((
                    SELECT TOP 100 l.Nguoi, Ngay = CONVERT(VARCHAR(16), l.Ngay, 120), NoiDung = LEFT(c.NoiDung, 200), l.TruocJson, l.SauJson
                    FROM dbo.TC_TAMUNG_DONG_LS l LEFT JOIN dbo.DM_QUANLYTAMUNG_CHITIET c ON c.Id = l.ChiTietId
                    WHERE l.Loai = 'TU' AND l.PhieuId = @id ORDER BY l.Ngay DESC, l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @lenh <> 'dong' THROW 52342, N'Lệnh không hợp lệ.', 1;

    /* ================= dong ================= */
    SELECT (SELECT Id = CAST(t.Id AS VARCHAR(36)), t.SoTamUng, SoTien = ISNULL(t.SoTienTamUng, 0), IsDuyet = ISNULL(t.IsDuyet, 0), TrangThaiChiId = ISNULL(t.TrangThaiChiId, 0),
               DanhMucKhoan = JSON_QUERY((SELECT Ma, Ten, Nhom FROM @KM ORDER BY TT FOR JSON PATH)),
               Dong = JSON_QUERY(ISNULL((
                    SELECT ChiTietId = CAST(c.Id AS VARCHAR(36)), c.NoiDung, c.DonViTinh, c.SoLuong, c.DonGia, ThanhTien = ISNULL(c.ThanhTien, 0),
                           x.KhoanMuc, KhoanTen = k.Ten, TKNo = ISNULL(x.TKNo, '141'), TKCo = ISNULL(x.TKCo, '111'), GhiChuKT = x.GhiChu,
                           DaLuu = CASE WHEN x.ChiTietId IS NULL THEN 0 ELSE 1 END, x.NguoiSua, NgaySua = CONVERT(VARCHAR(16), x.NgaySua, 120)
                    FROM dbo.DM_QUANLYTAMUNG_CHITIET c
                    LEFT JOIN dbo.TC_TAMUNG_DONG x ON x.Loai = 'TU' AND x.ChiTietId = c.Id
                    LEFT JOIN @KM k ON k.Ma = x.KhoanMuc
                    WHERE c.QuanLyTamUngId = t.Id ORDER BY c.NgayTao, c.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')),
               DinhKhoan = JSON_QUERY(ISNULL((
                    SELECT TKNo, TKCo, SoTien = SUM(ThanhTien) FROM (
                        SELECT TKNo = ISNULL(x.TKNo, '141'), TKCo = ISNULL(x.TKCo, '111'), ThanhTien = ISNULL(c.ThanhTien, 0)
                        FROM dbo.DM_QUANLYTAMUNG_CHITIET c LEFT JOIN dbo.TC_TAMUNG_DONG x ON x.Loai = 'TU' AND x.ChiTietId = c.Id
                        WHERE c.QuanLyTamUngId = t.Id) z GROUP BY TKNo, TKCo ORDER BY TKNo, TKCo FOR JSON PATH), N'[]')),
               TienDo = JSON_QUERY(ISNULL((
                    SELECT TOP 30 l.Action, Ngay = CONVERT(VARCHAR(16), l.NgayTao, 120), l.LyDoTraVe,
                           NguoiLam = (SELECT TOP 1 COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), a.Ten, a.UserName) FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId WHERE a.Id = l.NguoiThaoTacId),
                           NguoiNhan = (SELECT TOP 1 COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), a.Ten, a.UserName) FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId WHERE a.Id = l.NguoiNhanId)
                    FROM dbo.DM_QUANLYTAMUNG_LICHSU l WHERE l.QuanLyTamUngId = t.Id ORDER BY l.NgayTao FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]'))
            FROM dbo.DM_QUANLYTAMUNG t WHERE t.Id = @id
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO
/* ===== PHỤC HỒI =====
DROP PROCEDURE IF EXISTS dbo.sp_TC_TamUng;
-- DROP TABLE dbo.TC_TAMUNG_DONG_LS; DROP TABLE dbo.TC_TAMUNG_DONG;
*/
