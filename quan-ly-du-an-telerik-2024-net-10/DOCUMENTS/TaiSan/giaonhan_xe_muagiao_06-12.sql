/* =====================================================================================================
   TÀI SẢN — GIAO NHẬN XE + GIẤY TỜ CÓ HẠN · MUA & GIAO THIẾT BỊ THEO DỰ ÁN (06/12/2026)
   Nguồn: Google Sheet vận hành (sheet «giao XE oto», «mua ts») — DOCUMENTS/RaSoat_LuongGoogleSheet_06-12.md mục 3, 4.
   - TS_XE_GIAONHAN : sổ giao / trả xe (giờ giao, người nhận, mục đích, thành phần, tình trạng, giấy tờ đã kiểm, GPLX, km, chi phí phát sinh).
   - TS_XE_GIAYTO   : giấy tờ theo xe có hạn (đăng ký/bank, đăng kiểm, bảo hiểm TNDS, lưu hành, bảo dưỡng) — mỗi lần gia hạn 1 dòng (giữ lịch sử);
                      tệp scan qua kho chung KT_DINHKEM (RefType XEGT, RefId = TS_XE_GIAYTO.Id); biên bản giao xe RefType XEGN.
                      Lưu ĐĂNG KIỂM / BẢO DƯỠNG → tự đồng bộ DM_QUANLYXE.HanDangKiem / HanBaoDuong (một nguồn hạn cho danh mục xe).
   - TS_MUA_DONG / TS_MUA_PHANBO : dòng mua (hoá đơn, serial, đặc điểm, SL, tiền trước VAT, tổng TT, có/không hoá đơn, gắn tài sản sẵn có)
                      + các dòng giao (SL, người nhận, dự án, điểm thi công, thu hồi). Giao vượt SL mua → đánh dấu đỏ, KHÔNG chặn.
   - TS_GIAONHAN_LS : lịch sử thao tác (ai / khi / nội dung) cho cả 4 bảng.
   SP cổng JSON dbo.sp_TS_GIAONHAN @iLenh, @iJson, @iNguoi — BE api/thongtintaisan/gn-doc|gn-ghi|gn-xoa/{lệnh}
   (quyền màn «Thông tin tài sản»: Xem / Cập nhật / Xoá, không tạo quyền mới).
   Idempotent (IF NOT EXISTS / CREATE OR ALTER). Không trigger. Chỉ GHI thêm DM_QUANLYXE 2 cột hạn (bảng EF, không trigger).
   Đã chạy: DEV 06/12/2026, PROD 06/12/2026 (chủ dự án «Chạy lên PROD»; md5 OBJECT_DEFINITION DEV = PROD).
   ===================================================================================================== */
