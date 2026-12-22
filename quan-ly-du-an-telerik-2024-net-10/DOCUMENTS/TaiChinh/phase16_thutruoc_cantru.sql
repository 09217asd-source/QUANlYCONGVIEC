/* =====================================================================
   Phase 16 (30/11/2026) — THU TRƯỚC TRỌN GÓI / TẠM ỨNG HỢP ĐỒNG, CẤN TRỪ DẦN
   ---------------------------------------------------------------------
   Quy ước hạch toán (TT200 & TT133 như nhau, KHÔNG sinh bút toán mới):
     - Phiếu thu đã duyệt  → sp_KT_TuDongHachToan đã ghi Nợ 111/112 / Có 131 (khách ứng trước = dư Có 131).
     - Hóa đơn bán ra      → Ghi sổ HĐ đã ghi Nợ 131 / Có 511x, 33311.
     → Tiền thu trước tự bù trừ trên TK 131 theo dự án. Bảng dưới chỉ THEO DÕI:
       phiếu thu nào là tiền thu trước của hợp đồng nào (THU), và đã cấn trừ vào đợt thanh toán nào (CANTRU).
       Số dư tạm ứng HĐ = Σ THU − Σ CANTRU. Đợt được cấn trừ đủ → DaThanhToan = 1.
   Chạy được nhiều lần (IF NOT EXISTS / CREATE OR ALTER). PROD tạo gì thì DEV tạo nấy.
   ===================================================================== */

IF OBJECT_ID('dbo.KT_HOPDONG_THUTRUOC') IS NULL
BEGIN
    CREATE TABLE dbo.KT_HOPDONG_THUTRUOC (
        Id              uniqueidentifier NOT NULL CONSTRAINT PK_KT_HOPDONG_THUTRUOC PRIMARY KEY DEFAULT NEWID(),
        HopDongId       uniqueidentifier NOT NULL CONSTRAINT FK_KT_HDTT_HOPDONG REFERENCES dbo.DUAN_QUANLYDUAN_HOPDONG(Id),
        Loai            varchar(10)      NOT NULL,   -- THU | CANTRU
        PhieuThuId      uniqueidentifier NULL CONSTRAINT FK_KT_HDTT_PHIEUTHU REFERENCES dbo.TAICHINH_QUANLYTHU(Id),
        DotThanhToanId  uniqueidentifier NULL CONSTRAINT FK_KT_HDTT_DOT REFERENCES dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN(Id),
        SoTien          decimal(18,2)    NOT NULL,
        Ngay            date             NOT NULL,
        GhiChu          nvarchar(500)    NULL,
        NguoiTao        nvarchar(256)    NULL,
        NgayTao         datetime         NOT NULL DEFAULT GETDATE(),
        IsDeleted       bit              NOT NULL DEFAULT 0,
        NguoiXoa        nvarchar(256)    NULL,
        NgayXoa         datetime         NULL,
        CONSTRAINT CK_KT_HDTT_LOAI CHECK ((Loai = 'THU' AND PhieuThuId IS NOT NULL AND DotThanhToanId IS NULL)
                                       OR (Loai = 'CANTRU' AND DotThanhToanId IS NOT NULL AND PhieuThuId IS NULL)),
        CONSTRAINT CK_KT_HDTT_SOTIEN CHECK (SoTien > 0)
    );
    CREATE INDEX IX_KT_HDTT_HopDong ON dbo.KT_HOPDONG_THUTRUOC(HopDongId) WHERE IsDeleted = 0;
    CREATE INDEX IX_KT_HDTT_PhieuThu ON dbo.KT_HOPDONG_THUTRUOC(PhieuThuId) WHERE IsDeleted = 0 AND PhieuThuId IS NOT NULL;
    CREATE INDEX IX_KT_HDTT_Dot ON dbo.KT_HOPDONG_THUTRUOC(DotThanhToanId) WHERE IsDeleted = 0 AND DotThanhToanId IS NOT NULL;
END
GO

