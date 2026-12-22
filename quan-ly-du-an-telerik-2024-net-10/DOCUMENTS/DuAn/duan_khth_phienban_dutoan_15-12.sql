/* =====================================================================================================
   15/12/2026 — Kế hoạch thực hiện theo PHIÊN BẢN (như các công ty lớn: dự toán → kế hoạch gốc → điều chỉnh)
   Chủ dự án: «Hãy sửa lại cho tôi giống như công ty lớn làm. Nhưng vẫn thể hiện trình bày theo giao diện đang có».

   - DUTOAN    : dự toán TRƯỚC hợp đồng (chụp lúc chào giá; có thể chụp nhiều lần — Dự toán 1, 2…)
   - GOC       : kế hoạch gốc (baseline) chốt SAU khi ký hợp đồng — chỉ một bản gốc còn hiệu lực
   - DIEUCHINH : bản điều chỉnh có lý do (phụ lục / phát sinh) — chỉ khi đã có bản gốc
   Mỗi phiên bản là ẢNH CHỤP BẤT BIẾN (không sửa nội dung), chỉ huỷ mềm có lý do. Bảng kế hoạch đang làm
   (DUAN_KEHOACH_THUCHIEN) KHÔNG đổi. Biên lợi nhuận mong muốn của dự toán: DUAN_KHTH_THAMSO (mặc định theo
   cấu hình chung DUAN_DUTOAN_BIENLN, không có thì 20 %).
   Quyền: BE QuanLyDuAnController.KeHoachThucHien (đọc = trong phạm vi dự án; ghi = người sửa được dự án).

   Idempotent. Đã chạy: DEV ✓ 15/12 (md5 sp 7536F30D…, thử 10 ca + dọn dữ liệu thử)  · PROD ✓ 15/12 (chủ dự án «Chạy PROD», md5 khớp DEV)
   ===================================================================================================== */
IF OBJECT_ID('dbo.DUAN_KHTH_PHIENBAN') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_KHTH_PHIENBAN (
        Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_KHTH_PHIENBAN PRIMARY KEY DEFAULT NEWID(),
        DuAnId      UNIQUEIDENTIFIER NOT NULL,
        Loai        VARCHAR(10)      NOT NULL,          -- DUTOAN · GOC · DIEUCHINH
        SoThuTu     INT              NOT NULL,          -- thứ tự trong cùng loại (Dự toán 1, 2…; Điều chỉnh 1, 2…)
        Ten         NVARCHAR(200)    NULL,
        GhiChu      NVARCHAR(1000)   NULL,
        NoiDung     NVARCHAR(MAX)    NOT NULL,          -- JSON {Dong:[…]} các dòng kế hoạch lúc chốt
        TongChiPhi  DECIMAL(18, 2)   NULL,
        TongGiaTri  DECIMAL(18, 2)   NULL,              -- giá trị hợp đồng trước thuế (GOC / DIEUCHINH) hoặc giá dự kiến chào (DUTOAN)
        BienLN      DECIMAL(9, 4)    NULL,              -- % lợi nhuận mong muốn lúc chụp dự toán
        NguoiTao    NVARCHAR(100)    NULL,
        NgayTao     DATETIME         NOT NULL DEFAULT GETDATE(),
        IsDelete    BIT              NOT NULL DEFAULT 0,
        NguoiXoa    NVARCHAR(100)    NULL,
        NgayXoa     DATETIME         NULL,
        LyDoXoa     NVARCHAR(500)    NULL,
        CONSTRAINT CK_DUAN_KHTH_PHIENBAN_Loai CHECK (Loai IN ('DUTOAN', 'GOC', 'DIEUCHINH')),
        CONSTRAINT CK_DUAN_KHTH_PHIENBAN_Json CHECK (ISJSON(NoiDung) = 1)
    );
    CREATE INDEX IX_DUAN_KHTH_PHIENBAN_DuAn ON dbo.DUAN_KHTH_PHIENBAN (DuAnId, IsDelete) INCLUDE (Loai, SoThuTu, NgayTao);
END
GO
IF OBJECT_ID('dbo.DUAN_KHTH_THAMSO') IS NULL
    CREATE TABLE dbo.DUAN_KHTH_THAMSO (
        DuAnId   UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_KHTH_THAMSO PRIMARY KEY,
        BienLN   DECIMAL(9, 4)    NULL,
        NguoiSua NVARCHAR(100)    NULL,
        NgaySua  DATETIME         NOT NULL DEFAULT GETDATE()
    );
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHTH_PhienBan
    @iLenh      VARCHAR(20),                -- DS · CHUP · XOA · THAMSO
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
                FOR JSON PATH), '[]'))
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER;
    END
END
GO