IF OBJECT_ID('dbo.TS_XE_GIAONHAN') IS NULL
CREATE TABLE dbo.TS_XE_GIAONHAN (
    Id              UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TS_XE_GIAONHAN PRIMARY KEY CONSTRAINT DF_TS_XE_GIAONHAN_Id DEFAULT (NEWID()),
    XeId            UNIQUEIDENTIFIER NOT NULL,           -- DM_QUANLYXE.Id
    NgayGiao        DATETIME NOT NULL,
    NguoiNhanId     UNIQUEIDENTIFIER NULL,               -- TAIKHOAN.Id
    NguoiNhanTen    NVARCHAR(200) NULL,
    DuAnId          UNIQUEIDENTIFIER NULL,
    MucDich         NVARCHAR(500) NULL,
    ThanhPhan       NVARCHAR(500) NULL,
    TinhTrangGiao   NVARCHAR(300) NULL,
    GiayToDaKiem    VARCHAR(100) NULL,                   -- CSV mã giấy tờ đã kiểm khi giao: DANGKY,DANGKIEM,BAOHIEM,LUUHANH,BAODUONG
    CoGPLX          BIT NOT NULL CONSTRAINT DF_TS_XE_GIAONHAN_GPLX DEFAULT (0),
    SoKmGiao        INT NULL,
    NgayTra         DATETIME NULL,
    TinhTrangTra    NVARCHAR(300) NULL,
    SoKmTra         INT NULL,
    ChiPhiPhatSinh  DECIMAL(18,0) NULL,
    GhiChu          NVARCHAR(1000) NULL,
    TrangThai       TINYINT NOT NULL CONSTRAINT DF_TS_XE_GIAONHAN_TT DEFAULT (1),   -- 1 đang giao · 2 đã trả
    NguoiTao        NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL CONSTRAINT DF_TS_XE_GIAONHAN_NT DEFAULT (GETDATE()),
    NguoiSua        NVARCHAR(100) NULL, NgaySua DATETIME NULL,
    IsDeleted       BIT NOT NULL CONSTRAINT DF_TS_XE_GIAONHAN_XD DEFAULT (0)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TS_XE_GIAONHAN_Xe')
    CREATE INDEX IX_TS_XE_GIAONHAN_Xe ON dbo.TS_XE_GIAONHAN (XeId, NgayGiao DESC);
GO
IF OBJECT_ID('dbo.TS_XE_GIAYTO') IS NULL
CREATE TABLE dbo.TS_XE_GIAYTO (
    Id        UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TS_XE_GIAYTO PRIMARY KEY CONSTRAINT DF_TS_XE_GIAYTO_Id DEFAULT (NEWID()),
    XeId      UNIQUEIDENTIFIER NOT NULL,
    Loai      VARCHAR(20) NOT NULL,                      -- DANGKY | DANGKIEM | BAOHIEM | LUUHANH | BAODUONG
    SoGiayTo  NVARCHAR(100) NULL,
    NgayCap   DATE NULL,
    HanDen    DATE NULL,
    GhiChu    NVARCHAR(500) NULL,
    NguoiTao  NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL CONSTRAINT DF_TS_XE_GIAYTO_NT DEFAULT (GETDATE()),
    NguoiSua  NVARCHAR(100) NULL, NgaySua DATETIME NULL,
    IsDeleted BIT NOT NULL CONSTRAINT DF_TS_XE_GIAYTO_XD DEFAULT (0)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TS_XE_GIAYTO_Xe')
    CREATE INDEX IX_TS_XE_GIAYTO_Xe ON dbo.TS_XE_GIAYTO (XeId, Loai, HanDen DESC);
GO
IF OBJECT_ID('dbo.TS_MUA_DONG') IS NULL
CREATE TABLE dbo.TS_MUA_DONG (
    Id            UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TS_MUA_DONG PRIMARY KEY CONSTRAINT DF_TS_MUA_DONG_Id DEFAULT (NEWID()),
    NgayHoaDon    DATE NULL,
    SoHoaDon      NVARCHAR(50) NULL,
    CoHoaDon      BIT NOT NULL CONSTRAINT DF_TS_MUA_DONG_HD DEFAULT (1),
    NhomThietBi   NVARCHAR(100) NULL,                    -- MÁY SCAN, LAPTOP, PC, PHẦN MỀM…
    TenThietBi    NVARCHAR(500) NOT NULL,
    SoSerial      NVARCHAR(500) NULL,
    DacDiem       NVARCHAR(300) NULL,
    SoLuongMua    DECIMAL(18,2) NOT NULL CONSTRAINT DF_TS_MUA_DONG_SL DEFAULT (1),
    TienTruocVAT  DECIMAL(18,0) NULL,
    TongThanhToan DECIMAL(18,0) NULL,
    NhaCungCap    NVARCHAR(300) NULL,
    TaiSanId      UNIQUEIDENTIFIER NULL,                 -- THONGTINTAISAN.Id (gắn tài sản sẵn có, không bắt buộc)
    GhiChu        NVARCHAR(1000) NULL,
    NguoiTao      NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL CONSTRAINT DF_TS_MUA_DONG_NT DEFAULT (GETDATE()),
    NguoiSua      NVARCHAR(100) NULL, NgaySua DATETIME NULL,
    IsDeleted     BIT NOT NULL CONSTRAINT DF_TS_MUA_DONG_XD DEFAULT (0)
);
GO
IF OBJECT_ID('dbo.TS_MUA_PHANBO') IS NULL
CREATE TABLE dbo.TS_MUA_PHANBO (
    Id           UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TS_MUA_PHANBO PRIMARY KEY CONSTRAINT DF_TS_MUA_PHANBO_Id DEFAULT (NEWID()),
    MuaId        UNIQUEIDENTIFIER NOT NULL,
    NgayGiao     DATE NULL,
    SoLuong      DECIMAL(18,2) NOT NULL,
    NguoiNhanId  UNIQUEIDENTIFIER NULL,                  -- TAIKHOAN.Id
    NguoiNhanTen NVARCHAR(200) NULL,
    DuAnId       UNIQUEIDENTIFIER NULL,
    DiemThiCong  NVARCHAR(300) NULL,
    GhiChu       NVARCHAR(500) NULL,
    TrangThai    TINYINT NOT NULL CONSTRAINT DF_TS_MUA_PHANBO_TT DEFAULT (1),   -- 1 đang giữ · 2 đã thu hồi
    NgayThuHoi   DATE NULL,
    NguoiTao     NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL CONSTRAINT DF_TS_MUA_PHANBO_NT DEFAULT (GETDATE()),
    NguoiSua     NVARCHAR(100) NULL, NgaySua DATETIME NULL,
    IsDeleted    BIT NOT NULL CONSTRAINT DF_TS_MUA_PHANBO_XD DEFAULT (0)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TS_MUA_PHANBO_Mua')
    CREATE INDEX IX_TS_MUA_PHANBO_Mua ON dbo.TS_MUA_PHANBO (MuaId) INCLUDE (SoLuong, DuAnId, TrangThai, IsDeleted);
GO
IF OBJECT_ID('dbo.TS_GIAONHAN_LS') IS NULL
CREATE TABLE dbo.TS_GIAONHAN_LS (
    Id       BIGINT IDENTITY(1,1) PRIMARY KEY,
    Bang     VARCHAR(20) NOT NULL,                       -- XE_GN | XE_GT | MUA | PHANBO
    RefId    UNIQUEIDENTIFIER NOT NULL,
    HanhDong VARCHAR(20) NOT NULL,                       -- THEM | SUA | TRA | THUHOI | XOA
    NoiDung  NVARCHAR(MAX) NULL,                         -- JSON bản trước khi đổi
    Nguoi    NVARCHAR(100) NULL,
    ThoiGian DATETIME NOT NULL CONSTRAINT DF_TS_GIAONHAN_LS_TG DEFAULT (GETDATE())
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TS_GIAONHAN_LS_Ref')
    CREATE INDEX IX_TS_GIAONHAN_LS_Ref ON dbo.TS_GIAONHAN_LS (RefId, ThoiGian DESC);
GO

CREATE OR ALTER PROCEDURE dbo.sp_TS_GIAONHAN
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = N'{}',
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF ISJSON(@iJson) <> 1 SET @iJson = N'{}';
    DECLARE @lenh VARCHAR(30) = LOWER(LTRIM(RTRIM(@iLenh)));
    DECLARE @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER);
    DECLARE @XeId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.XeId') AS UNIQUEIDENTIFIER);
    DECLARE @MuaId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.MuaId') AS UNIQUEIDENTIFIER);
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @old NVARCHAR(MAX);

    /* ---------------- DÙNG CHUNG: danh mục chọn ---------------- */
    IF @lenh = 'chon'
    BEGIN
        SELECT (SELECT
            Xe = (SELECT CAST(x.Id AS VARCHAR(36)) Id, x.TenXe, x.BienSoXe, x.ThongTinXe, x.HanDangKiem, x.HanBaoDuong
                  FROM dbo.DM_QUANLYXE x WHERE x.IsDeleted = 0 ORDER BY x.BienSoXe FOR JSON PATH, INCLUDE_NULL_VALUES),
            DuAn = (SELECT CAST(d.Id AS VARCHAR(36)) Id, d.MaDuAn, d.TenDuAn FROM dbo.DUAN_QUANLYDUAN d WHERE d.IsDeleted = 0
                    ORDER BY d.MaDuAn FOR JSON PATH),
            TaiKhoan = (SELECT CAST(t.Id AS VARCHAR(36)) Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen FROM dbo.TAIKHOAN t
                        WHERE t.IsDeleted = 0 AND ISNULL(t.IsActived, 1) = 1 ORDER BY t.Ten, t.HoLot FOR JSON PATH),
            TaiSan = (SELECT TOP 2000 CAST(s.Id AS VARCHAR(36)) Id, s.MaTaiSan, s.TenTaiSan FROM dbo.THONGTINTAISAN s WHERE s.IsDeleted = 0
                      ORDER BY s.NgayTao DESC FOR JSON PATH)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    /* ================= XE ================= */
    IF @lenh = 'xe-ds'      -- danh sách xe + tình trạng hiện tại + hạn giấy tờ gần nhất từng loại
    BEGIN
        SELECT (SELECT CAST(x.Id AS VARCHAR(36)) Id, x.TenXe, x.BienSoXe, x.ThongTinXe,
                   g.NgayGiao DangGiaoTu, g.NguoiNhanTen DangGiaoCho, g.MucDich DangMucDich, CAST(g.Id AS VARCHAR(36)) DangGiaoId,
                   GiayTo = (SELECT gt.Loai, MAX(gt.HanDen) HanDen, DATEDIFF(DAY, @HomNay, MAX(gt.HanDen)) ConNgay
                             FROM dbo.TS_XE_GIAYTO gt WHERE gt.XeId = x.Id AND gt.IsDeleted = 0 GROUP BY gt.Loai FOR JSON PATH),
                   x.HanDangKiem, x.HanBaoDuong
            FROM dbo.DM_QUANLYXE x
            OUTER APPLY (SELECT TOP 1 * FROM dbo.TS_XE_GIAONHAN n WHERE n.XeId = x.Id AND n.IsDeleted = 0 AND n.TrangThai = 1 ORDER BY n.NgayGiao DESC) g
            WHERE x.IsDeleted = 0 ORDER BY x.BienSoXe FOR JSON PATH, INCLUDE_NULL_VALUES) J;
        RETURN;
    END

    IF @lenh = 'gn-ds'      -- sổ giao nhận (lọc xe, từ ngày, đến ngày)
    BEGIN
        DECLARE @tu DATE = TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS DATE), @den DATE = TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS DATE);
        SELECT (SELECT TOP 1000 CAST(n.Id AS VARCHAR(36)) Id, CAST(n.XeId AS VARCHAR(36)) XeId, x.BienSoXe, x.TenXe, n.NgayGiao,
                   CAST(n.NguoiNhanId AS VARCHAR(36)) NguoiNhanId, n.NguoiNhanTen, CAST(n.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn,
                   n.MucDich, n.ThanhPhan, n.TinhTrangGiao, n.GiayToDaKiem, n.CoGPLX, n.SoKmGiao, n.NgayTra, n.TinhTrangTra, n.SoKmTra,
                   n.ChiPhiPhatSinh, n.GhiChu, n.TrangThai, n.NguoiTao, n.NgayTao,
                   SoTep = (SELECT COUNT(*) FROM dbo.KT_DINHKEM k WHERE k.RefType = 'XEGN' AND k.RefId = n.Id AND ISNULL(k.IsDeleted, 0) = 0)
            FROM dbo.TS_XE_GIAONHAN n
            JOIN dbo.DM_QUANLYXE x ON x.Id = n.XeId
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = n.DuAnId
            WHERE n.IsDeleted = 0 AND (@XeId IS NULL OR n.XeId = @XeId)
              AND (@tu IS NULL OR n.NgayGiao >= @tu) AND (@den IS NULL OR n.NgayGiao < DATEADD(DAY, 1, @den))
            ORDER BY n.NgayGiao DESC FOR JSON PATH, INCLUDE_NULL_VALUES) J;
        RETURN;
    END

    IF @lenh = 'gn-luu'     -- thêm / sửa phiếu giao (kể cả nhập trả)
    BEGIN
        IF @XeId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYXE WHERE Id = @XeId AND IsDeleted = 0) THROW 51601, N'Chưa chọn xe.', 1;
        DECLARE @NgayGiao DATETIME = TRY_CONVERT(DATETIME, CASE WHEN LEN(JSON_VALUE(@iJson, '$.NgayGiao')) = 16 THEN JSON_VALUE(@iJson, '$.NgayGiao') + ':00' ELSE JSON_VALUE(@iJson, '$.NgayGiao') END, 126);
        IF @NgayGiao IS NULL THROW 51602, N'Chưa nhập ngày giờ giao xe.', 1;
        DECLARE @NgayTra DATETIME = TRY_CONVERT(DATETIME, CASE WHEN LEN(JSON_VALUE(@iJson, '$.NgayTra')) = 16 THEN JSON_VALUE(@iJson, '$.NgayTra') + ':00' ELSE NULLIF(JSON_VALUE(@iJson, '$.NgayTra'), '') END, 126);
        IF @NgayTra IS NOT NULL AND @NgayTra < @NgayGiao THROW 51603, N'Ngày trả xe phải sau ngày giao.', 1;
        DECLARE @gplx BIT = CASE WHEN JSON_VALUE(@iJson, '$.CoGPLX') IN ('true', '1') THEN 1 ELSE 0 END;
        IF @gplx = 0 THROW 51604, N'Xe chỉ được bàn giao cho người có giấy phép lái xe hợp lệ — hãy xác nhận GPLX của người nhận.', 1;
        -- xe đang giao cho người khác (chưa trả) → không giao chồng
        IF @NgayTra IS NULL AND EXISTS (SELECT 1 FROM dbo.TS_XE_GIAONHAN WHERE XeId = @XeId AND TrangThai = 1 AND IsDeleted = 0 AND (@Id IS NULL OR Id <> @Id))
            THROW 51605, N'Xe đang được giao, chưa nhận trả — hãy nhập trả xe ở lượt giao trước.', 1;
        DECLARE @NguoiNhanId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.NguoiNhanId') AS UNIQUEIDENTIFIER);
        DECLARE @NguoiNhanTen NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.NguoiNhanTen'))), '');
        IF @NguoiNhanId IS NOT NULL AND @NguoiNhanTen IS NULL
            SELECT @NguoiNhanTen = LTRIM(CONCAT(HoLot, N' ', Ten, N' (', UserName, N')')) FROM dbo.TAIKHOAN WHERE Id = @NguoiNhanId;
        IF @NguoiNhanTen IS NULL THROW 51606, N'Chưa chọn người nhận xe.', 1;
        BEGIN TRAN;
        IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.TS_XE_GIAONHAN WHERE Id = @Id)
        BEGIN
            SET @Id = ISNULL(@Id, NEWID());
            INSERT dbo.TS_XE_GIAONHAN (Id, XeId, NgayGiao, NguoiNhanId, NguoiNhanTen, NguoiTao) VALUES (@Id, @XeId, @NgayGiao, @NguoiNhanId, @NguoiNhanTen, @iNguoi);
            INSERT dbo.TS_GIAONHAN_LS (Bang, RefId, HanhDong, Nguoi) VALUES ('XE_GN', @Id, 'THEM', @iNguoi);
        END
        ELSE
        BEGIN
            SET @old = (SELECT * FROM dbo.TS_XE_GIAONHAN WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.TS_GIAONHAN_LS (Bang, RefId, HanhDong, NoiDung, Nguoi) VALUES ('XE_GN', @Id, CASE WHEN @NgayTra IS NOT NULL AND JSON_VALUE(@old, '$.NgayTra') IS NULL THEN 'TRA' ELSE 'SUA' END, @old, @iNguoi);
        END
        UPDATE dbo.TS_XE_GIAONHAN SET XeId = @XeId, NgayGiao = @NgayGiao, NguoiNhanId = @NguoiNhanId, NguoiNhanTen = @NguoiNhanTen,
            DuAnId = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER),
            MucDich = JSON_VALUE(@iJson, '$.MucDich'), ThanhPhan = JSON_VALUE(@iJson, '$.ThanhPhan'), TinhTrangGiao = JSON_VALUE(@iJson, '$.TinhTrangGiao'),
            GiayToDaKiem = LEFT(JSON_VALUE(@iJson, '$.GiayToDaKiem'), 100), CoGPLX = @gplx,
            SoKmGiao = TRY_CAST(JSON_VALUE(@iJson, '$.SoKmGiao') AS INT), NgayTra = @NgayTra, TinhTrangTra = JSON_VALUE(@iJson, '$.TinhTrangTra'),
            SoKmTra = TRY_CAST(JSON_VALUE(@iJson, '$.SoKmTra') AS INT), ChiPhiPhatSinh = TRY_CAST(JSON_VALUE(@iJson, '$.ChiPhiPhatSinh') AS DECIMAL(18,0)),
            GhiChu = JSON_VALUE(@iJson, '$.GhiChu'), TrangThai = CASE WHEN @NgayTra IS NULL THEN 1 ELSE 2 END,
            NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHERE Id = @Id;
        -- đồng bộ lượt đi/về hiện tại vào danh mục xe
        UPDATE dbo.DM_QUANLYXE SET ThoiGianDi = @NgayGiao, ThoiGianVe = @NgayTra, NgaySua = GETDATE(), NguoiSua = @iNguoi
        WHERE Id = @XeId AND NOT EXISTS (SELECT 1 FROM dbo.TS_XE_GIAONHAN n WHERE n.XeId = @XeId AND n.IsDeleted = 0 AND n.NgayGiao > @NgayGiao);
        COMMIT;
        SELECT (SELECT CAST(@Id AS VARCHAR(36)) Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'gn-xoa'
    BEGIN
        SET @old = (SELECT * FROM dbo.TS_XE_GIAONHAN WHERE Id = @Id AND IsDeleted = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @old IS NULL THROW 51607, N'Không tìm thấy phiếu giao xe.', 1;
        UPDATE dbo.TS_XE_GIAONHAN SET IsDeleted = 1, NguoiSua = @iNguoi, NgaySua = GETDATE() WHERE Id = @Id;
        INSERT dbo.TS_GIAONHAN_LS (Bang, RefId, HanhDong, NoiDung, Nguoi) VALUES ('XE_GN', @Id, 'XOA', @old, @iNguoi);
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'gt-ds'      -- giấy tờ của 1 xe (cả lịch sử gia hạn)
    BEGIN
        SELECT (SELECT CAST(g.Id AS VARCHAR(36)) Id, CAST(g.XeId AS VARCHAR(36)) XeId, g.Loai, g.SoGiayTo, g.NgayCap, g.HanDen,
                   DATEDIFF(DAY, @HomNay, g.HanDen) ConNgay, g.GhiChu, g.NguoiSua, ISNULL(g.NgaySua, g.NgayTao) NgaySua,
                   HienHanh = CASE WHEN g.HanDen = (SELECT MAX(h.HanDen) FROM dbo.TS_XE_GIAYTO h WHERE h.XeId = g.XeId AND h.Loai = g.Loai AND h.IsDeleted = 0) THEN 1 ELSE 0 END,
                   SoTep = (SELECT COUNT(*) FROM dbo.KT_DINHKEM k WHERE k.RefType = 'XEGT' AND k.RefId = g.Id AND ISNULL(k.IsDeleted, 0) = 0)
            FROM dbo.TS_XE_GIAYTO g WHERE g.IsDeleted = 0 AND (@XeId IS NULL OR g.XeId = @XeId)
            ORDER BY g.Loai, g.HanDen DESC FOR JSON PATH, INCLUDE_NULL_VALUES) J;
        RETURN;
    END

    IF @lenh = 'gt-luu'
    BEGIN
        DECLARE @Loai VARCHAR(20) = UPPER(JSON_VALUE(@iJson, '$.Loai'));
        IF @Loai NOT IN ('DANGKY', 'DANGKIEM', 'BAOHIEM', 'LUUHANH', 'BAODUONG') THROW 51611, N'Loại giấy tờ không hợp lệ.', 1;
        IF @XeId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYXE WHERE Id = @XeId AND IsDeleted = 0) THROW 51612, N'Chưa chọn xe.', 1;
        DECLARE @HanDen DATE = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.HanDen'), '') AS DATE);
        BEGIN TRAN;
        IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.TS_XE_GIAYTO WHERE Id = @Id)
        BEGIN
            SET @Id = ISNULL(@Id, NEWID());
            INSERT dbo.TS_XE_GIAYTO (Id, XeId, Loai, NguoiTao) VALUES (@Id, @XeId, @Loai, @iNguoi);
            INSERT dbo.TS_GIAONHAN_LS (Bang, RefId, HanhDong, Nguoi) VALUES ('XE_GT', @Id, 'THEM', @iNguoi);
        END
        ELSE
        BEGIN
            SET @old = (SELECT * FROM dbo.TS_XE_GIAYTO WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.TS_GIAONHAN_LS (Bang, RefId, HanhDong, NoiDung, Nguoi) VALUES ('XE_GT', @Id, 'SUA', @old, @iNguoi);
        END
        UPDATE dbo.TS_XE_GIAYTO SET XeId = @XeId, Loai = @Loai, SoGiayTo = JSON_VALUE(@iJson, '$.SoGiayTo'),
            NgayCap = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.NgayCap'), '') AS DATE), HanDen = @HanDen,
            GhiChu = JSON_VALUE(@iJson, '$.GhiChu'), NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHERE Id = @Id;
        -- một nguồn hạn: đăng kiểm / bảo dưỡng hiện hành → danh mục xe
        UPDATE x SET HanDangKiem = ISNULL((SELECT MAX(HanDen) FROM dbo.TS_XE_GIAYTO WHERE XeId = x.Id AND Loai = 'DANGKIEM' AND IsDeleted = 0), x.HanDangKiem),
                     HanBaoDuong = ISNULL((SELECT MAX(HanDen) FROM dbo.TS_XE_GIAYTO WHERE XeId = x.Id AND Loai = 'BAODUONG' AND IsDeleted = 0), x.HanBaoDuong),
                     NgaySua = GETDATE(), NguoiSua = @iNguoi
        FROM dbo.DM_QUANLYXE x WHERE x.Id = @XeId AND @Loai IN ('DANGKIEM', 'BAODUONG');
        COMMIT;
        SELECT (SELECT CAST(@Id AS VARCHAR(36)) Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'gt-xoa'
    BEGIN
        SET @old = (SELECT * FROM dbo.TS_XE_GIAYTO WHERE Id = @Id AND IsDeleted = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @old IS NULL THROW 51613, N'Không tìm thấy giấy tờ.', 1;
        UPDATE dbo.TS_XE_GIAYTO SET IsDeleted = 1, NguoiSua = @iNguoi, NgaySua = GETDATE() WHERE Id = @Id;
        INSERT dbo.TS_GIAONHAN_LS (Bang, RefId, HanhDong, NoiDung, Nguoi) VALUES ('XE_GT', @Id, 'XOA', @old, @iNguoi);
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    /* ================= MUA & GIAO THIẾT BỊ ================= */
    IF @lenh = 'mua-ds'
    BEGIN
        DECLARE @tim NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Tim'))), '');
        DECLARE @DuAnLoc UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER);
        DECLARE @mtu DATE = TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS DATE), @mden DATE = TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS DATE);
        SELECT (SELECT TOP 2000 CAST(m.Id AS VARCHAR(36)) Id, m.NgayHoaDon, m.SoHoaDon, m.CoHoaDon, m.NhomThietBi, m.TenThietBi, m.SoSerial, m.DacDiem,
                   m.SoLuongMua, m.TienTruocVAT, m.TongThanhToan, m.NhaCungCap, CAST(m.TaiSanId AS VARCHAR(36)) TaiSanId, s.MaTaiSan, m.GhiChu,
                   ISNULL(pb.SlGiao, 0) SoLuongGiao, m.SoLuongMua - ISNULL(pb.SlGiao, 0) ConLai,
                   CASE WHEN ISNULL(pb.SlGiao, 0) > m.SoLuongMua THEN 1 ELSE 0 END GiaoVuot,
                   PhanBo = (SELECT CAST(p.Id AS VARCHAR(36)) Id, p.NgayGiao, p.SoLuong, CAST(p.NguoiNhanId AS VARCHAR(36)) NguoiNhanId, p.NguoiNhanTen,
                                    CAST(p.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn, d.TenDuAn, p.DiemThiCong, p.GhiChu, p.TrangThai, p.NgayThuHoi
                             FROM dbo.TS_MUA_PHANBO p LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId
                             WHERE p.MuaId = m.Id AND p.IsDeleted = 0 ORDER BY p.NgayGiao, p.NgayTao FOR JSON PATH, INCLUDE_NULL_VALUES)
            FROM dbo.TS_MUA_DONG m
            LEFT JOIN dbo.THONGTINTAISAN s ON s.Id = m.TaiSanId
            OUTER APPLY (SELECT SUM(p.SoLuong) SlGiao FROM dbo.TS_MUA_PHANBO p WHERE p.MuaId = m.Id AND p.IsDeleted = 0 AND p.TrangThai = 1) pb
            WHERE m.IsDeleted = 0
              AND (@tim IS NULL OR m.TenThietBi LIKE N'%' + @tim + N'%' OR m.SoHoaDon LIKE N'%' + @tim + N'%' OR m.SoSerial LIKE N'%' + @tim + N'%' OR m.NhomThietBi LIKE N'%' + @tim + N'%')
              AND (@DuAnLoc IS NULL OR EXISTS (SELECT 1 FROM dbo.TS_MUA_PHANBO p WHERE p.MuaId = m.Id AND p.IsDeleted = 0 AND p.DuAnId = @DuAnLoc))
              AND (@mtu IS NULL OR m.NgayHoaDon >= @mtu) AND (@mden IS NULL OR m.NgayHoaDon <= @mden)
            ORDER BY m.NgayHoaDon DESC, m.NgayTao DESC FOR JSON PATH, INCLUDE_NULL_VALUES) J;
        RETURN;
    END

    IF @lenh = 'mua-tonghop'   -- giá trị thiết bị đã giao theo dự án (đơn giá = tổng TT / SL mua)
    BEGIN
        SELECT (SELECT CAST(p.DuAnId AS VARCHAR(36)) DuAnId, ISNULL(d.MaDuAn, N'(chưa gắn dự án)') MaDuAn, d.TenDuAn,
                   SUM(p.SoLuong) SoLuong,
                   SUM(p.SoLuong * ISNULL(m.TongThanhToan, 0) / NULLIF(m.SoLuongMua, 0)) GiaTri,
                   SUM(CASE WHEN m.CoHoaDon = 0 THEN p.SoLuong * ISNULL(m.TongThanhToan, 0) / NULLIF(m.SoLuongMua, 0) ELSE 0 END) GiaTriKhongHD
            FROM dbo.TS_MUA_PHANBO p JOIN dbo.TS_MUA_DONG m ON m.Id = p.MuaId AND m.IsDeleted = 0
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId
            WHERE p.IsDeleted = 0 AND p.TrangThai = 1
            GROUP BY p.DuAnId, d.MaDuAn, d.TenDuAn ORDER BY GiaTri DESC FOR JSON PATH, INCLUDE_NULL_VALUES) J;
        RETURN;
    END

    IF @lenh = 'mua-luu'
    BEGIN
        DECLARE @Ten NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.TenThietBi'))), '');
        IF @Ten IS NULL THROW 51621, N'Chưa nhập tên thiết bị.', 1;
        DECLARE @SlMua DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@iJson, '$.SoLuongMua') AS DECIMAL(18,2));
        IF ISNULL(@SlMua, 0) <= 0 THROW 51622, N'Số lượng mua phải lớn hơn 0.', 1;
        BEGIN TRAN;
        IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.TS_MUA_DONG WHERE Id = @Id)
        BEGIN
            SET @Id = ISNULL(@Id, NEWID());
            INSERT dbo.TS_MUA_DONG (Id, TenThietBi, SoLuongMua, NguoiTao) VALUES (@Id, @Ten, @SlMua, @iNguoi);
            INSERT dbo.TS_GIAONHAN_LS (Bang, RefId, HanhDong, Nguoi) VALUES ('MUA', @Id, 'THEM', @iNguoi);
        END
        ELSE
        BEGIN
            SET @old = (SELECT * FROM dbo.TS_MUA_DONG WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.TS_GIAONHAN_LS (Bang, RefId, HanhDong, NoiDung, Nguoi) VALUES ('MUA', @Id, 'SUA', @old, @iNguoi);
        END
        UPDATE dbo.TS_MUA_DONG SET NgayHoaDon = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.NgayHoaDon'), '') AS DATE),
            SoHoaDon = JSON_VALUE(@iJson, '$.SoHoaDon'), CoHoaDon = CASE WHEN JSON_VALUE(@iJson, '$.CoHoaDon') IN ('false', '0') THEN 0 ELSE 1 END,
            NhomThietBi = JSON_VALUE(@iJson, '$.NhomThietBi'), TenThietBi = @Ten, SoSerial = JSON_VALUE(@iJson, '$.SoSerial'),
            DacDiem = JSON_VALUE(@iJson, '$.DacDiem'), SoLuongMua = @SlMua,
            TienTruocVAT = TRY_CAST(JSON_VALUE(@iJson, '$.TienTruocVAT') AS DECIMAL(18,0)), TongThanhToan = TRY_CAST(JSON_VALUE(@iJson, '$.TongThanhToan') AS DECIMAL(18,0)),
            NhaCungCap = JSON_VALUE(@iJson, '$.NhaCungCap'), TaiSanId = TRY_CAST(JSON_VALUE(@iJson, '$.TaiSanId') AS UNIQUEIDENTIFIER),
            GhiChu = JSON_VALUE(@iJson, '$.GhiChu'), NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHERE Id = @Id;
        COMMIT;
        SELECT (SELECT CAST(@Id AS VARCHAR(36)) Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'mua-xoa'
    BEGIN
        SET @old = (SELECT * FROM dbo.TS_MUA_DONG WHERE Id = @Id AND IsDeleted = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @old IS NULL THROW 51623, N'Không tìm thấy dòng mua.', 1;
        BEGIN TRAN;
        UPDATE dbo.TS_MUA_DONG SET IsDeleted = 1, NguoiSua = @iNguoi, NgaySua = GETDATE() WHERE Id = @Id;
        UPDATE dbo.TS_MUA_PHANBO SET IsDeleted = 1, NguoiSua = @iNguoi, NgaySua = GETDATE() WHERE MuaId = @Id AND IsDeleted = 0;
        INSERT dbo.TS_GIAONHAN_LS (Bang, RefId, HanhDong, NoiDung, Nguoi) VALUES ('MUA', @Id, 'XOA', @old, @iNguoi);
        COMMIT;
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'pb-luu'
    BEGIN
        IF @MuaId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.TS_MUA_DONG WHERE Id = @MuaId AND IsDeleted = 0) THROW 51631, N'Không tìm thấy dòng mua.', 1;
        DECLARE @Sl DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@iJson, '$.SoLuong') AS DECIMAL(18,2));
        IF ISNULL(@Sl, 0) <= 0 THROW 51632, N'Số lượng giao phải lớn hơn 0.', 1;
        DECLARE @NnId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.NguoiNhanId') AS UNIQUEIDENTIFIER);
        DECLARE @NnTen NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.NguoiNhanTen'))), '');
        IF @NnId IS NOT NULL AND @NnTen IS NULL SELECT @NnTen = LTRIM(CONCAT(HoLot, N' ', Ten, N' (', UserName, N')')) FROM dbo.TAIKHOAN WHERE Id = @NnId;
        DECLARE @TT TINYINT = CASE WHEN NULLIF(JSON_VALUE(@iJson, '$.NgayThuHoi'), '') IS NOT NULL THEN 2 ELSE 1 END;
        BEGIN TRAN;
        IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.TS_MUA_PHANBO WHERE Id = @Id)
        BEGIN
            SET @Id = ISNULL(@Id, NEWID());
            INSERT dbo.TS_MUA_PHANBO (Id, MuaId, SoLuong, NguoiTao) VALUES (@Id, @MuaId, @Sl, @iNguoi);
            INSERT dbo.TS_GIAONHAN_LS (Bang, RefId, HanhDong, Nguoi) VALUES ('PHANBO', @Id, 'THEM', @iNguoi);
        END
        ELSE
        BEGIN
            SET @old = (SELECT * FROM dbo.TS_MUA_PHANBO WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.TS_GIAONHAN_LS (Bang, RefId, HanhDong, NoiDung, Nguoi) VALUES ('PHANBO', @Id, CASE WHEN @TT = 2 AND JSON_VALUE(@old, '$.TrangThai') = '1' THEN 'THUHOI' ELSE 'SUA' END, @old, @iNguoi);
        END
        UPDATE dbo.TS_MUA_PHANBO SET MuaId = @MuaId, NgayGiao = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.NgayGiao'), '') AS DATE), SoLuong = @Sl,
            NguoiNhanId = @NnId, NguoiNhanTen = @NnTen, DuAnId = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER),
            DiemThiCong = JSON_VALUE(@iJson, '$.DiemThiCong'), GhiChu = JSON_VALUE(@iJson, '$.GhiChu'),
            TrangThai = @TT, NgayThuHoi = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.NgayThuHoi'), '') AS DATE),
            NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHERE Id = @Id;
        COMMIT;
        -- cảnh báo (không chặn): tổng giao đang giữ vượt SL mua
        SELECT (SELECT CAST(@Id AS VARCHAR(36)) Id,
                   CASE WHEN (SELECT SUM(SoLuong) FROM dbo.TS_MUA_PHANBO WHERE MuaId = @MuaId AND IsDeleted = 0 AND TrangThai = 1)
                             > (SELECT SoLuongMua FROM dbo.TS_MUA_DONG WHERE Id = @MuaId) THEN N'Tổng số lượng đã giao vượt số lượng mua — kiểm tra lại.' END CanhBao
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'pb-xoa'
    BEGIN
        SET @old = (SELECT * FROM dbo.TS_MUA_PHANBO WHERE Id = @Id AND IsDeleted = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @old IS NULL THROW 51633, N'Không tìm thấy dòng giao.', 1;
        UPDATE dbo.TS_MUA_PHANBO SET IsDeleted = 1, NguoiSua = @iNguoi, NgaySua = GETDATE() WHERE Id = @Id;
        INSERT dbo.TS_GIAONHAN_LS (Bang, RefId, HanhDong, NoiDung, Nguoi) VALUES ('PHANBO', @Id, 'XOA', @old, @iNguoi);
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'ls'          -- lịch sử 1 dòng (RefId = Id)
    BEGIN
        SELECT (SELECT TOP 200 l.Bang, l.HanhDong, l.NoiDung, l.Nguoi, l.ThoiGian FROM dbo.TS_GIAONHAN_LS l WHERE l.RefId = @Id
                ORDER BY l.ThoiGian DESC FOR JSON PATH, INCLUDE_NULL_VALUES) J;
        RETURN;
    END

    ;THROW 51600, N'Lệnh không hợp lệ.', 1;
END
GO

/* Nhắc hạn giấy tờ xe (≤ 30 ngày hoặc đã quá hạn, bản hiện hành mỗi loại): ceo + người quản lý xe (DM_QUANLYXE.QuanLyId).
   1 thông báo tổng hợp / người / ngày (khoá XEGT|yyyymmdd). Gọi từ ChuaChiScheduler (30 phút/lần, tự chống trùng). */
CREATE OR ALTER PROCEDURE dbo.sp_TS_GIAONHAN_GuiNhac
    @iGioGui INT = 8
AS
BEGIN
    SET NOCOUNT ON;
    IF DATEPART(HOUR, GETDATE()) < ISNULL(@iGioGui, 8) BEGIN SELECT 0 SoNhac; RETURN; END
    DECLARE @ngay CHAR(8) = CONVERT(CHAR(8), GETDATE(), 112), @HomNay DATE = CAST(GETDATE() AS DATE);
    ;WITH hh AS (
        SELECT g.XeId, g.Loai, MAX(g.HanDen) HanDen FROM dbo.TS_XE_GIAYTO g WHERE g.IsDeleted = 0 AND g.HanDen IS NOT NULL GROUP BY g.XeId, g.Loai)
    SELECT x.Id XeId, x.BienSoXe, x.QuanLyId, hh.Loai, hh.HanDen, DATEDIFF(DAY, @HomNay, hh.HanDen) ConNgay
    INTO #h FROM hh JOIN dbo.DM_QUANLYXE x ON x.Id = hh.XeId AND x.IsDeleted = 0
    WHERE hh.HanDen <= DATEADD(DAY, 30, @HomNay);
    IF NOT EXISTS (SELECT 1 FROM #h) BEGIN SELECT 0 SoNhac; RETURN; END

    SELECT DISTINCT u.UserId INTO #nn FROM (
        SELECT Id UserId FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND IsDeleted = 0
        UNION ALL SELECT QuanLyId FROM #h WHERE QuanLyId IS NOT NULL) u
    WHERE EXISTS (SELECT 1 FROM dbo.TAIKHOAN t WHERE t.Id = u.UserId AND t.IsDeleted = 0);

    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', n.UserId, 'NHAC',
           LEFT(CONCAT(N'Giấy tờ xe sắp hết hạn: ', (SELECT COUNT(*) FROM #h), N' mục'), 300),
           (SELECT Nd = (SELECT STRING_AGG(CONCAT(h.BienSoXe, N' · ',
                              CASE h.Loai WHEN 'DANGKY' THEN N'đăng ký' WHEN 'DANGKIEM' THEN N'đăng kiểm' WHEN 'BAOHIEM' THEN N'bảo hiểm' WHEN 'LUUHANH' THEN N'lưu hành' ELSE N'bảo dưỡng' END,
                              N' ', CASE WHEN h.ConNgay < 0 THEN CONCAT(N'quá hạn ', -h.ConNgay, N' ngày') ELSE CONCAT(N'còn ', h.ConNgay, N' ngày') END), N'; ') FROM #h h),
                   Kieu = 'MOTLAN', Khoa = CONCAT('XEGT|', @ngay), Gui = 'he-thong' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           '/ThongTinTaiSan/GiaoNhanXe#giayto',
           CASE WHEN EXISTS (SELECT 1 FROM #h WHERE ConNgay < 0) THEN 'bad' ELSE 'warn' END, 0, 0, GETDATE(), 'he-thong', GETDATE()
    FROM #nn n
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC t WHERE t.UserId = n.UserId AND t.NgayTao >= CAST(GETDATE() AS DATE)
                        AND ISJSON(t.NoiDung) = 1 AND JSON_VALUE(t.NoiDung, '$.Khoa') = CONCAT('XEGT|', @ngay));
    SELECT @@ROWCOUNT SoNhac;
END
GO