/* Dữ liệu màn "Thu trước & cấn trừ" của 1 hợp đồng — trả 1 chuỗi JSON */
CREATE OR ALTER PROCEDURE dbo.sp_KT_THUTRUOC_DuLieu
    @HopDongId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @DuAnId uniqueidentifier = (SELECT DuAnId FROM dbo.DUAN_QUANLYDUAN_HOPDONG WHERE Id = @HopDongId AND ISNULL(IsDeleted,0) = 0);
    DECLARE @Thu decimal(18,2) = (SELECT ISNULL(SUM(SoTien),0) FROM dbo.KT_HOPDONG_THUTRUOC WHERE HopDongId = @HopDongId AND IsDeleted = 0 AND Loai = 'THU');
    DECLARE @Tru decimal(18,2) = (SELECT ISNULL(SUM(SoTien),0) FROM dbo.KT_HOPDONG_THUTRUOC WHERE HopDongId = @HopDongId AND IsDeleted = 0 AND Loai = 'CANTRU');

    SELECT (
        SELECT h.Id, h.SoHopDong, h.TenHopDong, h.GiaTriHopDong, h.LoaiTinhPhi, h.DuAnId,
               @Thu AS TongThuTruoc, @Tru AS TongCanTru, @Thu - @Tru AS SoDu,
               (SELECT ISNULL(SUM(d.SoTien),0) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d WHERE d.HopDongId = h.Id AND ISNULL(d.IsDeleted,0) = 0) AS TongDot,
               JSON_QUERY(ISNULL((
                   SELECT x.Id, x.Loai, x.SoTien, CONVERT(varchar(10), x.Ngay, 23) AS Ngay, x.GhiChu, x.NguoiTao,
                          x.PhieuThuId, t.SoPhieu, t.NoiDungThu, t.IsDuyet,
                          x.DotThanhToanId, d.SoDot, d.TenDot
                   FROM dbo.KT_HOPDONG_THUTRUOC x
                   LEFT JOIN dbo.TAICHINH_QUANLYTHU t ON t.Id = x.PhieuThuId
                   LEFT JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d ON d.Id = x.DotThanhToanId
                   WHERE x.HopDongId = h.Id AND x.IsDeleted = 0
                   ORDER BY x.Ngay, x.NgayTao FOR JSON PATH), '[]')) AS Dong,
               JSON_QUERY(ISNULL((
                   SELECT d.Id, d.SoDot, d.TenDot, d.SoTien, d.DaThanhToan, d.SoHoaDon,
                          CONVERT(varchar(10), d.NgayNghiemThu, 23) AS NgayNghiemThu, CONVERT(varchar(10), d.NgayDuKien, 23) AS NgayDuKien,
                          ISNULL(c.DaCanTru,0) AS DaCanTru, ISNULL(d.SoTien,0) - ISNULL(c.DaCanTru,0) AS ConLai
                   FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
                   OUTER APPLY (SELECT SUM(SoTien) DaCanTru FROM dbo.KT_HOPDONG_THUTRUOC k WHERE k.DotThanhToanId = d.Id AND k.IsDeleted = 0) c
                   WHERE d.HopDongId = h.Id AND ISNULL(d.IsDeleted,0) = 0
                   ORDER BY d.SoDot FOR JSON PATH), '[]')) AS Dot,
               JSON_QUERY(ISNULL((
                   SELECT t.Id, t.SoPhieu, t.NoiDungThu, t.NguoiNopTien, t.IsDuyet, CAST(t.TongThu AS decimal(18,2)) AS TongThu,
                          CONVERT(varchar(10), ISNULL(t.NgayChungTu, t.NgayTao), 23) AS Ngay,
                          CAST(t.TongThu AS decimal(18,2)) - ISNULL(g.DaGan,0) AS ConLai
                   FROM dbo.TAICHINH_QUANLYTHU t
                   OUTER APPLY (SELECT SUM(SoTien) DaGan FROM dbo.KT_HOPDONG_THUTRUOC k WHERE k.PhieuThuId = t.Id AND k.IsDeleted = 0) g
                   WHERE t.DuAnId = @DuAnId AND ISNULL(t.IsDeleted,0) = 0 AND ISNULL(t.TongThu,0) > ISNULL(g.DaGan,0)
                   ORDER BY ISNULL(t.IsDuyet,0) DESC, ISNULL(t.NgayChungTu, t.NgayTao) DESC FOR JSON PATH), '[]')) AS PhieuThu
        FROM dbo.DUAN_QUANLYDUAN_HOPDONG h
        WHERE h.Id = @HopDongId AND ISNULL(h.IsDeleted,0) = 0
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
    ) AS DuLieu;
END
GO

