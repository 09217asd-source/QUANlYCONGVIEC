/* =====================================================================================
   11/12/2026 — «Mô tả smartbee» mục 2.4 KHO LƯU TRỮ HỒ SƠ: «Hồ sơ theo dự án, ngày hồ sơ, HẠN SỬ DỤNG, tệp đính kèm và hồ sơ mẫu».
   Màn sẵn có /HoSoDuAn/HoSoChung đã có dự án · ngày · tệp · hồ sơ mẫu — chỉ thiếu HẠN SỬ DỤNG (không bảng nguồn nào có cột hạn).
   → bảng riêng DUAN_HOSO_HAN theo (Nguon, NguonId) của dòng sp_DUAN_HoSoChung (VANBAN · HOSODUAN · PHAPLY · HOPDONG · PHULUC · NGHIEMTHU · HSQT),
     KHÔNG ALTER bảng EF, KHÔNG sửa sp_DUAN_HoSoChung (FE ghép theo Nguon + Id).
   Lịch sử DUAN_HOSO_HAN_LS (mỗi lần lưu một Lo) + phục hồi theo lần.
   Quyền: dùng chung «Hồ sơ dự án» — đọc XEM, ghi CAPNHAT (BE HoSoDuAnController.HoSoHan.cs). Không tạo quyền mới.
   sp_DUAN_HoSo_Han @iUserName, @iThaoTac DS | LS | LUU | PHUCHOI, @iJson
     DS      {DuAnId?}                         → 0: Nguon, Id, HanSuDung, VinhVien, GhiChu, NguoiSua, NgaySua
     LS      {Nguon, Id}                        → 0: lịch sử (mới nhất trước)
     LUU     {Ds:[{Nguon, Id, DuAnId, HanSuDung, VinhVien, GhiChu}]}  (hàng loạt; HanSuDung rỗng + VinhVien 0 = bỏ hạn)
     PHUCHOI {Lo}                               → đưa các dòng của lần lưu đó về giá trị TRƯỚC
   Idempotent. ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 B2016564 DEV = PROD)
   ===================================================================================== */
