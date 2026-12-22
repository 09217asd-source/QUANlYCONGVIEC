/* =====================================================================================
   04/12/2026 — Đăng ký đi công tác: DỰ TRÙ CHI PHÍ + NGƯỜI DUYỆT (hình mẫu #22/23 «ĐĂNG KÝ ĐI CÔNG TÁC»)
   Bảng RIÊNG gắn 1-1 với DANGKYLICHCONGTAC (bảng EF giữ nguyên, không thêm cột) + lịch sử + 1 SP.
   Chạy giống hệt trên DEV và PROD. Chỉ THÊM đối tượng mới; không sửa đối tượng cũ.
   Trạng thái: 0 Nháp · 1 Chờ duyệt · 2 Đã duyệt · 3 Trả lại.
   Duyệt → đồng bộ cờ cũ DANGKYLICHCONGTAC.QuanTriDuyetId = 1 (cột «Ban lãnh đạo duyệt» đang có).
   ===================================================================================== */
IF OBJECT_ID('dbo.DANGKYLICHCONGTAC_DUTRU', 'U') IS NULL
CREATE TABLE dbo.DANGKYLICHCONGTAC_DUTRU (
    Id            UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_DKLCT_DUTRU_Id DEFAULT NEWID() CONSTRAINT PK_DKLCT_DUTRU PRIMARY KEY,
    LichCongTacId UNIQUEIDENTIFIER NOT NULL CONSTRAINT UQ_DKLCT_DUTRU_Lich UNIQUE,
    TauXe         DECIMAL(18, 0) NOT NULL CONSTRAINT DF_DKLCT_DUTRU_TauXe DEFAULT 0,
    PhongNghi     DECIMAL(18, 0) NOT NULL CONSTRAINT DF_DKLCT_DUTRU_PhongNghi DEFAULT 0,
    AnUong        DECIMAL(18, 0) NOT NULL CONSTRAINT DF_DKLCT_DUTRU_AnUong DEFAULT 0,
    Khac          DECIMAL(18, 0) NOT NULL CONSTRAINT DF_DKLCT_DUTRU_Khac DEFAULT 0,
    GhiChu        NVARCHAR(1000) NULL,
    NguoiDuyetId  UNIQUEIDENTIFIER NULL,          -- TAIKHOAN.Id
    TrangThai     TINYINT NOT NULL CONSTRAINT DF_DKLCT_DUTRU_TrangThai DEFAULT 0,
    YKienDuyet    NVARCHAR(1000) NULL,
    NgayTrinh     DATETIME NULL,
    NgayDuyet     DATETIME NULL,
    NguoiXuLy     NVARCHAR(256) NULL,
    NguoiTao      NVARCHAR(256) NULL,
    NgayTao       DATETIME NOT NULL CONSTRAINT DF_DKLCT_DUTRU_NgayTao DEFAULT GETDATE(),
    NguoiSua      NVARCHAR(256) NULL,
    NgaySua       DATETIME NULL
);
GO
IF OBJECT_ID('dbo.DANGKYLICHCONGTAC_DUTRU_LS', 'U') IS NULL
CREATE TABLE dbo.DANGKYLICHCONGTAC_DUTRU_LS (
    Id            BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_DKLCT_DUTRU_LS PRIMARY KEY,
    LichCongTacId UNIQUEIDENTIFIER NOT NULL,
    ThaoTac       VARCHAR(10) NOT NULL,           -- LUU / TRINH / DUYET / TRALAI
    NoiDung       NVARCHAR(MAX) NULL,             -- ảnh chụp JSON sau thao tác
    Nguoi         NVARCHAR(256) NULL,
    ThoiDiem      DATETIME NOT NULL CONSTRAINT DF_DKLCT_DUTRU_LS_TD DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DKLCT_DUTRU_LS_Lich')
    CREATE INDEX IX_DKLCT_DUTRU_LS_Lich ON dbo.DANGKYLICHCONGTAC_DUTRU_LS (LichCongTacId, ThoiDiem DESC);
GO
/* @iThaoTac: LAY {Id} · LUU {Id,TauXe,PhongNghi,AnUong,Khac,GhiChu,NguoiDuyetId,Trinh} · DUYET {Id,KetQua:DUYET|TRALAI,YKien} · DS {TuNgay,DenNgay,Loc:TAT|CHO|CUATOI} */
CREATE OR ALTER PROCEDURE dbo.sp_DANGKYLICHCONGTAC_DuTru
    @iUserName NVARCHAR(256), @iThaoTac VARCHAR(10), @iJson NVARCHAR(MAX) = N'{}'
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @QT BIT = dbo.fn_QCV_LaQuanTri(@iUserName);
    DECLARE @MeId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @Lich UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.Id'));
    DECLARE @Url NVARCHAR(500) = N'/DangKyLichCongTac_ThanhPhan?tab=dutru';

    IF @iThaoTac IN ('LAY', 'LUU', 'DUYET')
       AND NOT EXISTS (SELECT 1 FROM dbo.DANGKYLICHCONGTAC WHERE Id = @Lich AND ISNULL(IsDeleted, 0) = 0)
    BEGIN
        IF @iThaoTac = 'LAY' BEGIN SELECT TOP 0 Id = CAST(NULL AS UNIQUEIDENTIFIER); SELECT TOP 0 ThaoTac = ''; RETURN; END
        ;THROW 51301, N'Không tìm thấy lịch công tác (hãy lưu lịch trước).', 1;
    END

    IF @iThaoTac = 'LAY'
    BEGIN
        SELECT d.Id, LichCongTacId = @Lich, d.TauXe, d.PhongNghi, d.AnUong, d.Khac,
               TongCong = ISNULL(d.TauXe, 0) + ISNULL(d.PhongNghi, 0) + ISNULL(d.AnUong, 0) + ISNULL(d.Khac, 0),
               d.GhiChu, NguoiDuyetId = CAST(d.NguoiDuyetId AS VARCHAR(36)),
               TenNguoiDuyet = NULLIF(LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')), N''),
               TrangThai = ISNULL(d.TrangThai, 0), d.YKienDuyet, d.NgayTrinh, d.NgayDuyet, d.NguoiXuLy, d.NguoiTao,
               CoDuyet = CAST(CASE WHEN ISNULL(d.TrangThai, 0) = 1 AND (@QT = 1 OR d.NguoiDuyetId = @MeId) THEN 1 ELSE 0 END AS BIT),
               CoSua = CAST(CASE WHEN ISNULL(d.TrangThai, 0) <> 2 OR @QT = 1 THEN 1 ELSE 0 END AS BIT)
        FROM (SELECT x = 1) z
        LEFT JOIN dbo.DANGKYLICHCONGTAC_DUTRU d ON d.LichCongTacId = @Lich
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiDuyetId;
        SELECT TOP 50 ThaoTac, Nguoi, ThoiDiem, NoiDung FROM dbo.DANGKYLICHCONGTAC_DUTRU_LS WHERE LichCongTacId = @Lich ORDER BY ThoiDiem DESC, Id DESC;
        RETURN;
    END

    IF @iThaoTac = 'LUU'
    BEGIN
        DECLARE @TauXe DECIMAL(18, 0) = ISNULL(TRY_CONVERT(DECIMAL(18, 0), JSON_VALUE(@iJson, '$.TauXe')), 0),
                @Phong DECIMAL(18, 0) = ISNULL(TRY_CONVERT(DECIMAL(18, 0), JSON_VALUE(@iJson, '$.PhongNghi')), 0),
                @AnUong DECIMAL(18, 0) = ISNULL(TRY_CONVERT(DECIMAL(18, 0), JSON_VALUE(@iJson, '$.AnUong')), 0),
                @Khac DECIMAL(18, 0) = ISNULL(TRY_CONVERT(DECIMAL(18, 0), JSON_VALUE(@iJson, '$.Khac')), 0),
                @GhiChu NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.GhiChu'))), N''),
                @Duyet UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, NULLIF(JSON_VALUE(@iJson, '$.NguoiDuyetId'), N'')),
                @Trinh BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@iJson, '$.Trinh')), 0);
        IF @TauXe < 0 OR @Phong < 0 OR @AnUong < 0 OR @Khac < 0 BEGIN ;THROW 51302, N'Chi phí dự trù không được âm.', 1; END
        IF @Duyet IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @Duyet AND ISNULL(IsDeleted, 0) = 0)
            BEGIN ;THROW 51303, N'Người duyệt không hợp lệ.', 1; END
        IF @Trinh = 1 AND @Duyet IS NULL BEGIN ;THROW 51304, N'Chọn người duyệt trước khi trình.', 1; END

        DECLARE @Cu TINYINT = (SELECT TrangThai FROM dbo.DANGKYLICHCONGTAC_DUTRU WHERE LichCongTacId = @Lich);
        -- chưa có dòng và không nhập gì → bỏ qua (lịch cũ không bắt buộc dự trù)
        IF @Cu IS NULL AND @TauXe + @Phong + @AnUong + @Khac = 0 AND @Duyet IS NULL AND @GhiChu IS NULL
        BEGIN SELECT KetQua = N'BOQUA'; RETURN; END
        IF @Cu = 2 AND @QT = 0 BEGIN ;THROW 51305, N'Dự trù đã được duyệt — chỉ quản trị mới sửa được.', 1; END

        DECLARE @Moi TINYINT = CASE WHEN @Trinh = 1 THEN 1 WHEN @Cu = 1 THEN 1 ELSE ISNULL(@Cu, 0) END;
        -- đã duyệt mà quản trị sửa số → giữ «đã duyệt» (có lịch sử); đang chờ mà đổi người duyệt → nhắc người mới
        DECLARE @DuyetCu UNIQUEIDENTIFIER = (SELECT NguoiDuyetId FROM dbo.DANGKYLICHCONGTAC_DUTRU WHERE LichCongTacId = @Lich);

        BEGIN TRAN;
        IF @Cu IS NULL
            INSERT dbo.DANGKYLICHCONGTAC_DUTRU (LichCongTacId, TauXe, PhongNghi, AnUong, Khac, GhiChu, NguoiDuyetId, TrangThai, NgayTrinh, NguoiTao, NgayTao)
            VALUES (@Lich, @TauXe, @Phong, @AnUong, @Khac, @GhiChu, @Duyet, @Moi, CASE WHEN @Moi = 1 THEN GETDATE() END, @iUserName, GETDATE());
        ELSE
            UPDATE dbo.DANGKYLICHCONGTAC_DUTRU
               SET TauXe = @TauXe, PhongNghi = @Phong, AnUong = @AnUong, Khac = @Khac, GhiChu = @GhiChu, NguoiDuyetId = @Duyet,
                   TrangThai = @Moi, NgayTrinh = CASE WHEN @Trinh = 1 THEN GETDATE() ELSE NgayTrinh END,
                   YKienDuyet = CASE WHEN @Trinh = 1 THEN NULL ELSE YKienDuyet END,
                   NguoiSua = @iUserName, NgaySua = GETDATE()
             WHERE LichCongTacId = @Lich;
        INSERT dbo.DANGKYLICHCONGTAC_DUTRU_LS (LichCongTacId, ThaoTac, NoiDung, Nguoi)
        SELECT @Lich, CASE WHEN @Trinh = 1 THEN 'TRINH' ELSE 'LUU' END,
               (SELECT TauXe, PhongNghi, AnUong, Khac, GhiChu, NguoiDuyetId, TrangThai FROM dbo.DANGKYLICHCONGTAC_DUTRU WHERE LichCongTacId = @Lich FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               @iUserName;
        IF @Moi = 1 AND (@Trinh = 1 OR ISNULL(@DuyetCu, 0x0) <> @Duyet) AND @Duyet <> ISNULL(@MeId, 0x0)
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', @Duyet, 'NHAC', N'Duyệt dự trù công tác',
                   (SELECT Nd = @iUserName + N' trình dự trù chi phí công tác ' + ISNULL(l.DiaDiem, N'') + N' ('
                              + CONVERT(NVARCHAR(10), l.ThoiGianDi, 103) + N') — tổng '
                              + FORMAT(@TauXe + @Phong + @AnUong + @Khac, 'N0', 'vi-VN') + N' đ.', Kieu = 'MOTLAN'
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   @Url, 'warn', 0, 0, GETDATE(), @iUserName, GETDATE()
            FROM dbo.DANGKYLICHCONGTAC l WHERE l.Id = @Lich;
        COMMIT;
        SELECT KetQua = N'OK', TrangThai = @Moi;
        RETURN;
    END

    IF @iThaoTac = 'DUYET'
    BEGIN
        DECLARE @KQ VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@iJson, '$.KetQua'), '')),
                @YK NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.YKien'))), N'');
        DECLARE @TT TINYINT, @ND UNIQUEIDENTIFIER, @NT NVARCHAR(256);
        SELECT @TT = TrangThai, @ND = NguoiDuyetId, @NT = NguoiTao FROM dbo.DANGKYLICHCONGTAC_DUTRU WHERE LichCongTacId = @Lich;
        IF @KQ NOT IN ('DUYET', 'TRALAI') BEGIN ;THROW 51306, N'Kết quả duyệt không hợp lệ.', 1; END
        IF ISNULL(@TT, 0) <> 1 BEGIN ;THROW 51307, N'Dự trù không ở trạng thái chờ duyệt.', 1; END
        IF @QT = 0 AND ISNULL(@ND, 0x0) <> ISNULL(@MeId, 0x1) BEGIN ;THROW 51308, N'Bạn không phải người duyệt dự trù này.', 1; END
        IF @KQ = 'TRALAI' AND @YK IS NULL BEGIN ;THROW 51309, N'Nhập lý do trả lại.', 1; END

        BEGIN TRAN;
        UPDATE dbo.DANGKYLICHCONGTAC_DUTRU
           SET TrangThai = CASE WHEN @KQ = 'DUYET' THEN 2 ELSE 3 END, YKienDuyet = @YK, NgayDuyet = GETDATE(), NguoiXuLy = @iUserName
         WHERE LichCongTacId = @Lich;
        IF @KQ = 'DUYET'
            UPDATE dbo.DANGKYLICHCONGTAC SET QuanTriDuyetId = 1, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Id = @Lich AND ISNULL(QuanTriDuyetId, 0) <> 1;
        INSERT dbo.DANGKYLICHCONGTAC_DUTRU_LS (LichCongTacId, ThaoTac, NoiDung, Nguoi)
        VALUES (@Lich, @KQ, (SELECT YKien = @YK FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iUserName);
        DECLARE @NguoiTaoId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @NT AND ISNULL(IsDeleted, 0) = 0);
        IF @NguoiTaoId IS NOT NULL AND @NT <> @iUserName
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @NguoiTaoId, 'NHAC',
                    CASE WHEN @KQ = 'DUYET' THEN N'Dự trù công tác đã được duyệt' ELSE N'Dự trù công tác bị trả lại' END,
                    (SELECT Nd = @iUserName + CASE WHEN @KQ = 'DUYET' THEN N' đã duyệt dự trù chi phí công tác.' ELSE N' trả lại dự trù: ' + @YK END, Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                    @Url, CASE WHEN @KQ = 'DUYET' THEN 'info' ELSE 'warn' END, 0, 0, GETDATE(), @iUserName, GETDATE());
        COMMIT;
        SELECT KetQua = N'OK';
        RETURN;
    END

    IF @iThaoTac = 'DS'
    BEGIN
        DECLARE @Tu DATE = TRY_CONVERT(DATE, JSON_VALUE(@iJson, '$.TuNgay')),
                @Den DATE = TRY_CONVERT(DATE, JSON_VALUE(@iJson, '$.DenNgay')),
                @Loc VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@iJson, '$.Loc'), 'TAT'));
        SELECT Id = CAST(l.Id AS VARCHAR(36)), l.ThoiGianDi, l.ThoiGianVe, l.DiaDiem, l.NoiDung, da.TenDuAn,
               ThanhPhan = (SELECT STRING_AGG(ISNULL(NULLIF(LTRIM(ISNULL(t2.HoLot, N'') + N' ' + ISNULL(t2.Ten, N'')), N''), t2.UserName), N', ')
                              FROM dbo.DANGKYLICHCONGTAC_THANHPHAN tp JOIN dbo.TAIKHOAN t2 ON t2.Id = tp.ThanhPhanId WHERE tp.LienKetID = l.Id),
               TauXe = ISNULL(d.TauXe, 0), PhongNghi = ISNULL(d.PhongNghi, 0), AnUong = ISNULL(d.AnUong, 0), Khac = ISNULL(d.Khac, 0),
               TongCong = ISNULL(d.TauXe, 0) + ISNULL(d.PhongNghi, 0) + ISNULL(d.AnUong, 0) + ISNULL(d.Khac, 0),
               CoDuTru = CAST(CASE WHEN d.Id IS NULL THEN 0 ELSE 1 END AS BIT),
               TrangThai = ISNULL(d.TrangThai, 0), d.YKienDuyet, d.NgayDuyet, d.NguoiTao,
               TenNguoiDuyet = NULLIF(LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')), N''),
               CoDuyet = CAST(CASE WHEN ISNULL(d.TrangThai, 0) = 1 AND (@QT = 1 OR d.NguoiDuyetId = @MeId) THEN 1 ELSE 0 END AS BIT)
        INTO #D
        FROM dbo.DANGKYLICHCONGTAC l
        LEFT JOIN dbo.DANGKYLICHCONGTAC_DUTRU d ON d.LichCongTacId = l.Id
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiDuyetId
        LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = l.DuAnId
        WHERE ISNULL(l.IsDeleted, 0) = 0
          AND (@Tu IS NULL OR CAST(l.ThoiGianVe AS DATE) >= @Tu)
          AND (@Den IS NULL OR CAST(l.ThoiGianDi AS DATE) <= @Den)
          AND (@QT = 1 OR d.NguoiTao = @iUserName OR d.NguoiDuyetId = @MeId
               OR EXISTS (SELECT 1 FROM dbo.DANGKYLICHCONGTAC_THANHPHAN tp WHERE tp.LienKetID = l.Id AND tp.ThanhPhanId = @MeId))
          AND (@Loc = 'TAT' OR (@Loc = 'CHO' AND ISNULL(d.TrangThai, 0) = 1)
               OR (@Loc = 'CUATOI' AND ISNULL(d.TrangThai, 0) = 1 AND (d.NguoiDuyetId = @MeId OR (@QT = 1 AND d.NguoiDuyetId IS NULL))));
        SELECT * FROM #D ORDER BY ThoiGianDi DESC;
        SELECT SoLich = COUNT(*), SoDuTru = SUM(CAST(CoDuTru AS INT)),
               ChoDuyet = SUM(CASE WHEN TrangThai = 1 THEN 1 ELSE 0 END), DaDuyet = SUM(CASE WHEN TrangThai = 2 THEN 1 ELSE 0 END),
               TraLai = SUM(CASE WHEN TrangThai = 3 THEN 1 ELSE 0 END), CuaToi = SUM(CAST(CoDuyet AS INT)),
               TongDuTru = ISNULL(SUM(TongCong), 0), TongDaDuyet = ISNULL(SUM(CASE WHEN TrangThai = 2 THEN TongCong ELSE 0 END), 0)
        FROM #D;
        RETURN;
    END
    ;THROW 51300, N'Thao tác không hợp lệ.', 1;
END
GO