/* Gắn (một phần) phiếu thu làm tiền thu trước của hợp đồng. @SoTien NULL = toàn bộ phần còn lại của phiếu */
CREATE OR ALTER PROCEDURE dbo.sp_KT_THUTRUOC_GanPhieuThu
    @HopDongId uniqueidentifier, @PhieuThuId uniqueidentifier, @SoTien decimal(18,2) = NULL, @GhiChu nvarchar(500) = NULL, @Nguoi nvarchar(256) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRAN;
    DECLARE @DuAnId uniqueidentifier;
    SELECT @DuAnId = DuAnId FROM dbo.DUAN_QUANLYDUAN_HOPDONG WITH (UPDLOCK, HOLDLOCK) WHERE Id = @HopDongId AND ISNULL(IsDeleted,0) = 0;
    IF @@ROWCOUNT = 0 THROW 51601, N'Không tìm thấy hợp đồng.', 1;

    DECLARE @Tong decimal(18,2), @PtDuAn uniqueidentifier, @Ngay date;
    SELECT @Tong = CAST(TongThu AS decimal(18,2)), @PtDuAn = DuAnId, @Ngay = CAST(ISNULL(NgayChungTu, NgayTao) AS date)
    FROM dbo.TAICHINH_QUANLYTHU WITH (UPDLOCK, HOLDLOCK) WHERE Id = @PhieuThuId AND ISNULL(IsDeleted,0) = 0;
    IF @Tong IS NULL THROW 51602, N'Không tìm thấy phiếu thu.', 1;
    IF @PtDuAn IS NULL OR @PtDuAn <> @DuAnId THROW 51603, N'Phiếu thu không thuộc dự án của hợp đồng.', 1;

    DECLARE @Con decimal(18,2) = @Tong - (SELECT ISNULL(SUM(SoTien),0) FROM dbo.KT_HOPDONG_THUTRUOC WHERE PhieuThuId = @PhieuThuId AND IsDeleted = 0);
    IF @SoTien IS NULL SET @SoTien = @Con;
    IF @SoTien <= 0 THROW 51604, N'Phiếu thu đã được gắn hết.', 1;
    IF @SoTien > @Con THROW 51605, N'Số tiền vượt phần còn lại của phiếu thu.', 1;

    INSERT INTO dbo.KT_HOPDONG_THUTRUOC (Id, HopDongId, Loai, PhieuThuId, SoTien, Ngay, GhiChu, NguoiTao)
    VALUES (NEWID(), @HopDongId, 'THU', @PhieuThuId, @SoTien, ISNULL(@Ngay, CAST(GETDATE() AS date)), @GhiChu, @Nguoi);
    COMMIT;
    SELECT @SoTien AS SoTien;
END
GO

/* Cấn trừ số dư thu trước vào đợt thanh toán.
   @DotThanhToanId NULL = tự động: lần lượt theo SoDot các đợt đã nghiệm thu hoặc đã có số HĐ mà chưa trừ đủ.
   @SoTien NULL = tối đa có thể (min(số dư, phần còn lại của đợt)). */