IF OBJECT_ID('dbo.DUAN_HOSO_HAN', 'U') IS NULL
CREATE TABLE dbo.DUAN_HOSO_HAN (
    Nguon      varchar(20)      NOT NULL,
    NguonId    uniqueidentifier NOT NULL,
    DuAnId     uniqueidentifier NULL,
    HanSuDung  date             NULL,
    VinhVien   bit              NOT NULL CONSTRAINT DF_DUAN_HOSO_HAN_VV DEFAULT 0,
    GhiChu     nvarchar(500)    NULL,
    NgaySua    datetime         NOT NULL CONSTRAINT DF_DUAN_HOSO_HAN_NS DEFAULT GETDATE(),
    NguoiSua   nvarchar(100)    NULL,
    CONSTRAINT PK_DUAN_HOSO_HAN PRIMARY KEY (Nguon, NguonId)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_HOSO_HAN_DuAn')
    CREATE INDEX IX_DUAN_HOSO_HAN_DuAn ON dbo.DUAN_HOSO_HAN (DuAnId) INCLUDE (HanSuDung, VinhVien);
GO
IF OBJECT_ID('dbo.DUAN_HOSO_HAN_LS', 'U') IS NULL
CREATE TABLE dbo.DUAN_HOSO_HAN_LS (
    Id        bigint IDENTITY(1,1) PRIMARY KEY,
    Lo        uniqueidentifier NOT NULL,
    Nguon     varchar(20)      NOT NULL,
    NguonId   uniqueidentifier NOT NULL,
    DuAnId    uniqueidentifier NULL,
    TruocHan  date NULL, TruocVinhVien bit NULL, TruocGhiChu nvarchar(500) NULL, TruocCo bit NOT NULL,
    SauHan    date NULL, SauVinhVien   bit NULL, SauGhiChu   nvarchar(500) NULL,
    ThaoTac   varchar(10)   NOT NULL,
    Nguoi     nvarchar(100) NULL,
    Ngay      datetime      NOT NULL CONSTRAINT DF_DUAN_HOSO_HAN_LS_N DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_HOSO_HAN_LS_Nguon')
    CREATE INDEX IX_DUAN_HOSO_HAN_LS_Nguon ON dbo.DUAN_HOSO_HAN_LS (Nguon, NguonId, Ngay DESC);
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HoSo_Han
    @iUserName nvarchar(100) = NULL,
    @iThaoTac  varchar(10)   = 'DS',
    @iJson     nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @tt varchar(10) = UPPER(ISNULL(@iThaoTac, 'DS')), @Nguoi nvarchar(100) = NULLIF(LTRIM(RTRIM(@iUserName)), N'');

    IF @tt = 'DS'
    BEGIN
        DECLARE @DuAn uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier);
        SELECT h.Nguon, Id = CAST(h.NguonId AS varchar(36)), h.HanSuDung, h.VinhVien, h.GhiChu, h.NguoiSua, h.NgaySua
        FROM dbo.DUAN_HOSO_HAN h
        WHERE (@DuAn IS NULL OR h.DuAnId = @DuAn) AND (h.HanSuDung IS NOT NULL OR h.VinhVien = 1 OR h.GhiChu IS NOT NULL);
        RETURN;
    END

    IF @tt = 'LS'
    BEGIN
        SELECT TOP 100 Lo = CAST(l.Lo AS varchar(36)), l.TruocHan, l.TruocVinhVien, l.TruocGhiChu, l.TruocCo, l.SauHan, l.SauVinhVien, l.SauGhiChu, l.ThaoTac, l.Nguoi, l.Ngay
        FROM dbo.DUAN_HOSO_HAN_LS l
        WHERE l.Nguon = JSON_VALUE(@iJson, '$.Nguon') AND l.NguonId = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS uniqueidentifier)
        ORDER BY l.Ngay DESC, l.Id DESC;
        RETURN;
    END

    IF @tt = 'LUU'
    BEGIN
        DECLARE @D TABLE (Nguon varchar(20), NguonId uniqueidentifier, DuAnId uniqueidentifier, HanSuDung date, VinhVien bit, GhiChu nvarchar(500));
        INSERT @D
        SELECT DISTINCT UPPER(j.Nguon), TRY_CAST(j.Id AS uniqueidentifier), TRY_CAST(j.DuAnId AS uniqueidentifier),
               TRY_CAST(NULLIF(j.HanSuDung, '') AS date), ISNULL(TRY_CAST(j.VinhVien AS bit), 0), NULLIF(LTRIM(RTRIM(j.GhiChu)), N'')
        FROM OPENJSON(@iJson, '$.Ds') WITH (Nguon varchar(20), Id varchar(36), DuAnId varchar(36), HanSuDung varchar(30), VinhVien varchar(5), GhiChu nvarchar(500)) j;
        IF EXISTS (SELECT 1 FROM @D WHERE NguonId IS NULL OR Nguon NOT IN ('VANBAN', 'HOSODUAN', 'PHAPLY', 'HOPDONG', 'PHULUC', 'NGHIEMTHU', 'HSQT'))
            THROW 51981, N'Dòng hồ sơ không hợp lệ (chỉ đặt hạn cho hồ sơ gắn dự án).', 1;
        IF NOT EXISTS (SELECT 1 FROM @D) THROW 51982, N'Chưa chọn hồ sơ.', 1;
        UPDATE @D SET HanSuDung = NULL WHERE VinhVien = 1;   -- vĩnh viễn thì không có ngày hạn

        DECLARE @Lo uniqueidentifier = NEWID();
        BEGIN TRAN;
            INSERT dbo.DUAN_HOSO_HAN_LS (Lo, Nguon, NguonId, DuAnId, TruocHan, TruocVinhVien, TruocGhiChu, TruocCo, SauHan, SauVinhVien, SauGhiChu, ThaoTac, Nguoi)
            SELECT @Lo, d.Nguon, d.NguonId, ISNULL(d.DuAnId, h.DuAnId), h.HanSuDung, h.VinhVien, h.GhiChu, CASE WHEN h.NguonId IS NULL THEN 0 ELSE 1 END,
                   d.HanSuDung, d.VinhVien, d.GhiChu, 'LUU', @Nguoi
            FROM @D d LEFT JOIN dbo.DUAN_HOSO_HAN h ON h.Nguon = d.Nguon AND h.NguonId = d.NguonId
            WHERE h.NguonId IS NULL OR ISNULL(h.HanSuDung, '19000101') <> ISNULL(d.HanSuDung, '19000101') OR h.VinhVien <> d.VinhVien OR ISNULL(h.GhiChu, N'') <> ISNULL(d.GhiChu, N'');

            MERGE dbo.DUAN_HOSO_HAN AS t
            USING (SELECT * FROM @D) AS s ON t.Nguon = s.Nguon AND t.NguonId = s.NguonId
            WHEN MATCHED THEN UPDATE SET HanSuDung = s.HanSuDung, VinhVien = s.VinhVien, GhiChu = s.GhiChu, DuAnId = ISNULL(s.DuAnId, t.DuAnId), NgaySua = GETDATE(), NguoiSua = @Nguoi
            WHEN NOT MATCHED THEN INSERT (Nguon, NguonId, DuAnId, HanSuDung, VinhVien, GhiChu, NguoiSua) VALUES (s.Nguon, s.NguonId, s.DuAnId, s.HanSuDung, s.VinhVien, s.GhiChu, @Nguoi);
        COMMIT;
        SELECT Lo = CAST(@Lo AS varchar(36)), SoDong = (SELECT COUNT(*) FROM dbo.DUAN_HOSO_HAN_LS WHERE Lo = @Lo);
        RETURN;
    END

    IF @tt = 'PHUCHOI'
    BEGIN
        DECLARE @LoPh uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Lo') AS uniqueidentifier), @LoMoi uniqueidentifier = NEWID();
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_HOSO_HAN_LS WHERE Lo = @LoPh) THROW 51983, N'Không tìm thấy lần lưu cần phục hồi.', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_HOSO_HAN_LS (Lo, Nguon, NguonId, DuAnId, TruocHan, TruocVinhVien, TruocGhiChu, TruocCo, SauHan, SauVinhVien, SauGhiChu, ThaoTac, Nguoi)
            SELECT @LoMoi, l.Nguon, l.NguonId, l.DuAnId, h.HanSuDung, h.VinhVien, h.GhiChu, CASE WHEN h.NguonId IS NULL THEN 0 ELSE 1 END,
                   l.TruocHan, l.TruocVinhVien, l.TruocGhiChu, 'PHUCHOI', @Nguoi
            FROM dbo.DUAN_HOSO_HAN_LS l LEFT JOIN dbo.DUAN_HOSO_HAN h ON h.Nguon = l.Nguon AND h.NguonId = l.NguonId
            WHERE l.Lo = @LoPh;
            -- trước lần đó chưa có dòng → xoá dòng; có → đưa về giá trị trước
            DELETE h FROM dbo.DUAN_HOSO_HAN h JOIN dbo.DUAN_HOSO_HAN_LS l ON l.Nguon = h.Nguon AND l.NguonId = h.NguonId WHERE l.Lo = @LoPh AND l.TruocCo = 0;
            UPDATE h SET HanSuDung = l.TruocHan, VinhVien = ISNULL(l.TruocVinhVien, 0), GhiChu = l.TruocGhiChu, NgaySua = GETDATE(), NguoiSua = @Nguoi
            FROM dbo.DUAN_HOSO_HAN h JOIN dbo.DUAN_HOSO_HAN_LS l ON l.Nguon = h.Nguon AND l.NguonId = h.NguonId WHERE l.Lo = @LoPh AND l.TruocCo = 1;
        COMMIT;
        SELECT Lo = CAST(@LoMoi AS varchar(36)), SoDong = (SELECT COUNT(*) FROM dbo.DUAN_HOSO_HAN_LS WHERE Lo = @LoMoi);
        RETURN;
    END

    ;THROW 51980, N'Thao tác không hợp lệ.', 1;
END
GO
