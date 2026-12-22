/* duan_khth_ruiro_15-12.sql — Cập nhật dự án › 03. Kế hoạch thực hiện: SỔ RỦI RO & VẤN ĐỀ (risk / issue register kiểu PMI).
   Chủ dự án 15/12 «làm tiếp tab Kế hoạch».
   - Bảng phụ DUAN_KHTH_RUIRO: Loai RUIRO (chưa xảy ra: khả năng × ảnh hưởng 1–5) / VANDE (đã xảy ra), phương án xử lý, người phụ trách
     (TAIKHOAN.Id, tuỳ chọn), hạn xử lý, trạng thái MO → DANGXL → DONG, gắn dòng kế hoạch (DongId = Id dòng khth-doc, tuỳ chọn). Xoá mềm có lý do.
   - DUAN_KHTH_RUIRO_LS: mỗi lần lưu / xoá giữ bản trước (JSON) để phục hồi.
   - sp_DUAN_KHTH_PhienBan thêm lệnh RUIRO (thêm / sửa một mục) + RUIROXOA, DS trả thêm RuiRo. THAY bản trong duan_khth_phuthuoc_15-12.sql
     (giữ nguyên mọi lệnh cũ, chỉ thêm). Không sửa bảng / thủ tục có sẵn.
   Idempotent. Đã chạy: DEV ✓ 15/12 (md5 sp 3C7454D2…, thử 7 ca SQL + giao diện, đã dọn) · PROD ✓ 15/12 (chủ dự án «Chạy PROD», md5 khớp DEV).
   Phục hồi một mục: lấy NoiDungTruoc mới nhất trong DUAN_KHTH_RUIRO_LS theo RuiRoId → gọi lại lệnh RUIRO với nội dung đó (hoặc UPDATE IsDelete = 0).
*/
IF OBJECT_ID('dbo.DUAN_KHTH_RUIRO', 'U') IS NULL
CREATE TABLE dbo.DUAN_KHTH_RUIRO (
    Id            UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_DUAN_KHTH_RUIRO_Id DEFAULT NEWID() PRIMARY KEY,
    DuAnId        UNIQUEIDENTIFIER NOT NULL,
    Loai          VARCHAR(10)  NOT NULL CONSTRAINT CK_DUAN_KHTH_RUIRO_Loai CHECK (Loai IN ('RUIRO', 'VANDE')),
    TieuDe        NVARCHAR(300) NOT NULL,
    MoTa          NVARCHAR(2000) NULL,
    KhaNang       TINYINT NULL CONSTRAINT CK_DUAN_KHTH_RUIRO_KN CHECK (KhaNang BETWEEN 1 AND 5),
    AnhHuong      TINYINT NOT NULL CONSTRAINT CK_DUAN_KHTH_RUIRO_AH CHECK (AnhHuong BETWEEN 1 AND 5),
    PhuongAn      NVARCHAR(2000) NULL,
    NguoiPhuTrachId UNIQUEIDENTIFIER NULL,
    HanXuLy       DATE NULL,
    TrangThai     VARCHAR(10) NOT NULL CONSTRAINT CK_DUAN_KHTH_RUIRO_TT CHECK (TrangThai IN ('MO', 'DANGXL', 'DONG')),
    KetQua        NVARCHAR(1000) NULL,
    DongId        UNIQUEIDENTIFIER NULL,
    NguoiTao      NVARCHAR(100) NULL,
    NgayTao       DATETIME NOT NULL CONSTRAINT DF_DUAN_KHTH_RUIRO_NgayTao DEFAULT GETDATE(),
    NguoiSua      NVARCHAR(100) NULL,
    NgaySua       DATETIME NULL,
    IsDelete      BIT NOT NULL CONSTRAINT DF_DUAN_KHTH_RUIRO_Xoa DEFAULT 0,
    LyDoXoa       NVARCHAR(500) NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_KHTH_RUIRO_DuAn')
    CREATE INDEX IX_DUAN_KHTH_RUIRO_DuAn ON dbo.DUAN_KHTH_RUIRO (DuAnId, IsDelete);
GO
IF OBJECT_ID('dbo.DUAN_KHTH_RUIRO_LS', 'U') IS NULL
CREATE TABLE dbo.DUAN_KHTH_RUIRO_LS (
    Id           UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_DUAN_KHTH_RUIRO_LS_Id DEFAULT NEWID() PRIMARY KEY,
    RuiRoId      UNIQUEIDENTIFIER NOT NULL,
    DuAnId       UNIQUEIDENTIFIER NOT NULL,
    HanhDong     VARCHAR(10) NOT NULL,
    NoiDungTruoc NVARCHAR(MAX) NULL,
    Nguoi        NVARCHAR(100) NULL,
    Ngay         DATETIME NOT NULL CONSTRAINT DF_DUAN_KHTH_RUIRO_LS_Ngay DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_KHTH_RUIRO_LS_RuiRo')
    CREATE INDEX IX_DUAN_KHTH_RUIRO_LS_RuiRo ON dbo.DUAN_KHTH_RUIRO_LS (RuiRoId, Ngay DESC);
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHTH_PhienBan
    @iLenh      VARCHAR(20),                -- DS · CHUP · XOA · THAMSO · PHUTHUOC · RUIRO · RUIROXOA
    @iDuAnId    UNIQUEIDENTIFIER,
    @iId        UNIQUEIDENTIFIER = NULL,
    @iDanhSach  NVARCHAR(MAX)    = NULL,
    @iNguoi     NVARCHAR(100)    = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iDuAnId IS NULL THROW 51990, N'Lưu Thông tin chung của dự án trước.', 1;

    IF @iLenh = 'CHUP'
    BEGIN
        IF ISJSON(@iDanhSach) <> 1 THROW 51991, N'Nội dung phiên bản không hợp lệ.', 1;
        DECLARE @loai VARCHAR(10) = UPPER(JSON_VALUE(@iDanhSach, '$.Loai')),
                @dong NVARCHAR(MAX) = JSON_QUERY(@iDanhSach, '$.Dong');
        IF @loai NOT IN ('DUTOAN', 'GOC', 'DIEUCHINH') THROW 51992, N'Loại phiên bản không hợp lệ.', 1;
        IF @dong IS NULL OR NOT EXISTS (SELECT 1 FROM OPENJSON(@dong)) THROW 51993, N'Kế hoạch chưa có dòng nào để chốt.', 1;
        DECLARE @coHd BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0
                                                AND ISNULL(h.LaConLai, 0) = 0 AND ISNULL(h.SoLuong, 0) * ISNULL(h.DonGia, 0) <> 0) THEN 1 ELSE 0 END;
        DECLARE @coGoc BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND Loai = 'GOC' AND IsDelete = 0) THEN 1 ELSE 0 END;
        IF @loai = 'GOC' AND @coGoc = 1 THROW 51994, N'Dự án đã có kế hoạch gốc — thay đổi sau đó chốt thành «bản điều chỉnh» (có lý do).', 1;
        IF @loai = 'GOC' AND @coHd = 0 THROW 51995, N'Chưa có Bảng giá hợp đồng — trước khi ký chỉ chốt được «dự toán».', 1;
        IF @loai = 'DIEUCHINH' AND @coGoc = 0 THROW 51996, N'Chưa có kế hoạch gốc — chốt kế hoạch gốc trước.', 1;
        IF @loai = 'DIEUCHINH' AND LEN(LTRIM(ISNULL(JSON_VALUE(@iDanhSach, '$.GhiChu'), ''))) = 0 THROW 51997, N'Bản điều chỉnh cần ghi lý do.', 1;
        DECLARE @stt INT = 1 + ISNULL((SELECT MAX(SoThuTu) FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND Loai = @loai), 0);
        DECLARE @moi UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.DUAN_KHTH_PHIENBAN (Id, DuAnId, Loai, SoThuTu, Ten, GhiChu, NoiDung, TongChiPhi, TongGiaTri, BienLN, NguoiTao)
        VALUES (@moi, @iDuAnId, @loai, @stt,
                COALESCE(NULLIF(LTRIM(JSON_VALUE(@iDanhSach, '$.Ten')), N''),
                         CASE @loai WHEN 'DUTOAN' THEN N'Dự toán ' + CAST(@stt AS NVARCHAR(10)) WHEN 'GOC' THEN N'Kế hoạch gốc' ELSE N'Điều chỉnh ' + CAST(@stt AS NVARCHAR(10)) END),
                LEFT(JSON_VALUE(@iDanhSach, '$.GhiChu'), 1000),
                (SELECT JSON_QUERY(@dong) AS Dong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                TRY_CAST(JSON_VALUE(@iDanhSach, '$.TongChiPhi') AS DECIMAL(18, 2)),
                TRY_CAST(JSON_VALUE(@iDanhSach, '$.TongGiaTri') AS DECIMAL(18, 2)),
                TRY_CAST(JSON_VALUE(@iDanhSach, '$.BienLN') AS DECIMAL(9, 4)),
                @iNguoi);
        SET @iLenh = 'DS';
    END
    ELSE IF @iLenh = 'XOA'
    BEGIN
        DECLARE @lyDo NVARCHAR(500) = LTRIM(ISNULL(JSON_VALUE(@iDanhSach, '$.LyDo'), N''));
        IF LEN(@lyDo) = 0 THROW 51998, N'Huỷ phiên bản cần ghi lý do.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_PHIENBAN WHERE Id = @iId AND DuAnId = @iDuAnId AND IsDelete = 0) THROW 51999, N'Không tìm thấy phiên bản.', 1;
        IF EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_PHIENBAN WHERE Id = @iId AND Loai = 'GOC')
           AND EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND Loai = 'DIEUCHINH' AND IsDelete = 0)
            THROW 51989, N'Đã có bản điều chỉnh dựa trên kế hoạch gốc — huỷ các bản điều chỉnh trước.', 1;
        UPDATE dbo.DUAN_KHTH_PHIENBAN SET IsDelete = 1, NguoiXoa = @iNguoi, NgayXoa = GETDATE(), LyDoXoa = @lyDo WHERE Id = @iId;
        SET @iLenh = 'DS';
    END
    ELSE IF @iLenh = 'THAMSO'
    BEGIN
        DECLARE @bien DECIMAL(9, 4) = TRY_CAST(JSON_VALUE(@iDanhSach, '$.BienLN') AS DECIMAL(9, 4));
        IF @bien IS NULL OR @bien < 0 OR @bien >= 100 THROW 51988, N'% lợi nhuận mong muốn phải từ 0 đến dưới 100.', 1;
        MERGE dbo.DUAN_KHTH_THAMSO AS t USING (SELECT @iDuAnId AS DuAnId) AS s ON t.DuAnId = s.DuAnId
        WHEN MATCHED THEN UPDATE SET BienLN = @bien, NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, BienLN, NguoiSua) VALUES (@iDuAnId, @bien, @iNguoi);
        SET @iLenh = 'DS';
    END

    ELSE IF @iLenh = 'PHUTHUOC'
    BEGIN
        -- 15/12: thay toàn bộ quan hệ phụ thuộc (kết thúc → bắt đầu, trễ n ngày) của dự án; bản cũ lưu vào nhật ký để phục hồi
        IF ISJSON(@iDanhSach) <> 1 THROW 51987, N'Danh sách phụ thuộc không hợp lệ.', 1;
        DECLARE @pt TABLE (DongId UNIQUEIDENTIFIER NOT NULL, TruocId UNIQUEIDENTIFIER NOT NULL, TreNgay INT NOT NULL, PRIMARY KEY (DongId, TruocId));
        INSERT @pt (DongId, TruocId, TreNgay)
        SELECT DISTINCT TRY_CAST(DongId AS UNIQUEIDENTIFIER), TRY_CAST(TruocId AS UNIQUEIDENTIFIER), ISNULL(TRY_CAST(TreNgay AS INT), 0)
        FROM OPENJSON(@iDanhSach, '$.PhuThuoc') WITH (DongId NVARCHAR(50), TruocId NVARCHAR(50), TreNgay NVARCHAR(20))
        WHERE TRY_CAST(DongId AS UNIQUEIDENTIFIER) IS NOT NULL AND TRY_CAST(TruocId AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF EXISTS (SELECT 1 FROM @pt WHERE DongId = TruocId) THROW 51986, N'Công việc không thể phụ thuộc chính nó.', 1;
        IF EXISTS (SELECT 1 FROM @pt WHERE TreNgay < -365 OR TreNgay > 365) THROW 51985, N'Số ngày trễ phải từ −365 đến 365.', 1;
        IF (SELECT COUNT(*) FROM @pt) > 3000 THROW 51984, N'Quá nhiều quan hệ phụ thuộc (tối đa 3.000).', 1;
        DECLARE @cu NVARCHAR(MAX) = (SELECT DongId, TruocId, TreNgay FROM dbo.DUAN_KHTH_PHUTHUOC WHERE DuAnId = @iDuAnId FOR JSON PATH);
        BEGIN TRAN;
            IF @cu IS NOT NULL INSERT dbo.DUAN_KHTH_PHUTHUOC_LS (DuAnId, NoiDungTruoc, Nguoi) VALUES (@iDuAnId, @cu, @iNguoi);
            DELETE dbo.DUAN_KHTH_PHUTHUOC WHERE DuAnId = @iDuAnId;
            INSERT dbo.DUAN_KHTH_PHUTHUOC (DuAnId, DongId, TruocId, TreNgay, NguoiTao) SELECT @iDuAnId, DongId, TruocId, TreNgay, @iNguoi FROM @pt;
        COMMIT;
        SET @iLenh = 'DS';
    END

    ELSE IF @iLenh = 'RUIRO'
    BEGIN
        -- 15/12: thêm (Id trống) hoặc sửa một mục sổ rủi ro & vấn đề; bản trước vào nhật ký
        IF ISJSON(@iDanhSach) <> 1 THROW 51983, N'Nội dung rủi ro không hợp lệ.', 1;
        DECLARE @rId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.Id') AS UNIQUEIDENTIFIER),
                @rLoai VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@iDanhSach, '$.Loai'), 'RUIRO')),
                @rTd NVARCHAR(300) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@iDanhSach, '$.TieuDe'), N''))),
                @rKn INT = TRY_CAST(JSON_VALUE(@iDanhSach, '$.KhaNang') AS INT),
                @rAh INT = TRY_CAST(JSON_VALUE(@iDanhSach, '$.AnhHuong') AS INT),
                @rTt VARCHAR(10) = UPPER(ISNULL(NULLIF(JSON_VALUE(@iDanhSach, '$.TrangThai'), ''), 'MO')),
                @rKq NVARCHAR(1000) = NULLIF(LTRIM(ISNULL(JSON_VALUE(@iDanhSach, '$.KetQua'), N'')), N'');
        IF @rLoai NOT IN ('RUIRO', 'VANDE') THROW 51982, N'Loại phải là rủi ro hoặc vấn đề.', 1;
        IF LEN(@rTd) = 0 THROW 51981, N'Nhập tên rủi ro / vấn đề.', 1;
        IF @rAh IS NULL OR @rAh NOT BETWEEN 1 AND 5 THROW 51980, N'Mức ảnh hưởng từ 1 đến 5.', 1;
        IF @rLoai = 'RUIRO' AND (@rKn IS NULL OR @rKn NOT BETWEEN 1 AND 5) THROW 51979, N'Khả năng xảy ra từ 1 đến 5.', 1;
        IF @rLoai = 'VANDE' SET @rKn = NULL;
        IF @rTt NOT IN ('MO', 'DANGXL', 'DONG') THROW 51978, N'Trạng thái không hợp lệ.', 1;
        IF @rTt = 'DONG' AND @rKq IS NULL THROW 51977, N'Đóng mục cần ghi kết quả xử lý.', 1;
        IF @rId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_RUIRO WHERE Id = @rId AND DuAnId = @iDuAnId AND IsDelete = 0)
            THROW 51976, N'Không tìm thấy mục rủi ro (có thể đã bị xoá).', 1;
        IF @rId IS NULL AND (SELECT COUNT(*) FROM dbo.DUAN_KHTH_RUIRO WHERE DuAnId = @iDuAnId AND IsDelete = 0) >= 500
            THROW 51975, N'Dự án đã có 500 mục rủi ro / vấn đề — đóng hoặc xoá bớt.', 1;
        BEGIN TRAN;
        IF @rId IS NULL
        BEGIN
            SET @rId = NEWID();
            INSERT dbo.DUAN_KHTH_RUIRO (Id, DuAnId, Loai, TieuDe, MoTa, KhaNang, AnhHuong, PhuongAn, NguoiPhuTrachId, HanXuLy, TrangThai, KetQua, DongId, NguoiTao)
            VALUES (@rId, @iDuAnId, @rLoai, @rTd, LEFT(JSON_VALUE(@iDanhSach, '$.MoTa'), 2000), @rKn, @rAh,
                    LEFT(JSON_VALUE(@iDanhSach, '$.PhuongAn'), 2000), TRY_CAST(JSON_VALUE(@iDanhSach, '$.NguoiPhuTrachId') AS UNIQUEIDENTIFIER),
                    TRY_CAST(JSON_VALUE(@iDanhSach, '$.HanXuLy') AS DATE), @rTt, @rKq,
                    TRY_CAST(JSON_VALUE(@iDanhSach, '$.DongId') AS UNIQUEIDENTIFIER), @iNguoi);
            INSERT dbo.DUAN_KHTH_RUIRO_LS (RuiRoId, DuAnId, HanhDong, NoiDungTruoc, Nguoi) VALUES (@rId, @iDuAnId, 'THEM', NULL, @iNguoi);
        END
        ELSE
        BEGIN
            INSERT dbo.DUAN_KHTH_RUIRO_LS (RuiRoId, DuAnId, HanhDong, NoiDungTruoc, Nguoi)
            SELECT @rId, @iDuAnId, 'SUA', (SELECT * FROM dbo.DUAN_KHTH_RUIRO WHERE Id = @rId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iNguoi;
            UPDATE dbo.DUAN_KHTH_RUIRO SET Loai = @rLoai, TieuDe = @rTd, MoTa = LEFT(JSON_VALUE(@iDanhSach, '$.MoTa'), 2000), KhaNang = @rKn, AnhHuong = @rAh,
                   PhuongAn = LEFT(JSON_VALUE(@iDanhSach, '$.PhuongAn'), 2000), NguoiPhuTrachId = TRY_CAST(JSON_VALUE(@iDanhSach, '$.NguoiPhuTrachId') AS UNIQUEIDENTIFIER),
                   HanXuLy = TRY_CAST(JSON_VALUE(@iDanhSach, '$.HanXuLy') AS DATE), TrangThai = @rTt, KetQua = @rKq,
                   DongId = TRY_CAST(JSON_VALUE(@iDanhSach, '$.DongId') AS UNIQUEIDENTIFIER), NguoiSua = @iNguoi, NgaySua = GETDATE()
            WHERE Id = @rId;
        END
        COMMIT;
        SET @iLenh = 'DS';
    END
    ELSE IF @iLenh = 'RUIROXOA'
    BEGIN
        DECLARE @rLyDo NVARCHAR(500) = LTRIM(ISNULL(JSON_VALUE(@iDanhSach, '$.LyDo'), N''));
        IF LEN(@rLyDo) = 0 THROW 51974, N'Xoá mục cần ghi lý do.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_RUIRO WHERE Id = @iId AND DuAnId = @iDuAnId AND IsDelete = 0) THROW 51976, N'Không tìm thấy mục rủi ro (có thể đã bị xoá).', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_KHTH_RUIRO_LS (RuiRoId, DuAnId, HanhDong, NoiDungTruoc, Nguoi)
            SELECT @iId, @iDuAnId, 'XOA', (SELECT * FROM dbo.DUAN_KHTH_RUIRO WHERE Id = @iId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iNguoi;
            UPDATE dbo.DUAN_KHTH_RUIRO SET IsDelete = 1, LyDoXoa = @rLyDo, NguoiSua = @iNguoi, NgaySua = GETDATE() WHERE Id = @iId;
        COMMIT;
        SET @iLenh = 'DS';
    END

    IF @iLenh = 'DS'
    BEGIN
        DECLARE @macDinh DECIMAL(9, 4) = ISNULL((SELECT TOP 1 TRY_CAST(GiaTri AS DECIMAL(9, 4)) FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DUAN_DUTOAN_BIENLN'), 20);
        SELECT
            CoHopDong = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0
                                                 AND ISNULL(h.LaConLai, 0) = 0 AND ISNULL(h.SoLuong, 0) * ISNULL(h.DonGia, 0) <> 0) THEN 1 ELSE 0 END AS BIT),
            BienLN = ISNULL((SELECT BienLN FROM dbo.DUAN_KHTH_THAMSO WHERE DuAnId = @iDuAnId), @macDinh),
            BienMacDinh = @macDinh,
            PhienBan = JSON_QUERY(ISNULL((
                SELECT p.Id, p.Loai, p.SoThuTu, p.Ten, p.GhiChu, p.TongChiPhi, p.TongGiaTri, p.BienLN, p.NguoiTao,
                       NgayTao = CONVERT(VARCHAR(19), p.NgayTao, 126), Dong = JSON_QUERY(p.NoiDung, '$.Dong')
                FROM dbo.DUAN_KHTH_PHIENBAN p
                WHERE p.DuAnId = @iDuAnId AND p.IsDelete = 0
                ORDER BY p.NgayTao
                FOR JSON PATH), '[]')),
            PhuThuoc = JSON_QUERY(ISNULL((
                SELECT DongId, TruocId, TreNgay FROM dbo.DUAN_KHTH_PHUTHUOC WHERE DuAnId = @iDuAnId FOR JSON PATH), '[]')),
            RuiRo = JSON_QUERY(ISNULL((
                SELECT r.Id, r.Loai, r.TieuDe, r.MoTa, r.KhaNang, r.AnhHuong, r.PhuongAn, r.NguoiPhuTrachId,
                       NguoiPhuTrach = COALESCE(NULLIF(t.Ten, N''), t.UserName), HanXuLy = CONVERT(VARCHAR(10), r.HanXuLy, 23),
                       r.TrangThai, r.KetQua, r.DongId, r.NguoiTao, NgayTao = CONVERT(VARCHAR(19), r.NgayTao, 126),
                       r.NguoiSua, NgaySua = CONVERT(VARCHAR(19), r.NgaySua, 126)
                FROM dbo.DUAN_KHTH_RUIRO r LEFT JOIN dbo.TAIKHOAN t ON t.Id = r.NguoiPhuTrachId
                WHERE r.DuAnId = @iDuAnId AND r.IsDelete = 0
                ORDER BY CASE r.TrangThai WHEN 'DONG' THEN 1 ELSE 0 END, ISNULL(r.KhaNang, 5) * r.AnhHuong DESC, r.NgayTao
                FOR JSON PATH), '[]'))
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER;
    END
END
GO