CREATE OR ALTER PROCEDURE dbo.sp_KT_THUTRUOC_CanTru
    @HopDongId uniqueidentifier, @DotThanhToanId uniqueidentifier = NULL, @SoTien decimal(18,2) = NULL,
    @Ngay date = NULL, @GhiChu nvarchar(500) = NULL, @Nguoi nvarchar(256) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @Ngay = ISNULL(@Ngay, CAST(GETDATE() AS date));
    BEGIN TRAN;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG WITH (UPDLOCK, HOLDLOCK) WHERE Id = @HopDongId AND ISNULL(IsDeleted,0) = 0)
        THROW 51611, N'Không tìm thấy hợp đồng.', 1;

    DECLARE @SoDu decimal(18,2) =
        (SELECT ISNULL(SUM(CASE WHEN Loai = 'THU' THEN SoTien ELSE -SoTien END),0) FROM dbo.KT_HOPDONG_THUTRUOC WHERE HopDongId = @HopDongId AND IsDeleted = 0);
    IF @SoDu <= 0 THROW 51612, N'Hợp đồng chưa có số dư thu trước để cấn trừ.', 1;

    DECLARE @D TABLE (Id uniqueidentifier, SoDot int, ConLai decimal(18,2));
    INSERT INTO @D
    SELECT d.Id, d.SoDot, ISNULL(d.SoTien,0) - ISNULL((SELECT SUM(SoTien) FROM dbo.KT_HOPDONG_THUTRUOC k WHERE k.DotThanhToanId = d.Id AND k.IsDeleted = 0),0)
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
    WHERE d.HopDongId = @HopDongId AND ISNULL(d.IsDeleted,0) = 0
      AND (@DotThanhToanId IS NULL AND (d.NgayNghiemThu IS NOT NULL OR NULLIF(d.SoHoaDon,'') IS NOT NULL) AND ISNULL(d.DaThanhToan,0) = 0
           OR d.Id = @DotThanhToanId);
    IF @DotThanhToanId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @D) THROW 51613, N'Đợt thanh toán không thuộc hợp đồng.', 1;
    DELETE FROM @D WHERE ConLai <= 0;
    IF NOT EXISTS (SELECT 1 FROM @D)
    BEGIN
        IF @DotThanhToanId IS NULL THROW 51614, N'Không có đợt đã nghiệm thu / đã xuất HĐ nào còn phải thu.', 1;
        THROW 51615, N'Đợt này đã được cấn trừ đủ.', 1;
    END
    IF @SoTien IS NOT NULL AND (@SoTien <= 0 OR @SoTien > @SoDu) THROW 51616, N'Số tiền cấn trừ phải > 0 và không vượt số dư thu trước.', 1;
    IF @SoTien IS NOT NULL AND @DotThanhToanId IS NOT NULL AND @SoTien > (SELECT ConLai FROM @D) THROW 51617, N'Số tiền vượt phần còn phải thu của đợt.', 1;

    DECLARE @Con decimal(18,2) = ISNULL(@SoTien, @SoDu), @Tong decimal(18,2) = 0, @SoDong int = 0;
    DECLARE @Id uniqueidentifier, @CL decimal(18,2), @Tru decimal(18,2);
    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR SELECT Id, ConLai FROM @D ORDER BY SoDot;
    OPEN cur; FETCH NEXT FROM cur INTO @Id, @CL;
    WHILE @@FETCH_STATUS = 0 AND @Con > 0
    BEGIN
        SET @Tru = CASE WHEN @CL < @Con THEN @CL ELSE @Con END;
        INSERT INTO dbo.KT_HOPDONG_THUTRUOC (Id, HopDongId, Loai, DotThanhToanId, SoTien, Ngay, GhiChu, NguoiTao)
        VALUES (NEWID(), @HopDongId, 'CANTRU', @Id, @Tru, @Ngay, @GhiChu, @Nguoi);
        IF @Tru >= @CL
            UPDATE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN SET DaThanhToan = 1, NgayThucTe = ISNULL(NgayThucTe, @Ngay), NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Id;
        SET @Con -= @Tru; SET @Tong += @Tru; SET @SoDong += 1;
        FETCH NEXT FROM cur INTO @Id, @CL;
    END
    CLOSE cur; DEALLOCATE cur;
    COMMIT;
    SELECT @Tong AS SoTien, @SoDong AS SoDot, @SoDu - @Tong AS SoDuConLai;
END
GO

/* Xóa (mềm) 1 dòng thu trước / cấn trừ. Không cho xóa THU nếu làm số dư âm. Xóa CANTRU → đợt chưa đủ thì bỏ cờ đã thanh toán. */
CREATE OR ALTER PROCEDURE dbo.sp_KT_THUTRUOC_Xoa
    @Id uniqueidentifier, @Nguoi nvarchar(256) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRAN;
    DECLARE @HopDongId uniqueidentifier, @Loai varchar(10), @SoTien decimal(18,2), @DotId uniqueidentifier;
    SELECT @HopDongId = HopDongId, @Loai = Loai, @SoTien = SoTien, @DotId = DotThanhToanId FROM dbo.KT_HOPDONG_THUTRUOC WHERE Id = @Id AND IsDeleted = 0;
    IF @HopDongId IS NULL THROW 51621, N'Không tìm thấy dòng.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG WITH (UPDLOCK, HOLDLOCK) WHERE Id = @HopDongId) THROW 51621, N'Không tìm thấy hợp đồng.', 1;
    IF @Loai = 'THU' AND
       (SELECT ISNULL(SUM(CASE WHEN Loai = 'THU' THEN SoTien ELSE -SoTien END),0) FROM dbo.KT_HOPDONG_THUTRUOC WHERE HopDongId = @HopDongId AND IsDeleted = 0) - @SoTien < 0
        THROW 51622, N'Số tiền này đã được cấn trừ vào đợt thanh toán — xóa dòng cấn trừ trước.', 1;
    UPDATE dbo.KT_HOPDONG_THUTRUOC SET IsDeleted = 1, NguoiXoa = @Nguoi, NgayXoa = GETDATE() WHERE Id = @Id;
    IF @Loai = 'CANTRU'
        UPDATE d SET DaThanhToan = 0, NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
        WHERE d.Id = @DotId AND ISNULL(d.DaThanhToan,0) = 1
          AND ISNULL(d.SoTien,0) > ISNULL((SELECT SUM(SoTien) FROM dbo.KT_HOPDONG_THUTRUOC k WHERE k.DotThanhToanId = d.Id AND k.IsDeleted = 0),0);
    COMMIT;
    SELECT 1 AS Ok;
END
GO
